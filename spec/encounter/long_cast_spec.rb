require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → Long Cast, While casting: cases in
# encounter_tests.md → Long Cast.
RSpec.describe 'A Long Cast', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('long-cast') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  LONG_CAST_KNOWN = ['Whisper to Spirits', 'Detect Overt Magic', 'Fire Dart'].freeze

  def creature(id)
    id = id.to_s
    obj = Object.new
    obj.define_singleton_method(:id) { id }
    obj.define_singleton_method(:tier) { 1 }
    obj.define_singleton_method(:total_level) { 4 }
    obj.define_singleton_method(:attribute_value) { |_a| 14 }
    obj.define_singleton_method(:ranks_for) { |_k| 3 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 50 }
    obj.define_singleton_method(:max_hit_points) { 30 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { "Creature #{id}" }
    obj.define_singleton_method(:granted_abilities) do
      id == 'c1' ? LONG_CAST_KNOWN.map { |n| { name: n, source: 'class:sorcerer' } } : []
    end
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    @round = 100
    @dice = [4, 6, 7]
    rng = Object.new
    dice = @dice
    rng.define_singleton_method(:rand) { |_range| dice.shift }
    # 14,400 Rounds a day: ten to the minute.
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { creature(id) },
                                               current_timestamp_fn: -> { { day_index: 0, round_of_day: @round } },
                                               rounds_per_day: 14_400, rng: rng)
    @caster, @other = %w[c1 c2].map { |id| Encounter.state.add_combatant(id) }
    header 'Host', 'localhost'
  end

  let(:es) { Encounter.state }

  def cast(spell, commit: true, targets: [])
    post '/encounter/resolve_cast', JSON.generate(
      commit: commit, spell_name: spell, spell: { name: spell },
      caster: { id: @caster[:id], dice: 4, speed: 0, successes: 2 }, targets: targets
    ), 'CONTENT_TYPE' => 'application/json'
    expect(last_response.status).to eq(200), last_response.body
    JSON.parse(last_response.body)
  end

  def mana_spent = Conditions.store.instance_for('c1').state.mana_spent

  def builder
    get "/encounter/cast_builder?caster_id=#{@caster[:id]}"
    JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
  end

  def step(blob, key) = blob['steps'].find { |st| st['key'] == key }

  def lines = Sinatra::Application.new!.casting_lines(@caster[:id]).map { |l| l[:text] }

  def in_combat
    es.start_combat
    es.set_phase('combat')
    es.set_acting_combatant(@caster[:id])
    es.begin_turn_for(@caster[:id])
  end

  # The caster's next turn; the turn it leaves is given to +maintain+ first.
  def next_turn(maintain: nil)
    es.maintain_long_cast(@caster[:id], maintain) if maintain
    es.advance_turn
    es.advance_turn until es.acting_combatant_id == @caster[:id]
    es.start_turn(@caster[:id])
  end

  def panel = page[%r{<section class="turn-action".*?</section>}m]

  MAINTAIN = 'formaction="/encounter/long_cast/maintain"'.freeze

  def page
    # The page draws the acting Creature's sheet below the panel: not this spec's.
    allow(CreatureSheet).to receive(:build).and_return(nil)
    get '/encounter'
    last_response.body.force_encoding('UTF-8')
  end

  describe 'the casting time' do
    it 'reads a time longer than the turn from the Spell, and nothing from a Main Action' do
      time = ->(at) { Encounter::Cast.long_cast_time(Abilities.resolver.resolve_activation('activation_time' => at)) }
      expect(time.call('3d10 minutes')).to eq(unit: 'minutes', amount: 30, dice: '3d10')
      expect(time.call('5 minutes')).to eq(unit: 'minutes', amount: 5, dice: nil)
      expect(time.call('2 turns')).to eq(unit: 'turns', amount: 2, dice: nil)
      expect(time.call('1d10 turns')).to eq(unit: 'turns', amount: 10, dice: '1d10')
      expect(time.call('1 turn')).to be_nil
      expect(time.call('main')).to be_nil
      expect(time.call('full turn')).to be_nil
    end

    it 'rolls its dice and sums them; a fixed time is itself' do
      rolled = Encounter::Cast.roll_casting_time({ unit: 'minutes', amount: 30, dice: '3d10' }, rng: Random.new(1))
      expect(rolled[:rolled].length).to eq(3)
      expect(rolled[:rolled]).to all(be_between(1, 10))
      expect(rolled[:amount]).to eq(rolled[:rolled].sum)
      fixed = { unit: 'minutes', amount: 5, dice: nil }
      expect(Encounter::Cast.roll_casting_time(fixed)).to eq(fixed)
    end

    it 'is named on the Spell in the Cast builder' do
      labels = step(builder, 'spell')['options'].map { |o| o['label'] }
      expect(labels).to include('Whisper to Spirits (3d10 minutes)', 'Detect Overt Magic (10 turns)', 'Fire Dart')
    end

    it 'is not rolled by a preview' do
      out = cast('Whisper to Spirits', commit: false)
      expect(out['sustain']).to eq('kind' => 'long_cast', 'spell_name' => 'Whisper to Spirits',
                                   'time' => { 'unit' => 'minutes', 'amount' => 30, 'dice' => '3d10' })
      expect(es.casting(@caster[:id])).to eq([])
      expect(@dice).to eq([4, 6, 7])
    end

    it 'is rolled as the cast is begun, and runs on the clock' do
      out = cast('Whisper to Spirits')
      expect(out['sustain']['time']).to eq('unit' => 'minutes', 'amount' => 17, 'dice' => '3d10', 'rolled' => [4, 6, 7])
      entry = es.casting(@caster[:id]).first
      # 17 minutes are 170 Rounds.
      expect(entry).to include(spell_name: 'Whisper to Spirits', ends_on_round: 270, left: 170, left_unit: 'rounds', ready: false)
      expect(lines).to eq(['Casting Whisper to Spirits: 17 minutes (3d10: 4 + 6 + 7), until 00:27'])
    end

    it 'survives a restart with what was rolled' do
      cast('Whisper to Spirits')
      again = Encounter::State.new(JSON.parse(File.read(File.join(tmp, 'e.json'))), data_path: File.join(tmp, 'e2.json'),
                                   creature_lookup: ->(id) { creature(id) },
                                   current_timestamp_fn: -> { { day_index: 0, round_of_day: @round } }, rounds_per_day: 14_400)
      expect(again.casting(@caster[:id]).first[:time]).to eq(unit: 'minutes', amount: 17, dice: '3d10', rolled: [4, 6, 7])
    end
  end

  describe 'beginning the cast' do
    it 'asks for nothing but the Spell: no dice, no target' do
      blob = builder
      hearsay = step(blob, 'spell')['options'].find { |o| o['value'] == 'Whisper to Spirits' }
      expect(hearsay['cast']).to include('roll' => false)
      dice = step(blob, 'dice')['options_map']['Whisper to Spirits']
      expect(dice.map { |o| [o['key'], o['auto']] }).to eq([[0, true]])
      expect(step(blob, 'target')['options_map']['Whisper to Spirits'].map { |o| o['auto'] }).to eq([true])
    end

    it 'pays the Mana, and spends no dice and touches no target' do
      out = cast('Whisper to Spirits', targets: [{ id: @other[:id] }])
      expect(out).to include('begun' => true, 'targets' => [])
      expect(out['pool_spends']).to eq([{ 'id' => @caster[:id], 'amount' => 0 }])
      expect(out['mana_spent']).to be > 0
      expect(mana_spent).to eq(out['mana_spent'])
    end
  end

  describe 'while casting' do
    it 'closes Reactions' do
      expect(es.creature_can_react?(@caster[:id])).to be true
      cast('Whisper to Spirits')
      expect(es.creature_can_react?(@caster[:id])).to be false
      expect(es.creature_can_react?(@other[:id])).to be true
    end

    it 'leaves the turn panel nothing but Stop casting and End Turn, on the turn it is begun in' do
      in_combat
      cast('Whisper to Spirits')
      expect(panel).to include('Casting Whisper to Spirits: 17 minutes (3d10: 4 + 6 + 7), until 00:27', 'Stop casting',
                               'data-ta-action="end_turn"', 'class="ta-cast-kept">maintained<')
      expect(panel).not_to include('data-ta-action="attack"', 'data-ta-action="cast"', 'data-ta-action="move"', MAINTAIN)
    end

    it 'shows on the tracker as a badge whose × stops it' do
      in_combat
      cast('Whisper to Spirits')
      expect(page).to include('Casting Whisper to Spirits<form method="post" action="/encounter/conditions/remove"')
    end

    it 'is ready when its Round has come, and holds its caster until it is finished' do
      cast('Whisper to Spirits')
      @round = 269
      expect(es.casting(@caster[:id]).first[:ready]).to be false
      @round = 270
      expect(es.casting(@caster[:id]).first).to include(ready: true, left: 0)
      expect(es.creature_can_react?(@caster[:id])).to be false
      expect(lines).to eq(['Whisper to Spirits: ready to finish'])
    end

    it 'is stopped by the Game Master: the Spell\'s Mana is not given back' do
      cast('Whisper to Spirits')
      spent = mana_spent
      expect(spent).to be > 0
      post '/encounter/conditions/remove', combatant_id: @caster[:id], kind: 'casting', name: 'Whisper to Spirits'
      expect(es.casting?(@caster[:id])).to be false
      expect(mana_spent).to eq(spent)
    end

    it 'gives way to a second cast of its Spell, begun before its time is up' do
      cast('Whisper to Spirits')
      @round = 150
      @dice.push(1, 2, 3)
      cast('Whisper to Spirits')
      expect(es.combatant(@caster[:id])[:casting].map { |e| e[:ends_on_round] }).to eq([210])
    end

    it 'goes on into a fight, and through its end' do
      cast('Whisper to Spirits')
      es.start_combat
      expect(es.casting?(@caster[:id])).to be true
      es.end_combat
      expect(es.casting?(@caster[:id])).to be true
    end
  end

  # encounter_design.md → Long Cast → Maintaining (author, 2026-12-08).
  describe 'maintaining the cast' do
    before do
      in_combat
      cast('Whisper to Spirits')
      next_turn
    end

    def conditions_of(combatant) = Conditions.store.instance_for(combatant[:creature_id]).active_effect_names

    it 'is offered on the turns after the one it was begun in' do
      expect(es.maintain_refusal(@caster[:id], 'Whisper to Spirits')).to be_nil
      expect(panel).to include(MAINTAIN, '>Maintain</button>', 'Stop casting', 'data-ta-action="end_turn"')
      expect(panel).not_to include('ta-cast-kept', 'data-ta-action="attack"', 'data-ta-action="cast"')
    end

    it 'takes both Main Actions, and keeps the cast through the end of the turn' do
      expect(es.main_actions_remaining(@caster[:id])).to eq(2)
      post '/encounter/long_cast/maintain', combatant_id: @caster[:id], kind: 'casting', name: 'Whisper to Spirits'
      expect(last_response.status).to eq(302)
      expect(es.main_actions_remaining(@caster[:id])).to eq(0)
      expect(es.weapon_attacks_only?(@caster[:id])).to be false
      expect(panel).to include('class="ta-cast-kept">maintained<')
      expect(panel).not_to include(MAINTAIN)
      next_turn
      expect(es.casting?(@caster[:id])).to be true
      expect(conditions_of(@caster)).to include('casting')
    end

    it 'ends with a turn that was not given to it, on the clock as it is' do
      next_turn
      expect(es.casting?(@caster[:id])).to be false
      expect(conditions_of(@caster)).not_to include('casting')
      expect(es.creature_can_react?(@caster[:id])).to be true
    end

    it 'is refused once a Main Action is spent, and a second time in a turn' do
      es.spend_main_action(@caster[:id])
      expect(es.maintain_refusal(@caster[:id], 'Whisper to Spirits')).to eq('needs both Main Actions')
      expect(es.maintain_long_cast(@caster[:id], 'Whisper to Spirits')).to be_nil
      expect(panel).to match(/#{Regexp.escape(MAINTAIN)}[^>]* disabled\s+title="Needs both Main Actions"/)
      next_turn
      expect(es.casting?(@caster[:id])).to be false
    end

    it 'is given once a turn, by the caster whose turn it is' do
      expect(es.maintain_long_cast(@caster[:id], 'Whisper to Spirits')).to include(spell_name: 'Whisper to Spirits')
      expect(es.maintain_refusal(@caster[:id], 'Whisper to Spirits')).to eq('maintained this turn')
      es.advance_turn
      expect(es.acting_combatant_id).to eq(@other[:id])
      expect(es.maintain_refusal(@caster[:id], 'Whisper to Spirits')).to eq('not its turn')
      expect(es.maintain_refusal(@caster[:id], 'Fire Dart')).to eq('not casting Fire Dart')
    end

    it 'is what a cast that is ready needs as well, until it is finished' do
      @round = 270
      expect(panel).to include('Whisper to Spirits: ready to finish', MAINTAIN, 'data-ta-action="cast">Finish Whisper to Spirits<')
      next_turn(maintain: 'Whisper to Spirits')
      expect(es.long_cast_ready?(@caster[:id], 'Whisper to Spirits')).to be true
      next_turn
      expect(es.casting?(@caster[:id])).to be false
    end

    it 'is beyond a caster left no Main Actions: stunned, the cast ends with its turn' do
      post '/encounter/conditions/add', combatant_id: @caster[:id], name: 'stunned'
      next_turn(maintain: 'Whisper to Spirits')
      expect(es.casting?(@caster[:id])).to be true
      expect(es.main_actions_remaining(@caster[:id])).to eq(0)
      expect(es.maintain_refusal(@caster[:id], 'Whisper to Spirits')).to eq('needs both Main Actions')
      next_turn
      expect(es.casting?(@caster[:id])).to be false
    end

    it 'is owed from the first turn of a fight by a cast begun before it' do
      es.end_combat
      es.start_combat
      es.set_acting_combatant(@caster[:id])
      es.begin_turn_for(@caster[:id])
      expect(es.maintain_refusal(@caster[:id], 'Whisper to Spirits')).to be_nil
      expect(panel).to include(MAINTAIN)
    end
  end

  describe 'finishing the cast' do
    before do
      cast('Whisper to Spirits')
      @begun = mana_spent
      @round = 270
    end

    it 'is all the Cast builder offers, with the dice and the target the Spell asks for' do
      allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for).and_return(dice_cap: 6, competency_modifier: nil)
      blob = builder
      expect(blob['title']).to include('finishes casting')
      spells = step(blob, 'spell')['options'].reject { |o| o['kind'] == 'info' }
      expect(spells.map { |o| o['label'] }).to eq(['Whisper to Spirits'])
      counts = step(blob, 'dice')['options_map']['Whisper to Spirits'].reject { |o| o['kind'] }.map { |o| o['value'].split('|').last.to_i }
      expect(counts.uniq.sort).to eq([4, 5, 6])
      expect(step(blob, 'target')['options_map']['Whisper to Spirits'].map { |o| o['value'] }).to eq(['none'])
    end

    it 'resolves the Spell as any cast is, its Mana already paid' do
      out = cast('Whisper to Spirits')
      expect(out).to include('finished' => true, 'mana_spent' => 0, 'sustain' => nil)
      expect(out['pool_spends']).to eq([{ 'id' => @caster[:id], 'amount' => 4 }])
      expect(mana_spent).to eq(@begun)
      expect(es.casting?(@caster[:id])).to be false
      expect(es.creature_can_react?(@caster[:id])).to be true
    end

    it 'is not done by a preview' do
      expect(cast('Whisper to Spirits', commit: false)).to include('finished' => true, 'committed' => false)
      expect(es.long_cast_ready?(@caster[:id], 'Whisper to Spirits')).to be true
    end

    it 'is the one action the turn panel offers, beside stopping' do
      in_combat
      panel = page[%r{<section class="turn-action".*?</section>}m]
      expect(panel).to include('Whisper to Spirits: ready to finish', 'Stop casting',
                               'data-ta-action="cast">Finish Whisper to Spirits<', 'data-ta-action="end_turn"')
      expect(panel).not_to include('data-ta-action="attack"', 'data-ta-action="move"')
    end

    it 'shows on the tracker as ready' do
      in_combat
      expect(page).to include('Whisper to Spirits: ready<form method="post" action="/encounter/conditions/remove"')
    end
  end

  describe 'a cast counted in turns' do
    it 'is begun on one turn and finished on its last' do
      in_combat
      out = cast('Detect Overt Magic')
      expect(out).to include('begun' => true)
      expect(out['sustain']['time']).to eq('unit' => 'turns', 'amount' => 10, 'dice' => nil)
      expect(lines).to eq(['Casting Detect Overt Magic: turn 1 of 10'])
      next_turn
      expect(lines).to eq(['Casting Detect Overt Magic: turn 2 of 10'])
      8.times { next_turn(maintain: 'Detect Overt Magic') }
      expect(lines).to eq(['Detect Overt Magic: ready to finish'])
      expect(cast('Detect Overt Magic')).to include('finished' => true)
      expect(es.casting?(@caster[:id])).to be false
    end

    it 'waits for its caster once it is ready, turn after turn it is maintained in' do
      in_combat
      cast('Detect Overt Magic')
      next_turn
      11.times { next_turn(maintain: 'Detect Overt Magic') }
      expect(es.long_cast_ready?(@caster[:id], 'Detect Overt Magic')).to be true
      next_turn
      expect(es.casting?(@caster[:id])).to be false
    end

    it 'is cast at once out of Combat, where no turns are counted' do
      out = cast('Detect Overt Magic')
      expect(out['begun']).to be_nil
      expect(out['sustain']).to be_nil
      expect(out['pool_spends']).to eq([{ 'id' => @caster[:id], 'amount' => 4 }])
      expect(es.casting?(@caster[:id])).to be false
    end

    it 'is ready to finish when the fight ends' do
      in_combat
      cast('Detect Overt Magic')
      es.end_combat
      expect(lines).to eq(['Detect Overt Magic: ready to finish'])
    end

    it 'goes on into the next fight' do
      in_combat
      cast('Detect Overt Magic')
      es.end_combat
      es.start_combat
      expect(es.long_cast_ready?(@caster[:id], 'Detect Overt Magic')).to be true
    end
  end

  it 'holds nobody for a Spell cast within its turn' do
    out = cast('Fire Dart')
    expect(out['sustain']).to be_nil
    expect(es.casting?(@caster[:id])).to be false
  end

  # encounter_design.md → While casting: the `casting` Condition.
  describe 'the casting Condition' do
    def conditions_of(combatant) = Conditions.store.instance_for(combatant[:creature_id]).active_effect_names

    it 'is laid as the cast is begun and lifted as it is finished' do
      expect(conditions_of(@caster)).not_to include('casting')
      cast('Whisper to Spirits')
      expect(conditions_of(@caster)).to include('casting')
      expect(conditions_of(@other)).not_to include('casting')
      @round = 270
      expect(cast('Whisper to Spirits')).to include('finished' => true)
      expect(conditions_of(@caster)).not_to include('casting')
    end

    it 'is lifted as the cast is stopped' do
      cast('Whisper to Spirits')
      post '/encounter/conditions/remove', combatant_id: @caster[:id], kind: 'casting', name: 'Whisper to Spirits'
      expect(conditions_of(@caster)).not_to include('casting')
    end

    it 'is lifted when damage breaks the cast' do
      cast('Whisper to Spirits')
      es.apply_damage(@caster[:id], 6, 'slashing', save_resolver: ->(_) { false })
      expect(es.casting?(@caster[:id])).to be false
      expect(conditions_of(@caster)).not_to include('casting')
    end

    it 'stays until the last of two casts is over' do
      in_combat
      cast('Whisper to Spirits')
      cast('Detect Overt Magic')
      es.cancel_long_cast(@caster[:id], 'Whisper to Spirits', reason: 'caller')
      expect(conditions_of(@caster)).to include('casting')
      es.cancel_long_cast(@caster[:id], 'Detect Overt Magic', reason: 'caller')
      expect(conditions_of(@caster)).not_to include('casting')
    end

    it 'stops the casts it stands for when the Game Master takes it off' do
      cast('Whisper to Spirits')
      post '/encounter/conditions/remove', combatant_id: @caster[:id], name: 'casting'
      expect(es.casting?(@caster[:id])).to be false
      expect(conditions_of(@caster)).not_to include('casting')
    end

    it 'goes with a Combatant taken out of the Encounter' do
      cast('Whisper to Spirits')
      es.remove_combatant(@caster[:id])
      expect(conditions_of(@caster)).not_to include('casting')
    end

    it 'shows on the tracker once: the cast\'s own badge stands for it' do
      in_combat
      cast('Whisper to Spirits')
      body = page
      expect(body).to include('Casting Whisper to Spirits<form')
      expect(body).not_to include('Casting<form')
    end

    it 'is laid again on a state loaded with a cast in it' do
      cast('Whisper to Spirits')
      Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c2.json'))
      loaded = Encounter::State.load(data_path: File.join(tmp, 'e.json'), creature_lookup: ->(id) { creature(id) })
      expect(conditions_of(@caster)).not_to include('casting')
      loaded.sync_casting_conditions
      expect(conditions_of(@caster)).to include('casting')
      expect(conditions_of(@other)).not_to include('casting')
    end

    describe 'laid by hand, with no Long Cast behind it' do
      # Laid on its own turn for two turns: the turn it is in is not one of them.
      before do
        in_combat
        post '/encounter/conditions/add', combatant_id: @caster[:id], name: 'casting', turns: '2'
      end

      it 'holds the Combatant: no Reactions, and nothing on its turn but Stop casting and End Turn' do
        expect(es.casting?(@caster[:id])).to be false
        expect(es.cast_only?(@caster[:id])).to be true
        expect(es.cast_only?(@other[:id])).to be false
        expect(es.creature_can_react?(@caster[:id])).to be false
        panel = page[%r{<section class="turn-action".*?</section>}m]
        expect(panel).to include('Casting: 3 turns left', 'Stop casting', 'data-ta-action="end_turn"')
        expect(panel).not_to include('data-ta-action="attack"', 'data-ta-action="cast"', 'data-ta-action="move"')
      end

      it 'shows on the tracker with its turns, and a × that takes it off' do
        expect(page).to include('Casting (3 turns)<form method="post" action="/encounter/conditions/remove"')
      end

      it 'is taken off by Stop casting' do
        panel = page[%r{<section class="turn-action".*?</section>}m]
        form = panel[%r{<form method="post" action="/encounter/conditions/remove" class="ta-casting">.*?</form>}m]
        expect(form).to include('name="name" value="casting"')
        expect(form).not_to include('name="kind"')
        post '/encounter/conditions/remove', combatant_id: @caster[:id], name: 'casting'
        expect(es.cast_only?(@caster[:id])).to be false
        expect(es.creature_can_react?(@caster[:id])).to be true
      end

      it 'runs out with its turns' do
        next_turn = lambda do
          es.advance_turn
          es.advance_turn until es.acting_combatant_id == @caster[:id]
          es.start_turn(@caster[:id])
        end
        2.times do
          next_turn.call
          expect(es.cast_only?(@caster[:id])).to be true
        end
        next_turn.call
        expect(es.cast_only?(@caster[:id])).to be false
      end
    end
  end
end
