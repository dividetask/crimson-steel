require 'spec_helper'
require 'tmpdir'
require 'creatures'

RSpec.describe Creatures::Dataset do
  let(:dir) { Dir.mktmpdir('creatures') }
  after do
    described_class.reset!
    FileUtils.remove_entry(dir)
  end

  ATTRS = { 'str' => 10, 'dex' => 10, 'con' => 10, 'int' => 10, 'wis' => 10, 'cha' => 10 }.freeze

  def write(name, recs)
    recs = recs.map { |r| { 'attributes' => ATTRS }.merge(r) }
    File.write(File.join(dir, name), { 'characters' => recs }.to_yaml)
  end

  it "keeps the campaign's own creature when a shipped example later uses its id" do
    write('creatures_data_mine.yaml', [{ 'id' => 2001, 'name' => 'Gnoll 1', 'race' => 'gnoll', 'group' => 'enemy' }])
    described_class.data_dir = dir
    expect { described_class.load! }.to output(/2001/).to_stderr
    expect(described_class.get(2001)[:name]).to eq('Gnoll 1')
    expect(described_class.ids_in_load_order.count(2001)).to eq(1)
  end

  it 'keeps nothing from a load that fails' do
    write('creatures_data_a.yaml', [{ 'id' => 9001, 'name' => 'A', 'race' => 'human' }])
    write('creatures_data_b.yaml', [{ 'id' => 9001, 'name' => 'B', 'race' => 'human' }])
    described_class.data_dir = dir
    expect { described_class.all }.to raise_error(ArgumentError, /9001/)
    expect { described_class.all }.to raise_error(ArgumentError, /9001/)
  end

  it "copies the examples into a campaign's data and stops reading them" do
    write('creatures_data_mine.yaml', [{ 'id' => 2950, 'name' => 'Gnoll 9', 'race' => 'gnoll', 'group' => 'enemy' }])
    described_class.data_dir = dir
    pcs = described_class.all.values.select { |r| r[:source] == 'creatures_data_pcs.yaml' }
    expect(File).to exist(File.join(dir, 'creatures_data_pcs.yaml'))
    described_class.reset!
    described_class.data_dir = dir
    expect(described_class.all.values.select { |r| r[:source] == 'creatures_data_pcs.yaml' }).to eq(pcs)
  end
end
