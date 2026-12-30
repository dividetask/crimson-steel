# Answers the app's reads one at a time
# (docs/project/server_performance.md → One phone at a time).
#
# A change wakes every phone at once and each asks for its screen again. Ruby
# runs one thread at a time, so answering them side by side made every answer
# as late as the last one, the DM's page among them. Answered in turn, each
# phone has its answer as soon as it is worked out, and the DM's page shares
# the processor with one phone instead of all of them.
class ApiQueue
  # Seconds a read waits its turn before it is answered anyway: one read that
  # hangs must not hold up every phone.
  PATIENCE = 2.0

  # The live-update stream stays open for minutes and is no read of the game.
  UNQUEUED = %w[/api/events].freeze

  def initialize(app, limit: 1, patience: PATIENCE)
    @app = app
    @limit = limit
    @patience = patience
    @lock = Mutex.new
    @freed = ConditionVariable.new
    @busy = 0
  end

  def call(env)
    return @app.call(env) unless queued?(env)

    entered = enter
    begin
      @app.call(env)
    ensure
      leave if entered
    end
  end

  private

  def queued?(env)
    path = env['PATH_INFO'].to_s
    env['REQUEST_METHOD'] == 'GET' && path.start_with?('/api/') && !UNQUEUED.include?(path)
  end

  # False when the wait ran out: the request goes ahead without a place.
  def enter
    @lock.synchronize do
      deadline = now + @patience
      while @busy >= @limit
        left = deadline - now
        return false if left <= 0
        @freed.wait(@lock, left)
      end
      @busy += 1
      true
    end
  end

  def leave
    @lock.synchronize do
      @busy -= 1
      @freed.signal
    end
  end

  def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
end
