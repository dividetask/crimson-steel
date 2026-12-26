# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2aRKtT1UnsxjtYaQHR`

This file was started late, at entry 5; entries 1–4 are summarised from the
thread's commits.

## 1. DM tablet Sheet tab (2026-12-09)

**Asked:** test the combat flow from the tablet; the DM tablet needs a Sheet
tab.

**Done:** v0.140 a — the DM tablet's Sheet tab opens any creature's sheet
(*Current turn*, *Other sheets*).

## 2. Specs never depend on `data/` (2026-12-09)

**Asked:** "Tests should never depend on data".

**Done:** v0.141 a — `lib/data_dir.rb` (`CRIMSON_DATA_DIR`); the specs run on a
temporary directory and the `docs/*.example` files.

## 3. The DM approves every public roll (2026-12-09)

**Asked:** the DM gets a chance to fudge every public check; test checks need no
approval. Players are not offered the roll until it is approved.

**Done:** v0.142 a — roll approval on the phones, the laptop and the DM tablet.

## 4. The DM's modifier and damage editing (2026-12-09)

**Asked:** the DM adds a modifier to any roll, on the fudge line; the DM edits
damage numbers (afflictions included) from the tablet. Answers: shifts the TN,
does not propagate, any roll, stacks.

**Done:** v0.144 a. Another thread later made the modifier the roll's
Circumstance (v0.156, T-13).

## 5. Redesign the tablet character sheet (2026-12-10)

**Asked:** the sheet "looks ugly and is difficult to read": name coloured by
Tier; *Tier 2, Level 6 Halfling Bard 2/Cleric 4*; vitals in two columns;
Attributes (green / red `*`) | Conditions (Major and Moderate damage, not
Minor); Skills | Abilities; Items moved onto the sheet, smaller, with icons,
Discard confirmed. Also: find the overwritten version of
`troubleshooting_issues.md` and review its other entries.

**Answers:** both the player and the DM tablet; the map token is the icon, add a
portrait field; the tab after the name was a mistake; keep Speed, Initiative,
Perception and Spells, and treat the layout as a general idea; add AndroidSVG
for the item pictures; keep the app in portrait; restore the old entries and
edit them; the sheet first, then the rest.

**Done:** v0.182 d (built as APK v0.182) —
- Server: `SheetLayout` (header line, Attribute changes and parts, Skill
  Category letters and dice math, Conditions); `/api/sheet` sends them with
  `icon`, `portrait` (`metadata.portrait`, new) and the inventory. The server
  refuses to discard a Tattoo; the web Discard asks first and is gone for
  Tattoos.
- App: the new sheet with Attribute and Skill pop-ups (Test Roll / Public
  Roll) and item tiles with an item card; the Items tab removed; portrait only;
  AndroidSVG draws the item pictures.
- [troubleshooting_issues.md](../troubleshooting_issues.md): T-01 to T-15
  restored from `6d4d8a0`, with T-03, T-04, T-05, T-06, T-11 and T-14 marked
  fix pushed.

**Left open:** T-12 (roll result layout), T-13's waiting text and showing the
DM's modifier, T-07 (equip rules), T-01 / T-02 (Scene and Notes), T-08 (the rest
of the out-of-combat view), issues 4 and 5.

## 6. Sheet follow-ups (2026-12-10)

**Asked:** the header letter spacing looks strange (screenshot
`device-logs/20261210-134438-cottonballs-…-1.png`); copy each Player
Character's current picture for the portrait; move Speed, Initiative and
Perception above HP, larger, with Perception as one number, its Prowess; show
each Skill's Prowess instead of its ranks; with one or more spellbooks, make
Spells narrower beside a spellbook picture that opens every book, separated.

**Done:** v0.186 a — section headers lose their letter spacing (every screen);
`public/images/portraits/` holds copies of the four PC pictures, named in
`metadata.portrait` in `data/creatures_data_pcs.yaml`; a Speed / Initiative /
Perception row above the vitals; Skills show Prowess; `/api/sheet` sends
`perception_prowess`, each Skill's `prowess_value` and `spellbooks` (each
carried Ritual book with its spells by Tier), and the app's spellbook pop-up
lists each book under its own name. Spellbooks are taken to be Ritual books
(the `inscribable` items).

## 7. Bigger portrait; stats beside it (2026-12-11)

**Asked:** the portrait much bigger, a third of the width, with Speed, HP,
Mana and Toxicity beside it in the second third; portrait and token open full
screen on a tap; Initiative shows just the number; Speed in feet; the token to
the right of the portrait, before the name and Tier.

**Done:** v0.196 a — the sheet's top block: portrait (first third), then the
token, name, Tier line and "?", and under them Speed, HP, Mana, Toxicity |
Initiative, Perception, Damage Reduction, Damage Resilience, Combat Pool (the
third column is my placement of the rest). Tapping portrait or token shows it
full screen. The header is no longer pinned, except the DM tablet's sheet
picker.

## 8. Undo the top block for now; even item tiles (2026-12-11)

**Asked:** the new screen doesn't look good: undo the latest UI changes for now,
to compare with what it was. Item boxes in a row should all have the same
height (screenshot `device-logs/20261210-202008-cottonballs-…-1.png`).

**Done:** v0.197 a — entry 7 (v0.196 a) reverted, code and android_app.md; its
thread entry stays. Item tiles in a row take the row's height.

Found in the same screenshot: many item tiles had no picture although the
server names one. Pictures are shared (every potion is `potion.svg`), and the
image loader told only the first tile waiting for a picture that it had
arrived. v0.197 b: every waiting tile is told.

## 9. The top block as sketched; skills and abilities (2026-12-11)

**Asked:** (with a sketch over the v0.196 screenshot) keep the Speed /
Initiative / Perception row and the two-column vitals as they were, only
narrower, with the portrait to their left; "Feat to choose" becomes
"5 Remaining Feats" in red; Skills ordered Aligned, Unaligned, Opposed, then
alphabetically, the letters coloured to hint which is better; an Ability's
description shows under its name, toggled by tapping; the skill number becomes
"8d  B+2" with the green asterisk beside it.

**Done:** v0.202 a — the top block as sketched (portrait left third; token,
name, Tier line and "?" beside it; the stats row and the vitals under them;
portrait and token full screen on a tap; Speed in feet, Initiative a number).
The server names the line *N Remaining Feats* (web too) and marks it
`pending`; the app shows it in red. Skills sorted and coloured A green,
U amber, O red, with dice and bonus. Abilities expand in place.

## 10. Save line, roll dialog text, ability pop-ups back (2026-12-11)

**Asked:** in the Attribute pop-up, drop "Aligned/Opposed" and the ranks from
the Saving Throw; put a green "Good Save" or a yellow "Bad Save" before the
dice. In the roll dialog: no "Dice 10 10 7 3 2" line; "Success (5 successes)"
with Success larger; "Wisdom Check (TN 6)" instead of the name and a
"7 dice @ TN 6" line; no character name. Abilities back to a pop-up.

**Done:** v0.205 a — a Save is Good unless every Class lists it as Opposed
(the code's own `good_saves`). The roll dialog's title carries the TN (it
follows a DM's change to it); the result reads the outcome large, then the
count; the crit count stays when there is one. Abilities open a pop-up again;
the Remaining Feats line stays red.

## 11. The Skill pop-up names its category (2026-12-11)

**Asked:** under the Skill's name in its pop-up: Aligned Skill (fast
progression), Unaligned Skill (medium progression) or Opposed Skill (slow
progression), in the colour of its letter.

**Done:** v0.205 b — shown for a trained Skill; an untrained one has no
category, so none.

## 12. Vital pop-ups with the manual behind "?" (2026-12-11)

**Asked:** tapping a vital opens a pop-up. Damage Reduction: heading, "All
damage taken is reduced by this amount", yellow "2 Points of Damage Reduction
(+1 Armor + 1 Rage)" (the word Armor, not the item). Damage Resilience the
same, "Increases the amount of damage required to upgrade the severity of
wounds." Combat Pool: "16 Dice", then small lines for the Budget, the dice
blocks and what is left. Hit Points: maximum with its formula, Death Threshold
(2 × max), Wounds with remaining HP and Minor pink / Moderate orange / Major
red. The same pattern for Mana and Toxicity. The sheet's top-right "?" goes;
each pop-up gets a "?" opening the manual's most relevant heading and
paragraph. Olga shows no equipped items though her leather armor counts.

**Done:** v0.208 a — `lib/sheet_cards.rb` builds the cards (`vitals.cards`);
the app shows them, with "?" opening the manual passage (a player-manual
paragraph or a Glossary entry). Added a Damage Reduction Glossary entry (the
manual had none). The Death Threshold uses the Death Multiplier (2). Mana:
maximum with its parts, then remaining and spent; Toxicity: amount, threshold
with its formula, how far over, and its Death Threshold. Attribute and Skill
pop-ups keep their math, now always gold and tappable.

**Open:** Olga's equipped items come through from the server with the repo's
data (+1 Leather armor, Gary Axe, …); asked where they were missing.

## 13. Spells pop-up; Toxicity thresholds; the Toxicity manual text (2026-12-11)

**Asked:** tapping the spell list opens every spell with its full description
(scrolling). The Toxicity pop-up: Magic Toxicity (description kept, yellow
amount), then H2 Magic Toxicity Threshold in orange ("36 Threshold (18 Cha x 2
Tier)") and H2 Death Threshold in red ("72 Threshold (18 Cha x 2 Tier x 2)").
The manual's Toxicity text is wrong: beneficial buff spells add no toxicity;
potions do; healing spells do, potion or not; no environmental exposure. Asked
what the Toxicity Threshold Minimum is, suspecting it confuses a spell's
minimum with creatures.

**Done:** v0.211 a — Spells pop-up (Range / Duration / Activation / Save and
the description per spell, from `api_spell_card`); Toxicity card as laid out,
smaller headings for its second and third sections. The manual's opening
Toxicity paragraph rewritten from the corrections, without the Minimum.

**Open:** asked whether to drop the Minimum rule itself, whether the rest of
the Toxicity section (Toxicity Block, Toxicity Damage, positive / forced
kinds) is right, and that casting a spell adds toxicity to the caster in the
code today.

## 14. Spacing, softer yellow, the Toxicity rules rewritten (2026-12-11)

**Asked:** "(+2 Tier + 1 Armor)" needs a space after every sign. A softer
yellow for the sheet's descriptions. The Toxicity Threshold Minimum of 1 is
fine, but say "never below 1" instead of the term. Only healing spells (and a
few exceptions) give Magic Toxicity, always to the target, never the caster;
potions give it to the drinker, more for healing potions; scrolls count as
casting. Rewrite the whole description accurately and succinctly.

**Done:** v0.212 a — "(+ 2 Tier + 1 Armor)"; `Ui.YELLOW` is now a soft
yellow. The Magic Toxicity section of conditions_design.md rewritten: a short
player half (sources, the threshold never below 1, what happens over it, death)
with the positive / forced bookkeeping moved to the implementation half; the
pop-up's "?" shows the whole player half, and its blurb was rewritten to match.
`Death Multiplier` is written 2, not 2.0, so the manual reads "2 ×".

**Open:** the casting engine adds a spell's toxicity to whoever casts it, and
only potions (and the DM's override) carry an amount today, so a potion fed to
an ally lands on the feeder and healing spells add none on their own. Asked
how much toxicity healing spells give before changing it.

## 15. Skill ranks, Attribute descriptions, "Bonus"; toxicity lands on the target (2026-12-11)

**Asked:** each Skill's ranks right before its name, in a lighter shade of its
letter's colour, a few spaces after the letter. An Attribute's pop-up shows a
description under its name and value math. Pop-ups say "Bonus +1"; the sheet
keeps "B". Answers on toxicity: a healing spell's amount is already in its
YAML; Harm (and maybe Recharge) give it too, as their YAML entries say; a
healing potion imposes the potion's toxicity plus the healing spell's, added;
a Cleric's ability reduces the toxicity of spells they cast, not potions.

**Done:** v0.213 a — the sheet changes (Attribute descriptions from the
manual's Attributes section). Casting now lands the Spell's own
`effect_hash.saturation` (never below `minimum_saturation`) on each target,
never the caster; a Potion or Oil adds its own on top, in combat and out;
Improved Healing takes Tier × 2 (Tier 0 as ½, never below 1) off a beneficial
Spell its holder casts, not off a Potion; the target's Saturation Resistance
comes off without going under the minimum; a positive Spell refused on a target
over its threshold lands none of its Effects there. Scrolls and Wands are
casts, so their Spell's toxicity applies. Encounter and Equipment design docs
updated.

**Open:** Raise Dead's per-point toxicity (`saturation_per_major_cured`) is
not applied by the engine; the DM sets it.

## 16. Spell cards, Ritual Book heading, magic Item mechanics (2026-12-11)

**Asked:** more space between spells in the Spells pop-up, names in their
Tier's colour, each with its school and casting Skills; "Ritual Book" above
the book picture like "Spells" above the spells; the Ritual book pop-up laid
out the same as the Spells pop-up. Magic weapons and armor need their rules
explained (armor's Damage Reduction and Resilience from its type and
enchantment); the Wyrd Bow of Myrth is a +1 emotional weapon and that must
show even with no description.

**Done:** v0.216 a — spell cards (name in Tier colour, school, Range line,
"Cast with" Skills, description; more space), shared by both pop-ups;
"Ritual Book(s)" heading. `lib/item_mechanics.rb` words an Item's rules for
its card: a named Item's kind (*+1 Wrathful Longbow*), a weapon's +X and its
enchantment with its Damage Type's rules, an Armor's Damage Reduction and
Resilience and their source, an Item's Guidance.

**Open:** a Shield's own bonus is not described yet.

## 17. Tattoos, icons, magic glow, Prayers, data fixes (2026-12-11)

**Asked:** a Tattoos section on the sheet's Items, shown only when there are
tattoos, so tattoos leave Equipped. Icons: Ring of Shooting Stars has none,
Orin (Key) looks like a gem, a better axe, and a blue glow around magic items.
Sleeping Death Poison is carried by Lysander. Remove the ritual book from
Stumpy's inventory. Clerics, Stumpy included, get Prayers where the ritual
book is, listing the Invocation rituals they can cast; a cleric with a ritual
book shows both.

**Done:** v0.220 a — Items grouped Equipped / Carried / Tattoos / Sell Pile.
New battleaxe, key and holy-symbol icons (Lorc, game-icons.net, CC BY 3.0).
Ring of Shooting Stars → ring.svg; a named Stack can have its own map entry
("Orin (Key)" → key.svg). Inventory rows carry `magic`
(`ItemMechanics.magic?`); the app draws a blue aura behind those icons.
`/api/sheet` sends `prayers` (Sacred Rites spells) and the app shows a Prayers
box beside the Ritual Book. Data: Sleeping Death moved from the party stash to
Lysander; the Adept Healing Manual removed from Stumpy.

**Open:** named items with no Tier and no magic in their Type (Narn, Martha,
Orin, Petey) get no glow.

## 18. Notes for the DM, Phase on the tablet, Roll Initiative, fudged turn order (2026-12-11)

**Asked:** the DM needs a notes page and to change the Phase; the Initiative
tab's title follows the Phase (Combat → Initiative, Social Encounter →
Encounter, Looting → Loot, else the Phase's name). Remove Roll Init from the
website's Combat Tracker. Start Combat puts a Roll Initiative card on every
player's tablet and rolls the other creatures silently; a player's roll is not
shown on the other tablets and puts them in the order. Picking Combat on the DM
tablet shows the creatures with a place in the turn order to fudge to; all
rolls are made on the server first, then the fewest dice are changed to reach
the places, and the players' tablets throw those dice. "Does this make sense?"

**Done:** questions asked, nothing built.

## 19. Answers; Shared tablets; troubleshooting notes; roll cards and the damage card (2026-12-12)

**Answers:** DM notes read only for now. The tab title follows the Phase on the
DM tablet too, and tapping the title sets the Phase. Picking Combat starts the
fight once the fudge pop-up is confirmed; picking another Phase ends it, after
an *are you sure*. The website's Start Combat offers the fudge too. Players
without a tablet are rolled like NPCs; a new **Shared** device option plays
every Player Character with no tablet: a second row *Current, Olga, Stumpy*
(Current follows the turn; the name flashes when it switches), one Roll
Initiative button rolls them all. The first turn waits for every tablet player;
the DM has **Roll All**. Creatures added mid-fight join, rolled silently, when
the Round ends. Only the roll animation is kept off other tablets. No reroll on
the website. Any place may be picked. Effects on Initiative may apply after the
fudge. Unfudged creatures may move.

Also asked, for later parts: fix the open items of
[troubleshooting_issues.md](../troubleshooting_issues.md) (T-08, the
out-of-combat view, goes to another thread); confirm Automate Turn for a
player; *No map*; a roll card shown at once with its dice, Roll disabled, TN
*?* and what it waits on (*Goblin deciding on defence*, *Waiting on Reaction
Opportunities*); *cannot dodge (flatfooted)* / *(no dice)* with Confirm; the DM
approves a roll before it is made only, and approves damage from the tablet on
a small card — *Olga Hits Goblin with Greataxe (13 success)*, a line per damage
type with its breakdown, a line of Minor / Moderate / Major, the total and the
threshold (weapon threshold + Damage Resilience) editable, **Confirm**.
Agreed to push in three parts.

**Done (part 1, v0.222 a):** Phase and tab title, the DM tablet's Phase picker
with the fudge pop-up and *End combat?*, the website's Start Combat pop-up and
Roll All (Roll Init removed), held-back Initiative with the Roll Initiative
card, `Encounter::InitiativeFudge`, joining creatures, Shared tablets, the DM
tablet's Notes tab.

**Open:** parts 2 and 3. The website's Phase dropdown still only changes the
view; it neither starts nor ends a fight.

**Done (part 2, v0.223 a):** a player's Rolls share by themselves once all
are in (troubleshooting issue 4); the DM tablet's damage card (headline, a line
per damage with its reckoning and split, the total and Threshold editable,
**Confirm**) and the page's **Threshold** field; the waiting roll card (dice,
*TN ?*, Roll greyed out, what it waits on); *Cannot dodge (flatfooted)* /
*(no dice)* with **Confirm**; *Automate Olga's turn?* on the page and the
tablet; *No map* in the map picker. The damage-screen screenshot
(`20261211-161335-device-d1a39f7d`) is deleted.

## 20. Aces count 2 successes (2026-12-12)

"Aces are, by default, 2 successes not 1." The damage card counted an Ace as
one Success, with the rest under *Ace*. Now an Ace counts 2 successes (the
default `critical_modifier`), and the *Ace* term is only what the Damage Type
adds beyond that (Emotional damage, for one). Physical damage has no *Ace*
term. v0.224 a.
