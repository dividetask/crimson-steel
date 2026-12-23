@chapter 15 The Chronicle

# Chronicle — Design

@player
The **Chronicle** is the campaign's memory: what the story is called, what day it is, how far the tale has come, and everything the table has written down along the way. At the table it is the DM's binder and the players' notebooks — and the rules below are what keep the two apart.

@implementation
Owns the Campaign's mutable state: the Campaign Name, the current Timestamp, the Current Chapter, the Chapter list, and the Entry collection. State is loaded from `data/chronicle_data.json` (or the example file in development mode) at startup and persisted on every mutation.

Chronicle delegates calendar arithmetic to the Timekeeping domain and creature data to the Creatures domain. It does not perform calculations itself beyond the bookkeeping needed to manage its own state.

## What the Chronicle holds

@player
One Chronicle belongs to one **Campaign** — the playthrough your table is on. It keeps four things:

- the **Campaign Name**;
- the **current date and time**, kept as described in the **Time and the Calendar** chapter;
- the **Chapters** of the story so far;
- the **Entries** — every note and every creature the table has recorded.

## Chapters of the story

@player
A **Chapter** is a numbered, named stretch of the story. The campaign starts in Chapter 1, and the DM moves it on to the next Chapter when the story turns a corner.

Every Entry belongs to one Chapter: the Chapter that was current when it was written, unless it was filed under another on purpose. It stays there until someone refiles it. Moving on to a new Chapter does not move old Entries; it only decides where *new* ones land. Removing a Chapter does not throw its Entries away either — they remain, to be filed elsewhere or deleted one by one.

## Notes and creature entries

@player
An **Entry** is one record in the Chronicle. There are two kinds.

- A **Note** is writing: a recap, a description of a place, a rumour, a plan.
- A **Creature Reference** is a record of someone or something the party has met. It points at that Creature rather than copying it, so the name always matches the Creature's own. It may carry a smaller token picture, and it may show a different Tier from the Creature's real one.

Every Entry, of either kind, may carry a picture, and has room for **two texts**: a **public description** that players may read, and a **DM description** that only the DM ever sees. One Entry can therefore hold both what the party knows and what is really going on.

## Who sees an Entry

@player
The DM sees every Entry, always. For a player, work down this list and stop at the first line that applies:

1. If the Entry is **hidden from** a Creature you control, you do not see it — whatever else is true of it.
2. If the Entry is **shared**, you see it.
3. If you are its **owner** — you wrote it — you see it.
4. Otherwise you do not see it.

Players may write Entries of their own. An Entry a player writes is private to that player and the DM until it is shared. An Entry the DM writes belongs to no player, so until it is shared only the DM sees it.

Even when you can see an Entry, you read only its public description.

## The Scene

@player
Most of what is in the Chronicle is history. The **Scene** is the part that matters right now — the room the party is standing in, the people in it, the note they just found. An Entry is put in the Scene by marking it **active**; taking the mark away files it back with the rest of its Chapter's notes without losing anything.

Entries are kept in two orders, both set by hand: their order among the notes of their Chapter, and their order in the Scene. Placing an Entry at a position moves everything from that position onward down by one.

The Scene is separate from the map on the table. Changing one does not change the other.

## Sessions

@player
A **Session** is one sitting at the table, known by the real-world day it was played. When a sitting ends the DM files the notes it used under that Session — they leave the Scene, since their part is played — and writes a **Session Summary**: a note every player can read, named for the day, with the DM's own remarks kept on its DM side.

## The rest of the book

@player
This is the last chapter of rules. What follows is reference: the **Spell** list, the **Class** list, and the **Glossary**, which gathers the terms of every chapter in one place.

## Common types

### Entry

A single record in the Chronicle. Polymorphic — most fields are shared, with type-specific fields applying when the Entry Type matches.

Shared fields (all Entries):

| Field | Type | Description |
|---|---|---|
| `id` | integer | Unique within the Campaign. Assigned by Chronicle when the Entry is added. |
| `entry_type` | `note`, `creature` or `scene` | Discriminator for type-specific fields. |
| `chapter` | integer | The Chapter this Entry belongs to. |
| `notes_position` | integer | Order on the notes page within the Chapter. Always set. |
| `scene_position` | integer | Order on the scene page among Active Entries. Always set. |
| `title` | string | The Entry's heading. For Notes, this is the note title. For Creature References, this is an optional suffix appended to the creature's name (typically blank). |
| `public_description` | string | Body text shown to players. May be empty. |
| `dm_description` | string | Body text shown only to the Game Master. May be empty. |
| `image` | string or null | An image identifier (path, URL, or other reference) the consuming project resolves. Chronicle stores the string opaquely; image storage and retrieval are out of scope here — each consuming project defines its own rules for where images live and how the identifier resolves. |
| `shared` | boolean | When true, all players see the Entry. When false, only the `owner_id` Creature's controller (plus the Game Master) sees it; a DM-created Entry with `owner_id = null` is GM-only when unshared. |
| `hidden_from` | list of Creature IDs | Players controlling any Creature in this list cannot see the Entry even when `shared` is true. |
| `owner_id` | Creature ID or null | The player Creature that created the Entry. Null when the Game Master created it. |
| `active` | boolean | When true, the Entry belongs to the current Scene. When false, the Entry is archived. |

Creature-Reference-specific fields (when `entry_type = creature`):

| Field | Type | Description |
|---|---|---|
| `creature_id` | Creature ID | Reference to the Creatures domain. Required. |
| `creature_token` | string or null | Path or URL of a smaller token-style image. |
| `tier` | integer or null | Override for the referenced Creature's tier. When null, the tier is read from the Creatures domain. |

Scene-specific fields (when `entry_type = scene`). A Scene is a note for a place or moment the Game Master brings the party to; what bringing them there does is the consuming project's to define.

| Field | Type | Description |
|---|---|---|
| `scene_creatures` | list of `{ creature_id, count, hidden }` | The Creatures in the Scene, each with how many (at least 1), and whether they are hidden from the players (`hidden`, written only when true). One row per Creature and `hidden`: rows for the same Creature and `hidden` are added together; a row with no Creature or a count below 1 is dropped. |
| `map_id` | Map ID or null | The Scene's Map (Atlas domain). Optional. |

### Chapter

| Field | Type | Description |
|---|---|---|
| `number` | integer | Chapter number. Determines display order. |
| `name` | string | Human-readable Chapter name. |

### Session

| Field | Type | Description |
|---|---|---|
| `id` | integer | Unique within the Campaign. Assigned by Chronicle. |
| `date` | calendar date | The real-world day the Session was played (`YYYY-MM-DD`). Not a Timestamp. |
| `entry_ids` | list of Entry IDs | The Entries filed under the Session. An Entry may be filed under more than one. |
| `summary_entry_id` | Entry ID or null | The Session Summary Note. Null once that Note is deleted. |

### Chronicle State

| Field | Type | Description |
|---|---|---|
| `campaign_name` | string | The Campaign Name. |
| `timestamp` | Timestamp (per Timekeeping domain) | The current in-game time. |
| `current_chapter` | integer | The Current Chapter number. Defaults to 1 on a new Chronicle. |
| `chapters` | list of Chapter | All Chapters that exist. |
| `entries` | list of Entry | All Entries. |
| `next_id` | integer | Next ID to assign when creating an Entry. |
| `sessions` | list of Session | All Sessions. |
| `next_session_id` | integer | Next ID to assign when recording a Session. |

## Public entry points

### Read campaign metadata

- **Get Campaign Name** — returns the current Campaign Name.
- **Get current Timestamp** — returns the Timestamp.
- **Set Campaign Name** — replaces the Campaign Name.

### Advance time

Adds rounds and/or days to the current Timestamp. Delegates the arithmetic to Timekeeping's Advance a Timestamp entry point and stores the result.

Inputs: `rounds` (signed integer, default 0), `days` (signed integer, default 0).

Returns: the new Timestamp.

### Manage Chapters

- **List Chapters** — returns all Chapters in number order.
- **Add Chapter** — creates a new Chapter with a given number and name.
- **Rename Chapter** — changes a Chapter's name.
- **Remove Chapter** — deletes a Chapter. Entries belonging to the removed Chapter are not deleted; they retain their `chapter` field, which now references a non-existent Chapter. Callers may reassign or delete those Entries separately.
- **Get Current Chapter** — returns the Current Chapter number.
- **Advance Chapter** — increments the Current Chapter by one. Intended for normal story progression. Does not move existing Entries; new Entries created without an explicit `chapter` land in the new Current Chapter.
- **Set Current Chapter** — sets the Current Chapter to a given number. Intended for correcting user error; the GM normally only moves Current Chapter forward via *Advance Chapter*.

### Manage Entries

- **Add Entry** — creates a new Entry with all fields supplied. Chronicle assigns the ID. Returns the assigned ID.
- **Edit Entry** — updates one or more fields of an existing Entry by ID.
- **Delete Entry** — removes an Entry by ID, and from every Session that holds it.
- **Get Entry** — returns a single Entry by ID.
- **List Entries** — returns Entries filtered by the parameters below. All filters are optional and combine conjunctively.
  - `chapter` — restrict to Entries in this Chapter.
  - `entry_type` — restrict to Notes, Creature References or Scenes.
  - `active_only` — when true, return only Entries with `active = true`.
  - `visible_to` — a Creature ID. Returns Entries the player controlling that Creature would see; that means: not hidden from them, not owned by another player, and either Public or owned by them. The Game Master sees everything regardless and does not need this filter.

### Manage Sessions

- **Record a Session** — in one write:
  1. applies the supplied edits to existing Entries (`entry_updates`, fields by Entry ID);
  2. creates a Session for `date` holding `entry_ids`, and makes each of those Entries inactive;
  3. adds the Session Summary: a Note in the Current Chapter titled `Session Summary <date>`, with the supplied public and DM descriptions, `shared = true`, `active = false`, `owner_id = null`.

  The title's date is the weekday, month and ordinal day, without the year (`Session Summary Friday November 3rd`). Unknown Entry IDs are skipped. A `date` that is not a calendar date is refused and nothing changes. Returns the Session.
- **List Sessions** — returns all Sessions in date order.
- **Sessions for an Entry** — returns the Sessions that hold the Entry or have it as their Session Summary.

### Reorder Entries

- **Set Notes Position** — sets an Entry's `notes_position`. Other Entries in the same Chapter with `notes_position >= the new value` shift up by one.
- **Set Scene Position** — same semantics for `scene_position`. Other Active Entries with `scene_position >= the new value` shift up by one.

## Operations

### Visibility resolution

When a viewer asks "is this Entry visible to me?", the rules are:

1. The Game Master sees every Entry.
2. If the viewer is a player controlling Creature C:
   - If C is in `hidden_from`, the Entry is invisible (the exclusion overrides everything else).
   - If `shared` is true, the Entry is visible.
   - If `owner_id` is C, the Entry is visible.
   - Otherwise, the Entry is invisible.

### Position management

`notes_position` and `scene_position` are always set. When inserting an Entry at a given position, existing Entries at or beyond that position shift up by one. Tie-breakers (when two Entries have the same position) are resolved by storage order — the first one encountered wins.

If an Entry is loaded with a missing or null position field, Chronicle assigns a position automatically — appended to the end of its Chapter (for `notes_position`) or to the end of the Active Entry list (for `scene_position`).

Positions are not required to be densely packed; gaps are permitted but the shift behavior eliminates them when entries are inserted between existing ones.

## Cross-domain interactions

- **Timekeeping** — Chronicle calls Timekeeping's Advance a Timestamp entry point. Timekeeping does not know about Chronicle; the Timestamp passed in is just two integers.
- **Creatures** — Chronicle stores `creature_id` references and calls into Creatures when it needs creature data (name, tier). The Creatures domain owns those values; Chronicle never duplicates them. The `tier` field on a Creature Reference Entry is an optional override; when null, the value is read from the Creatures domain.
- **Atlas** — a Scene stores a `map_id` reference; Chronicle never reads the Map itself.
- Configuration: Chronicle has no static config. Tunables live on individual Entries and Chapters.
- Persistence: state is loaded from `data/chronicle_data.json` at startup (or the example file in development mode) and written back on every mutation. Persistence mechanics are the consuming project's responsibility; Chronicle provides the in-memory shape.
