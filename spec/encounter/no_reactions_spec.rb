require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → Defensive Actions → No reactions, and Conditions on a
# turn → Condition modifiers on a casting check. Read off the builders the DM
# and the phones are offered.
RSpec.describe 'Conditions in the Attack and Cast builders', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('no-react') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  NO_REACT_NAMES = { '1' => 'Ogre Brute', '2' => 'Fighter', '3' => 'Aldric' }.freeze

  # Combatant 1 attacks and casts; 2 is the target; 3 shields 2.
  def creature(id)
    id = id.to_s
    obj = Object.new
    obj.define_singleton_method(:id) { id }
    obj.define_singleton_method(:tier) { 2 }
    obj.define_singleton_method(:total_level) { 3 }
    obj.define_singleton_method(:attribute_value) { |_a| 14 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 8 }
    obj.define_singleton_method(:max_hit_points) { 30 }
    obj.define_singleton_method(:tags) { id == '1' ? [] : ['player_character'] }
    obj.define_singleton_method(:name) { NO_REACT_NAMES[id] }
    obj.define_singleton_method(:granted_abilities) do
      id == '1' ? [{ name: 'Fire Burst', source: 'class:wizard' }, { name: 'Giggles', source: 'class:wizard' }] : []
    end
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    # Whatever inventories are stored: everyone here carries a shield.
    allow_any_instance_of(Sinatra::Application).to receive(:equipped_shield?).and_return(true)
    allow_any_instance_of(Sinatra::Application).to receive(:equipped_weapons)
      .and_return([{ item_type: 'slam', display_name: 'Slam', ranged: false, speed: 0,
                     damage_types: ['bludgeoning'], threshold: 0, bleed: 0, base_damage: 2 }])
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { creature(id) })
    @attacker = Encounter.state.add_combatant('1')
    @target   = Encounter.state.add_combatant('2')
    @ally     = Encounter.state.add_combatant('3')
    Encounter.state.grant_action(combatant_id: @ally[:id], defends: @target[:id],
                                 spell_name: 'Standard Shield', dice_source: 'combat_pool',
                                 dice_cap: 4, shield_bonus: 1)
    header 'Host', 'localhost'
  end

  def lay(creature_id, name)
    Conditions.store.instance_for(creature_id).apply_named_effect(name, source_id: "spec:#{name}")
  end

  def blob(path)
    get path
    JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
  end

  def step(blob, key) = blob['steps'].find { |s| s['key'] == key }
  def labels(options) = Array(options).reject { |o| o['kind'] == 'info' }.map { |o| o['label'] }

  describe 'the Attack builder' do
    let(:attack) { blob("/encounter/attack_builder?attacker_id=#{@attacker[:id]}") }
    let(:key)    { "#{@target[:id]}|slam" }

    it 'offers a target that can react its Defensive Actions' do
      expect(labels(step(attack, 'defense')['options_map'][key]))
        .to eq(['No defense', 'Dodge (speed 0)', 'Block (speed 0)', 'Parry with Slam (speed 0)'])
    end

    it 'offers a distracted target no Defensive Action, and says why' do
      lay('2', 'distracted')
      defense = step(attack, 'defense')
      expect(labels(defense['options_map'][key])).to eq(['No defense (no reactions)'])
      expect(labels(defense['header_options_map'][key])).to eq(['No defense (no reactions)'])
    end

    it 'still lets an ally shield a distracted target' do
      lay('2', 'distracted')
      shield = step(attack, 'ally_defense')['options_map'][@target[:id].to_s]
      expect(labels(shield)).to include('Standard Shield (Aldric)')
    end

    it 'does not offer the shield of a distracted ally' do
      lay('3', 'distracted')
      ally = step(attack, 'ally_defense')
      expect(ally && (ally['options_map'] || {})[@target[:id].to_s]).to be_nil
    end
  end

  describe 'the Cast builder' do
    let(:cast) { blob("/encounter/cast_builder?caster_id=#{@attacker[:id]}") }

    def defenses(spell) = step(cast, 'defense')['options_map']["#{@target[:id]}|#{spell}"]
    def caster_list(spell)
      step(cast, 'spell')['options'].find { |o| o['spell_name'] == spell }
                                    .dig('patch', 'set_bpl').find { |e| e['id'] == 'caster' }['bonus_penalty_list']
    end

    it 'offers a distracted target no Defensive Action against an attack-roll Spell' do
      expect(labels(defenses('Fire Burst'))).to eq(['No defense', 'Dodge (speed 0)', 'Block (speed 0)'])
      lay('2', 'distracted')
      again = blob("/encounter/cast_builder?caster_id=#{@attacker[:id]}")
      expect(labels(step(again, 'defense')['options_map']["#{@target[:id]}|Fire Burst"]))
        .to eq(['No defense (no reactions)'])
    end

    it 'still has a distracted target roll its Save: a Saving Throw is no Reaction' do
      lay('2', 'distracted')
      expect(labels(defenses('Giggles'))).to eq(['Wisdom save'])
    end

    it 'puts the caster\'s spell_checks Conditions on every casting check' do
      lay('1', 'frightened')
      expect(caster_list('Giggles')).to include(['Morale', -2])
      expect(caster_list('Fire Burst')).to include(['Morale', -2])
    end

    it 'puts attack_checks Conditions (dazzled) on attack-roll Spells only' do
      lay('1', 'dazzled')
      expect(caster_list('Fire Burst')).to include(['Circumstance', -1])
      expect(caster_list('Giggles')).not_to include(['Circumstance', -1])
    end

    it 'carries them onto the Roll whichever defense the target picks' do
      lay('1', 'dazzled')
      lists = defenses('Fire Burst').filter_map { |o| o.dig('patch', 'set_bpl')&.find { |e| e['id'] == 'caster' } }
      expect(lists.length).to eq(3) # No defense, Dodge, Block
      expect(lists.map { |e| e['bonus_penalty_list'] }).to all(include(['Circumstance', -1]))
    end
  end
end
