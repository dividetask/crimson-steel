require 'yaml'

module Equipment
  # Read-only view onto `equipment_config.yaml`: tunables plus the
  # Item Type and Magical Property catalogs. See
  # docs/common/equipment/equipment_design.md.
  #
  # Catalog.load builds an instance from the docs directory; tests may
  # also construct a Catalog directly from an in-memory hash to
  # exercise homebrew overrides.
  class Catalog
    DEFAULT_PATH = File.expand_path(
      '../../docs/common/equipment/equipment_config.yaml', __dir__
    )

    CLOSED_BLOCKS = {
      'Weapons'    => 'Weapon',
      'Armor'      => 'Armor',
      'Ammunition' => 'Ammunition',
      'Currency'   => 'Currency'
    }.freeze

    OPEN_BLOCKS = {
      'Items'        => 'Item',
      'Consumables'  => 'Consumable',
      'Books'        => 'Item',
      'Misc Items'   => 'Item',
      'Tattoos'      => 'Tattoo',
      'Poison Vials' => 'Consumable',
      'Unique Items' => 'Item'
    }.freeze

    attr_reader :data

    def initialize(data = {}, spells: [], poisons: [])
      @data = data || {}
      @spells = spells || []
      @poisons = poisons || []
    end

    def self.load(path = DEFAULT_PATH, spells: :auto, poisons: :auto)
      data = YAML.safe_load_file(path) || {}
      spells = load_spells if spells == :auto
      poisons = load_poisons if poisons == :auto
      new(data, spells: spells, poisons: poisons)
    end

    def self.load_spells
      require_relative '../abilities'
      Abilities.list(type: 'spell')
    rescue StandardError
      []
    end

    def self.load_poisons
      require_relative '../conditions/catalog'
      Conditions::Catalog.load.afflictions.select do |_, rule|
        rule.is_a?(Hash) && rule['category'].to_s == 'poison'
      end.keys
    rescue ScriptError, StandardError
      []
    end

    # ---- pricing tunables ----------------------------------------------

    def default_tier_surcharge
      int_keyed(@data['Default Tier Surcharge'] || {})
    end

    def default_bonus_surcharge
      int_keyed(@data['Default Bonus Surcharge'] || {})
    end

    def magical_ammunition_divisor
      @data['Magical Ammunition Divisor'] || 100
    end

    def consumable_surcharge_divisor
      @data['Consumable Surcharge Divisor'] || 10
    end

    def innately_usable_price_multiplier
      @data['Innately Usable Price Multiplier'] || 2.0
    end

    def scroll_price_fraction = Float(@data['Scroll Price Fraction'] || 0.5)
    def default_wand_charges  = Integer(@data['Default Wand Charges'] || 3)
    def wand_price_multiplier = Integer(@data['Wand Price Multiplier'] || 5)
    def wand_price_share      = int_keyed(@data['Wand Price Share'] || {})
    def wand_price_rounding   = Integer(@data['Wand Price Rounding'] || 5)

    # A Wand that holds a Spell, not the plain Wand among the Misc Items.
    def wand?(name) = self.class.wand_definition?(name, definition_of(name))

    def self.wand_definition?(name, defn)
      defn ||= {}
      !!defn['grants_spell'] && (defn['form'] || name).to_s.downcase.include?('wand')
    end

    def wand_max_charges(stack)
      (stack.max_charges || default_wand_charges).to_i.clamp(minimum_wand_charges, maximum_wand_charges)
    end

    def wand_check_overhead(tier) = int_keyed(@data['Wand Check Successes Before Charges'] || {})[tier.to_i].to_i
    def minimum_wand_charges  = Integer(@data['Minimum Wand Charges'] || 1)
    def maximum_wand_charges  = Integer(@data['Maximum Wand Charges'] || 10)
    # What a magic bonus adds to armor: `first` at +1, doubling with each further one.
    def magic_hardness(tier)   = magic_step(@data['Magic Hardness'] || 5, tier)
    def magic_durability(tier) = magic_step(@data['Magic Durability'] || 20, tier)
    def magic_step(first, tier) = tier.to_i.positive? ? Integer(first) * (2**(tier.to_i - 1)) : 0
    def durability_states      = @data['Durability States'] || {}
    def max_held_weapons      = Integer(@data['Max Held Weapons'] || 2)
    # Items a slot holds at once; a slot not listed holds one.
    def slot_capacity(slot)   = Integer((@data['Slot Capacity'] || {})[slot.to_s] || 1)

    # ---- display tunables ----------------------------------------------

    def tier_prefix_format
      @data['Tier Prefix Format'] || '+{tier}'
    end

    def tier_hidden_for
      @data['Tier Hidden For'] || []
    end

    def default_property_position
      (@data['Default Property Position'] || 'prefix').to_s
    end

    # ---- consumption tunables ------------------------------------------

    def consumable_saturation_base
      (@data.dig('Consumable Saturation', 'Base')) || []
    end

    def consumable_saturation_minimum
      (@data.dig('Consumable Saturation', 'Minimum')) || []
    end

    def lower_tier_multiplier
      (@data.dig('Consumable Saturation', 'Lower Tier Multiplier')) || 1
    end

    # Formula of the Potion's Tier; nil when no minimum is set.
    def potion_minimum_rank
      @data['Potion Minimum Rank']
    end

    # ---- structural catalogs -------------------------------------------

    def slots         ; @data['Slots'] || []                 ; end
    def weapons       ; @data['Weapons'] || {}                ; end
    def armor         ; @data['Armor'] || {}                  ; end
    def weapon_properties ; @data['Weapon Properties'] || {}  ; end
    def ammunition_block ; @data['Ammunition'] || {}          ; end
    def named_items      ; @data['Named Items'] || {}         ; end
    def weapon_categories ; @data['Weapon Categories'] || {}  ; end
    def weapon_tags   ; @data['Weapon Tags'] || {}            ; end
    def weapon_groups ; @data['Weapon Groups'] || {}          ; end
    # The Circumstance penalty for wearing Armor of +category+ without proficiency.
    def non_proficient_armor_penalty(category)
      Integer((@data['Non-Proficient Armor Penalty'] || {})[category.to_s] || 0)
    end
    def non_proficient_weapon_penalty = Integer(@data['Non-Proficient Weapon Penalty'] || -2)
    def damage_type_defaults ; @data['Damage Type Defaults'] || {} ; end
    def armor_category_defaults ; @data['Armor Category Defaults'] || {} ; end
    def materials     ; @data['Materials'] || {}              ; end
    def currency      ; @data['Currency'] || {}               ; end

    # ---- Item Type lookup ----------------------------------------------

    # Resolved once per Catalog and shared between callers, so it is frozen.
    def item_type(name, _seen = [])
      return resolve_item_type(name, _seen) unless _seen.empty?

      key = name.to_s
      cache = (@item_types ||= {})
      cache[key] ||= begin
        found = resolve_item_type(key, _seen) or return nil
        found.freeze
      end
    end

    def resolve_item_type(name, _seen)
      found = raw_item_type(name.to_s) or return nil
      base_name = found[:definition]['inherits_from']
      return found if base_name.nil? || base_name.to_s.empty? || _seen.include?(base_name.to_s)
      base = item_type(base_name.to_s, _seen + [name.to_s]) or return found
      # Borrow the base's traits (slot, category, and — via the icon resolver
      inherited = base[:definition].reject { |k, _| k == 'base_price' }
      merged = inherited.merge(found[:definition]).freeze
      { definition: merged, category: (found[:definition]['category'] || found[:category] || base[:category]).to_s }
    end

    def raw_item_type(name)
      name = name.to_s
      return { definition: {}.freeze, category: 'Gem' } if name == 'Gem'

      CLOSED_BLOCKS.each do |block, category|
        entries = @data[block]
        next unless entries.is_a?(Hash) && entries.key?(name)
        return { definition: entries[name] || {}, category: category }
      end
      OPEN_BLOCKS.each do |block, default_category|
        entries = @data[block]
        next unless entries.is_a?(Hash) && entries.key?(name)
        defn = entries[name] || {}
        return { definition: defn, category: (defn['category'] || default_category).to_s }
      end
      if (defn = generated_forms[name])
        return { definition: defn, category: defn['category'] }
      end
      nil
    end

    def category_of(name)
      it = item_type(name)
      it && it[:category]
    end

    def definition_of(name)
      it = item_type(name)
      it && it[:definition]
    end

    def item_types_in_category(category)
      out = []
      CLOSED_BLOCKS.each do |block, cat|
        entries = @data[block]
        out.concat(entries.keys) if entries.is_a?(Hash) && cat == category
      end
      OPEN_BLOCKS.each do |block, default_category|
        entries = @data[block]
        next unless entries.is_a?(Hash)
        entries.each do |name, defn|
          defn ||= {}
          out << name if (defn['category'] || default_category).to_s == category
        end
      end
      generated_forms.each { |name, defn| out << name if defn['category'] == category }
      out
    end

    # ---- autogenerated Spell-Form Item Types ---------------------------
    def spell_forms
      @spell_forms ||= build_spell_forms(@spells)
    end

    def poison_forms
      @poison_forms ||= build_poison_forms(@poisons)
    end

    def generated_forms
      @generated_forms ||= poison_forms.merge(spell_forms)
    end

    private

    def build_spell_forms(spells)
      forms = {}
      Array(spells).each do |sp|
        next unless sp.is_a?(Hash)
        spell = sp['name']
        next if spell.nil? || spell.to_s.empty?
        tier  = sp['tier']
        items = Array(sp['items']).map(&:to_s)
        scrolls = scroll_tiers(sp)
        forms["Scroll of #{spell}"] = consumable_form(spell, scrolls) unless scrolls == []
        forms["Wand of #{spell}"]   = wand_form(spell, tier)
        forms["Potion of #{spell}"] = consumable_form(spell, tier) if items.include?('potion')
        forms["Oil of #{spell}"]    = consumable_form(spell, tier) if items.include?('oil')
        rarity = spell_item_price_multiplier(sp)
        forms.each_value { |d| d['price_multiplier'] = rarity if d['spell'] == spell } if rarity != 1
        Array(sp['former_names']).each do |old|
          forms.select { |k, _| k.end_with?(" of #{spell}") }.each { |k, d| forms[k.delete_suffix(spell) + old] ||= d.merge('former_name' => old) }
        end
      end
      forms
    end

    # A restricted or evil Spell has a price of its own. For any other, the
    # cheapest way to cast it sets the price, a domain being one way more. See
    # equipment_design.md -> Item Forms.
    def spell_item_price_multiplier(spell_entry)
      ways = Array(spell_entry['skills']).map(&:to_s)
      if ways.include?('restricted_magic') || Array(spell_entry['descriptors']).include?('evil')
        return @data['Restricted Spell Item Price Multiplier'] || 1
      end

      rates = @data['Spell Item Price Multipliers'] || {}
      ways += ['domain'] if Array(spell_entry['domains']).any?
      ways.filter_map { |w| rates[w] || rates[w[/\A[a-z]+_/]] }.min || 1
    end

    # The Tiers a Spell comes as a Scroll at: all but its `no_scroll` versions.
    def scroll_tiers(spell_entry)
      return [] if spell_entry['no_scroll']
      tier = spell_entry['tier']
      return tier unless tier.is_a?(Array)
      overrides = Array(spell_entry['variant_overrides'])
      tier.reject.with_index { |_, i| overrides[i].is_a?(Hash) && overrides[i]['no_scroll'] }
    end

    def consumable_form(spell, tier)
      d = { 'spell' => spell, 'category' => 'Consumable', 'innately_usable' => true }
      d['tier'] = tier unless tier.nil?
      d
    end

    def wand_form(spell, tier)
      d = { 'spell' => spell, 'category' => 'Item', 'slot' => 'hands',
            'grants_spell' => true, 'hide_tier' => true }
      d['tier'] = tier unless tier.nil?
      d
    end

    def build_poison_forms(poisons)
      forms = {}
      Array(poisons).each do |key|
        next if key.nil? || key.to_s.empty?
        display = key.to_s.split('_').map(&:capitalize).join(' ')
        forms["Vial of #{display}"] = { 'poison' => key.to_s, 'category' => 'Consumable' }
      end
      forms
    end

    public

    def base_price_for(name, tier)
      defn = definition_of(name) || {}
      bp = defn['base_price']
      case bp
      when Array then bp[tier] || 0
      when nil   then 0
      else bp
      end
    end

    # ---- Property lookup -----------------------------------------------

    def weapon_property(name) ; (@data['Weapon Properties'] || {})[name.to_s] ; end
    def armor_property(name)  ; (@data['Armor Properties'] || {})[name.to_s]  ; end

    def property(name)
      weapon_property(name) || armor_property(name)
    end

    def property_cost(name)
      p = property(name)
      p && p['cost']
    end

    def ammunition(name)
      (@data['Ammunition'] || {})[name.to_s]
    end

    private

    def int_keyed(map)
      map.each_with_object({}) do |(k, v), h|
        h[k.is_a?(Integer) ? k : Integer(k)] = v
      end
    end
  end
end
