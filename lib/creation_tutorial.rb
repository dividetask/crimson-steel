require 'yaml'
require 'common_docs'
require 'doc_markdown'
require 'doc_blocks'
require 'file_memo'

# The rules introduction read while making or rebuilding a Player Character
# on a tablet (docs/project/player_creation.md → The tutorial). Its text is
# docs/common/creatures/creation_tutorial.yaml; each page goes to the app as
# the blocks the Compendium tab already draws (lib/doc_blocks.rb).
module CreationTutorial
  module_function

  PATH = File.expand_path('../docs/common/creatures/creation_tutorial.yaml', __dir__)
  PARTS = { fundamentals: 'Fundamentals', combat: 'Combat', gear: 'Gear' }.freeze
  SPELL_LISTS = { 'familiar' => 'Like a D&D spell', 'iconic' => 'Iconic here',
                  'different' => 'Not what its name suggests' }.freeze

  def source
    FileMemo.fetch(:creation_tutorial_source, files: [PATH]) { YAML.safe_load(File.read(PATH, encoding: 'UTF-8'), aliases: true) || {} }
  end

  # { fundamentals:, combat:, gear: [page], classes: { key => [page] } }; a
  # page is { title:, blocks:, items: }.
  def catalog
    PARTS.transform_values { |name| pages(source[name]) }
         .merge(classes: (source['Class Guide'] || {}).to_h { |key, list| [key.to_s, pages(list)] })
  end

  def pages(list)
    Array(list).filter_map { |entry| page(entry) }
  end

  def page(entry)
    entry = (source['Shared'] || {})[entry['shared'].to_s] if entry.is_a?(Hash) && entry['shared']
    return nil unless entry.is_a?(Hash)
    md = [entry['text'].to_s, spell_lists(entry['spells'])].reject(&:empty?).join("\n\n")
    { title: entry['title'].to_s, blocks: DocBlocks.from_html(DocMarkdown.render(expand(md))), items: entry['items'] == true }
  end

  def expand(md)
    concept = CommonDocs.find('creatures')
    own = md.gsub('{{chart: perform types}}') { perform_types }.gsub('{{chart: perform spells}}') { perform_spells }
    CommonDocs.substitute(own, CommonDocs.substitution_values(concept), concept: concept)
  end

  # ---- The Bard's charts ---------------------------------------------------

  def performs
    defined = (CommonDocs.lookup('skills.yaml > Skills > perform_ > defined', {}) rescue nil)
    defined.is_a?(Hash) ? defined : {}
  end

  def perform_label(key, entry) = (entry['label'] || key.to_s.tr('_', ' ').capitalize).to_s

  def perform_types
    rows = performs.map { |key, e| [perform_label(key, e), e['instrument'] ? 'Instrument' : 'Performance', e['description'].to_s] }
    table(['Performance', 'Kind', 'What it is'], rows)
  end

  def perform_spells
    details = PlayerCreation.perform_details
    rows = performs.map do |key, e|
      d = details["perform_#{key}"] || {}
      [perform_label(key, e), Array(d[:versatile]).join(', '), Array(d[:spells]).map { |s| s[:name] }.join(', ')]
    end
    table(['Performance', 'Versatile Performance', 'Its own spells'], rows)
  end

  def table(head, rows)
    line = ->(cells) { "| #{cells.map { |c| c.to_s.gsub('|', '/') }.join(' | ')} |" }
    [line.(head), line.(head.map { '---' }), *rows.map(&line)].join("\n")
  end

  # ---- Spells to consider --------------------------------------------------

  def spell_lists(spec)
    return '' unless spec.is_a?(Hash)
    SPELL_LISTS.filter_map do |key, heading|
      rows = Array(spec[key]).map { |row| spell_line(row) }
      "**#{heading}**\n\n#{rows.join("\n")}" if rows.any?
    end.join("\n\n")
  end

  def spell_line(row)
    name = row['spell'].to_s
    like = row['like'].to_s
    note = row['note'].to_s
    line = "- **#{name}**"
    line += ": like #{like}." unless like.empty?
    line += "#{like.empty? ? ':' : ''} #{note}" unless note.empty?
    line
  end

  # ---- Items of note -------------------------------------------------------

  # What the Gear part lists: the magical Items among `stacks`, as
  # [{ name:, description: }].
  def notable_items(stacks, catalog = Equipment.catalog)
    Array(stacks).select { |s| notable?(s) }.map do |s|
      { name: (CreatureSheet.item_display_name(s, catalog) rescue Equipment::DisplayName.call(s, catalog)).to_s,
        description: item_text(s, catalog) }
    end
  end

  def notable?(stack)
    stack.tier.to_i.positive? || stack.properties.any? || !stack.stored_spell.to_s.empty? ||
      stack.inscribed_spells.any? || !stack.guidance_bonus.nil? || !stack.description.to_s.empty?
  end

  def item_text(stack, catalog)
    own = (Equipment::Details.item_details(stack, catalog)[:description] rescue nil).to_s
    return own unless own.empty?
    spell = stack.stored_spell.to_s
    spell.empty? ? '' : (Abilities.lookup(spell) || {})['description'].to_s
  end
end
