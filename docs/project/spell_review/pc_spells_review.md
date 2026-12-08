# PC Spells Review

Do the PCs' spells work as their text says, and does the text make sense? Started 2026-12-07 on `claude/nice-tesla-ln9n7a`. Catalog: `docs/common/abilities/spells.yaml`.

The characters are read from the campaign data committed on `claude/wizardly-allen-y2tj56` (2026-12-03), loaded into a scratch folder. Nothing is copied into `data/`, which stays empty here. Lysander's names are updated when the data is merged to `PRODUCTION`.

| PC | Class | Spells |
|---|---|---|
| Stumpy | Cleric 4, Tier 2, Karthak (Healing, War), Invocation 6 ranks | Sacred Flame, Spiritual Shield, Spiritual Weapon, Silence, Divine Favor, Healing Word, Ward, Heal at Tiers 0–2; ritual book *Adept Healing Manual* |
| Lysander | Arcane Trickster 4, Tier 2, Arcana 6 ranks, 13 / 13 points | Fire Dart (race), Message, Silent Portal (Muffle 0), Faint Illusion, Mage Hand, Giggles, Hideous Laughter, Calm Draw, Illusion of Calm, Faint Phantasm, Lesser Phantasm |
| Cottonballs | Bard 4, Tier 2, Sing and Percussion 6 ranks, 12 / 12 points | Petty Mockery, Biting Words, Lesser Illusion, Lesser Dimensional Painting, Modest Hearsay, Detect Magic, Timely Inspiration |
| Olga | Barbarian | none |

Every name resolves to a catalog version. Both point budgets add up. Each issue below gives the text, what the engine does (file:line), and a suggested fix. **❓** marks a choice that is yours to make.

## 1. Problems that affect several spells

| # | Problem | Who | Suggested fix |
|---|---|---|---|
| A | **"rank" has two meanings.** The glossary says the casting skill's ranks. Conditions, buffs, temporary hit points and channel expiry use the caster's level instead (`lib/encounter/state.rb:1209-1211`, `:2835-2843`). Zones, area sizes and target counts use ranks (`lib/routes/encounter_cast_resolution.rb:327,335`, `encounter_cast_ui.rb:342-351`). So Lesser Phantasm takes 6 targets for 4 turns, and Silence's area outlasts its `silenced`. | all | ❓ Ranks, as the glossary says: bind `rank` to the casting skill's ranks in both `state.rb` places. Update `spec/spiritual_weapon_timed_spec.rb:57`. |
| B | **Durations in minutes or hours never end** for buffs, temporary hit points, conditions and granted blocks (`state.rb:2685-2697` returns nil). Zones already convert minutes to rounds (`encounter_cast_resolution.rb:367`). | Stumpy (Divine Favor, Ward, Spiritual Shield) | Use the Zone conversion in `duration_turns` / `modifier_ends_on_round`. |
| C | **A channel can't be kept up after the cast.** The Active Spells button lists only auto, reservoir and aimed entries (`encounter_attack_ui.rb:16-20`), and no route channels a spell (`State#channel` is called only for talents, `state.rb:3074`). `fire` and `maintain` channels lapse at the caster's next end of turn. | Heal, Faint Illusion, Lesser Illusion, Mage Hand, Lesser Phantasm | List `fire` and `maintain` entries, and add a **Channel** action (Main Action, dice) on the DM page and the phone. |
| D | **Ending a spell leaves its effects behind.** `end_active_spell` clears only the caster's own effects (`lib/routes/encounter.rb:1326-1342`). Targets keep their conditions and the Zone stays. | Phantasm, Illusion | When a Concentration ends, remove every effect and Zone with that cast's source. |
| E | **Damage never breaks a timed channel** (`state.rb:2372-2374` skips it unless auto). Spiritual Weapon is the exception and does break. | Phantasm, Illusion | ❓ Should "Concentrate:" spells break on damage? If yes, drop the skip. |
| F | **`silenced` does nothing.** Nothing reads `cannot_cast_verbal` / `cannot_speak`. The condition also has no description. | Silence | Hide or refuse spells for a silenced caster in `castable_descriptor` / `resolve_cast`. Add a description to `conditions_effect_names.yaml:226`. |
| G | **A bard always casts with their first Perform skill** (`encounter_cast_ui.rb:817-846`). The spell's own `skills:` list is never read, and the spell pool admits any Perform spell (`spell_points.rb` `in_pool?`). Cottonballs (Sing) has none of the skills that Illusion (woodwind, act), Dimensional Space (string, act) or Hearsay (woodwind, oratory) list. | Cottonballs | ❓ (a) Any trained Perform skill casts any bard spell: say so in Bardic Spellcasting and drop the instrument lists. (b) Enforce the lists: cast with a listed skill the caster has, and admit to the pool only spells the bard can cast. Cottonballs would then need other spells or skills. (c) Add Sing to those three spells. |
| H | **The performance rules aren't checked.** Bardic Spellcasting says a cast outside a performance takes twice as long. No cast code looks for one. | Cottonballs | ❓ Leave it to the DM, or double the activation time when no performance is running. |
| I | **"combat save" is named in the text** of Sacred and Fire Dart, Bolt and Burst. The style is to name no save in a description. | Stumpy, Lysander | Dart: "Fires a dart of radiant energy at a creature." Burst: "Radiant energy bursts on a creature, which takes at least half damage, and on every creature within 5 feet." Fire the same. |
| J | **Range is never checked.** The DM judges it. | all | Leave as is (noted only). |

**Outcomes (2026-12-07):** A, B, C, D fixed. C: the Reservoir is gone for spells; a held `fire` or `maintain` spell offers a **Channel** button on the DM page and the phone. G: a bard picks which trained Perform skill to cast with. F: `silenced` now has a description, so it shows; refusing the cast is a TODO. E and H are TODOs in [open_items.md](../open_items.md). I: a Combat Save is a chance to dodge. J: left as is.

**Outcomes (2026-12-08):** B: a timed buff or Condition now ends out of combat too, as the clock passes it ([conditions_design.md](../../common/conditions/conditions_design.md) → *Pass Time*). C: a cast is never a channel. Each cast of a `fire` or `maintain` spell is held on its own and has its own channel beside the spell, on the DM page and the phone; casting the spell again casts it ([encounter_design.md](../../common/encounter/encounter_design.md) → *Channel a held Spell*). A Potion's or a Scroll's cast is held the same way, and is cast with the Skill its user is best at; a Potion's rank is at least its Tier + 1 ([equipment_design.md](../../common/equipment/equipment_design.md) → *Item Forms*).

**Outcomes (2026-12-08, second round):** G: a class casts with its own skill ([creatures_design.md](../../common/creatures/creatures_design.md) → *Casting Skill*) — Sorcerers with Evocation, Wizards and Arcane Tricksters with Arcana; a Bard's pick now reaches the server, and the Perform skill they are best at comes first. A Spiritual Weapon's strike is a melee attack and can be parried. Trivial Resistance gives +1 for `rank turns`. Grace gives its Guidance bonus; Vigor, Wit, Insight and Presence were brought in from ride as approved there, with theirs.

## 2. Stumpy

### Sacred Flame
- **Sacred Dart (T0), Sacred Bolt (T1):** the engine works (attack roll, Quarter / Half Mod, Tier 0 = 0.5). The text has the wording issue in 1-I. Bolt still has no rider of its own; handoff §4.2 is still open.
- **Sacred Burst (T2):** the engine matches the ladder (target takes at least half, neighbours save for half, allies are caught too). Only the wording issue in 1-I.

### Spiritual Shield
- **Trivial (T0):** the text says Self, but `target: "1"` lets it be cast on anyone, and Retarget can move it. **Fix:** `target: self`.
- **All tiers:** "rank minutes" never ends; the granted block lasts until combat ends (`state.rb:1983`, 1-B). Otherwise it works: a block from the Combat Pool, shield bonus, and the free light block at T2.

### Spiritual Weapon
- **T0–T1:** the first strike locks the target, and changing it is a Retarget: a Main Action **plus 4 Combat Pool dice** (`encounter_attack_ui.rb:85-104`). The text says neither. This is open question 11. **Fix ❓:** (a) say "It changes targets as a Main Action and 4 Combat Pool dice", or (b) don't lock at T0–T1, since every strike already costs a Main Action.
- **T2:** "changes targets as a Main Action" is charged, plus 4 dice that the text doesn't mention. **Fix:** add the dice to the text, or set the Retarget cost to 0 for this spell.
- **All tiers, Parry is offered then refused.** The builder offers Parry (`encounter_attack_ui.rb:275`), then `enrich_attack_payload!` makes the strike ranged (`:632`), and Parry fails ("not eligible against a ranged attack"). **Fix:** make the strike `melee`.
- **All tiers, "+N weapon":** a +N weapon here gets +N Guidance and damage, but not the +N extra dice a real weapon gets. ❓ Intended?
- **All tiers:** a failed concentration save after damage ends the weapon, and the text doesn't say so.
- **Doc conflict:** `encounter_design.md:552` gives the base damage as `floor(stat/4) + Tier + Competency`. The code and line 539 use the One Handed formula, `floor(stat/4 − 2) + …`. **Fix:** correct line 552.

### Silence
- **All tiers, can't be centred on a creature.** The builder offers only "Place on the map". **Fix:** offer a creature or a point.
- **All tiers, who saves.** The text says only the creature it is centred on saves, and success negates the spell. The engine has every creature in the area save, a success spares only that creature, and the Zone is placed anyway. **Fix:** on a point, no save; on a creature, one save, and a success removes the Zone.
- **All tiers, the condition doesn't follow the area.** `silenced` is laid as a timed condition, twice (`on_enter` and the save, `encounter_cast_resolution.rb:150,184`). Leaving the area doesn't end it, and entering later doesn't lay it. **Fix:** being inside the Zone is what silences.
- **All tiers:** `silenced` stops nothing (1-F).
- **T0:** `concentration: true` is not a field the engine reads, and T1–T2 lack it. **Fix:** drop it, or give the spell a real `maintain` channel and say so in the text.
- **T2:** the Zone lasts 60 rounds, but the condition never ends (1-B).
- **Moving the area:** T3–T5 now say "as a Main Action". There is no way to move a Zone in the app; only a Zone anchored on a creature follows it.

### Divine Favor
- **T0–T1 do nothing.** `target: object` sends no creature, so nothing is applied. **Fix:** `target: self` (the blessing is read from the wielder, `encounter_attack_ui.rb:158`).
- **T0 vs T1 text:** T0 says "+X where X is its own bonus"; T1 adds "if higher". Make them the same.
- **T0:** "The spell ends if anyone else holds it" can't be enforced: the engine blesses every weapon the caster holds. Drop the sentence, or bless one weapon.
- **T2 gives allies nothing.** Only the caster gets the bonus; the 10-foot Zone is for show. **Fix:** apply it to allies inside the area, or make it multi-target.
- "rank minutes" never ends (1-B).

### Healing Word
- Prevention of 1 / 2 / 3 per Success, capped at 4 / 8 / 16, works.
- **Offered after weapon hits only**, not after spell damage (`encounter.rb:1399`). The text says "after damage is rolled". **Fix:** offer it after `resolve_cast` damage too.
- **Only the highest version is offered** (`encounter_attack_ui.rb:727`), so it always costs 6 mana. **Fix:** let the caster pick the version.
- **Shown on the caster's own turn as a normal cast**, where it does nothing but still spends mana and dice. **Fix:** hide `own_trigger` spells from the own-turn Cast list.
- Range and "ally" are not checked.

### Ward
- 3 / 5 / 8 temporary hit points work. T0–T1 end by level, not ranks (1-A). T2's "rank × 10 minutes" never ends (1-B). The text is fine.

### Heal
- Healing of 2, 4 + 2 and 8 + 4 matches the text. The bleed reduction at the cast works.
- **The channel can't be used** (1-C), so "reduce bleeding each turn" never happens. **Fix:** add the Channel action, or drop the channel, make the spell `instant`, and put the bleed reduction in each tier's text.
- **"rank turns"** shows as the duration of an instant heal.
- **Magic toxicity:** `saturation` and `minimum_saturation` are in the catalog but never applied. ❓ Should Heal cause toxicity?
- Channel text "by Tier + 1 per success" reads better as "by (Tier + 1) per success".

### Adept Healing Manual (ritual book)
- Surgery, Cleanse, Restoration and Diagnose resolve. `trivial_heal`, `lesser_heal` and `standard_heal` don't. The catalog names are `heal_petty_wounds`, `heal_lesser_wounds`, `heal_simple_wounds`. Already listed in [production_data_todo.md](../production_data_todo.md).

## 3. Lysander

### Fire Dart (Fire T0, racial)
- Works: Quarter Mod of Intelligence, Tier 0 = 0.5, Fire's +1 per hit, not counted in his points. Wording issue 1-I.

### Message (T0)
- **The target count isn't stated** (`target: rank`). **Fix:** "Up to rank creatures within range…".
- **The builder offers 1 target.** `multi_max` is set only for spells with a save or attack (`encounter_cast_ui.rb:350-352`). **Fix:** set it for any formula target.

### Silent Portal (Muffle T0)
- The old name is still the T0 version name, so it resolves without a rename.
- ❓ "rank turns" means little for a door outside combat. "rank minutes"?
- Wording: "One door or window within range makes no sound when opened or closed…". `skills: [arcana]` is the default and can be dropped.
- The review notes (§1.6, §9) still call it "Silent Portal, Tier 0 only".

### Faint Illusion (Illusion T0)
- Ends after one turn (1-C). The Zone and the channel end at different times (1-A), and the Zone stays after the channel ends (1-D).
- **Wrong channel mode:** `fire` with nothing to fuel. **Fix:** `mode: maintain` (as Mage Hand).
- The base text says it needs Concentration from Tier 0, but the T0 text lacks the "Concentrate:" lead that Phantasm uses. Pick one convention.

### Mage Hand (T0)
- Ends after one turn (1-C).
- **"It can be directed with a Main Action"** reads as a second Main Action on top of the `maintain` channel. **Fix:** "Each turn, directing it is the Main Action that keeps it going."
- "move speed of 5" needs a unit: "5 feet".
- Strength 1 and Dexterity 1 match the ruling. `open_items.md:19` still lists Mage Hand as to be converted.

### Giggles (Hideous Laughter T0)
- ✅ Works: `distracted` for 1 turn, which takes away one Main Action and Reactions.

### Hideous Laughter (T1)
- **The target can never escape.** The text says it may save again at the start of each turn. `target_escape_save` has no reader, and a stunned creature has no actions to spend anyway. Today the target is stunned and prone for the whole duration.
- **Fix, text:** "At the start of each of its turns it makes a save; on a success the fit ends, though that turn is still lost." **Fix, engine:** a start-of-turn save that removes this cast's conditions.
- "full round action" should be **Full Turn**.
- ❓ Prone is laid for the whole duration, so it stays prone after the fit ends. Lay prone with no timer?

### Calm Draw (Illusion of Calm T0)
- Not tracked, run by the DM. That's fine.
- "takes Sleight of Hand checks" doesn't say against what. **Fix:** "…against each observer's Perception".
- ❓ Its bonus is Circumstance; the bonus guidelines make a spell's skill bonus Guidance.
- ❓ Does it replace the normal Draw cost, or come on top of it?

### Illusion of Calm (T1)
- **"Can be used as a reaction in combat to evade attacks"**, but it is cast as a Main Action, and "evade" has no mechanic. **Fix ❓:** make it a Reaction with a defined effect, or delete the sentence.
- The Intelligence save lays nothing (DM resolves it), but the builder still asks for a casting roll. ❓ Every other illusion uses a Wisdom save; is Intelligence intended?

### Faint Phantasm (Phantasm T0)
- ✅ Works: `believes_illusion` on a failed save. "…for rank turns" repeats the duration field and can go.

### Lesser Phantasm (Phantasm T1)
- "Concentrate:" doesn't hold: no channel (1-C), targets keep the condition after it ends (1-D), and damage doesn't break it (1-E).
- 6 targets for 4 turns (1-A). Wrong channel mode: should be `maintain`. "you may change it slightly each turn" repeats the channel text.

### Talents
- **Elven Study:** now a Feat, and no code reads Feats yet: it grants nothing ([open_items.md](../open_items.md) → Feats).
- **Combat Trickery, the points text doesn't match the formula.** The formula `int / 4 + 2 × level + 2` gives 13. The text ("Quarter Intelligence plus 4, then 2 more each level") gives 9 at level 4. **Fix ❓:** text "At 3rd level you gain Quarter Intelligence plus 8 Arcane Study Points, and 2 more each level after", or formula `… − 2` if 9 was meant.
- **Mage Hand Legerdemain:** text only, no engine support. "unwilling creature's square" is missing "an". Entering a creature's square goes beyond the ruling. ❓ At T0 the hand does no fine work; does Legerdemain give it fine work? Suggested: "When you cast any Mage Hand spell, the hand can be invisible and can enter an unwilling creature's square. It can do fine work using your Dexterity and your skill ranks, with a −1 Circumstance penalty, in place of its own."

## 4. Cottonballs

### Petty Mockery (Mockery T0)
- ✅ **Done (2026-12-07):** renamed from Vicious Mockery. Damage = casting Skill's total bonus + 2 per Ace; save for half; flustered.
- **Deals damage the text doesn't mention.** It inherits the series' `damage_type: emotional`: 9 damage on a failed save, 4 on a success, plus `flustered`. ❓ **Fix:** add `damage_type: null` to T0, or say "…makes a save or takes emotional damage and is flustered; on a success it takes half."
- `flustered` (−2 Circumstance) works. "demoralizing them with stinging insults" is flavour; "One creature within range…" matches Daze and Lull.

### Biting Words (Mockery T1)
- ✅ **Done (2026-12-07):** no attack roll. Half Charisma + total bonus + Tier + Successes; save for half; flustered.
- **Never lays `flustered`.** An attack-roll spell never reads its Save (`state.rb:1179-1180`, `cast_attack_target`). The text also asks for both an attack and a save, and an insult is defended with Block or Dodge.
- **Fix ❓:** (a, data only, recommended) drop `attack_roll`: "One creature within range makes a save or takes emotional damage and is flustered; on a success it takes half." (b) keep the attack and lay `flustered` on a hit (code).
- "One attack per cast" restates the rule and can go.

### Lesser Illusion (Illusion T1)
- Works as a placed area with Concentration and no roll. But: the casting skill (1-G), 1-A, and the Zone staying after the spell ends (1-D).
- T0 says "5-foot square", T1 and up say "cube". Pick one.

### Lesser Dimensional Painting (Dimensional Space T1)
- ✅ **Done (2026-12-07):** contents spill out when it ends; every Tier written out.
- Works: Touch, an object target, no roll. Casting skill: 1-G.
- **Doesn't say what happens when "rank hours" end.** **Fix:** "When the spell ends, its contents appear beside its entrance."
- "As Faint, but…" sends the reader to a version Cottonballs doesn't have. Write it out.
- "You can hold one space at a time…" is repeated in all six versions. Move it to `description_end` with the count in a field.

### Modest Hearsay (Hearsay T1)
- ✅ Works: the 3d10-minute Long Cast, the check when it's finished, one spirit per Success on Town Spirits → Spirit Interests.
- Casting skill (1-G). If Sing can cast it, "Play and speak aloud" should become "Perform".
- "spirit of tier 1 or lower": the tables carry no spirit Tier. The DM sets it, or the Tier goes in the text the DM sees.
- Known: the Human, Wild and Druid Agenda tables aren't written. "Once per week" is the DM's to track.
- **Doc conflict:** `encounter_design.md:533` says the builder hides spells that take a minute or longer, but they are offered as a Long Cast. **Fix:** delete that sentence.

### Detect Magic (T0, Detect Overt Magic)
- ✅ **Done (2026-12-07):** 10-turn activation; Touch, then 30 ft, then 60 ft; "not hidden" in place of "overt". Id rename is in the data TODO.
- The id `detect_magic` resolves to the T0 version, but the sheet shows "Detect Magic". **Fix:** rename the id to `detect_overt_magic` when the data is migrated.
- **Text "after 1 minute of focused concentration", field `activation_time: 2 turns`.** **Fix:** one or the other.
- **"within range", but `range: Self`, no area.** **Fix:** give it a range, or say "around you".
- "Overt" isn't explained, and T0 detects every aura. ❓ Say what overt means, or rename.
- `spells_review_notes.md:4` still lists Detect Magic as not approved. ❓ Approved since?

### Timely Inspiration (T1)
- ✅ **Done (2026-12-07):** offered as a Reaction on each attack on an ally; the caster's roll opposes the attack. Not yet on skill checks or attack-roll Spells.
- **Does nothing in the engine.** No check is rolled (`requires_roll`, `encounter_cast_ui.rb:322-324`), and nothing adds it to an ally's roll.
- **Fix:** small, roll the check and show the Successes for the DM to add; full, offer it as a Supporting Roll in the attack builder and the DM skill check.
- Text: "The caster" → "you"; "becomes a supporting roll" is jargon. Suggested: "When a creature within range makes an attack or skill check, roll your casting check with it; your Successes add to its check."
- Still on the "to convert to Tiers 0–5" list.

## 5. Grasp

✅ **Done (2026-12-07):** a Reaction that adds the caster's Successes to an ally's climb (Athletics) check, then +{bonus} Guidance on climb checks for the duration (T1 adds +1 Luck, T2 rerolls failed dice). No Reservoir. The stale drafts of Grasp and Timely Inspiration were removed from `spells_not_approved.yaml`. The DM applies it; no climb check is automated.

Two versions exist.

- **Old (Tier 1 only):** this is the version on `claude/wizardly-ride-tbxz4c`, and the first of two `Grasp:` entries on allen. A Reaction whose casting roll is added to the target's climb check. Later channels fill a Reservoir for more boosts.
- **New (Tiers 0–2):** the version on this branch, and the second entry on allen. YAML keeps the later of two keys, so allen also uses this one.
  - T0: retry a failed climb check, +1 Guidance on climb checks.
  - T1: retry, +1 Luck (a reroll of one die) on climb checks.
  - T2: retry, reroll every failed die on climb checks.

**Recommendation:** keep the new series and delete allen's stale first entry when allen is merged. The old one needs the Reservoir and Supporting Roll machinery that Timely Inspiration also lacks. It also breaks "rank never scales a cost" by letting the caster pour dice in.

Two changes to the new series:
- **T1 swaps Guidance for Luck.** The rise from T0 to T1 is hard to read. Keep the Guidance at every Tier: T1 "+{bonus} Guidance and +1 Luck", T2 "+{bonus} Guidance and reroll every failed die" (`bonus: tier * 2` already gives +1 / +2 / +4).
- **"retries a failed climb check"** should say it is the Reaction's trigger: "When a creature within range fails a climb check, it retries it and…".

## 6. Still on `claude/wizardly-ride-tbxz4c`

Ride's last commit is 2026-12-02, and it was never merged here as history. Compared by spell:

- **Approved on ride, never in this catalog:**
  - Frost, Acid, Lightning: here still the old combined Elemental Dart.
  - Search: here Sift and Detect Traps; the merge waits on your approval.
  - Pit: here Create Pit and Create Spiked Pit.
  - Harvest: here only Call of Kali Ma.
  - Jingle, Rending Chord, Petition, Portent, Sending, Spirit Sight, Errand, Warded Walls, Glory, Challenge, Last Stand, Arcane Shield, Sit With the Fire, Sunder Enchantment, Condense Essence, Reap Essence.
- **Drafts on ride that are already in this branch's not-approved file:** Bless, Hex, Frenzy, Battle Cry, Doom, Covet, Golden Touch, Dread Drums.
- **In both, with different text (47):** mostly spells allen reworked afterwards (the Cleric spells, Mockery, Hearsay, Mage Hand…). Allen's versions are newer.
- **Ride's review files (v8)** put the duplicated drafts side by side, e.g. "Mage Hand (A, ride) / (B, allen)". The not-approved file here holds only one of each.

None of these is a spell the PCs have. The thread notes record "nothing more is to be brought from" ride (2026-12-04), which conflicts with the approved series above. ❓ Import them, or leave them?
