# Back a Turn (encounter_design.md → Back A Turn): what the fight was just
# before each End Turn, newest last, so the DM can go back to the turn that
# ended. Kept in memory, like the actions in progress: a restart forgets them.
module TurnUndo
  # +state+ and +serial+: the Combat the turn was ended in.
  Entry = Struct.new(:state, :serial, :combatant_id, :name, :encounter, :conditions, :atlas, :time, keyword_init: true)

  module_function

  def stack = (@stack ||= [])
  def reset! = stack.clear

  # Taken just before +combatant_id+'s turn ends.
  def record!(combatant_id, name)
    es = Encounter.state
    return nil unless combatant_id && es.combat_active?
    prune!
    stack << Entry.new(state: es, serial: es.combat_serial, combatant_id: combatant_id, name: name.to_s,
                       encounter: es.snapshot, conditions: Conditions.store.snapshot,
                       atlas: Atlas.state.turn_snapshot, time: Chronicle.store.timestamp)
    stack.shift while stack.size > Encounter::Config.turns_kept
    stack.last
  end

  # The End Turn the DM can take back now, or nil.
  def last
    prune!
    stack.last
  end

  # Go back to just before the newest End Turn. Returns [entry, nil], or
  # [nil, why not].
  def back!
    entry = last or return [nil, 'no turn to go back to']
    stack.pop
    gone = entry.encounter['combatants'].find { |c| (Creatures.lookup(c['creature_id']) rescue nil).nil? }
    return [nil, 'a creature of that turn no longer exists'] if gone
    entry.state.restore!(entry.encounter)
    Conditions.store.restore!(entry.conditions)
    Atlas.state.restore_turn!(entry.atlas)
    Chronicle.store.set_time(**entry.time)
    [entry, nil]
  end

  # A Combat that ended, or another one, leaves nothing to go back to.
  def prune!
    es = Encounter.state
    stack.select! { |e| e.state.equal?(es) && e.serial == es.combat_serial && es.combat_active? }
  end
end
