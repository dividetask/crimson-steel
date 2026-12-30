# Chronicle Notes Browser Stub

A Chapter-organized browser of every Chronicle Entry. Renders the full notes view as a standalone page: DM Notes and Creature References ("Characters of Interest").

See `ui_conventions.md` for shared rules, including the Tier Color mapping used by embedded Creature References.

## Layout

A vertical scroll of sections, stacked top-to-bottom:

1. **Chapter filter tabs** — `All`, followed by one tab per Chapter from Chronicle's *List Chapters* entry point (in number order). The currently-selected Chapter tab is rendered in the selected state. To the right of the last tab, in the tabs' font, a **Session Summary** button; it confirms, then opens the consuming project's page for Chronicle's *Record a Session*.
2. **DM Notes** — every Entry with `entry_type = note` and `owner_id = null`, filtered by the chosen Chapter. Each Note is rendered with `chronicle_entry_stub`. Below the list, an Add Note form.
3. **Characters of Interest** — Entries with `entry_type = creature`. With `All` selected, every Creature Reference is shown. With a specific Chapter selected, the list narrows to Creature References that are `active` **or** belong to that Chapter. Each is rendered with `chronicle_entry_stub`. Below the list, an Add Creature Reference form.

## Parameters

Required:
- The Entry collection — Chronicle's *List Entries* result (see Visibility below).
- The Chapter list — from Chronicle's *List Chapters*.

Optional:
- Selected Chapter — a Chapter number or `null` for "All". When omitted, defaults to `null`.

## Chapter filtering

Filtering is applied locally. DM Notes are restricted to the chosen Chapter. Characters of Interest are restricted to Creature References that are `active` or belong to the chosen Chapter; the `All` view shows every Creature Reference.

- When the selected Chapter is `null`, no Chapter filtering is applied.
- When a Chapter is selected, an Entry matches when its `chapter` field equals the selected number.

## Visibility

The stub is the Game Master's: the consuming page calls Chronicle's *List Entries* with no `visible_to` filter, so every Entry is shown, and each `chronicle_entry_stub` instance surfaces its visibility status row. What a player may read is filtered by Chronicle's *Visibility resolution* operation, wherever the consuming project shows it to them.

## Composition

The Notes Browser is a standalone page-level stub. Each row inside its sections is a `chronicle_entry_stub`. The browser owns layout and grouping; the entry stub owns the individual card.

## What this stub does not do

- It does not perform visibility filtering — the consuming page supplies an already-filtered Entry collection.
- It does not implement the Add forms' submit logic. Submitting emits a structured Entry payload and an `add` event the parent page resolves through Chronicle's *Add Entry* entry point.
- It does not edit Entries inline. Editing is delegated to `chronicle_entry_stub`'s edit affordance.
