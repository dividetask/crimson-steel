require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# A held Spell channeled from the phone (encounter_design.md → Channel a held Spell).
RSpec.describe 'Channeling a held Spell on the phone', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  HAND_KEY = 'cast:Mage Hand'.freeze
  HEAL = 'Heal Petty Wounds'.freeze

  let(:tmp) { Dir.mktmpdir('channel-phone') }
  # A caster trained in the Skill these Spells list (Arcana).
  let(:pc)  { Creatures.player_controlled.find { |c| c[:name] == 'Lira Duskmoor' } }
  let(:player_env) { { 'REMOTE_ADDR' => '192.168.1.50' } }
  let(:dm_env) { { 'REMOTE_ADDR' => '127.0.0.1', 'CONTENT_TYPE' => 'application/json' } }
  let(:es) { Encounter.state }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    PlayerRequests.instance = PlayerRequests.new
    DiceColors.instance_variable_set(:@instance, DiceColors.new(File.join(tmp, 'dice_colors.json')))
    ActionFlows.instance = ActionFlows.new
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'encounter.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    allow(CreatureSheet).to receive(:spells).and_wrap_original do |original, *args|
      original.call(*args) + [{ tier: 0, names: ['Mage Hand', HEAL] }]
    end
    allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for).and_return(dice_cap: 6, competency_modifier: nil)
    get '/api/hello', {}, player_env
    DeviceRegistry.instance.assign_character(rack_mock_session.cookie_jar['crimson_device_id'], pc[:id])
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    es.start_combat
    es.set_phase('combat')
    @mine = es.combatants.find { |c| c[:creature_id].to_s == pc[:id].to_s }
    @other = es.combatants.find { |c| c[:id] != @mine[:id] }
    es.set_acting_combatant(@mine[:id])
    es.begin_turn_for(@mine[:id])
  end

  after do
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def options
    get '/api/initiative', {}, player_env
    JSON.parse(last_response.body)['options']
  end

  def option(key) = options.find { |o| o['key'] == key }

  def ask(key = HAND_KEY, **more)
    post '/api/turn/requests', JSON.generate({ key: key }.merge(more)),
         player_env.merge('CONTENT_TYPE' => 'application/json')
    JSON.parse(last_response.body)
  end

  # The DM commits a cast: +spell+ is the Spell, or the key of a held cast's channel.
  def dm_commits(spell, flow: nil, successes: 0, targets: [@other[:id]])
    post '/encounter/resolve_cast', JSON.generate(
      { commit: true, spell_name: spell, spell: { name: spell },
        caster: { id: @mine[:id], dice: 4, speed: 0, successes: successes },
        targets: targets.map { |id| { id: id } } }.merge(flow ? { flow_id: flow.id } : {})
    ), dm_env
    JSON.parse(last_response.body)
  end

  def flow_of(out)
    expect(out['ok']).to be(true), out.inspect
    ActionFlows.instance.find(out['flow']['flow_id'])
  end

  def next_turn
    es.apply_per_turn_cleanup(@mine[:id])
    es.begin_turn_for(@mine[:id])
  end

  def held(name = nil) = es.combatant(@mine[:id])[:concentration].select { |e| name.nil? || e[:spell_name] == name }
  def channel_of(entry) = "channel:#{entry[:id]}"
  def applied(out) = out['targets'].map { |t| [t['id'], t['applied'].map { |a| a['kind'] }] }

  describe 'held as Concentration' do
    before do
      # A Spell that rolls nothing is cast as it is asked for: no approval (author, 2026-12-18).
      expect(flow_of(ask(dice: 4)).status).to eq('done')
      expect(held('Mage Hand').size).to eq(1)
      next_turn
      @key = channel_of(held('Mage Hand').first)
    end

    it 'has its own channel beside the Spell: a Main Action for no Mana' do
      expect(option("cast:#{@key}")).to include('label' => 'Mage Hand (channel)', 'name' => 'Mage Hand (channel)',
                                                 'kind' => 'cast', 'mana_cost' => 0, 'category' => 'main', 'target' => 'self')
      expect(option(HAND_KEY)).to include('label' => 'Cast: Mage Hand')
    end

    it 'goes on when channeled, touching nobody' do
      flow = flow_of(ask("cast:#{@key}", dice: 4))
      out = dm_commits(@key, flow: flow)
      expect(out).to include('channeled' => true, 'mana_spent' => 0, 'targets' => [])
      expect(flow.outcome).to end_with(' channels Mage Hand.')
      next_turn
      expect(held('Mage Hand').size).to eq(1)
    end

    it 'ends at the end of a turn it was not channeled' do
      next_turn
      expect(held).to eq([])
    end

    it 'cast again is a second cast, with a channel of its own' do
      out = dm_commits('Mage Hand')
      expect(out).not_to include('channeled')
      expect(held('Mage Hand').size).to eq(2)
      names = options.select { |o| o['key'].start_with?('cast:channel:') }.map { |o| o['name'] }
      expect(names).to eq(['Mage Hand (channel 1)', 'Mage Hand (channel 2)'])
    end

    it 'cannot be channeled once it has ended' do
      next_turn
      expect(dm_commits(@key)).to include('ok' => false, 'error' => 'that Spell is no longer held')
    end
  end

  describe 'a channel whose effect scales with the check (Heal)' do
    before do
      allow_any_instance_of(Creatures::Accessor).to receive(:ranks_for).and_return(4) # its "rank turns" outlast a turn
    end

    it 'heals at each cast, whatever is being channeled' do
      first = dm_commits(HEAL, successes: 2)
      expect(applied(first)).to eq([[@other[:id], %w[heal bleed_reduction]]])
      next_turn
      again = dm_commits(HEAL, successes: 2)
      expect(again).not_to include('channeled')
      expect(applied(again)).to eq([[@other[:id], %w[heal bleed_reduction]]])
      expect(held(HEAL).size).to eq(2)
    end

    it 'channeled, only reduces the bleeding of the creature it was cast on' do
      dm_commits(HEAL, successes: 2)
      next_turn
      key = channel_of(held(HEAL).first)
      expect(option("cast:#{key}")).to include('name' => "#{HEAL} (channel: #{tracker_name(@other)})", 'target' => 'held')
      # Whoever the page names, the channel is on the cast's own target.
      out = dm_commits(key, successes: 3, targets: [@mine[:id]])
      expect(out).to include('channeled' => true, 'mana_spent' => 0)
      expect(applied(out)).to eq([[@other[:id], %w[bleed_reduction]]])
      expect(held(HEAL).size).to eq(1)
    end

    it 'is asked for from the phone with nobody named, and acts on its own target' do
      dm_commits(HEAL, successes: 2)
      next_turn
      key = channel_of(held(HEAL).first)
      flow = flow_of(ask("cast:#{key}", dice: 4))
      out = dm_commits(key, flow: flow, successes: 2, targets: [])
      expect(out).to include('channeled' => true)
      expect(applied(out)).to eq([[@other[:id], %w[bleed_reduction]]])
      expect(flow.outcome).to include('channels')
    end

    it 'acts on nobody once its target has left the tracker, and still goes on' do
      dm_commits(HEAL, successes: 2)
      next_turn
      key = channel_of(held(HEAL).first)
      es.remove_combatant(@other[:id])
      expect(option("cast:#{key}")).to include('name' => "#{HEAL} (channel)", 'target' => 'none')
      # Whoever the page names instead, nobody is acted on.
      out = dm_commits(key, successes: 2, targets: [@mine[:id]])
      expect(out).to include('channeled' => true, 'targets' => [])
      next_turn
      expect(held(HEAL).size).to eq(1)
    end

    it 'keeps the cast that was channeled and ends the one that was not' do
      dm_commits(HEAL, successes: 1)
      dm_commits(HEAL, successes: 1, targets: [@mine[:id]])
      next_turn
      kept, dropped = held(HEAL)
      dm_commits(channel_of(kept), successes: 1)
      next_turn
      expect(held(HEAL).map { |e| e[:id] }).to eq([kept[:id]])
      expect(option("cast:#{channel_of(dropped)}")).to be_nil
    end
  end

  def tracker_name(c) = Sinatra::Application.new!.send(:tracker_name, c)
end
