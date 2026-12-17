require 'dice_resolution'

module Encounter
  # The DM's turn-order fudge (encounter_design.md → Fudged Initiative): every
  # Combatant's Initiative is rolled first, then the fewest dice are changed so
  # each fudged Combatant lands on the place the DM picked. The others keep the
  # order they rolled in, in the places left over.
  module InitiativeFudge
    module_function

    # rolls:  { combat_id => [die values] }
    # places: { combat_id => 1-based place }
    # Returns { combat_id => [die values] }, only the fudged Combatants changed.
    def apply(rolls, places, die_size: DiceResolution.config.die_size)
      places = places.select { |id, p| rolls.key?(id) && p.to_i.positive? }
      return rolls.transform_values(&:dup) if places.empty?

      result = rolls.transform_values { |d| d.sort.reverse }
      order  = target_order(result, places)
      order.each_with_index do |id, i|
        next unless places.key?(id)
        lo = i.zero? ? nil : key(result[order[i - 1]], order[i - 1])
        # The next Combatant that keeps its roll bounds this one from below; a
        # fudged one under it is fitted in after.
        nxt = order[(i + 1)..].find { |o| !places.key?(o) }
        hi  = nxt && key(result[nxt], nxt)
        fitted = fit(result[id], id, lo, hi, die_size)
        result[id] = fitted if fitted
      end
      result
    end

    # The order to reach: each fudged Combatant at its place (the first one
    # asking for a taken place gets it, the next the nearest free one), the
    # rest in their rolled order.
    def target_order(rolls, places)
      n = rolls.size
      slots = Array.new(n)
      places.sort_by { |id, p| [p.to_i, id] }.each do |id, p|
        want = p.to_i.clamp(1, n) - 1
        free = (0...n).reject { |s| slots[s] }.min_by { |s| [(s - want).abs, s] }
        slots[free] = id
      end
      rest = rolls.keys.reject { |id| places.key?(id) }.sort_by { |id| key(rolls[id], id) }
      slots.map { |s| s || rest.shift }
    end

    # Sort key matching Encounter::State#turn_sort_key: ascending acts first.
    def key(dice, id)
      [invert(DiceResolution.dice_result_string(dice)), id]
    end

    def invert(str) = str.bytes.map { |b| (255 - b).chr }.join

    # The dice closest to +dice+ (fewest changed) whose key is strictly between
    # +lo+ and +hi+ (nil: open). nil when no set of that many dice fits.
    def fit(dice, id, lo, hi, die_size)
      ok = ->(d) { k = key(d, id); (lo.nil? || (lo <=> k) == -1) && (hi.nil? || (k <=> hi) == -1) }
      return dice if ok.call(dice)
      faces = (1..die_size).to_a
      (1..[dice.size, 3].min).each do |k|
        best = nil
        dice.each_index.to_a.combination(k).map { |idx| idx.map { |i| dice[i] }.sort }.uniq.each do |drop|
          kept = dice.dup
          drop.each { |v| kept.delete_at(kept.index(v)) }
          faces.repeated_combination(k).each do |add|
            cand = (kept + add).sort.reverse
            next unless ok.call(cand)
            # Of equal changes, the smallest move from the roll.
            dist = (cand.sum - dice.sum).abs
            best = [dist, cand] if best.nil? || dist < best[0]
          end
        end
        return best[1] if best
      end
      # Rare (tight neighbours): every set of that many dice, fewest changed first.
      faces.repeated_combination(dice.size).map { |c| c.sort.reverse }.select(&ok)
           .min_by { |c| [changed(dice, c), (c.sum - dice.sum).abs] }
    end

    def changed(from, to)
      left = to.dup
      from.count { |v| (i = left.index(v)) ? (left.delete_at(i); false) : true }
    end
  end
end
