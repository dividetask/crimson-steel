# Thread log

- **Branch:** `claude/project-thread-jnyc8u` (started from `claude/temp-main` at v0.276)
- **Session:** `session_013XLu2bCRHK7rkg5i2ZKVmj`

## 1. Price magic items by rarity (2027-01-02)

**Asked** (Brett, 03:46, after being asked whether Regrowth should have scrolls, wands and potions): "Arcana and healing items are normal price. Invocation items cost double, and 4x for druid. This is due to wizards and healers often being crafters, whereas Druids often spend large amounts of time away from civilization / Essentially if arcane can make it, it is normal price. If only druid can make it there is 4x the price due to rarity"

**Done:** `Spell Item Price Multipliers` in `equipment_config.yaml`: arcana 1, healing 1, invocation 2, druidic 4. The cheapest of a spell's skills sets the price of its scrolls, potions, oils, orbs and wands. A spell with no skill but a domain counts as invocation. Double: Blind, Divine Favor, Harm, Omen, Prayer, Sacred Flame, Spiritual Shield, Spiritual Weapon. Four times: Entangle, Speak with Plants. Every other spell keeps its price. Unique items and attribute and save items are not affected.

**Open:**
- Whether a domain lowers a druid spell to double. Entangle and Speak with Plants are in the Nature domain, so a cleric could make them too; if it does, no spell costs 4 times. Regrowth (Druidic and the Life domain) follows the same answer.
- The price of spells made only with other skills, normal for now: Perform (Silence, Grasp, Mockery, Hearsay, Jingle, Rending Chord, Timely Inspiration), Restricted Magic (Death Knell, Call of Kali Ma), Craft (Warded Walls, Creation), Perception (Sift).
- Merging into `claude/temp-main`.
