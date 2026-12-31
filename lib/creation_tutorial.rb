require 'yaml'
require 'common_docs'
require 'doc_markdown'
require 'doc_blocks'
require 'file_memo'
require 'tutorial_diagrams'
require 'item_mechanics'
require 'spell_icons'

# The rules introduction read while making or rebuilding a Player Character
# on a tablet (docs/project/player_creation.md → The tutorial). Its text is
# docs/common/creatures/creation_tutorial.yaml; each page's text goes to the
# app as the blocks the Compendium tab already draws (lib/doc_blocks.rb), with
# a picture and rows of its own beside them.
module CreationTutorial
  module_function

  PATH = File.expand_path('../docs/common/creatures/creation_tutorial.yaml', __dir__)
  PUBLIC = File.expand_path('../public', __dir__)
  PARTS = { fundamentals: 'Fundamentals', combat: 'Combat', gear: 'Gear' }.freeze
  SPELL_LISTS = { 'familiar' => 'Like a D&D spell', 'iconic' => 'Iconic here',
                  'different' => 'Not what its name suggests' }.freeze
  FORMS = /\A(Potion|Oil|Orb|Scroll) of /

  def source
    FileMemo.fetch(:creation_tutorial_source, files: [PATH]) { YAML.safe_load(File.read(PATH, encoding: 'UTF-8'), aliases: true) || {} }
  end

  # { fundamentals:, combat:, gear: [page], classes: { key => [page] } }; a
  # page is { title:, blocks:, figure: { src:, w:, h:, place: }?, groups:, items: },
  # a group { heading:, rows: [{ icon:, title:, sub:, text: }] }.
  def catalog
    PARTS.transform_values { |name| pages(source[name]) }
         .merge(classes: (source['Class Guide'] || {}).to_h { |key, list| [key.to_s, pages(list)] })
  end

  def pages(list)
    Array(list).filter_map { |entry| page(entry) }
  end

  def page(entry)
    model = page_model(entry) or return nil
    { title: model[:title], blocks: DocBlocks.from_html(DocMarkdown.render(model[:text])), figure: model[:figure],
      groups: wire(model[:groups]), items: model[:items] }.compact
  end

  # Groups as the app is sent them: no key without a value (the app reads a
  # JSON null as the word), and no note of a picture still to make.
  def wire(groups)
    Array(groups).map { |g| g.merge(rows: g[:rows].map { |r| r.except(:note).reject { |_, v| v.to_s.empty? } }).compact }
  end

  # A page with what the app is not sent kept: the text as Markdown, and the
  # note of each picture not made yet (`figure_note`, a row's `note`).
  def page_model(entry)
    entry = (source['Shared'] || {})[entry['shared'].to_s] if entry.is_a?(Hash) && entry['shared']
    return nil unless entry.is_a?(Hash)
    spec = entry['figure']
    { title: entry['title'].to_s, text: expand(entry['text'].to_s), figure: figure(spec), figure_spec: spec,
      groups: row_groups(entry), items: entry['items'] == true }
  end

  def expand(md)
    concept = CommonDocs.find('creatures')
    own = md.gsub('{{chart: perform spells}}') { perform_spells }
    CommonDocs.substitute(own, CommonDocs.substitution_values(concept), concept: concept)
  end

  # ---- Pictures --------------------------------------------------------------

  def figure(spec)
    return nil unless spec.is_a?(Hash)
    fig = spec['diagram'] ? TutorialDiagrams.figure(spec['diagram']) : picture(spec['file'])
    fig && fig.merge(place: spec['place'] == 'top' ? 'top' : 'bottom')
  end

  # A picture under public/ with its size; nil while it has not been made.
  def picture(file)
    path = icon(file) or return nil
    head = File.binread(File.join(PUBLIC, file.to_s), 32).to_s
    w, h = head.start_with?("\x89PNG".b) ? head[16, 8].unpack('NN') : [1, 1]
    { src: path, w: w, h: h }
  end

  def icon(file)
    file = file['file'] if file.is_a?(Hash)
    return nil if file.to_s.empty? || file.to_s.include?('..') || !File.file?(File.join(PUBLIC, file.to_s))
    "/#{file}"
  end

  # ---- Rows ------------------------------------------------------------------

  def row_groups(entry)
    groups = []
    rows = entry['rows']
    groups << { rows: perform_rows } if rows == 'perform types'
    groups << { rows: rows.map { |r| own_row(r) } } if rows.is_a?(Array)
    groups + spell_groups(entry['spells'])
  end

  def own_row(row)
    { icon: icon(row['icon']), title: row['title'].to_s, sub: row['sub'].to_s, text: expand(row['text'].to_s),
      note: pending_note(row['icon']) }
  end

  def pending_note(spec)
    spec.is_a?(Hash) && !icon(spec) ? "#{spec['file']}: #{spec['note']}" : nil
  end

  def performs
    defined = (CommonDocs.lookup('skills.yaml > Skills > perform_ > defined', {}) rescue nil)
    defined.is_a?(Hash) ? defined : {}
  end

  def perform_label(key, entry) = (entry['label'] || key.to_s.tr('_', ' ').capitalize).to_s

  def perform_rows
    icons = source['Perform Icons'] || {}
    performs.map do |key, e|
      { icon: icon(icons[key.to_s]), title: perform_label(key, e), sub: e['instrument'] ? 'Instrument' : 'Performance',
        text: e['description'].to_s, note: pending_note(icons[key.to_s]) }
    end
  end

  def perform_spells
    details = PlayerCreation.perform_details
    rows = performs.map do |key, e|
      d = details["perform_#{key}"] || {}
      [perform_label(key, e), Array(d[:versatile]).join(', '), Array(d[:spells]).map { |s| s[:name] }.join(', ')]
    end
    line = ->(cells) { "| #{cells.map { |c| c.to_s.gsub('|', '/') }.join(' | ')} |" }
    head = ['Performance', 'Versatile Performance', 'Its own spells']
    [line.(head), line.(head.map { '---' }), *rows.map(&line)].join("\n")
  end

  # Spells to consider: a group for each list, a row for each series.
  def spell_groups(spec)
    return [] unless spec.is_a?(Hash)
    SPELL_LISTS.filter_map do |key, heading|
      rows = Array(spec[key]).map do |row|
        name = row['spell'].to_s
        { icon: SpellIcons.web_path_or_default(name), title: name,
          sub: row['like'].to_s.empty? ? '' : "like #{row['like']}", text: row['note'].to_s }
      end
      { heading: heading, rows: rows } if rows.any?
    end
  end

  # ---- The character's Items ---------------------------------------------------

  # The Gear part's Items page: every Item held, each with what it does, as
  # groups of rows. Potions, oils, orbs and scrolls have one row a kind. `icon`
  # gives a Stack's picture.
  def gear(stacks, catalog = Equipment.catalog, icon: ->(_stack) {})
    single, bulk = Array(stacks).partition { |s| s.item_type.to_s !~ FORMS }
    worn, carried = single.partition(&:equipped)
    kinds = bulk.group_by { |s| s.item_type[FORMS, 1].downcase }.map { |form, list| kind_row(form, list, catalog, icon) }
    [['Worn and wielded', worn.map { |s| item_row(s, catalog, icon) }],
     ['Carried', carried.map { |s| item_row(s, catalog, icon) } + kinds]]
      .filter_map { |heading, rows| { heading: heading, rows: rows } if rows.any? }
  end

  def display_name(stack, catalog)
    (CreatureSheet.item_display_name(stack, catalog) rescue Equipment::DisplayName.call(stack, catalog)).to_s
  end

  def counted(name, quantity) = quantity.to_i > 1 ? "#{name} ×#{quantity}" : name

  def kind_row(form, list, catalog, icon)
    kind = (source['Item Kinds'] || {})[form] || {}
    names = list.map { |s| counted(display_name(s, catalog).sub(FORMS, ''), s.quantity) }
    { icon: icon.(list.first), title: kind['title'] || form.capitalize, sub: list.sum { |s| s.quantity.to_i }.to_s,
      text: [expand(kind['text'].to_s), "Yours: #{names.join(', ')}."].reject(&:empty?).join("\n") }
  end

  def item_row(stack, catalog, icon)
    mech = ItemMechanics.for(stack, catalog) || {}
    { icon: icon.(stack), title: counted(display_name(stack, catalog), stack.quantity), sub: mech[:kind].to_s,
      text: item_lines(stack, catalog, Array(mech[:lines])).join("\n") }
  end

  # What an Item does, a line a point: a weapon's figures, its magic
  # (ItemMechanics, as its card on the sheet), a wand's spell, its own
  # description, and the abilities it grants.
  def item_lines(stack, catalog, magic)
    defn = (catalog.definition_of(stack.item_type) rescue nil) || {}
    kinds = source['Item Kinds'] || {}
    lines = []
    lines << weapon_figures(stack, catalog) if catalog.category_of(stack.item_type) == 'Weapon'
    lines.concat(magic)
    if defn['grants_spell'] && defn['spell']
      spell = Abilities.lookup(defn['spell'], axis_index: stack.tier.to_i) || Abilities.lookup(defn['spell']) || {}
      lines << expand(kinds['wand'].to_s) << "#{spell['name']}: #{spell['description']}"
    end
    lines << "#{expand(kinds['alchemical'].to_s)} It deals #{defn['damage_type']} damage." if defn['thrown'] && defn['category'] == 'Consumable'
    lines << (Equipment::Details.item_details(stack, catalog)[:description] rescue nil).to_s
    Array(defn['grants']).each do |name|
      ability = Abilities.lookup(name) || {}
      cost = [ability['activation_time'], ability['mana_cost'] && "#{ability['mana_cost']} mana"].compact.join(', ')
      lines << "#{name}#{" (#{cost})" unless cost.empty?}: #{ability['description']}"
    end
    lines.map(&:strip).reject(&:empty?)
  rescue StandardError
    Array(magic)
  end

  def weapon_figures(stack, catalog)
    w = Equipment::Details.weapon_details(stack, catalog)
    formula = w[:damage_formula].to_s.gsub('str', 'Strength').gsub(' / ', ' ÷ ').gsub(' - ', ' − ')
    parts = ["#{Array(w[:damage_types]).join(' and ')} damage"]
    parts << "base damage #{formula}" unless formula.empty?
    parts << "speed #{w[:speed]}" << "threshold #{w[:threshold]}" << "bleed #{w[:bleed]}"
    parts << "fires #{w[:ammo_type].to_s.downcase}s" if w[:ammo_type]
    "#{parts.join(', ')}."
  end

  # ---- What the tablet shows, as Markdown ---------------------------------------

  # Every tutorial page on a Class's path, in order, with each picture named
  # where it stands: one drawn or on file, or the note of one still to make.
  # `gear` is the character's groups (#gear), when there is a character.
  def walkthrough(class_key, gear: nil)
    src = source
    parts = [['The basics', src['Fundamentals']], [class_key.to_s.capitalize, (src['Class Guide'] || {})[class_key.to_s]],
             ['In a fight', src['Combat']], ['Your gear', src['Gear']]]
    parts.flat_map do |part, list|
      models = Array(list).filter_map { |e| page_model(e) }
      models.each_with_index.map do |m, i|
        top, bottom = [figure_line(m)].compact.partition { m.dig(:figure_spec, 'place') == 'top' }
        groups = m[:groups] + (m[:items] ? Array(gear) : [])
        ["**#{part.upcase} — #{i + 1} OF #{models.size}**", "### #{m[:title]}", *top, m[:text].strip, *bottom,
         *groups.map { |g| group_lines(g) }].reject(&:empty?).join("\n\n")
      end
    end.join("\n\n---\n\n")
  end

  def figure_line(model)
    spec = model[:figure_spec] or return nil
    return "*[Diagram, drawn by the server: #{spec['diagram']}]*" if spec['diagram']
    model[:figure] ? "*[Picture: #{spec['file']}]*" : "*[Picture to make — #{spec['file']}: #{spec['note']}]*"
  end

  def group_lines(group)
    rows = group[:rows].map do |r|
      mark = r[:icon] ? "[#{File.basename(r[:icon].to_s)}]" : (r[:note] ? "[icon to make — #{r[:note]}]" : '[no icon]')
      head = ["**#{r[:title]}**", r[:sub].to_s].reject(&:empty?).join(' · ')
      "- #{mark} #{head}#{r[:text].to_s.empty? ? '' : "\n  #{r[:text].to_s.gsub("\n", "\n  ")}"}"
    end
    [group[:heading] && "**#{group[:heading]}**", rows.join("\n")].compact.join("\n\n")
  end
end
