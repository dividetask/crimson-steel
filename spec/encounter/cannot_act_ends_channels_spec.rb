require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → Concentration enforcement → Cannot act.
RSpec.describe 'A caster who cannot act channels nothing and casts nothing', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('cannot-act') }
  let(:es) { Encounter.state }
  let(:dm_env) { { 'REMOTE_ADDR' => '127.0.0.1' } }

  def creature_id(name) = Creatures::Dataset.all.values.find { |r| r[:name] == name }[:id]
  def combatant(name) = es.combatants.find { |c| c[:creature_id].to_s == creature_id(name).to_s }
  def conditions(c) = Conditions.store.instance_for(c[:creature_id].to_s)
  def held(c) = es.combatant(c[:id])[:concentration].map { |e| e[:spell_name] }
  def held_by_the_hold?(c) = conditions(c).active_effect_names.include?('paralyzed')

  # One Entry of each kind: a hold kept up by hand, a conjured weapon that
  # strikes by itself, an illusion on the clock. The hold has paralyzed +target+.
  def channel_three(caster, target)
    es.begin_concentration(caster[:id], spell_name: 'Call of Kali Ma', source: 'spells:kali', spell_tier: 2,
                                        cast_skill: 'invocation', mode: 'maintain', reservoir_reset: 'per_turn')
    es.begin_concentration(caster[:id], spell_name: 'Spiritual Weapon', source: 'spells:weapon', spell_tier: 2,
                                        cast_skill: 'invocation', mode: 'auto', reservoir_reset: 'persistent',
                                        expires_on_round: 5_000)
    es.begin_concentration(caster[:id], spell_name: 'Phantasmal Speech', source: 'spells:phantasm', spell_tier: 1,
                                        cast_skill: 'arcana', mode: 'maintain', reservoir_reset: 'per_turn',
                                        expires_on_round: 5_000)
    conditions(target).apply_named_effect('paralyzed', source_id: 'spells:kali:paralyzed')
  end

  # A Long Cast on the clock, with the `casting` Condition it lays.
  def begin_cast(caster)
    es.begin_long_cast(caster[:id], spell_name: 'Whisper to Spirits', source: 'spell:Whisper to Spirits', spell_tier: 0,
                                    cast_skill: 'perform_oratory', ends_on_round: 270)
  end

  def casting?(c) = conditions(c).active_effect_names.include?('casting')

  def lay(combatant, name)
    post '/encounter/conditions/add', { combatant_id: combatant[:id], name: name }, dm_env
    expect(last_response.status).to be < 400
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
    @caster = combatant('Lira Duskmoor')
    @other  = combatant('Ash Windmere')
  end

  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  describe 'in a fight' do
    before do
      es.start_combat
      es.set_phase('combat')
      channel_three(@caster, @gnoll)
      es.begin_concentration(@other[:id], spell_name: 'Mage Hand', source: 'spells:hand', spell_tier: 0,
                                          cast_skill: 'arcana', mode: 'maintain', reservoir_reset: 'per_turn')
    end

    it 'ends all of it with the Condition that takes its actions away, and what the casts laid' do
      expect(held_by_the_hold?(@gnoll)).to be true
      lay(@caster, 'paralyzed')
      expect(held(@caster)).to be_empty
      expect(held_by_the_hold?(@gnoll)).to be false
    end

    it 'leaves the channels of everyone who can still act' do
      lay(@caster, 'paralyzed')
      expect(held(@other)).to eq(['Mage Hand'])
    end

    it 'leaves a caster whose Condition lets it act: stunned, distracted' do
      lay(@caster, 'stunned')
      lay(@caster, 'distracted')
      expect(conditions(@caster).active_effect_names).to include('stunned', 'distracted')
      expect(held(@caster)).to eq(['Call of Kali Ma', 'Spiritual Weapon', 'Phantasmal Speech'])
      expect(held_by_the_hold?(@gnoll)).to be true
    end

    it 'ends it for a caster who is Dying, at the turn that follows when nothing was posted' do
      conditions(@caster).apply_hit_point_damage(minor: Creatures.lookup(@caster[:creature_id]).max_hit_points)
      expect(es.creature_dying?(@caster[:id])).to be true
      es.advance_turn
      expect(held(@caster)).to be_empty
      expect(held_by_the_hold?(@gnoll)).to be false
    end

    it 'ends it for a caster who is Dead' do
      conditions(@caster).apply_hit_point_damage(minor: Creatures.lookup(@caster[:creature_id]).max_hit_points * 3)
      expect(es.creature_dead?(@caster[:id])).to be true
      expect(es.end_channels_and_casts_of_those_who_cannot_act.map { |e| e[:spell_name] })
        .to eq(['Call of Kali Ma', 'Spiritual Weapon', 'Phantasmal Speech'])
      expect(held(@caster)).to be_empty
    end

    it 'gives nothing back to a caster who can act again' do
      lay(@caster, 'paralyzed')
      post '/encounter/conditions/remove', { combatant_id: @caster[:id], name: 'paralyzed' }, dm_env
      expect(es.creature_can_act?(@caster[:id])).to be true
      expect(held(@caster)).to be_empty
    end

    # encounter_design.md → Long Cast → Stopping (author, 2026-12-08).
    describe 'a Long Cast' do
      before do
        begin_cast(@caster)
        begin_cast(@other)
      end

      it 'is stopped with the Condition that takes its caster\'s actions away, and `casting` lifted' do
        expect(casting?(@caster)).to be true
        lay(@caster, 'paralyzed')
        expect(es.casting?(@caster[:id])).to be false
        expect(casting?(@caster)).to be false
        expect(es.casting?(@other[:id])).to be true
        expect(casting?(@other)).to be true
      end

      it 'goes on for a caster who is stunned, until the turn it cannot maintain it in' do
        lay(@caster, 'stunned')
        expect(es.casting?(@caster[:id])).to be true
      end

      it 'is named with the channels in what ended' do
        conditions(@caster).apply_hit_point_damage(minor: Creatures.lookup(@caster[:creature_id]).max_hit_points)
        ended = es.end_channels_and_casts_of_those_who_cannot_act
        expect(ended.map { |e| e[:spell_name] }).to eq(['Call of Kali Ma', 'Spiritual Weapon', 'Phantasmal Speech', 'Whisper to Spirits'])
        expect(ended.last).to include(combatant_id: @caster[:id], kind: :casting)
      end

      it 'does not come back when its caster can act again' do
        lay(@caster, 'paralyzed')
        post '/encounter/conditions/remove', { combatant_id: @caster[:id], name: 'paralyzed' }, dm_env
        expect(es.casting?(@caster[:id])).to be false
      end
    end
  end

  it 'ends it outside a fight as well, a Long Cast on the clock with it' do
    channel_three(@caster, @gnoll)
    begin_cast(@caster)
    lay(@caster, 'unconscious')
    expect(held(@caster)).to be_empty
    expect(held_by_the_hold?(@gnoll)).to be false
    expect(es.casting?(@caster[:id])).to be false
    expect(casting?(@caster)).to be false
  end
end
