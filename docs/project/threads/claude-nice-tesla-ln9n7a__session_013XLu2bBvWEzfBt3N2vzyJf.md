# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2bBvWEzfBt3N2vzyJf`

## 2026-12-16 — Scenes

**Asked:** a Scene as a new kind of note: a picture, NPCs/monsters, DM text, player text and a map. Like other notes it can be active or not. When the DM picks Social Encounter as the Phase, they pick an active Scene or None. Every tablet then shows its picture and text (the DM tablet the DM text too). The chosen Scene replaces the selected NPCs and monsters, and those are in combat if it starts.

**Questions asked, and the answers:**
1. Pick on the web, the DM tablet, or both → **both**.
2. Where players see it → the tablet's **Initiative/Encounter tab**; **nothing changes for web players**.
3. Creatures → a **count** per creature; **PCs always stay**, everything else is removed.
4. Map → it becomes the **Active Map**, shown **below the image and text**; maps are optional.
5. None → no Scene is shown; the Social Encounter then acts like **Downtime** (it inherits everything Downtime has).
6. The DM can **switch Scenes** while in one; moving to another Phase **clears nothing**.
7. Visibility → reaches every player; Scenes are **private by default** and become **public** when the DM brings the party to one.
8. Keep the name **Scene**.
9. Go straight to the **full build**.

**Done:** Chronicle entry type `scene` (`scene_creatures`, `map_id`); encounter `current_scene_id`; Scenes section and Add Scene form on the web Notes page (DM only); Scene dropdown beside the Phase dropdown in a Social Encounter; Scene list after Social Encounter in the DM tablet's Phase list; Scene card at the top of the tablet Initiative tab. Picking a Scene ends any fight, makes the Scene public, replaces every non-PC Combatant (spawned monsters deleted), spawns the Scene's creatures by count, and sets its Map active. Scenes are left off the tablet Scene tab and the web player pages. Docs: [scenes.md](../scenes.md), [android_app.md](../android_app.md), [menu_layout.md](../menu_layout.md), [chronicle_design.md](../../common/chronicle/chronicle_design.md). Specs: `spec/scenes_spec.rb`.

## 2026-12-17 — Smaller Scene picture

**Asked:** make the Scene card's picture a fixed size and much smaller, about a quarter of the screen, with the player and DM text on its right; a tap on the picture expands it with the usual controls.

**Done:** the picture is a fixed square a quarter of the card's width (cropped to fit), the text beside it on the right; a tap opens it full screen as the Sheet's portrait does (pinch to zoom, drag to pan, a tap closes it). Docs: [scenes.md](../scenes.md), [android_app.md](../android_app.md).

## 2026-12-17 — Scene monsters by category

**Asked:** when choosing monsters for a Scene, organise them by their category.

**Done:** the Scene form's creature list has NPCs first, then one group per monster category (the `category:` tag, named as on the roster sidebar; untagged under *Other*), each sorted by name. Doc: [scenes.md](../scenes.md). Spec added to `spec/scenes_spec.rb`.
