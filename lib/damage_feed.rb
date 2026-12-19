# What just hurt whom, for the cards every phone in combat shows
# (docs/project/action_flow.md → Damage cards). In memory only: a card that
# is a minute old is gone anyway.
#
# Damage and Afflictions applied inside one `from` block are one event per
# target, so a hit's weapon damage, rider damage and Bleed share a card.
module DamageFeed
  KEEP_SECONDS = 3600

  @events = []
  @next_id = 1
  @mutex = Mutex.new

  class << self
    # Combatant id → its name in the tracker, taken when the damage is done:
    # the Creature may have left combat by the time a phone asks.
    attr_accessor :namer

    # +source+: { combatant_id: } for a creature, or { label: } ("Burning").
    def from(source)
      return yield if Thread.current[:damage_feed]

      Thread.current[:damage_feed] = { source: source, hits: {} }
      begin
        yield
      ensure
        scope = Thread.current[:damage_feed]
        Thread.current[:damage_feed] = nil
        publish(scope)
      end
    end

    def damage(target_id, amount, type)
      hit = hit_for(target_id) or return
      return unless amount.to_i.positive?

      hit[:damage][type.to_s] = hit[:damage].fetch(type.to_s, 0) + amount.to_i
    end

    def affliction(target_id, text)
      hit = hit_for(target_id) or return
      hit[:afflictions] << text.to_s unless text.to_s.empty? || hit[:afflictions].include?(text.to_s)
    end

    # The id of the payload's attacker / caster (string or symbol keys).
    def actor_id(payload, key)
      part = payload.is_a?(Hash) ? (payload[key] || payload[key.to_s]) : nil
      id = part.is_a?(Hash) ? (part[:id] || part['id']) : nil
      id&.to_i
    end

    # Events younger than KEEP_SECONDS, oldest first.
    def recent(now = Time.now)
      @mutex.synchronize do
        @events.reject! { |e| now - e[:at] > KEEP_SECONDS }
        @events.map(&:dup)
      end
    end

    # Test seam.
    def reset!
      @mutex.synchronize { @events.clear }
    end

    private

    def hit_for(target_id)
      scope = Thread.current[:damage_feed] or return nil
      scope[:hits][target_id.to_i] ||= { damage: {}, afflictions: [] }
    end

    def name(combatant_id)
      (namer&.call(combatant_id) rescue nil) || "Combatant ##{combatant_id}"
    end

    # Damage only: a hit that dealt none makes no card.
    def publish(scope)
      now = Time.now
      @mutex.synchronize do
        scope[:hits].each do |target_id, hit|
          next if hit[:damage].empty?

          by = scope[:source][:combatant_id] ? name(scope[:source][:combatant_id]) : scope[:source][:label]
          @events << { id: @next_id, at: now, by: by.to_s, by_id: scope[:source][:combatant_id],
                       target: name(target_id), target_id: target_id,
                       damage: hit[:damage].map { |type, amount| { amount: amount, type: type } },
                       afflictions: hit[:afflictions] }
          @next_id += 1
        end
      end
    end
  end
end
