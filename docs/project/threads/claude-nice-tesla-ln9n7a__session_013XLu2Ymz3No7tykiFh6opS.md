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
