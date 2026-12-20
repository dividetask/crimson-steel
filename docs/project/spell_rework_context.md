# Spell Rulings

The author's decisions on how Spells are written and resolved, made during the spell rework (2026-12-02 to 2026-12-08). The catalog is `docs/common/abilities/spells.yaml`; the rules are in [abilities_design.md](../common/abilities/abilities_design.md). Where this file and those disagree, they win.

Drafts the author has not approved are in [spell_review/](spell_review/); the server does not load them. What is still open: [open_items.md](open_items.md) → *Spells awaiting the author*.

**Writing spells**
- One-word spell names where possible; the tier adjective is added in front. Never reuse an instrument's name for a spell. Tier words come from `tier_words.yaml`; avoid Transcendent, Perfect and Mythic for Tier 5.
- "Move Action" only when the creature itself moves. Moving or redirecting anything else (a weapon, a hand, an area) is a Main Action (2026-12-07).
- "rank" in a formula is the caster's ranks in the casting Skill, never their level (2026-12-07).
- A spell's text never refers to a lower tier of itself ("As X, but…"); each tier is written out in full (2026-12-07).
- No Reservoir for Spells: a channeled Spell is a button the caster presses on their turn (2026-12-07).
- A defense against a Spell's attack roll is a chance to dodge: it allows the same reactions as any melee or ranged attack (2026-12-07). It was called a Combat Save until "save" was kept for the saver's own Check.
- Mockery damage uses the casting Skill's total bonus (every bonus on it). Petty Mockery (renamed from Vicious Mockery): only Aces add, 2 each. Biting Words and up: Half Charisma + total bonus + Tier + Successes. Save for half (2026-12-07).
- Grasp adds to an ally's climb (Athletics) check. Timely Inspiration adds the caster as an opposed roll against an attack on an ally (2026-12-07).
- Detect Magic: 10-turn activation for now; 60 ft from Tier 2 up (2026-12-07).
- Spiritual Weapon keeps no Reservoir. Bardic Inspiration puts 1 Luck per Success in the Bard's own Luck pool, held until the start of the Bard's next turn; the Bard spends it as a Reaction on one roll by any creature (1 up to that roll's dice). One inspirer and one unsettler per roll; they cancel (3 − 1 = 2 Luck). Luck is applied optimally, never chosen by die. Only Bards generate Luck for now. Grasp keeps its lasting climb bonus (2026-12-08).
- Descriptions are short. No "As the previous spell…", no restating the save/stacking rules, no cure instructions. Put numbers in fields (`damage_mod`, `range`, `area`), not prose.
- Tier 0 is a small, real effect — never strong. Tier 0 and 1 are usually Close range.
- Use **Wisdom save** / **Dexterity save**. Curses are Circumstance penalties; Providence is for nudges. Areas rather than "up to N creatures" at higher tiers.
- Spells that depend on how well you rolled use successes (e.g. duration "1 minute per success").
- Random casting times (`3d10 minutes`, `1d10 turns`) suit spells whose spirits arrive on their own schedule.

**Terms**
- **Ace** = a die that rolled 10; **Critical** = 3+ Aces and Degree of Success 4+ (replaces Critical Success and Windfall).
- **Light Attack / Heavy Attack** = the skill's minimum / maximum dice (never below 4).
- **Quarter Mod / Half Mod** = attribute ÷ 4 / ÷ 2, rounded down; used for weapons and spells (`damage_mod`).
- **Providence** bonus: a nudge — minor nudges one die, major nudges every die.
- **Hampered / Held / Pinned / Frozen**, **Burning**, **Oversaturated**: conditions and terms added by this rework.

**Mechanics**
- A defense (the target's Dodge or Block against an attack-roll spell) for single-target ladder tiers; Burst target takes at least half; adjacent creatures and tiers 3–5 use Dexterity saves for half (settled 2026-12-02, in the Elemental Ladder).
- Opposed save: its successes are subtracted from the caster's. Ending save: rolled alone, with a penalty from the caster's attribute (already in `abilities_design.md`).
- Elemental spells never need concentration; one cast runs its course. See the Elemental Ladder in `abilities_design.md`.
- Spells cannot reduce an armor's damage reduction; they damage armor for quarter or half of the damage dealt.
- Clerics pick domains not granted by their god unless anathema to it, at reduced benefit. Each spell lists its own `domains:`.
- Casting skills now include `appraisal` and `perception`.
- A cast is never a channel: casting a spell does what the spell does at once, whatever else is being channeled. Each cast of a spell that can be channeled adds a channel of its own, kept until a turn goes by without it; the cast counts as that turn's channel (2026-12-08).
- Drinking a potion lets the drinker channel its spell on themselves; a second potion is a second channel (2026-12-08).
- A potion's spell is cast with a rank of at least the potion's Tier + 1 (`Potion Minimum Rank`, `equipment_config.yaml`) (2026-12-08).
- Potions and scrolls always use the skill with the greatest benefit to their user (2026-12-08). Greatest benefit is the highest bonus, then the highest Prowess; wands and rings use it too, and ask nobody (2026-12-08).
- A class casts with its own skill, whatever skills a spell lists: Sorcerers with Evocation, Wizards and Arcane Tricksters with Arcana, Clerics with Invocation, Bards with a Perform skill (`casting_skill`, `creatures_advancement.yaml`). A character with no spellcasting ability from a class casts no spell except as a ritual, which takes far longer than a round (2026-12-08). Set by the thread, not by the author: Druids and Rangers with Nature, Bloodragers with Evocation.
- A Spiritual Weapon's strike is a melee attack and can be parried (2026-12-08).
- Trivial Resistance gives +1 and lasts far shorter than the Tier 1 version (2026-12-08). Set by the thread: `rank turns`, a tenth of Lesser Resistance's `rank minutes`.
- Grace, Vigor, Wit, Insight and Presence give a Guidance bonus to their attribute, as Might does to Strength (2026-12-08).
- Regeneration's Major per hour is caught up by a wait and a night's rest, as by Set time (2026-12-08).
- A timed effect ends when its time is up, in a fight or out of one (2026-12-08).
