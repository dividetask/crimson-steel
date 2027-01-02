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

## 2. Domains, Perform and Craft (2027-01-02)

**Asked** (Brett, project chat, 03:54): "Items where clerics with a domain granting a spell would cost 4x as much because there would be few of them. These items don't cost more because the crafters are choosing to raise their price but because there are few crafters and thus greater demand / … / Perform will be the same as invocation". Then: "Craft same as arcana". The part left out asks about Regrowth and is answered in the project chat.

**Done:** a cleric's domain prices at 4 times, Perform at 2, Craft at 1. Brett named neither Restricted Magic nor Perception, so they take the suggested 4 and 2. Divine Favor and Spiritual Weapon, which only a domain grants, go from double to 4 times. The rules give scarcity and demand as the reason.

- **Double:** Blind, Grasp, Harm, Hearsay, Jingle, Mockery, Omen, Prayer, Rending Chord, Sacred Flame, Sift, Silence, Spiritual Shield, Timely Inspiration.
- **4 times:** Call of Kali Ma, Death Knell, Divine Favor, Entangle, Speak with Plants, Spiritual Weapon.

Merged into `claude/temp-main`, as the author allows for approved work. Regrowth (Druidic and the Life domain) will be 4 times if it goes in.

## 3. Restricted Magic costs 8 times (2027-01-02)

**Asked** (Brett, project chat, 04:01): "Make restricted 8x"

**Done:** Restricted Magic is 8 times the price: Death Knell and Call of Kali Ma. Both are also in a cleric domain (4 times), which would have left nothing at 8, so a domain now counts only for a spell that names no skill. No other price changes. Blind and Harm stay double through Invocation.

## 4. Restricted or evil spells cost 8 times (2027-01-02)

**Asked** (Brett, project chat, 04:03): "Restricted or evil tag 8x"

**Done:** a spell that Restricted Magic casts, or that has the evil descriptor, costs 8 times whatever else casts it (`Restricted Spell Item Price Multiplier`): Blind, Call of Kali Ma, Death Knell and Harm. Blind and Harm were double through Invocation. None of the four is cast with Arcana or Healing. Only Blind has the evil descriptor. The exception for domains from entry 3 is gone, as nothing needs it; no other price changes.
