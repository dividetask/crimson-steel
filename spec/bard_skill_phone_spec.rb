require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# A Bard picks which trained Perform Skill casts a Spell (encounter_design.md → A Bard's casting Skill).
RSpec.describe 'A Bard picks the Perform Skill on the phone', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  WORDS_KEY = 'cast:Biting Words'.freeze

  let(:tmp) { Dir.mktmpdir('bard-skill-phone') }
  let(:pc)  { Creatures.player_controlled.first }
  let(:player_env) { { 'REMOTE_ADDR' => '192.168.1.50' } }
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
    allow_any_instance_of(Creatures::Accessor).to receive(:trained_skills).and_wrap_original do |original, *args|
      original.call(*args) + ['perform_percussion']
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

  def option
    get '/api/initiative', {}, player_env
    JSON.parse(last_response.body)['options'].find { |o| o['key'] == WORDS_KEY }
  end

  def ask(**more)
    post '/api/turn/requests', JSON.generate({ key: WORDS_KEY, dice: 4, target_id: @other[:id] }.merge(more)),
         player_env.merge('CONTENT_TYPE' => 'application/json')
    JSON.parse(last_response.body)
  end

  def declared_dice(out)
    expect(out['ok']).to be(true), out.inspect
    ActionFlows.instance.find(out['flow']['flow_id']).prefill[:choices].to_h['dice']
  end

  it 'offers each trained Perform Skill' do
    expect(option['skills'].map { |s| s['key'] }).to contain_exactly('perform_dance', 'perform_percussion')
  end

  it 'casts with the Skill the player picks' do
    expect(declared_dice(ask(skill: 'perform_percussion'))).to eq('Biting Words|perform_percussion|4')
  end

  it 'refuses a Skill that is not offered' do
    expect(ask(skill: 'perform_sing')).to include('error' => 'unknown skill')
  end
end
