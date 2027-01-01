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
    it 'replaces data/ in full, keeps the machine files, and restores' do
      issue = PendingIssues.find('001-gnolls')
      expect(issue.session).to eq('session_abc')
      PendingIssues.load!(issue, data_root: data, backup_root: backups)
      expect(Dir.children(data).sort).to eq(%w[devices.json encounter_data.json])
      expect(File.read(File.join(data, 'encounter_data.json'))).to eq('issue')
      expect(PendingIssues.backups(backup_root: backups).size).to eq(1)

      PendingIssues.restore!(data_root: data, backup_root: backups)
      expect(Dir.children(data).sort).to eq(%w[chronicle_data.json devices.json encounter_data.json])
      expect(File.read(File.join(data, 'encounter_data.json'))).to eq('live')
      expect(PendingIssues.backups(backup_root: backups)).to be_empty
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

    it 'loads the data' do
      header 'Host', 'localhost'
      post '/pending-issues/001-gnolls/load', {}, 'REMOTE_ADDR' => '127.0.0.1'
      expect(last_response.status).to eq(303)
      expect(File.read(File.join(data, 'encounter_data.json'))).to eq('issue')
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
