require 'creatures'
require 'conditions'
require_relative 'common_docs'
require_relative 'creature_sheet'
require_relative 'sheet_math'

# The pop-ups behind the sheet's vitals (docs/project/android_app.md →
# Character sheet → Vitals). A card is
#   { sections: [{ title:, blurb:, lines: [{ text:, style: }] }], manual: { heading:, text: } }
# where style is highlight, small, minor, moderate or major. A card that
# cannot be built is left out: a missing card never breaks the sheet.
module SheetCards
  module_function

  # Where each card's "?" reads from: a section of a concept's player manual
  # (its paragraph `index`, :last for the last, :all for the whole), shown under
  # `title` when it is given, or a Glossary term.
  MANUAL = {
    hp:                { concept: 'conditions', heading: 'Damage', title: 'Hit Points' },
    mana:              { concept: 'creatures', heading: 'Mana' },
    toxicity:          { concept: 'conditions', heading: 'Magic toxicity', index: :all, title: 'Magic Toxicity' },
    damage_reduction:  { glossary: 'encounter', term: 'Damage Reduction' },
    damage_resilience: { glossary: 'encounter', term: 'Damage Resilience' },
    combat_pool:       { glossary: 'encounter', term: 'Combat Pool' }
  }.freeze

  def build(accessor, vitals)
    defense = vitals[:defense_breakdown] || {}
    armor = (CreatureSheet.equipment_defense_pieces(accessor).map { |p| p[:name].to_s } rescue [])
    cards = {
      hp:                hit_points(accessor, vitals),
      mana:              mana(accessor),
      toxicity:          toxicity(accessor, vitals),
      damage_reduction:  defense_card('Damage Reduction', 'All damage taken is reduced by this amount.',
                                      'Points of Damage Reduction', defense[:damage_reduction], armor),
      damage_resilience: defense_card('Damage Resilience',
                                      'Increases the amount of damage required to upgrade the severity of wounds.',
                                      'Points of Damage Resilience', defense[:damage_resilience], armor),
      combat_pool:       combat_pool(vitals[:combat_pool_breakdown])
    }.compact
    cards.to_h { |key, card| [key, card.merge(manual: manual(key)).compact] }
  end

  def hit_points(accessor, vitals)
    guard do
      b     = accessor.hit_points_breakdown
      max   = b[:total]
      cond  = CreatureSheet.conditions_for(accessor.id)
      sections = [section('Hit Points', 'The amount of damage required to knock you unconscious.',
                          [line("#{max} maximum hp (#{with_modifiers(formula(b), b[:modifiers])})")])]
      if cond
        mult = cond.catalog.death_multiplier
        sections << section('Death Threshold', 'The amount of damage required to kill you.',
                            [line("#{(mult * max).floor} (#{max} maximum hp × #{number(mult)})")])
        damage = cond.state.hp_damage
        wounds = [line("#{max - damage.values.sum} Remaining Hit Points")]
        temp = vitals[:temp_hp].to_i
        wounds << line("#{temp} temporary hit points", 'small') if temp.positive?
        %i[minor moderate major].each do |sev|
          n = damage[sev].to_i
          wounds << line("#{n} #{sev} damage", sev.to_s) if n.positive?
        end
        sections << section('Wounds', nil, wounds)
      end
      { sections: sections }
    end
  end

  def mana(accessor)
    guard do
      b = accessor.mana_breakdown
      terms = [formula(b)]
      b[:classes].each do |c|
        terms << "#{c[:amount]} #{SheetMath.class_name(c[:class_key])}" unless c[:amount].zero?
      end
      sections = [section('Mana', 'The magical energy spent to cast spells.',
                          [line("#{b[:total]} maximum mana (#{with_modifiers(terms.join(' + '), b[:modifiers])})")])]
      spent = CreatureSheet.conditions_for(accessor.id)&.state&.mana_spent.to_i
      sections << section('Remaining', nil, [line("#{b[:total] - spent} Remaining Mana"),
                                             (line("#{spent} spent", 'small') if spent.positive?)].compact)
      { sections: sections }
    end
  end

  def toxicity(accessor, vitals)
    guard do
      cond = CreatureSheet.conditions_for(accessor.id) or next nil
      tox  = vitals[:toxicity] or next nil
      cat  = cond.catalog
      attr = cat.toxicity_threshold_attribute
      score = "#{accessor.attribute_value(attr)} #{attr.to_s.capitalize}"
      rule = if !cat.toxicity_threshold_tier_scaled? then score
             else "#{score} × (#{cat.toxicity_threshold_added_to_tier} + #{accessor.tier} Tier)"
             end
      threshold = tox[:threshold].to_i
      mult = cat.death_multiplier
      { sections: [
        section('Magic Toxicity',
                'Left behind by healing magic and potions. Over the threshold, magical healing and potions stop working, and every point past it damages Charisma.',
                [line("#{tox[:current].to_i} Magic Toxicity")]),
        section('Magic Toxicity Threshold', nil, [line("#{threshold} Threshold (#{rule})", 'moderate')], level: 2),
        section('Death Threshold', 'The Magic Toxicity that kills you.',
                [line("#{(mult * threshold).floor} Threshold (#{rule} × #{number(mult)})", 'major')], level: 2)
      ] }
    end
  end

  # "2 Points of Damage Reduction (+1 Armor + 1 Rage)": equipped Armor reads
  # as "Armor", not the item's name.
  def defense_card(title, blurb, noun, breakdown, armor)
    guard do
      next nil unless breakdown
      parts = Array(breakdown[:components]).select { |c| c[:applied] != false }.map do |c|
        amount = c[:amount].to_i
        "#{amount.negative? ? SheetMath::MINUS : '+'} #{amount.abs} #{armor.include?(c[:label].to_s) ? 'Armor' : titleize(c[:label])}"
      end
      total = breakdown[:total].to_i
      text = "#{total} #{total == 1 ? noun.sub('Points', 'Point') : noun}"
      text += " (#{parts.join(' ')})" unless parts.empty?
      { sections: [section(title, blurb, [line(text)])] }
    end
  end

  def combat_pool(b)
    guard do
      next nil unless b
      budget = "#{b[:martial_ranks]} martial prowess × #{Encounter::Config.combat_pool_martial_multiplier} + #{b[:attribute]} #{attribute_name(b[:attribute_key])}"
      budget = "(#{budget}) ÷ #{b[:turns]} turns" if b[:turns].to_i > 1
      blocks = Array(b[:blocks]).map do |k|
        "#{k[:count] || (k[:to] - k[:from] + 1)} (#{k[:cost_each].zero? ? 'free' : "costs #{k[:spent]}"})"
      end
      lines = [line("#{b[:total]} Dice"), line("Budget #{b[:budget]} (#{budget})", 'small')]
      dice = "#{b[:size]} dice = #{blocks.join(' + ')}"
      lines << line(dice, 'small') unless blocks.empty?
      Array(b[:feats]).each { |f| lines << line("+#{f[:amount]} #{f[:name]}", 'small') }
      lines << line("#{SheetMath::MINUS}#{b[:major_loss]} major damage", 'small') if b[:major_loss].to_i.positive?
      lines << line("#{b[:remaining]} Remaining with the next die costing #{b[:next_die_cost]}", 'small')
      { sections: [section('Combat Pool', 'The number of dice available each turn for actions.', lines)] }
    end
  end

  # ---- the manual ----------------------------------------------------------

  def manual(key)
    spec = MANUAL[key] or return nil
    text = spec[:glossary] ? glossary_entry(spec[:glossary], spec[:term]) : player_paragraph(spec)
    text && { heading: spec[:title] || spec[:term] || spec[:heading], text: text }
  rescue StandardError
    nil
  end

  def glossary_entry(concept, term)
    path = CommonDocs.find(concept)&.glossary_path or return nil
    CommonDocs.kept([:glossary_entry, path, term], path) { read_glossary_entry(path, term) }
  end

  # An italic name with a colon ("*Dim:* …", a Light Level) starts a line of its own.
  def read_glossary_entry(path, term)
    File.foreach(path, encoding: 'UTF-8') do |l|
      return plain(Regexp.last_match(1).gsub(/ (?=\*[A-Z][^*]*:\*)/, "\n")) if l =~ /\A\*\*#{Regexp.escape(term)}\*\*:\s*(.+)/
    end
    nil
  end

  # A paragraph (with the list that follows it) of the player half of a
  # section; tables, code, quotes and the implementer half are skipped.
  def player_paragraph(spec)
    concept = CommonDocs.find(spec[:concept]) or return nil
    CommonDocs.kept([:player_paragraph, concept.design_path, spec], concept.design_path) do
      read_player_paragraph(concept, spec)
    end
  end

  def read_player_paragraph(concept, spec)
    lines = File.readlines(concept.design_path, chomp: true, encoding: 'UTF-8')
    start = lines.index { |l| l =~ /\A#+\s+#{Regexp.escape(spec[:heading])}\s*\z/ } or return nil
    body = lines[(start + 1)..].take_while { |l| !l.start_with?('#') }
    player = false
    paras = [[]]
    fence = false
    body.each do |l|
      fence = !fence if l.start_with?('```')
      next if fence || l.start_with?('```')
      if l.start_with?('@')
        player = l.start_with?('@player')
        next
      end
      next unless player
      if l.strip.empty?
        paras << []
      elsif !l.start_with?('|', '>')
        paras.last << l
      end
    end
    paras = paras.reject(&:empty?)
    paras = paras.each_with_object([]) do |p, out|
      p.first.start_with?('- ') && out.any? ? out.last.concat(p) : out << p.dup
    end
    para = case spec[:index]
           when :last then paras.last
           when :all  then paras.each_with_index.flat_map { |p, i| i.zero? ? p : [''] + p }
           else paras[spec[:index] || 0]
           end
    para && plain(CommonDocs.substitute(para.join("\n"), CommonDocs.substitution_values(concept)))
  end

  def plain(text)
    text.gsub(/\*\*|`/, '').gsub(/(?<!\w)\*(?!\s)|(?<!\s)\*(?!\w)/, '').gsub(/^- /, '• ').strip
  end

  # ---- wording --------------------------------------------------------------

  # level 2: a smaller heading, under the card's first.
  def section(title, blurb, lines, level: 1) = { title: title, blurb: blurb, lines: lines, level: level }.compact

  def line(text, style = 'highlight') = { text: text, style: style }

  # "17 Con × 2 [Tier 2]" from a formula such as "2 * con".
  def formula(b)
    text = Creatures::Formula.tokenize(b[:formula].to_s).map do |type, value|
      case type
      when :num   then value.to_s
      when :ident
        Creatures::Config.attributes.include?(value) ? "#{b[:vars][value.to_sym]} #{value.capitalize}" : "#{b[:vars][value.to_sym]} #{value}"
      else { '*' => '×', '/' => '÷', '-' => SheetMath::MINUS }.fetch(value, value)
      end
    end
    # A number times an attribute reads attribute first: "17 Con × 2".
    text = [text[2], text[1], text[0]] if text.length == 3 && text[1] == '×' && text[0] =~ /\A\d+\z/
    "#{text.join(' ').gsub('( ', '(').gsub(' )', ')')} [Tier #{b[:tier]}]"
  end

  def with_modifiers(text, modifiers)
    modifiers.to_i.zero? ? text : "#{text} #{SheetMath.signed_term(modifiers.to_i)} modifiers"
  end

  def attribute_name(key)
    { str: 'Strength', dex: 'Dexterity', con: 'Constitution', int: 'Intelligence',
      wis: 'Wisdom', cha: 'Charisma' }.fetch(key.to_s.to_sym, key.to_s.capitalize)
  end

  def titleize(label) = label.to_s.split(' ').map(&:capitalize).join(' ')

  def number(n) = n == n.to_i ? n.to_i.to_s : n.to_s

  def guard
    yield
  rescue StandardError
    nil
  end
end
