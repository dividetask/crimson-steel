# Tells Sinatra when to drop its compiled templates: only when a file under
# the views directory was added, removed or edited, instead of on every
# request (docs/project/server_performance.md → Templates).
module ViewReloader
  CHECK_INTERVAL = 1.0 # seconds between looks at the directory

  @mutex = Mutex.new
  @state = {}

  class << self
    def changed?(dir)
      @mutex.synchronize do
        state = (@state[dir] ||= {})
        now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        return false if state[:checked] && now - state[:checked] < CHECK_INTERVAL

        signature = signature_of(dir)
        changed = state.key?(:signature) && state[:signature] != signature
        # A request already rendering may compile the old file into the fresh
        # cache, so the look after a change reports one too.
        again = state.delete(:again)
        state[:again]     = true if changed
        state[:checked]   = now
        state[:signature] = signature
        changed || !!again
      end
    end

    def reset!
      @mutex.synchronize { @state = {} }
    end

    private

    def signature_of(dir)
      Dir.glob(File.join(dir, '**', '*')).sort.filter_map do |path|
        stat = File.stat(path) rescue next
        [path, stat.mtime.to_r, stat.size] if stat.file?
      end
    end
  end
end
