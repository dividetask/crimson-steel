# Thread log

- **Branch:** `TEMP-PRODUCTION`
- **Session:** `session_013XLu2ZvEAGYP411XQuFFQU`

## 1. Combat and Encounter interface redesign: questions (2026-12-18)

**Asked:** one shared tablet interface for Combat, Downtime and Social Encounter:
title bar (Phase, History, build, Settings), a Character bar (DM / Shared first),
an Active Tab bar whose first tab turns red when input is waited on; in Combat a
large *INITIATIVE — ROUND 1 0/2* heading pinned with the initiative data, a tap
toggling the turn order with every creature's conditions (no Potency; Unaware,
Flatfooted…); an Active Box (Approval Request, Pending Roll, Recent Action, Your
Turn as icons under Abilities / Mundane / Items); a bottom bar with *Waiting for
\<name\>* or End Turn; for Social Encounters a Downtime bar (title, date, a sun or
moon on an arc for the time), the Scene, a Recent Action box and a second box
with skill checks first and no Move.

**Done:** questions only. The local branch was an old snapshot (equal to
`PRODUCTION`); reset to `origin/TEMP-PRODUCTION`.

## 2. Answers (2026-12-18)

**Decided:** always `TEMP-PRODUCTION`; straight to code; title bar order Phase
(DM only), History, build number, Settings; it is the tablet, not the website.

## 3. More answers, and the redesign (2026-12-19)

**Decided:** the bar's first choice always comes before the creatures; remove
the Scene tab; keep the first tab's title following the Phase; players see every
creature's conditions; Combat and Social Encounter only for now (Looting,
Traveling, Downtime dropped from the Phase list, to come back later); a Recent
Action stays until a newer one, the player's turn or a roll of theirs; the
approval queue lives in memory, the server reasks; the extra dice shown on a roll
are whatever the weapon has (Enhancement = unflavoured, e.g. Gary Axe); a Pending
Choice is needed too (Luck, spiritual shields); Consumables go under Items with
the obvious things (Tattoos, Armor) left out; the bottom bar lists everyone
waited on; the sky copies the website's Timekeeping look (sun tops at noon, moon
at midnight); the DM's social box keeps the group checks and time controls.

**Done (v0.106 d):**
- Title bar: Phase (DM tablet), History, build, gear. History moved off the
  Initiative screen.
- Character bar: DM or Shared first, then the Characters. The DM tablet can view
  as any Player Character (`X-Crimson-As`; server `dm_tablet?` / `dm_viewing_as`,
  `dm_tablet` and `characters` in `/api/hello`); it never levels up or rebuilds.
- Tabs: Initiative (title by Phase), Sheet, Notes, Compendium; Scene tab removed;
  the first tab turns red instead of the gold count.
- Phase list: Combat and Social Encounter only.
- Combat: pinned heading and turn card; turn order with `states` (Afflictions
  without Potency, Shock, Pain, Conditions, Unaware, Helpless, Flatfooted = no
  Combat Pool left), shown to everyone; one Active Box; DM approvals one at a time
  through `ApprovalOutbox` (resent until the server answers); bottom bar *Waiting
  for …* or End Turn; Abilities / Mundane (weapon icons, Move as boots) / Items
  (Consumables, then carried items).
- Social Encounter: `SkyBar` Downtime bar (`clock` in `GET /api/initiative`),
  Scene, Recent Action, second box.
- Docs: android_app.md (Layout, Phase, Combat, Social Encounter, action panel),
  device_assignment.md (Shared, Character bar).

**Left open:** the Pending Roll card's new format (H1 action, H2 weapon with TN
and bonus breakdown, the extra-dice lines with the flavour's rule text, both dice
sets in one row coloured by flavour) and the Recent Action's wording (*you
cannot dodge (Flatfooted)*, *critically hit … (2 major damage)*) still use the
existing roll card and server text; there is no Five-foot step option yet.

## 4. Build Pending Roll card (2026-12-19)

Asked: build the Pending Roll card left open in entry 3.

**Done (v0.106 f):**
- Server: the attacker roll carries `title` (the declared weapon's name) and
  `bonuses` (Bonus/Penalty parts but Circumstance); an extra line carries
  `flavor { type, label, note }` from the declared weapon's enchantment
  (*Enhancement* when it has none), with a note written from the Damage Type's
  `mechanics`.
- App: `pendingRollCard` — H1 action, H2 weapon (TN) with *Bonus +X* and its
  parts, rerolls, one line per extra-dice set, all dice in one row (extra dice
  in the flavour's colour), Roll.
- Docs: android_app.md → *Pending Roll*.

**Left open:** Fire's bleeding reduction is not in the Damage Type data, so its
note reads only what the data says; flavour colours were chosen without the
author; Recent Action wording and the Five-foot step are still open.

## 5. Stale Recent Action and its size (2026-12-19)

Asked (with the screenshot `device-logs/20261218-181649-lysander.png`): Lysander's
old Arcana check still showed as the Recent Action in the new Test Scene;
switching Scenes should reset it; the Recent Action should be much smaller and
match the one-line form described in entry 1 (*Banshee hit Lysander for 8
damage*).

**Done (v0.107 a):**
- Roll Log entries keep the `scene_id` they were rolled in; Latest shows a
  public roll only from the current Scene (older entries have none, so they no
  longer show once a Scene is current). Picking another Scene (or None) clears
  the table, so Recent Action starts empty.
- App: Recent Action is one bold line in a small card — no dice, no Repeat.
- Docs: android_app.md, action_flow.md (*Latest*), scenes.md. Spec in
  scenes_spec.rb. Screenshot deleted.

## 6. Switch to temp-main (2026-12-19)

Asked: work on `temp-main` from now on instead of TEMP-PRODUCTION, and verify
the last commit (`1c0f62dd`, v0.107 a) is merged there. It was (through
`5c3c68e7`). On the author's yes, merged the two newer TEMP-PRODUCTION commits
(`9e58fc03` config values, `348f8a06`) into temp-main as v0.101 d, temp-main's
own numbering. This log keeps its name; later entries are on temp-main.

## 7. Branch renamed to claude/temp-main (2026-12-20)

Asked: the branch is now `claude/temp-main`; use that name. Switched to it
(it holds the earlier merge `1d65cb0f`). No commit.

## 8. Merge claude/practical-clarke-cb6hte; Karthak's weapon (2026-12-20)

Asked: pull and merge `claude/practical-clarke-cb6hte`, and give Karthak the
axe Stumpy uses.

**Done (v0.105 a):** merged it. The branch had imported claude/temp-main's
docs unchanged (`3611d297`) before editing them, so git saw 67 add/add
conflicts. Each file was merged against that import as its base, which left
two real conflicts (scenes.md, android_app.md), both resolved keeping both
sides. Explainer docs stay deleted (temp-main retired them). The four
`creatures_data_general_*_tier.example.yaml` files become the single
`creatures_data_general.example.yaml`; the creature load is unchanged (157
creatures; `data/creatures_data_general_red_tier.yaml` still wins). Our build
log kept. Docs only; all specs pass.

**Left open:** Karthak's weapon. Karthak is only a deity (Stumpy's) in the
data, with no weapon; asked the author which creature or item is meant.
Stumpy's axe is the Last Laugh Axe (Battleaxe, Tier 1, Emotional).

## 9. Karthak grants the Battleaxe (2026-12-20)

Answer to entry 8: Karthak is Stumpy's god; Stumpy should be proficient with
the Battleaxe because of him. Asked to give the god that weapon.

**Done (v0.106 a):** deities.yaml takes an optional `weapon_proficiencies`;
Karthak's is `[Battleaxe]`. `EquipmentTraining.weapon_proficient?` counts the
deity of any Class's `choices.deity`. Stumpy now attacks with the Last Laugh
Axe without the Non-Proficient Weapon Penalty. Docs: equipment_design.md,
deities.yaml header. Spec in training_spec.rb.

## 10. Merge practical-clarke again; implement all doc changes (2026-12-20)

Asked: pull and merge `claude/practical-clarke-cb6hte` again, and implement
all of its doc changes in code (entry 9's list A–F, all of them).

**Merge (v0.107 a):** five new docs commits (defense as the one word; Steal
−2, Disarm no bonus; Break Free by the better Skill; traps and doors; auras;
Endurance). Clean, docs only.

**Ports (v0.107 b–d):** the inventory ownership check (`cd2f8bba`), input
cleaning (`368994ee`) and the scenario harness (friendly-mendel) brought over in
code; `simple_combat` is pending a rewrite (initiative is now rolled on the
tablets, Spells renamed). docs_review.md updated.

**Rules in code:**
- Comments and spec names: Primary Roll / Lead Opposing Roll, *defense* (v0.108 b).
- A save is the saver's Check: saved when save − cast ≥ Default Success
  Threshold; the cast lines show the margin (v0.108 c).
- Break Free rolls the better of Athletics and Acrobatics (v0.108 d).
- Endurance skill (Aligned for Fighter, Barbarian, Warrior, Feral, Ranger;
  Bard and Rogue come out Aligned by their inverse lists, ruling point 6 still
  open); Skill Uses catalog read by Feat choices (v0.109 b).
- Combat Maneuvers: rules module `lib/combat_maneuvers.rb` and specs for the
  tests file (v0.109 c).

**Left open:** the Maneuver as an action on the tablets; the tablet items
marked *Not built yet* in app_layout.md (Social creature adjust, *Your move*
tab name, Recent Action wording, Five-foot step).

## 11. Build the Maneuver action and the tablet items; Bard and Rogue Endurance (2026-12-20)

Asked: build the Combat Maneuver action and the four *Not built yet* tablet
items; Bard and Rogue get Endurance as Unaligned (ruling point 6).

**Done (v0.113 a):**
- Endurance in the Bard's and Rogue's `unaligned_proficiencies` (their
  Archetypes inherit it).
- Bull Rush, Steal and Disarm on the tablets: Main Actions under Mundane at a
  creature within Maneuver Reach on the Map. The player answers the charge
  distance or the item; the target picks its Athletics defense dice (Combat
  Pool, Reaction Action Minimum up) or No defense on its own tablet; both
  Rolls keep their Starting Value. A success pushes the token directly away,
  puts the item equipped in the attacker's hand, or drops it on the Map's
  ground pile. Specs: `spec/maneuver_flow_spec.rb`.
- *Your move* names the first tab by its title.
- Recent Action: *… is attacking you, you cannot dodge (Flatfooted)*; a hit
  that did major damage reads *critically hit … (N major damage)*.
- Adjust a creature in a Social Encounter (DM tablet); Back a Turn only in
  combat.

**Left open:** Five-foot step (no rule defines it); Mage Hand's Maneuvers;
a Disarmed item lands in the Map's ground pile, not the target's square.

## 12. Five-foot step; Steal may drop the item (2026-12-21)

Ruled: a five-foot step moves 5 ft as a Free Action, does not provoke, and
bars any other Move that turn. Also: "Steal might cause it to be dropped
depending upon choices."

**Done (v0.118 a):** the existing **Small Step** (encounter_design.md, the
glossary term) on the tablets: a Free Action on the player's own turn, no
Combat Pool, once per turn; closed after a Move, and Move closed after it;
closed while held, frozen or pinned. The token is moved on the Map as for a
Move. encounter_design.md says it costs nothing and does not provoke.
Spec: `spec/small_step_spec.rb`.

**Left open:** the Steal ruling; asked the author which choices drop the item.

## 13. Five-Foot Step, not Small Step; Steal drops the item (2026-12-21)

Asked: call it a five foot step everywhere, never Small Step. Steal: no
penalty for trying to grab it; the item falls to the ground unless the Steal
is a Critical, when a creature with a free hand may choose to catch it.

**Done (v0.120 a):**
- **Five-Foot Step** replaces Small Step in the glossary, encounter_design.md,
  the app docs, the code (`five_foot_step`) and the spec. Wording: 5 feet (one
  square), does not provoke, no Move after it that turn.
- **Steal:** the `Steal Penalty` config key is gone; a Steal can be attempted
  with no free hand. A success drops the item on the Map's ground pile. On a
  Critical (Critical Ace Threshold Aces and Critical Success Threshold Degree)
  with a free hand, the attacker's tablet asks *Catch it* / *Let it fall*.
  Docs: combat_maneuvers design, glossary, tests, config; skill_uses.md;
  app_actions.md. Specs: combat_maneuvers_spec, maneuver_flow_spec.

**Left open:** entry 12's Steal question is answered.

## 14. Group checks: Dismiss, cleared on save point and Phase, small dice (2026-12-21)

Asked: after loading save point 004 and a public Disguise / Perception check
against the Fox that only Lysander rolled, a button to dismiss the latest
check on both the DM and player tablets. Loading another save point (tiger
dream) left the check on screen: a save point load should delete the checks,
and a Phase change should hide the last one. Much smaller dice on these
cards, so the DM sees the rolls without scrolling.

**Done (v0.127 a):**
- **Dismiss** pill on the DM tablet's group check card (ends the check for
  everyone, `POST /api/dm/group_checks/:id/close`) and on the player's card
  (off that tablet only, new `POST /api/group_checks/:id/dismiss`).
- A Phase change and `PendingIssues.reload!` end every group check and clear
  the Recent Action. The checks' rolls stay in the Roll Log.
- Both cards draw dice twelve to a row, from the left.
- Docs: scenes.md → Group checks, pending_issues.md → Load data,
  android_app.md, tablet_design dm_tablet.md and cards.md. Spec:
  hidden_creatures_spec (dismiss, close, Phase change).

**Left open:** none. Only Lysander rolling was read as the DM's choice: the
save point's four PCs are all offered under *All*.

## 15. Session 013XLu2YEsH9scDmbjL3mZoH's changes (2026-12-21)

Asked: are the changes of session `013XLu2YEsH9scDmbjL3mZoH` implemented?
Answered: its docs (`docs/tablet_design/`) are in; the *App changes needed*
it lists (about 35) were not built. Asked: build all the app changes.

**Done (v0.133 a):** rolling.md, history.md, settings.md, frame.md, sheet.md
and dm_tablet.md:
- The roll window names the DM's Circumstance after the Bonus, reads
  *N Ace(s)*, and a Roll from a player's sheet on the DM tablet is in that
  player's colour (`dice_color` on the DM tablet's sheet).
- The dice table puts the player's own strips first for a shared action too.
- History: a Lore check shows no TN or bonus; the Round heading once per Round.
- Settings → Devices on the DM tablet while it views as a Character (the
  devices routes take the DM tablet, viewing or not), listing every choice.
- Sheet every 5 s and Notes every 10 s without live updates; the Compendium is
  not refreshed by time. The first tab's title also comes from
  `GET /api/initiative`.
- One **Unequip \<item\>** per item in the way.
- Phase → Social Encounter during a fight asks *End combat?* before the Scene.
  Adjust sends what is typed.

**Done (v0.135 a):** action_panel.md, cards.md, combat.md:
- Action card order: *Which skill?*, target, kind, Pool, Mana, toxicity, dice.
  *Free actions and reactions* on another's turn with both. An active Spell's
  tile reads what its strike costs (`strike_cost`). A Potion's or Scroll's card
  has its Spell's Range / Duration / Save and description. Magic toxicity is the
  target's meter (`toxicity` on each ally in `targets`); out of combat a Potion's
  or Oil's pop-up shows it (`toxicity` on the item). *How many dice?* out of
  combat is the d10 picker. The map comes back when another card is picked.
- Pending Roll: the player's own headline, one waiting line at the top, the
  reroll line and **Repeat**. Saves: every save on one card with one **Roll**,
  and **Automate saves** under it. *Open on the DM's page* replaces the other
  buttons.
- Combat: Free actions and *Waiting for: …* while Initiative is rolled; the
  acting creature's pool dice on the turn card always; no *Waiting for you*;
  Mana less everything pending (a cast's `mana_cost` until committed); the DM
  tablet's turn order shows each creature's Mana and Combat Pool.

**Done (v0.136 a):** level_up.md, new_character.md:
- A rebuild shows the character's Items on every step: under the Attributes on
  Race, Class and Skills; an *Items:* line on Feats, Deity, Spells and Name.
- A Cleric's spell series are drawn in their lowest version's Tier colour
  (`series_tiers` in the divine spell selection; `tier` on the level-up
  wizard's series options).
- The Skill description's *Description* heading is in its rate letter's colour.

**Left open:** social_encounter.md → which actions the panel offers out of
combat (asked the author). The *Not built yet* notes (Fire's bleeding
reduction, the flavour colours, a tablet with several creatures) are not app
changes and stay.

## 16. A crescent moon (2026-12-21)

Asked: the moon from a full moon to a crescent, so it is plainer what it is.

**Done (v0.137 b):** the tablet's Sky bar draws the moon as a crescent (the
website's sky already did). social_encounter.md → ① updated.

## 17. Out-of-combat actions, Fire and Bleeding, sheathed weapons (2026-12-21)

Asked:
- Out of combat the panel offers everything but Move, attacks and maneuvers
  included, resolved like a combat action; only the DM's phase change starts a
  Combat. The Five-Foot Step counts as a Move and stays out.
- Fire damage from any source (weapon, Spell, Item) reduces Bleeding by
  5 + the Fire damage, the 5 in a YAML. A Fire weapon inflicts no Bleeding:
  its hit splits into physical and Fire damage, and only the Fire part counts.
- Weapons are drawn or sheathed, each on its own; a sheathed weapon cannot
  attack and must be drawn first, typically a Main Action. Sheathing one's
  weapons sheathes them all. Ask whether to sheathe or keep them drawn when
  the phase leaves combat.

**Done (v0.138 c):**
- Out of combat every option but Move, the Five-Foot Step and End Turn is
  offered; maneuvers are no longer combat-only.
- Fire: `reduce_bleeding` (constant 5) and `no_weapon_bleed` in the Fire
  Damage Type (`encounter_config.yaml`). `apply_damage` takes 5 + the Fire
  damage dealt off Bleeding; a Fire weapon's hit inflicts none. The Fire dice
  note says both. encounter_design.md → *Fire cauterizes*.

**Left open:** sheathed and drawn weapons; questions asked.

## 18. Sheathed and drawn weapons: the answers (2026-12-22)

Answers: weapons start sheathed and stay equipped; sheathing costs what
drawing does; drawing is a Main Action unless a later Feat or Ability says
otherwise; natural weapons cannot be sheathed; hands are already limited by
equipping; a bow must be drawn, and combat does not draw anything by itself;
the prompt as combat ends goes to each player with a drawn weapon, stays until
answered, and the DM tablet answers for creatures no player plays.

**Done (v0.141 a):**
- `drawn` on the inventory Stack; unequipping sheathes. `Draw Weapon Action`
  and `Sheathe Weapons Action` (both `main`) in `encounter_config.yaml`.
- A sheathed weapon offers no attack or parry; *Draw <weapon>* per sheathed
  weapon and *Sheathe weapons* while any is drawn, on the tablet and on the
  DM's turn menu (`POST /encounter/draw_weapon`). In combat each spends a Main
  Action; out of combat none.
- Leaving combat asks *Sheathe your weapons?* (`downtime.sheathe_prompt`,
  `POST /api/downtime/sheathe`); a new Combat drops the question.
- encounter_design.md → *Sheathed and drawn weapons*.

Every carried weapon in the live data starts sheathed, monsters' included.

## 19. Icons, group check cards, All PCs, Act for, an opposed check (2026-12-26)

Asked:
- Steal, Disarm, Bull Rush and Unarmed have no picture: list every icon needed.
- A check the DM makes replaces the group check buttons with its result. A
  public check replaces each player's buttons with their Roll, or with who is
  rolling; results and the "who is rolling" card can be dismissed, a Roll
  cannot. Both cover the buttons until dismissed.
- An *All PCs* button for the second row.
- Remove *Act for*: the DM acts for a Character from the top menu.
- Fey Tollmaster: Stumpy's Deception against the Nametaker read as a success
  before the Nametaker rolled.
- No group checks on the DM tablet in the combat phase.

**Done (v0.154 a):**
- Icons: the list is in the reply (nothing to build until art exists).
- The DM's check made takes the panel's place until dismissed. A player
  outside a public check sees *Waiting for … to roll* with Dismiss
  (`watching`, `waiting_for`); any check card hides the skills, actions and
  loot until gone.
- Opposed checks: no per-roll Success / Failure, on the player's tablet or the
  DM's; the player sees who is still to roll, then the result against each.
- Second row *All PCs*. *Act for* removed.
- No group check panel, and no new check, in the combat phase.

## 20. NPC tabs; the author's icons (2026-12-26)

Asked: give the NPCs their own tab on the DM tablet's Character bar, like the
Player Characters (in place of *Act for*). The author added 20 icons in
`pending_icons/` for use.

**Done (v0.157 b):**
- The Character bar lists every NPC in the encounter after the Player
  Characters (Amber; *(hidden)* when hidden); picking one makes the tablet
  that NPC's own, in and out of combat. With more than six chips the bar
  scrolls sideways. frame.md → Character bar.
- Icons placed and mapped: Bull Rush, Steal, Disarm, Draw weapon, Sheathe
  weapons, Move, Five-Foot Step, Coalesce, Inspire Allies
  (`spell_icons.yaml`); Unarmed, Hand axe, Bite (all three), Claw, Gore, Tail
  Slap, Slam (`item_icons.yaml`).

**Left open:** four icons not identified (16 hammer on shield, 17 clasped
hands, 19 crossed swords, 20 sword and dagger) stay in `pending_icons/`;
asked the author. Still without an icon: Club, Essence shard, Key chain, the
three Tattoos, Reshape, Draw (ammunition).
