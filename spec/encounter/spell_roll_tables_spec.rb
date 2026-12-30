require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → Roll Tables of a Spell: cases in
# encounter_tests.md → Roll Tables of a Spell.
RSpec.describe 'Roll Tables of a Spell', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  def faces(*list)
    rng = Object.new
    rng.define_singleton_method(:rand) { |_range| list.shift or raise 'out of dice' }
    rng
  end

  describe 'a draw' do
    it 'rolls the table, then the tables its row sends to' do
      rows = Encounter::RollTable.draw('Town Spirits', rng: faces(5, 2))
      expect(rows).to eq([{ table: 'Town Spirits', die: 10, face: 5, name: 'Humanoid', effect: '' },
                          { table: 'Humanoid Spirits', die: 10, face: 2, name: 'Baker', effect: '' }])
    end

    it 'names a table that is not written yet, and rolls nothing on it' do
      rows = Encounter::RollTable.draw('Town Spirits', rng: faces(1, 10))
      expect(rows.map { |r| [r[:table], r[:name], r[:missing]] })
        .to eq([['Town Spirits', 'Wilderness', nil], ['Wilderness Spirits', 'Druid', nil],
                ['Druid Agenda', nil, true], ['Wild Agenda', nil, true]])
    end

    it 'reads table by table, with the dice as they fell' do
      draw = Encounter::RollTable.draw_each(['Town Spirits', 'Spirit Interests'], rng: faces(5, 2, 3))
      expect(draw[:text]).to eq('Town Spirits: Humanoid → Baker · Spirit Interests: Something lost or taken (d10: 5, 2, 3)')
      expect(draw[:rolls].size).to eq(3)
    end

    it 'reads an unwritten table as one' do
      draw = Encounter::RollTable.draw_each(['Town Spirits', 'Spirit Interests'], rng: faces(1, 10, 5))
      expect(draw[:text]).to eq('Town Spirits: Wilderness → Druid → Druid Agenda (no table yet) → Wild Agenda (no table yet)' \
                                ' · Spirit Interests: A death it witnessed (d10: 1, 10, 5)')
    end
  end

  describe 'a cast' do
    let(:tmp) { Dir.mktmpdir('spell-roll-tables') }
    after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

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
        id == 'c1' ? [{ name: 'Whisper to Spirits', source: 'class:bard' }] : []
      end
      obj
    end

    # The casting time (3d10), then two draws: three tables each.
    let(:dice) { [4, 6, 7, 5, 2, 3, 2, 9, 10] }
    let(:es) { Encounter.state }

    before do
      allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
      allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for).and_return(dice_cap: 6, competency_modifier: nil)
      allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
      Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
      @round = 100
      Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                                 creature_lookup: ->(id) { creature(id) },
                                                 current_timestamp_fn: -> { { day_index: 0, round_of_day: @round } },
                                                 rounds_per_day: 14_400, rng: faces(*dice))
      @caster, @other = %w[c1 c2].map { |id| Encounter.state.add_combatant(id) }
      header 'Host', 'localhost'
    end

    def cast(successes: 2, commit: true, aces: 0)
      post '/encounter/resolve_cast', JSON.generate(
        commit: commit, spell_name: 'Whisper to Spirits', spell: { name: 'Whisper to Spirits' },
        caster: { id: @caster[:id], dice: 4, speed: 0, successes: successes, aces: aces }, targets: []
      ), 'CONTENT_TYPE' => 'application/json'
      expect(last_response.status).to eq(200), last_response.body
      JSON.parse(last_response.body)
    end

    def builder
      get "/encounter/cast_builder?caster_id=#{@caster[:id]}"
      JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
    end

    def step(blob, key) = blob['steps'].find { |st| st['key'] == key }

    BAKER = 'Town Spirits: Humanoid → Baker · Spirit Interests: Something lost or taken (d10: 5, 2, 3)'.freeze
    BIRD  = 'Town Spirits: City Animal → Bird spirit · Spirit Interests: Something it could not understand (d10: 2, 9, 10)'.freeze

    def finish(**opts)
      cast
      @round = 270
      cast(**opts)
    end

    it 'rolls nothing as a Long Cast is begun' do
      out = cast
      expect(out).to include('begun' => true)
      expect(out).not_to include('roll_tables', 'draws')
      expect(es.spell_draws(@caster[:id])).to eq([])
    end

    it 'asks for the casting check and no target' do
      cast
      @round = 270
      blob = builder
      counts = step(blob, 'dice')['options_map']['Whisper to Spirits'].reject { |o| o['kind'] }.map { |o| o['value'].split('|').last.to_i }
      expect(counts.uniq.sort).to eq([4, 5, 6])
      expect(step(blob, 'target')['options_map']['Whisper to Spirits']).to match([a_hash_including('value' => 'none', 'auto' => true)])
    end

    it 'names the tables in a preview, and rolls none' do
      out = finish(commit: false)
      expect(out['roll_tables']).to eq('tables' => ['Town Spirits', 'Spirit Interests'], 'times' => 2)
      expect(out).not_to include('draws')
      expect(es.spell_draws(@caster[:id])).to eq([])
    end

    it 'rolls them once per Success as the cast is committed, and keeps the draws on the caster' do
      out = finish
      expect(out['draws'].map { |d| d['text'] }).to eq([BAKER, BIRD])
      expect(es.spell_draws(@caster[:id])).to eq([{ spell_name: 'Whisper to Spirits', lines: [BAKER, BIRD] }])
      expect(es.spell_draws(@other[:id])).to eq([])
    end

    it 'rolls nothing on a check with no Success' do
      out = finish(successes: 0)
      expect(out['roll_tables']).to include('times' => 0)
      expect(out['draws']).to eq([])
      expect(es.spell_draws(@caster[:id])).to eq([])
    end

    it 'keeps the draws over a restart' do
      finish
      again = Encounter::State.load(data_path: File.join(tmp, 'e.json'), creature_lookup: ->(id) { creature(id) })
      expect(again.spell_draws(@caster[:id])).to eq([{ spell_name: 'Whisper to Spirits', lines: [BAKER, BIRD] }])
    end

    it 'shows them to the Game Master until they are cleared' do
      finish
      es.start_combat
      es.set_phase('combat')
      es.set_acting_combatant(@other[:id])
      es.begin_turn_for(@other[:id])
      # The page draws the acting Creature's sheet below the panel: not this spec's.
      allow(CreatureSheet).to receive(:build).and_return(nil)
      get '/encounter'
      body = last_response.body.force_encoding('UTF-8')
      expect(body).to include(CGI.escapeHTML(BAKER), CGI.escapeHTML(BIRD), 'name="kind" value="drawn"')

      post '/encounter/conditions/remove', combatant_id: @caster[:id], kind: 'drawn', name: 'Whisper to Spirits'
      expect(es.spell_draws(@caster[:id])).to eq([])
      get '/encounter'
      expect(last_response.body).not_to include('name="kind" value="drawn"')
    end

    # encounter_design.md → A Critical.
    context 'cast with a Critical' do
      let(:aces) { DiceResolution.config.critical_ace_threshold }
      let(:need) { DiceResolution.config.critical_success_threshold }
      # The casting time, then three dice a draw.
      let(:dice) { [4, 6, 7] + [5, 2, 3] * need }

      def draw_cards
        get '/dm'
        expect(last_response.status).to eq(200)
        last_response.body.force_encoding('UTF-8')
      end

      it 'says so to the Game Master, on the cast and on its draws' do
        out = finish(successes: need, aces: aces)
        expect(out['critical']).to be true
        expect(es.spell_draws(@caster[:id]).first).to include(critical: true)
        expect(draw_cards).to include('Whisper to Spirits · Critical')
      end

      it 'is none short of the Aces' do
        out = finish(successes: need, aces: aces - 1)
        expect(out).not_to include('critical')
        expect(es.spell_draws(@caster[:id]).first).not_to include(:critical)
        expect(draw_cards).to include('— Whisper to Spirits').and(satisfy { |b| !b.include?('· Critical') })
      end

      it 'is none as the cast is only begun' do
        expect(cast(successes: need, aces: aces)).not_to include('critical')
      end
    end

    context 'cast again' do
      # A second casting time (3 minutes), then one draw.
      let(:dice) { [4, 6, 7, 5, 2, 3, 2, 9, 10, 1, 1, 1, 7, 7, 7] }

      it 'puts the new draws in place of the last' do
        finish
        cast
        @round = 300
        cast(successes: 1)
        expect(es.spell_draws(@caster[:id])).to eq(
          [{ spell_name: 'Whisper to Spirits',
             lines: ['Town Spirits: Humanoid → Sailor · Spirit Interests: Something it badly wanted (d10: 7, 7, 7)'] }]
        )
      end
    end
  end
end
