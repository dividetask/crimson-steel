# Keeps a value built from files on disk, and builds it again only when one of
# those files changes (docs/project/server_performance.md → Rules files).
#
#   FileMemo.fetch(:conditions_catalog, files: [a, b, c]) { Catalog.load }
#
# The value is shared between requests: callers must not change it.
require 'monitor'

module FileMemo
  CHECK_INTERVAL = 1.0 # seconds between looks at the files

  # A Monitor: a value being built may ask for another one.
  @mutex   = Monitor.new
  @entries = {}

  class << self
    # +files+ are exact paths. +glob+ is a pattern whose matches are watched
    # too, so a file joining or leaving the set counts as a change.
    def fetch(key, files: [], glob: nil)
      entry = @entries[key]
      return entry[:value] if entry && now - entry[:checked] < CHECK_INTERVAL

      @mutex.synchronize do
        signature = signature_of(files, glob)
        entry = @entries[key]
        unless entry && entry[:signature] == signature
          entry = { value: yield, signature: signature }
        end
        @entries[key] = entry.merge(checked: now)
        entry[:value]
      end
    end

    def reset!
      @mutex.synchronize { @entries = {} }
    end

    private

    def now
      Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end

    def signature_of(files, glob)
      paths = Array(files) + (glob ? Array(glob).flat_map { |g| Dir.glob(g) }.sort : [])
      paths.map do |path|
        stat = File.stat(path) rescue nil
        [path, stat && stat.mtime.to_r, stat && stat.size]
      end
    end
  end
end
