require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# conditions_design.md → Pass Time: timed Effects end as the game clock
# passes them, in a fight or out of one.
RSpec.describe 'Time passing for timed Effects', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('time-passing') }
  let(:dm_env) { { 'REMOTE_ADDR' => '127.0.0.1' } }
  let(:es) { Encounter.state }
  let(:pcs) { Creatures.player_controlled.to_a }
  let(:fighter) { pcs[0][:id].to_s }
  let(:bystander) { 'bystander-1' }

  before do
    header 'Host', '127.0.0.1:4567'
    @chronicle_was = Chronicle.store
    Chronicle.store = Chronicle::Store.new({ 'timestamp' => { 'day_index' => 3, 'round_of_day' => 1000 } },
                                           data_path: File.join(tmp, 'chronicle.json'))
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    ActionFlows.instance = ActionFlows.new
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'encounter.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    es.reconcile_pcs(pcs.map { |c| c[:id] })
  end

  after do
    Chronicle.store = @chronicle_was
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def now = es.current_abs_round
  def conditions(id) = Conditions.store.instance_for(id)
  def names(id) = conditions(id).active_effect_names

  def wait(rounds)
    post '/chronicle/advance-time', { rounds: rounds }, dm_env
    expect(last_response.status).to eq(302)
  end

  # A bonus on the clock (Divine Favor, "rank minutes") and a Condition counted in turns.
  def bless(id, rounds:)
    conditions(id).apply_effect(target_key: 'attack', bonus_type: 'Luck', amount: 1,
                                source_id: "spell:favor:#{id}", ends_on_round: now + rounds)
  end

  def bonuses(id) = conditions(id).state.effects.map { |e| e[:source_id] }

  describe 'outside a fight' do
    it 'ends an Effect on the clock once the clock reaches its end' do
      bless(fighter, rounds: 10)
      wait(9)
      expect(bonuses(fighter)).to eq(["spell:favor:#{fighter}"])
      wait(1)
      expect(bonuses(fighter)).to eq([])
    end

    it 'counts each Round as a turn for a Condition timed in turns' do
      conditions(fighter).apply_named_effect('dazzled', source_id: 'spell:flash', turns: 3)
      wait(2)
      expect(names(fighter)).to include('dazzled')
      wait(1)
      expect(names(fighter)).not_to include('dazzled')
    end

    it 'leaves an Effect with no end' do
      conditions(fighter).apply_named_effect('dazzled', source_id: 'dm:set')
      wait(5000)
      expect(names(fighter)).to include('dazzled')
    end

    it 'reaches every Creature with Conditions, in the tracker or not' do
      bless(bystander, rounds: 5)
      wait(5)
      expect(bonuses(bystander)).to eq([])
    end

    it 'follows the clock wherever it is moved from' do
      bless(fighter, rounds: 1)
      post '/dm/round/next', {}, dm_env
      expect(bonuses(fighter)).to eq([])

      bless(fighter, rounds: 50)
      post '/chronicle/rest-night', {}, dm_env
      expect(bonuses(fighter)).to eq([])
    end

    it 'takes an expired Zone with it' do
      Conditions.store.create_zone_effect(source_id: 'encounter:zone:Web:1', atlas_zone_id: nil, ends_on_round: now + 3)
      wait(3)
      expect(Conditions.store.list_zone_effects).to eq([])
    end

    it 'ends a timed channel, with what its cast laid' do
      mine = es.combatants.first
      es.begin_concentration(mine[:id], spell_name: 'Spiritual Weapon', source: 'encounter:cast:Spiritual Weapon@1',
                                        spell_tier: 1, cast_skill: 'invocation', mode: 'auto',
                                        reservoir_reset: 'persistent', expires_on_round: now + 4)
      conditions(mine[:creature_id]).apply_named_effect('dazzled', source_id: 'encounter:cast:Spiritual Weapon@1:dazzled')
      wait(3)
      expect(es.combatant(mine[:id])[:concentration].size).to eq(1)
      wait(1)
      expect(es.combatant(mine[:id])[:concentration]).to eq([])
      expect(names(mine[:creature_id])).not_to include('dazzled')
    end
  end

  describe 'in a fight' do
    before do
      es.start_combat
      es.set_phase('combat')
    end

    it 'leaves a Combatant\'s Effects to the start of its own turn' do
      bless(fighter, rounds: 2)
      wait(2)
      expect(bonuses(fighter)).to eq(["spell:favor:#{fighter}"])
      mine = es.combatants.find { |c| c[:creature_id].to_s == fighter }
      es.begin_turn_for(mine[:id])
      expect(bonuses(fighter)).to eq([])
    end

    it 'still ends them for a Creature that is not in it' do
      bless(bystander, rounds: 2)
      wait(2)
      expect(bonuses(bystander)).to eq([])
    end

    it 'ends what the clock has passed once the fight is over' do
      bless(fighter, rounds: 2)
      Chronicle.store.advance_time(rounds: 2)
      post '/encounter/end_combat', {}, dm_env
      expect(bonuses(fighter)).to eq([])
    end
  end

  # conditions_design.md → Regeneration.
  describe 'Regeneration' do
    let(:troll) { Creatures::Dataset.all.values.find { |r| r[:name] == 'Troll' }[:id].to_s }
    let(:hour) { Timekeeping.rounds_per_day / 24 }

    def majors(id) = conditions(id).state.hp_damage[:major].to_i

    before do
      expect(Creatures.lookup(troll).has_ability('regeneration')).to be(true)
      conditions(troll).apply_hit_point_damage(major: 5)
      conditions(fighter).apply_hit_point_damage(major: 5)
    end

    it 'mends a Major for each hour a wait covers' do
      wait(hour - 1)
      expect(majors(troll)).to eq(5)
      wait(1)
      expect(majors(troll)).to eq(4)
      wait(2 * hour)
      expect(majors(troll)).to eq(2)
    end

    it 'mends through a night\'s rest' do
      post '/chronicle/rest-night', {}, dm_env
      expect(majors(troll)).to eq(0)
    end

    it 'mends when the clock is set forward' do
      date = Timekeeping.calendar_date(3)
      post '/chronicle/set-time', { year: date[:year], month: date[:month], day: date[:day_of_month], hour: 12, minute: 0 }, dm_env
      expect(last_response.status).to eq(302)
      expect(majors(troll)).to be < 5
    end

    it 'counts on from where the last wait left it' do
      wait(hour / 2)
      wait(hour / 2)
      expect(majors(troll)).to eq(4)
      wait(hour - 1)
      expect(majors(troll)).to eq(4)
    end

    it 'is due within the hour again after the clock is set back' do
      wait(hour)
      expect(majors(troll)).to eq(4)
      date = Timekeeping.calendar_date(1)
      post '/chronicle/set-time', { year: date[:year], month: date[:month], day: date[:day_of_month], hour: 12, minute: 0 }, dm_env
      expect(majors(troll)).to eq(4)
      wait(hour)
      expect(majors(troll)).to eq(3)
    end

    it 'mends nothing for a Creature that does not regenerate' do
      wait(3 * hour)
      expect(majors(fighter)).to eq(5)
    end

    it 'leaves a Combatant to its own turns' do
      wait(1) # its hours are counted from here
      mine = es.add_combatant(troll)
      es.start_combat
      es.set_phase('combat')
      wait(hour)
      expect(majors(troll)).to eq(5)
      es.begin_turn_for(mine[:id])
      expect(majors(troll)).to eq(4)
    end
  end
end
