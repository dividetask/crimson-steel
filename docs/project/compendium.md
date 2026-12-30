# Compendium

The Compendium is the in-app player handbook: every player and the DM use it to look up rules, terminology, and worked examples while playing. The DM reads it at `/compendium`; a player reads it in the app's Compendium tab (below), as their browser gets no page but Status (see `menu_layout.md`).

The Compendium is doc-driven. Every chapter on the page comes from a markdown file under `docs/common/` — no chapter content is hand-written into the Ruby side. Authors edit markdown; the app reads it; the page updates on reload.

It carries three bodies of content:

1. **The player's manual** — the player-facing half of each concept's design document, plus the Glossary, Spell list and Class list. Visible to everyone.
2. **Common Rules (DM)** — the *whole* design document for every concept under `docs/common/`, with its config table and canonical tests. DM-only.
3. **Website Design (DM)** — reference pages from `docs/website_design/` describing how this site implements the rules. DM-only.

## One document, two audiences

A concept's player prose and its implementer rules live in the **same file**, split by `@player` / `@implementation` markers. The file contract, the directives, and the authoring rules are defined once in [`../common/file_conventions.md`](../common/file_conventions.md) — that document is canonical; this one only describes what the page does with it.

The short version:

- `docs/common/<concept>/<concept>_design.md` holds both halves. A player sees the `@player` passages; the DM sees everything, with the player passages visually marked so the merged document can be reviewed at a glance.
- `@chapter <n> [title]` places the concept in the player's manual and names it there. No `@chapter` means the concept is DM-only.
- `{{Config Key}}` substitutes the live value from `<concept>_config.yaml`, so a worked example cannot drift from the value the code reads.
- A `>` path reaches a nested value or a catalog, and `{{table: <path>}}` prints one as a table, so the weapons, the Races or the Skill list in a chapter are the catalog itself rather than a copy of it.

There is no "which document is canonical" rule any more, because there is only one document.

## Page layout

Two panes, mirroring the Status page convention: a ~180px left nav and a content pane. The selected entry is highlighted. Sub-views are addressed by `?view=<key>`; the global URL stays under `/compendium`, and the menu's `Compendium` link opens the book at its first chapter.

The left nav shows, in order:

1. **Every chapter**, in `@chapter` order, each labelled with its number.
2. **The unnumbered entries** — Spells and Classes.
3. **Glossary** — always last.

**A numbered entry never sits next to an unnumbered one out of order.** Chapters run as an unbroken numbered block; anything without a chapter number falls below the highest-numbered chapter; the Glossary is always the final entry and never carries a number. A gap in the nav numbering should read as a missing chapter, not as an unnumbered entry that happened to sort between two chapters.

The DM additionally sees a **Common Rules (DM)** group and a **Website Design (DM)** group below the player entries. Every group renders from the same markup, so a chapter number reads identically wherever it appears; the Common Rules group and the Coverage table follow the same ordering rule as the player list.

When a sub-view contains a Mermaid diagram, the page loads the Mermaid renderer from `public/vendor/mermaid.min.js` — a copy kept in the repo, so diagrams draw on the hotspot with no internet. Pages without Mermaid blocks do not include the script.

### Chapter numbering and duplicates

Nav order comes from the `@chapter` directive, not from code. Nothing enforces uniqueness — if two concepts claim the same number, both render with a red duplicate badge in the nav and a flag on the Coverage page, so the clash is obvious on sight rather than silently resolved.

### View keys

| Key | View | Audience |
|---|---|---|
| `glossary` | The merged Glossary | everyone |
| `spells`, `classes` | The Spell and Class lists | everyone |
| `<concept>` | That concept's chapter of the player's manual | everyone |
| `common` | The Common Rules coverage overview | DM |
| `common:<concept>` | That concept's full page | DM |
| a `DesignDocs` key | A website-design page | DM |

`?view=dice` and `?view=checks` still resolve, to `dice_resolution` and `check_resolution`, so links made before the concept folder became the key keep working.

No key opens the first chapter. A player who requests a DM-only key (in the app) lands on the first chapter too.

## The Glossary view

The Glossary is the union of every glossary under `docs/common/`. The sources are **discovered, not registered**: `common_glossary.md` first (its definitions take precedence), then one group per concept folder carrying a `<concept>_glossary.md`. A glossary with no terms is silently skipped.

Within a source, each `## Heading` becomes a subsection and each `**Term**: definition.` paragraph a definition-list entry. Inline `code`, *italics*, and **bold** survive.

Term ownership is covered in [`../common/file_conventions.md`](../common/file_conventions.md).

## The Spells view

The page's Spells view is the tablet's spell screen ([player_creation.md](player_creation.md) → Spells: New Character, level up and the Spot Check), with nothing to pick. It overrides the filtered table of [abilities_spell_list_stub.md](../common/ui/abilities_spell_list_stub.md).

- **Groups.** One tile per catalog spell (its series): its icon and its name in the Tier Color of its lowest version. Each School is a gold-framed box with what it covers, on a row of its own; its Subschools are boxes in it, packed six cells across by the spell screen's rules (as wide as their groups, never under two cells, the even split, the L-shaped wrap, the last box of a row stretched). Schools A–Z, then within each the groups with no Subschool, then each Subschool A–Z; groups A–Z. 
- **A group's spells.** A tap on a tile shades it and opens its versions in a pop-up, lowest Tier first, under the group's name and its School (and Subschool): the name in its Tier Color, *Tier · Advanced · Range · Duration · Activation · Save*, *Damage* when it uses the default Spell damage, *Cast with* and its Skills, the description, *Channeled* and *Available as* its items. Above them, once: every Class's talent that changes the series, named with its Class (*Mage Hand Legerdemain (Arcane Trickster)*), then every condition a version inflicts and every property it has (Language-Dependent), defined. This is the only spell pop-up on the page: a version opens nothing more. **Close**, a click outside or Esc closes the pop-up.
- **School pop-up.** A tap on a School or a Subschool opens it larger, three groups across; a tap on a group shows that group's spells in its place.
- Nothing about a character: no picks, no counters, no *Unlocked* notes, no ritual warning.

The tablet's Compendium tab keeps the spell rows and filters (below).

## Common Rules (DM)

One nav entry per concept folder under `docs/common/`, plus a **Coverage** entry at the foot of the group. The group is built to mirror the player list above it: chapter concepts first in chapter order, each labelled `<n>. <chapter title>` exactly as the player entry is; then the concepts that are not in the player's manual, alphabetically; then Coverage last, in the position the Glossary occupies in the player list. Concepts are discovered by directory scan — `CommonDocs.concepts` — so there is no registry to update. `docs/common/ui/` is excluded: it holds this site's interface stubs rather than shared rules, and carries no concept file set.

Each concept page renders, in order:

1. A header line naming the chapter and linking to its player view (or noting that the concept is not in the book).
2. The **whole** design document, with `@player` passages wrapped in a marked block.
3. **Configuration** — the config table, every key including those marked `@dm`.
4. **Tests** — `<concept>_tests.md`, rendered as markdown. Never reaches a player.

A concept missing its design document renders an explicit gap rather than an empty page.

### Coverage

`?view=common` lists every concept against the four files it should carry, with each missing file called out. This is the review surface for the docs themselves: a concept that has drifted from the intended shape shows up as a row with holes in it, rather than as a page that quietly does not exist.

### Config tables

`<concept>_config.yaml` is rendered as a Setting / Value / Description table. Values come from the YAML; **descriptions come from the comments the file already carries**, so the table reads like the file and no description has to be maintained twice. The parsing rules (section dividers, which comment block belongs to which key, the `@dm` marker) are in [`../common/file_conventions.md`](../common/file_conventions.md).

The config table is the DM's: it appears on the Common Rules page, never in a player's chapter. The chapter names the values a player needs in its own prose and tables (`{{Key}}`, `{{chart: …}}`). A key marked `@dm` is badged.

## The tablet's Compendium tab

The Android app has a **Compendium** tab, on a player's tablet and on the DM tablet. It shows what this page shows, drawn natively — no web view ([android_app.md](android_app.md)); how it looks: [compendium_tab.md](../tablet_design/compendium_tab.md). It reads the same files through the same code, so the two cannot drift:

- **Access** is this page's: `dm?`. A DM tablet gets the Common Rules and Website Design groups; a player's tablet does not, and a DM-only key lands on the first chapter.
- **Nav.** `Compendium.nav_groups` (`lib/compendium.rb`) builds the nav for both. On the tablet it is the **☰** button at the top, which names the page on screen; picking an entry opens it. **‹ Back** returns to the page before, after a link or a pick.
- **Text views** (Glossary, chapters, Common Rules, Coverage, Website Design) are the page's own HTML — `views/_compendium_doc.erb` — turned into blocks by `DocBlocks` (`lib/doc_blocks.rb`): headings, paragraphs, lists, tables, code, definition lists and the player-facing boxes. A link to another Compendium view opens it on the tablet. A Mermaid diagram shows as its text: the tablet has no renderer.
- **Spells** is the spell rows (`SpellList.rows`), with the School / Tier / Skill filters and **Clear**; the page draws the spell screen instead ([The Spells view](#the-spells-view)). A spell's name opens its popup; its School opens the School's.
- **Classes** is the same cards. A class opens its popup — Proficiencies, Skills, the level table, Class Features and Archetypes, each archetype opening its own.
- **Popups** say what the web modals say: `SpellDetail` (`lib/spell_detail.rb`) and `ClassList` feed both.

The tab reads the server when it or one of its pages is opened — a doc edit shows on the next open, as a reload does on the page.

| Route | Answers |
|---|---|
| `GET /api/compendium?view=<key>` | the view shown (after the fallback), `dm`, the nav, and the page: `doc` blocks, the `spells` rows and filter choices, or the `classes` cards |
| `GET /api/compendium/spell?name=` | a spell's popup, or `spell: null` |
| `GET /api/compendium/school?name=` | a School's title and description |
| `GET /api/compendium/class?name=` | a class's popup, its level table already formatted, or `class: null` |

`spec/compendium/api_spec.rb` checks that every text view's blocks hold the same words, in the same order, as the web page.

## DM-only Website Design pages

Alongside the Common Rules, the Compendium surfaces reference pages drawn from `docs/website_design/`. These document *how the site implements the rules* — how a stub is defined, what it relies on, and the dummy data that drives it — so the DM can inspect and fix a feature while playing. They are **not** player content.

- **Registry.** Declared in `lib/design_docs.rb` (`DesignDocs::SOURCES`) as `{ key => { title:, path: } }`. Unlike the Common Rules, this registry stays **hand-curated**: `docs/website_design/` has no fixed per-folder file contract, so there is nothing to auto-discover, and the folder's `README.md` files are navigation for a repo reader rather than pages. The current entries are `combat`, `action_builder`, `combat_interfaces`, and `combat_test_data`.
- **Nav.** Rendered below the Common Rules group under a **Website Design (DM)** heading (`.compendium-nav-group`).
- **Access.** The standard `dm?` check, exactly as for the Common Rules.

These pages support the same `@function` and ` ```test ` stripping as the Common Rules, and render through the same `DocMarkdown` pipeline.

## Where the code lives

| Module | Responsibility |
|---|---|
| `lib/common_docs.rb` | Concept discovery, directive and marker parsing, `{{Config Key}}` substitution and `>` paths, per-audience rendering. |
| `lib/config_tables.rb` | `*_config.yaml` → table, including the comment-derived descriptions and `@dm` visibility. |
| `lib/catalog_tables.rb` | A nested config value or a catalog section → table, for the `{{table: …}}` directive. |
| `lib/doc_markdown.rb` | Shared kramdown + Mermaid rendering for every documentation surface. |
| `lib/glossary_docs.rb` | The merged Glossary. |
| `lib/design_docs.rb` | The hand-curated website-design pages. |
| `lib/compendium.rb` | View-key resolution, access and the nav groups, for the page and the app. |
| `lib/routes/compendium.rb` | The page; loads a view's content for it and the API. |
| `lib/routes/compendium_api.rb` | `/api/compendium` for the app's tab. |
| `lib/doc_blocks.rb` | The page's HTML → the app's blocks. |
| `lib/spell_detail.rb` | What a spell's popup says. |
| `views/compendium.erb` | Nav groups and the content pane. |
| `lib/spell_list.rb`, `views/_spell_list.erb`, `views/_spell_school_row.erb`, `public/js/ui/spellList.js` | The Spells view: the groups, their layout and the pop-ups. |
| `views/_compendium_doc.erb` | The text views' content, shared with the API. |

## Authoring checklist

The per-file rules are in [`../common/file_conventions.md`](../common/file_conventions.md). For the page specifically:

1. A new concept folder needs no code change — it appears on the next reload.
2. A new chapter needs only an `@chapter` line in its design doc.
3. Check the Coverage page after adding a concept: an unexpected "missing" is either a file you still owe or a filename that does not match the convention.
4. Any Mermaid block should be confirmed in a browser — the renderer fails silently, so a broken diagram simply does not appear.
