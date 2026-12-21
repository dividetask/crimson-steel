# Open Items

Work that other threads own, or that a spell relies on before it is defined.

Issues found while testing, with their status: [troubleshooting_issues.md](troubleshooting_issues.md).

What the review of the whole document set found (2026-12-19), and the work that is on no branch `main` will get: [docs_review.md](docs_review.md).

The author's rulings on how Spells are written and resolved: [spell_rework_context.md](spell_rework_context.md). Drafts the author has not approved: [spell_review/spells_not_approved.yaml](spell_review/spells_not_approved.yaml); the server does not load it.

## Data

- **`data/equipment_data.yaml` still lists `detect_magic`** in a ritual book; the Spell is now `detect_overt_magic`. The rest of the campaign data was migrated for the spell rework on 2026-12-09.
- **`data/creatures_data_general_red_tier.yaml`** is to be folded into `data/creatures_data_general.yaml` when `data/` is brought to `main`: the four General example files are one file now, and the four Bestiary ones another ([docs_review.md](docs_review.md) → *Files that could be merged*). Until then the campaign's copy of the eight Red Tier templates wins, with a warning for each at load; so do any `general_*_tier` and `bestiary_tier_*` files the server has copied into a campaign's `data/` (checked on `claude/temp-main`'s loader with the campaign's files: the same 157 creatures before and after). The `pending_issues/*/data/` copies need the same.
- **No automatic Skill or spell conversion**: the `Merged Skills` table is gone. A Skill or spell a character lists that no longer exists is ignored, never read as another one. The campaign's files in `data/` were updated by hand: `nature` became `survival` (Druids and Rangers also train `druidic`), and the old keys `Merged Skills` mapped (`sleight_of_hand`, `animal_handling`, `religion`, `local_lore`, `linguistics`) were rewritten as their new Skills. Characters whose Skill or spell count is now wrong carry a Spot Check flag ([spot_check.md](spot_check.md)).
- **`commoner` is now `serf`.** Saved data that still says `commoner` loads as `serf` and is written back as `serf` on its next save. `PRODUCTION` has one: the Slave enemy template (id 104).

## Archetypes

- **Gravewarden** (Cleric) has its aligned Perception and no Abilities yet. Its first ideas were dropped: Turn Undead already exists, and Release the Soul (pending) keeps a corpse from rising.
- **Identify Weakness** (Loremaster) needs the app to track which monsters a Lore check has identified; until then the DM applies it.

## Classes pending approval

- **Monk** (out of the catalog) and **Druid** — two versions of each to merge: [pending_approval.md](pending_approval.md).

## Rules to define elsewhere

- **Durability Damage** — what it does to an Item (Equipment stores the counter; nothing reads it). Rending Chord deals it.
- **Spirit Agenda tables** — the Human, Wild and Druid Agenda tables are still to be written; the spirit tables (`roll_tables.yaml`) already send rolls to them. Spirits are DM-run NPCs; the tables only help the DM generate one quickly.
- **Mirrored** armor property — not yet defined.
- **`mage_hand_legerdemain`** — modifies Mage Hand; Mage Hand still needs converting to a Tier 0–5 series.

## Feats

Mechanism: [feats_design.md](../common/feats/feats_design.md). The first Feats are catalogued; the rest wait for testing, and Skills other than the Magical Skills and the martial skill get no Feats until then.

- **Gnome and Halfling Feats** — both Races grant a Feat but their lists are empty ([feat_lists.yaml](../common/feats/feat_lists.yaml)). Added after the first Feats are tested.
- **Tier assumption** — "1st level" spells read as Tier 1 and cantrips as Tier 0 in the racial Feats.
- **Feats are chosen and held**: Slots from Race, Class and Skill ranks, Prerequisites, Choices, and the abilities and Spells a Feat grants ([feats.md](feats.md)). `race_choices` is gone; a saved Elven Study pick is read as the Feat. What a Feat does beyond that: *Feat effects*, below.
- **Feat Skills**: Base Attack Bonus is an obsolete term, replaced everywhere by the martial skill and its ranks. Druidic was merged into Nature, and split back out on 2026-12-15 (below). Magical Performance is what a Bard does with Perform. The Magical Skills are Arcana, Restricted Magic, Evocation, Invocation, Druidic and Perform: anyone with the ranks earns a Magical Feat or a Ritual Magic Feat from each, and a Feat is used only with the Skill whose Slot it came from — or, for a Feat from a Class, with that Class's Skill. Healing earns Ritual Magic Feats only. A Feat is held once for each Skill it is bound to (Silent Spell for Invocation and again for Arcana). Invocation and Evocation are to get Feats of their own.
- **Ritual Magic Feats**: Spend Thrift, Memorized Rituals (both repeatable) and Ritual Casting, offered by the Magical Skills and Healing; Invocation leaves Ritual Casting out. Applied by their text. Open: how a Ritual Magic Feat applies once Rituals are cast through the engine.
- **Perform is a category, not a Skill**: each Perform skill (sing, dance, comedy) earns its own Feats from its own ranks, used only with that skill. A Feat the Bard Class grants works with every Perform skill.
- **Feat effects** (all of them, in an order of the agent's choosing). The always-on ones are computed — which, and what every other Feat waits on, is listed in [feats.md](feats.md) → *What a Feat does*.
- **Proficiency with Armor and weapons**: a Circumstance penalty by category (`Non-Proficient Armor Penalty`: Light −1, Medium −2, Heavy −4, since 2026-12-19) on every check and Saving Throw in Armor worn without proficiency, −2 Competency on attacks with a weapon wielded without it ([equipment_design.md](../common/equipment/equipment_design.md) → *Armor and Weapon Proficiency*). Confirmed by the author (2026-12-10): the weapon penalty also lowers that weapon's bonus damage, as the martial Competency is both; the penalty does not add to the untrained −2 (same Bonus Type). A Creature whose Class lists no proficiencies (monsters, NPC Classes) is proficient with everything **for now — the author will change this later**.
- **Weapon groups** (2026-12-16): the eleven groups come from crimson-steel-rules `docs/core-rules/SKILLS.md`; the agent assigned the weapons and the author checked them, moving Long sword to Light Blades (2026-12-17) ([equipment_design.md](../common/equipment/equipment_design.md) → *Weapon groups*). Polearms has no weapon yet. Weapon Specialization and Weapon Proficiency are in play; Weapon Focus was removed and Weapon Training renamed Weapon Proficiency (2026-12-19). Weapon Proficiency's "weapons of a race" and "exotic weapon" are not defined. In the rules repo the groups are also weapon *skills* Fighters gain ranks in; that is not built.
- **Blind Fight**: attacking blind is full concealment; the Feat makes it partial concealment. Rapid Shot is confirmed: drawing ammunition costs 0 dice instead of 1.
- **Power Attack**: dice held back are paid for and not rolled, +2 damage each — with Speed 3 and 8 dice, 11 dice are spent, 6 rolled, +4 damage. Built in the DM's Attack builder; the app has no step for it yet.
- **Awaiting the author** on Feats: choosing Feats in the app.
- **Trapped spirit** — Creatures or Conditions has no state for a held spirit (its type, rolled in secret by the DM, and whether it has escaped). The 1d10-day capture and the summoned creature's "prefers the summoner" targeting (Encounter) are not modelled, and Bridled Spirit's opposed Charisma check uses the spirit's Charisma, which has no stat block yet.
- **"Still being considered" Feats** (draft, not in effect) — Elven Magic, Fleet of Foot, Greater Nightvision, Rock Runner, Free Spirit, Quarter Blood, Tribal Tattoos, Natural Skill, Cooperative Nature, Sense Allies, Martial Training. Fleet of Foot, Rock Runner and Quarter Blood are catalogued from the Race lists. Several duplicate race Feats (Elven Magic vs. Fey Magic and arcane training; Greater Nightvision vs. superior low light). Trapfinding, Cleave, See Injury, Improved Healing and Saturation Resistance duplicate class Feats or General Feats; Saturation Resistance has two versions with different numbers.
- **Feat bonuses are typed**: no Feat gives an untyped bonus, and a Feat's Competency bonus raises the roll's own instead of competing with it ([feats_design.md](../common/feats/feats_design.md) → *What a Feat is*). Nine Feats were reworded for it. The *Feat Competency* rule is coded for School Specialization (once Spell Focus) and Shield Focus. Sunder now deals durability damage, which Equipment stores but nothing applies to armor.
- **Terms to translate** — the draft says "magical saturation", "spell level", spell colours and "competency/competence"; the docs use magic toxicity, Tier, and the Competency Bonus Type.
- **Concentration Check wording** — Abilities now defines the Concentration Check ([abilities_design.md](../common/abilities/abilities_design.md)); Encounter still calls the damage one a Concentration Save and could cross-refer.
- **Practiced Caster** — the draft says "a skill check"; assumed to mean the checks made with the Magical Skill that offers it, as other Magical Feats do.
- **Suggested Feats once the first ones are tested** — a Feat that adds a Skill's next rank-threshold ability early.
- **Dwarven Magic's earth descriptor**: the Feat takes a Tier 1 spell with the earth descriptor, but Spells carry no descriptors, so the pick offers every Tier 1 spell and the DM holds it to earth ones.

## Skills

- **Versatile Performance**: only the Perform a Bard chose stands in (`choices.versatile_performance` on its Class Entry, e.g. `[sing]`); with none recorded, the one Perform it has the most ranks in. Level Up asks for the pick, and offers the free swap, at the level that gives the ability ([level_up.md](level_up.md)). The pairs: Act (Disguise, Stealth), Brass (Intimidate, Athletics), Comedy (Deception, Larceny), Dance (Acrobatics, Evocation), Oratory (Persuasion, Sense Motive), Percussion (Survival, Intimidate), Sing (Deception, Sense Motive), String (Persuasion, Perception), Ventriloquism (Deception, Stealth), Woodwind (Persuasion, Handle Animal); no two share a pair, which a spec guards.
- **Nature split**: Nature is gone. **Druidic** (Wisdom) casts druid spells: aligned for the Druid (and its Ranger), unaligned for the Wizard, opposed for every other Class, unaligned for Clerics of Drennar or Nyrene (`unaligned_proficiencies` on the deity, [deities.yaml](../common/creatures/deities.yaml)). **Survival** (Wisdom) is tracking and living in the wild; it takes Nature's place in every Class list and is aligned for the Fighter, Warrior and Feral too. Saved data is not translated: characters rebuild, and the campaign's files had `nature` swapped for `survival`. A Cleric picks Skills before a deity, so the picker shows Druidic as opposed until the deity is saved.
- **Lore (Arcana) and Lore (Nature)** hold what Arcana and Nature knew, without the casting and, for Lore (Nature), without Survival. Every Lore is aligned for a Wizard and a Bard; every other Class has only the Lore skills its list names. The limits are text: nothing in the app stops a tracking check made with Lore (Nature).
- **A Bard casts with the Perform a Spell names**, trained or not. Jack of All Trades counts for the cast's `rank` since v0.160: Cottonballs (Sing, Percussion) casts Lesser Illusion, Lesser Dimensional Painting (Act) and Modest Hearsay (Oratory) at a `rank` of 2, with no untrained penalty. Learning a Spell does not ask for its Perform.
- **Bard spells and their Perform**: each Bard performance Spell names one instrument and one performance, Bard-only or not. Set: Mockery (Sing, Comedy), Timely Inspiration (Brass, Dance), Grease (Percussion, Comedy), Resistance (Brass, Comedy), Blur (Sing, Dance); Jingle (Sing, Oratory) and Rending Chord (String, Dance) were moved in from `claude/wizardly-ride-tbxz4c`. Not in the catalog: Lullaby/Sleep; Dread Drums is a draft. Rending Chord is untested in combat: nothing reads the bonus over Spiritual Weapon's formula or the Durability Damage its text gives.

## Engine

- **Saves are the saver's Check, in the docs only.** Ruled: the primary roller is listed first, so a save answered by a cast is the saver's Check, and the saver must net the Default Success Threshold to save; anything less and the Spell takes hold ([check_resolution_design.md](../common/check_resolution/check_resolution_design.md) → *Kinds of Check and the primary roller*). The code still lists the casting check first and makes the cast net the Threshold, on every branch. The held-back `modifier_abilities.yaml` says a bite's target "resists with a Strength save": by the naming rule (save, defense, resist) it is a save, and should read "makes a Strength save". Break Free is ruled Athletics or Acrobatics, whichever is better; the code and [turn_action_stub.md](../common/ui/turn_action_stub.md) roll Athletics. To change with it: the `margin` kept with an aimed cone's Saves (now the Save's Successes less the cast's), and the specs for the tests rewritten in `check_resolution_tests.md` and `encounter_tests.md`.

- **Ruled on 2026-12-20, in the docs only.** The code on every branch still does otherwise ([docs_review.md](docs_review.md) → *Ruled on 2026-12-20*):
  - The Main Action limit is not enforced for the DM's Creatures.
  - Healing Word: no second approval of the damage after a cast, and none skipped when everyone declines.
  - An area Spell crosses every save's bonuses onto one casting Target Number; ruled, a Target Number for each save.
  - Break Free rolls Athletics only, with Held's penalty on it; ruled, the better of Athletics and Acrobatics, without Held's penalty. `conditions_effect_names.yaml` (held back) still says "An Athletics check".
  - The Toxicity Block is strict (`>`), and blocks any beneficial Spell; ruled, at the Threshold, and only healing, Potions and Oils.
  - A Class Feat Grant has its own Slot and list; ruled, a Slot of the Skill, the list added to that Skill's.
  - The Skill-bonus Prerequisite counts Training and Focus; ruled, Prowess alone.
  - Versatile Performance has the Bard pick its whole Skill list anew; ruled, keep or replace each Skill the Perform covers.
  - Luck takes one source of each sign on a Roll; ruled, the largest of each.
  - Training and Focus follow what gives the bonus; ruled, what it covers (whole Skill, or part of one).
  - Combat Maneuvers are in no code; ruled, a Main Action resolved as an attack.
  - A Tier 0 Roll shows a `0` Inherent entry; ruled, none shown.
  - `data/` and the loot assignment use `character:<id>`; ruled, `creature:<id>` (the code takes both).
  - An Attuned Caster's Class entry grants no Spells yet (`creatures_advancement.yaml`, held back).
  - Dodge's catalog effect; `feats.yaml` now only describes it.
  - *Advance Turn* stops on a Creature that cannot act and waits for the DM; ruled, it is skipped unless it has a Save to roll or a Target Escape Save to try. No turn offers a Target Escape Save yet.
  - Set-Value Spend is deleted from the docs: `Encounter::State#set_value_spend`, `Encounter::Config.set_value_spend_ratio`, their examples in `spec/encounter/combat_state_spec.rb` and the config key are to go.
  - Ritual Casting: nothing checks the Feat before a Ritual, no Class gives a Feat outright, and `creatures_advancement.yaml` (held back) does not give it to the Wizard and the Arcane Trickster.
  - Item Form prices: the code prices a generated Scroll and Wand by the standard formula; ruled, the Item Forms table of equipment_design.md.
  - Knock Back and a Trip are defended with Athletics; no Maneuver from a Feat is run by the engine yet.
  - Intuitive Caster: the code offers Spells up to half the Competency bonus, once; ruled, repeatable from Tier 0 up one Tier at a time, with no such cap (`choice_filter` → `next_tier`; `max_tier: half_competency` goes).
  - Defensive Fighting may be removed: the author does not think it can be taken today. It is in `Combat Feats`, which a Class's combat Feat Slot offers, and nothing applies it.
  - The Target Number tooltip: `views/dm.erb` signs a Bonus `−` as ruled; the fallback line in `views/_roll_stub.erb` prints it `+`, against its own comment.
  - **`docs/website_design/` is ruled deleted and still there.** `lib/design_docs.rb` reads its four pages into the Compendium and `spec/compendium/dm_design_docs_spec.rb` expects their text, so the folder goes with that code, its route, its nav group and its spec. [menu_layout.md](menu_layout.md), [compendium.md](compendium.md) and file_conventions.md describe it until then.
- **Saves at the start of a turn — not built** ([encounter_design.md](../common/encounter/encounter_design.md) → *Saves at the start of a turn*):
  - The damage a save deals at Start Turn makes no damage card on the phones and no *Just happened* line.
  - A player's save takes no Luck: nobody is offered a reroll on it.
  - The app's parts (the tablet's save list, the phone's **Automate saves**) were compiled by the build and not run on a device.
- **The Action Builder on the server — what is left** ([action_flow.md](action_flow.md) → *On the server*). An action approved on the DM tablet runs with no web page. Not built for those actions:
  - **Kesser's Gambit** (a Roll Table reaction) is not offered: its table is rolled and adjusted on the page, and the tablet has no screen for it.
  - **An area Spell** catches the creatures the DM ticks; no Zone is drawn on the Map and nothing is measured.
  - **A pick cannot be changed** once made; the DM cancels the action and asks again.
  - An action approved or started on the DM's page still runs in that page's builder (`public/js/ui/actionBuilder.js`), so the rules of a step live in two places until the page's builder is removed.
  - Checked by specs through the tablet's routes, not on a device.
- **Phasing out the website**. Done: a player's device no longer reaches the website, and the pages have no player variant or **View As Player** ([menu_layout.md](menu_layout.md) → *Players*); combat runs from the DM tablet with no page open (above). Left, before the DM needs no browser:
  - DM functions the tablet does not have: device assignment and the hotspot switch (Status); level targets; the Store; Chronicle, notes and scenes; the Atlas (tokens, fog, terrain); encounter set-up (adding and removing creatures, random encounters); HP, Mana, Combat Pool, Condition and initiative edits by hand; the clean-up after combat; monster creation; setting the date; the Sell Pile; Pending Issues.
  - A new phone still downloads the app from the Status page in its browser ([app_updates.md](app_updates.md)).
- **The app's inventory routes act on any Creature** (found 2026-12-17): `POST /inventory/equip|unequip|discard|claim|claim_equip` take the Creature's id from the request and do not check it is the device's own Character (`manageable_creature?` in `lib/routes/inventory.rb`), so one player's device could change another's gear. Fixed on `claude/hopeful-gauss-q09eqb` (`cd2f8bba`, with `spec/inventory_ownership_spec.rb`); that commit is on no other branch, so the fix must be brought over with the code.
- **Only spells up to Tier 3 are coded**. Tier 4 and 5 versions load and can be cast, but what is special about them is the DM's: the Elemental Ladder's Tier 4 re-roll each turn and Tier 5 re-attack every round, and Inferno's reach (below).
- **Combat Maneuvers** (Bull Rush, Steal — [combat_maneuvers_design.md](../common/combat_maneuvers/combat_maneuvers_design.md)) are not built; not yet.
- **Spell fields left to the DM**, for now: `effect_range`, `hostile_penalty`, `resolution: dm`, `prerequisite`, `target_escape_save`. The engine reads none of them; the DM applies them from the spell's text. (`reaction_trigger` is read now: `lib/routes/encounter_cast_ui.rb`.)
- **Quarter/Half Mod weapon damage** is in the docs' wording only: `equipment_config.yaml` still stores `str / 4`, `str / 2`. (`damage_mod` on spells is read.)
- **Providence** bonuses have no engine behavior yet.
- **Hampered**'s half speed shows on the sheet only: a Move has no distance, so nothing stops a hampered Creature moving its full speed. (Held, frozen and pinned are built: [encounter_design.md](../common/encounter/encounter_design.md) → *Break Free*.)

- **Attacks against a Condition**: prone and held change the attack rolls made against their creature; paralyzed, frozen, pinned and unconscious give no bonus of their own and are Helpless, the most an attacker gains ([encounter_design.md](../common/encounter/encounter_design.md) → *Attacks against a Condition*). An attack-roll Spell reads them too, and gains the Helpless bonus; it still gains nothing from Flatfooted or Unaware. A Spell answered by a Saving Throw is not an attack and takes none of it.
- **Burning from a spell** is laid by the DM: no spell field says how much a hit sets burning.
- **Rerolls from Conditions** (concealment, blind) are applied to an attack roll at one target. The DM still applies them to an attack-roll spell aimed at several creatures, and to sight-based checks such as Perception.
- **Elemental Ladder, after the cast**: the Tier 3 lingering damage is dealt at the start of a creature's turn ([encounter_design.md](../common/encounter/encounter_design.md) → *Lingering Areas*). It reads the Tokens on the Map, so with no Map, or for a creature with no Token, the DM applies it. The phones do not show it, and it is not in their History. The Tier 4 re-roll and the Tier 5 re-attack are applied by the DM.
- **Inferno** (Fire, Tier 5) is a 16-square circle in the catalog; the ladder says Tier 5 reaches every enemy in range, as Judgment (`target: all`) does.
- **Light / Heavy** are named on the web builders' dice; the phone's dice picker shows plain counts.
- **Spell study** ([creatures_spell_study_stub.md](../common/ui/creatures_spell_study_stub.md)) is the DM's alone: players cannot change their own picks. It does not advance the clock by the day a Prepared Caster studies.
- **Level up** ([level_up.md](level_up.md)): the DM levels any character, and a player their own once the DM has granted a level — in a new Class too, with its Archetype, attributes, Skills, deity and spells. Not built, and still changed in the Creature's data file:
  - a new Skill from an **Intelligence item** worn for a week — nothing records how long an item has been worn;
  - an **Archetype without a level** for an NPC (a Player Character takes one with **Choose Archetype**, [spot_check.md](spot_check.md));
  - **Class picks**: the Bard's Versatile Performance subject and the free retraining that goes with it, the feat a level grants;
  - a **Tier set by hand** (`tier:`), which a level leaves as it is;
  - taking a level back.
- **Casting Skills list** — whether to remove the limit on which skills cast spells (handoff decision 8).
- **Lull, Daze, Glamour, Grasp, Surface Thoughts, Locate and Omen** load and cast. Still the DM's:
  - **Hearsay**'s spirits are drawn by the app, one per Success, and shown to the DM alone: the players are told how many came and nothing more. The DM's card says when the casting check was a Critical; the yes-or-no answers and what the Critical adds are the DM's. A table a row sends to that is not written yet (the Agenda tables, above) reads *(no table yet)*.
  - **Lull** lays `lulled` on a creature that fails ([encounter_design.md](../common/encounter/encounter_design.md) → *No aggressive actions*): its attacks and its aggressive Spells — an attack roll, damage, or a Save its targets roll — are closed, on the DM's panel and on the phone, and an attack or an aggressive Spell aimed at it or at its side ends it. Still the DM's: Special Abilities, which are not sorted into aggressive or not; "tries to persuade its allies not to attack"; and an NPC that fights beside the party, which counts on the monsters' side. The DM lifts the Condition on the Combat Tracker to let an action through.
  - **Surface Thoughts**' cone is aimed by the app, at the cast and again each turn, and each creature rolls one Save per cast ([encounter_design.md](../common/encounter/encounter_design.md) → *An aimed cone*). Still the DM's: what the caster reads or hears; the Tier 2 and 3 Main Action spent searching a mind; and who feels the intrusion — the pane shows by how much each Save was made or failed and marks a Save that was a Critical (`Critical Ace Threshold` Aces on the Save and made by `Critical Success Threshold`, both in `dice_resolution_config.yaml`). The cone is `Cone Angle` degrees wide (`atlas_config.yaml`): a quarter circle.
  - **Glamour, Grasp and Timely Inspiration are cast as Reactions** ([encounter_design.md](../common/encounter/encounter_design.md) → *A Reaction Spell*): on anyone's turn, from the **Reaction** buttons of the turn panel or from the caster's phone. Still the DM's: what the Spell reacts to; the one Reaction a Combatant has in each Main Action, which is not counted; Grasp's retry and its bonus to climb checks; the Successes Timely Inspiration adds to its target's check.

- **Held casts** ([encounter_design.md](../common/encounter/encounter_design.md) → *Channel a held Spell*): each cast of a Spell channeled by hand has its own channel. Still held one to a name: a conjured weapon or shield (`auto`, `reservoir`), and a Special. A channel that rolls the casting check (Heal) acts on the creatures its cast acted on and cannot be moved to another.
- **Time passing** ([conditions_design.md](../common/conditions/conditions_design.md) → *Pass Time*): out of Combat a timed Effect ends as the clock passes it, and each Round the clock moves is a turn for a Condition counted in turns. Regeneration's Major per hour is caught up the same way, by a wait and a night's rest as by **Set time**.
- **Concentration broken by damage** (to add later, not yet). Damage breaks only an untimed channel and Spiritual Weapon today: a "Concentrate:" spell with a duration (Phantasm, Illusion) goes on whatever damage its caster takes.
- **A caster who cannot act channels nothing**: paralyzed, unconscious, Dying or Dead, everything it holds ends with the change that took its actions away ([encounter_design.md](../common/encounter/encounter_design.md) → *Concentration enforcement*). Every Long Cast it is in the middle of ends with them. A Long Cast is also maintained turn by turn — both Main Actions, the caster's own **Maintain** — or it ends with the turn (*Long Cast → Maintaining*).
- **Bardic performance** (to add later). Bardic Spellcasting says a Spell cast outside a magical performance takes twice as long; nothing checks for the performance.
- **Player-applied free actions.** Players must be able to apply these from their tablet as a free action, in reaction to the right event, rather than the DM applying them: Portent uses, Bless nudges, and similar banked or triggered effects. Done: a Spiritual Shield's block (free block included) is its caster's phone prompt, and a Spiritual Weapon's strike (free attack included) is asked for on the phone as an Attack, on the caster's own turn ([action_flow.md](action_flow.md)). Retargeting a conjured weapon or shield is asked for on the phone and applied by the DM's Approve ([action_flow.md](action_flow.md)).
- **Long casts** ([encounter_design.md](../common/encounter/encounter_design.md) → *Long Cast*): a casting time longer than the turn is rolled as the cast is begun, the caster takes no actions and no Reactions while casting, and the Spell's check, targets and effects come when the caster finishes it, once the time is up. Still the DM's:
  - The Mana is paid as the cast begins and is not given back when it is stopped.
  - A cast that is ready waits: nothing finishes it but its caster (the DM's **Finish**, or the player's from the phone in Combat). Out of Combat only the DM finishes it.
  - Damage does not interrupt a cast, or Concentration, by itself: nothing rolls the Concentration Damage Save yet. The DM stops the cast.
  - Out of Combat the clock is the DM's to advance; a cast does not move it. A cast counted in turns (`2 turns`) holds nobody out of Combat: it is cast at once.
  - A Scroll of a spell with a longer casting time begins the cast and is used up as it begins; a Potion is always drunk in one Main Action.
  - A caster who drops (dying, unconscious) keeps the cast on the tracker: the DM stops it.

- **No Strength or Dexterity save without Reactions** ([encounter_design.md](../common/encounter/encounter_design.md) → *Saving Throws*) is not enforced yet: the Cast builder, an area Spell's saves and the start-of-turn saves still roll them for a Combatant that cannot react. Until it is, the DM counts such a save as failed.
- **A Saving Throw in the middle of a Long Cast** — undecided (TODO in the same section).
- **Dodge without proficiency** — **not built.** Dodging any attack, a spell attack included, takes a −2 Circumstance penalty unless the Creature has the Dodge Feat, which gives the proficiency. A Dodge's Competency stays on the dodger's Roll and never crosses to the attacker; a Block's or a Parry's does (checked 2026-12-16: weapon attacks did this already; spell attacks let a Dodge's Competency cross, fixed in v0.274 a).

## The Map — pending

Ruled 2026-12-20: the Map needs significant work before it is built further. Player-drawn arrows and Tokens moved by their owners ([atlas_design.md](../common/atlas/atlas_design.md), [atlas_stub.md](../common/ui/atlas_stub.md)) stay planned: every `/atlas` route is the DM's and the app has no call for either.

## Phone connection and hotspot

- **Nothing of the Wi-Fi-only connection has run on a phone** ([app_connecting.md](app_connecting.md) → Wi-Fi only). What a test should show on a phone with a firewall app (NetGuard), the hotspot up and the computer offline:
  1. **Firewall off, mobile data on:** the app connects. Settings → Connection has a **Route** row: *Straight over Wi-Fi, which has no internet…*
  2. **Firewall on, mobile data on:** *Can't reach the server*, with the two things to do. The debug log has a `[route]` line *Android would not open a connection on the Wi-Fi itself (… EPERM …)*. A timeout *from /10.1.10.1* there instead means the app did not take the Wi-Fi.
  3. **Then mobile data off:** the app searches again by itself and connects.
  4. **Or staying connected** on Android's notice: the same.
- **A phone with a firewall app** still needs mobile data off, or staying connected, on a hotspot without internet: Android refuses the app the Wi-Fi there.
- **What the hotspot does when the computer's own Wi-Fi drops and comes back** is not known; the record now has an entry for each change of the computer's internet ([hotspot.md](hotspot.md) → The keeper).
- **Should the hotspot pass on the computer's internet at all?** Not asked, not built.
- **The Wi-Fi card's PCIe errors.** On 2026-12-04 the `ath9k` card logged 51 corrected errors in 5 seconds, which usually comes from the link's power saving (ASPM); the kernel option `pcie_aspm=off` is worth trying. Asked, not answered: should the hotspot switch the link's power saving off while it runs?
- **An emulator whose only network is mobile data** can no longer connect. Nobody has used one.

## Items

- **Loot Economy** (Oathbound, Death Shatter, Mana-Bound, Provenance Marks, Semi-Sentient weapons, Charge Tattoos, Essence Shards): designed in [equipment_design.md](../common/equipment/equipment_design.md) → *Loot Economy*, with its config, glossary and tests; no code reads any of it yet. The work list is in [loot_economy.md](loot_economy.md).
- **Orb** item form (thrown, +1 physical damage on a hit, thrown-weapon rules): the catalog and generated items exist; the store does not sell Orbs yet and the attack flow does not throw them yet.
- **Oil** takes 1 minute to apply: written into the item form; the engine does not enforce the time yet.
- **Wands and Rings** have no minimum rank: a Potion alone has one, its Tier + 1. Every Item's Spell — a Potion's, a Scroll's, a Wand's, a Ring's — is cast with the Skill its user is best at, highest bonus then highest Prowess, and nobody is asked ([equipment_design.md](../common/equipment/equipment_design.md) → *Item Forms*).


## Spells awaiting the author

- **Mage Hand** needs the arcane trickster interaction (its strength values are in the catalog); **Illusion of Calm** (tiers 0–1) needs expanding (Silent Portal is done: the Muffle series, Tiers 0–4); drafts are in [spell_review/spells_not_approved.yaml](spell_review/spells_not_approved.yaml).
- **Sacred Bolt** (Sacred Flame Tier 1) has no rider yet. Offered: outlined in light, so it cannot hide or be invisible until its next turn; dazzled until the end of its next turn; an adjacent ally heals Minor damage equal to the net Successes; an undead or demon hit cannot react until its next turn.
- **Riders for the attribute Spells:** Grace (+10/+20 ft Speed, ignore difficult terrain, or move through enemy spaces), Vigor (Temporary HP, or bleeding does not worsen), Wit (recall a fact a scholar of the Tier would know, or +1 die on Knowledge), Insight (cannot be surprised, senses lies), Presence (allies in Close range gain +1/+2 Morale to saves against fear and charm).
- **Rally and Jeer** are drafted ([spell_review/spells_not_approved.yaml](spell_review/spells_not_approved.yaml) → Part 4) and not approved. **Search** is not written: the author has not approved merging Sift into it.
- **The Healing domain's Spells.** A domain grants no Spell: it opens whole Spell series to pick, never single versions. `e78e9809` meant the Healing domain to offer Healing Word, Surgery, Protection from Poison and Resistance: when `spells.yaml` reaches `main`, each series takes `Healing` in its `domains`. Today only Heal, Restoration and Cleanse list it.
- **The Druid knows no Spell** (`mode: attuned` grants nothing yet). **Repair**'s Tiers 1–5 read "TBD".
- **Signature Spell** halves a Spell's Mana cost, rounded down, so a Tier 0 Spell is free (ruled: intended; the Feat is taken once). The mana code does not halve it.
- **Skill Specialization** can be picked and does nothing. Its choices are now the Skill Uses (`skill_uses.yaml`); the rulings they still need are in [skill_uses.md](skill_uses.md), with the held-back YAML the new Endurance Skill needs.
- **`bloodrager_spellcasting`** is not one of the Abilities that grant a Class's Spell picks (`Creatures::Accessor::SPELLCASTING_ABILITIES`), so a Bloodrager's picks give it no Spell.

## Creatures

- **Large Recluse Spider** and the **Advanced** and **Dire** creature templates (Web: Spider Den, Regenerating Web, Cocoon) are not defined yet.
- **Ghoul** and **Remnant** creatures (Harvest) are not defined yet.

## Questions the author has not answered

Asked 2026-12-04 to 2026-12-08:

- **Lull's sides.** The app knows two sides, Player Characters and everyone else, so an NPC fighting beside the party counts with the monsters. Should the Combat Tracker's NPC group count as the party's side, or should each Combatant have a side switch?
- **Critical.** The docs say 3 Aces and the author remembered 2. `Critical Ace Threshold` is 3.
- **Magic toxicity.** The threshold is Charisma × Tier, at least 1. Was Charisma alone meant?
- **A new Class's Skills.** Its first level trains the full budget, `floor(int / 4)` plus the Class's bonus Skills. Right, or fewer?
- **A rise in the Skill budget.** Every Class the character has trains a new Skill, so a Bard/Fighter gets 2. Or one for the character?
- **An Intelligence item worn a week.** Nothing records when an item was put on. A DM **Train a Skill** button, or should the app track the week?
- **Spiritual Weapon +0 and +1.** Their text does not say they change targets, but the app offers it.
- **Should the app's History survive a server restart?**
- **Should the DM page's dice get the result border the app's dice got?**
- **Should `main` track `data/`?** `claude/temp-main` does; `main` tracks none.

Found and told to the author, not changed. Not re-checked since 2026-12-09 unless it says so:

- **A damage card hides the other news of the same poll** on the tablet (`MainActivity.kt`): an unrelated action's notice that arrives with it is not shown.
- **Two Bards on tablets** can each take the same side of one roll: the live sync does not apply the one-inspirer rule the Action Builder applies.
- **A Healing Word can be counted twice,** in the DM's own box and on the caster's tablet.
- **The tracker's *Set* button** (`/encounter/set_acting`) points the turn at a Combatant without beginning it: no Combat Pool is refilled, no Luck cleared, no Main Actions granted.
- **The Afflictions section counts in absolute Rounds** (*next at Round 173101* beside the tracker's *Round 1*): `views/_creature_minimal.erb`, `SheetScreen.kt`. Checked 2026-12-19.
- **A race's Spell is still cast in a turn** (a Doppelganger's Surface Thoughts, a Cloaker's Darkvision): a spell-like Ability, not a Class's Spell.

## Rules that disagree with each other

Found while the rulebook chapters were brought up to date (2026-12-15). Each chapter follows its own design document's implementer text; none of these is decided. The longer list, with what the engine does, is [rulebook_index.md](../rulebook_index.md) → *Rules to settle*.

**Equipment and items**

- **Refusing a potion.** At or above the Toxicity Threshold ([equipment_design.md](../common/equipment/equipment_design.md) → *Consume Item*); strictly above it ([conditions_design.md](../common/conditions/conditions_design.md) → *Toxicity Block*).
- **Oil and Orb.** `Item Forms` in `abilities_config.yaml` has an Orb that is thrown and an Oil applied over a minute; equipment_design.md → *Item Forms* has four forms and a thrown Oil, and no Orb rules. Whether an Orb adds magic toxicity is stated nowhere.
- **A Wand's magic toxicity.** "Imposes no magic toxicity" (equipment_design.md → *Item Forms*); its Spell's own toxicity lands (the same document → *Item-Form Toxicity*).
- **Slots.** One Item per Slot (equipment_design.md); two rings, any number of bags, and a ranged weapon counted among the two weapons (`lib/equipment/equip_rules.rb`, [app_sheet.md](app_sheet.md) → Items → *Equip rules*, from troubleshooting T-07, which marks them as assumptions). The equip rules themselves are in no common design document.
- **Vicious.** Per 1 on any die of the attack (equipment_design.md → *Enhancement and Enchantment*); only on a hit ([encounter_design.md](../common/encounter/encounter_design.md), `Encounter::State`).
- **The Skill an Item's Spell is cast with.** Competency only (equipment_design.md → *Casting skill*); the engine also counts equipped gear.
- **Semi-Sentient weapons** still name `damage_rider` and `tier_advantage`, which no longer exist.

**Combat**

- **A Creature that cannot act** keeps its turn; only the Dead are passed over. encounter_design.md said both; it now says this throughout, as `Encounter::State#advance_turn` does (2026-12-19, not ruled by the author). The `cannot_act` comment in `conditions_effect_names.yaml` still says passed over.
- **Unaware.** The design sets no condition on the Unaware Bonus and has Hidden grant it; the engine adds it only when no defense is declared, and has nothing for Hidden.
- **Concentration Save** (encounter_design.md) or **Concentration Check** ([abilities_design.md](../common/abilities/abilities_design.md)): one roll, two names.
- **Out of Combat,** every Combat Pool comes back when time passes (android_app.md, `Encounter::State#reset_all_combat_pools`); the common rules do not say so.

**Magic**

- **Reservoirs and Shield of Faith are removed from the docs** (2026-12-21). Still to go: the `reservoir` Channel Mode, *Discharge Reservoir*, Refill and the Bardic Inspiration discharge panel in the code (`lib/encounter/state.rb`, `cast.rb`, `special.rb`, the routes and pages), and the held-back data: `spells.yaml` (Shield of Faith, the `reservoir` blocks), `talents.yaml` (Bardic Inspiration's), `conditions_effect_names.yaml` ("Reservoir dice" in `shielded` and the spiritual weapon), `deities.yaml` (Shield of Faith in a domain) and `encounter_data.example.json`.
- **The Elemental Ladder** makes Tier 5 "every enemy in range" and says no elemental Spell needs concentration; Fire's Tier 5 is a placed circle and Elemental Dart is channeled (`spells.yaml`).
- **Rituals.** abilities_design.md says nothing tracks a Ritual being drawn; the engine runs one as a Long Cast.

**Characters and Skills**

- **A new character's Tier.** "Level-1 (Tier 0)" in the header of `character_creation.yaml`; Tier 1 by its player section and the Tier Breakpoints.
- **Effective Attribute.** creatures_design.md → *Effective Attribute Computation* leaves out the Feat bonus that [feats_design.md](../common/feats/feats_design.md) → *Effects* and the engine add, and → *Attribute substitution* names the Combat Pool as a reader of Constitution, where `Combat Pool Attribute` is Wisdom.
- **Level Up** in creatures_design.md has no Feat step; [level_up.md](level_up.md) fills open Slots after each level.
- **Comments in `proficiencies_config.yaml`** say the Non-Proficiency Penalty is "applied to Prowess" and that Substitution reads "any source's target list"; [proficiencies_design.md](../common/proficiencies/proficiencies_design.md) says neither.

**Glossary terms the chapters use and no glossary defines**

- Characters: Spell series, spell version, deity, domain, anathema, Channel Divinity, Playable Races, chosen bonus, casting Skill, Starting Gear.
- Skills: Competency Penalty.
- Equipment: Tattoo, Orb, Potion Minimum Rank, natural weapon, extra dice, flavored dice.
- Combat: Helpless, Break Free, full and partial concealment, Blind, Prone, Stunned, Distracted, Frozen, Pinned, Hampered, Burning, Full Round Attack.
- Magic: Channeled, Concentration Check, series, tier word, Elemental Ladder, Luck pool, verbal and somatic components.
- The Map: aimed cone.
