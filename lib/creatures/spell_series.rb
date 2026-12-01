module Creatures
  # Spell series lookups over the Abilities catalog: which series a spell
  # name (any Tier's name, snake_case or display form) belongs to, a
  # series' Tier names, and the series a Cleric domain lists.
  module SpellSeries
    module_function

    def norm(s) = s.to_s.tr('_', ' ').downcase.strip

    # { normalized name => { series:, tier:, name: } } for every spell and
    # every one of its Tiers.
    def index
      @index ||= begin
        require 'abilities'
        idx = {}
        Abilities.list(type: 'spell').each do |sp|
          key = sp['name'].to_s
          tiers = sp['tier'].is_a?(Array) ? sp['tier'] : [sp['tier'].to_i]
          idx[norm(key)] ||= { series: key, tier: tiers.map(&:to_i).min, name: key, tiered: sp['tier'].is_a?(Array) }
          next unless sp['tier'].is_a?(Array)
          tiers.each_with_index do |t, i|
            vname = (Abilities.lookup(key, axis_index: i) rescue nil)&.dig('name') or next
            idx[norm(vname)] ||= { series: key, tier: t.to_i, name: vname }
          end
        end
        idx
      end
    end

    def series_of(name) = index.dig(norm(name), :series)

    # The series' Tier names at or below `max_tier`, lowest first.
    def names_up_to(series, max_tier)
      head = index[norm(series)] or return []
      return head[:tier] <= max_tier ? [head[:series]] : [] unless head[:tiered]
      index.values.select { |v| v[:series] == head[:series] && v[:name] != head[:series] && v[:tier] <= max_tier }
           .sort_by { |v| v[:tier] }.map { |v| v[:name] }
    end

    def domain_series(domain)
      require 'abilities'
      Abilities.list(type: 'spell').select { |sp| Array(sp['domains']).include?(domain.to_s) }.map { |sp| sp['name'].to_s }
    end

    def reset!
      @index = nil
    end
  end
end
