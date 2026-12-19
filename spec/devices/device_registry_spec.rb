require 'spec_helper'
require 'device_registry'
require 'tmpdir'
require 'json'

RSpec.describe DeviceRegistry do
  let(:tmpdir)    { Dir.mktmpdir('device-registry') }
  let(:data_path) { File.join(tmpdir, 'devices.json') }

  after { FileUtils.remove_entry(tmpdir) if File.exist?(tmpdir) }

  def registry
    DeviceRegistry.new(data_path)
  end

  describe 'a fresh registry' do
    it 'starts empty — no rows until a real device connects' do
      expect(registry.list).to eq([])
    end

    it 'does not write a file until something is recorded' do
      registry
      expect(File.exist?(data_path)).to be(false)
    end

    it 'records a device with a nil assignment and a last_seen stamp' do
      d = registry.touch('abc')
      expect(d['character_id']).to be_nil
      expect(d['last_seen']).to match(/\A\d{4}-\d\d-\d\dT/)
    end
  end

  describe '#touch' do
    it 'creates a record the first time a device is seen' do
      r = registry
      expect(r.find('abc')).to be_nil
      rec = r.touch('abc')
      expect(rec['device_id']).to eq('abc')
      expect(r.find('abc')).not_to be_nil
    end

    it 'records the browser User-Agent when one is supplied' do
      r = registry
      r.touch('abc', 'Mozilla/5.0 (iPad) Safari/605')
      expect(r.find('abc')['user_agent']).to eq('Mozilla/5.0 (iPad) Safari/605')
    end

    it 'leaves an existing User-Agent untouched on a request without one' do
      r = registry
      r.touch('abc', 'Mozilla/5.0 (iPad) Safari/605')
      r.touch('abc')
      expect(r.find('abc')['user_agent']).to eq('Mozilla/5.0 (iPad) Safari/605')
    end

    it 'updates last_seen on a returning device without duplicating it' do
      r = registry
      r.touch('abc')
      first = r.find('abc')['last_seen']
      sleep 0.01
      allow(Time).to receive(:now).and_return(Time.now + 60)
      r.touch('abc')
      expect(r.list.map { |d| d['device_id'] }.count('abc')).to eq(1)
      expect(r.find('abc')['last_seen']).not_to eq(first)
    end

    # data/devices.json is committed: a request must not change it.
    it 'keeps last_seen out of the file, and leaves the file alone on a returning request' do
      r = registry
      r.touch('abc', 'UA')
      saved = File.read(data_path)
      expect(saved).not_to include('last_seen')
      allow(Time).to receive(:now).and_return(Time.now + 60)
      r.touch('abc', 'UA')
      expect(File.read(data_path)).to eq(saved)
      r.touch('abc', 'UA 2')
      expect(File.read(data_path)).to include('UA 2')
    end
  end

  describe '#assign_character / #unassign_character' do
    it 'stores the assignment as an integer and reports it back' do
      r = registry
      r.touch('abc')
      r.assign_character('abc', '7')
      expect(r.character_id_for('abc')).to eq(7)
    end

    it 'creates the device when assigning one that has not been seen' do
      r = registry
      r.assign_character('never-seen', 3)
      expect(r.character_id_for('never-seen')).to eq(3)
    end

    it 'clears the assignment on unassign' do
      r = registry
      r.assign_character('abc', 7)
      r.unassign_character('abc')
      expect(r.character_id_for('abc')).to be_nil
    end

    it 'persists assignments across reloads' do
      registry.tap { |r| r.touch('abc'); r.assign_character('abc', 5) }
      expect(DeviceRegistry.new(data_path).character_id_for('abc')).to eq(5)
    end
  end

  describe 'a Character on one device' do
    it 'leaves the device that had it with none' do
      r = registry
      r.assign_character('old', 3)
      r.assign_character('other', 4)
      r.assign_character('new', 3)
      expect(r.character_id_for('old')).to be_nil
      expect(r.character_id_for('new')).to eq(3)
      expect(r.character_id_for('other')).to eq(4)
    end
  end

  describe 'records from before 2026-12-18' do
    def old_file(records)
      File.write(data_path, JSON.generate(records))
      registry
    end

    it 'drops the browsers once, keeping the app’s tablets and a DM device' do
      ua = 'Mozilla/5.0 (Linux; Android 16) Chrome/140'
      r = old_file([
        { 'device_id' => '0123456789abcdef', 'character_id' => 3, 'user_agent' => 'Dalvik/2.1.0 (Linux; U; Android 16)' },
        { 'device_id' => 'uuid-app', 'character_id' => nil, 'user_agent' => 'Dalvik/2.1.0 (Linux; U; Android 5.1.1)' },
        { 'device_id' => 'uuid-browser', 'character_id' => 4, 'user_agent' => ua },
        { 'device_id' => 'uuid-dm-browser', 'character_id' => nil, 'dm' => true, 'user_agent' => ua },
        { 'device_id' => 'fedcba9876543210', 'character_id' => nil, 'npcs' => true, 'user_agent' => nil }
      ])
      expect(r.list.map { |d| d['device_id'] })
        .to contain_exactly('0123456789abcdef', 'uuid-app', 'uuid-dm-browser', 'fedcba9876543210')
      expect(r.find('fedcba9876543210')).not_to include('npcs')
      expect(JSON.parse(File.read(data_path)).length).to eq(4)
    end

    it 'keeps every record written since, whatever it is' do
      r = registry
      r.touch('abc', 'Mozilla/5.0')
      expect(registry.find('abc')).not_to be_nil
    end
  end

  describe '#assign_dm' do
    it 'marks the device a DM device with no Character, across reloads' do
      r = registry
      r.assign_character('abc', 7)
      r.assign_dm('abc')
      expect(r.dm?('abc')).to be(true)
      expect(r.character_id_for('abc')).to be_nil
      expect(DeviceRegistry.new(data_path).dm?('abc')).to be(true)
    end

    it 'is undone by a Character, or by clearing the assignment' do
      r = registry
      r.assign_dm('abc')
      r.assign_character('abc', 7)
      expect(r.dm?('abc')).to be(false)
      r.assign_dm('abc')
      r.unassign_character('abc')
      expect(r.dm?('abc')).to be(false)
      expect(r.find('abc')).not_to have_key('dm')
    end

    it 'is false for a device never seen, and for records written before DM devices' do
      r = registry
      r.touch('old')
      expect(r.dm?('old')).to be(false)
      expect(r.dm?('never-seen')).to be(false)
    end

    it 'keeps a DM device when the unassigned ones are removed' do
      r = registry
      %w[dm-tablet stray played].each { |id| r.touch(id) }
      r.assign_dm('dm-tablet')
      r.assign_character('played', 3)
      expect(r.remove_unassigned).to eq(1)
      expect(r.list.map { |d| d['device_id'] }).to contain_exactly('dm-tablet', 'played')
    end

    it 'is one device: making another the DM device unassigns the first' do
      r = registry
      r.assign_dm('first')
      r.assign_dm('second')
      expect(r.dm?('first')).to be(false)
      expect(r.dm?('second')).to be(true)
    end

    it 'is claimed by a tablet only while there is none' do
      r = registry
      expect(r.claim_dm('first')).to be(true)
      expect(r.claim_dm('second')).to be(false)
      expect(r.dm?('second')).to be(false)
      expect(r.claim_dm('first')).to be(true)
    end

    it 'is carried over when the app adopts the record' do
      r = registry
      r.assign_dm('old-id')
      r.adopt('0123456789abcdef', from: 'old-id')
      expect(r.dm?('0123456789abcdef')).to be(true)
    end
  end

  describe '#list ordering' do
    it 'returns the most recently seen devices first' do
      r = registry
      base = Time.now
      allow(Time).to receive(:now).and_return(base)
      r.touch('old')
      allow(Time).to receive(:now).and_return(base + 120)
      r.touch('new')
      expect(r.list.first['device_id']).to eq('new')
    end

    it 'returns defensive copies that do not mutate the store' do
      r = registry
      r.touch('abc')
      r.list.find { |d| d['device_id'] == 'abc' }['character_id'] = 99
      expect(r.character_id_for('abc')).to be_nil
    end
  end

  describe 'malformed data' do
    it 'recovers from a non-array / corrupt JSON file as an empty registry' do
      File.write(data_path, 'not json at all')
      expect(registry.list).to eq([])
    end
  end
end
