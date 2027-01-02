module Abilities
  # Read-only view onto the abilities data files plus load-time
  # validation:
  #   spells.yaml            — Catalog Abilities (type: spell)
  #   talents.yaml           — Catalog Abilities (type: talent)
  #   stateful_abilities.yaml
  #   modifier_abilities.yaml
  #   abilities_config.yaml  — via Config
  #
  # Holds raw (un-resolved) entries; Resolver turns a raw Catalog Ability
  # into a resolved Variant. Validation runs once at load and raises
  # ArgumentError on the first violation.
  class Catalog
    DEFAULT_DIR = File.expand_path('../../docs/common/abilities', __dir__)

    # Fields that may be parallel lists indexed by the Variant Axis.
    PARALLEL_FIELDS = %w[name prefix suffix damage_type target area range duration].freeze
    # An Area's `linger`: the casting attribute's mod its lingering damage adds.
    LINGER_MODS = %w[quarter half].freeze
    # What an Area's `double` may name. No Race is a demon yet.
    DOUBLED_RACES = %w[undead demon].freeze
    STRUCTURAL_OVERRIDE_FIELDS = %w[tier aspects prefix suffix name variant_overrides].freeze
    # Toxicity Source Kinds a Spell's polarity may name (owned by
    # Conditions; see conditions_design.md "Toxicity Source Kind").
    POLARITIES = %w[positive forced].freeze
    # Which mod of the casting attribute a Spell adds to its default damage.
    PHYSICAL_TYPES = %w[physical bludgeoning slashing piercing].freeze
    DAMAGE_MODS = %w[none quarter half].freeze

    attr_reader :config, :catalog, :stateful, :modifier_abilities, :roll_tables

    def initialize(config: nil, catalog: {}, stateful: {}, modifier_abilities: {}, roll_tables: {})
      @config = config || Config.new
      @catalog = catalog
      @stateful = stateful
      @modifier_abilities = modifier_abilities
      @roll_tables = roll_tables
    end

    def self.load(dir = DEFAULT_DIR, config: nil)
      config ||= Config.load
      spells = YAML.safe_load_file(File.join(dir, 'spells.yaml')) || {}
      talents = YAML.safe_load_file(File.join(dir, 'talents.yaml')) || {}
      stateful = YAML.safe_load_file(File.join(dir, 'stateful_abilities.yaml')) || {}
      modifier_abilities = YAML.safe_load_file(File.join(dir, 'modifier_abilities.yaml')) || {}
      roll_tables_path = File.join(dir, 'roll_tables.yaml')
      roll_tables = File.exist?(roll_tables_path) ? (YAML.safe_load_file(roll_tables_path) || {}) : {}

      catalog = {}
      [spells, talents].each do |doc|
        doc.each { |name, entry| catalog[name] = normalize_entry(entry) }
      end

      instance = new(
        config: config,
        catalog: catalog,
        stateful: stateful,
        modifier_abilities: modifier_abilities,
        roll_tables: roll_tables
      )
      instance.validate!
      instance
    end

    # YAML 1.1 coerces a bare `on:` key to boolean `true`. The Trigger
    # Spec's field is named `on`, so restore the string key after load.
    def self.normalize_entry(entry)
      return entry unless entry.is_a?(Hash)
      trigger = entry['trigger']
      if trigger.is_a?(Hash) && trigger.key?(true)
        trigger['on'] = trigger.delete(true)
      end
      entry
    end

    def ability(name)
      @catalog[name.to_s]
    end

    def ability?(name)
      @catalog.key?(name.to_s)
    end

    # Variants on an Ability's axis (its Tier list, else its aspects, else 1);
    # 0 for an unknown Ability.
    def variant_count(name)
      a = ability(name)
      a ? axis_length(a) : 0
    end

    def stateful_ability(name)
      @stateful[name.to_s]
    end

    def modifier_ability(name)
      @modifier_abilities[name.to_s]
    end

    # A named Roll Table (roll_tables.yaml) verbatim, or nil for an
    # unknown name. Shape: { 'die' => Integer, 'entries' => { key =>
    # { 'name' =>, 'effect' =>, 'roll' => [table names] } } }, a key being
    # a face or an inclusive range of faces ("2-3"). Read a face's row with
    # Catalog.roll_table_row.
    def roll_table(name)
      @roll_tables[name.to_s]
    end

    # The faces a Roll Table key covers: 7 → [7], "2-3" → [2, 3]; nil for a
    # key that is neither.
    def self.roll_table_faces(key)
      return [key] if key.is_a?(Integer)
      m = key.to_s.match(/\A(\d+)\s*-\s*(\d+)\z/) or return (key.to_s =~ /\A\d+\z/ ? [key.to_s.to_i] : nil)
      lo, hi = m[1].to_i, m[2].to_i
      lo <= hi ? (lo..hi).to_a : nil
    end

    # The row of +table+ that +face+ lands on, or nil.
    def self.roll_table_row(table, face)
      entries = table.is_a?(Hash) ? table['entries'] : nil
      return nil unless entries.is_a?(Hash)
      entries.each { |key, row| return row if (roll_table_faces(key) || []).include?(face.to_i) }
      nil
    end

    # ---- Validation -----------------------------------------------------

    def validate!
      @catalog.each { |name, entry| validate_ability!(name, entry) }
      @modifier_abilities.each { |name, entry| validate_modifier_ability!(name, entry) }
      @roll_tables.each { |name, entry| validate_roll_table!(name, entry) }
      validate_roll_table_refs!
      true
    end

    private

    def err(name, msg)
      raise ArgumentError, "#{name}: #{msg}"
    end

    def validate_ability!(name, a)
      type = a['type']
      err(name, "unknown type #{type.inspect}") unless @config.ability_types.include?(type)
      talent = (type == 'talent')

      validate_axis!(name, a)
      validate_inheritance!(name, a)
      validate_school!(name, a, talent)
      validate_polarity!(name, a, talent)
      validate_skills!(name, a)
      validate_items!(name, a, talent)
      validate_properties!(name, a)
      validate_descriptors!(name, a)
      validate_activation!(name, a)
      validate_range!(name, a)
      validate_saves!(name, a)
      validate_damage!(name, a)
      validate_area!(name, a)
      validate_strike!(name, a)
      validate_affliction!(name, a)
      validate_poison_relief!(name, a)
      validate_mending!(name, a)
      validate_trigger!(name, a)
      validate_modifiers!(name, a['modifiers'])
      validate_variant_overrides!(name, a)
      validate_parallel_lengths!(name, a)
    end

    def axis_length(a)
      return a['tier'].length if a['tier'].is_a?(Array)
      return a['aspects'].length if a['aspects'].is_a?(Array)
      1
    end

    def validate_axis!(name, a)
      if a['tier'].is_a?(Array) && a['aspects'].is_a?(Array)
        err(name, 'declares both a tier list and aspects (mutually exclusive)')
      end
    end

    def validate_inheritance!(name, a)
      parent = a['inherits_from']
      return unless parent
      err(name, "inherits_from unknown ability #{parent.inspect}") unless ability?(parent)
    end

    def validate_school!(name, a, talent)
      school = a['school']
      if talent
        err(name, 'school is not allowed on a Talent') if school
        return
      end
      return unless school
      err(name, "unknown school #{school.inspect}") unless @config.spell_schools.key?(school)
      # One School and Subschool for every version of a spell (abilities_design.md → Schools).
      if Array(a['variant_overrides']).any? { |o| o.is_a?(Hash) && (o.key?('school') || o.key?('subschool')) }
        err(name, 'a version may not change school or subschool')
      end
      sub = a['subschool']
      return unless sub
      defn = @config.spell_subschools[sub]
      err(name, "unknown subschool #{sub.inspect}") unless defn
      err(name, "subschool #{sub} belongs to #{defn['school']}, not #{school}") unless defn['school'] == school
    end

    def validate_polarity!(name, a, talent)
      p = a['polarity']
      return if p.nil?
      err(name, 'polarity is not allowed on a Talent') if talent
      err(name, "unknown polarity #{p.inspect}") unless POLARITIES.include?(p)
    end

    def validate_skills!(name, a)
      skills = a['skills']
      return unless skills
      err(name, 'skills must be a list') unless skills.is_a?(Array)
      skills.each do |s|
        err(name, "unknown casting skill #{s.inspect}") unless @config.casting_skill?(s)
        if s == 'invocation' && Array(a['domains']).any?
          err(name, 'must not list invocation beside a domain (abilities_design.md → domains)')
        end
        if @config.universal_casting_skills.include?(s)
          err(name, "must not list the universal casting skill #{s.inspect}")
        end
      end
    end

    def validate_items!(name, a, talent)
      if talent
        err(name, 'items are not allowed on a Talent') if a.key?('items')
        err(name, 'item_only is not allowed on a Talent') if a.key?('item_only')
        return
      end
      items = a['items']
      return unless items
      err(name, 'items must be a list') unless items.is_a?(Array)
      items.each do |i|
        err(name, "unknown item form #{i.inspect}") unless @config.item_forms.key?(i)
        if @config.universal_item_forms.include?(i)
          err(name, "must not list the universal item form #{i.inspect}")
        end
      end
    end

    def validate_properties!(name, a)
      props = a['properties']
      return unless props
      props.each do |p|
        err(name, "unknown property #{p.inspect}") unless @config.properties.key?(p)
      end
    end

    def validate_descriptors!(name, a)
      Array(a['descriptors']).each do |d|
        err(name, "unknown descriptor #{d.inspect}") unless @config.spell_descriptors.key?(d)
      end
    end

    def validate_activation!(name, a)
      at = a['activation_time']
      return if at.nil?
      return if @config.action_aliases.key?(at)
      return if @config.real_time_aliases.key?(at)
      return if at =~ /\A\d+\s+turns?\z/
      return if at =~ /\A\d+\s+minutes?\z/
      return if at =~ /\A\d+d\d+\s+(turns?|minutes?)\z/
      err(name, "unknown activation_time #{at.inspect}")
    end

    def validate_range!(name, a)
      r = a['range']
      return if r.nil? || r.is_a?(Integer)
      values = r.is_a?(Array) ? r : [r]
      values.each do |v|
        next if v.nil? || v.is_a?(Integer)
        next if @config.range_formulas.key?(v)
        # Not a named Range — accept an inline per-rank formula (e.g.
        # "50*rank") but reject a string that cannot evaluate, which catches
        # typos of a named Range like "Closee".
        begin
          Formula.evaluate(v.to_s, 'rank' => 0, 'reach' => @config.default_reach_feet)
        rescue StandardError
          err(name, "unknown range #{v.inspect}")
        end
      end
    end

    def each_save_spec(a)
      return enum_for(:each_save_spec, a) unless block_given?
      Array(a['save']).each { |spec| yield spec }
      area = a['area']
      areas = area.is_a?(Array) ? area : [area]
      areas.each do |ar|
        next unless ar.is_a?(Hash)
        %w[on_create on_enter on_start_of_turn on_end_of_turn].each do |key|
          Array(ar[key]).each { |spec| yield spec }
        end
      end
    end

    def validate_saves!(name, a)
      each_save_spec(a) do |spec|
        next unless spec.is_a?(Hash)
        attr = spec['attribute']
        err(name, "unknown save attribute #{attr.inspect}") unless @config.save_attributes.include?(attr)
        cond = spec['condition']
        if cond && !%w[on_fail on_fumble].include?(cond)
          err(name, "unknown save condition #{cond.inspect}")
        end
        st = spec['save_target']
        if st && !%w[target observers area_creatures caster].include?(st)
          err(name, "unknown save_target #{st.inspect}")
        end
        err(name, 'save spec must define a fail outcome') unless spec.key?('fail')
        validate_above!(name, spec['above']) if spec.key?('above')
      end
    end

    # Damage Type / Severity / Threshold rules. A damage Effect must have
    # a determinable Severity (explicit in the string, or via the
    # Ability's damage_type). A physical damage_type requires a threshold;
    # threshold is rejected on non-physical Abilities.
    def validate_damage!(name, a)
      dts = a['damage_type'].is_a?(Array) ? a['damage_type'] : [a['damage_type']].compact
      dts.each do |dt|
        err(name, "unknown damage_type #{dt.inspect}") unless @config.damage_type?(dt)
      end

      physical = dts.any? { |dt| PHYSICAL_TYPES.include?(dt) }
      if a.key?('threshold')
        err(name, 'threshold is only allowed on a physical damage_type') unless physical
        th = a['threshold']
        err(name, 'threshold must be a non-negative integer') unless th.is_a?(Integer) && th >= 0
      elsif physical
        err(name, 'a physical damage_type requires a threshold')
      end

      ([a] + Array(a['variant_overrides']).grep(Hash)).each do |fields|
        mod = fields['damage_mod']
        err(name, "unknown damage_mod #{mod.inspect}") unless mod.nil? || DAMAGE_MODS.include?(mod.to_s)
      end

      has_damage_type = !dts.empty?
      damage_effect_strings(a).each do |str|
        m = Effect::DAMAGE_RE.match(str.to_s)
        next unless m
        explicit_severity = m[2]
        next if explicit_severity || has_damage_type
        err(name, "damage effect #{str.inspect} has no determinable severity")
      end
    end

    def damage_effect_strings(a)
      strings = []
      strings.concat(Array(a['effects']))
      each_save_spec(a) do |spec|
        next unless spec.is_a?(Hash)
        @config.save_outcome_keys.each do |k|
          strings << spec[k] if spec[k].is_a?(String)
        end
      end
      strings
    end

    def validate_above!(name, above)
      return err(name, 'above must be a mapping') unless above.is_a?(Hash)
      attr = above['attribute']
      err(name, "unknown above attribute #{attr.inspect}") if attr == 'none' || !@config.save_attributes.include?(attr)
      err(name, 'above score must be an integer') unless above['score'].is_a?(Integer)
      err(name, 'above must define a fail outcome') unless above.key?('fail')
    end

    def validate_area!(name, a)
      validate_linger!(name, a)
      area = a['area']
      return if area.nil?
      areas = area.is_a?(Array) ? area : [area]
      areas.each do |ar|
        next if ar.nil?
        err(name, 'area must be a mapping') unless ar.is_a?(Hash)
        shape = ar['shape']
        err(name, "unknown area shape #{shape.inspect}") unless @config.area_shapes.key?(shape)
        size = ar['size']
        ok = (size.is_a?(Integer) && size >= 0) ||
             (size.is_a?(String) && !size.strip.empty?)
        err(name, 'area size must be a non-negative integer or a per-rank formula') unless ok
      end
    end

    # `linger` (abilities_design.md → Area), on the Ability's own Area or a Variant's.
    def validate_linger!(name, a)
      own = a['area'].is_a?(Array) ? a['area'] : [a['area']]
      overrides = Array(a['variant_overrides']).map { |o| o.is_a?(Hash) ? o['area'] : nil }
      (own + overrides).each do |ar|
        next unless ar.is_a?(Hash) && ar.key?('linger')
        err(name, "unknown area linger #{ar['linger'].inspect}") unless LINGER_MODS.include?(ar['linger'].to_s)
        err(name, 'only a circle or a square Area lingers') unless %w[circle square].include?(ar['shape'].to_s)
        Array(ar['double']).each { |r| err(name, "unknown area double #{r.inspect}") unless DOUBLED_RACES.include?(r) }
      end
    end

    # `affliction` (abilities_design.md → Affliction Spells), the Ability's own or a Variant's.
    def validate_affliction!(name, a)
      ([a] + Array(a['variant_overrides']).grep(Hash)).filter_map { |f| f['affliction'] }.each do |af|
        err(name, "unknown affliction #{af.inspect}") unless Conditions::Catalog.shared.affliction?(af.to_s)
      end
    end

    # `poison_relief` (abilities_design.md → Poison Relief).
    def validate_poison_relief!(name, a)
      ([a] + Array(a['variant_overrides']).grep(Hash)).filter_map { |f| f['poison_relief'] }.each do |n|
        err(name, 'poison_relief must be a positive integer') unless n.is_a?(Integer) && n.positive?
      end
    end

    # `mending` (abilities_design.md → Mending).
    def validate_mending!(name, a)
      ([a] + Array(a['variant_overrides']).grep(Hash)).filter_map { |f| f['mending'] }.each do |m|
        next err(name, 'mending must be a mapping') unless m.is_a?(Hash)
        m.slice('minor', 'moderate', 'major').each do |sev, pair|
          ok = pair.is_a?(Array) && pair.size == 2 && pair.all? { |n| n.is_a?(Integer) && n.positive? }
          err(name, "mending #{sev} must be [amount, every N turns]") unless ok
        end
        Array(m['cures']).each do |c|
          err(name, "unknown mending cure #{c.inspect}") unless Conditions::Catalog.shared.effect_names.key?(c.to_s)
        end
      end
    end

    # `strike` (abilities_design.md → Strike Block), the Ability's own or a Variant's.
    def validate_strike!(name, a)
      ([a] + Array(a['variant_overrides']).grep(Hash)).filter_map { |f| f['strike'] }.each do |st|
        next err(name, 'strike must be a mapping') unless st.is_a?(Hash)
        err(name, 'strike requires a list of Conditions in `against`') if Array(st['against']).empty?
        if st['affliction'] && !Conditions::Catalog.shared.affliction?(st['affliction'].to_s)
          err(name, "unknown strike affliction #{st['affliction'].inspect}")
        end
        err(name, "unknown strike damage_type #{st['damage_type'].inspect}") unless @config.damage_type?(st['damage_type'])
      end
    end

    def validate_trigger!(name, a)
      trigger = a['trigger']
      return unless trigger
      on = trigger['on']
      err(name, "unknown trigger event #{on.inspect}") unless @config.trigger_events.include?(on)
      err(name, 'trigger requires an effect') unless trigger['effect'].is_a?(Hash)
    end

    def validate_modifiers!(name, modifiers)
      return unless modifiers
      err(name, 'modifiers must be a list') unless modifiers.is_a?(Array)
      modifiers.each do |m|
        type = m['type']
        next if type.nil?
        err(name, "unknown bonus type #{type.inspect}") unless @config.bonus_types.key?(type)
      end
    end

    def validate_variant_overrides!(name, a)
      overrides = a['variant_overrides']
      return unless overrides
      err(name, 'variant_overrides must be a list') unless overrides.is_a?(Array)
      overrides.each do |o|
        next if o.nil?
        err(name, 'each variant override must be a mapping or null') unless o.is_a?(Hash)
        o.keys.each do |k|
          if STRUCTURAL_OVERRIDE_FIELDS.include?(k)
            err(name, "variant override may not change structural field #{k.inspect}")
          end
        end
      end
    end

    def validate_parallel_lengths!(name, a)
      len = axis_length(a)
      (PARALLEL_FIELDS + ['variant_overrides']).each do |field|
        v = a[field]
        next unless v.is_a?(Array)
        if v.length != len
          err(name, "#{field} has #{v.length} entries but the Variant Axis has #{len}")
        end
      end
      eh = a['effect_hash']
      return unless eh.is_a?(Hash) && len > 1
      eh.each do |k, v|
        next unless v.is_a?(Array)
        if v.length != len
          err(name, "effect_hash #{k.inspect} has #{v.length} entries but the Variant Axis has #{len}")
        end
      end
    end

    def validate_modifier_ability!(name, entry)
      return unless entry.is_a?(Hash)
      validate_modifiers!(name, entry['modifiers'])
    end

    # A Roll Table declares a `die` and `entries` whose keys — a face, or an
    # inclusive range of faces ("2-3") — cover 1..die exactly once. Each row
    # carries a `name`, and may carry an `effect` or a `roll` list of tables
    # to roll next. A table named in `roll` need not exist yet: the spirit
    # tables name Agenda tables that are still to be written.
    def validate_roll_table!(name, entry)
      err(name, 'roll table must be a mapping') unless entry.is_a?(Hash)
      die = entry['die']
      err(name, 'roll table die must be a positive integer') unless die.is_a?(Integer) && die.positive?
      entries = entry['entries']
      err(name, 'roll table must define entries') unless entries.is_a?(Hash)
      covered = Hash.new(0)
      entries.each do |key, row|
        faces = self.class.roll_table_faces(key)
        err(name, "roll table key #{key.inspect} is not a face or a range of faces") unless faces
        outside = faces.reject { |f| f.between?(1, die) }
        err(name, "roll table has entries outside 1..#{die}: #{outside.inspect}") unless outside.empty?
        faces.each { |f| covered[f] += 1 }
        err(name, "roll table entry #{key.inspect} must be a mapping") unless row.is_a?(Hash)
        err(name, "roll table face #{faces.first} is missing name") if row['name'].to_s.strip.empty?
        next unless row.key?('roll')
        chain = row['roll']
        unless chain.is_a?(Array) && chain.any? && chain.all? { |t| t.is_a?(String) && !t.strip.empty? }
          err(name, "roll table face #{faces.first} roll must be a list of table names")
        end
      end
      (1..die).each do |face|
        err(name, "roll table is missing the entry for face #{face}") if covered[face].zero?
        err(name, "roll table has more than one entry for face #{face}") if covered[face] > 1
      end
    end

    # Every Catalog Ability that points at a `roll_table` — one name, or a
    # list of them — must name tables that exist.
    def validate_roll_table_refs!
      @catalog.each do |name, entry|
        ref = entry.is_a?(Hash) && entry['roll_table']
        next unless ref
        refs = ref.is_a?(Array) ? ref : [ref]
        err(name, 'roll_table must be a table name or a list of them') if refs.empty? || !refs.all? { |r| r.is_a?(String) }
        refs.each do |r|
          err(name, "references unknown roll_table #{r.inspect}") unless @roll_tables.key?(r.to_s)
        end
      end
    end
  end
end
