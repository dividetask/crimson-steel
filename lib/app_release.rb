# The Android app's newest build in this checkout (docs/project/app_updates.md):
# android/versions/vMAJOR.MINOR.apk, committed by the build automation. The
# server offers it to the phones, so a phone's app matches the server it
# talks to — whatever branch the server has checked out and pulled.
require 'shellwords'
require 'zlib'

module AppRelease
  DIR = File.expand_path('../android/versions', __dir__).freeze
  NAME = /\Av(\d+)\.(\d+)\.apk\z/

  module_function

  # [major, minor] of a version string such as "v0.036", "v0.036 a (cb86)" or "v0.036.apk".
  def parse(v)
    m = v.to_s.match(/v(\d+)\.(\d+)/)
    m && [m[1].to_i, m[2].to_i]
  end

  GRADLE = File.expand_path('../android/app/build.gradle', __dir__).freeze

  # The app version this checkout's code will build as: versionBase in
  # android/app/build.gradle, e.g. "v0.037 b" (CLAUDE.md → Android build
  # versioning). Its number is the APK the next build will make.
  def checkout_version
    File.read(GRADLE, encoding: 'UTF-8')[/versionBase\s*=\s*"([^"]+)"/, 1]
  rescue StandardError
    nil
  end

  # A warning when the app code here is newer than the newest APK — the build
  # automation has not committed it yet (or the build failed), so the phones
  # would be offered the older APK. nil when the APK is there.
  def pending_warning
    code = checkout_version
    want = parse(code)
    rel = latest
    have = rel && parse(rel[:version])
    return nil unless want && (have.nil? || (want <=> have) > 0)
    last_build = `git -C #{File.dirname(DIR).shellescape} log -1 --format=%s --grep="^Build " 2>/dev/null`.strip rescue ''
    lines = ["WARNING: the app in this checkout is #{code}, but the newest APK here is #{rel ? rel[:version] : 'none'}.",
             "  Phones will be offered #{rel ? rel[:version] : 'nothing'} until the build for #{want.then { |a, b| format('v%d.%03d', a, b) }} lands.",
             '  Wait a few minutes, then `git pull` (no restart needed for the APK).']
    lines << "  Last build commit: #{last_build}" unless last_build.empty?
    lines << '  If it says "Build failed", the APK will not come until the code is fixed.' if last_build.include?('failed')
    lines.join("\n")
  end

  # The commit an APK was built from, from the build automation's commit that
  # added it ("Build v0.040.apk (from 7bcaba1)"). The app compares it with
  # its own (the "(7bca)" in its version name): a server-only commit still
  # makes a new APK whose version name repeats the previous number.
  def source_commit(path)
    key = [path, File.mtime(path).to_i]
    (@commits ||= {})[key] ||= begin
      root = File.expand_path('..', __dir__)
      msg = `git -C #{root.shellescape} log -1 --format=%s -- #{path.shellescape} 2>/dev/null`
      msg[/\(from ([0-9a-f]{4,})\)/, 1] || ''
    end
    @commits[key].empty? ? nil : @commits[key]
  rescue StandardError
    nil
  end

  BUILD = /v\d+\.\d+ [a-z]+ \((?:[0-9a-f]{4,}|unknown)\)/

  # The version name an APK calls itself ("v0.103 a (21d4b)"), read from its
  # manifest: what the installed app reports as its own. It names the build
  # whatever the file is called and whoever committed it, so the app compares
  # it with its own to know whether it runs this very build. nil if unread.
  def build_name(path)
    key = [path, File.mtime(path).to_i]
    (@builds ||= {})[key] ||= begin
      xml = zip_entry(path, 'AndroidManifest.xml').to_s
      # The manifest's strings are UTF-16 or UTF-8, as the build tools chose.
      [xml.dup.force_encoding('UTF-16LE').encode('UTF-8', invalid: :replace, undef: :replace),
       xml.dup.force_encoding('UTF-8').scrub].filter_map { |text| text[BUILD] }.first || ''
    end
    @builds[key].empty? ? nil : @builds[key]
  rescue StandardError
    nil
  end

  # One file out of a zip (an APK), without a gem: the central directory at
  # the end of the file says where each entry starts.
  def zip_entry(path, name)
    data = File.binread(path)
    eocd = data.rindex("PK\x05\x06".b) or return nil
    count, _size, at = data[eocd + 10, 10].unpack('vVV')
    count.times do
      method, _crc, packed, = data[at + 10, 14].unpack('vx4VVV')
      n, extra, comment = data[at + 28, 6].unpack('vvv')
      local = data[at + 42, 4].unpack1('V')
      if data[at + 46, n] == name.b
        ln, le = data[local + 26, 4].unpack('vv')
        body = data[local + 30 + ln + le, packed]
        return method.zero? ? body : Zlib::Inflate.new(-Zlib::MAX_WBITS).inflate(body)
      end
      at += 46 + n + extra + comment
    end
    nil
  end

  # { version: "v0.036", path:, size:, commit:, build: } for the newest APK, or nil.
  def latest
    files = Dir.exist?(DIR) ? Dir.children(DIR).grep(NAME) : []
    best = files.max_by { |f| parse(f) }
    return nil unless best
    path = File.join(DIR, best)
    { version: best.delete_suffix('.apk'), path: path, size: File.size(path), commit: source_commit(path),
      build: build_name(path) }
  end
end
