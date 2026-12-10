require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../../app'

# turn_action_stub.md → Start Turn; encounter_initiative_stub.md → Editing.
RSpec.describe "The DM's Encounter page", type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('start-turn') }
  let(:es) { Encounter.state }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  before do
    header 'Host', 'localhost'
    ActionFlows.instance = ActionFlows.new
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'encounter.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    es.add_combatant('2003')
    es.add_combatant('3')
    es.start_combat
    es.set_phase('combat')
    es.set_acting_combatant(wolf[:id])
  end

  def wolf = es.combatants.find { |c| c[:creature_id].to_s == '2003' }
  def lira = es.combatants.find { |c| c[:creature_id].to_s == '3' }
  def conditions(c) = Conditions.store.instance_for(c[:creature_id])

  def panel
    get '/encounter'
    expect(last_response.status).to eq(200)
    last_response.body[%r{<section class="turn-action".*?</section>}m]
  end

  def bleed(c)
    conditions(c).inflict_affliction('bleeding', inflicter_tier: 1, delta: 3, current_round: es.current_abs_round - 1)
    @due = conditions(c).state.afflictions['bleeding'][:next_resolution_round]
  end

  def bleed_wolf = bleed(wolf)

  # Cured, or put off to the Round after the one it was due in.
  def save_rolled?(c)
    entry = conditions(c).state.afflictions['bleeding']
    entry.nil? || entry[:next_resolution_round] == @due + 1
  end

  describe 'before the turn is started' do
    it 'shows Start Turn and none of the actions' do
      expect(panel).to include('action="/encounter/start_turn"')
      expect(panel).not_to include('ta-actions-menu')
    end

    it 'still shows the saves that are due' do
      bleed_wolf
      expect(panel).to match(/Bleeding/i)
      expect(panel).to include('action="/encounter/start_turn"')
    end
  end

  describe 'Start Turn' do
    it 'begins the turn: the Combat Pool is filled and the actions are shown' do
      post '/encounter/start_turn'
      expect(es.turn_started?(wolf[:id])).to be true
      expect(es.combat_pool_remaining(wolf[:id])).to eq(es.get_combat_pool(wolf[:id]))
      expect(panel).to include('ta-actions-menu')
      expect(panel).not_to include('action="/encounter/start_turn"')
    end

    it 'rolls the saves nobody rolled, and shows them no more' do
      bleed_wolf
      post '/encounter/start_turn'
      expect(save_rolled?(wolf)).to be true
      expect(panel).not_to match(/Bleeding/i)
    end

    it 'is not asked of a Combatant that has acted, when the DM steps back to it' do
      post '/encounter/start_turn'
      post '/encounter/advance_turn'
      post '/encounter/set_acting', combatant_id: wolf[:id]
      expect(panel).to include('ta-actions-menu')
      expect(panel).not_to include('action="/encounter/start_turn"')
    end

    it 'is asked when the DM picks a Combatant that has not acted' do
      post '/encounter/start_turn'
      post '/encounter/set_acting', combatant_id: lira[:id]
      expect(es.turn_started?(lira[:id])).to be false
      expect(es.combat_pool_remaining(lira[:id])).to eq(0)
      expect(panel).to include('action="/encounter/start_turn"')
    end

    it 'rolls the saves of a turn that is ended without having been started' do
      bleed_wolf
      expect(save_rolled?(wolf)).to be false
      post '/encounter/advance_turn'
      expect(save_rolled?(wolf)).to be true
    end

    it 'rolls the saves of a creature whose turn is passed over' do
      post '/encounter/start_turn'
      es.add_condition(lira[:id], 'paralyzed')
      bleed(lira)
      post '/encounter/advance_turn'
      expect(es.acting_combatant_id).to eq(wolf[:id])
      expect(save_rolled?(lira)).to be true
    end

    it 'is the DM\'s alone' do
      post '/encounter/start_turn', {}, 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_HOST' => '192.168.1.10:4567'
      expect(es.turn_started?(wolf[:id])).to be false
    end
  end

  describe 'what a Combatant has left, set by hand' do
    def set(field, value, id: lira[:id]) = post('/encounter/set_resource', combatant_id: id, field: field, value: value)

    it 'sets the Combat Pool, within what the Combatant has' do
      pool = es.get_combat_pool(lira[:id])
      set('pool', 2)
      expect(es.combat_pool_remaining(lira[:id])).to eq(2)
      set('pool', pool + 5)
      expect(es.combat_pool_remaining(lira[:id])).to eq(pool)
      set('pool', -3)
      expect(es.combat_pool_remaining(lira[:id])).to eq(0)
    end

    it 'sets the Mana that is left' do
      max = Creatures.lookup(lira[:creature_id]).max_mana
      set('mana', max - 1)
      expect(conditions(lira).state.mana_spent).to eq(1)
      set('mana', max + 10)
      expect(conditions(lira).state.mana_spent).to eq(0)
      set('mana', 0)
      expect(conditions(lira).state.mana_spent).to eq(max)
    end

    it 'sets the magic toxicity' do
      set('toxicity', 4)
      expect(conditions(lira).state.magic_toxicity).to eq(4)
      set('toxicity', -2)
      expect(conditions(lira).state.magic_toxicity).to eq(0)
    end

    it 'refuses anything else, and a player' do
      set('hp', 3)
      expect(last_response.status).to eq(422)
      set('pool', 'lots')
      expect(last_response.status).to eq(422)
      post '/encounter/set_resource', { combatant_id: lira[:id], field: 'toxicity', value: 9 },
           'REMOTE_ADDR' => '192.168.1.50', 'HTTP_HOST' => '192.168.1.10:4567'
      expect(conditions(lira).state.magic_toxicity).to eq(0)
    end

    it 'is offered in the tracker by a double-click' do
      get '/encounter'
      row = last_response.body[/<tr class="initiative-row[^>]*data-combatant-id="#{lira[:id]}".*?<\/tr>/m]
      %w[mana toxicity pool].each { |f| expect(row).to include(%(data-field="#{f}")) }
    end
  end
end
