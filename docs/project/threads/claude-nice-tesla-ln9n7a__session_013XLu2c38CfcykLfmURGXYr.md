# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2c38CfcykLfmURGXYr`

## 2026-12-12 — Out-of-combat encounters (T-08)

Asked: read T-08 in [troubleshooting_issues.md](../troubleshooting_issues.md) and raise questions before coding it.

Answers given (author):
- Vitals: the downtime card's full set. All consumables. Tapping one shows its description and a form button (Potion → Quaff, self only; Scroll → Read, any target; Oil → Throw / Apply; other → Use), confirmed, then used at once; a use that needs a roll goes to the DM for approval and plays as a combat roll card, reactions included.
- Out of combat is combat without initiative: everyone acts at once, spending the Combat Pool (an item use typically 4 dice); Main Actions are not enforced; rituals (long casts that cost gold and time) are allowed. Every way the DM passes time resets the Combat Pool.
- Abilities: any that fits. NPCs in the encounter list count, and the DM can act for them. The DM tablet shows every pending request at once.
- Long casts show *Casting X, until …* with Stop casting / Finish.
- Downtime, Traveling and Social look the same; Looting shows the loot pile with Claim / Give; the Loot sweep happens once every player or the DM presses it.
- Order: vitals, skill categories, cast/ability, consumables. Built all at once, tested afterwards.

Open (asked 2026-12-12, not answered yet): pass-time controls on the DM tablet (answers 2 and 10 disagree); when ritual gold is taken and whether a stopped ritual refunds it; whether a bleeding drinker's potion is cast with the best Skill, its successes draining bleeding. Nothing built.

## 2026-12-15 — Skill category buttons the same width (issue 6)

Asked: the Knowledge button on downtime spans three button widths; every button should be the same width whatever space is left. Also: which troubleshooting items are still unaddressed.

Done: a short last row is padded with empty space (v0.233 a); issue 6 updated.

## 2026-12-15 — Starting dice, and issue 5, T-11, T-02, T-07, T-08, T-12, T-13

Asked: show starting successes and failures as small dice beside the rolled dice on every check (sheet, combat, out of combat); fix issue 5, T-11, T-02, T-07, T-08, T-12 and T-13. Answers to the T-08 questions left open: the DM tablet gets pass-time controls; ritual gold is taken at the start of drawing and not refunded; a potion is cast with the drinker's best Skill, and a healing potion drunk while bleeding uses that roll to reduce the bleeding.

Done:
- Starting dice: small blank green / red d10s after the dice in DiceView and on the dice table (v0.234 a).
- Issue 5: a Bard's Perform choices sorted best first, gear included (v0.234 a). T-11: trained Skills first in each category (v0.234 b). T-12 / T-13: the roll card's title, parameters line and result line (v0.234 b).
- T-07: equip rules on the server, with an "Unequip X?" question on the web and the tablet (v0.235 a). Assumptions recorded in T-07: two rings, the bag slot unlimited, ranged weapons count toward the two weapons.
- T-02: notes open full screen with pinch zoom, and show their images (v0.235 b).
- T-08: the out-of-combat view — vitals, consumables, rituals, casts, Looting with Claim / Give / Loot vote; the DM tablet's Act for and Pass time (v0.236 b – v0.237 b). Open: ritual Mana is not charged (open_items.md).

## 2026-12-15 — Public roll badge, and the DM's downtime group checks

Asked (mid-task): the PUBLIC ROLL / Waiting for DM badge on the title's line, at its right, the same size (done, v0.236 a). On the DM tablet, in place of "No combat", a group-check panel: a Silent / Public slider; player chips (All, each player); Perception, Sense Motive, Investigation, Appraisal, Lore; a circumstance box; Lore asks the DM for its type, and players never see the type, TN or bonuses — only that it is a Lore check, the dice and whether they succeeded. An NPC selector (None first): picking NPCs turns the skills into opposed pairs (Deception/Sense Motive, Sense Motive/Deception, Disguise/Perception, Perception/Disguise, Intimidate/Sense Motive, Sense Motive/Intimidate, Any/Any), the first the players' Skill and the second the NPCs'. Public + All prompts every player; otherwise only those picked; Silent shows the result to the DM only. Players also need their spells, items and Rituals out of combat (T-08 above).

Done (v0.238 a): the Group checks panel on the DM tablet and the player's *Checks from the DM* card ([android_app.md](../android_app.md) → Group checks). Choices made without asking, to confirm: each player is matched against each NPC; the side with the active Skill makes the opposed check (Any / Any: the players); ties and nets below the Success Threshold fail the checking side; the Circumstance applies to the players only; the server throws the dice (a player taps Roll); a Lore check still sends its TN to the tablet, which needs it to colour the dice, but never shows it.

## 2026-12-15 — "Ritual Mana" is just Mana

Asked: what "Ritual Mana isn't charged" meant — there is no ritual Mana; a Ritual uses the same Mana as the Spell. Answer: a bug in the tablet's Draw. The finishing cast of a Long Cast costs nothing (its Mana is paid when begun), but Draw never paid it, so a Ritual cost no Mana at all.

Done (v0.239 a): Draw pays the Spell's normal Mana for its Tier with the gold, refuses without enough, and the tablet shows it; nothing is refunded (encounter_design.md: a cancelled cast refunds no Mana). The open_items line is removed.

## 2026-12-15 — DM tablet's Group checks empty

Asked: the DM tablet's Downtime screen (screenshot from v0.240 b) shows only Silent / Public in a tall empty card — is it because no tablets are logged in? There should be buttons for the DM.

Answer: no — a layout bug. The empty cell that keeps a short row's buttons a third wide was a bare View with a wrap-content height, which takes all the height offered; the Silent / Public row grew to the screen's height and pushed every row after it out of sight.

Done (v0.241 b): those cells (`Ui.filler`) are 0 high — Group checks, Act for, Pass time and the Skill category rows. The screenshot and log are deleted.

## 2026-12-15 — Notes newest first

Asked: reverse the order of notes; the most recent first.

Done (v0.241 c): `GET /api/notes` lists the latest chapter first, and in each chapter the last note first (the reverse of the Notes page's order), so the tablet shows them so — old APKs too. The web Notes page keeps its order, where the DM arranges them.

## 2026-12-15 — An open note leaves room around it

Asked: an open note should not take the whole screen — most of it, with room to tap outside to close it; what is below should be reached by scrolling; a close button always visible.

Done (v0.241 d): the note opens in a panel inset from the screen's edges, the list dimmed behind it. Its title and ✕ stay fixed at the top; the body, DM text and pictures under them drag to scroll and still pinch to zoom. ✕ or a tap outside closes it. (`ZoomLayout.panel`.)

## 2026-12-15 — Downtime screen: Give, Spell groups, tiles; Status page bulk Save

Asked: on the tablet, tapping an item also offers Give; a Spell channeled from a potion shows the potion's name; Consumables as tiles like the sheet's Items; the Status page's device table with one Save and a Remove checkbox per row; no Special group on downtime — each special action listed; the sheet's Ritual button on downtime instead of every Ritual; the Ritual lists (sheet and downtime) by Spell group, in columns with an icon space and the group's description, a tap showing its versions; a to-do for an icon per Spell; downtime Spells as Spell-group tiles (a single version shown by its own name; a tap lists only the versions known, even one); suggestions toward a downtime screen with no scrolling.

Answers given (author): Give goes to any player Character or NPC in the encounter, needs the DM's approval, asks a quantity when there are several, and is out of combat only. The new layouts are for downtime only for now (combat may follow). A Spell group is the catalog Spell, with its description. Items four across, Spells three. The Status change is the device table only. Of the suggestions: the vitals compacted but on more than one line, the skill buttons in one row; the rest to be weighed after seeing this.

Done (v0.242 a): all of the above ([android_app.md](../android_app.md) → Out of combat; [device_assignment.md](../device_assignment.md)); the Spell-icon to-do in [open_items.md](../open_items.md). Give requests wait in memory (a server restart drops them).

## 2026-12-16 — Roll window, group-check screens, History of public rolls

Asked (with a screenshot, `device-logs/20261215-150649-olga.png`): the Consumable tiles are too tall; starting successes and failures before the dice, not after; a public roll is not rolled until the player taps a Roll button — the DM's approval only brings the button up — and the graphic can be replayed; the "Roll X?" pop-up replaced by the roll window itself, with Test Roll and Public Roll; *Bonus −2*, not *B−2*, on full-size screens (B is shorthand for the condensed Sheet); a separator between the PC and NPC buttons of the group checks; the player's downtime actions hidden while the DM asks them to roll a check, the vitals kept at the top; an opposed check titled *Deception check against Kael*; the *6 Dice TN 7, B+1* line gone, *TN 7, Bonus +1* in the centre of the check's title line, for every check; public checks in the History; only one check on the screen at a time.

Answers given (author): the Roll → Replay flow as proposed, and the same from the Sheet's pop-ups. Public Roll stays on offer after any number of Test Rolls. History means the History button on the DM tablet and every tablet. One check at a time means no list of finished checks to close one by one: a finished check closes itself when a new one comes.

Done (v0.258 a): all of the above ([android_app.md](../android_app.md) → Rolling, Group checks; [action_flow.md](../action_flow.md) → History). The tiles' empty fillers took the screen's height (now height 0). Actions come back once the player has rolled the check (my choice; the question about it was not clear). A player's own rolled part goes from their tablet once a newer check reaches them; on the DM tablet a check with rolls still out stays until closed. The screenshot is deleted.

## 2026-12-16 — Damage colours, History button, Give amounts, red Test Roll

Asked: the vitals' *Damage: Minor 9, Moderate 4* coloured by severity; the History button at the top right beside the vitals (on the DM tablet, to the right of Group checks); giving an item of quantity under 20 by a box per amount, in several columns, instead of a number field; the *TEST ROLL* badge red like *Waiting for DM*.

Done (v0.263 a): all four ([android_app.md](../android_app.md), [action_flow.md](../action_flow.md) → History). Severity colours follow the web HP bar (Major lightened a little to read on the dark card). Amount boxes five to a row; 20 or more keeps the number field.

## 2026-12-16 — Give, Olga's consumables, DM sees rolls, starting dice, spell icons, group-check rules

Asked: Give on the tablet shows no quantity buttons (`device-logs/20261216-100134-lysander.*`); Olga's oils and Potion of Darkvision are missing from her consumables (off the right edge?); a player's public roll (Olga's Survival) is not shown to the DM once rolled — only in History; the starting dice before the dice, not above them; spell tiles show black although icons were added; the group checks redesigned — *Initiator Rolls* (All, All PCs, each PC, All NPCs, each NPC) and *Opposed Rolls* (None plus the same) — with rules proposed: each initiator makes their own check; the opposed creatures roll once, their bonuses crossing onto each initiator's roll and each initiator's onto theirs, and their net successes subtracted from each initiator's.

Done (v0.267 a): the DM tablet's **Rolled** cards (closed with ✕); the starting dice always beside the first die (a full first row makes room); spell-group tiles use the spell icons (the to-do in open_items.md is removed). Not reproduced: the server sends all 8 of Olga's consumables in the repo's data, the tiles wrap, and the log shows no Give attempted on v0.265 — asked for the steps and a screenshot. The group-check rules are being discussed before any change.

## 2026-12-16 — Spell tiles, plain casts, Fudge, pools, Lore (any), thrown items, spell texts

Asked: spell tiles without *×3*, the Tiers instead at the top right, each in its colour (*0 2 3*); tapping a spell moves its tile to the top left with **Back** under it, the other tiles hidden, and its versions to the right with range, save and the like; the tile or Back undoes it. Stumpy's Spiritual Shield on Kael asked the DM about a fudge (no roll: it should be accept/cancel like Rage) and then showed an *Open on DM's page* button that did nothing. The Phase pop-up's *Roll* should read *Fudge*; the shared tablet's Initiative roll ignored each player's dice colour. After combat started and stopped Stumpy had 0 Combat Pool, and passing a Round did not give it back. Players get one **Lore (any)** button; the DM picks the Lore on approval, from the Lores the player knows plus Untrained, unseen by the player. Alchemist's fire and Acid jar are thrown: **Throw**, an *object* target (no Dodge save), never the thrower. Trivial, Lesser and Standard Ward all read *3 temp HP*. A Scroll's or Potion's pop-up should show its spell's description.

Done (v0.273 a): all of the above ([android_app.md](../android_app.md) → Phase, Roll Initiative, Initiative screen, Out of combat; [action_flow.md](../action_flow.md)). Combat Pools now come back at End Combat, and `time_passed!` resets them before anything else can fail. A Lore (any) check has no Test Roll (its dice are unknown until the DM picks). Not done: what a thrown item does on a hit (there are no damage rules for it in the code yet) — asked. The Sheet's Skill list still names each Lore. The group-check rules and the Give/Olga screenshots are still open from the previous instruction.

## 2026-12-16 — Heal potion refused, bleeding text, item Tier titles, thrown roll

Asked (with the pending issue *Conditions Display* loaded, and a hotspot log): Olga's *Potion of Heal Simple Wounds* was refused (*this item cannot be used now*) — why; its description lacked the bleeding reduction — missing from the data or left out; the item pop-ups should name a Potion, Scroll or any item with a Tier in its Tier colour with *Tier N* under it; throwing Alchemist's fire at an object only used one up — throwing needs a roll.

Done (v0.274 b): the refusal was a key mismatch — the downtime route looked for `item:8`, the turn menu keys it `item:item:8` — hit by any potion that rolls (Heal rolls for a bleeding drinker, and Olga bleeds in that data); it had never worked. Such an item now also asks **How many dice?** (the app sent none). The catalog has the bleeding text on Heal's channel; the pop-up showed only the Tier's description, and now adds the channel's. Tier-coloured titles with *Tier N* on the item pop-up and its confirmation. The new hotspot log shows only a tablet joining; it played no part. The Spiritual Shield logs pushed with it (`20261216-111102-stumpy.log`, `20261216-112703-device-d1a39f7d.*`, v0.268) show the problem fixed in v0.273 and are deleted. Not done: the thrown roll — asked which Skill, dice, Dodge, damage and what a hit on an object does.

## 2026-12-17 — Throwing rules for Alchemist's fire and Acid jar

Answers given (author): a throw rolls Martial; it is a thrown weapon and follows those rules — Combat Pool dice with the 4-dice minimum; at a creature it is an attack the creature can Dodge, dealing fire damage; at an object it is treated as a hit on a flat-footed creature — roll, work out the damage, and only show it, for the DM.

Done (v0.279 b): carried thrown Consumables are weapons (`thrown_consumables` in `equipped_weapons`: Ranged, the `thrown` tag's damage formula and Draw; Alchemist's fire `fire`, Acid jar `acid` — the acid is my reading of "same rules"). At a creature the downtime Throw starts the attack flow; a committed attack with one uses one up, in combat too, where they show as Attack options under Ranged. At an object the server asks the DM like a public roll; once rolled it spends the dice and the item and logs *… at an object: N fire damage* (or *miss*) for the DM's Rolled card ([android_app.md](../android_app.md) → Out of combat). The player's History shows that line too.
