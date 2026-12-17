# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2Ymz3No7tykiFh6opS`

## 1. A Compendium tab on the tablet (2026-12-10)

**Asked:** a Compendium tab in the app so characters can review the rules,
mirroring the website's Compendium page and showing identical information.

**Decided** (answers to questions):
- Fully native — no web pages on the tablet. The tab reads the same files the
  page reads.
- The DM tablet gets the tab too, with the DM-only groups.
- Mermaid diagrams: copy the Mermaid script into the repo (`public/vendor/`) so
  the website draws them without internet; the tablet shows each diagram's
  text.

**Done:** v0.171 b.
- Server: `/api/compendium` (+ `/spell`, `/school`, `/class`). The nav and view
  access moved to `lib/compendium.rb`, the text views to
  `views/_compendium_doc.erb`, and the page's HTML becomes the app's blocks in
  `lib/doc_blocks.rb`; the spell popup's derivations moved to
  `lib/spell_detail.rb`. Page and API share all of it.
  `spec/compendium/api_spec.rb` checks every text view says the same words as
  the page.
- Fixed on the way: the Glossary turned a `*` inside a code span into italics
  (broken HTML on the page).
- App: the Compendium tab (players and DM tablet): ☰ nav, Back, native text,
  Spell list with filters, Class cards, and the spell / school / class popups.
- Docs: `compendium.md` (The tablet's Compendium tab), `android_app.md`,
  `device_assignment.md`.

## 2. Skills chapter rewritten for players; Compendium opens on chapter 1 (2026-12-15)

**Asked:** the Compendium text is too technical for players: keep formulas to a
minimum. Clicking Compendium must not open the Glossary (it is the last entry).
Start with the Skills chapter, following the author's draft: intro, Advancement
Rate (levels 1–5, from the YAML formulas), Prowess (formula + an Attribute table
with headers and separated column pairs), From Prowess to dice (prose, the two
formulas, the table without the explanatory column), Acting untrained, Required
Skills, Magical Skills, the Skill List grouped by Attribute from the YAML, and
Set Skills with their tables. Every number must follow the YAML. The
configuration table stays, for the DM only. Other chapters later.

**Done:** v0.243 a.
- `proficiencies_design.md`: player sections rewritten from the draft. The
  sections the draft dropped (worked example, the Floor and Substitution
  abilities, Saves and Martial, Feats from ranks, Making a Skill Check) are kept
  as DM-only text, not deleted.
- `{{chart: …}}` tables worked out from config (`lib/rule_charts.rb`):
  advancement, attribute prowess, prowess dice, skills by attribute; derived
  `{{Maximum Dice Count}}`. Specs tie each chart to the code that plays the rule.
- `/compendium` and the app's tab open on chapter 1; a DM-only key lands there
  too. Config tables no longer appear in any player chapter (DM page only).
- Column pairs set apart on the web (CSS) and the tablet (table style).

**Open:** the Skills chapter says, as the author wrote, that a potion drunk with
Evocation lasts longer and may do more; no other rules document or code has that
rule yet.

## 3 — 2026-12-15: Skills chapter fixes

**Asked:** The potion text is mostly right: without ranks in a potion's Skill,
Evocation is used instead, so Evocation ranks set durations and checks (Heal,
for example). Clarify in one sentence at most. Add a formula row to the
advancement table, without floor. Part the Prowess column pairs with a gap that
shows no header grey, and center their values. Star Prowess 0's Competency and
note "untrained checks impose a −2 circumstance bonus, see below".

**Done:** v0.245 a.
- One sentence added under Magical Skills: Evocation stands in for a potion's
  Skill when you have no ranks in it.
- Advancement chart: a Formula row (`5 × level ÷ 3`, `level`, `2 × level ÷ 3`),
  worked from the config formulas with `floor()` removed.
- Attribute Prowess chart: an empty gap column between pairs, values centered;
  the tablet draws each pair as its own table.
- Prowess dice chart: `0*` and a note giving the Non-Proficiency Penalty from
  config, worded as a Circumstance *penalty*.

**Open:** the rules don't name the untrained penalty's Type; the note calls it
Circumstance, as the author did. The open question from entry 2 is settled.

## 4 — 2026-12-15: Dice Cap wording, Saving Throws section

**Asked:** "the remainder of Prowess ÷ 5" reads wrong; say "Prowess mod 5". Add a
Saving Throws section after Required Skills (author's text), with a table of
each Attribute's save and its description. Mark Martial "(required)" by its name
in the Skill List.

**Answers:** Every Class has two **aligned** saves and the rest opposed; the
class data, which gave most Classes two unaligned saves, is wrong and is fixed.
Save descriptions move out of `magical_tier_design.md` into `skills.yaml`, with
drafts for the author to correct.

**Done:** v0.250 a.
- Dice Cap line: `6 + (Prowess mod 5)`, numbers from config.
- `creatures_advancement.yaml`: each Class's two former Unaligned saves are now
  Aligned (Barbarian, Fighter, Warrior, Feral, Serf: Str/Con; Bard: Dex/Cha;
  Cleric: Wis/Cha; Druid, Wizard: Int/Wis; Rogue: Dex/Int). Sorcerer and
  Paragon unchanged. `creatures_design.md` and `creatures_tests.md` updated.
- `skills.yaml`: a `Saves` map (drafted descriptions; Int and Cha are new) and
  `required: true` on Martial. The save clauses left the Attribute paragraphs
  in `magical_tier_design.md`.
- `{{chart: saving throws}}`; the Skill List prints "(required)".

**Open:** the author to correct the six save descriptions, Int and Cha above
all.

## 5 — 2026-12-15: Intelligence save, Evocation and potions

**Asked:** The Intelligence save is not about a clear mind: it notices the
inconsistencies or inaccuracies in an illusion and recognizes it as one. Replace
the Evocation paragraph under Magical Skills with the author's text (Evocation
activates items regardless of Class; trained drinkers extend most potions'
duration, Evocation always substituting; Healing potions as the example).

**Done:** v0.251 a. `skills.yaml > Saves > int` rewritten; the paragraph
replaced, with small fixes only (possessive "potions'", "its", capitalized
Skill and Class names).

**Open:** the other five save descriptions stand unless the author corrects
them.
