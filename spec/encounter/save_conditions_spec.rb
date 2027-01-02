require 'spec_helper'
require 'rack/test'
require 'json'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → Conditions on a turn → Conditions from a Save. Goes
# through the real POST /encounter/resolve_cast route, which reads the Save's
# `fail` / `success` outcomes off the resolved Variant.
RSpec.describe 'POST /encounter/resolve_cast — Conditions from a Save', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('save-cond') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature
    obj = Object.new
    obj.define_singleton_method(:tier) { 1 }
    obj.define_singleton_method(:attribute_value) { |_a| 18 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:max_mana) { 20 }
    obj.define_singleton_method(:max_hit_points) { 60 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { 'Caster' }
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    catalog = Conditions::Catalog.load
    @cond = Hash.new { |h, k| h[k] = Conditions::Instance.new(catalog: catalog) }
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'encounter.json'),
      creature_lookup: ->(_id) { creature }, conditions_for: ->(id) { @cond[id.to_s] }
    )
    @caster = Encounter.state.add_combatant('1')
    @target = Encounter.state.add_combatant('2')
  end

  # Cast +spell_name+ at the target, whose Save rolled +save+ Successes
  # against the caster's 2.
  def cast(spell_name, save:, commit: true)
    header 'Host', 'localhost'
    post '/encounter/resolve_cast', JSON.generate(
      commit: commit, spell_name: spell_name, spell: { name: spell_name, cast_competency: 0 },
      caster: { id: @caster[:id], dice: 4, speed: 0, successes: 2 },
      targets: [{ id: @target[:id], save: { successes: save } }]
    ), 'CONTENT_TYPE' => 'application/json', 'REMOTE_ADDR' => '127.0.0.1'
    expect(last_response.status).to eq(200), last_response.body
    JSON.parse(last_response.body)['targets'].first
  end

  def target_conditions = @cond['2'].active_conditions
  def wisdom(n) = allow_any_instance_of(Creatures::Accessor).to receive(:attribute_value).and_wrap_original { |m, a| a.to_s == 'wis' ? n : m.call(a) }

  describe 'the cold and lightning ladders' do
    def names = target_conditions.map { |c| c[:name] }

    it 'hampers a creature that Ice Ball deals enough damage to' do
      expect(cast('Ice Ball', save: 0)['outcome']).to eq('failed_save')
      expect(names).to eq(['hampered'])
      expect(target_conditions.first[:turns_left]).to eq(1)
    end

    it 'lays the spell\'s own effect on a fumble alone' do
      { 'Ice Ball' => 'partially_frozen', 'Ice Storm' => 'partially_frozen', 'Ball Lightning' => 'stunned',
        'Thunderstorm' => 'stunned', 'Sacred Orb' => 'dazzled' }.each do |spell, condition|
        { -1 => false, -2 => true }.each do |save, laid|
          @cond.clear
          cast(spell, save: save)
          expect(names.include?(condition)).to be(laid), "#{spell} #{save}"
        end
      end
    end

    it 'leaves what the damage type does out of the elemental spells' do
      { 'Electricity' => 'shock', 'Cold' => 'hampered' }.each do |series, effect|
        (0..3).each { |t| expect(Abilities.lookup(series, axis_index: t)['save'].to_s).not_to include(effect) }
      end
    end

    it 'shocks a creature that fails against Ball Lightning by a quarter of the damage' do
      out = cast('Ball Lightning', save: 0)
      dealt = out['applied'].find { |e| e['kind'] == 'damage' }['severity_map'].values.sum
      expect(dealt).to be >= 4
      expect(@cond['2'].state.shock).to eq(dealt / 4)
      expect(names).to eq([])
    end

    it 'adds the bonus against metal armor to the damage' do
      dealt = -> { cast('Ball Lightning', save: 0, commit: false)['applied'].find { |e| e['kind'] == 'damage' }['severity_map'].values.sum }
      allow(Equipment.instance).to receive(:metal_armor?).and_return(false, true)
      plain = dealt.call
      expect(dealt.call).to eq(plain + 1)
    end
  end

  it 'adds no default damage to the damage Call of Kali Ma writes in its Save' do
    [0, 5].each { |save| expect(cast('Call of Kali Ma', save: save)['applied'].to_a.map { |e| e['kind'] }).not_to include('damage') }
  end

  it 'lays the fail Condition for the Spell\'s turns on a target that fails' do
    out = cast('Giggles', save: 0) # fail: distracted, duration: 1 turn
    expect(out['outcome']).to eq('failed_save')
    expect(out['applied']).to eq([{ 'kind' => 'effect', 'name' => 'distracted', 'turns' => 1 }])
    expect(target_conditions).to eq([{ name: 'distracted', turns_left: 1 }])
  end

  it 'lays nothing on a target that saves' do
    expect(cast('Giggles', save: 5)['outcome']).to eq('saved_negated')
    expect(target_conditions).to eq([])
  end

  it 'halves Harm on a target that saves, and lands all of its toxicity' do
    full = cast('Lesser Harm', save: 0, commit: false)
    expect(full['outcome']).to eq('failed_save')
    expect(full['applied'].first['severity_map']).to eq('minor' => 4, 'moderate' => 2)
    expect(full['applied'].map { |e| e['kind'] }).to eq(['damage']) # no bleeding
    out = cast('Lesser Harm', save: 5)
    expect(out['applied'].first['severity_map']).to eq('minor' => 2, 'moderate' => 1)
    expect(out['outcome']).to eq('saved_halved')
    expect(out['applied'].first['amount']).to eq(full['applied'].first['amount'] / 2)
    expect(@cond['2'].state.magic_toxicity).to eq(5)
  end

  it 'lays every Condition of a list outcome (a laughing fit is stunned and prone)' do
    cast('Hideous Laughter', save: 0) # fail: [stunned, prone], duration: rank turns
    expect(target_conditions.map { |c| c[:name] }).to eq(%w[stunned prone])
    expect(target_conditions.map { |c| c[:turns_left] }.uniq).to eq([4]) # rank = casting Skill ranks
    expect(@cond['2'].free_saves.map { |f| f[:conditions].map { |c| c[:name] } }).to eq([%w[stunned]])
  end

  describe 'other results above a score (`above`: Lesser Paralyze, Wisdom 10)' do
    it 'paralyzes a target at the score, with a free save, and leaves one that saves alone' do
      wisdom(10)
      cast('Lesser Paralyze', save: 0)
      expect(target_conditions).to eq([{ name: 'paralyzed', turns_left: 4 }])
      expect(@cond['2'].free_saves(at: 'end of turn').size).to eq(1)
      expect(@cond['2'].free_saves(at: 'start of turn')).to eq([])
      @cond.delete('2')
      cast('Lesser Paralyze', save: 5)
      expect(target_conditions).to eq([])
    end

    it 'stuns one above it, and hampers it on a made save' do
      wisdom(11)
      cast('Lesser Paralyze', save: 0)
      expect(target_conditions).to eq([{ name: 'stunned', turns_left: 4 }])
      @cond.delete('2')
      cast('Lesser Paralyze', save: 5)
      expect(target_conditions).to eq([{ name: 'hampered', turns_left: 4 }])
      @cond['2'].end_free_save(@cond['2'].free_saves(at: 'end of turn').first[:key])
      expect(target_conditions).to eq([])
    end

    it 'is not asked by Paralyze' do
      wisdom(20)
      cast('Paralyze', save: 0)
      expect(target_conditions.map { |c| c[:name] }).to eq(%w[paralyzed])
      @cond['2'].end_free_save(@cond['2'].free_saves(at: 'end of turn').first[:key])
      expect(target_conditions).to eq([])
    end
  end

  # Each: a failed save, a fumble and a made save.
  describe 'Daze, from Stun up: a Wisdom of 10 makes it milder, and saves step it down' do
    { 'Stun'          => { 9 => %w[stunned paralyzed distracted], 10 => ['distracted', 'stunned', nil] },
      'Hold Creature' => { 9 => %w[paralyzed paralyzed distracted], 10 => ['stunned', 'paralyzed', nil] },
      'Mass Paralyze' => { 9 => %w[paralyzed paralyzed distracted], 10 => ['stunned', 'paralyzed', nil] } }.each do |spell, scores|
      it "#{spell} lays what each result names, for its duration" do
        scores.each do |score, results|
          wisdom(score)
          [0, -2, 5].zip(results).each do |save, condition|
            @cond.delete('2')
            cast(spell, save: save)
            expect(target_conditions).to eq(condition ? [{ name: condition, turns_left: 4 }] : [])
          end
        end
      end
    end

    it 'steps from paralyzed to stunned to distracted to nothing' do
      wisdom(9)
      cast('Hold Creature', save: 0)
      left = 3.times.map do
        @cond['2'].end_free_save(@cond['2'].free_saves(at: 'end of turn').first[:key])
        target_conditions.map { |c| c[:name] }
      end
      expect(left).to eq([['stunned'], ['distracted'], []])
    end
  end

  it 'lays the success Condition on a target that saves' do
    cast('Starburst', save: 5) # fail: blind, success: clouded_vision, rank turns
    expect(target_conditions).to eq([{ name: 'clouded_vision', turns_left: 4 }])
  end

  it 'Starburst: either Condition is saved against again, a step at a time, with a full turn action' do
    { 0 => %w[blind clouded_vision], 5 => %w[clouded_vision dazzled] }.each do |successes, (name, leaves)|
      @cond.delete('2')
      cast('Starburst', save: successes)
      expect(@cond['2'].break_free_conditions).to match([include(name: name, leaves: leaves, save: 'dex', main_action: false)])
    end
  end

  it 'lays the fail Condition, not the success one, on a target that fails' do
    cast('Starburst', save: 0)
    expect(target_conditions).to eq([{ name: 'blind', turns_left: 4 }])
  end

  it 'marks the Conditions of a Spell with a free escape save, with its caster\'s Tier (Confusion, Call of Kali Ma)' do
    { 'Lingering Confusion' => %w[wis confused], 'Call of Kali Ma' => %w[con paralyzed] }.each do |spell, (attr, cond)|
      @cond.delete('2')
      cast(spell, save: 0)
      save = @cond['2'].free_saves.first
      expect(save).to include(attribute: attr, spell: spell, caster_tier: Integer)
      expect(save[:conditions].map { |c| c[:name] }).to eq([cond])
      expect(@cond['2'].break_free_conditions).to eq([])
    end
  end

  it 'marks the Conditions of a Spell with a full-turn escape save (Blinding Flash)' do
    cast('Blinding Flash', save: 0)
    held = @cond['2'].break_free_conditions.first
    expect(held).to include(save: 'dex')
    expect(held[:escape]).to include('action' => 'full turn', 'on_success' => 'step_down')
  end

  it 'ends the penalty of Mockery outright on an end of turn save, at every Tier but 0' do
    { ['Biting Words', 0] => 'flustered', ['Ridicule', 0] => 'rattled', ['Scathing Satire', 0] => 'humiliated',
      ['Scathing Satire', 5] => 'flustered' }.each do |(spell, save), condition|
      @cond.clear
      cast(spell, save: save)
      due = @cond['2'].free_saves(at: 'end of turn')
      expect(due.flat_map { |f| f[:conditions].map { |c| c.values_at(:name, :leaves) } }).to eq([[condition, nil]]), spell
      @cond['2'].end_free_save(due.first[:key])
      expect(target_conditions).to eq([])
    end
    cast('Petty Mockery', save: 0)
    expect(target_conditions.map { |c| c[:name] }).to eq(['flustered'])
    expect(@cond['2'].free_saves).to eq([])
  end

  it 'leaves the casting attribute out of the damage of Fear and Overwhelming Grief' do
    require 'spell_detail'
    (2..3).each do |t|
      expect(SpellDetail.view(Abilities.lookup('Fear', axis_index: t))[:damage]).to eq('Successes + casting roll bonuses')
    end
    expect(SpellDetail.view(Abilities.lookup('Despair', axis_index: 3))[:damage]).to eq('Successes + casting roll bonuses')
    expect(SpellDetail.view(Abilities.lookup('Fire', axis_index: 2))[:damage]).to eq('Successes + Half Mod + casting roll bonuses')
    dealt = ->(spell) { cast(spell, save: 0, commit: false)['applied'].find { |e| e['kind'] == 'damage' }['severity_map'].values.sum }
    allow(Equipment.instance).to receive(:metal_armor?).and_return(false)
    expect(dealt.call('Ball Lightning') - dealt.call('Standard Fear')).to eq(9) # half of 18
    expect(dealt.call('Overwhelming Grief')).to eq(dealt.call('Improved Fear'))
  end

  it 'lays Despair with an end of turn save that ends it, at every Tier but 0' do
    [['Despair', 0, 'despondent'], ['Crushing Despair', 0, 'despondent'],
     ['Overwhelming Grief', 0, 'stunned'], ['Overwhelming Grief', 5, 'despondent']].each do |spell, save, condition|
      @cond.clear
      cast(spell, save: save)
      expect(@cond['2'].free_saves(at: 'start of turn')).to eq([]), spell
      due = @cond['2'].free_saves(at: 'end of turn')
      expect(due.flat_map { |f| f[:conditions].map { |c| c.values_at(:name, :leaves) } }).to eq([[condition, nil]]), spell
      @cond['2'].end_free_save(due.first[:key])
      expect(target_conditions).to eq([])
    end
    @cond.clear
    cast('Pang of Despair', save: 0)
    expect(target_conditions.map { |c| c[:name] }).to eq(['despondent'])
    expect(@cond['2'].free_saves).to eq([])
  end

  it 'asks for the save against a laughing fit at the end of the turn, and leaves the creature prone' do
    { 'Laughing Fit' => [], 'Hideous Laughter' => ['prone'], 'Contagious Laughter' => ['prone'] }.each do |spell, left|
      @cond.clear
      cast(spell, save: 0)
      expect(@cond['2'].free_saves(at: 'start of turn')).to eq([]), spell
      @cond['2'].end_free_save(@cond['2'].free_saves(at: 'end of turn').first[:key])
      expect(target_conditions.map { |c| c[:name] }).to eq(left), spell
    end
  end

  it 'knocks prone on a fumble against Laughing Fit, and the fit ends without it' do
    cast('Laughing Fit', save: -2)
    expect(target_conditions.map { |c| c[:name] }).to contain_exactly('distracted', 'prone')
    @cond['2'].end_free_save(@cond['2'].free_saves(at: 'end of turn').first[:key])
    expect(target_conditions.map { |c| c[:name] }).to eq(['prone'])
    @cond.clear
    cast('Laughing Fit', save: 0)
    expect(target_conditions.map { |c| c[:name] }).to eq(['distracted'])
  end

  it 'lays Confusion with an end of turn save that ends it, at every Tier but 0' do
    ['Lingering Confusion', 'Confusion', 'Deep Confusion'].each do |spell|
      @cond.clear
      cast(spell, save: 0)
      expect(@cond['2'].free_saves(at: 'start of turn')).to eq([]), spell
      @cond['2'].end_free_save(@cond['2'].free_saves(at: 'end of turn').first[:key])
      expect(target_conditions).to eq([]), spell
    end
    cast('Fleeting Confusion', save: 0)
    expect(target_conditions.map { |c| c[:name] }).to eq(['confused'])
    expect(@cond['2'].free_saves).to eq([])
  end

  it 'asks for the save against Call and Wrath of Kali Ma at the end of the turn, and a made one ends the paralysis' do
    ['Call of Kali Ma', 'Wrath of Kali Ma'].each do |spell|
      @cond.clear
      cast(spell, save: 0)
      expect(@cond['2'].free_saves(at: 'start of turn')).to eq([]), spell
      @cond['2'].end_free_save(@cond['2'].free_saves(at: 'end of turn').first[:key])
      expect(target_conditions).to eq([]), spell
    end
  end

  it 'lays Fear with its end of turn save, one step down, at every Tier but 0' do
    { -2 => 'panicked', 0 => 'frightened', 5 => 'shaken' }.each do |save, condition|
      @cond.clear
      cast('Lesser Fear', save: save)
      due = @cond['2'].free_saves(at: 'end of turn')
      expect(due.flat_map { |f| f[:conditions].map { |c| c[:name] } }).to eq([condition])
      expect(@cond['2'].free_saves(at: 'start of turn')).to eq([])
    end
    @cond.clear
    cast('Trivial Fear', save: 0)
    expect(target_conditions.map { |c| c[:name] }).to eq(['shaken'])
    expect(@cond['2'].free_saves).to eq([])
  end

  it 'deals emotional damage with its Condition, half and the lesser one on a success (Standard Fear)' do
    failed = cast('Standard Fear', save: 0)
    expect(failed['applied'].find { |a| a['kind'] == 'damage' }).to include('damage_type' => 'emotional')
    expect(target_conditions.map { |c| c[:name] }).to eq(['frightened'])
    @cond['2'].remove_effects_named('frightened')
    saved = cast('Standard Fear', save: 5)
    expect(saved['outcome']).to eq('saved_halved')
    expect(target_conditions.map { |c| c[:name] }).to eq(['shaken'])
  end

  it 'deals its damage only on a failed save, and stuns or roots (Overwhelming Grief)' do
    failed = cast('Overwhelming Grief', save: 0)
    expect(failed['applied'].find { |a| a['kind'] == 'damage' }).to include('damage_type' => 'emotional')
    expect(target_conditions.map { |c| c[:name] }).to eq(['stunned'])
    @cond['2'].remove_effects_named('stunned')
    saved = cast('Overwhelming Grief', save: 5)
    expect(Array(saved['applied']).select { |a| a['kind'] == 'damage' }).to eq([])
    expect(target_conditions.map { |c| c[:name] }).to eq(['despondent'])
  end

  it 'compels one creature with Beguiling Gift, and has the area covet the object from Tier 2, with a save each turn' do
    { 'Curious Trinket' => ['compelled', 1, nil], 'Beguiling Gift' => ['compelled', 1, nil],
      'Bone of Contention' => ['covetous', nil, 'wis'], 'Apple of Discord' => ['covetous', nil, 'wis'] }.each do |spell, (condition, turns, attr)|
      @cond.clear
      cast(spell, save: 0)
      expect(target_conditions.map { |c| c[:name] }).to eq([condition]), spell
      expect(target_conditions.first[:turns_left]).to eq(turns) if turns
      expect(@cond['2'].free_saves(at: 'end of turn').map { |s| s[:attribute] }).to eq([attr].compact), spell
    end
  end

  it 'leaves a despondent creature no movement and no reactions (Despair)' do
    cast('Despair', save: 0)
    expect(target_conditions.map { |c| c[:name] }).to eq(['despondent'])
    expect(@cond['2'].adjusted_value('speed', 30)).to eq(0)
    expect(@cond['2'].flag?('cannot_react')).to be(true)
  end

  it 'lays nothing on an observer who rolls the Save (Blindspot)' do
    cast('Blindspot', save: 0)
    expect(target_conditions).to eq([])
    expect(@cond['1'].active_conditions).to eq([])
  end

  it 'fails a Save less than the Default Success Threshold ahead of the cast' do
    expect(cast('Daze', save: 3)['outcome']).to eq('failed_save')
    expect(target_conditions).to eq([{ name: 'distracted', turns_left: 1 }])
  end

  it 'makes a Save the Default Success Threshold ahead of the cast' do
    expect(cast('Daze', save: 4)['outcome']).to eq('saved_negated')
    expect(target_conditions).to eq([])
  end

  # abilities_design.md → Saves and spell attacks: whether the cast took hold
  # and whether the Save fumbled are two questions.
  describe 'a fumbled Save' do
    it 'lays the fail Condition on a Save that failed without fumbling' do
      out = cast('Daze', save: 0) # fail: distracted, fumble: stunned
      expect(out['outcome']).to eq('failed_save')
      expect(target_conditions).to eq([{ name: 'distracted', turns_left: 1 }])
      expect(cast('Daze', save: -1)['outcome']).to eq('failed_save')
    end

    it 'lays the fumble Condition, in place of the fail one, on a Save with two net failures' do
      out = cast('Daze', save: -2)
      expect(out['outcome']).to eq('fumbled_save')
      expect(target_conditions).to eq([{ name: 'stunned', turns_left: 1 }])
    end

    it 'is a plain failure where the Save names no fumble outcome' do
      expect(cast('Lingering Confusion', save: -3)['outcome']).to eq('failed_save')
      expect(target_conditions).to eq([{ name: 'confused', turns_left: 4 }])
    end

    it 'takes the place of the Condition the Area lays on entry (Strangling Vines: pinned, not held)' do
      cast('Strangling Vines', save: -2)
      expect(target_conditions.map { |c| c[:name] }).to contain_exactly('hampered', 'pinned')
    end

    it 'leaves the entry Condition on a plain failure' do
      cast('Entangle', save: 0)
      expect(target_conditions.map { |c| c[:name] }).to contain_exactly('hampered', 'held')
    end
  end

  it 'hampers a creature that saves against Entangle' do
    cast('Entangle', save: 5)
    expect(target_conditions.map { |c| c[:name] }).to eq(['hampered'])
  end

  it 'previews the Condition without laying it' do
    out = cast('Giggles', save: 0, commit: false)
    expect(out['applied']).to eq([{ 'kind' => 'effect', 'name' => 'distracted', 'turns' => 1 }])
    expect(target_conditions).to eq([])
  end
end
