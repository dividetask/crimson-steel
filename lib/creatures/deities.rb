require 'yaml'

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

    # Bonus spells granted by a domain, regardless of deity.
    # Each Spell lists its domains (`domains:` in spells.yaml); a domain
    # grants every Tier of each Spell that lists it.
    def domain_spells(domain_name)
      dom = domain_name.to_s
      Abilities.list(type: 'spell').flat_map do |sp|
        next [] unless Array(sp['domains']).include?(dom)
        count = sp['tier'].is_a?(Array) ? sp['tier'].size : 1
        Array.new(count) { |i| (Abilities.lookup(sp['name'], axis_index: i) rescue nil)&.dig('name') }.compact
      end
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

    def reset!
      @data = nil
    end
  end
end
