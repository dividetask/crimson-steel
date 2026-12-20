require 'yaml'
require_relative '../abilities'

module Creatures
  # Deities and Domains catalog.
  #
  # `Domains` maps a domain name to its 1st-level `channel_divinity`
  # Talent (granted only when the domain is one of the Cleric's own
  # deity's domains). `Deities` maps a deity to its favored `domains`,
  # its `anathema` domains, and its 4th-level `channel_divinity` Talent.
  module Deities
    DEFAULT_PATH = File.expand_path(
      '../../docs/common/creatures/deities.yaml', __dir__
    )

    module_function

    def data
      @data ||= YAML.safe_load_file(DEFAULT_PATH) || {}
    end

    def deities
      data['Deities'] || {}
    end

    def domains
      data['Domains'] || {}
    end

    # Candidate Spell series a domain offers a Cleric: every series whose
    # `domains` (spells.yaml) lists it. Candidates are picked, not granted.
    def domain_candidates(domain_name)
      dom = domain_name.to_s
      Abilities.list(type: 'spell').filter_map do |sp|
        sp['name'] if Array(sp['domains']).include?(dom) && candidate_series?(sp['name'])
      end
    end

    # Only a full Tier ladder that is not a draft may be a Cleric pick.
    def candidate_series?(name)
      entry = Abilities.catalog.ability(name.to_s)
      !!entry && entry['type'] == 'spell' && entry['tier'].is_a?(Array) && entry['status'].to_s != 'draft'
    end

    # Every series a Cleric with these domains may pick: series cast with
    # Invocation that need no domain, then each chosen domain's.
    def candidate_series(_class_def, domain_names)
      any_cleric = Abilities.list(type: 'spell').filter_map do |sp|
        sp['name'] if Array(sp['skills']).include?('invocation') && Array(sp['domains']).empty? &&
                      candidate_series?(sp['name'])
      end
      (any_cleric + Array(domain_names).flat_map { |d| domain_candidates(d) }).uniq
    end

    # The domain's 1st-level Channel Divinity Talent name, or nil.
    def domain_channel_divinity(domain_name)
      (domains[domain_name.to_s] || {})['channel_divinity']
    end

    # The deity's favored domains.
    def deity_domains(deity_name)
      (deities[deity_name.to_s] || {})['domains'] || []
    end

    # The deity's 4th-level Channel Divinity Talent name, or nil.
    def deity_channel_divinity(deity_name)
      (deities[deity_name.to_s] || {})['channel_divinity']
    end

    # Skills the deity's Clerics advance at the Unaligned rate where their
    # Class makes them Opposed.
    def unaligned_skills(deity_name)
      return [] if deity_name.to_s.empty?
      Array((deities[deity_name.to_s] || {})['unaligned_proficiencies']).map(&:to_s)
    end

    # Weapons the deity's Clerics are proficient with (deities.yaml).
    def weapon_proficiencies(deity_name)
      return [] if deity_name.to_s.empty?
      Array((deities[deity_name.to_s] || {})['weapon_proficiencies']).map(&:to_s)
    end

    # Whether a new Cleric may choose the deity (deities.yaml → Selectable).
    def selectable?(deity_name)
      list = Array(data['Selectable']).map(&:to_s)
      list.empty? || list.include?(deity_name.to_s)
    end

    def reset!
      @data = nil
    end
  end
end
