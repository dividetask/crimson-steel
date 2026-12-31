# Thread log

- **Branch:** `claude/temp-main`
- **Session:** `session_013XLu2abEC6DfDje4pdzRuY`

## 1. A tutorial in New Character and Rebuild Character (2026-12-30)

**Asked:** rework the create-character and rebuild-character processes to
include a tutorial / rules introduction. It starts with a very short
explanation of tier. Picking a class gives important information, such as the
differences between instruments. It should take less than 30 minutes to read.

**Done:** nothing built. Seven questions asked: where the tutorial sits in the
steps; which rules it covers beyond the steps; what "instruments" means; who
writes the text; whether it can be skipped and whether a rebuild shows it;
what the 30 minutes counts; whether the DM's browser wizard changes.

## 2. Where the tutorial sits (2026-12-30)

**Answered (question 1 only):** before choosing a race, briefly explain
fundamentals like magical tier. Assume races and classes are obvious. After
the class is picked, a quick rundown of its important aspects. Before spells,
a quick rundown of the spells offered to the class that are similar to D&D's,
and of its iconic spells.

**Done:**
- Draft text in `docs/common/creatures/creation_tutorial.yaml`, for review;
  nothing reads it yet ([player_creation.md](../player_creation.md) → Not
  built). Three parts: **Fundamentals** (five pages: tier, dice, attributes and
  skills, the combat pool, hit points / mana / magic toxicity), a **Class
  Rundown** per class, a **Spell Rundown** for Wizard and Sorcerer (shared),
  Cleric, Bard and Druid: an intro, the series like D&D spells, the iconic
  ones, and those that share a D&D name and differ (Healing Word).
- The Bard's rundown holds a `perform types` chart to be built from the
  catalog (instrument or not, the spells only that type casts, its Versatile
  Performance skills), since those lists change often.
- Every spell named was checked against what the server offers its class.
  Longest path (Bard) about 1,100 words, five to six minutes of reading.

**Open:**
- Is the text right; which spells to list.
- `skills.yaml` marks Perform (Sing) as an instrument.
- A Druid has no Spells step: where its spell rundown shows.
- Skipping the tutorial, and whether a rebuild shows it.
- Whether the DM's browser wizard changes (assumed not).

## 3. The outline, and building it (2026-12-31)

**Asked:** a new outline in place of the draft's.
- **Fundamentals, before Race:** four short pages: tier; magic toxicity; dice; attributes and skill rank in relation to dice.
- **Class rundown, after Class,** four to six points a class. All spellcasters: the Ritual Casting feat; spirits and the Hearsay spell; important spells to consider; wands. Bard: the performance options with descriptions; each performance's Versatile Performance and own spells; Bardic Performance and Unsettling Words. Barbarian: rage mechanics; Uncanny Dodge; Cleave and other worthwhile feats.
- **Each Archetype offered.**
- **Somewhere before the end:** the combat pool and actions; initiative; magic toxicity.
- **Right before Confirm:** the items of note they hold; the guidance bonus on magic weapons and armor.

**Decided by the author:**
- Sing is an instrument.
- Only the four classes played now: Barbarian, Bard, Arcane Trickster (with the Rogue) and Cleric.
- No skipping the tutorial. A rebuild shows it.
- Only the tablet's New Character and Rebuild Character; the DM's browser wizard is unchanged.

**Done:**
- `creation_tutorial.yaml` rewritten to the outline; the Druid, Fighter, Sorcerer and Wizard text is gone.
- Server: `lib/creation_tutorial.rb` renders the pages into the catalog (`GET /api/creation` → `tutorial`); the preview names the Items of note (`notable_items`). Spec: `spec/creation_tutorial_spec.rb`.
- App: four tutorial steps in `CreationScreen.kt` (before Race, after Class, before Equipment, before Review), turned a page at a time by Next and Back.
- Rules in [player_creation.md](../player_creation.md) → The tutorial; the screen in [new_character.md](../../tablet_design/new_character.md) → Tutorial pages.

**My readings, for the author to confirm:**
- Magic toxicity is asked for twice: a short page in Fundamentals on what it is, and the numbers with wounds before Equipment.
- The separate rundown before the Spells step is now the class guide's *Spells to consider* page.
- The Arcane Trickster's caster pages sit in the Rogue's guide, as the Archetype is chosen at level 3.
- The Cleric and Rogue got pages of my choosing (deity and domains, healing; Sneak Attack, skills and senses).
- Items of note are the magical ones. Starting gear is mundane, so a new character sees *You hold nothing magical yet.*
- Which Barbarian feats are worthwhile and which spells are listed are my picks.

## 4. Nothing twice; a walk through Cottonballs' path (2026-12-31)

**Asked:** nothing was meant to be said twice. Walk through what the players see, starting with Cottonballs.

**Done:** listed his path as a rebuilt level 4 Bard (17 pages), read from a copy of the campaign. Found: magic toxicity on two pages; 15 Items of note, most a bare name; Kesser's Ring not listed (no Tier or description in the data); the shared Rituals page names the other classes.

**Open:** which Items count as of note; whether the Rituals page is per class.

## 5. The exact text (2026-12-31)

**Asked:** to read exactly what he will read, and to have any images described.

**Done:** gave the rendered text of all 17 pages. There are no images.

## 6. The magic toxicity page; images (2026-12-31)

**Asked:** the magic toxicity page's wording, given in full; "about four days" is close enough though it counts from a full threshold. Describe images worth making, and consider diagrams and existing images.

**Done:**
- The author's wording is the Fundamentals page (grammar only: *leave*, *than*). The days come from the recovery divisor, so the page reads "about 4 days".
- Magic toxicity is now on that page alone: the *Wounds and magic toxicity* page (before Equipment) and the potion line on *Your items* are gone. The hit points and dying text went with it; it was never asked for.
- Images: proposed a list of diagrams, existing icons to reuse and art to make. Nothing built: a tutorial page cannot show an image yet.

**Open:** which images to build; the two points under entry 4.

## 7. Pictures, and every Item explained (2026-12-31)

**Asked:**
- The app already shows images: what did "requires a small server" mean?
- The author will make the images when they can. Until then keep the notes on what each should look like, and show where each will appear whenever asked what the tablet will show.
- Cottonballs should know about all of his items: not each potion or scroll, but the mechanics of each item, including ones not coded.
- Decorate as I think best.

**Answered:** it meant a small change to the server and to the app. The app shows pictures elsewhere, but a tutorial page was text and tables only.

**Done:**
- A page can hold one picture and rows with a small picture each ([player_creation.md](../player_creation.md) → The tutorial → Pictures).
- Seven diagrams drawn by the server from the rule values (`lib/tutorial_diagrams.rb`): tier, magic toxicity, dice, prowess, combat pool, initiative, guidance.
- Existing pictures reused: spell icons on the spells to consider, item icons on the Items, six Perform icons, and a portrait token from the collection for each of the twelve Archetypes (my picks, looked at on a contact sheet).
- Seven pictures the author is to make are named in `creation_tutorial.yaml` with a note each: the Sing, Dance, Oratory and Ventriloquism icons, and wide pictures for Magical Performance, Rituals, and Spirits and Hearsay. Each shows once its file is in `public/tutorial_images/`.
- The Gear page lists every Item with what it does; potions and scrolls have one row a kind.
- `bin/tutorial_walkthrough.rb <name>` prints what a character is shown, each picture named where it stands.

**Left open:**
- Items the rules do not know say only what their own description says: Alric's Locket (*An ordinary looking silver locket*) and Kerosene (nothing). Kesser's Ring gives Kesser's Gambit, whose text points at a table it does not show. The author writes these on the Item; `data/` was not touched.
- Item lines reuse the sheet's wording, which says *Critical* and *Success* where the tutorial says *ace*.
- Not seen on a tablet: the diagrams were checked in a browser, and the app draws them with AndroidSVG.

## 8. Fewer Items; the ring; the locket's notes (2026-12-31)

**Asked:**
- Do I see the notes about Alric's Locket?
- The Trailmix Bag contains endless food, and Cottonballs doesn't remember where he got it.
- No need to explain mundane items, or his weapons and armor.
- Explain that the ring creates random effects in response to another action, such as a failed or successful check, potentially reversing it.

**Answered:** yes: four shared notes in the chronicle (*Orman Harrington Request*, *The Locket*, *Return of the Locket*, *A Botched Bribe*), and the note on the man who hired the party.

**Done:**
- The Items page leaves out weapons, armor and mundane Items. Cottonballs' is his drums, two wands, the Trailmix Bag, Alric's Locket, Kesser's Ring, and a row each for potions and scrolls.
- Kesser's Ring's description (`equipment_config.yaml` → *Unique Items*) says what the author asked; its row no longer repeats the talent's text, which pointed at a table.

**Open:** the Trailmix Bag's and the locket's words are their descriptions in `data/equipment_data.yaml`, which I did not change: asked whether to write them there, with the text proposed.

## 9. The bag's and the locket's descriptions (2026-12-31)

**Asked:** the locket was stolen by Petey from Lysander's backpack, which the players know now, so leave that part out. Put more details about the locket. For the bag, say *you* don't remember, not *Cottonballs*.

**Done:** both descriptions written in `data/equipment_data.yaml` (the author's data, changed as asked):
- **Trailmix Bag:** its food never runs out; *You don't remember where you got it.*
- **Alric's Locket:** the picture inside and who it shows, who hired the party to steal it and his story, Alric taking it back, and its return from the cultist. From the shared notes in the chronicle. Who in the party held it, and how it reached Cottonballs, is left out.

## 10. What Cottonballs saw in the locket (2026-12-31)

**Asked:** Cotton also looked in the locket and saw his goat.

**Done:** the locket's description says so (*When you looked, you saw your goat*), beside what Lysander saw. Why the picture differs is not said.
