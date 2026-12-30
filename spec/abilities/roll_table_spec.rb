require_relative 'support'
require 'encounter'

# Roll Tables (roll_tables.yaml): a named die-table an Ability fires on
# via its `roll_table:` field. Exercised against the shipped catalog plus
# a few inline validation cases.
RSpec.describe 'Abilities roll tables' do
  describe 'the shipped Kesser Reversal Table' do
    let(:table) { Abilities.roll_table('Kesser Reversal Table') }

    it 'loads a d10 table with one entry per face' do
      expect(table['die']).to eq(10)
      expect(table['entries'].keys.sort).to eq((1..10).to_a)
    end

    it 'carries a name and effect per entry' do
      expect(table['entries'][1]['name']).to eq('Disaster')
      expect(table['entries'][10]['name']).to eq('Crit')
      expect(table['entries'][4]['effect']).to include('free weapon attack')
    end

    it 'is the table Kesser\'s Gambit points at' do
      expect(Abilities.roll_table_for("Kesser's Gambit")).to eq('Kesser Reversal Table')
    end

    it 'returns nil for an unknown table' do
      expect(Abilities.roll_table('No Such Table')).to be_nil
    end
  end

  describe 'the shipped spirit tables' do
    it 'reads a face through a range of faces' do
      town = Abilities.roll_table('Town Spirits')
      expect((1..10).map { |f| Abilities.roll_table_row(town, f)['name'] })
        .to eq(['Wilderness', 'City Animal', 'City Animal', *(['Humanoid'] * 7)])
      expect(Abilities.roll_table_row(town, 11)).to be_nil
    end

    it 'names the tables to roll next' do
      town = Abilities.roll_table('Town Spirits')
      expect(Abilities.roll_table_row(town, 2)['roll']).to eq(['City Animal Spirits'])
      expect(Abilities.roll_table_row(town, 9)['roll']).to eq(['Humanoid Spirits', 'Human Agenda'])
    end

    it 'has rows that are a name and nothing more' do
      expect(Abilities.roll_table_row(Abilities.roll_table('Humanoid Spirits'), 2)).to eq('name' => 'Baker')
    end

    it 'rolls a table keyed by ranges' do
      rolled = Encounter::RollTable.roll_named('Nature Spirits', face: 4)
      expect(rolled).to include(die: 10, face: 4, name: 'Water spirit', effect: '')
    end

    it 'lists the tables Hearsay has its caster roll, and fires none of them' do
      expect(Abilities.roll_tables_for('Hearsay')).to eq(['Town Spirits', 'Spirit Interests'])
      expect(Abilities.roll_table_for('Hearsay')).to be_nil
      expect(Abilities.roll_tables_for("Kesser's Gambit")).to eq(['Kesser Reversal Table'])
    end
  end

  describe 'validation' do
    def catalog(catalog_entries, roll_tables)
      Abilities::Catalog.new(config: Abilities::Config.load,
                             catalog: catalog_entries, roll_tables: roll_tables)
    end

    it 'rejects a table missing a face within 1..die' do
      c = catalog({}, { 'T' => { 'die' => 2,
                                 'entries' => { 1 => { 'name' => 'a', 'effect' => 'x' } } } })
      expect { c.validate! }.to raise_error(ArgumentError, /missing the entry for face 2/)
    end

    it 'accepts an entry that is a name and nothing more' do
      c = catalog({}, { 'T' => { 'die' => 1, 'entries' => { 1 => { 'name' => 'a' } } } })
      expect(c.validate!).to be true
    end

    it 'rejects an entry missing its name' do
      c = catalog({}, { 'T' => { 'die' => 1, 'entries' => { 1 => { 'effect' => 'x' } } } })
      expect { c.validate! }.to raise_error(ArgumentError, /face 1 is missing name/)
    end

    it 'accepts ranges of faces that cover the die once' do
      c = catalog({}, { 'T' => { 'die' => 4, 'entries' => { 1 => { 'name' => 'a' }, '2-3' => { 'name' => 'b' }, 4 => { 'name' => 'c' } } } })
      expect(c.validate!).to be true
    end

    it 'rejects a face covered twice, and a range that leaves the die' do
      twice = catalog({}, { 'T' => { 'die' => 3, 'entries' => { '1-2' => { 'name' => 'a' }, '2-3' => { 'name' => 'b' } } } })
      expect { twice.validate! }.to raise_error(ArgumentError, /more than one entry for face 2/)
      outside = catalog({}, { 'T' => { 'die' => 3, 'entries' => { '1-4' => { 'name' => 'a' } } } })
      expect { outside.validate! }.to raise_error(ArgumentError, /entries outside 1\.\.3: \[4\]/)
    end

    it 'takes a list of tables to roll next, written or not, and nothing else' do
      ok = catalog({}, { 'T' => { 'die' => 1, 'entries' => { 1 => { 'name' => 'a', 'roll' => ['Not Written Yet'] } } } })
      expect(ok.validate!).to be true
      bad = catalog({}, { 'T' => { 'die' => 1, 'entries' => { 1 => { 'name' => 'a', 'roll' => 'Other' } } } })
      expect { bad.validate! }.to raise_error(ArgumentError, /roll must be a list of table names/)
    end

    it 'rejects a Spell whose list of tables names one that does not exist' do
      c = catalog({ 'S' => { 'type' => 'spell', 'roll_table' => ['T', 'Ghost Table'] } },
                  { 'T' => { 'die' => 1, 'entries' => { 1 => { 'name' => 'a' } } } })
      expect { c.validate! }.to raise_error(ArgumentError, /unknown roll_table "Ghost Table"/)
    end

    it 'rejects an Ability pointing at an unknown roll_table' do
      c = catalog({ 'A' => { 'type' => 'talent', 'roll_table' => 'Ghost Table' } }, {})
      expect { c.validate! }.to raise_error(ArgumentError, /unknown roll_table "Ghost Table"/)
    end
  end
end
