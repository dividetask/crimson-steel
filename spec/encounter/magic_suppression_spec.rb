require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → Suppressed magic: the Silence series' Areas hold the
# magic of whoever stands in them, by where their Token is now.
RSpec.describe 'Suppressed magic', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('suppress') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature(id, feats: [])
    id = id.to_s
    obj = Object.new
    obj.define_singleton_method(:id) { id }
    obj.define_singleton_method(:tier) { 5 }
    obj.define_singleton_method(:total_level) { 20 }
    obj.define_singleton_method(:attribute_value) { |_a| 18 }
    obj.define_singleton_method(:ranks_for) { |_k| 6 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 200 }
    obj.define_singleton_method(:max_hit_points) { 60 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { "Creature #{id}" }
    obj.define_singleton_method(:record) { { feats: feats } }
    obj.define_singleton_method(:granted_abilities) do
      next [] unless %w[t1 t2].include?(id)
      ['Trivial Gag', 'Gag', 'Silence', 'Improved Silence', 'Suppress Magic', 'Nullify Magic'].map { |n| { name: n, source: 'class:cleric' } }
    end
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    @map_id = Atlas.state.add_map(name: 'Field', width: 40, height: 40)
    Atlas.state.set_active_map(@map_id)
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { creature(id) })
    @caster, @other = %w[t1 t2].map { |id| Encounter.state.add_combatant(id) }
    header 'Host', 'localhost'
  end

  MS = Encounter::MagicSuppression

  # A suppressing Zone of +level+ centered on (x, y), as a cast places it.
  def zone(level, x: 10, y: 10, size: 4, spell: 'Silence', caster: 99)
    id = Atlas.state.place_zone(map_id: @map_id, source_id: "encounter:zone:#{spell}:#{caster}", shape: 'circle',
                                size: size, anchor: { 'type' => 'point', 'x' => x, 'y' => y })
    Conditions.store.create_zone_effect(source_id: "encounter:zone:#{spell}:#{caster}", atlas_zone_id: id,
                                        metadata: { 'suppress' => level })
    id
  end

  def stand(combatant, x, y) = Atlas.state.place_token(map_id: @map_id, creature_id: combatant[:creature_id], x: x, y: y)

  def barred(form = nil, acc: creature('t2'), skill: 'invocation')
    MS.cast_barred(@other[:creature_id], acc, form: form, skill: skill)
  end

  describe 'by level' do
    before { stand(@other, 10, 10) }

    it 'nothing outside a Zone' do
      zone('magic', x: 30, y: 30)
      expect(barred).to be_nil
      expect(MS.nullified?(@other[:creature_id])).to be(false)
    end

    it 'Silence: the Spells it knows, unless Silent Spell is held for their Skill; items still work' do
      zone('silence')
      expect(barred).to eq('Silence: silenced')
      expect(barred('scroll')).to be_nil
      silent = creature('t2', feats: [{ name: 'Silent Spell', skill: 'invocation' }])
      expect(barred(acc: silent)).to be_nil
      expect(barred(acc: silent, skill: 'arcana')).to eq('Silence: silenced')
    end

    it 'Improved Silence: scrolls and wands too, not potions' do
      zone('items', spell: 'Improved Silence')
      expect(barred('scroll')).to eq('Improved Silence: no scrolls or wands')
      expect(barred('wand')).to eq('Improved Silence: no scrolls or wands')
      expect(barred('potion')).to be_nil
      expect(barred('staff')).to be_nil
    end

    it 'Suppress Magic: every Spell from anything but potions and oils' do
      zone('spells', spell: 'Suppress Magic')
      expect(barred('staff')).to eq('Suppress Magic: no spell can be cast here')
      expect(barred(acc: creature('t2', feats: [{ name: 'Silent Spell', skill: 'invocation' }]))).to eq('Suppress Magic: no spell can be cast here')
      expect(barred('oil')).to be_nil
    end

    it 'Nullify Magic: potions too, and Mana abilities; the strongest Zone wins' do
      zone('silence', x: 11)
      zone('magic', spell: 'Nullify Magic')
      expect(barred('potion')).to eq('Nullify Magic: no magic works here')
      expect(MS.mana_barred(@other[:creature_id])).to eq('Nullify Magic: no magic works here')
      expect(Equipment.magic_suppressed?("creature:#{@other[:creature_id]}")).to be(true)
    end

    it 'the silenced Condition holds the Spells it knows with no Zone' do
      Encounter.state.add_condition(@other[:id], 'silenced')
      expect(barred).to eq('silenced')
      expect(barred('wand')).to be_nil
    end
  end

  it 'a magic item goes mundane inside Nullify Magic' do
    stack = Equipment::Stack.new(item_type: 'Longsword', tier: 3, properties: [{ name: 'Flaming' }], guidance_bonus: 2)
    plain = stack.mundane
    expect([plain.tier, plain.properties, plain.guidance_bonus]).to eq([0, [], nil])
    expect(stack.tier).to eq(3)
  end

  describe 'Nullify Magic' do
    it 'ends every spell Effect and held Spell on a creature inside, but its own' do
      stand(@other, 10, 10)
      inst = Conditions.store.instance_for(@other[:creature_id])
      inst.apply_named_effect('silenced', source_id: 'encounter:cast:Nullify Magic@99:silenced')
      inst.apply_named_effect('hampered', source_id: 'encounter:cast:Bless@5:hampered')
      Encounter.state.begin_concentration(@other[:id], spell_name: 'Bless', source: 'encounter:cast:Bless@x',
                                          spell_tier: 1, cast_skill: 'invocation', mode: 'maintain', reservoir_reset: 'never')
      zone('magic', spell: 'Nullify Magic')
      out = MS.nullify_sweep!(Encounter.state)
      expect(out.first[:ended]).to include('Bless')
      sources = Conditions.store.instance_for(@other[:creature_id]).state.named_effect_mechanics.map { |m| m[:source_id] }
      expect(sources).to include(start_with('encounter:cast:Nullify Magic@99:silenced'))
      expect(sources).not_to include(start_with('encounter:cast:Bless@5'))
      expect(Encounter.state.concentrating_on?(@other[:id], 'Bless')).to be(false)
    end

    it "ends another Spell's Zone centered inside it" do
      other = zone('silence', x: 12, y: 12, spell: 'Silence', caster: 7)
      zone('magic', spell: 'Nullify Magic')
      MS.nullify_sweep!(Encounter.state)
      expect(Atlas.state.get_zone(other)).to be_nil
      expect(Atlas.state.list_zones(map_id: @map_id).size).to eq(1)
    end
  end

  describe 'casting' do
    let(:blob) do
      get "/encounter/cast_builder?caster_id=#{@caster[:id]}"
      JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
    end

    def spell_opts = blob['steps'].find { |s| s['key'] == 'spell' }['options'].reject { |o| o['kind'] == 'info' }

    it 'greys out the Spells a silenced caster knows, and the server refuses them' do
      stand(@caster, 10, 10)
      zone('silence')
      gag = spell_opts.find { |o| o['value'] == 'Gag' }
      expect(gag).to include('disabled' => true, 'title' => 'Silence: silenced')
      post '/encounter/resolve_cast', JSON.generate(commit: true, spell_name: 'Gag', spell: { name: 'Gag' },
                                                    caster: { id: @caster[:id], dice: 1, successes: 1 },
                                                    targets: [{ id: @other[:id] }]), 'CONTENT_TYPE' => 'application/json'
      expect(last_response.status).to eq(422)
      expect(last_response.body).to include('silenced')
    end

    it 'Improved Silence and up are cast at a point or on an object; the DM moves the object\'s Area' do
      keys = spell_opts.map { |o| o['value'] }
      expect(keys).to include('Improved Silence@point', 'Improved Silence@object', 'Nullify Magic@object')
      expect(keys).not_to include('Silence@object', 'Gag@point')
      post '/encounter/resolve_cast', JSON.generate(commit: true, spell_name: 'Improved Silence@object',
                                                    spell: { name: 'Improved Silence@object' },
                                                    caster: { id: @caster[:id], dice: 1, successes: 1 }, targets: [],
                                                    placement: { x: 6, y: 6 }), 'CONTENT_TYPE' => 'application/json'
      expect(last_response.status).to eq(200), last_response.body
      z = Atlas.state.list_zones(map_id: @map_id).first
      expect(z[:size]).to eq(6)
      post '/atlas/move_zone', zone_id: z[:id], x: 9, y: 4
      expect(Atlas.state.get_zone(z[:id])[:anchor]).to include(x: 9.0, y: 4.0)
      stand(@other, 9, 4)
      expect(barred('scroll')).to eq('Improved Silence: no scrolls or wands')
    end

    it 'will not move an Area that follows a creature' do
      id = Atlas.state.place_zone(map_id: @map_id, source_id: 'encounter:zone:Silence:1', shape: 'circle', size: 4,
                                  anchor: { 'type' => 'target', 'creature_id' => 't2' })
      post '/atlas/move_zone', zone_id: id, x: 1, y: 1
      expect(last_response.status).to eq(404)
    end
  end
end
