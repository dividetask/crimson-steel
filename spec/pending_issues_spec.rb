require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

RSpec.describe 'Pending Issues', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp)     { Dir.mktmpdir('pending-issues') }
  let(:root)    { File.join(tmp, 'pending_issues') }
  let(:data)    { File.join(tmp, 'data') }
  let(:backups) { File.join(tmp, 'backups') }
  after { FileUtils.remove_entry(tmp) }

  def write(path, text)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, text)
  end

  before do
    write(File.join(root, '001-gnolls', 'issue.yml'), "title: Gnoll combat\nsession: session_abc\ntest: Switch sheets\n")
    write(File.join(root, '001-gnolls', 'data', 'encounter_data.json'), 'issue')
    write(File.join(data, 'encounter_data.json'), 'live')
    write(File.join(data, 'chronicle_data.json'), 'live')
    write(File.join(data, 'devices.json'), 'devices')
    stub_const('PendingIssues::ROOT', root)
    stub_const('PendingIssues::BACKUP_ROOT', backups)
    allow(DataDir).to receive(:root).and_return(data)
    allow(PendingIssues).to receive(:reload!)
  end

  describe PendingIssues do
    def load(id) = PendingIssues.load!(PendingIssues.find(id), data_root: data, backup_root: backups)
    def restore = PendingIssues.restore!(data_root: data, backup_root: backups)
    def loaded = PendingIssues.loaded(backup_root: backups)
    def live_copy(file) = File.read(File.join(backups, 'live', file))

    before do
      write(File.join(root, '002-wands', 'issue.yml'), "title: Wands\nsession: session_def\ntest: Cast\n")
      write(File.join(root, '002-wands', 'data', 'encounter_data.json'), 'wands')
    end

    it 'replaces data/ in full, keeps the machine files, and restores' do
      expect(PendingIssues.find('001-gnolls').session).to eq('session_abc')
      expect(loaded).to be_nil
      load('001-gnolls')
      expect(Dir.children(data).sort).to eq(%w[devices.json encounter_data.json])
      expect(File.read(File.join(data, 'encounter_data.json'))).to eq('issue')
      expect(loaded).to include(id: '001-gnolls')
      expect(Dir.children(File.join(backups, 'live')).sort).to eq(%w[.loaded chronicle_data.json encounter_data.json])

      expect(restore).to include(id: '001-gnolls')
      expect(Dir.children(data).sort).to eq(%w[chronicle_data.json devices.json encounter_data.json])
      expect(File.read(File.join(data, 'encounter_data.json'))).to eq('live')
      expect(loaded).to be_nil
      expect(Dir.children(backups)).to be_empty
    end

    it 'backs the live campaign up once: a second load drops the first set-up, one Restore brings the campaign back' do
      load('001-gnolls')
      write(File.join(data, 'encounter_data.json'), 'played on the set-up')
      load('002-wands')
      expect(File.read(File.join(data, 'encounter_data.json'))).to eq('wands')
      expect(live_copy('encounter_data.json')).to eq('live')
      expect(loaded).to include(id: '002-wands')
      expect(Dir.children(backups)).to eq(%w[live])

      restore
      expect(File.read(File.join(data, 'encounter_data.json'))).to eq('live')
      expect(File.read(File.join(data, 'chronicle_data.json'))).to eq('live')
    end

    it 'restores nothing while no set-up is loaded' do
      expect(restore).to be_nil
      expect(File.read(File.join(data, 'encounter_data.json'))).to eq('live')
    end

    it 'never takes a backup cut short, or any other folder, for the live campaign' do
      write(File.join(backups, 'live.partial', 'encounter_data.json'), 'half')
      write(File.join(backups, 'notes', 'encounter_data.json'), 'mine')
      expect(loaded).to be_nil
      expect(restore).to be_nil
      load('001-gnolls')
      expect(live_copy('encounter_data.json')).to eq('live')
      expect(Dir.exist?(File.join(backups, 'live.partial'))).to be false
    end

    it 'never writes over the live backup' do
      load('001-gnolls')
      expect { PendingIssues.backup_live!(data_root: data, backup_root: backups) }.to raise_error(ArgumentError)
      expect(live_copy('encounter_data.json')).to eq('live')
    end

    context 'with backups of the version that made one per load' do
      let(:first)  { '20261230-101500-001-gnolls' }
      let(:second) { '20261231-093000-002-wands' }

      before do
        write(File.join(backups, first, 'encounter_data.json'), 'campaign')
        write(File.join(backups, second, 'encounter_data.json'), 'gnolls, played')
        write(File.join(data, 'encounter_data.json'), 'wands, played')
      end

      it 'lists them oldest first and loads nothing until none is left' do
        expect(PendingIssues.earlier_backups(backup_root: backups)).to eq([first, second])
        expect { load('001-gnolls') }.to raise_error(PendingIssues::EarlierBackups)
        expect(File.read(File.join(data, 'encounter_data.json'))).to eq('wands, played')
        expect(Dir.children(backups).sort).to eq([first, second])
      end

      it 'restores the one the DM names and removes only that one' do
        expect(PendingIssues.restore_earlier!(first, data_root: data, backup_root: backups)).to eq(first)
        expect(File.read(File.join(data, 'encounter_data.json'))).to eq('campaign')
        expect(PendingIssues.earlier_backups(backup_root: backups)).to eq([second])
        expect(PendingIssues.delete_earlier!(second, backup_root: backups)).to eq(second)
        expect(File.read(File.join(data, 'encounter_data.json'))).to eq('campaign')
        load('001-gnolls')
        expect(live_copy('encounter_data.json')).to eq('campaign')
      end

      it 'touches nothing for a name that is not in the list' do
        load_live = File.join(backups, 'live')
        write(File.join(load_live, 'encounter_data.json'), 'kept')
        ['live', '../data', "#{first}/..", 'nope', ''].each do |name|
          expect(PendingIssues.restore_earlier!(name, data_root: data, backup_root: backups)).to be_nil
          expect(PendingIssues.delete_earlier!(name, backup_root: backups)).to be_nil
        end
        expect(File.read(File.join(data, 'encounter_data.json'))).to eq('wands, played')
        expect(File.read(File.join(load_live, 'encounter_data.json'))).to eq('kept')
        expect(PendingIssues.earlier_backups(backup_root: backups)).to eq([first, second])
      end
    end
  end

  def dm_get(path)
    header 'Host', 'localhost'
    get path, {}, 'REMOTE_ADDR' => '127.0.0.1'
  end

  context 'on development' do
    before { allow(ReleaseChannel).to receive(:development?).and_return(true) }

    it 'lists the issues and shows the menu item to the DM' do
      dm_get '/pending-issues'
      expect(last_response).to be_ok
      expect(last_response.body).to include('Gnoll combat', 'session_abc', 'href="/pending-issues"')
    end

    def dm_post(path)
      header 'Host', 'localhost'
      post path, {}, 'REMOTE_ADDR' => '127.0.0.1'
      expect(last_response.status).to eq(303)
    end

    it 'loads the data, says what is loaded, and restores the live campaign' do
      dm_get '/pending-issues'
      expect(last_response.body).not_to include('Restore live data')
      dm_post '/pending-issues/001-gnolls/load'
      expect(File.read(File.join(data, 'encounter_data.json'))).to eq('issue')
      dm_get '/pending-issues'
      expect(last_response.body).to include('Loaded: <strong>001-gnolls</strong>', 'Restore live data')
      dm_post '/pending-issues/restore'
      expect(File.read(File.join(data, 'encounter_data.json'))).to eq('live')
      dm_get '/pending-issues'
      expect(last_response.body).to include('The live campaign is back.')
      expect(last_response.body).not_to include('Restore live data')
    end

    it 'shows the earlier backups, and loads nothing until they are gone' do
      old = '20261230-101500-001-gnolls'
      write(File.join(backups, old, 'encounter_data.json'), 'campaign')
      dm_get '/pending-issues'
      expect(last_response.body).to include('Earlier backups', old, 'Load data</button>')
      expect(last_response.body).to match(/<button[^>]* disabled>Load data/)
      dm_post '/pending-issues/001-gnolls/load'
      expect(File.read(File.join(data, 'encounter_data.json'))).to eq('live')
      dm_post "/pending-issues/backups/#{old}/restore"
      expect(File.read(File.join(data, 'encounter_data.json'))).to eq('campaign')
      dm_get '/pending-issues'
      expect(last_response.body).not_to include('Earlier backups')
      dm_post '/pending-issues/001-gnolls/load'
      expect(File.read(File.join(data, 'encounter_data.json'))).to eq('issue')
    end

    it 'deletes an earlier backup without touching data/' do
      old = '20261230-101500-001-gnolls'
      write(File.join(backups, old, 'encounter_data.json'), 'campaign')
      dm_post "/pending-issues/backups/#{old}/delete"
      expect(Dir.exist?(File.join(backups, old))).to be false
      expect(File.read(File.join(data, 'encounter_data.json'))).to eq('live')
    end

    it 'sends a player away' do
      header 'Host', 'localhost'
      get '/pending-issues', {}, 'REMOTE_ADDR' => '192.168.1.50'
      expect(last_response.status).to eq(403)
    end
  end

  context 'on production' do
    before { allow(ReleaseChannel).to receive(:development?).and_return(false) }

    it 'has no page and no menu item' do
      dm_get '/pending-issues'
      expect(last_response.status).to eq(404)
      dm_get '/dm'
      expect(last_response.body).not_to include('href="/pending-issues"')
    end
  end

  it 'reads the channel from config/release_channel' do
    expect(ReleaseChannel.name).to eq('development')
  end
end
