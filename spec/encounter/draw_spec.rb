require 'spec_helper'
require 'encounter'
require 'conditions'
require 'tmpdir'

# Draw (encounter_design.md → Draw): a ranged weapon's ammunition, or a thrown
# weapon that is not in hand, is drawn before it attacks.
RSpec.describe 'Encounter Draw' do
  let(:tmpdir)    { Dir.mktmpdir('enc-draw') }
  let(:data_path) { File.join(tmpdir, 'encounter_data.json') }
  after { FileUtils.remove_entry(tmpdir) if File.exist?(tmpdir) }

  def creature
    obj = Object.new
    obj.define_singleton_method(:tier) { 1 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { 'Archer' }
    obj.define_singleton_method(:max_hit_points) { 30 }
    obj.define_singleton_method(:max_mana) { 8 }
    obj.define_singleton_method(:attribute_value) { |_a| 16 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj
  end

  def state(raw = {})
    Encounter::State.new(raw, data_path: data_path,
                         creature_lookup: ->(_id) { creature },
                         conditions_for: ->(_id) { Conditions::Instance.new })
  end

  def piece(item, tags: [], ammo: nil, ranged: true, natural: false)
    Encounter::Draw.piece(ranged: ranged, natural: natural, tags: tags, ammo_type: ammo,
                          item_type: item, display_name: item)
  end

  let(:arrow)   { piece('Longbow', ammo: 'Arrow') }
  let(:bolt)    { piece('Hand crossbow', tags: ['light'], ammo: 'Bolt') }
  let(:javelin) { piece('Javelin', tags: ['thrown']) }
  let(:cost)    { Encounter::Config.draw_cost }

  def attack(s, atk, tgt, with, commit: true)
    s.resolve_attack_payload(
      target_id: tgt[:id], attack_kind: 'ranged', commit: commit,
      weapon: { damage_types: ['physical'], threshold: 3, base_damage: 0 },
      attacker: { id: atk[:id], dice: 4, speed: 2 + s.draw_cost_for(atk[:id], with), successes: 0, draw: with },
      defense: { choice: 'none' }, allies: []
    )
  end

  describe Encounter::Draw do
    it 'draws ammunition for a ranged weapon, shared by every weapon that takes it' do
      expect(arrow).to eq(key: 'ammo:Arrow', label: 'Arrow', thrown: false)
      expect(piece('Short bow', ammo: 'Arrow')[:key]).to eq(arrow[:key])
      expect(bolt[:key]).not_to eq(arrow[:key])
    end

    it 'draws the weapon itself when it is thrown' do
      expect(javelin).to eq(key: 'thrown:Javelin', label: 'Javelin', thrown: true)
    end

    it 'draws nothing for a melee weapon, even a throwable one, or a natural weapon' do
      expect(piece('Hand axe', tags: %w[light thrown], ranged: false)).to be_nil
      expect(piece('Spit', ranged: true, natural: true)).to be_nil
    end

    it 'calls ammunition without a type Ammunition' do
      expect(piece('Blowgun')).to include(key: 'ammo:Ammunition', label: 'Ammunition')
    end
  end

  describe 'what an attack pays' do
    it 'adds the Draw Cost when the ammunition is not in hand' do
      s = state
      c = s.add_combatant('1')
      expect(s.draw_cost_for(c[:id], arrow)).to eq(cost)
      expect(s.drawn?(c[:id], arrow)).to be false
    end

    it 'adds nothing for a weapon that draws nothing' do
      s = state
      c = s.add_combatant('1')
      expect(s.draw_cost_for(c[:id], nil)).to eq(0)
    end

    it 'adds nothing for a thrown weapon until it has left the hand' do
      s = state
      atk = s.add_combatant('1'); tgt = s.add_combatant('2')
      expect(s.draw_cost_for(atk[:id], javelin)).to eq(0)
      attack(s, atk, tgt, javelin)
      expect(s.draw_cost_for(atk[:id], javelin)).to eq(cost)
    end
  end

  describe '#draw' do
    it 'spends the Draw Cost and holds the piece ready across turns' do
      s = state
      c = s.add_combatant('1')
      before = s.combat_pool_remaining(c[:id])
      out = s.draw(c[:id], arrow)
      expect(out).to include(ok: true, pool_spent: cost)
      expect(s.combat_pool_remaining(c[:id])).to eq(before - cost)
      expect(s.draw_cost_for(c[:id], arrow)).to eq(0)
      s.begin_turn_for(c[:id])
      expect(s.ready_draw(c[:id])).to eq('ammo:Arrow')
    end

    it 'refuses a piece already in hand, spending nothing' do
      s = state
      c = s.add_combatant('1')
      s.draw(c[:id], arrow)
      left = s.combat_pool_remaining(c[:id])
      expect(s.draw(c[:id], arrow)).to include(ok: false)
      expect(s.draw(c[:id], javelin)).to include(ok: false) # never thrown: still in hand
      expect(s.combat_pool_remaining(c[:id])).to eq(left)
    end

    it 'refuses when the Combat Pool cannot pay' do
      s = state
      c = s.add_combatant('1')
      s.spend_combat_pool(c[:id], s.combat_pool_remaining(c[:id]))
      out = s.draw(c[:id], arrow)
      expect(out[:ok]).to be false
      expect(out[:error]).to match(/Combat Pool/)
      expect(s.ready_draw(c[:id])).to be_nil
    end

    it 'holds only one piece: a second draw replaces the first' do
      s = state
      c = s.add_combatant('1')
      s.draw(c[:id], arrow)
      s.draw(c[:id], bolt)
      expect(s.ready_draw(c[:id])).to eq('ammo:Bolt')
      expect(s.draw_cost_for(c[:id], arrow)).to eq(cost)
    end
  end

  describe 'an attack' do
    it 'uses up the piece held ready, so the next attack draws again' do
      s = state
      atk = s.add_combatant('1'); tgt = s.add_combatant('2')
      s.draw(atk[:id], arrow)
      out = attack(s, atk, tgt, arrow)
      expect(out[:pool_spends]).to eq([{ id: atk[:id], amount: 6 }]) # Speed 2 + 4 dice, no draw
      expect(s.ready_draw(atk[:id])).to be_nil
      expect(attack(s, atk, tgt, arrow)[:pool_spends]).to eq([{ id: atk[:id], amount: 6 + cost }])
    end

    it 'keeps the piece on a preview' do
      s = state
      atk = s.add_combatant('1'); tgt = s.add_combatant('2')
      s.draw(atk[:id], arrow)
      attack(s, atk, tgt, arrow, commit: false)
      expect(s.ready_draw(atk[:id])).to eq('ammo:Arrow')
    end

    it 'that draws its own piece puts the one held ready away' do
      s = state
      atk = s.add_combatant('1'); tgt = s.add_combatant('2')
      s.draw(atk[:id], arrow)
      attack(s, atk, tgt, bolt)
      expect(s.ready_draw(atk[:id])).to be_nil
    end

    it 'with a thrown weapon from the hand leaves the piece held ready alone' do
      s = state
      atk = s.add_combatant('1'); tgt = s.add_combatant('2')
      s.draw(atk[:id], arrow)
      attack(s, atk, tgt, javelin)
      expect(s.ready_draw(atk[:id])).to eq('ammo:Arrow')
    end

    it 'with a thrown weapon drawn in advance costs no draw' do
      s = state
      atk = s.add_combatant('1'); tgt = s.add_combatant('2')
      attack(s, atk, tgt, javelin)
      s.draw(atk[:id], javelin)
      expect(s.draw_cost_for(atk[:id], javelin)).to eq(0)
      attack(s, atk, tgt, javelin)
      expect(s.draw_cost_for(atk[:id], javelin)).to eq(cost)
    end
  end

  it 'Start Combat puts everything back in hand and nothing ready' do
    s = state
    atk = s.add_combatant('1'); tgt = s.add_combatant('2')
    attack(s, atk, tgt, javelin)
    s.draw(atk[:id], arrow)
    s.start_combat
    expect(s.ready_draw(atk[:id])).to be_nil
    expect(s.draw_cost_for(atk[:id], javelin)).to eq(0)
  end

  it 'survives a save and reload' do
    s = state
    atk = s.add_combatant('1'); tgt = s.add_combatant('2')
    attack(s, atk, tgt, javelin)
    s.draw(atk[:id], arrow)
    again = state(JSON.parse(File.read(data_path)))
    expect(again.ready_draw(atk[:id])).to eq('ammo:Arrow')
    expect(again.draw_cost_for(atk[:id], javelin)).to eq(cost)
  end
end
