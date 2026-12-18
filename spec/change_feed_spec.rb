require 'spec_helper'
require 'rack/test'
require 'json'
require_relative '../app'

# Live updates (lib/change_feed.rb, lib/routes/live_events.rb,
# docs/project/live_updates.md).
RSpec.describe ChangeFeed do
  it 'wakes a waiting listener as soon as something changes' do
    feed = described_class.new
    t = Thread.new { feed.wait_past(0, 5) }
    sleep 0.05
    feed.bump!
    expect(t.value).to eq(1)
  end

  it 'gives up waiting after the timeout' do
    feed = described_class.new
    started = Time.now
    expect(feed.wait_past(0, 0.1)).to eq(0)
    expect(Time.now - started).to be < 1
  end

  it 'streams a "changed" on connect, one per burst of changes, and heartbeats' do
    feed = described_class.new
    out = []
    t = Thread.new { feed.stream(out, max: 0.6, heartbeat: 0.25) }
    sleep 0.05
    3.times { feed.bump! }
    t.join
    events = out.join.scan(/event: changed\ndata: (\{.*?\})/).flatten.map { |j| JSON.parse(j)['v'] }
    expect(events).to eq([0, 3])
    expect(out.join).to include(': ping')
  end

  it 'ends every stream at once when the server is stopping (Ctrl-C)' do
    feed = described_class.new
    t = Thread.new { feed.stream([], max: 30, heartbeat: 20) }
    sleep 0.1
    started = Time.now
    feed.close!
    t.join(3)
    expect(t.alive?).to be false
    expect(Time.now - started).to be < 2
  end

  # docs/project/live_updates.md → How it works (Sent at once).
  describe 'a corked connection', if: defined?(Socket::TCP_CORK) do
    def corked? = connection.getsockopt(Socket::IPPROTO_TCP, Socket::TCP_CORK).int == 1

    let(:listener)   { TCPServer.new('127.0.0.1', 0) }
    let(:client)     { TCPSocket.new('127.0.0.1', listener.addr[1]) }
    let(:connection) { client && listener.accept }

    before { connection.setsockopt(Socket::IPPROTO_TCP, Socket::TCP_CORK, 1) }
    after  { [connection, client, listener].each { |io| io.close unless io.closed? } }

    it 'is uncorked, so a notice leaves when it is written' do
      expect { described_class.send_at_once(connection) }.to change { corked? }.from(true).to(false)
    end

    it 'does nothing without a connection, or with one that has gone' do
      expect(described_class.send_at_once(nil)).to be_nil
      expect(described_class.send_at_once(StringIO.new)).to be_nil
      connection.close
      expect(described_class.send_at_once(connection)).to be_nil
    end
  end

  # The app's stream (docs/project/live_updates.md → How it works).
  describe 'a stream with a least time between notices' do
    let(:feed) { described_class.new }
    let(:out) do
      Class.new do
        attr_reader :writes

        def initialize = @writes = []

        def <<(chunk)
          @writes << [Process.clock_gettime(Process::CLOCK_MONOTONIC), chunk]
          self
        end
      end.new
    end

    def clock = Process.clock_gettime(Process::CLOCK_MONOTONIC)

    # [when, version] of each notice after the one sent on connect.
    def notices
      out.writes.filter_map { |at, chunk| (m = chunk.match(/\Aevent: changed\ndata: (\{.*?\})/)) && [at, JSON.parse(m[1])['v']] }.drop(1)
    end

    def listening(gap)
      t = Thread.new { feed.stream(out, max: 30, heartbeat: 20, gap: gap) }
      yield
    ensure
      feed.close!
      t.join(3)
    end

    it 'tells a change after a quiet moment as soon as a stream without one' do
      listening(0.5) do
        sleep 0.6
        changed = clock
        feed.bump!
        sleep 0.45
        expect(notices.map(&:last)).to eq([1])
        expect(notices.first.first - changed).to be_between(0.14, 0.45)
      end
    end

    it 'holds a change that follows a notice until that time has passed' do
      listening(0.5) do
        sleep 0.6
        feed.bump!
        sleep 0.25
        feed.bump!
        sleep 0.2
        expect(notices.map(&:last)).to eq([1]) # the second is still held
        sleep 0.45
        expect(notices.map(&:last)).to eq([1, 2])
        expect(notices[1].first - notices[0].first).to be >= 0.49
      end
    end

    it 'makes a run of changes a few notices, the last change among them' do
      listening(0.2) do
        sleep 0.3
        15.times do
          feed.bump!
          sleep 0.04
        end
        sleep 0.45
        times = notices.map(&:first)
        expect(notices.last.last).to eq(15)
        expect(notices.size).to be_between(2, 6)
        expect(times.each_cons(2).map { |a, b| b - a }.min).to be >= 0.19
      end
    end

    it 'ends at once when the server is stopping, a held change or not' do
      t = Thread.new { feed.stream(out, max: 30, heartbeat: 20, gap: 20) }
      sleep 0.1
      feed.bump!
      sleep 0.1
      started = clock
      feed.close!
      t.join(3)
      expect(t.alive?).to be false
      expect(clock - started).to be < 1
      expect(notices).to eq([])
    end
  end

  describe 'routes' do
    include Rack::Test::Methods
    def app = Sinatra::Application

    before do
      ChangeFeed.instance = ChangeFeed.new
      header 'Host', '192.168.1.10:4567'
    end

    it 'moves on for a successful POST, not for a GET or a refused POST' do
      get '/api/hello', {}, 'REMOTE_ADDR' => '192.168.1.50'
      expect(ChangeFeed.instance.version).to eq(0)
      post '/dice_colors', { who: 'dm', color: 'sky' }, 'REMOTE_ADDR' => '192.168.1.50' # a player: 403
      expect(ChangeFeed.instance.version).to eq(0)
      header 'Host', 'localhost'
      post '/encounter/live/sync', '{"idle":true}', 'REMOTE_ADDR' => '127.0.0.1', 'CONTENT_TYPE' => 'application/json'
      expect(ChangeFeed.instance.version).to eq(1)
    end

    it 'serves the phones an event stream' do
      get '/api/events', { max: '0.2' }, 'REMOTE_ADDR' => '192.168.1.50'
      expect(last_response.content_type).to start_with('text/event-stream')
      expect(last_response.body).to include("event: changed\ndata: {\"v\":0,\"boot\":\"#{ChangeFeed::BOOT}\"}")
    end

    it 'spaces the notices to the app, not those to the DM page' do
      expect(ChangeFeed.instance).to receive(:stream).with(anything, hash_including(gap: ChangeFeed::APP_NOTICE_GAP)).ordered
      get '/api/events', { max: '0.2' }, 'REMOTE_ADDR' => '192.168.1.50'
      expect(ChangeFeed.instance).to receive(:stream).with(anything, hash_including(gap: 0)).ordered
      header 'Host', 'localhost'
      get '/encounter/events', { max: '0.2' }, 'REMOTE_ADDR' => '127.0.0.1'
      expect(ChangeFeed::APP_NOTICE_GAP).to eq(0.5)
    end

    it 'uncorks the connection of an event stream', if: defined?(Socket::TCP_CORK) do
      listener = TCPServer.new('127.0.0.1', 0)
      client = TCPSocket.new('127.0.0.1', listener.addr[1])
      connection = listener.accept
      connection.setsockopt(Socket::IPPROTO_TCP, Socket::TCP_CORK, 1)
      get '/api/events', { max: '0.1' }, 'REMOTE_ADDR' => '192.168.1.50', 'puma.socket' => connection
      expect(last_response.body).to include('event: changed')
      expect(connection.getsockopt(Socket::IPPROTO_TCP, Socket::TCP_CORK).int).to eq(0)
    ensure
      [connection, client, listener].compact.each(&:close)
    end

    it 'serves the DM page its own, and no one else' do
      get '/encounter/events', { max: '0.2' }, 'REMOTE_ADDR' => '192.168.1.50'
      expect(last_response.status).to eq(403)
      header 'Host', 'localhost'
      get '/encounter/events', { max: '0.2' }, 'REMOTE_ADDR' => '127.0.0.1'
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include('event: changed')
    end
  end
end
