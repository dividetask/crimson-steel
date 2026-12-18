# Back a Turn (encounter_design.md → Back A Turn → Nothing has happened since):
# the fight just before each End Turn, and what that End Turn left, newest
# last. While the fight is still exactly what an End Turn left, that End Turn
# can be taken back whole. Kept in memory, like the actions in progress: a
# restart forgets them.
module TurnUndo
  # +state+: the Encounter::State the turn ended in. +before+: what was kept.
  # +after+: the fight right after the End Turn, as one string to compare.
  Entry = Struct.new(:state, :before, :after, keyword_init: true)

  module_function

  def stack = (@stack ||= [])
  def reset! = stack.clear

  # Just before a turn ends. Returns what to hand to close!, or nil when no
  # turn is ending.
  def open!
    es = Encounter.state
    return nil unless es.combat_active? && es.acting_combatant_id
    Entry.new(state: es, before: fight)
  end

  # Once everything that End Turn does is done.
  def close!(entry)
    return unless entry
    entry.after = JSON.generate(fight)
    stack << entry
    stack.shift while stack.size > Encounter::Config.turns_kept
  end

  # Whether the fight is still exactly what the last End Turn left.
  def untouched?
    entry = stack.last
    !entry.nil? && entry.state.equal?(Encounter.state) && entry.after == JSON.generate(fight)
  end

  # Takes the last End Turn back as if it had not been pressed. False, and
  # nothing changes, when something has happened since.
  def take_back!
    return false unless untouched?
    before = stack.last.before
    return false if before[:encounter]['combatants'].any? { |c| (Creatures.lookup(c['creature_id']) rescue nil).nil? }
    stack.pop.state.restore!(before[:encounter])
    Conditions.store.restore!(before[:conditions])
    Atlas.state.restore_turn!(before[:atlas])
    Chronicle.store.set_time(**before[:time])
    true
  end

  # What an End Turn can change, and so what is put back.
  def fight
    { encounter: Encounter.state.snapshot, conditions: Conditions.store.snapshot,
      atlas: Atlas.state.turn_snapshot, time: Chronicle.store.timestamp }
  end
end
