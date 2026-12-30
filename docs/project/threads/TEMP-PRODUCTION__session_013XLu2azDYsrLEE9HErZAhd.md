# Thread log

- **Branch:** `TEMP-PRODUCTION`
- **Session:** `session_013XLu2azDYsrLEE9HErZAhd`

## 1. Why the banshee and fox had damage (2026-12-18)

**Asked:** the banshee and fox showed damage during a Social Encounter, with
no combat while they were active. Do the logs say how? Scenes need a way to
hide a creature from the players (the fox was a hidden adversary); a DM's
opposed check against a hidden creature must not show its name.

**Found:** nothing logs damage to disk; `DamageFeed` is in memory for an hour.

## 2. Design answers for hidden creatures (2026-12-18)

**Author's answers:** reuse what exists; this is about Social Encounters, not
combat; hidden creatures are left out of player spell targets; players get no
sign a hidden creature exists, or how many; earlier rolls stay as they are; a
log of damage and spell effects is wanted for troubleshooting. Creatures came
in only by picking the Scene. Scene creatures are shown by default; a public
DM check against a hidden creature gives the player only a "Roll Perception"
prompt.

## 3. Clear a removed monster's Conditions (2026-12-19)

**Author:** a tiger fight came before the Scene; a fight with the dwarven
slave was started but abandoned. Any Conditions on a removed monster must be
cleared.

**Cause:** picking a Scene deletes the previous spawns but left their
Conditions (and map tokens) under their ids; `Dataset.next_id` (highest + 1)
gave those ids to the Scene's new spawns, which inherited the damage.

**Done:** `Creatures.delete` now also forgets the Creature's Conditions and
map tokens; migration `2026-12-19-forget-deleted-creatures` clears what
earlier deletes left behind; spec `spec/creatures/delete_forgets_spec.rb`.

**Open:** hidden Scene creatures, public checks against them, and a saved
damage / spell-effect log.
