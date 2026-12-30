# The Frame

Every playing screen has the same bars at the top, in every Phase, on a
player's tablet, a Shared tablet and the DM tablet. Only the tab's contents
change. Notation, styles and windows: [README.md](README.md).

Not framed this way: the screens before play ([before_play.md](before_play.md)),
Settings ([settings.md](settings.md)), New Character
([new_character.md](new_character.md)) and Level up ([level_up.md](level_up.md)),
which have the title bar alone.

## Design rules

1. **One layout.** The same bars in the same places in every Phase.
2. **One thing at a time.** The first tab shows the one thing this tablet has
   to deal with now. Everything else is a tap away, never stacked above it.
3. **The screen says who is waited on.** A red first tab means *you*. The
   bottom bar ([combat.md](combat.md)) names everyone else.
4. **No filler.** No line tells the player what they already know or what
   happens anyway.

## Player's tablet

```
┌────────────────────────────────────────────────┐
│ Lysander①     ( History )② v0.124 a (1a2b)③ ⚙④ │  Title bar
├────────────────────────────────────────────────┤
│ Initiative⑤ │▒Sheet⑥▒│ Notes⑦ │ Compendium⑧    │  Tabs (Sheet shown)
├────────────────────────────────────────────────┤
│                                                │
│              the tab's contents                │
│                                                │
├────────────────────────────────────────────────┤
│ ♫ Tavern song       ( ❚❚ Pause ) ( ■ Stop )⑪   │  Audio bar, floating
└────────────────────────────────────────────────┘
```

## Shared tablet

```
┌────────────────────────────────────────────────┐
│ Olga①         ( History )② v0.124 a (1a2b)③ ⚙④ │
├────────────────────────────────────────────────┤
│ ▒Shared▒      Olga           Stumpy       ⑨    │  Character bar
├────────────────────────────────────────────────┤
│ Initiative │ Sheet │ Notes │ Compendium        │
├────────────────────────────────────────────────┤
│              the tab's contents                │
└────────────────────────────────────────────────┘
```

## DM tablet

```
┌────────────────────────────────────────────────┐
│ DM① ( Phase )⑩ ( History )② v0.124 a (1a2b)③ ⚙④│
├────────────────────────────────────────────────┤
│ ▒DM▒      Olga      Lysander      Stumpy  ⑨    │
├────────────────────────────────────────────────┤
│ Initiative │ Sheet │ Notes │ Compendium        │
├────────────────────────────────────────────────┤
│              the tab's contents                │
└────────────────────────────────────────────────┘
```

`▒text▒` marks the one that is on.

## Elements

| # | Element | Text | Style | Data | Tap | Shown when |
|---|---|---|---|---|---|---|
| — | Title bar | — | Title bar colour; 16 dp padding left, 10 dp top and bottom | — | — | Always |
| ① | Name | The Character's name. *DM* on the DM tablet, whoever it views as. | Title, one line, cut with … | `GET /api/hello` | — | Always |
| ② | History | *History* | Pill, 8 dp from what is before it | — | Opens History on the first tab ([history.md](history.md)) | Always |
| ③ | Version | `BuildConfig.VERSION_NAME`, e.g. *v0.124 a (1a2b)* | Tiny | — | — | Always: a screenshot shows which build it came from |
| ④ | Gear | ⚙ | 26 sp Text in a 48 dp square | — | Opens Settings | Always |
| ⑤ | First tab | *Initiative* in Combat, *Encounter* in a Social Encounter, otherwise the Phase's name | 13 sp bold, centred, a quarter of the width each; the tab shown: Text on Surface high; the others Dim, no background | `tab_title` in `GET /api/hello` and `GET /api/initiative` | Shows the first tab | Always. The app opens on it. |
| ⑥ | Sheet | *Sheet* | as ⑤ | — | [sheet.md](sheet.md) | Always |
| ⑦ | Notes | *Notes* | as ⑤ | — | [notes.md](notes.md) | Always |
| ⑧ | Compendium | *Compendium* | as ⑤ | — | [compendium_tab.md](compendium_tab.md) | Always |
| ⑨ | Character bar | DM tablet: *DM*, then every Player Character, then each NPC in the encounter (*\<name\> (hidden)* for a hidden one; author, 2026-12-26). Shared tablet: *Shared*, then each Character it plays. | On a Surface row, 8 dp padding. One chip each, sharing the width equally; with more than six, each as wide as its name and the row scrolls sideways. An NPC's name is Amber when off. On: 14 sp Gold bold on Surface high with a 1 dp Gold edge, 8 dp corners. Off: 14 sp Dim, no background. | `dm_tablet` and `characters`, or `shared`, in `GET /api/hello` | Picks who the tablet behaves as (below) | DM tablet and Shared tablet only |
| ⑩ | Phase | *Phase* | Pill | — | The Phase list ([dm_tablet.md](dm_tablet.md) → Phase) | DM tablet only |
| ⑪ | Audio bar | *♫  \<sound\>*, then *▶  Play* / *❚❚  Pause* / *▶  Resume* / *Loading…*, then *■  Stop* (*✕* while the sound is only offered); a progress bar under them while it plays | Floats 8 dp above the bottom edge: Surface high, 12 dp corners, 1 dp Gold edge; the name 14 sp Text bold | the sound the DM plays ([action_sounds.md](../project/action_sounds.md)) | Play, pause, stop | While there is a sound, on every screen |

There is no Scene tab: a Scene shows on the first tab.

### The red first tab

The first tab's **label turns Red** while something waits on this tablet: a
step of an action (a roll, a choice, a save) or, on the DM tablet, an Approval
Request. It is red whichever tab is shown. There is no count and no badge.

When a step starts waiting while another tab is shown, a notice says once:
*Your move: \<what waits\> (\<first tab's title\> tab)* — e.g. *Your move:
Choose your defense (Initiative tab)*.

### The Character bar

Picking a Character makes the tablet behave exactly as that Character's own
tablet would ([device_assignment.md](../project/device_assignment.md) → The DM
tablet → Character bar; → Shared tablets). The title bar and the Character bar
stay as they are.

| Tablet | **DM** / **Shared** on | A Character on |
|---|---|---|
| DM tablet | The DM's view. | That player's view. Never levels up or rebuilds the Character. **Phase** goes back to **DM** first. |
| DM tablet, an NPC on | — | The NPC as a player's tablet would show it, in and out of combat: what it asks for waits on the DM's approval like a player's. **Phase** goes back to **DM** first. |
| Shared tablet | Follows the turn: the acting Character, else the one a step waits on, else the last one shown. When it moves to another by itself, the name ① blinks three times and is Gold for 2.4 seconds. | That Character, until **Shared** is tapped. |

A Character that leaves the list puts the bar back on **DM** / **Shared**.

## Notices

| Notice | When |
|---|---|
| *Your move: \<what\> (\<tab\> tab)* | Above. |
| *You are now \<name\>* | The DM set this tablet to another Character. The app switches by itself, on the same tab. |
| *Server error: \<error\>* | The server refused a request. |

## Keeping the screen current

The screen on display is refreshed when the server says something changed
([live_updates.md](../project/live_updates.md)), and every 30 seconds just in
case. Without a live connection it polls: the first tab every 2 seconds, Sheet
every 5, Notes every 10. The Compendium is read only when the tab or one of its
pages is opened. A screen is rebuilt only when the server's answer changed,
and keeps its scroll position, so nothing jumps while the player reads it.
While a tab's first answer loads, it reads *Loading…* (Body, Dim, centred,
40 dp from the top).

## Not built yet

- **A player tablet with several creatures** would get the Character bar, once a
  device can be assigned more than one.

## App changes needed

None known.
