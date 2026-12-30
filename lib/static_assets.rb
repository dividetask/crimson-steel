require 'digest'
require 'rack/files'
require 'rack/mime'
require 'rack/utils'

# Versioned URLs for the files under public/, which a browser may keep for
# good (docs/project/server_performance.md → Static files).
#
# `StaticAssets.url` turns "/app.js" into "/assets/<version>/app.js";
# `StaticAssets::Server` answers those URLs. Two kinds of version:
#
#   * The bundle — every .js and .css file, and the map texture folders the
#     browser builds URLs for itself — shares one version, a digest of all of
#     its contents. It has to be shared: `/assets/<v>/app.js` imports
#     `./js/ui/x.js`, which the browser resolves under the same prefix, so no
#     import needs rewriting.
#   * Any other file (an upload, a portrait, an icon) has its own, from its
#     modification time and size.
module StaticAssets
  PREFIX         = '/assets'.freeze
  CHECK_INTERVAL = 1.0 # seconds between looks at the disk
  ROOT           = File.expand_path('../public', __dir__).freeze
  IMMUTABLE      = 'public, max-age=31536000, immutable'.freeze

  BUNDLE_GLOBS = %w[*.js *.css js/**/*.js images/terrain/* images/zones/*].freeze
  MAX_TRACKED_FILES = 20_000

  @mutex  = Mutex.new
  @files  = {}
  @bundle = nil
  @root   = ROOT

  class << self
    attr_reader :root

    # Specs point the module at their own folder.
    def root=(dir)
      @mutex.synchronize do
        @root   = File.expand_path(dir).freeze
        @files  = {}
        @bundle = nil
      end
    end

    def reset!
      @mutex.synchronize do
        @files  = {}
        @bundle = nil
      end
    end

    # The versioned URL of a site-absolute path to an existing file. Anything
    # else (nil, an external or data: URL, a query string, a missing file)
    # comes back as given. +pinned+: the bundle a page started with (see
    # `bundle`), so every URL on one page carries the same bundle version.
    def url(path, pinned = nil)
      s = path.to_s
      return path unless versionable?(s)
      rel = relative_path(s) or return path
      b = pinned || bundle
      version = b[:members].key?(rel) ? b[:version] : file_version(rel)
      version ? "#{PREFIX}/#{version}#{s}" : path
    end

    # The version the file has now, or nil when that cannot be vouched for (a
    # missing file, or a bundle file changed since the bundle was last read).
    # A URL carrying any other version is answered with the file but may not
    # be kept: a page rendered just before an edit must not pin the new file
    # under the old version.
    def current_version(rel)
      st = stat(rel) or return nil
      b = bundle
      stamp = b[:members][rel]
      return token(st) unless stamp
      stamp == stamp_of(st) ? b[:version] : nil
    end

    def relative_path(path)
      rel = Rack::Utils.unescape_path(path.to_s)
      rel = rel.dup.force_encoding(Encoding::UTF_8) unless rel.encoding == Encoding::UTF_8
      rel.valid_encoding? && !rel.include?("\0") ? rel : nil
    rescue ArgumentError
      nil
    end

    # { version:, members: { "/js/x.js" => stamp }, checked: }
    def bundle
      b = @bundle
      return b if b && now - b[:checked] < CHECK_INTERVAL
      @mutex.synchronize do
        b = @bundle
        return b if b && now - b[:checked] < CHECK_INTERVAL
        @bundle = scan_bundle(b)
      end
    end

    # The bundle's URL prefix, for the bundle paths client code composes.
    def bundle_root(pinned = nil)
      "#{PREFIX}/#{(pinned || bundle)[:version]}"
    end

    def bundle_version
      bundle[:version]
    end

    private

    def versionable?(s)
      s.start_with?('/') && !s.start_with?('//') &&
        !s.include?('?') && !s.include?('#') && !s.start_with?("#{PREFIX}/")
    end

    def now
      Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end

    # nil for a missing file, a directory, or a path leaving the public root.
    def stat(rel)
      fs = File.expand_path(File.join(@root, rel))
      return nil unless fs.start_with?("#{@root}/")
      st = File.stat(fs)
      st.file? ? st : nil
    rescue SystemCallError
      nil
    end

    def stamp_of(st)
      [st.mtime.to_r, st.ctime.to_r, st.size]
    end

    def token(st)
      "#{(st.mtime.to_r * 1_000_000).to_i.to_s(36)}#{st.size.to_s(36)}"
    end

    # The contents are read again only when a stamp changed, or a file came or
    # went. The version is a digest of the contents, so a restart, a `touch`
    # or the boot-time rewrite of js/configData.js does not change it.
    def scan_bundle(previous)
      members = {}
      BUNDLE_GLOBS.flat_map { |g| Dir.glob(File.join(@root, g)) }.uniq.sort.each do |fs|
        st = File.stat(fs) rescue next
        members[fs.delete_prefix(@root)] = stamp_of(st) if st.file?
      end
      if previous && previous[:members] == members
        return { version: previous[:version], members: previous[:members], checked: now }.freeze
      end

      digest = Digest::SHA1.new
      members.each do |rel, stamp|
        # A file that cannot be read still changes the version when it changes.
        content = File.binread(File.join(@root, rel)) rescue "unreadable #{stamp.inspect}"
        digest << rel << "\0" << content << "\0"
      end
      { version: digest.hexdigest[0, 10], members: members.freeze, checked: now }.freeze
    end

    def file_version(rel)
      entry = @files[rel]
      return entry[0] if entry && now - entry[1] < CHECK_INTERVAL

      st = stat(rel)
      version = st && token(st)
      @mutex.synchronize do
        @files = {} if @files.size >= MAX_TRACKED_FILES
        @files[rel] = [version, now]
      end
      version
    end
  end

  # Answers GET/HEAD `/assets/<version>/<path>` with the file under public/;
  # everything else, a plain static path included, goes on to the app.
  class Server
    VERSIONED = %r{\A#{PREFIX}/([0-9a-z]+)(/.+)\z}.freeze
    TEXT_TYPE = %r{\A(?:text/|application/(?:javascript|json|xml)\z)}.freeze
    PASSED_ON = [200, 206, 304, 416].freeze

    def initialize(app)
      @app   = app
      @files = nil
    end

    def call(env)
      method = env['REQUEST_METHOD']
      return @app.call(env) unless method == 'GET' || method == 'HEAD'
      match = VERSIONED.match(env['PATH_INFO'].to_s)
      return @app.call(env) unless match

      version, path = match[1], match[2]
      status, headers, body = files.call(env.merge('PATH_INFO' => path))
      # A static file needs no session cookie.
      session_options = env['rack.session.options']
      session_options[:skip] = true if session_options.respond_to?(:[]=)

      unless PASSED_ON.include?(status)
        body.close if body.respond_to?(:close)
        return [404, { 'content-type' => 'text/plain', 'cache-control' => 'no-cache' }, ["Not found\n"]]
      end

      rel = StaticAssets.relative_path(path)
      current = status != 416 && rel && StaticAssets.current_version(rel) == version
      headers['cache-control'] = current ? IMMUTABLE : 'no-cache'
      headers['x-content-type-options'] = 'nosniff'
      type = headers['content-type']
      if type && TEXT_TYPE.match?(type) && !type.include?('charset')
        headers['content-type'] = "#{type};charset=utf-8"
      end
      [status, headers, body]
    end

    private

    # Built on first use, so a spec that points StaticAssets elsewhere is followed.
    def files
      root = StaticAssets.root
      return @files if @files && @files_root == root
      @files_root = root
      @files = Rack::Files.new(root)
    end
  end
end
