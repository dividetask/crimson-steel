require 'spec_helper'
require 'rack/mock'
require 'timeout'
require 'api_queue'

# docs/project/server_performance.md → One phone at a time.
RSpec.describe ApiQueue do
  # An app whose answer to a path waits until the example lets it go.
  let(:held_app) do
    Class.new do
      attr_reader :entered

      def initialize
        @entered = Queue.new
        @gates = Hash.new { |h, k| h[k] = Queue.new }
      end

      def hold(path) = @gates[path]
      def release(path) = @gates[path] << :go

      def call(env)
        path = env['PATH_INFO']
        @entered << path
        @gates[path].pop if @gates.key?(path)
        raise 'boom' if path == '/api/broken'
        [200, { 'content-type' => 'text/plain' }, [path]]
      end
    end
  end

  let(:inner) { held_app.new }
  let(:queue) { described_class.new(inner, patience: 5) }

  def request(path, method: 'GET', through: queue)
    Thread.new { through.call(Rack::MockRequest.env_for(path, method: method)) }
  end

  def entered(within: 2)
    Timeout.timeout(within) { inner.entered.pop }
  end

  def nothing_entered(within: 0.15)
    sleep within
    expect(inner.entered).to be_empty
  end

  it 'answers the app\'s reads one at a time, in turn' do
    inner.hold('/api/initiative')
    first = request('/api/initiative')
    expect(entered).to eq('/api/initiative')

    second = request('/api/sheet')
    nothing_entered

    inner.release('/api/initiative')
    expect(first.value[0]).to eq(200)
    expect(entered).to eq('/api/sheet')
    expect(second.value[2]).to eq(['/api/sheet'])
  end

  it 'lets everything else through while a read is being answered' do
    inner.hold('/api/initiative')
    held = request('/api/initiative')
    expect(entered).to eq('/api/initiative')

    [['/encounter', 'GET'], ['/api/turn/requests', 'POST'], ['/api/events', 'GET'], ['/assets/1/app.js', 'GET']].each do |path, method|
      expect(request(path, method: method).value[0]).to eq(200)
      expect(entered).to eq(path)
    end

    inner.release('/api/initiative')
    held.join
  end

  it 'answers a read that has waited long enough anyway' do
    impatient = described_class.new(inner, patience: 0.05)
    inner.hold('/api/initiative')
    stuck = request('/api/initiative', through: impatient)
    expect(entered).to eq('/api/initiative')

    expect(request('/api/sheet', through: impatient).value[0]).to eq(200)
    expect(entered).to eq('/api/sheet')

    # The read that went ahead without a place did not take the stuck one's.
    inner.release('/api/initiative')
    stuck.join
    expect(request('/api/prompts', through: impatient).value[0]).to eq(200)
  end

  it 'gives its place back when the answer raises' do
    expect { queue.call(Rack::MockRequest.env_for('/api/broken')) }.to raise_error('boom')
    expect(Timeout.timeout(2) { queue.call(Rack::MockRequest.env_for('/api/sheet')) }[0]).to eq(200)
  end

  it 'lets as many through at once as its limit' do
    wide = described_class.new(inner, limit: 2, patience: 5)
    inner.hold('/api/a')
    inner.hold('/api/b')
    a = request('/api/a', through: wide)
    b = request('/api/b', through: wide)
    expect([entered, entered]).to match_array(%w[/api/a /api/b])

    c = request('/api/c', through: wide)
    nothing_entered

    inner.release('/api/a')
    expect(entered).to eq('/api/c')
    inner.release('/api/b')
    [a, b, c].each(&:join)
  end
end
