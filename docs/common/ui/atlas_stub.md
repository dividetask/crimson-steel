# Atlas Stub

A reusable UI component that renders the Active Map (or a specified Map) with its Tokens, supporting pan and zoom. The same stub serves the scene view and the dedicated map page.

See `ui_conventions.md` for shared rules, including the Tier Color mapping used by default Token icons.

## Layout

A two-region card:

1. **Toolbar** — a thin strip across the top with: a Map picker dropdown (Active Map highlighted, archived Maps grouped under a collapsible *Archived* section), zoom in / zoom out / reset-view buttons, a *Recenter* affordance, and the **Drawing tools** (see below). DM-only affordances: *Add Map*, *Edit Map*, *Archive Map*, *Unarchive Map*, *Delete Map*, *Place Token*, *Clear Tokens*. The toolbar is hidden when the parent passes `chrome = false` (e.g. to embed the stub inside a tooltip preview).
2. **Canvas** — the main region. Renders the Map Image (or a blank canvas) and overlays Token icons at their stored positions. Fills the available width and height of the parent container.

## Parameters

Required:
- Viewer role — `dm` or `player`. Determines which toolbar affordances appear and whether hidden Tokens render.

Optional:
- Map ID — the Map to render. When omitted, the stub renders the Active Map. When the Active Map is null and no Map ID is supplied, the canvas displays an empty-state message (`No active map`).
- Viewing Creature ID — used for visibility filtering of Tokens and for the *Move Token* affordance (a player viewer may move only Tokens whose `owner_id` matches).
- `chrome` — boolean, default true. When false, the toolbar is suppressed and the canvas fills the card.
- Combat roster — optional list of Creature IDs that are Combatants in the active Combat. When supplied, the stub may visually distinguish Tokens whose `creature_id` is in the roster (see *Token rendering* below). The stub does not call Combat directly; the parent supplies the list.

## Pan and zoom

The canvas implements two interactions:

- **Pan** — click-and-drag on empty canvas (or two-finger drag on touch) translates the viewport. Pan is **bounded to the Map**: on an axis where the Map is larger than the viewport it is clamped so no viewport edge falls past a Map edge (no off-Map space scrolls into view); on an axis where the Map is smaller than the viewport (when zoomed out toward the fit) the Map is centered, letterboxing the off-Map space evenly.
- **Zoom** — scroll wheel (or pinch) adjusts the zoom factor centered on the cursor. Buttons in the toolbar offer the same operation. Zoom is clamped to `[Minimum Zoom, Maximum Zoom]` from `atlas_config.yaml`, **with the zoom-out floor set to the contain fit** — the smallest zoom at which the **whole Map fits in the viewport at once** (both axes visible). At that floor one axis fills the viewport and the shorter axis letterboxes (off-Map space shows around the Map); you cannot zoom out further than "the whole Map at once". On first open of a Map the initial zoom is `Suggested Initial Zoom` (clamped to the floor); subsequent visits restore the most recent zoom and pan (held in UI state, not in Atlas state). A viewport resize re-applies both bounds.

The stub never resizes or paginates the underlying Map. A Map with `width = 10000` renders the same way as `width = 50` — the user pans and zooms to navigate.

The stub does not call Atlas to record pan or zoom. Viewport state is the UI's own concern.

## Token rendering

For every Token on the rendered Map (filtered per *Visibility filtering* below), the stub draws a square icon at `(x, y)` with side length equal to the Token's `size` (multiplied by the current zoom factor). Tokens are square; `(x, y)` is the Token's top-left corner in Map Units.

Icon precedence:
1. The Token's `image` field, when set.
2. The Creature's token image, looked up via the Creatures domain (stored under the Creature's `metadata.creature_token`).
3. A `?` marker on a Tier-colored square (per `ui_conventions.md`) — Creatures with no icon show a `?` rather than initials.

When the parent supplies a Combat roster, Tokens whose `creature_id` is in the roster are outlined with a Combatant ring. Tokens whose `creature_id` matches the active Combat's `acting_combatant_id` (the parent supplies this separately) get a thicker, animated ring.

A Combatant taken out by damage — Dying, Dead, or an attribute at 0 that leaves it unable to act (`Encounter::State#down_from_damage?`) — is crossed out with a red X over its Token, for every viewer, so players see who is left to target.

When a Token's referenced Creature does not exist (deleted from the Creatures domain), the icon falls back to a neutral `?` marker. (If a Creature's `creature_token` path fails to load, the icon also falls back to the `?` marker.)

## Hover behavior

Hovering over a Token surfaces an `atlas_token_tooltip` (see the matching tooltip spec). Triggering and positioning are the application's choice; this stub guarantees only that each rendered Token has a stable element to attach the tooltip to.

On touch devices where hover is not available, a tap-to-pin variant displays the tooltip; a second tap dismisses it.

## Drag-and-drop

A Token may be dragged to a new position. The drag updates the Token's visual position locally during the drag and commits via Atlas's *Move Token* on release. Dragging is gated by viewer role and ownership:

- DM viewer: may drag every Token.
- Player viewer: may drag only Tokens whose `owner_id` matches the Viewing Creature ID.

Dragging is suppressed entirely when `chrome = false`.

### Placing a Token

The DM-only *Place Token* affordance opens a picker of the active Combatants. Choosing one **arms placement**: the next press on the canvas drops the Token at that cell, and the DM may drag before releasing to position it (a ghost follows the cursor, snapped to Grid cells; release commits *Place Token* at that cell). `Esc` cancels an armed placement. This replaces dropping the Token at a fixed default position — it lands where the DM puts it.

### Placing a spell area

A Cast's "Place on the map" option (an area Spell, per `turn_action_stub.md` → Cast) **arms area placement**: the next press on the canvas drops the spell's footprint at that cell, snapped to the Grid. Unlike a Token, the footprint is **not yet committed** — it is a local, dashed preview that lives only in the canvas until the cast is committed, and the caster may **re-aim it** by dragging the footprint to a new cell. Both the initial drop and each subsequent move recompute which Combatant Tokens the footprint catches and report them to the cast panel (via `cast:area-placed`), so the affected creatures — and their Saving Throws — update to match wherever the effect currently sits. Nothing is persisted to the Map until the cast is committed; re-aiming before that point is free. Re-opening the cast's Target step, or a step before it, takes the footprint off the canvas.

## Drawing tools

The toolbar carries a group of drawing tools that create Atlas **Annotations** (see `atlas_design.md` → *Manage Annotations*). A tool is a mode: while one is active, pointer gestures on the canvas draw instead of panning. Selecting *Select* mode returns to pan/drag.

- **Arrow** — drag from tail to head; commits an `arrow` Annotation on release. Arrows are drawn freely (no snapping).
- **Shape** — drag a bounding box; commits a `shape` Annotation. The DM picks the shape kind (`rect` or `ellipse`). Shape corners **snap to Grid corners** (whole Map Units, offset by the Grid Origin) so rectangles and ellipses align to cells, and shapes render with a **solid fill**.
- **Text** — click to place an anchor, type into an inline field, and commit a `text` Annotation. (No browser prompt — the field is inline, per the project's UI conventions.)
- **DM Note** — like Text, but commits the `text` Annotation with `dm_only = true`. Only the DM's snapshot carries dm_only Annotations, so the players' view never includes the note. The DM sees it badged (a lock prefix and italic styling) to make clear it is hidden from players. DM-only.

In Select mode the DM can manage any text note (including DM Notes): **drag** it to move it (commits *Edit Annotation* with new points), or **click** it to open an inline editor — **Save** the new text (committing *Edit Annotation*; an emptied note is deleted), or **Delete** it (committing *Remove Annotation*). Players cannot edit or move notes.

Each tool commits through Atlas's *Add Annotation* with the current viewer's role as the Annotation's `author`; the canvas then renders shape and text Annotations beneath the Token layer, while **arrows render on top of everything** — above tokens and fog — since they are transient pointers used to indicate a spot. Snapping is applied client-side before the call — Atlas itself stores the supplied points verbatim (it neither snaps nor clamps).

A **Clear Drawings** affordance removes Annotations via *Clear Annotations On Map*. For the DM it clears every Annotation on the Map; for a player it clears only their own (scoped by `author`). Clear Drawings never touches Terrain.

## Terrain

Below the drawing tools (DM only) is a **Terrain** group: texture brushes that paint the Map's structure — **Wall**, **Dirt**, **Stone floor** — for building a scene such as a fort. A brush is a mode like the drawing tools, but it paints **Terrain** (see `atlas_design.md` → *Manage Terrain*), not an Annotation:

- Drag a bounding box (corners **snap to Grid corners**, like Shape) to paint a rectangle filled with the brush's texture. The texture **repeats — one tile per Grid cell** — and renders below the grid lines and above the Map Image. Commits through *Add Terrain* on release.
- The toolbar shows one brush per texture available to the UI; each brush button previews its texture.
- An **Erase** tool removes terrain by region: drag a box (a dashed red selection that snaps to Grid corners) and, on release, terrain inside it is subtracted via *Erase Terrain Box* — partial overlaps are trimmed to the box edges, not deleted whole.

Terrain is permanent map structure: players see it on the Active Map, but only the DM may paint or erase it, and **Clear Drawings does not remove it**. (Deleting the Map does — Terrain cascades with the Map, like Tokens.)

## Fog of war

Beside the Terrain group (DM only) is a **Fog** group that conceals part of the Map from players (see `atlas_design.md` → *Manage Fog*). Fog of war is **off by default**: a Map with no fog restricts nothing. It turns on where the DM paints it — like Terrain, it is a mode that paints a **Fog** region, not an Annotation:

- **Hide** — drag a bounding box (corners **snap to Grid corners**, like Shape / Terrain) to conceal that rectangle. Commits through *Add Fog* on release.
- **Reveal** — drag a box (a dashed red selection, like the Terrain eraser) and, on release, fog inside it is subtracted via *Erase Fog Box* — partial overlaps are trimmed to the box edges, not deleted whole. **On a Map that has no fog yet, Reveal first fogs the whole Map**, so the drag opens a clear window into an otherwise concealed Map (fog over everything but the revealed area) — the "hide everything, reveal here" workflow. Once the Map has fog, Reveal only erases.
- **Clear Fog** — removes all fog on the Map via *Clear Fog On Map*, revealing the whole Map to players again.
- **Fog: Shown / Hidden** — a DM-only toggle that shows or hides the fog overlay in **the DM's own view** (the cross-hatch can obscure the map when the DM is working). It changes nothing about the fog data or the player view — players still see the fog. The preference is sticky (persisted in the browser) and never applies to a player viewer. Any fog adjustment automatically switches this back to *Shown*, so the DM always sees the fog they are editing — otherwise, with the overlay toggled off, the change lands in a hidden layer and looks like nothing happened. This covers selecting either fog brush (**Hide** or **Reveal**), drawing or erasing fog, **Clear Fog**, and editing or deleting a fog region from the **Elements** panel.

Fog renders as the same **grey diagonal cross-hatch** with a dashed border for both viewers; only the base differs:

- **DM** — the cross-hatch is **translucent**, so the DM sees the concealed area through it and knows at a glance what the players cannot (unless the DM has toggled the overlay off in their view).
- **Player** — the same cross-hatch is **opaque**, drawn on top of everything, so the map image, terrain, and any token beneath it are hidden. A token whose center sits under fog is also dropped from the player's snapshot server-side (its position never reaches the browser), so revealing the fog is the only way a player learns what was there.

Fog is permanent map structure like Terrain: only the DM may paint, reveal, or clear it, **Clear Drawings does not remove it**, and it cascades with the Map on *Delete Map*.

### Role gating

The drawing tools obey the viewer role:

- **DM** — the **Arrow** tool (with a color swatch that sets the new Annotation's color), the **Shape** tool (rect / ellipse), the **Text** and **DM Note** tools, and the **Terrain** brushes and **Erase** tool; plus *Clear Drawings* (clears all). The DM may also edit / move / delete text notes in Select mode.
- **Player** — four fixed-color **arrow** buttons instead of a generic Arrow tool, each drawing an `arrow` of a preset color: **Attack** (red), **Move** (blue), **Sneak** (purple), **Careful** (yellow). Players also get *Clear Drawings* scoped to their own arrows. The Shape, Text, DM Note, and Terrain tools (and the color swatch) are not offered to players.

Atlas itself does not enforce this (it records whatever it is given); the stub is the gate, refusing to surface the Shape / Text / DM Note / Terrain / Erase tools to a player and tagging every player-drawn Annotation with `author = player`. The server endpoints back this up: the Terrain endpoints (*Add Terrain*, *Erase Terrain Box*, *Clear Terrain*) require the DM, *Edit Annotation* applies the same authorship gate as removal, and a `dm_only` Annotation is stripped from any player snapshot.

### Player arrows are transient

Player arrows are momentary tactical suggestions, not durable map state. **Whenever the DM makes any change to the Map** — moving or placing a Token, drawing, switching or editing the Map, clearing Tokens, and so on — every player-drawn Annotation on the Active Map is removed (the host calls *Clear Annotations On Map* scoped to `author = player` on each DM mutation). DM-drawn Annotations persist until the DM clears them. This keeps the map readable: a player points somewhere, the DM acts, and the suggestion clears itself.

## Elements panel

A DM-only **Elements** button opens a panel that lists every element on the Active Map — Tokens, Terrain fills, Fog regions, and Drawings (Annotations) — grouped by kind, each with its coordinates in editable numeric fields (Map Units) and a **Delete**. It is an edit/delete surface only; new elements are added with the toolbar tools.

- **Token** — `x`, `y`, `size`. Save repositions (via *Move Token*, so anchor-following Zones keep up) and resizes.
- **Terrain** / **Fog** — the two corners `x0, y0, x1, y1`. Save commits *Edit Terrain* / *Edit Fog*, so the DM can type exact bounds (e.g. a wall from `(4, 4)` to `(20, 5)`) rather than dragging.
- **Drawing** — an arrow/shape's two corners, or a text note's anchor `x, y` plus its text. Save commits *Edit Annotation*.

The panel is built from the render snapshot and refreshes after every edit, delete, or other map change made while it is open. Zones (rules-driven Zone Effects) are **not** listed here — their lifecycle belongs to the Conditions domain, not manual map editing.

## Visibility filtering

- DM viewer: every Token on the rendered Map is shown, regardless of `hidden`.
- Player viewer: Tokens with `hidden = true` are not shown. Tokens with `hidden = false` are shown regardless of `owner_id`. Additionally, a Token whose center lies under a **Fog** region is not shown (see *Fog of war*).

The stub does the filtering itself for performance reasons; the parent does not need to pre-filter the Token list.

## Map picker

The Map picker dropdown in the toolbar lists Maps from Atlas's *List Maps*:

- **No map** first: picking it clears the Active Map (*Set Active Map* to null), so nobody sees a map. It is selected while there is none.
- Default section: every Map with `archived = false`. The Active Map is marked.
- *Archived* section: every Map with `archived = true`. Collapsed by default. Selecting an archived Map opens it in view-only mode — *Set Active Map* is unavailable until the Map is unarchived. (DM-only affordances *Unarchive Map* and *Delete Map* remain.)
- *New Map* affordance: visible only to the DM. Opens an Add Map dialog.

The Map picker is hidden when `chrome = false`.

## Composition

The stub is designed for two parent contexts:

- **Scene view** — embedded alongside the Chronicle Entry list. The map renders the Active Map; toolbar shrinks to the essentials.
- **Dedicated map page** — full-bleed canvas with the full toolbar.

In both cases the stub renders one canvas instance. Multiple canvases on the same page are permitted (e.g. a battle map and a region overview side by side); each takes a separate Map ID parameter.

## What this stub does not do

- It does not interpret Map Units. The Map's units are a Campaign convention; the stub treats them as opaque numbers and applies the current zoom factor.
- It does not snap Tokens to Grid cells. Snapping, if desired, is a UI extension that intercepts drag-and-drop before the Atlas *Move Token* call.
- It does not compute dynamic line-of-sight (automatic vision from a token's position). Fog of war is supported, but as **manually painted** regions (see *Fog of war*), not computed sight lines.
- It does not subscribe to Combat. The parent page is responsible for passing the Combat roster (and `acting_combatant_id`) when it wants Combatant highlighting.
