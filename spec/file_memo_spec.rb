require 'spec_helper'
require 'tmpdir'
require 'file_memo'
require 'conditions'
require 'equipment'
require 'common_docs'
require 'sheet_cards'

# Parsed rules files are kept between requests and re-read only when a
# source file changes.
RSpec.describe FileMemo do
  let(:dir)  { Dir.mktmpdir('file-memo') }
  let(:file) { File.join(dir, 'rules.yaml') }

  before do
    FileMemo.reset!
    File.write(file, 'one')
  end

  after do
    FileMemo.reset!
    FileUtils.remove_entry(dir) if File.exist?(dir)
  end

  def rewrite(path, content)
    File.write(path, content)
    File.utime(Time.now + 5, Time.now + 5, path)
  end

  context 'looking at the files on every call' do
    before { stub_const('FileMemo::CHECK_INTERVAL', 0) }

    it 'builds the value once while the file is unchanged' do
      builds = 0
      3.times { FileMemo.fetch(:k, files: [file]) { builds += 1; File.read(file) } }
      expect(builds).to eq(1)
      expect(FileMemo.fetch(:k, files: [file]) { raise 'not rebuilt' }).to eq('one')
    end

    it 'rebuilds when the file changes' do
      FileMemo.fetch(:k, files: [file]) { File.read(file) }
      rewrite(file, 'two')
      expect(FileMemo.fetch(:k, files: [file]) { File.read(file) }).to eq('two')
    end

    it 'rebuilds when a file joins or leaves a watched glob' do
      glob = File.join(dir, '*.yaml')
      count = -> { FileMemo.fetch(:g, glob: glob) { Dir.glob(glob).length } }
      expect(count.call).to eq(1)

      File.write(File.join(dir, 'extra.yaml'), 'x')
      expect(count.call).to eq(2)

      File.delete(File.join(dir, 'extra.yaml'))
      expect(count.call).to eq(1)
    end

    it 'keeps separate keys apart' do
      expect(FileMemo.fetch(:a, files: [file]) { 'A' }).to eq('A')
      expect(FileMemo.fetch(:b, files: [file]) { 'B' }).to eq('B')
      expect(FileMemo.fetch(:a, files: [file]) { 'other' }).to eq('A')
    end

    it 'does not remember a build that raised' do
      expect { FileMemo.fetch(:k, files: [file]) { raise 'bad yaml' } }.to raise_error('bad yaml')
      expect(FileMemo.fetch(:k, files: [file]) { 'recovered' }).to eq('recovered')
    end
  end

  it 'looks at the files at most once per interval' do
    FileMemo.fetch(:k, files: [file]) { File.read(file) }
    rewrite(file, 'two')
    expect(FileMemo.fetch(:k, files: [file]) { File.read(file) }).to eq('one')

    stub_const('FileMemo::CHECK_INTERVAL', 0)
    expect(FileMemo.fetch(:k, files: [file]) { File.read(file) }).to eq('two')
  end

  describe 'the shared catalogs' do
    it 'hands out one Conditions catalog, equal to a freshly loaded one' do
      shared = Conditions::Catalog.shared
      expect(Conditions::Catalog.shared).to equal(shared)

      fresh = Conditions::Catalog.load
      expect(shared.config).to eq(fresh.config)
      expect(shared.afflictions).to eq(fresh.afflictions)
      expect(shared.effect_names).to eq(fresh.effect_names)
      expect(fresh).not_to equal(shared) # `load` still builds a private copy
    end

    it 'hands out one set of Loot Tables, equal to a freshly loaded one' do
      shared = Equipment::LootTables.shared
      expect(Equipment::LootTables.shared).to equal(shared)

      fresh = Equipment::LootTables.load
      expect(shared.tables).to eq(fresh.tables)
      expect(shared.option_lists).to eq(fresh.option_lists)
    end
  end
end

# docs/project/server_performance.md → Rules files: what is read from
# docs/common/ is kept until a file there changes.
RSpec.describe 'CommonDocs kept pages' do
  let(:root) { Dir.mktmpdir('common-docs') }
  let(:design) { File.join(root, 'demo', 'demo_design.md') }

  before do
    FileMemo.reset!
    stub_const('FileMemo::CHECK_INTERVAL', 0)
    stub_const('CommonDocs::ROOT', root)
    FileUtils.mkdir_p(File.join(root, 'demo'))
    File.write(design, "# Demo — Design\n\n@chapter 1 Demo\n\n@player\nFirst words.\n")
    File.write(File.join(root, 'demo', 'demo_tests.md'), "Case one.\n")
  end

  after do
    FileMemo.reset!
    FileUtils.remove_entry(root) if File.exist?(root)
  end

  def rewrite(path, content)
    File.write(path, content)
    File.utime(Time.now + 5, Time.now + 5, path)
  end

  def concept = CommonDocs.find('demo')

  it 'renders a page once while the files are unchanged' do
    first = CommonDocs.render_design(concept, audience: :dm)
    tests = CommonDocs.render_tests(concept)
    expect(first).to include('First words.')
    expect(tests).to include('Case one.')

    expect(DocMarkdown).not_to receive(:render)
    expect(CommonDocs.render_design(concept, audience: :dm)).to eq(first)
    expect(CommonDocs.render_tests(concept)).to eq(tests)
  end

  it 'hands each caller a String of its own' do
    first = CommonDocs.render_design(concept, audience: :dm)
    first << '<p>added by the caller</p>'
    expect(CommonDocs.render_design(concept, audience: :dm)).not_to include('added by the caller')
  end

  it 'keeps the player\'s page apart from the DM\'s' do
    dm = CommonDocs.render_design(concept, audience: :dm)
    player = CommonDocs.render_design(concept, audience: :player)
    expect(dm).to include('Player-facing')
    expect(player).not_to include('Player-facing')
    expect(CommonDocs.render_design(concept, audience: :dm)).to eq(dm)
  end

  it 'shows an edited document on the next request' do
    CommonDocs.render_design(concept, audience: :dm)
    rewrite(design, "# Demo — Design\n\n@chapter 1 Demo\n\n@player\nSecond words.\n")

    page = CommonDocs.render_design(concept, audience: :dm)
    expect(page).to include('Second words.')
    expect(page).not_to include('First words.')
  end

  it 'sees a concept folder that appears or goes' do
    expect(CommonDocs.concepts.map(&:key)).to eq(['demo'])

    FileUtils.mkdir_p(File.join(root, 'extra'))
    File.write(File.join(root, 'extra', 'extra_design.md'), "# Extra\n")
    expect(CommonDocs.concepts.map(&:key)).to eq(%w[demo extra])

    FileUtils.remove_entry(File.join(root, 'extra'))
    expect(CommonDocs.concepts.map(&:key)).to eq(['demo'])
  end

  it 'reads a document outside docs/common/ every time' do
    outside = Dir.mktmpdir('outside-docs')
    path = File.join(outside, 'loose_glossary.md')
    reads = 0
    2.times { CommonDocs.kept([:loose, path], path) { reads += 1 } }
    expect(reads).to eq(2)

    inside = 0
    2.times { CommonDocs.kept([:demo, design], design) { inside += 1 } }
    expect(inside).to eq(1)
  ensure
    FileUtils.remove_entry(outside) if outside && File.exist?(outside)
  end

  it 'hands each caller its own concepts' do
    CommonDocs.concepts.first.title = 'Changed'
    expect(CommonDocs.concepts.first.title).to eq('Demo')
  end
end

