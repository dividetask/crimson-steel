require 'monitor'
require 'securerandom'
require 'socket'

# "Something changed" notices for the Android app and the DM's Encounter
# page (docs/project/live_updates.md), so they fetch only when there is
# something new instead of asking every second.
#
# Every successful change to the game (any POST that succeeds — the web app
# changes state only through POSTs) moves the version on. A listener holds
# one connection open (Server-Sent Events, GET /api/events or
# /encounter/events) and is woken as soon as the version moves; it then
# fetches what it shows. Each listener holds one web-server thread while it
# is connected, so the server runs with enough threads for a full table
# (8 players and the DM — see THREADS).
class ChangeFeed
  # Web-server threads: a held connection per phone and DM page, plus room
  # for the ordinary requests they make when they fetch.
  THREADS = 32
  # A comment line this often keeps the connection alive (and lets the
  # server notice a listener that went away).
  HEARTBEAT_SECONDS = 20
  # A connection is closed after this long; the listener reconnects at once.
  # Keeps a lost listener from holding a thread for long.
  MAX_SECONDS = 600
  # Changes this close together become one notice.
  GATHER_SECONDS = 0.15
  # The least time between two notices to the app. A phone sends three
  # requests for every notice and drops none, so a run of quick changes (the
  # DM clicking through a builder) must not be a notice each
  # (docs/project/live_updates.md → How it works).
  APP_NOTICE_GAP = 0.5

  def self.instance = (@instance ||= new)
  def self.instance=(feed)
    @instance = feed
  end

  attr_reader :version

  # This run of the server: a page that hears another one knows the server
  # restarted and its scripts may be out of date (public/js/ui/dmNotices.js).
  BOOT = SecureRandom.hex(4)

  # Ctrl-C (or TERM) on the server: close every live connection at once, so
  # the web server's graceful stop has nothing left to wait for. Wraps the
  # web server's own handler; call once it has set it (after boot).
  # A second Ctrl-C quits at once, whatever is still open.
  def self.close_on_signals!
    return if @signals_installed # the web server may report "booted" more than once
    @signals_installed = true
    stopping = false
    %w[INT TERM].each do |sig|
      previous = Signal.trap(sig) do
        if stopping
          $stderr.syswrite("\n- Stopping now.\n")
          exit!(0)
        end
        stopping = true
        $stderr.syswrite("\n- Stopping (press Ctrl-C again to stop at once)\n")
        instance.close!
        previous.call if previous.respond_to?(:call)
      end
    end
  end

  # The web server (Puma) corks a connection while it writes a response, and
  # Linux holds a corked connection's small writes back for up to 0.2 s. An
  # event stream is only small writes with a wait after each, so every notice
  # left 0.2 s late. Uncorked, a notice leaves when it is written
  # (docs/project/live_updates.md → How it works).
  def self.send_at_once(socket)
    return unless socket && defined?(Socket::TCP_CORK)
    io = socket.respond_to?(:to_io) ? socket.to_io : socket
    io.setsockopt(Socket::IPPROTO_TCP, Socket::TCP_CORK, 0) if io.respond_to?(:setsockopt)
    nil
  rescue IOError, SystemCallError
    nil # the listener has gone, or this is not a TCP connection
  end

  def initialize
    @version = 0
    @closing = false
    @lock = Monitor.new
    @moved = @lock.new_cond
  end

  # The server is stopping: end every stream now. Safe from a signal
  # handler (no lock is taken there; the listeners notice within a moment).
  def close!
    @closing = true
    Thread.new { @lock.synchronize { @moved.broadcast } }
  end

  def closing? = @closing

  # Something changed: wake every listener.
  def bump!
    @lock.synchronize do
      @version += 1
      @moved.broadcast
    end
  end

  # Wait until the version moves past +seen+ or +timeout+ seconds pass.
  # Returns the current version.
  def wait_past(seen, timeout)
    @lock.synchronize do
      deadline = Time.now + timeout
      while @version <= seen && !@closing
        left = deadline - Time.now
        break if left <= 0
        @moved.wait([left, 0.5].min) # never long, so a stop is noticed quickly
      end
      @version
    end
  end

  # The Server-Sent Events body: "changed" each time the version moves
  # (several quick changes become one notice), a heartbeat comment between.
  # +gap+: the least time between two notices; a change that comes sooner is
  # told when it has passed, with whatever else changed meanwhile.
  # Ends after +max+ seconds, or when the listener has gone away.
  def stream(out, max: MAX_SECONDS, heartbeat: HEARTBEAT_SECONDS, gap: 0)
    seen = version
    out << "retry: 3000\n"
    out << "event: changed\ndata: {\"v\":#{seen},\"boot\":\"#{BOOT}\"}\n\n" # connected: fetch once
    started = Time.now
    told = clock
    while Time.now - started < max && !@closing
      now = wait_past(seen, [heartbeat, max - (Time.now - started)].min)
      break if @closing
      if now > seen
        pause([GATHER_SECONDS, told + gap - clock].max)
        break if @closing
        seen = version
        out << "event: changed\ndata: {\"v\":#{seen}}\n\n"
        told = clock
      else
        out << ": ping\n\n"
      end
    end
  rescue IOError, Errno::EPIPE, Errno::ECONNRESET
    # The listener went away.
  end

  private

  # Wait +seconds+; only the server stopping cuts it short.
  def pause(seconds)
    deadline = clock + seconds
    @lock.synchronize do
      until @closing
        left = deadline - clock
        break if left <= 0
        @moved.wait(left)
      end
    end
  end

  # Not the time of day: setting the machine's clock must not stretch a gap.
  def clock = Process.clock_gettime(Process::CLOCK_MONOTONIC)
end
