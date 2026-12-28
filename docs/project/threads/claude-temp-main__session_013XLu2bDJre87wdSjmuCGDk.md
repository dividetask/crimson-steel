# Thread log

- **Branch:** `claude/temp-main`
- **Session:** `session_013XLu2bDJre87wdSjmuCGDk`

## 1. Skills screen space and recommended Skills (2026-12-21)

**Asked:** the Spot Check Skills screen (screenshot
`device-logs/20261221-135524-lysander.png`) leaves empty space between the
Skill description and Confirm: bring it down and lengthen the Skill lists.
Drop picked Skills from Recommended (back when unpicked). Investigation
recommended for Rogues, Arcana for Arcane Tricksters; Appraisal should not be
recommended to Rogues. List each Class's and Archetype's recommended Skills.
Before an Archetype is chosen, its Skills show in the Class's list as
*Skill (Archetype)*.

**Done:**
- Skills screens (New Character, level up, Spot Check): the description box is
  as tall as its text (at most 30% of the screen); the lists take the rest.
- Recommended drops a trained Skill (a Set Skill stays, for another subject).
- Appraisal off the Rogue list (Investigation was already on it).
- `Recommended Skills` takes Archetype keys too; first lists, proposed from
  each Archetype's aligned Skills and summary: Berserker / Weretouched
  Barbarian / Ranger Endurance, Bloodrager Evocation, Scoundrel and Paladin
  Athletics + Intimidate, Mountebank Disguise, Loremaster Investigation,
  Mystic Theurge Arcana + Lore, Prophet Perform (Oratory), Inquisitor
  Intimidate + Investigation, Gravewarden Perception, Arcane Trickster Arcana,
  Poisoner Craft (Alchemy).
- The Skills question names the character's Archetype (`archetype`); with one,
  its list joins the Class's; without, each Archetype's Skill the Class
  doesn't recommend shows tagged with its name.

**Open:** the author to review the Archetype lists, and Evocation on the Rogue
list.

## 2. Spot Check spells, spell screen, Calm Draw, recommendations (2026-12-21)

**Asked:** Lysander's Spot Check shows spells without their lower versions
(picked under old rules): tick the lower versions too, even past the points,
and let New Character and Spot Checks pick past the limit with Confirm off
until it is met. The spell screen: School and Subschool descriptions above the
versions, no *Tier N —* before the names. Name a Skill's use with the Skill
(Calm Draw: *Larceny (sleight of hand) check*; its +1 only to those checks
with the item). The empty space under the spells (screenshot
`device-logs/20261221-140149-lysander.png`). Healing off the Cleric and Druid
lists; Endurance on Fighter, Paladin and Barbarian; Evocation Unaligned for
Barbarians.

**Done:**
- Spot Check / level-up Arcane Study buys: a held version's lower versions
  come ticked in the suggestion (`with_lower_versions`). The app already let
  bought spells go past the points with Next off; series and Tier-count picks
  now go past their count too (New Character, Spot Check).
- Spell screen: School and Subschool lines (config descriptions, from the
  server's spell detail `schools`) above the versions; names without *Tier N*;
  School dropped from each card's facts; the versions box as tall as its cards
  (at most 55% of the screen), the groups take the rest.
- Calm Draw reworded; the Skill-use rule added to
  `docs/review/spells_conventions.md`. Spelled *sleight* (the Skill use's key).
- Lists changed as asked; Berserker and Weretouched Barbarian lists dropped
  (Endurance is now the Barbarian's). Evocation was already Unaligned for
  Barbarians (Aligned for Bloodragers); no change.

## 3. Archetype casting Skills never Aligned (2026-12-21)

**Asked:** Evocation Unaligned for Bloodragers. Rule: an Archetype's casting
Skill is Aligned only when it comes from the parent Class.

**Done:**
- Bloodrager: Evocation moved from Aligned to Unaligned.
- Mystic Theurge: Arcana (its arcane list's casting Skill) moved from Aligned
  to Unaligned; Lore stays Aligned. The only other break of the rule.
- Rule written in `creatures_design.md` → Casting Skill and the advancement
  config's header; `spec/archetype_spec.rb` checks every Archetype.
- v0.131 built (from f4fb0eb).

## 4. One branch: claude/temp-main (2026-12-21)

**Asked:** *temp-main* means `claude/temp-main`; the author deleted the
`temp-main` branch, and only `claude/temp-main` is used.

**Done:** the local branch renamed to `claude/temp-main`, tracking its
remote. v0.132 built (from 0d8f9b6).

## 5. Subschool reads as part of its School (2026-12-21)

**Asked:** on Clatter the School and Subschool lines look like two Schools.
Write them *Resonance: Creation magic…* and *Resonance (illusion): Subschool
of Resonance. Light, sound…*.

**Done:** the server's spell detail `schools` names the Subschool line
*Resonance (illusion)* and starts its text *Subschool of Resonance.*; the app
puts a colon after each name.

## 6. Every Tier on the spell screen; no scroll jump (2026-12-21)

**Asked:** show spells of every Tier while picking spells, the ones not yet
available marked so; knowing what opens later matters. Then: picking a spell
must not scroll the list back up.

**Done:**
- `SpellPoints.study_offer` adds `later`: the versions above what the Class
  may buy now, each with `unlock_level` (the first class level that allows it,
  counting Tier breakpoints and `tier_limit`). Level up, Spot Check and a
  second list's buy questions send them as `later`; per-Tier picks
  (Bloodrager) send the Tiers not yet open. New Character's spell blob lists
  them with `locked: true`; they are never accepted as picks.
- The app shows them greyed with *(Unlocked <Class> Level L)*; a group with
  nothing to learn yet has a faded tile.
- The spell screen's two boxes restore their scroll after layout
  (`InnerScroll.restore`), not by a post that could land before the list was
  measured and reset it to the top. Not seen on a tablet; inferred from code.
- v0.139 a failed to build (a duplicated block left in `Models.kt`, and
  `unlock` placed after `onTap` so trailing lambdas bound to it); fixed in
  v0.139 b.

## 7. Spells by School and Subschool; Murderous Command, Recharge, Coalesce (2026-12-23)

**Asked:** sort the offered spells by School and Subschool, each School in a
thin box named in small type, each Subschool in a box of its own inside it;
list the Schools and Subschools with their spell counts. Answers: Schools
A–Z; no-Subschool spells first; a one-spell Subschool still gets its box;
Tiers don't matter on the grid. Murderous Command is Enchantment
(compulsion), with a version at every Tier. Universal is gone and Recharge
was moved (the author didn't remember where). Add the missing Calling spell
(Coalesce).

**Done:**
- Counts given (series / versions): Augury 13/48, Convergence 5/15, Calling
  1/1, Enchantment 18/83, Pneumancy 12/57, Resonance 13/63, Illusion 7/33,
  Transmutation 17/49, Universal 1/6 (Recharge), none 1 (Murderous Command).
- Recharge → Pneumancy and the Universal School removed, as commit bfd559a on
  `claude/gifted-fermi-mazp4k` (never merged here) had done.
- New Subschool *compulsion* (Enchantment): "Forcing a creature to act
  against its will." Murderous Command written out as its own six-version
  series (Trivial … Superior), scaled like Command; versions drafted for the
  author's review.
- Coalesce moved from `spells_not_approved.yaml` into the catalog,
  Convergence (calling); its old `nature` casting Skill (merged away) became
  `druidic`.
- The catalog sends `spell_schools`; the app boxes the spell tiles by School
  and Subschool, A–Z.

**Open:** Command itself has no Subschool (only Murderous Command was named);
Coalesce has no icon.

## 8. Murderous Command reworked; Command is compulsion (2026-12-23)

**Asked:** Command is Enchantment (compulsion) too. Murderous Command by
Tier: Lesser moves to and attacks its nearest ally; Standard a 10-foot square,
extended a turn by concentrating as a Full Round Action (another save each
turn, only for those still under it); Improved a 30-foot radius with a Morale
bonus equal to the Tier on their attacks; Advanced everyone in range,
concentrating as a Main Action and directing their targets; Superior rank/2
turns with no concentration. Better names than *Trivial … Superior Murderous
Command*: e.g. Spiteful Command, Murderous Command, then names that say it
is an area.

**Done:** Command gets `subschool: compulsion`. Murderous Command rewritten
as asked, Tier 0 kept (one attack if in reach); Advanced and Superior keep
the Morale bonus (+4, +5) and Superior keeps directing targets. Names
proposed: Spiteful Command, Murderous Command, Mutinous Command, Bloodbath,
Puppeteer's Massacre, Fratricide.

**Open:** the author to confirm the names, and that Advanced / Superior keep
the Morale bonus and Superior keeps directing targets.

## 9. Confusion compared; Murderous Command range; subschools for every School (2026-12-23)

**Asked:** names and carried-over bonuses approved. Is there a spell like
Confusion, and how does it compare? Then: Mutinous Command and up are Medium
range; Puppeteer's Massacre and Fratricide hit every enemy in Medium range;
Fratricide lasts rank turns. Every School should have at least 2, preferably
4, Subschools, and every spell one; Enchantment has Charm, Compulsion and one
for Confusion. Suggest options; some Subschools may wait for future spells.

**Done:** compared Confusion to Murderous Command Tier by Tier. Murderous
Command's Tiers 2–5 Medium range, Tiers 4–5 enemies only, Fratricide rank
turns. Subschools proposed in chat, not yet applied.

## 10. Subschools, first pass (2026-12-26)

**Asked:** subschool review. Augury: Clairvoyance (keep), Communing (spirits
and gods), Telepathy, Foresight (empty for now); whether Detection merges into
Clairvoyance is open. Convergence: Calling, Conjuration, Translocation, and
Planar instead of Banishment, with Dimensional Space moving there. Enchantment
(Charm, Compulsion, Delusion, Emotion) and Pneumancy (Healing, Necromancy,
Blessing, Smiting) approved. Blindspot → Enchantment (delusion); Blind →
Pneumancy (necromancy); Message becomes Telepathy at every Tier, its Tier 0
one target who must whisper the message and reply. No Light or Sound
subschool; Evocation might become Creation; Resonance and Transmutation
subschools to be redone. Delete Elemental Dart: from now on a spell's group
holds only its Tier versions. Whether a spell may change School by Tier is
undecided.

**Done:** the approved subschools added and assigned (Augury except the
Detection / Clairvoyance spells, Convergence, Enchantment, Pneumancy); Blind,
Blindspot, Dimensional Space and Message moved; Message's Tier 0 rewritten.

**Open:** Detection vs Clairvoyance; Resonance and Transmutation subschools;
Grease and Slick are near-duplicates; Elemental Dart's deletion waits on the
NPCs in `data/` that know Acid / Cold Dart.

## 11. Subschools, second pass; Elemental Dart split (2026-12-26)

**Asked:** merge Detection into Clairvoyance. No spell changes School by Tier.
Resonance is real light and sound (an illusion's light is real), created,
altered or removed: no Light or Sound subschool; Evocation might be Creation.
Grease doesn't fit Ensnaring; Magic Vestments goes with Magic Weapon;
Transmutation otherwise approved. Merge Grease and Slick, deciding whether
they make grease or change friction. Split Elemental Dart (Acid and Cold Dart
stay) and check those spells don't already exist. Show the Schools (each with
a description), their Subschools and spells.

**Done:** Clairvoyance holds the Detection spells. The catalog refuses a
version that changes School or Subschool (abilities_design.md → Schools);
Disguise's Tiers 4–5, which became Transmutation, are now their own spell,
Reshape (True Disguise, Perfect Disguise). Transmutation subschools added;
Magic Vestments → Transmutation (imbuing). Elemental Dart split into Acid,
Electricity and Cold Dart (Tier 0 each; no other acid, cold or electricity
spell existed). School descriptions rewritten.

**Open:** Resonance subschools; Grease/Slick merge (a series can't have both
Tiers and object/area aspects) and its fiction; Reshape's subschool.

## 12. Subschools, third pass; Tiers 4–5 to pending (2026-12-26)

**Asked:** move every Tier 4 and 5 version into pending until the lower
Tiers are beta tested. Communing: "Communicating and negotiating with spirits
and deities"; Calling: "Conjuring empty living vessels for spirits to
inhabit". Augury approved. Conjuration needs work (matter and force differ;
Spiritual Weapon maybe not Convergence). Create Pit opens a portal to a new
dimensional space: Planar; why are Create Pit and Create Spiked Pit separate?
Remove Charm, its spells into Delusion. Recharge → Transmutation (imbuing).
Pneumancy gets a Soul subschool, with Harm, maybe replacing Necromancy.
Resonance: add Dampening; Light is Illusion; Elemental for fire, acid, cold
and electricity; Obscuring Mist (water vapor) into Resonance. Transmutation:
merge Telekinesis and Elemental, both about moving things.

**Done:** all of the above but Tiers 4–5. Soul replaces Necromancy (Harm,
Death Knell, Blind). Wisp went with Obscuring Mist into Resonance (elemental).
Light in Illusion puts it in the Arcane Trickster's pool.

**Open:** where pending lives and what happens to what uses Tiers 4–5;
Conjuration; the pits; Rending Chord, Spark Shower, Ward, Grease/Slick,
Reshape.

## 13. Tiers 4–5 set aside; Force, Warding; pits merged (2026-12-26)

**Asked:** Telekinesis: "Move physical objects without direct contact or
physical force". Tier 4–5 versions go to the pending file; the feats name the
spell's series, worded to keep working when Tiers 4–5 return (they come back
once the lower Tiers are tested). Force subschool yes; merge the pits; Rending
Chord is Illusion (it creates sound); Warding yes (Ward); Grease is friction.

**Done:** every Tier 4–5 version moved to
`docs/project/spell_review/spells_pending_tiers.yaml` (49 spells, each as it
stood; Reshape left whole), checked that every remaining version resolves
exactly as before. Arcane Touch and Tinker's Touch now step through "the next
version" of Detect Magic / Repair. Spec examples that needed a Tier 4–5
version were removed and are listed in the pending file to restore. Force
(Convergence): Spiritual Weapon, Spiritual Shield; Conjuration is matter only.
Create Pit is one series: Create Pit (Tier 1), Create Spiked Pit (Tier 2).
Rending Chord → Illusion; Ward → Warding. Loadouts naming Elemental Dart now
name Acid, Cold or Electricity Dart.

**Open:** Grease/Slick's subschool and merge; Spark Shower's subschool.

## 14. Alteration; Grease conjured; spell screen packed four across (2026-12-28)

**Asked:** combine Elemental and Ensnaring: Enhancement strengthens a
creature's body, this alters non-living matter. Grease creates grease after
all: Convergence. Spark Shower is Resonance? The spell screen (Bards and the
rest) wastes space: four spells a row, no empty space when a School has few
spells (squeeze the next School in), School frames that stand out from the
background, and the spell list about 75% of the space, 25% for descriptions.

**Done:** Ensnaring became Transmutation (alteration), "Altering non-living
matter" (Entangle, Web). Grease and Slick → Convergence (conjuration). Spark
Shower confirmed Resonance, now (elemental). Every spell has a Subschool. The
spell grid is four cells across; each School or Subschool box is as wide as
its tiles (up to a row) and the next packs in beside it; Schools in a 2 dp
Gold frame on Surface with a 13 sp Gold bold name, Subschools a 1 dp Dim
frame with a 12 sp Highlight bold name; the spell cards below take at most
25% of the screen.

**Open:** merging Grease and Slick (one target at Tier 0, an area at Tier 1?).

## 15. Grease and Slick merged (2026-12-28)

**Asked:** Tier 1 Grease may coat a target or a square; Tier 0 square only.

**Done:** one series, Grease: Slick (Tier 0, a 10-foot square, 1 turn) and
Grease (Tier 1, rank turns), Grease aimed at a creature or held item (it saves
or falls prone, and is coated: -2 Athletics, +2 Acrobatics, now Circumstance
for the old "situational") or at a point (`alt_target`). A creature-aimed
`alt_target` cast now leaves an Area only when it is centered on the creature
(Silence), so a coated creature carries no greased square. Casting skills are
Arcana or any Perform (Slick's; Grease had Percussion and Comedy).

## 16. Spell screen: five across, School text in the boxes (2026-12-28)

**Asked:** still a mess: the descriptions bigger and the spell list smaller,
halfway between before and now; the School and Subschool descriptions out of
the description area and into the spell listing; five spells a row.

**Done:** the versions below take at most 40% of the screen (was 55%, then
25%); the grid is five across; each School and Subschool box shows what it
covers under its name (catalog → `spell_school_text`), and the versions no
longer start with the School lines.
