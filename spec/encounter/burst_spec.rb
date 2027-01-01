require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → Attack / Cast / Use Item → A burst (cases in
# encounter_tests.md → Resolve Cast payload → A burst): the creature a burst is
# aimed at makes a defense and takes at least half damage; the others
# within 5 feet roll a Dexterity save for half.
RSpec.describe 'A burst' do
  let(:tmp) { Dir.mktmpdir('burst') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  describe 'Encounter::State#resolve_cast_payload' do
    let(:conditions) { Hash.new { |h, k| h[k] = build_instance } }

    def creature
      obj = Object.new
      obj.define_singleton_method(:tier) { 2 }
      obj.define_singleton_method(:attribute_value) { |_a| 10 }
      obj.define_singleton_method(:ranks_for) { |_k| 4 }
      obj.define_singleton_method(:max_hit_points) { 60 }
      obj.define_singleton_method(:max_mana) { 20 }
      obj.define_singleton_method(:tags) { [] }
      obj.define_singleton_method(:name) { 'Mob' }
      obj
    end

    let(:state) do
      Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                               creature_lookup: ->(_id) { creature },
                               conditions_for: ->(id) { conditions[id.to_s] },
                               current_timestamp_fn: -> { { day_index: 0, round_of_day: 0 } })
    end
    let(:caster) { state.add_combatant('1')[:id] }
    let(:aimed)  { state.add_combatant('2')[:id] }
    let(:near)   { state.add_combatant('3')[:id] }

    # Half Mod 5 (Charisma 10) + bonuses 2 + the Successes behind it.
    def burst(successes:, targets:, burst: true)
      state.resolve_cast_payload(
        commit: false,
        caster: { id: caster, dice: 4, speed: 0, successes: successes },
        spell: { name: 'Fire Burst', tier: 2, mana_cost: 0, attack_roll: true, burst: burst,
                 damage_type: 'fire', damage_mod: 'half', cast_bonus: 2 },
        targets: targets
      )[:targets]
    end

    def damage(target) = target[:applied].find { |e| e[:kind] == 'damage' }&.dig(:amount)

    it 'deals full damage to an aimed-at creature that does not defend' do
      out = burst(successes: 4, targets: [{ id: aimed, defense: { choice: 'none' } }]).first
      expect(out[:outcome]).to eq('hit')
      expect(damage(out)).to eq(11)
    end

    it 'subtracts the defense\'s Successes from the caster\'s' do
      out = burst(successes: 4, targets: [{ id: aimed, defense: { choice: 'dodge', successes: 1, dice: 4 } }]).first
      expect(out[:outcome]).to eq('hit')
      expect(damage(out)).to eq(10)
    end

    it 'leaves half damage when the defense stops the attack' do
      out = burst(successes: 4, targets: [{ id: aimed, defense: { choice: 'dodge', successes: 6, dice: 6 } }]).first
      expect(out[:outcome]).to eq('half_damage')
      expect(damage(out)).to eq(5) # floor(11 / 2)
    end

    it 'never lets a hit fall below that half' do
      out = burst(successes: 13, targets: [{ id: aimed, defense: { choice: 'dodge', successes: 11, dice: 12 } }]).first
      expect(out[:outcome]).to eq('hit')
      expect(damage(out)).to eq(10) # 5 + 2 + 2 net is 9; half of the undefended 20 is 10
    end

    it 'misses, for half damage, one Success short of the Default Success Threshold' do
      out = burst(successes: 12, targets: [{ id: aimed, defense: { choice: 'dodge', successes: 11, dice: 12 } }]).first
      expect(out[:outcome]).to eq('half_damage')
      expect(damage(out)).to eq(9) # half of the undefended 19
    end

    it 'leaves half damage when the cast itself rolls no Successes' do
      out = burst(successes: 0, targets: [{ id: aimed, defense: { choice: 'none' } }]).first
      expect(out[:outcome]).to eq('half_damage')
      expect(damage(out)).to eq(3) # floor(7 / 2)
    end

    it 'gives every other creature a save for half' do
      tied = burst(successes: 4, targets: [{ id: near, save: { successes: 4, on_success: 'halved' } }]).first
      expect(tied[:outcome]).to eq('failed_save')
      failed, saved = burst(successes: 4, targets: [
        { id: near, save: { successes: 1, on_success: 'halved' } },
        { id: aimed, save: { successes: 6, on_success: 'halved' } }
      ])
      expect([failed[:outcome], damage(failed)]).to eq(['failed_save', 11])
      expect([saved[:outcome], damage(saved)]).to eq(['saved_halved', 5])
    end

    it 'charges only the defense\'s dice to the defenders\' Combat Pools' do
      out = state.resolve_cast_payload(
        commit: false,
        caster: { id: caster, dice: 4, speed: 0, successes: 4 },
        spell: { name: 'Fire Burst', tier: 2, mana_cost: 0, attack_roll: true, burst: true,
                 damage_type: 'fire', damage_mod: 'half', cast_competency: 0 },
        targets: [{ id: aimed, defense: { choice: 'dodge', successes: 6, dice: 3, speed: 0 } },
                  { id: near, save: { successes: 0, on_success: 'halved' } }]
      )
      expect(out[:pool_spends]).to include(id: aimed, amount: 3)
      expect(out[:pool_spends].map { |p| p[:id] }).not_to include(near)
    end

    it 'leaves any other attack-roll Spell as it was: a stopped attack does nothing' do
      out = burst(successes: 4, burst: false,
                  targets: [{ id: aimed, defense: { choice: 'dodge', successes: 6, dice: 6 } }]).first
      expect(out[:outcome]).to eq('defended')
      expect(out[:applied]).to eq([])
    end
  end

  describe 'through the routes', type: :request do
    include Rack::Test::Methods
    def app = Sinatra::Application

    # Ids no stored inventory answers to: no armor shrugs any of it off.
    BURST_NAMES = { 'b1' => 'Vessa', 'b2' => 'Ogre', 'b3' => 'Goblin', 'b4' => 'Wolf', 'b5' => 'Archer' }.freeze

    def creature(id)
      id = id.to_s
      obj = Object.new
      obj.define_singleton_method(:id) { id }
      obj.define_singleton_method(:tier) { 2 }
      obj.define_singleton_method(:total_level) { 5 }
      obj.define_singleton_method(:attribute_value) { |_a| 18 }
      obj.define_singleton_method(:ranks_for) { |_k| 4 }
      obj.define_singleton_method(:trained_skills) { [] }
      obj.define_singleton_method(:max_mana) { 40 }
      obj.define_singleton_method(:max_hit_points) { 60 }
      obj.define_singleton_method(:tags) { [] }
      obj.define_singleton_method(:name) { BURST_NAMES[id] }
      obj.define_singleton_method(:granted_abilities) do
        id == 'b1' ? [{ name: 'Fire Burst', source: 'class:sorcerer' }] : []
      end
      obj
    end

    before do
      allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
      allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
      Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
      @map_id = Atlas.state.add_map(name: 'Field', width: 20, height: 15)
      Atlas.state.set_active_map(@map_id)
      Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
      Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                                 creature_lookup: ->(id) { creature(id) })
      @caster, @ogre, @goblin, @wolf, @archer = %w[b1 b2 b3 b4 b5].map { |id| Encounter.state.add_combatant(id) }
      # The Ogre at (5, 5); the Goblin beside it, the Wolf on its diagonal, the
      # Archer two squares off, the caster far away.
      { 'b1' => [12, 12], 'b2' => [5, 5], 'b3' => [6, 5], 'b4' => [4, 4], 'b5' => [7, 5] }.each do |cid, (x, y)|
        Atlas.state.place_token(map_id: @map_id, creature_id: cid, x: x, y: y)
      end
      header 'Host', 'localhost'
    end

    def blob
      get "/encounter/cast_builder?caster_id=#{@caster[:id]}"
      JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
    end

    def step(key) = blob['steps'].find { |s| s['key'] == key }

    it 'is aimed at one creature, which defends as against any ranged attack' do
      spell = step('spell')['options'].find { |o| o['value'] == 'Fire Burst' }
      expect(spell['cast']).to include('burst' => true)
      targets = step('target')['options_map']['Fire Burst'].map { |o| o['value'] }
      expect(targets).to include(@ogre[:id], @goblin[:id])
      expect(targets).not_to include('place')
      defense = step('defense')['options_map']["#{@ogre[:id]}|Fire Burst"]
      expect(defense.map { |o| o['label'] }).to include('No defense', 'Dodge (speed 0)')
    end

    it 'gives the creatures within 5 feet of it, diagonals included, a Dexterity save' do
      get '/encounter/cast_area_rolls', caster_id: @caster[:id], spell: 'Fire Burst', around: @ogre[:id]
      expect(last_response.status).to eq(200)
      ids = last_response.body.scan(/data-roll-id="([^"]+)"/).flatten
      expect(ids).to contain_exactly("save-#{@goblin[:id]}", "save-#{@wolf[:id]}")
      expect(last_response.body).to include('Dexterity save')
    end

    it 'passes over the Dead beside it' do
      Conditions.store.instance_for('b3').state.hp_damage = { major: 200 }
      expect(Encounter.state.creature_dead?(@goblin[:id])).to be(true)
      get '/encounter/cast_area_rolls', caster_id: @caster[:id], spell: 'Fire Burst', around: @ogre[:id]
      expect(last_response.body.scan(/data-roll-id="([^"]+)"/).flatten).to eq(["save-#{@wolf[:id]}"])
    end

    def take_off_map(creature_id)
      Atlas.state.list_tokens(map_id: @map_id).select { |t| t[:creature_id] == creature_id }
           .each { |t| Atlas.state.remove_token(t[:id]) }
    end

    it 'catches nobody by itself when the aimed-at creature has no Token on the Map' do
      take_off_map('b2')
      get '/encounter/cast_area_rolls', caster_id: @caster[:id], spell: 'Fire Burst', around: @ogre[:id]
      expect(last_response.body.scan(/data-roll-id=/)).to eq([])
    end

    describe 'aimed at a creature with no Token on the Map' do
      before { take_off_map('b2') }

      it 'asks the Game Master who is within 5 feet: every other living Combatant, any number of them' do
        near = step('near')
        expect(near).to include('label' => 'Within 5 feet', 'pick_many' => true, 'options_by' => %w[spell target])
        opts = near['options_map']["Fire Burst|#{@ogre[:id]}"]
        expect(opts.map { |o| o['value'] }).to contain_exactly(@caster[:id], @goblin[:id], @wolf[:id], @archer[:id])
        expect(opts.first).not_to have_key('patch')
        # A creature on the Map is read from the Map: nothing to ask.
        expect(near['options_map'].keys).to eq(["Fire Burst|#{@ogre[:id]}"])
        expect(blob['steps'].map { |x| x['key'] }.first(5)).to eq(%w[spell dice target near defense])
      end

      it 'gives the creatures named a Dexterity save, and nobody else' do
        get '/encounter/cast_area_rolls', caster_id: @caster[:id], spell: 'Fire Burst', around: @ogre[:id],
                                          near: [@archer[:id], @wolf[:id]]
        ids = last_response.body.scan(/data-roll-id="([^"]+)"/).flatten
        expect(ids).to contain_exactly("save-#{@archer[:id]}", "save-#{@wolf[:id]}")
      end

      it 'passes over the aimed-at creature itself and the Dead' do
        Conditions.store.instance_for('b3').state.hp_damage = { major: 200 }
        get '/encounter/cast_area_rolls', caster_id: @caster[:id], spell: 'Fire Burst', around: @ogre[:id],
                                          near: [@ogre[:id], @goblin[:id], @wolf[:id]]
        expect(last_response.body.scan(/data-roll-id="([^"]+)"/).flatten).to eq(["save-#{@wolf[:id]}"])
        expect(step('near')['options_map']["Fire Burst|#{@ogre[:id]}"].map { |o| o['value'] }).not_to include(@goblin[:id])
      end
    end

    it 'reads the Map, whoever is named, when the aimed-at creature has a Token' do
      get '/encounter/cast_area_rolls', caster_id: @caster[:id], spell: 'Fire Burst', around: @ogre[:id],
                                        near: [@archer[:id]]
      expect(last_response.body.scan(/data-roll-id="([^"]+)"/).flatten)
        .to contain_exactly("save-#{@goblin[:id]}", "save-#{@wolf[:id]}")
      expect(step('near')).to be_nil
    end

    def resolve(targets, commit: false)
      post '/encounter/resolve_cast', JSON.generate(
        commit: commit, spell_name: 'Fire Burst', spell: { name: 'Fire Burst', cast_competency: 0 },
        caster: { id: @caster[:id], dice: 4, speed: 0, successes: 3 }, targets: targets
      ), 'CONTENT_TYPE' => 'application/json'
      expect(last_response.status).to eq(200), last_response.body
      JSON.parse(last_response.body)
    end

    def outcome(body, combatant)
      t = body['targets'].find { |x| x['id'] == combatant[:id] }
      [t['outcome'], t['applied'].find { |e| e['kind'] == 'damage' }&.dig('amount')]
    end

    it 'hits the aimed-at creature and splashes Bonus Damage on the others, saved for half' do
      body = resolve([{ id: @ogre[:id], defense: { choice: 'none' } },
                      { id: @goblin[:id], save: { successes: 0 } },
                      { id: @wolf[:id], save: { successes: 5 } }])
      # Fire Burst (Tier 1, `splash: bonus`): Half Mod 9 (attribute 18) + Inherent 2
      # + Flatfooted 1 + 3 Successes on the hit; Bonus Damage is Inherent 2.
      expect(outcome(body, @ogre)).to eq(['hit', 15])
      expect(outcome(body, @goblin)).to eq(['failed_save', 2])
      expect(outcome(body, @wolf)).to eq(['saved_halved', 1])
    end

    it 'leaves the aimed-at creature no damage when it defends' do
      body = resolve([{ id: @ogre[:id], defense: { choice: 'dodge', successes: 5, dice: 5, speed: 0 } },
                      { id: @goblin[:id], save: { successes: 0 } }])
      expect(outcome(body, @ogre)).to eq(['defended', nil])
      expect(outcome(body, @goblin)).to eq(['failed_save', 2])
    end

    it 'leaves nothing on the Map once it has resolved' do
      body = resolve([{ id: @ogre[:id], defense: { choice: 'none' } }], commit: true)
      expect(body['committed']).to be(true)
      expect(body).not_to have_key('zone')
      expect(Atlas.state.list_zones(map_id: @map_id)).to eq([])
    end
  end
end
