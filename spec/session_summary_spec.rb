require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# docs/project/session_summary.md
RSpec.describe 'Session Summary', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp)    { Dir.mktmpdir('session-summary') }
  let(:host)   { { 'REMOTE_ADDR' => '127.0.0.1' } }
  let(:player) { { 'REMOTE_ADDR' => '192.168.1.50' } }
  let(:store)  { Chronicle.store }

  around do |ex|
    chronicle_was = Chronicle.store
    ex.run
  ensure
    Chronicle.store = chronicle_was
  end

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    Chronicle.store = Chronicle::Store.new({ 'chapters' => [{ 'number' => 1, 'name' => 'One' }] },
                                           data_path: File.join(tmp, 'chronicle.json'))
  end

  after do
    DeviceRegistry.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def add(**attrs) = store.add_entry({ entry_type: 'note', active: true, shared: true }.merge(attrs))

  let!(:note)     { add(title: 'The Road', public_description: "Mud.\nRain.", dm_description: 'Ambush ahead.') }
  let!(:scene)    { add(entry_type: 'scene', title: 'The Tavern', shared: false) }
  let!(:archived) { add(title: 'Old News', active: false) }
  let!(:players)  { add(title: 'My Diary', owner_id: 3) }
  let!(:creature) { add(entry_type: 'creature', creature_id: 2003, title: 'the Spy') }

  it 'is offered beside the Chapter tabs, behind a confirmation' do
    get '/notes', {}, host
    expect(last_response.body).to match(%r{<a href="/notes/session-summary"[^>]*confirm\([^>]*>Session Summary</a>\s*</nav>})
  end

  it 'lists the active DM Notes and Scenes, and the days around today' do
    get '/notes/session-summary', {}, host
    expect(last_response.status).to eq(200)
    body = last_response.body
    expect(body).to include('The Road', 'The Tavern', 'Ambush ahead.')
    expect(body).not_to include('Old News', 'My Diary', 'the Spy')
    expect(body.scan(/<option value="\d{4}-\d\d-\d\d"/).size).to eq(15)
    expect(body).to include(%(<option value="#{Date.today.iso8601}" selected>))
    expect(body).to include(%(name="entries[#{note}][shared]" value="1" checked))
    expect(body).not_to include(%(name="entries[#{scene}][shared]" value="1" checked))
  end

  it 'is not for players' do
    get '/notes/session-summary', {}, player
    expect(last_response.status).not_to eq(200)
    post '/chronicle/session-summary', { date: '2026-12-18' }, player
    expect(last_response.status).to eq(403)
    expect(store.list_sessions).to eq([])
  end

  it 'saves every row, files the selected ones and adds the Session Summary' do
    post '/chronicle/session-summary', {
      date: '2026-12-18', summary_public: 'A wet week.', summary_dm: 'They owe the innkeeper.',
      entries: {
        note.to_s  => { selected: '1', public_description: "Mud.\r\nRain.", dm_description: 'Ambush sprung.' },
        scene.to_s => { shared: '1', public_description: 'Smoke and song.', dm_description: '' },
        players.to_s => { selected: '1', shared: '1', public_description: 'x', dm_description: 'x' }
      }
    }, host
    expect(last_response).to be_redirect
    expect(last_response.headers['Location']).to end_with('/notes')

    expect(store.get_entry(note)).to include('active' => false, 'shared' => false,
                                             'public_description' => "Mud.\nRain.", 'dm_description' => 'Ambush sprung.')
    expect(store.get_entry(scene)).to include('active' => true, 'shared' => true, 'public_description' => 'Smoke and song.')
    expect(store.get_entry(players)).to include('active' => true, 'public_description' => '')

    session = store.list_sessions.fetch(0)
    expect(session).to include('date' => '2026-12-18', 'entry_ids' => [note])
    expect(store.get_entry(session['summary_entry_id'])).to include(
      'title' => 'Session Summary Friday December 18th', 'shared' => true, 'active' => false,
      'public_description' => 'A wet week.', 'dm_description' => 'They owe the innkeeper.'
    )

    get '/notes?chapter=all', {}, host
    expect(last_response.body.scan('Session: Friday December 18th').size).to eq(2)
  end

  it 'takes another date, and refuses none' do
    post '/chronicle/session-summary', { date: 'other', other_date: '2026-11-03' }, host
    expect(store.list_sessions.map { |x| x['date'] }).to eq(['2026-11-03'])
    post '/chronicle/session-summary', { date: 'other', other_date: '' }, host
    expect(last_response.status).to eq(400)
    expect(store.list_sessions.size).to eq(1)
  end
end
