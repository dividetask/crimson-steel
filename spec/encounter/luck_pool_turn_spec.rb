require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → Luck Points; turn_action_stub.md → Luck.
RSpec.describe "A Bard's Luck pool", type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('luck-pool') }
  let(:es) { Encounter.state }
  let(:dm_env) { { 'REMOTE_ADDR' => '127.0.0.1' } }

  def creature_id(name) = Creatures::Dataset.all.values.find { |r| r[:name] == name }[:id]
  def combatant(name) = es.combatants.find { |c| c[:creature_id].to_s == creature_id(name).to_s }
  def conditions(c) = Conditions.store.instance_for(c[:creature_id].to_s)
  def luck(c) = es.combatant(c[:id])[:luck_points]

  def steps(path)
    get path, {}, dm_env
    JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))['steps']
  end

  def luck_step_on_attack(source, attacker)
    steps("/encounter/attack_builder?attacker_id=#{attacker[:id]}").find { |st| st['key'] == "luck:#{source[:id]}" }
  end

  before do
    header 'Host', '127.0.0.1:4567'
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    ActionFlows.instance = ActionFlows.new
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'encounter.json'), creature_lookup: ->(id) { Creatures.lookup(id) },
          current_timestamp_fn: -> { { day_index: 0, round_of_day: 100 } }, rounds_per_day: 14_400
    )
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    @gnoll  = es.add_combatant(creature_id('Gnoll'))
    @pippin = es.add_combatant(creature_id('Pippin Hoofstride')) # a Bard who is nobody's Player Character
    es.start_combat
    es.set_phase('combat')
    @bard = combatant('Ash Windmere')
    @lira = combatant('Lira Duskmoor')
    40.times { break if es.acting_combatant_id == @bard[:id]; es.advance_turn }
    es.start_turn(@bard[:id])
    es.grant_luck(@bard[:id], 3)
  end

  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  describe 'at the start of its holder\'s next turn' do
    # Ends the Bard's turn, then every turn but the last before its next one.
    def to_the_eve_of_the_bards_turn
      es.advance_turn
      (es.turns_before(@bard[:id]).length - 1).times { es.advance_turn }
    end

    it 'is still there on every other turn of the round, and gone when the turn is started' do
      to_the_eve_of_the_bards_turn
      expect(luck(@bard)).to eq(3)
      expect(es.advance_turn).to eq(@bard[:id])
      expect(luck(@bard)).to eq(3)
      es.start_turn(@bard[:id])
      expect(luck(@bard)).to eq(0)
    end

    it 'is gone once the turn of a Bard who cannot act is started' do
      conditions(@bard).apply_named_effect('paralyzed', source_id: 'test:held', ends_on_round: 100_000)
      to_the_eve_of_the_bards_turn
      expect(luck(@bard)).to eq(3)
      expect(luck_step_on_attack(@bard, @gnoll)).to be_nil # it cannot react
      expect(es.advance_turn).to eq(@bard[:id])
      es.start_turn(@bard[:id])
      expect(luck(@bard)).to eq(0)
      # Freed afterwards, it has none of the old Luck to spend.
      conditions(@bard).remove_effects_by_prefix('test:')
      expect(es.creature_can_react?(@bard[:id])).to be true
      expect(luck_step_on_attack(@bard, @gnoll)).to be_nil
    end

    it 'is gone for a Bard who is Dying, and for one who is Dead' do
      max = Creatures.lookup(@bard[:creature_id]).max_hit_points
      conditions(@bard).apply_hit_point_damage(minor: max)
      expect(es.creature_dying?(@bard[:id])).to be true
      to_the_eve_of_the_bards_turn
      expect(es.advance_turn).to eq(@bard[:id])
      es.start_turn(@bard[:id])
      expect(luck(@bard)).to eq(0)

      es.grant_luck(@bard[:id], 2)
      conditions(@bard).apply_hit_point_damage(minor: max * 2)
      expect(es.creature_dead?(@bard[:id])).to be true
      es.combatants.length.times { es.advance_turn } # once round the order: past its place in it
      expect(luck(@bard)).to eq(0)
    end
  end

  describe 'is spent on any other creature\'s roll, whatever its side' do
    it 'on an enemy\'s action, a Player Character\'s and a Non-Player Character\'s: to inspire or to unsettle' do
      [@gnoll, @lira, @pippin].each do |actor|
        step = luck_step_on_attack(@bard, actor)
        expect(step).not_to be_nil, "no Luck step on #{actor[:name] || actor[:creature_id]}'s attack"
        expect(step.dig('luck', 'source')).to include('amount' => 3, 'penalty' => true, 'bard' => true)
        expect(step.dig('luck', 'targets').map { |t| t['roll_id'] }).to include('attacker', 'defender')
      end
    end

    it 'on a cast as on an attack: the caster\'s roll and the target\'s' do
      step = steps("/encounter/cast_builder?caster_id=#{@lira[:id]}").find { |st| st['key'] == "luck:#{@bard[:id]}" }
      expect(step.dig('luck', 'targets').map { |t| t['roll_id'] }).to eq(%w[caster target])
    end

    # A Reaction is not used on one's own action (author, 2026-12-08).
    it 'never in the Bard\'s own action: not on the Save against its own Spell' do
      own = steps("/encounter/cast_builder?caster_id=#{@bard[:id]}")
      expect(own).not_to be_empty
      expect(own.map { |st| st['key'] }).not_to include("luck:#{@bard[:id]}")
    end

    it 'by a Bard who is nobody\'s Player Character as well: on a Player Character\'s roll and an enemy\'s' do
      es.grant_luck(@pippin[:id], 2)
      [@lira, @gnoll].each do |actor|
        step = luck_step_on_attack(@pippin, actor)
        expect(step.dig('luck', 'source')).to include('amount' => 2, 'bard' => true)
      end
    end
  end
end
