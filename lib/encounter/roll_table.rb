require_relative '../test_dice'
require 'abilities'

module Encounter
  # Combat Roll Table resolution. An Ability that fires on a table
  # (talents.yaml `roll_table:`, e.g. Kesser's Gambit → the Kesser
  # Reversal Table) rolls a die here and reports the matched entry.
  #
  # This module owns only the *roll*: given a provided table it picks a
  # face and returns the entry. Resource spending (the channeler's
  # Combat Pool dice + Mana) lives in Encounter::State#use_roll_table_payload,
  # mirroring how Encounter::Special pairs with #use_special_payload.
  # The mechanical effect is the DM's to adjudicate — see
  # `docs/common/ui/encounter_roll_table_stub.md`.
  module RollTable
    module_function

    # Roll on a provided Roll Table (an Abilities catalog Roll Table
    # Hash: { 'die' =>, 'entries' => { face or "lo-hi" => { 'name' =>, 'effect' => } } }).
    #
    # `face` forces the result — used by the Stub to report a die the
    # DM rolled client-side, and by tests; otherwise the injected `rng`
    # rolls 1..die. `successes` is the channeler's Channel Successes,
    # echoed back so the Stub can scale the entry. Returns nil for an
    # unknown/empty table or an out-of-range face.
    def roll(table, face: nil, successes: 0, rng: TestDice.rng)
      return nil unless table.is_a?(Hash)
      die = table['die'].to_i
      return nil unless die.positive?
      f = face.nil? ? rng.rand(die) + 1 : Integer(face)
      return nil unless f.between?(1, die)
      row = Abilities.roll_table_row(table, f)
      return nil unless row.is_a?(Hash)
      { die: die, face: f, name: row['name'].to_s, effect: row['effect'].to_s,
        successes: successes.to_i }
    end

    # Roll on a Roll Table named through the Abilities catalog.
    def roll_named(name, face: nil, successes: 0, rng: TestDice.rng)
      roll(Abilities.roll_table(name), face: face, successes: successes, rng: rng)
    end

    # A row may send to tables that send on: no chain runs deeper than this.
    MAX_CHAIN = 8

    # Roll on a named table, then on the tables its row sends to (`roll:`),
    # in order: the rows landed on, one per table rolled. A table that is
    # not written yet (the spirits' Agenda tables) is named as `missing`.
    def draw(name, rng: Random, depth: 0)
      table = Abilities.roll_table(name)
      return [{ table: name.to_s, missing: true }] unless table.is_a?(Hash) && depth < MAX_CHAIN
      die  = table['die'].to_i
      face = rng.rand(1..die)
      row  = Abilities.roll_table_row(table, face) || {}
      [{ table: name.to_s, die: die, face: face, name: row['name'].to_s, effect: row['effect'].to_s }] +
        Array(row['roll']).flat_map { |t| draw(t, rng: rng, depth: depth + 1) }
    end

    # One draw on each of +tables+ in turn (Hearsay: Town Spirits and what it
    # sends to, then Spirit Interests): its rows, and how they read.
    def draw_each(tables, rng: Random)
      drawn = Array(tables).map { |t| draw(t, rng: rng) }
      { text: describe(drawn), rolls: drawn.flatten }
    end

    # "Town Spirits: Humanoid → Baker · Spirit Interests: Something lost or taken (d10: 5, 2, 3)"
    # +drawn+: the rows of each table rolled, one list per table.
    def describe(drawn)
      parts = drawn.map do |rows|
        next "#{rows.first[:table]} (no table yet)" if rows.first[:missing]
        "#{rows.first[:table]}: #{rows.map { |r| r[:missing] ? "#{r[:table]} (no table yet)" : r[:name] }.join(' → ')}"
      end
      rolled = drawn.flatten.reject { |r| r[:missing] }
      return parts.join(' · ') if rolled.empty?
      dice = if rolled.map { |r| r[:die] }.uniq.size == 1
               "d#{rolled.first[:die]}: #{rolled.map { |r| r[:face] }.join(', ')}"
             else
               rolled.map { |r| "d#{r[:die]} #{r[:face]}" }.join(', ')
             end
      "#{parts.join(' · ')} (#{dice})"
    end
  end
end
