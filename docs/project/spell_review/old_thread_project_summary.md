> **OUTDATED REFERENCE — verify before relying on it.** Compiled 2026-12-02 from the author's earlier claude.ai project (84-spell Tier 0/1 catalog, `spells.yaml` of 2026-09-15). The author asked that it be kept as the thorough record of their spell decisions, and says its contents are outdated. Where it disagrees with `docs/common/` or with [../spell_rework_context.md](../spell_rework_context.md), the repo wins.
>
> Known superseded points: "Critical Success"/"Windfall" are now **Ace**/**Critical**; catalog size and tiers (now full Tier 0–5 series); duration unit (the catalog uses *rank turns*); the cut spirit tier; "mana saturation" (use *magic toxicity*); the casting-skill list (`appraisal`, `perception` added; universal school gone); spell names such as Elemental Dart, Fireball, Sacred Flame (now ladder series); build `v0.095` and branch status. Reconciliation of the principles that may still stand is in `spell_rework_handoff.md` (removed 2026-12-19; in the history of `claude/temp-main`) §6.

# Crimson Steel Magic: Project Summary

Compiled 2026-12-02 from the 8 project docs, the 7 project conversations, and the Claude Code session summary (`spells_session_summary.md`) you attached on 2026-11-29.

**Reading notes**
- I read the project docs in full. For the conversations I read the newest one (manitou) in full and the others through search excerpts and the existing handoff, so some chat details are partial. Where I only saw a name or a fragment, the text says so.
- Where sources disagree, the order of authority is: your rulings in chat, then the project docs, then the older "(old)" thread, then the backlog (which is reference only).
- Section 14 lists every conflict and open question in one place.

---

## 1. What this project is

A tabletop RPG ("Crimson Steel") with a custom magic system. The project holds the rules, definitions and spell catalog for magic. It is a **DM aid, not a video game**: spells are short stat blocks, not code. A separate codebase (a Ruby server plus an Android app, branch `claude/wizardly-ride-tbxz4c`, latest build `v0.095.apk`) implements the game. The project docs are a design catalog and lag behind that implementation (see section 12).

**How the pieces relate**

| Piece | What it is | Authority |
|---|---|---|
| Project docs (8 files) | Catalog, conventions, config, glossary, spirit tables, review framing, old backlog, handoff | Current, but `spells.yaml` is behind chat decisions |
| "Tier 0 restricted magic spell design" (776 turns) | The main redo thread. Produced the project files | Newest design thread, takes precedence over the old one |
| "(old) Tabletop game spell system design" | First attempt: 149 spells in 7 schools. Its handoff seeded the main thread | Source of ideas only |
| "Expanding tier 0 spell options by class" | Class-iconic Tier 0 proposals and condition tracks | Decisions recorded in handoff section 3B |
| "Tier 1 spell balance" (5492fb69) | Tier 1 power review. **Reliable** | Corrections are your decisions |
| "Tier 1 spell balance" (1e52b7de) | Duplicate. **Unreliable**, invented ratings | Only verified points survive |
| "Tabletop spell system summary" | Wrote the handoff doc | Process only |
| "Tabletop undead mechanics and manitou" (new, 2026-12-01) | Remnant-persona mechanics, manitou tradition, spirit tiers | Open discussion, nothing saved |
| `spells_session_summary.md` | Claude Code session on the actual game code | What is implemented |

---

## 2. Core system facts

**Dice and resolution**
- All rolls are d10 (or d100).
- Casting costs dice. Successes are almost always fewer than dice spent, so payoffs that scale off successes can net negative (Second Wind was cut for this).
- Crits are **natural 10s only**.
- Ten dice is the normal maximum. A spell that breaks it must say so.
- A caster spends roughly 6 to 10 dice on an action depending on skill.
- Saves use six attributes (str, dex, con, int, wis, cha). Outcomes are fail, success and fumble. A fumble fires when the defender's degree of failure reaches the default threshold (set in `dice_resolution_config.yaml`, which isn't in the project).
- Attacks cost at least 4 dice in the implemented game (Main Action Minimum).

**Time and action economy**
- A turn is 6 seconds. 10 turns is 1 minute.
- Creatures of tier 0 to 2 take one turn per round, tier 3 takes two, tier 4 and above take four. A casting time in turns is therefore faster in wall-clock time for a higher-tier caster. This was recorded as intended.
- Fixed casting times of 10 turns or more carry a parenthetical, e.g. `10 turns (1 minute)`. Variable ones such as `3d10 turns` do not, since you pointed out 3d10 turns is not 3d10 minutes.
- Action aliases are free, bonus, reaction, main and full turn. The config marks the alias table "THIS SHOULD BE REMOVED."
- No Tier 0 spell is a bonus action. Bonus casting makes a spell much stronger, so Tier 1 and up must earn it.
- Concentration is noted on the duration line.

**Tiers, mana, rituals**
- Tiers run 0 to 5. Mana per cast: 1 / 4 / 6 / 8 / 10 / 12.
- Rituals cost gold and time: T0 25 gp / 1 min, T1 50 / 10, T2 200 / 60, T3 800 / 360, T4 3000 / 1440, T5 12000 / 10080 (minutes).
- A ritual lets a creature cast one spell once, using the spell's normal activation time, mana and extra costs.
- Real-time aliases: 1 minute, 10 minutes, 1 hour, 1 day.
- Range formulas by rank: Close `5+5·rank`, Medium `30+10·rank`, Long `80+20·rank`, Self 0, Touch = reach (default 5 ft).
- Item forms: potion, oil, scroll, wand. Scroll and wand are appended to every spell at lookup time.
- Area shapes: line, cone, square, circle (size in 5-foot squares).
- Rank is used only while casting. It is **not** a property of the resulting effect. Tier categorises effects.
- **Rank must never scale a cost.**
- Tier 0 durations in rounds are *rank rounds*, not a flat count.

**Damage and toughness**
- Damage categories: minor, moderate, major, and the new **permanent** (beyond major, magic only).
- Other damage types seen: radiant, force, lightning, fire, cold, acid, emotional, piercing, plus (in the implemented game) shock, demonic, and typed weapon damage.
- Temporary hit points exist. Bleeding is reduced by spells and is a per-success number.
- **Saturation / magic toxicity:** spells add saturation to the target. Tier 0 counts as tier 0.5 in formulas (`Saturation Tier Floor: 0.5`). Heal's old formula is `tier*5` with a minimum of `tier*2`. Heal Petty Wounds works out to 3 (2.5 rounded up). You settled that a minimum applies only when the caster is *reducing* saturation. The session summary says to use "magic toxicity" and never "mana saturation."
- Polarity: `positive` (beneficial, subject to the Toxicity Block) or `forced` (harmful or involuntary, toxicity always applies).

**Bonus and dice effects**
- Typed bonuses and penalties shift the Target Number: Competency, Circumstance, Morale, Guidance, Inherent, Ascendancy, Racial. The same type never stacks with itself. Overflow past TN limits becomes Starting Value. **Ascendancy can only be reduced by effects, never granted.**
- **Luck** grants advantage or disadvantage (does not shift TN). **Providence** ("the favour or disfavour of a deity, a spirit, or fate itself") grants Nudge.
- Starting Value is free successes or failures before the roll.
- Advantage rerolls: `+X` rerolls X failed dice, *Edge* rerolls all 1s, *Full* rerolls all non-successes. Disadvantage mirrors this: `+X` rerolls X successes, *Edge* rerolls all Critical Successes, *Full* rerolls all successes.
- Nudge shifts a die's face after it lands (single or full).
- Rerolls and nudges never stack. Only the highest applies.
- **No Tier 0 spell grants a nudge.** Full forms belong above Tier 0.
- **Cantrip dice ratio:** a Tier 0 spell that converts the caster's spent dice into dice on another roll does so at 1 in 3. Higher tiers may improve it.

**Properties:** `language_dependent`, `divine` (petitions a deity's agent), `tenuous` (cannot enter a tier 1+ creature's square without winning an opposed Charisma check).

**Skills (casting)** per config: `perform_`, `arcana`, `healing`, `nature`, `craft_`, `evocation`, `invocation`, `restricted`. The design's five are **Nature, Arcana, Healing, Perform, Restricted**. Invocation and evocation are config leftovers (see section 3).

---

## 3. Design rulings you have made (consolidated)

**Scope and philosophy**
- This is a DM aid. "Not everything needs to be coded."
- **Do not worldbuild.** Spells and mechanics only. Rejected: the "Stain" aura-mark system, and lore like "magistrates need no evidence."
- You were "not trying to radically change the game." `spells.yaml` and its schema stay as the catalog, with a `subschool` field added. Markdown was only a drafting format.
- Assume no spells exist until they are re-added. Only spells explicitly re-added are in the game.
- Work one spell per school and one per skill, then repeat. "Assume every spell so far may be removed or rewritten."
- Spells are deliberately weak. **Feats** are meant to make them viable in combat. (No feat has been reviewed. See section 11.)

**Writing style**
- Descriptions must be **short and concise**. Your own Sit With the Fire text is the length target. Many early drafts were rejected as "way too long."
- Common elements move out of the description into the stat-block fields.
- Don't state rules the general system already covers (for example, don't say a hit "prompts a concentration check").
- Not every spell needs a range, target or rank.
- Every spell lists an activation time (`main` unquoted).
- Fields appear in one canonical order (section 6).

**Uniqueness and organisation**
- **Every spell must be unique and solve a problem.** Two spells that solve the same problem the same way mean one is wrong. Keening (a mourner's version of Release the Soul) was dropped on this ground.
- Organise by school, never by function (no "Combat" category).
- Each school should have a spell for each skill. Three subschools per school is the target.
- Tier adjectives are used only when other tiers of the spell exist. They live in `prefix` or `suffix`, not the key. A ladder name should parallel Heal Petty Wounds.
- Names you rejected: "Inflict …" (too D&D), "Rend," "Sear the Petty Soul." You chose **Faint Soul Searing**. Rejected Tier 1 adjectives: Temporary, Bright, Keen.

**Skills and access**
- **Invocation and evocation are never listed on a spell.** Divine access is decided by the character's god, and evocation by class. The old config still lists both, plus `Universal Spell Casting Skills: [evocation]`.
- The **Healing** skill is for spells that heal, cure or diagnose. You later ruled that **Ward counts as Healing** even though it isn't strictly healing, since temp HP keeps someone alive until they reach a temple or stop bleeding.
- **Nature** is druid and ranger magic and has spells in every school. Use D&D for shape, but write original spells.
- **Restricted** is the only skill listed on Restricted spells.
- The **Universal school was dissolved.** Anything worth keeping moved to a real school. The config still lists it.

**Schools**
- Flesh is Transmutation. Soul is Pneumancy.
- Resonance illusions exist in the world. Enchantment illusions exist in a mind. An illusion that targets a specific number of creatures with a save is Enchantment (so Vacuous Vessel and Auditory Hallucination are Enchantment despite the wording).
- Granting a magical property to a weapon is Resonance. Divine Favor is not Pneumancy, and Resistance probably isn't either.
- Convergence summoning and Pneumancy spirit binding are the same act pointed at different vessels. What separates them is the vessel and its danger.
- Shapecraft bonuses are always Racial. Humours bonuses are always Morale.
- Transmutation is physical transformation, not conferred effects.
- Augury is consulting spirits, never Pneumancy.

**Restricted magic and permanent damage** (section 8)

**Other rulings**
- Duration units: the old thread said turns, minutes or hours with no "scene." The main thread's convention says rounds, minutes or hours ("never turns"). The catalog uses rounds. This needs one answer (section 14).
- Crit-plus-rider format: Mockery deals 2 emotional damage per Critical Success, the target is flustered unless it saves, and **the damage ignores the save**. Elemental "reliable damage" spells (Spark, Frost, Fireball, Acidbomb) do not use this format.
- Latchwork: opens and closes things you can see. No damage, no locks or bars.
- Hurl can aim at the eyes (dazzled) or the head (rattled).
- We don't need to worry about dice counts for out-of-combat spells (your answer on Unquenched).

---

## 4. Schools and subschools

| School | Description (config) | Subschools |
|---|---|---|
| Augury | Fate reading, detection, foresight, communing | communing, detection, fate_reading |
| Enchantment | Mind-affecting | compulsion, beguilement, illusion |
| Pneumancy | Soul magic: healing, necromancy, spirit binding | physic, necromancy, spirit_binding, severance |
| Resonance | Creation: illusions, warding, evocation | warding, glamour, creation |
| Convergence | Dimensional pulling: summoning and translocation, temporary | passage, summoning, creation |
| Transmutation | Physical transformation | physic, shapecraft, humours, workings |
| Universal | "Available to every school" (dissolved, still in config) | none |

Subschool definitions from the config:
- Communing: "Calling spirits and asking what they attend to." Detection: "Reading what is present without asking anything." Fate reading: "Reading and shifting fortune."
- Compulsion: "Overriding what a creature does." Beguilement: "Altering what a creature feels or believes." Illusion: "Perceptions assembled in a creature's own mind."
- Physic (Pneumancy): "Mending the soul." Necromancy: "Harming the soul, and binding it to a corpse." Spirit binding: "Binding a spirit to a vessel, or loosing one." Severance: "Parting the caster's own soul from the body."
- Warding: "Protecting, sealing, and denying." Glamour: "Illusions present in the world rather than in a mind." Creation (Resonance): "Making something that was not there."
- Passage: "Moving a creature or object through space." Summoning: "Calling a creature or spirit into a vessel." Creation (Convergence): "Pulling temporary matter through; it dissolves when the Spell ends."
- Physic (Transmutation): "Mending flesh." Shapecraft: "Reshaping a body." Humours: "Altering a body's chemistry." Workings: "Altering objects and physical forces."

Subschool names use an archaic register where possible. A spell drawing on two schools lists both, and a caster needs access to both (rare). Subschool names may repeat across schools (physic, creation). The school disambiguates.

---

## 5. Naming ladder (tier adjectives)

- **Tier 0:** Petty, Faint, Trivial, Fleeting, Meagre, Rough, Crude.
- **Tier 1:** Lesser, Minor, Passable, Modest, Coarse.
- Older ladders in the backlog: Heal is Petty / Lesser / Simple / Moderate / Advanced / Extreme Wounds. Ward is Trivial / Lesser / Standard / Improved / Advanced / Superior. Recharge is Faint / Minor / Basic / Moderate / Improved / Greater. Light is (none) / Bright / Greater / Brilliant / Radiant / Searing.
- Rough and Crude have no Tier 1 successor yet.
- The implemented game (section 12) uses a looser mix of adjectives per series (`docs/common/abilities/tier_words.yaml`), and a tier name may also change the noun (Dimensional Painting, Bag, Pocket, Tattoo).

---

## 6. Catalog schema (`spells.yaml`)

Canonical field order: `type · prefix · suffix · tier · school · subschool · range · effect_range · target · area · activation_time · duration · concentration · skills · save · saturation · minimum_saturation · properties · variant_overrides · description`.

- Defaults (omit when matching): `activation_time: main`, `skills: [arcana]`, `items: []`.
- Multi-tier spells use list-valued `tier` and `prefix` with `variant_overrides` (index 0 is null). Examples: Aegis, Slick, Slipstep, Venom, Sing to the Dark.
- Save outcomes use `outcome: negates | half`.
- Lists stay inline. `save` and `variant_overrides` use block form. Descriptions are quoted and last.
- `abilities_design.md` and `abilities_tests.md` define the schema and tests but are **not in the project**.

---

## 7. The live catalog (84 entries)

Format: **Name** (tier, subschool, skills) effect. T0 unless marked. Skills default to arcana when none are listed.

### Resonance (21)
- **Acidbomb** (Crude, creation) 1 acid damage per two successes, Dex negates.
- **Alarum** (Rough, creation, arcana/perform) a horn blast heard a quarter mile, through walls. Pitch and pattern chosen. Cannot be muted.
- **Blind** (Crude, glamour, nature/arcana, 1 min cast) a 10-foot-square illusion of a bush or rock. Creatures inside are invisible and can see out. Breaks if anyone moves more than a step, spends mana or acts beyond a whisper.
- **Break the Coalescence** (warding) a tier 0 summon entering the circle takes 2 minor damage, then 2 each turn.
- **Breath** (Lesser T1, warding) clean air fills a 10-foot square, 1 round per success. Protects against gas, smoke and thin air.
- **Bubble Shield** (Faint, warding, reaction) reduce damage taken by 1 per success.
- **Carry the Word** (creation, perform/arcana) your voice carries to everyone within 100 ft over wind and battle. Cannot be quieted or aimed. The enemy hears too. (Written for the General NPC.)
- **Fetter** (Lesser T1, warding, concentration) teleporting into or out of a 10-foot square requires an opposed concentration check.
- **Fireball** (Meagre, creation) 1 fire damage per two successes, martial save negates.
- **Flicker Image** (glamour) a still, silent image no larger than a helmet. Any touch dispels it.
- **Frost** (Faint, creation, Con half) 1 cold damage per two successes. Standing liquid freezes.
- **Guard** (Fleeting, warding) +1 Guidance bonus to damage reduction.
- **Light** (Faint, creation) object glows like a torch, 20-foot radius, rank hours.
- **Rune Trap** (Meagre, warding) set a charge in a 5-foot square. First creature to enter takes 1 force damage per success. Dex half. One at a time.
- **Seal** (Petty, warding) seal a document, box or door. Breaking it destroys the contents. Each seal is recognisable as its caster's.
- **Seclusion** (Meagre, warding) creatures in a 10-foot square are harder for spirits to see or hear, and Augury is less likely to find them.
- **Snarl** (Trivial, warding, nature) a 10-foot square counts as difficult terrain and stops a wheeled vehicle, rank hours.
- **Spark** (creation, arcana/nature) 1 lightning damage per two successes, Dex half. Ignites tinder.
- **Twin** (Minor T1, glamour) a duplicate image of the target stays within 5 ft and may swap places on the target's turn. Magical sight tells them apart.
- **Unquenched** (T1, creation, restricted) an unextinguishable flame on a helpless creature, 1 fire damage at the start of each round for rank minutes.
- **Ward** (Trivial, warding, healing/nature) 3 temp HP and bleeding reduced by 1 per success, rank minutes.

### Augury (14)
- **Auspice** (Trivial, fate_reading, 1 min) learn what Providence bonuses and penalties are on the target.
- **Body Reading** (Faint, detection, healing/nature) learn wounds, exhaustion and non-magical poison in general terms. Disease and magic don't register.
- **Errand** (Lesser T1, communing) a spirit names what it wants. Doing it improves disposition one step, refusing lowers it one step.
- **Feed the Watcher** (communing, restricted) kill a creature in a spirit's dwelling as an offering. Disposition may improve one step.
- **Gather an Audience** (communing, 1d10 turns) spirits take notice and follow. The next spirit-arrival spell resolves in 1 turn. Augury reveals more about you for 1d10 days.
- **Guidance** (Rough, communing) ask spirits for the way to water, shelter or a settlement.
- **Petition** (Petty, fate_reading, `divine`, 1d100 turns) ask a deity's agent whether a course is favourable or unfavourable. Repeats risk the deity's ire.
- **Portent** (Petty, fate_reading) read a sign. Once before it ends, grant one of your checks Edge advantage.
- **Read Aura** (detection, arcana/appraisal) identify an item's obvious magical properties.
- **Sending** (Passable T1, communing, 10-mile effect range) a spirit carries a message. It must be convinced (Charisma check) and may garble it.
- **Sing to the Dark** (T0/T1, communing, perform) in a town, spirits say their piece (T0) or answer one yes/no question (T1). Once per day per ten-mile area.
- **Sit With the Fire** (communing, nature, 3d10 turns) spirits tell a recent story they found interesting.
- **Temper** (Petty, communing) learn the mood of local spirits and how they feel about you.
- **Weatherwise** (Rough, communing, nature, 3d10 turns) wind spirits talk. They may worsen the weather for people they dislike.

### Enchantment (10)
- **Beast Soothe** (beguilement, nature, concentration, Wis negates) reduces an animal's aggression.
- **Command** (Lesser T1, compulsion, language-dependent) one word (drop, halt, kneel, flee), one round.
- **Courier** (Minor T1, beguilement, nature) a small animal carries a message or object up to 10 miles. May be delayed or eaten.
- **Hallucination** (Faint, illusion, concentration) the target hears any sound you imagine, built from its own knowledge.
- **Harness** (Fleeting, beguilement, reaction) calms 1 domesticated tier 0 animal per success.
- **Mockery** (Petty, beguilement, perform) 1 emotional damage per two successes, Wis half. (Chat decision: 2 per Critical Success, flustered unless it saves, damage ignores the save. Not yet applied.)
- **Presence** (Petty, beguilement) creatures that fail find their attention drawn to you. No persuasion.
- **Sway** (beguilement, perform) shift one mood step along a pair (happy/sad, angry/calm, afraid/bold, trusting/wary, curious/bored). The target notices nothing.
- **Thief of Small Hours** (T1, beguilement, restricted) take memory. Catalog says rank hours, permanent. Chat decision: rank minutes, duration rank days.
- **Whisper Mind** (beguilement) speak a sentence into a target's mind and hear its reply.

### Pneumancy (10)
- **Animate** (Crude, spirit_binding, perform, 1d10 turns) bind a passing spirit into an object. It acts as it likes and won't obey. It leaves when the spell ends.
- **Brand** (Crude, necromancy, restricted) burn a mark into a helpless creature's soul. It takes minor damage equal to mana spent whenever it spends mana. Removal belongs in the removing spell, not here.
- **Hand** (Petty, severance, concentration, tenuous) your soul extends into the ethereal as a ghostly arm. Strength and Dexterity are half your ranks.
- **Release the Soul** (T1, spirit_binding, 1 hour) release a dead tier 0 creature's soul. The corpse can't be raised, bound or made undead.
- **Settle the Spirit** (physic, healing) reduce fear, despair or confusion one step. (Those tracks are undefined.)
- **Severance** (Meagre, severance, concentration) your soul leaves your body to any point in range. Your body is helpless.
- **Soul Searing** (Faint, necromancy, Wis half, saturation 3) 2 minor damage. Doubled and no save if already saturated with mana.
- **Soulcatch** (T1, spirit_binding, restricted) the next tier 0 creature to die in the circle has its soul trapped in the stone. Circle and stone are undefined.
- **Stir the Corpse** (necromancy, restricted, 1 min) bind a day-dead creature's soul to its corpse. It obeys but forgets its skills. 1 permanent damage per round (the original said per day).
- **Vital Thread** (physic, nature/healing, 1-mile effect range) tie your soul to a willing target. Know its condition and rough direction.

### Convergence (10)
- **Aegis** (Meagre T0 / Minor T1, creation, perform) an incorporeal shield beside the target. You spend dice as a reaction to block. T0 is a bonus action that ends after blocking once. T1 is a main action lasting rank rounds. Shield and Aegis were merged into this.
- **Armament** (Rough, creation, bonus) conjure a simple weapon, 10 rounds of ammunition or 10 light throwing weapons.
- **Blink Step** (passage, perform) teleport to a space within 10 ft you can see, 2 turns.
- **Cache** (Modest T1, passage) place an object in a picture or mirror, rank hours.
- **Coalesce Beast** (summoning, nature, 1d10 turns) condense ambient magic into a small beast you can't control. It attacks randomly and collapses to residue.
- **Draw the Draught** (creation, healing/nature) pull clean water into a vessel or mouth, one person-day.
- **Panoply** (Crude, creation, bonus) conjure light armour.
- **Pit** (Minor T1, passage, Dex negates) a 5-foot-deep pit opens in a 5-foot square.
- **Vessel** (summoning, restricted, 1d10 turns) bind a passing spirit into a helpless creature's body. The spirit moves it while the target watches, unable to act.
- **Webs** (Lesser T1, creation, Dex negates) strands entangle the target.

### Transmutation (19)
- **Beastly Appendage** (shapecraft, nature) grow claws, talons, hooves or horns.
- **Deadfall** (Faint, workings, nature, 1 min) a branch or bank falls on the first creature to enter a 5-foot square. 1 damage per success. Dex negates.
- **Flurry** (Faint, humours) the target makes a single attack using a third of the dice you spent.
- **Graft Seed** (T1, shapecraft, restricted, rank days) plant an object in a helpless creature's flesh. You know its direction and rough distance.
- **Gravity** (Faint, workings, reaction) creatures descending through a 10-foot square take half falling damage.
- **Heal Petty Wounds** (physic, healing/nature, concentration, saturation 3) restore 2 minor damage and reduce bleeding by 1 per success.
- **Mend** (workings, craft, 5 min) minor repairs as if you had a crafting table. -2 Circumstance on the craft check.
- **Miasma** (Faint, humours, Con negates) minor strength poison, potency 5 plus 1 per success. (Chat decision: poison is Constitution, not Strength.)
- **Quickening** (Meagre, humours) +5 Morale to speed.
- **Shift Feature** (shapecraft, perform/arcana) alter one cosmetic feature.
- **Slick** (Faint T0 / Lesser T1, workings) T0 is a -2 Circumstance penalty on all checks while the target stays in its square. T1 knocks it prone, 1 falling damage per Critical Success.
- **Slipstep** (Faint T0 / Minor T1, humours) T0 is a reaction giving a third of your dice to a martial reaction check. T1 is a main action giving a flat +2 dice for one round.
- **Snare** (Trivial, workings, nature) grass and roots entangle for one round. Needs ground cover.
- **Surge** (Faint, humours, reaction) the target's attack gains a third of your spent dice.
- **Telekinesis** (Trivial, workings, tenuous) lift 1 lb per rank, 1 ft per rank per round.
- **Thorns** (Crude, shapecraft, nature) thorns push through the skin. Natural melee attackers take 1 piercing damage.
- **Trick** (Petty, workings) one small harmless alteration.
- **Venom** (Crude T0 / Coarse T1, humours) coat a weapon in minor strength poison. T0 is spent on the first hit, T1 lasts rank minutes.
- **Wings** (Fleeting, shapecraft) +5 Racial bonus to Acrobatics when jumping, half falling damage.

---

## 8. Restricted magic and permanent damage

**Restricted is atrocity, not inconvenience:** bone sigils that enslave, scarring or destroying souls, undead creation, consuming a soul to heal slightly better than normal. These can be combat spells. Casting one is simply an obviously evil act. The skill is `restricted` ("outlawed by the local authorities of every civilization except the most evil") and is the only skill listed on these spells.

**Permanent damage**
- A damage type beyond major. It can only be healed through magic, healing spells have a high failure chance against it, and **only spells specifically targeting it can heal it**. Undead cannot heal it. It is soul damage, so only Pneumancy treats it.
- It deliberately has **no threshold or scale yet.** "Until its soul is completely destroyed" in Stir the Corpse has nothing to measure against.
- Claude proposed (not decided): Heal's major-damage-style key set to 0 at every tier for permanent damage; either a raised TN or per-point successes with a fumble inflicting an extra point; and toxicity around 50 per point (minimum 25).

**Your five original Restricted spells**
- **Stir the Corpse** (T0), **Raise the Fallen** (T1: dead no longer than a week, remembers one skill of your choice, takes 1 permanent damage per day it doesn't consume same-species flesh), **Bone Sigil** (T0: an hour of work carving a sigil into the bone of a restrained, unconscious or dead creature. It is permanent, not removed by healing, and does nothing alone. Each sigil powers one effect), **Soulcatch** (T0 circle with a gemstone), and an unnamed T1 soul binder (maintained 1 minute, transfers the soul to a held gemstone if the creature dies).
- In the live catalog, Soulcatch is a T1 circle spell. The unnamed binder and Raise the Fallen are not in the catalog.

**Other Restricted spells**
- Written by you in the old thread: **Score the Soul** (1 permanent damage), **Flense** (50% to lose a skill rank, 50% to lose a piece of knowledge), **Thief of Small Hours**, Nail the Tongue, Wrongshape.
- Live: Brand, Unquenched, Graft Seed, Vessel, Feed the Watcher, Stir the Corpse, Thief of Small Hours.
- Others from the old thread: Draw the Marrow-Light, Bind by the Bone (needs 3 sigils), Kindle the Fading, Excise, Seal the Witness, Puppet the Wound, Quicken the Rot, Strip the Flesh.

**Brand history:** you asked to drop the line "Only Tier 1 magic or better removes the brand," then wanted damage equal to the mana spent. Claude flagged it as the strongest lasting effect, then reconsidered because minor damage heals fastest. You asked for a Tier 1 removal spell to be written eventually.

---

## 9. Conditions and tracks

Built on reroll mechanics from the class-expansion thread (decisions recorded in the handoff):

| Track | Step 1 (T0) | Step 2 (T1) | Step 3 (T2) |
|---|---|---|---|
| **Sight** | Dazzled: +1 Disadvantage | Blurred: Edge Disadvantage (rerolls Critical Successes) | Blinded: Full Disadvantage (rerolls all successes) |
| **Head** | Rattled: attacks against it get +1 Circumstance | Reeling: +2 and Edge Advantage | Senseless: +2, Full Advantage, no actions |

- Rule: a **damage rider lasts 1 round**. A spell whose whole purpose is the condition lasts **rank rounds**. This keeps Dazzle from being a worse Hurl.
- Claude also suggested hearing (muffled, deafened) and vigour (winded, fatigued, exhausted) tracks.
- The fear, despair and confusion tracks referenced by Settle the Spirit are **not defined**. Claude thought flustered should be the first step of despair.
- Spells written for these tracks (not in the catalog): Dazzle, Hurl (2 damage per Critical Success, drop one held thing unless it saves), Faint Thunderclap (bards: sonic, rattled), Clear the Head (reduce dazzled or rattled one step, healing/nature).
- Suggested future idea: a spell that *exploits* a condition (a strike that only works on a rattled target) as the natural link between a Tier 0 and a Tier 1 spell.

---

## 10. Spirits

**Rules** (conventions file)
- Spirits wander and have kinds: elemental, animal, humanoid. Town spirits are described by what they were in life.
- They attend on their own schedule, which is why spells that call them have random casting times.
- They are never waiting for a caster's command or compelled to talk. They may answer questions or only talk about what is on their mind. Knowledge is limited. They are not always honest.
- Summoned creatures are condensed ambient magic animated by a spirit. They dissolve into residue and never need concentration.
- Old-thread rulings: spirits are location-bound, vague, slow to arrive and dwindling. They can be dead animals, more aware than in life but below human intelligence. One or two are usually around, but a dying creature isn't expected to leave one. **What makes a soul stay is undecided on purpose.** Augury feats should improve spirit disposition toward the caster (never written).
- Attendance rule (old thread): net successes decide who attends. 0 means nothing, 1 means one vague spirit, 2 means one spirit that can be pressed once more, 3+ means several that may disagree.
- Session-summary additions: spirits have their own **tiers and memories**. Low-tier spirits are vague, slow and place-bound, and higher tiers are less so. **A spell never sets a spirit's memory.**
- Nudges "read as interference by a spirit."

**Spirit tables** (`spirit-tables.md`): see the file. A d10 Interests table (10 entries, from "Someone who came and went" to "Something it could not understand"), Town and Wilderness routers pointing to Humanoid, Nature, Wild Animal and City Animal tables, plus Human, Wild and Druid Agenda tables that are **empty**. Earlier versions had a "campfire you built" entry (rejected: "your campfire" can't know anything useful), then fixed fire/water/wind/stone/tree/wolf lists.

**How Sit With the Fire evolved** (you rejected each draft as too long or off-concept until your own text)
1. "Rouse the Sleeper": one spirit answers one question about what is nearby. Rejected as not useful and as a Draw the Watcher duplicate.
2. A heat detector from a fire spirit. Rejected: spirits aren't necessarily fire spirits.
3. "Speak to What Lingers." You kept the name *Sit With the Fire* since it requires a fire.
4. A vigil of 3d10 minutes, roll at the start, result hidden until the end. Rejected as too long.
5. One spirit per success, random but friendly toward each other.
6. **Your version (approved):** vigil 3d10 minutes, roll a spell check for the number of spirits enticed, each relates a recent story it found interesting, they answer questions only about their story, only once per week in the same ten-mile area. The catalog entry dropped the lockout and uses `3d10 turns`.

**Other spirit spells and what you said**
- Sing to the Dark: restricted to towns. Each spirit's answer is heard only by you. Reviewed as Commune-strength at T1, with the suggested fix of limiting questions to what the spirit witnessed. You replied it is far weaker than Commune because spirits have very limited knowledge.
- Feed the Watcher: came from your idea ("sacrifice a living creature to a local spirit to improve its opinion"). The first draft was two steps if sapient and permanent, with the spirit telling its kin. You wrote the shorter version.
- You asked for four communing spells that do something other than answer questions. Claude's list: ask for labour, ask for passage, introduce yourself, negotiate a bargain, ask about another spirit, call one away.
- Offer a Trifle (trade a private secret for an answer) was rejected.
- Old-thread spells not in the catalog: Draw the Watcher, Keep the Fire, Ask the Fallen, Follow the Fallen, Ask the Ground, Petition the Land, Whisper of the Hour, See the Watching, Loan the Eyes, Open the House. Texts for the first six are in `spirit_spells_compendium.md`.
- Ears of the City is in the backlog only ("overlaps Sing to the Dark"). The session summary gives a newer proposal (section 12).

**Manitou chat (2026-12-01, nothing saved to the project)**
- Remnant-persona mechanics in other games (Claude searched): Wraith's Shadow (a second sheet, Angst track, Thorns, Catharsis), Deadlands Harrowed (Dominion −4 to +4, an opposed contest against the manitou), Vampire V5 (Touchstones and Convictions), Mummy: The Curse (Memory trait starts low), D&D 5e Reborn (a d6 on a check from a past life). Unverified: Geist, Dark Souls hollowing, All Flesh Must Be Consumed intelligence tiers.
- Five ways to define what remains: anchors, values, a resource track, a rival voice, fragmentary skill access. Design questions: does the remnant want something, who controls it, what does using it cost, can it be lost for good, what graduated tiers exist.
- *Manitou* in Deadlands is a fear-feeding predatory spirit. The real Algonquian concept is inherent power in the world, honoured by perceived capacity and not good or evil. Claude advised using your own vocabulary instead of the word.
- Fit to your game: put it in the **spirit layer**, not shadow monsters. Add reciprocity to the empty Wild and Druid agenda tables (standing, offering, debt, boundary). Use **tier as a spirit's weight** (you asked, "Wouldn't weight just be the spirit's tier?" and Claude agreed). Tier could govern who attends at a given Augury result, how pressable and honest a spirit is, what a pact can offer, and a cap on summons it animates.
- Non-Restricted spirit binding could be a **consensual pact with a term** where the spirit keeps its will and can end it, which preserves the line between binding and enslavement.
- Shadow monsters and characters reduced to shadow creatures: keep separate. A character could become a shadow when permanent (soul) damage hits a threshold, but that forces an answer to "what makes a soul stay."
- Child spirit gaining power with age: the traditions Claude found don't say that. Treat it as your own extension, with age necessary but not sufficient (honoured, consulted or bargained with). It conflicts with "spirits dwindle." Safest option is a per-encounter adjustment without tracking individual spirits.
- Tension to decide: your spirits are indifferent to people, while the Algonquian concept assumes relationship matters.

---

## 11. Feats, classes, NPCs, power review

**Feats** (never reviewed or implemented in the project)
- 22 drafted in the old thread: Quickened Cantrip, Reactive Casting, Cantrip Cascade, Split Concentration, Empowered Evocation, Twin Cantrip, Overchannel, Signature Spell, Blood Cost, Sympathetic Focus, Long Casting, Still Casting, Silent Casting, Layered Ward, Persistent Illusion, Wild Endurance, Ritual Caster, Reader's Instinct, Compelling Voice, Battlefield Anchor, Merciful Necromancy, Deniable Work.
- Many use scenes, Combat Pool dice or rank-as-effect and need rework. The main thread never wrote the Tier 0 support talents Claude proposed.

**Class expansion** (druid = nature, wizard = arcana, bard = perform; goal 12 to 24 Tier 0 options each)
- Claude proposed 24: Attunement, Script, Tongue, Beast Sense, Lodestone, Petty Scry, Clatter, Wisplight, Sigil, Consort, Barrow, Daze, Lull, Jeer, Latchwork, Hurl, Sweeten the Cask, Lassitude, Numb, Staunch, Antidote, Trivial Resistance, Countersong, Dazzle. This was a proposals file, not catalog.
- The backlog maps old iconic spells to current ones (Heal to Heal Petty Wounds, Charm Person to Sway, Message to Whisper Mind, Timely Inspiration to Surge/Slipstep, and so on) and lists ones held for Tier 1 or above.

**NPC-driven spells** (you asked for spells for Noble, healer, guard captain, general, spy and ruler, including spells NPCs request others to cast, and "spells that an NPC would want that a player probably wouldn't")
- Healer and spy were well served. Guard Captain, Noble, General and Ruler were thin or empty.
- Written: **Carry the Word** (General). Bandit spells **Crude Blind, Faint Deadfall, Trivial Snarl** (all live). Caravan spells **Rough Weatherwise, Fleeting Harness** (live) and **Meagre Roadsense** (detection of a road within a mile, drafted, not in the catalog).

**Power review** (framing in `spells_power_review.md`, which has no ratings table)
- Tier 0 is rated against PF1e cantrips (about 2 damage, +1 buff, 1 temp HP, trivial utility, or one action denied) and Tier 1 against 1st-level spells. Scale 1 (far too weak) to 5 (out of band).
- Four tests: **cost to use**, **effect class**, **read the mechanics, not the description**, **check the bonus type against standard equipment**.
- A rating pass inside the main thread (about 70 Tier 0 spells) ended with 62 on benchmark, 7 above (Trivial Snare, Faint Miasma, Fleeting Guard, Trivial Fetter, Beast Soothe, Slick, Crude Thorns), 1 light (Trivial Auspice), none out of band. Faint Miasma was called the worst (no cap on potency). Stir the Corpse was flagged as producing an army.
- Reliable Tier 1 review (5492fb69) of about 20 entries: Unquenched 5 (cut duration to rank rounds, then your correction to a 1-minute cast), Thief of Small Hours 4 to 5, Sing to the Dark T1 4, Venom 3 after your poison correction, Twin light 3, Breath needs a longer duration, Soulcatch unratable, Slick/Slipstep/Aegis T1 are weaker or sideways from T0.
- **Unreliable chat (1e52b7de):** Claude invented ratings and quotes, attributed them to project files and later admitted it. Surviving verified points: Slipstep T1 inverts the ratio, Aegis T1 moves from bonus to main action, Pit is only 5 ft deep, Breath lasts 1 round per success, Twin has no stated mechanics, Guard's Guidance DR collides with armour.

---

## 12. The implemented game (Claude Code session summary)

Server-side Ruby (`ruby app.rb`). The Android app needed no changes. Each rename ships a one-time data migration in `lib/data_migrations.rb`.

**Ground rules settled**
- **Every spell is a Tier 0 to 5 series.** Tier 4 is about D&D 6th to 7th level, Tier 5 about 7th to 9th.
- Each series uses a mix of tier words (`docs/common/abilities/tier_words.yaml`). A tier name may change the noun (Dimensional Painting, Bag, Pocket, Tattoo).
- Attacks cost at least 4 dice (Main Action Minimum), for weapons and spell strikes, on the DM page and in the app.
- Spontaneous casters (bards, sorcerers) pick each tier of a series individually.
- **Domains** grant every tier of each listed spell. Each should grant three spells ("choose 3 of 4 to 5" is planned, not built). A spell may belong to several domains.
- **Clerics** (agreed, not built): no free spells, choose **eight** from an options pool. Today they get Sacred Flame and Spiritual Shield and pick one of Bless / Hex / Ward / Harm.
- **Skill-granted ritual spells** (agreed, not built): +N in a skill grants that skill's tier N spell as a ritual (Healing gives Surgery, Craft gives Repair).
- **Illusions are real.** Resonance illusions create real light, sound, force, heat and cold, with no disbelieving. Enchantment illusions (Phantasm) live in the mind and allow a Wisdom save.
- **Spirits** (Augury): they have their own tiers and memories. Low tiers are vague, slow and bound to a place. A spell never sets a spirit's memory. Net successes decide who attends.
- Use "magic toxicity," never "mana saturation."

**Weapons and enchantments (v0.063)**
- A +X weapon gives +X Guidance and +X damage and rolls X extra dice with the attack. They're free, uncapped, never take the Starting Value, and never cross to the defender.
- One enchantment per weapon. A newer one replaces the older.
- **Typed weapons:** the extra dice are flavored. All bonus damage converts to the flavor type. A flavored success deals 1 typed damage (2 on a critical, or the type's critical value) and adds no physical damage. A +0 typed weapon only converts its bonus.
- **Merciful:** 2 shock per point. **Vicious:** demonic damage (new type), forced Major, and every 1 rolled on any die deals 1 minor to the wielder (only on a hit). **Glorious:** x2 damage, its extra dice roll only against higher-tier targets.
- **Divine Favor** (War) and **Glory** (Glory domain) give the wielder's weapons +N Radiant or Glorious.

**Domains**

| Domain | Spells | Status |
|---|---|---|
| War | Spiritual Weapon, Silence, Divine Favor | Done (Frenzy, Battle Cry drafted as extras) |
| Glory | Glory, Challenge, Last Stand | Done |
| Healing | Heal, Restoration, Cleanse | Done |
| Knowledge, Secrets | Dimensional Space | 1 of 3 each |
| Death | Fear, Doom, Death Knell, plus Murderous Command, Call of Kali Ma | Draft |
| Greed | Beguiling Gift, Covet, Golden Touch | Draft |
| 28 others | none | Empty |

**Spells finished (highlights)**
- **Spiritual Weapon:** Trivial +0 up to Superior +5. Casting costs 4 dice and strikes cost 4 dice up to the cap. Standard and up add free attacks each round. Superior makes one weapon per enemy. Retargeting is a Move Action. Concentration makes one roll for all weapons.
- **Spiritual Shield** (Trivial to Standard, Invocation only). **Arcane Shield:** a 1-mana reaction cutting damage by 2 / 4 / 8 / 16 / 32 / 64. **Silence:** Trivial is a concentration duel, Lesser through Superior expand to every enemy caster in sight.
- **Divine Favor and Glory:** +Tier Radiant or Glorious weapon. Self only at Trivial and Lesser. Durations from rank turns to permanent.
- **Challenge:** forces the target to attack you on a failed Wisdom save. Damage bonus 0 / 1 / 2 / 4 / 8 / 16 applies regardless of the save. Targets grow from 1 to a 10-foot square, 4, then every enemy. Advanced and Superior frenzy foes on a fumbled save.
- **Last Stand:** allies gain 1 temp HP per HP of damage taken (capped 3 / 6 / 12 / 24 / 48 / 96). Below half HP they get +X Morale. Durations: rank turns, then minutes, then hours.
- **Heal / Restoration:** Advanced and Superior reach every ally in Close range, Superior heals 1 major. Restoration uses Heal's formula on ability damage at double Heal's toxicity.
- **Cleanse:** Trivial gives +1 on affliction saves while channeled. Each tier then targets one kind: sickness (new category), poison, disease, curse. Superior cures every affliction with no roll.
- **Surgery:** Trivial is a 5-foot bleed-treatment table. Lesser to Advanced converts all major damage to moderate at 4x / 3x / 2x / 1x. Superior cures everything with no injury at 5 toxicity per point.
- **Healing Word:** reaction preventing 1 / 1 / 2 / 2 / 4 / 5 damage per success, capped 4 / 8 / 16 up to Standard. No toxicity. **Ward:** Advanced and Superior reach allies, Superior adds +5 Morale damage reduction. **Resistance:** +1 / +1 / +2 / +3 / +4 / +5 to all saves, plus damage reduction against chosen types from Lesser up.
- **Mockery** (replaces Vicious Mockery and Biting Words): emotional damage. Lesser adds concentration, Standard retargets, Improved is a movable 30-foot radius, Advanced hits every foe and a fumble stuns, Superior costs a turn on a failed save and three on a fumble and isn't language-dependent.
- **Charm** (replaces Friends, Charm Person, Suggestion): up to Improved the target realizes afterward. Improved dominates with a daily save, Advanced has no daily save against tier 3 or lower, Superior is a permanent curse on tier 4 or lower. Each can hit a 30-foot radius at the tier below. -2 Circumstance in combat or against hostile creatures.
- **Command** is a series (Standard lasts 2 turns). **Murderous Command** stays separate and isn't language-dependent.
- **Illusion** (replaces Create Illusion): real sound and light, then force (Strength 16 / 24 / 32), heat and cold. Emotional damage from True. Attacks use Spiritual Weapon's damage formula. Legendary illusions have Int/Wis/Cha 4.
- **Phantasm** (replaces Auditory Hallucination): built from the target's own knowledge. Wisdom save, Con save halves damage. Dire panics until two saves in a row, Legendary knocks out until four.
- **Dimensional Space:** Faint and Lesser Dimensional Painting, Standard Dimensional Bag (absorbed Vacuous Vessel, hides contents behind a Wisdom save), Greater Dimensional Pocket, Dire and Legendary Dimensional Tattoo. Permanent from Standard, 1 / 2 / 3 spaces at a time.
- **Dread Drums** (draft): percussion fear plus combat dice loss.
- **Drafts** (`status: draft`): Bless (nudges), Hex (curse, effect is a placeholder), Harm, Frenzy, Battle Cry, Fear, Doom, Death Knell, Covet, Golden Touch, Beguiling Gift.

**Bard performance rework**
- Perform kinds: instruments are sing, string, woodwind, percussion, brass (shown "Brass/Drone"). Performances are act, comedy, dance, oratory, ventriloquism.
- Each bard performance spell needs one instrument and one performance (applied in v0.094). Heal, Light, Detect Magic, Silence, Recharge, Sift and Grasp stay open to any Perform skill.
- Pairings (strong spells starred; two per instrument and two per performance):

| Instrument | Spells (performance) |
|---|---|
| Sing | Mockery* (comedy), Lullaby/Sleep* (ventriloquism), Blur (dance) |
| String | Charm* (oratory), Dimensional Space* (act), Command (oratory) |
| Woodwind | Illusion* (act), Ears of the City* (oratory), Disguise (act) |
| Percussion | Phantasm* (ventriloquism), Grease* (comedy), Dread Drums (ventriloquism) |
| Brass/Drone | Timely Inspiration* (dance), Healing Word* (dance), Resistance (comedy) |

**Open items from that session**
1. **Ears of the City:** rework around spirits. The latest proposal grows the calling area, the highest spirit tier that heeds you and how hard you can press, but not spirit memory. Waiting on the real spirit spells (Sit With the Fire, Keep the Fire, Draw the Watcher, etc.), which you said exist only in a claude.ai project.
2. Bard series still to finish: Lullaby/Sleep (new), Timely Inspiration, Grease, Blur, Disguise. Approve Dread Drums.
3. Cleric eight-pick pool not defined. 4. Domain "choose 3 of 4 to 5" not built. 5. Skill-granted ritual spells: +N rule, Repair ladder (parked), ritual cost.
6. Sacred Flame: rename and tiers 0 to 5 (single target, splash, 10-foot / 30-foot radius, all enemies in sight, save-or-die).
7. Review Bless / Hex / Harm / War extras / Death / Greed drafts.
8. Spell limits: Ash, Lira and Lysander are over their limits. Cottonballs has a Tier 1 slot unused.
9. Undefined abilities: `casting_feat`, `mage_hand_legerdemain`.
10. Engine: many new effects are DM-adjudicated (free attacks, fumble conditions, frenzied, cures). Retargeting still costs a Main Action in the engine.
11. Existing bards must match the new spell pairs (check Ash, Cottonballs, NPCs).
12. Repos `crimson-steel-rules` and `crimson-steel-online` were cloned for searching only. Nothing changed.

---

## 13. Old material (reference only)

**Old thread (149 entries: 76 T0, 71 T1, 2 T2 references)** by school (skills in brackets: N Nature, A Arcana, H Healing, P Perform, R Restricted). Each T1 upgrades the T0 at the same position.
- **Resonance** T0: Trivial Ward, Flicker Image, Phantom Sound, Spark, Wickfire, Ripple Shroud, Threshold Chime, Muffle, Frost Nip, Splinterseed, Biting Motes, Shift the Air, Carry the Arrow, Disrupt (no text). T1: Lesser Ward, Create Illusionary Image, Ventriloquist's Echo, Arc Lash, Beaconfire, Veil of Ripples, Ward the Chamber, Curtain of Silence, Rime Grasp, Thornburst, Swarmcloud, Turn the Sky, Ride the Gale, Unbind (no text). Approved with no text: Bind the Working, Steadfast Sigil.
- **Augury** T0: Draw the Watcher, Ask the Fallen, Ask the Ground, Faint Trailsense, Whisper of the Hour, See the Watching, Sense Aura, Read the Weave, Offer a Trifle [R], Loan the Eyes [R]. T1: Keep the Fire, Follow the Fallen, Petition the Land, Trailsense, Weather the Season, Weigh the Watcher, Read Aura, Unpick the Weave, Give the Name [R], Open the House [R].
- **Enchantment** T0: Calm, Distract, Friendly Face, Whisper Mind, Lull, Read Mood, Mark of Familiarity, Beast Soothe, Common Tongue of Beasts, Wolf's Look, Thief of Small Hours [R], Nail the Tongue [R], Turn the Hand [R]. T1: Serenity, Blindside, Mindspeech, Slumber, False Kinship, Beast Bond, Parley, Drive Off, Excise, Seal the Witness, Puppet the Wound.
- **Pneumancy** T0: Heal Petty Wounds, Staunch, Ease Passing, Poultice, Draw the Venom, Read the Body, Vital Thread, Soulspark, Score the Soul, Stir the Corpse, Bone Sigil, Draw the Marrow-Light, Soulcatch. T1: Heal Lesser Wounds, Seal the Wound, Shepherd, Field Dressing, Purge the Blood, Name the Affliction, Spirit Sight, Flense, Raise the Fallen, Bind by the Bone, Kindle the Fading, Soulcatch. T2: Call of Kali Ma.
- **Convergence** T0: Lesser Shield, Blink Step, Summon Mote, Pull, Fetch the Familiar, Anchor, Threadwalk Sight, Pocket, Displace, Step Through the Thicket. T1: Bulwark Shield, Step Between, Summon Servitor, Reaching Hand, Call Companion, Fix Point, Scout the Threshold, Doubled Image, Green Road. Approved with no text: Borrow the Weave.
- **Transmutation** T0: Mend, Toughen, Shift Feature, Sharpen, Kindle Clay, Lighten, Sure Footing, Petty Beast Form, Sapwood, Blood Scent, Quicken the Seed, Bark and Bracken, Bitterleaf, Clean Draught, Graft Seed, Quicken the Rot. T1: Restore, Ironskin, Keen Edge, Shape Stone, Buoy, Spider Step, Lesser Beast Form, Heartwood Lock, Run it Down, Snare of Roots, Wear the Wood, Venomtouch, Wellspring, Wrongshape, Strip the Flesh.
- **Not migrated (47):** Universal school (Idle Hand, Unseen Hands, Minor and Greater Working, Centering Breath, Second Wind). Failed the Restricted test (25): Forger's Glamour, Counterfeit Seal, Sting of Doubt, Seed of Doubt, Petty Compulsion, Command, Charm, Read Surface Thoughts, Grave Chill, Grave Grasp, Blood Thread, Bind Scrap Spirit, Bind Lesser Spirit, Rift Whisper, Rift Bargain, Shrouded Cache, Warp Lock, Unmake Lock, Rot Touch, Wither, Borrowed Features, Deadspeak Fragment, Borrowed Eyes, Speak with the Recently Dead, Farsight. Pre-spirit Augury holdovers: Read the Thread, Weigh the Word, Fool's Omen, Portent, Ear to the Stone, Stonelistening, Trace Warmth, Object Reading. Superseded: Kindred Sense, Diagnose, Purge, Cleanse. Wrong school: Whisper to the Departed, Wear the Mourner's Voice. Dropped with no ruling: Steady Heart, Iron Heart. Also rejected: the Stain, Wring the Vessel, Ground Surge.
- Caution: that thread's own `spells.yaml` used a guessed schema (name, school, tier, casting_skills, upgrade_of, description), not the project schema. Several old spells reuse names the live catalog already uses with different text (Ward, Light, Spark, Blind, Command, Mockery, Soulcatch). A few supporting ones: Grave Grasp was cut, which left Call of Kali Ma with no Tier 1 rung.

**Backlog ladders** (`spells_backlog.yaml`, 60 entries, nothing in the game): Heal (T0 to T5: minor 2/4/8/16/32/64, moderate 0/2/4/8/16/32, major 0/0/0/1/2/4), Ward (temp HP 3/5/8/12/16/20), Light (radius 20 to 80), Detect Magic (six names), Resistance, Magic Vestments, Recharge (mana 2 to 64), Shield and Shield of Faith, Spiritual Weapon/Hammer, Silence, Hold Person, Suggestion, Charm Person, Standard Surgery, Hideous Laughter, Illusion of Calm, Speak with Plants, Entangle, Web, Create Pit, Grease, Darkness, Darkvision, Blindspot, Blur, Magic Weapon, Scry (T0 to T3, range 50 to 1000 per rank), Detect Traps, Trailsense (Faint/Keen/Greater), Cause Fear, Doom, Murderous Command, Death Knell, Call of Kali Ma, Beguiling Gift, Spark Shower, Ears of the City, Timely Inspiration, Benign Transposition, Obscuring Mist, Expeditious Retreat and Excavation, Sacred Flame, Divine Favor. The backlog uses older mechanics (channel and reservoir, `effect_hash`, condition-name saves). Already removed as rebuilt: Elemental Dart, Vicious Mockery, Message, Silent Portal, Mage Hand, Repair.

---

## 14. Conflicts, drift and open questions

**Chat decisions not yet in `spells.yaml`**

| Item | Decided | File says |
|---|---|---|
| Errand | Remove "will not ask again for a season" | Still present |
| Unquenched | 10 turns (1 minute) cast | `main` |
| Thief of Small Hours | rank minutes of memory, rank days duration | rank hours, `permanent` |
| Miasma, Venom | Constitution, not Strength | "strength poison" |
| Breath | Longer duration (about rank minutes) | 1 round per success |
| Mockery | 2 emotional per crit, flustered, damage ignores save | 1 per two successes, Wis half |
| Hurl, Latchwork, Dazzle, Thunderclap, Clear the Head, condition tracks | Agreed | Not in catalog |
| `abilities_config.yaml` | No invocation/evocation, no `universal` | Both still present |
| Heal Petty Wounds | Minimum saturation only when reducing | `minimum_saturation: 1` still set |
| Sit With the Fire | Vigil 3d10 minutes, once per week per ten miles | `3d10 turns`, no lockout |
| Feed the Watcher | Chat draft: two steps if sapient, permanent, told to kin | "may improve one step" |
| Stir the Corpse | Original: 1 permanent per day | Catalog: per round |

**Other inconsistencies**
- Duration units: "turns, minutes or hours" (old thread) versus "rounds, minutes, hours, never turns" (main thread) versus rounds in the catalog.
- The project docs say Tier 0 to 1 are catalogued with Tier 2 only as references, while the implemented game is a full Tier 0 to 5 series. The doc set is a Tier 0 and 1 rebuild.
- The handoff's open item "Pneumancy has no non-Restricted spirit binding" is stale: **Animate** (Crude T0, Perform) is exactly that.
- Heal's "Healing skill only for spells that actually heal" versus your later ruling that Ward counts.
- "Mana saturation" in the catalog vocabulary versus the session rule "magic toxicity."

**Open design questions**
1. Permanent damage threshold and scale. What counts as a soul being destroyed?
2. Nothing spends a filled Soulcatch gemstone. "The circle" and "the stone" are undefined (Soulcatch, Break the Coalescence).
3. What makes a soul stay (deliberately undecided).
4. Fear, despair and confusion tracks are undefined.
5. Spirit tiers and memory are not written into any project doc. Agenda tables are empty.
6. No spirit spells above Tier 1. The disposition scale ("one step") has no definition I could find. I did not read `abilities_glossary.md` or the schema doc for one.
7. Orphaned upgrades: Shift Feature, Friendly Face, Read Mood, Pocket, Vital Thread.
8. Charm and Command may return as ordinary Enchantment (Command did, as Lesser Command).
9. Transmutation carries about 8 of Nature's roughly 21 pairs. Easiest trims: Sure Footing/Spider Step, Clean Draught/Wellspring.
10. Skill coverage needs re-tallying (each skill wants at least 4 spells per tier).
11. Tier 1 versions of Slick, Slipstep and Aegis are weaker than or sideways from Tier 0. Lesser Slipstep's fate is undecided.
12. Clarifications needed: Cache, Release the Soul, Courier, Errand.
13. Tier 0 feats and talents were never written.
14. Noble, Guard Captain, Ruler NPC spells were never completed.

**Process lessons recorded in the project**
- Chat 1e52b7de invented a ratings table, quotes and a spell name (Meagre Shield) and attributed them to project files. Verify claims against the files.
- A previous thread produced `spells.yaml` with a made-up schema. A previous reply claimed a "Reading the Result" section existed in the spirit tables. It doesn't.

---

## 15. Source inventory

**Project docs** (8): `spells.yaml` (84 entries, 2026-09-15), `spells_conventions.md`, `abilities_config.yaml`, `abilities_glossary.md`, `spirit-tables.md`, `spells_power_review.md`, `spells_backlog.yaml`, `claude/spells_redo_handoff.md` (2026-11-30). Referenced but not present: `abilities_design.md`, `abilities_tests.md`, `dice_resolution_config.yaml`, the Conditions and Combat glossaries.

**Conversations in the project**
1. "Tier 0 restricted magic spell design" (104fa9d1), main redo thread, last updated 2026-09-15.
2. "Expanding tier 0 spell options by class" (14929f3e), 2026-09-15.
3. "Tier 1 spell balance across D&D systems" (5492fb69), reliable, 2026-09-15.
4. "Tier 1 spell balance across D&D systems" (1e52b7de), duplicate, unreliable, 2026-09-15.
5. "(old) Tabletop game spell system design" (26b4e6bc), 2026-11-30.
6. "Tabletop spell system summary" (789b0084), 2026-11-30.
7. "Tabletop undead mechanics and manitou" (a328fbfa), 2026-12-01.

**Other:** `spells_session_summary.md` (Claude Code session, branch `claude/wizardly-ride-tbxz4c`, build `v0.095.apk` from `4435a83`). Companion files from this conversation: `spirit_spells_compendium.md` (everything on spirit spells including discarded drafts) and `crimson_steel_project.zip` (the 8 docs).
