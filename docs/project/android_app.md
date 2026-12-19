# Android App

A native Android client for Crimson Steel DM Tools. It has its own GUI (not a WebView) and gets everything from the Ruby server over the local Wi-Fi network. It is a **player** device: it shows one Character, the one picked on it.

The Gradle project lives in `android/` and is built by `build_branches.sh` (see the claude-basics repository). Built APKs are committed to `android/versions/`.

Runs on Android 5.1 (API 22) and newer, so the Fire 7 (2017, Fire OS 5) can
use it. On older Android a few extras are missing: screenshots are sent only
from Android 14, Save debug log writes straight to Downloads only from
Android 10, and tapped cards flash a ripple only from Android 6.

## Connecting

The app never asks for an IP address, and never probes other devices on the network one by one. It tries, in order:

1. **The last server** it used (remembered on the phone).
2. **Broadcast discovery.** The app broadcasts a UDP probe, `CRIMSON_STEEL_DISCOVER 1`, to port **47567**, up to three times: on the broadcast address of each network the phone is on other than mobile data and a VPN's tunnel, and on `255.255.255.255` when the phone's own route leads over Wi-Fi (see *Wi-Fi only*). The server answers with JSON: `{"service":"crimson-steel","version":1,"http_port":4567,"name":"<campaign name>"}`. The reply's source address is the server's address. See `lib/lan_discovery.rb`.

If both fail the app shows *No server found* with **Search again** (and, when the phone has a VPN on, a note that the VPN may be in the way). When the server answered the broadcast and the connection to it then failed, or Android kept the app off the Wi-Fi (see *Wi-Fi only*), the screen is *Can't reach the server* instead, with the likeliest reason: Android's refusal and what to change on the phone, a VPN or firewall app being on, or else a firewall on the DM's computer. If the connection drops later, it searches again by itself.

**On another network.** A phone moves between its saved Wi-Fi networks by itself, so it can leave the server's network in the middle of play. When the last server did not answer and its address is outside the phone's own Wi-Fi network, the screen says that instead: *Not on the hotspot* — naming the DM's hotspot ([hotspot.md](hotspot.md)), when that is how the phone last reached the server — or *On a different Wi-Fi network*, with the phone's address. It has two buttons: **Wi-Fi settings** (Android's Wi-Fi list, shown over the app from Android 10) and **Search again**. *Not on Wi-Fi* has the same two. A server that answered the broadcast on the network the phone is on now comes first: the screen is then *Can't reach the server*, wherever the last server was. The app changes the phone's Wi-Fi in one case only, the next paragraph's.

**Back onto the hotspot.** When the phone has left the DM's hotspot, the app asks Android to join it again and holds the phone on it ([hotspot.md](hotspot.md) → The hold; Android 10 and up, `CHANGE_NETWORK_STATE` permission). The screen is *Joining the hotspot…* with **Cancel**, for up to 45 seconds. If Android does not join it, the screens above come back with the reason and a third button, **Join "\<name\>"**, first.

**Searching again by itself.** While any of these screens is up, the app looks every 3 seconds at the phone's own addresses and at the network its connections go to, and searches again as soon as either changes — the phone joined another network, mobile data went off, the Wi-Fi's internet came back — so getting back to the server's Wi-Fi is all it takes. Nothing is sent while they stay the same.

**Wi-Fi only.** The app never uses mobile data (the DM's decision, 2026-12-04). The server is on the local network, so a connection that leaves over mobile data cannot arrive, and it is not sent.

Android gives an app's connections to one network: the one it has found to reach the internet. A Wi-Fi with no internet — the DM's hotspot ([hotspot.md](hotspot.md) → No internet) — is not that network on a phone with mobile data on. The phone stays joined to it and would send every connection over mobile data, where the server is not. Seen on 2026-12-04: the search found the server, and every connection after it timed out.

So the app decides for each connection where it is opened (`LanRoute`); nothing has to be undone when the phone's networks change.

| The phone's own route leads | The connection is opened |
|---|---|
| Over the Wi-Fi (or wired network) the server is on — or over any Wi-Fi, when the server's address is on none of the phone's networks | On the phone's own route. |
| Through a VPN or firewall app that runs over Wi-Fi | On the phone's own route, through that app: the player's rule for Wi-Fi stands. |
| Over mobile data, through a VPN that runs over mobile data, or nowhere | On the Wi-Fi itself (`Network.openConnection`): the one the server's address is on, else the phone's Wi-Fi. Settings then has a **Route** row. |
| The same, on a phone with no Wi-Fi or wired network | Nowhere: nothing is sent, and the screen is *Not on Wi-Fi*. |

A server on a network the phone hosts itself — the phone's own hotspot, a cable to a computer — is reached on the phone's own route: such a network is none of Android's, and what is addressed to it goes straight there.

The search follows the same rule. A broadcast to a network's own broadcast address leaves on that network whatever the phone's route is, so those are always sent, except on mobile data and into a VPN's tunnel. `255.255.255.255` follows the phone's route, so it is sent only when that leads over Wi-Fi.

If Android will not tell the app its networks at all, the app takes the phone's own route, as it did before, and the debug log says so.

**When Android refuses.** Android does not let an app name the network once a VPN or firewall app has taken that app's traffic. The connection then fails. It is not made again on the phone's own route, which is mobile data. *Can't reach the server* says so, and what to change on the phone:

- **Turn mobile data off**, or
- **choose to stay connected** when Android says the Wi-Fi has no internet. Android asks that about a Wi-Fi the player picked in its Wi-Fi list; a phone that joined by itself may not be asked.

Either makes the Wi-Fi the phone's main network, so the firewall app's rule for Wi-Fi applies again. The screen has an **Internet settings** button: Android's panel with the mobile data switch (Android 10 and up; before that, its network settings). The app searches again by itself when the phone's networks change.

**VPNs and firewall apps.** Firewall apps such as NetGuard work as a VPN: Android sends the traffic of the apps they take into their tunnel (`tun0`), and they drop what the player has blocked. Whenever the phone's own route leads over Wi-Fi, the app's connections take it, through such an app, and the player's rule there stands: going around it would be working around the player's own security setting (v0.008). Two cases go straight over the Wi-Fi instead, and Android refuses both to an app whose traffic the firewall app has taken: while the app holds the phone on the DM's hotspot (the DM's decision, 2026-12-03), and when the phone's own route leads over mobile data (*Wi-Fi only*).

If Crimson Steel is blocked in the firewall app, the search may still get a reply — a broadcast to the Wi-Fi's own broadcast address leaves on the Wi-Fi, outside the tunnel — but the connection that follows is blocked, and the app shows *Can't reach the server* with a note that a VPN or firewall app is on. The player allows Crimson Steel in the firewall app. Settings shows whether a VPN is on (`LocalNetwork`, `ACCESS_NETWORK_STATE` permission).

NetGuard has one rule per app for Wi-Fi and one for mobile data, and by its source goes by the phone's main network. On a Wi-Fi with no internet that is mobile data, so an app allowed on Wi-Fi only is blocked there, and Android then refuses the app the Wi-Fi. That is how the DM's phone is set (confirmed 2026-12-04), and it fits that phone's log of 2026-12-04, where every connection left from the VPN's address. Allowing Crimson Steel on mobile data in NetGuard would end the refusal as well — the app would still open its connections on the Wi-Fi only — but that rule is the player's, and the app does not ask for it to be changed.

The server starts the UDP responder when run with `ruby app.rb`, and from `config.ru` when started with rackup or puma (set `CRIMSON_STEEL_HTTP_PORT` if you pass rackup a different `-p`). It uses Ruby's standard library only, and prints one line per probe it answers — `[discovery] probe from <phone address> — told it to use port 4567` — so the DM can see whether a phone's search arrives.

The server and the phone must be on the same network. Guest networks with "client isolation" block discovery, and everything else between the phone and the server; there the server can host its own network instead ([hotspot.md](hotspot.md)). A firewall on the server must allow UDP 47567 (discovery) and TCP 4567 (the web server).

## Which Character the app shows

The app is identified by the `crimson_device_id` cookie, which it sends on every request: its own per-phone id ([device_assignment.md](device_assignment.md) → Android app). While it plays nobody it shows **Who plays on this tablet?**: each Player Character, **DM** (while no tablet is the DM), **New Character** and **Shared** ([device_assignment.md](device_assignment.md) → Picking on the tablet). A pick is confirmed, takes effect at once, and is the DM's to change afterwards. It re-checks every few seconds. A device set to **New character** shows the New Character screen instead ([player_creation.md](player_creation.md)). While playing, it checks again whenever the server says something changed (every 4 seconds without live updates): when the DM sets the device to another Character, the app switches to them by itself (*You are now \<name\>*), on the same tab — no restart needed.

A request from the app is a player's unless the DM has made that tablet a **DM device** ([device_assignment.md](device_assignment.md)). Then `/api/hello` answers `dm: true` and the app is the **DM tablet**: the Initiative screen played as the DM, a Sheet tab that opens any creature's sheet ([device_assignment.md](device_assignment.md) → The DM tablet), a **Notes** tab with every note and its DM text (shown when the note is opened; `GET /api/notes` sends `dm_body`, read only), and the Compendium with its DM pages. Taking the role away brings back the waiting or player screens at the next check.

## Layout

The Initiative, Encounter and Downtime screens share one layout (author, 2026-12-19); what each Phase shows is below (*Combat*, *Social Encounter*). Every playing screen has, top to bottom:

- **Title bar** — the title on the left: the character name (*DM* on the DM tablet, whoever it views as; *Crimson Steel* before a Character is assigned). Right-aligned, in this order: **Phase** (DM tablet only), **History**, the app version small and grey (so screenshots show which build they came from), and the **gear** that opens Settings. History opens on the first tab, in place of its live view ([action_flow.md](action_flow.md) → History).
- **Character bar** — on the DM tablet and a Shared tablet only (`dm_tablet` and `characters`, or `shared`, in `/api/hello`). The first choice is **DM** on the DM tablet, **Shared** on a Shared tablet (following the turn), then each Character. Picking a Character makes the tablet behave exactly as that Character's own tablet would (`X-Crimson-As`; [device_assignment.md](device_assignment.md)); the bar and the title bar stay as they are. A player tablet with several creatures would get the bar too, once a device can be assigned more than one.
- **Tab row** — four tabs:
  - **Initiative** — the first tab, and the one the app opens on. Its title follows the Phase (`tab_title` in `/api/hello` and `/api/initiative`): **Initiative** in Combat, **Encounter** in a Social Encounter, otherwise the Phase's name. It turns red while something waits on this tablet's input — a step of an action, or, on the DM tablet, an Approval Request.
  - **Sheet** — the character sheet.
  - **Notes** — the Chronicle notes this Character can see, grouped by chapter, most recent first (the latest chapter, and its last note, on top), each with two lines of its text and its pictures (`images` in `GET /api/notes`: the note's own, and on a creature's note the creature's portrait, or its token without one). A tap on a note opens it in large type, its pictures under it (on the DM tablet the DM's text too), in a panel over most of the screen with the list dimmed around it: the title and a ✕ stay at the top, the rest is dragged to scroll, pinched to zoom and double-tapped back to full size; ✕ or a tap outside the panel closes it. A tap on a picture in the list opens it full screen: pinch to zoom, drag to pan, a tap closes it.
  - **Compendium** — the rules, as the web Compendium shows them, drawn natively ([compendium.md](compendium.md) → The tablet's Compendium tab).

There is no Scene tab (author, 2026-12-19): a Scene shows on the first tab.

Settings has the app version, the player's **Dice colour** ([dice_colors.md](dice_colors.md)), the connection, and the debug log: **Save debug log** (a file in Downloads) and **Copy log to clipboard** (to paste into a message; a very long log keeps its newest 2,000 lines).

The gear is also on the *Looking for the server*, *No server found*, *Can't reach the server* and *Who plays on this tablet?* screens, so the debug log can be saved when the app can't connect.

The screen on display is refreshed when the server says something changed ([live_updates.md](live_updates.md)), and every 30 seconds just in case. Without a live connection (e.g. an older server) it falls back to polling: Initiative every 2 seconds, Sheet every 5, Notes every 10. The Compendium is read when the tab or one of its pages is opened, not on every change. A screen is only rebuilt when the server's answer changed.

## Player visibility

The API answers only for the assigned Character:

- The initiative list carries names, turn order, whether each has acted this Round, and the vitals a player may see (`Encounter::Visibility`): a Player Character's HP, Mana, Combat Pool and Conditions; for anyone else only the Combat Pool — their HP, Mana and Conditions are marked hidden and the app shows "?". Tier (for the name's colour) is sent for Player Characters only.
- Notes and scene entries are filtered per Character (`visible_to`). Only the public text is sent, never `dm_description`.

## Character sheet

The app is held in portrait. From top to bottom:

- **Top:** the portrait (`metadata.portrait`; each Player Character's starts as a copy of its token picture, in `public/images/portraits/`) over the left third. To its right: the map token (`metadata.creature_token`), the name in its Tier's colour with *Tier 2, Level 6 Halfling Bard 2/Cleric 4* under it (one Class shows no level, a hidden Tier is left off); under those, **Speed** (*35 feet*), **Initiative** (its dice count) and **Perception** (its Prowess) in one row, then the vitals in two columns: HP (current/max, *+X* for temporary HP) | Damage Reduction; Mana | Damage Resilience; Toxicity | Combat Pool. Tapping the portrait or the token shows it full screen; a tap closes it. On the DM tablet, *Current turn* and *Other sheets* are pinned above the sheet.
- **Attributes** | **Conditions**. Each Attribute shows its score less any Ability Damage (all Severities), with a green `*` when a spell, item or ability raises it and a red `*` when something (damage, a Condition, a spell) lowers it; base, racial, inherent and Feat parts do not count. Conditions lists the active effects, the Afflictions (tap one for its save, what a failed save does at most, and the Round it next resolves), Major and Moderate damage to hit points, and Ability Damage of every Severity. Minor hit point damage is left off.
- **Skills** | **Abilities**. Skills lists the trained ones, Aligned first, then Unaligned, then Opposed, each alphabetical; **Show all** adds the rest below them, greyed. Each row: the Proficiency Category letter (**A** green, **U** amber, **O** red — the best among the Classes that train it), a little space, its ranks in a lighter shade of the letter's colour, the name, and the dice and bonus it rolls (*8d  B+2*), with a green `*` before them when a spell or item adds to it. Tapping an Ability opens its description. A Player Character's Feats still to choose read *N Remaining Feats*, in red.
- **Spells**, by Tier; tapping them opens every known Spell, by Tier, each with its name in its Tier's colour, its school, *Range · Duration · Activation · Save*, *Cast with* its Skills and its full description (it scrolls). With one or more Ritual books carried, the list is narrower and a spellbook picture stands beside it under its own **Ritual Book** heading (*×N* for several); tapping it shows each book under its own name, its spells by Spell group — the catalog Spell whose versions they are (Lesser Ward, Ward → Ward; one of a single version goes by that version's name) — as tiles three across, each with its icon (`spell_icons.yaml`: a lone version's own, else the catalog Spell's, else its first version's) and its description; a tap on a group lists its versions as above. A Cleric (a Creature with Sacred Rites) also gets a holy-symbol picture under a **Prayers** heading, listing by Spell group the same way the Invocation rituals they can cast without a book (abilities_design → Rituals); a Cleric with a Ritual book shows both.
- **Items** (see *Items* below).

Every Skill is listed (a Lore, a Perform or any other Set Skill only when the character has it, and one Lore (Untrained) row for every Lore it has not).

Tapping an Attribute opens its pop-up:

```
Strength 18
(19 base + 2 inherent + 1 Enhancement - 4 damage)
Raw physical power. Defines attack damage, … (the player's manual)
ATTRIBUTE CHECK
10 dice, Bonus +0
[Test Roll] [Public Roll]
SAVING THROW
Good Save  9 dice, Bonus +1
[Test Roll] [Public Roll]
```

The pop-ups write *Bonus*; the sheet's own rows keep *B*. A Save is a **Good Save** (green) unless every Class lists its Attribute as Opposed, which makes it a **Bad Save** (yellow).

Tapping a Skill opens:

```
Stealth
Aligned Skill (fast progression)
Prowess 8 (4 Dexterity + 4 ranks)
7 dice, Bonus +2  (+1 Competency +1 Guidance)
[Test Roll] [Public Roll]
```

The second line names the Skill's Proficiency Category — *Aligned Skill (fast progression)*, *Unaligned Skill (medium progression)* or *Opposed Skill (slow progression)* — in its letter's colour; an untrained Skill has none.

The server computes every Roll's Dice Count, final TN and Starting Value (Proficiencies, Dice Resolution, and the Character's items and active Modifiers), so the app and the web sheet always agree. The app only throws and scores the dice ([dice_resolution_design.md](../common/dice_resolution/dice_resolution_design.md)). The full Dice Cap is always rolled from the sheet; only combat actions let the player commit fewer dice.

### Items

The inventory, in small tiles as many across as fit (at least four), each with the item's picture (the web's item images, SVG), its name and its count; the tiles of a row are all as tall as its tallest; equipped items are outlined in gold. Tiles are grouped as **Equipped**, **Carried**, **Tattoos** and the **Sell Pile**, each shown only when it holds anything; Tattoos sit in their own group, never under Equipped or Carried. A magic item's picture has a blue glow behind it: an enhanced or enchanted item, a Tattoo, a Wand, Scroll, Potion or Oil, or an item whose Type grants or casts something (`ItemMechanics.magic?`). A named item can have its own picture in the Item Icon Map, ahead of its Type's (*Orin (Key)*). Tapping a tile opens the item's card: a larger picture, name, category and description, and what can be done with it, through the web sheet's routes ([equipment_inventory_stub.md](../common/ui/equipment_inventory_stub.md)):

An Item with a name of its own shows what it is under its name (*Wyrd Bow of Myrth* — *+1 Wrathful Longbow*). Under the description the card says what the Item does by the rules (`mechanics`, `lib/item_mechanics.rb`), whether or not it has a description: a weapon's +X (*+1 Guidance on the attack, +1 bonus damage, and 1 extra die rolled free*) and its enchantment with its Damage Type's rules; an Armor's Damage Reduction and Damage Resilience with where they come from; an Item's Guidance.

| Group | Actions |
|---|---|
| Equipped | **Unequip** (`/inventory/unequip`) |
| Carried | **Equip** for equippable items (`/inventory/equip`); **Discard** to the Sell Pile (`/inventory/discard`), always confirmed, asking how many when the stack has more than one. A Tattoo has no Discard. |
| Sell Pile | **Claim**, asking how many (`/inventory/claim`); **Equip** to claim one and equip it (`/inventory/claim_equip`) |

**Equip rules** (troubleshooting T-07; the web sheet the same): a two-handed weapon is equipped alone; at most two other weapons, one-handed or ranged; one body Armor, one Shield, two rings, and one Item in every other worn Slot (one Tattoo per Tattoo Slot); the `bag` Slot holds any number. Natural weapons are not counted. An **Equip** that breaks a rule asks first: *Unequip and equip* when everything in the way must go, or one **Unequip \<item\>** button per item when any one is enough (a third weapon, a third ring). The server checks again (`EquipRules`, `lib/equipment/equip_rules.rb`): each inventory row carries `equip_block` (`message`, `unequip` indexes, `choose`), the routes take the agreed `unequip` indexes, and a refused Equip answers 409 when the request asked for `reply=json` (the tablet), or goes back to the sheet unchanged.

The server refuses to discard a Tattoo, and the web sheet's Discard asks for confirmation too. The Sell Pile's **Delete** stays DM-only, as on the web.

### Level up

While the Character is below the level the DM set ([level_up.md](level_up.md)), the app opens **Level up** in place of everything else, with no way out until the levels are taken. It is drawn on the character sheet, as New Character's first steps are ([player_creation.md](player_creation.md)): the top with the numbers the answers so far give, the **Level up** place (where Conditions is) with what the levels are so far (a gold `Level 5` line before each level's own) and the question, and below them what the option in view is.

- **Which Class gains the level?** — the Classes the Character has are bold, with their levels (`Bard 3 → 4`); then **A new Class** (`Fighter 1`). A tap shows the Class's summary and its Abilities by level below, the level being taken marked.
- **Archetype** — a tap shows the Archetype's summary and Abilities.
- **Attribute +N** — in the Attributes' place: each attribute as it was, the new Tier's rise in green (`+1 Tier`), and the picks so far on this Tier-Up (`+2 Chosen`). A tap picks one.
- **Skills** — in the Skills' place, ticked to the count asked for (`2 of 3`), grouped by rate; the Skill in view's text in the Abilities' place. An Archetype's Skills picked anew start with the Skills trained now ticked.
- **Feats**, **Versatile Performance**, deity, spells and the rest — a list in the Level up place; a Feat's text below.

**Next** answers; **Back** drops the last answer, however many levels back. With nothing left to ask, **Level up** takes every level owed, after a confirm. The server asks every question and holds every rule (`POST /api/level_up`); an answer it refuses comes back with the reason above the question.

### The math

**Vitals.** Tapping a vital opens its pop-up (`vitals.cards` in `GET /api/sheet`, worded by `lib/sheet_cards.rb`): for each section a heading, a line saying what it is, then the figures — the main one yellow, the working small:

- **Hit Points** — *34 maximum hp (17 Con × 2 [Tier 2])*; **Death Threshold** — *68 (34 maximum hp × 2)* (the Death Multiplier, [conditions_design.md](../common/conditions/conditions_design.md) → *Death Threshold*); **Wounds** — *18 Remaining Hit Points*, then the damage held at each Severity: Minor pink, Moderate orange, Major red.
- **Mana** — *15 maximum mana (11 Int [Tier 2] + 4 Berserker)*; **Remaining** — *15 Remaining Mana*, and what is spent.
- **Magic Toxicity** — *0 Magic Toxicity*; under smaller headings, **Magic Toxicity Threshold** — *36 Threshold (18 Cha × 2 Tier)* in orange — and **Death Threshold** — *72 Threshold (18 Cha × 2 Tier × 2)* in red.
- **Damage Reduction** / **Damage Resilience** — *2 Points of Damage Reduction (+ 1 Armor + 1 Rage)*: each source, equipped Armor named *Armor*.
- **Combat Pool** — *18 Dice*; *Budget 25 (3 martial ranks × 4 + 13 Wisdom)*; *18 dice = 5 (free) + 5 (costs 5) + 5 (costs 10) + 3 (costs 9)*; *1 Remaining with the next die costing 3*.

A **?** at the pop-up's top right opens the passage of the player's manual it rests on: a section's paragraph (Hit Points and Damage Severity, Mana, Magic Toxicity in Conditions) or a Glossary entry (Damage Reduction, Damage Resilience, Combat Pool). A Creature whose Tier is hidden gets no pop-ups. In an Attribute's or Skill's pop-up, the score and dice lines are gold and open the math behind them.

| Tap | Shows |
|---|---|
| HP, Mana | The Tier's formula with the Character's values filled in, each Class's Mana per level, then the damage taken or Mana spent. |
| Toxicity | The Toxicity Threshold. |
| Damage Reduction, Damage Resilience | One line per source: the Tier, each piece of armor, each active effect. |
| Combat Pool | The Budget and the price table of the web sheet's Combat Pool popup ([creatures_minimal_stub.md](../common/ui/creatures_minimal_stub.md)). |
| An Attribute's score (pop-up) | Its base, racial, inherent and item parts. |
| Its Check's or Save's dice, a Skill's dice (pop-up) | For each Class, the rate the ranks advance at (Aligned, Unaligned or Opposed; for an untrained Skill, the rate it would have) and the ranks that gives; then the Prowess, the bonus and dice it becomes, and the TN. |

The server writes every line (`lib/sheet_math.rb`) from the same code that computes the number, so the math always ends on what the sheet shows; the app only displays it. A Character whose Tier is hidden (`hide_tier`) gets no math and no **?**, because the math names the Tier.

## Rolling

1. A tap on a Skill (the Initiative screen's Skill checks) opens the roll window at once: the check, its blank dice, and **Test Roll**, **Public Roll** and **Close** at the bottom. An Attribute's or Skill's pop-up on the Sheet has its own Test Roll / Public Roll, which open the same window with that roll started.
2. The window's title line holds the check's name at the left (*Sense Motive Check*, no character name) and its TN and net Bonus in the centre (*TN 7, Bonus +1*; no Bonus when it is 0) — written out, not *B+1*, on every full-size screen; only the condensed Sheet rows say *B+1*. Then d10s tumbling onto the screen and settling on their values, colored by state (Failure red, Success green, Ace blue, Neutral plain — the web sheet's colors).
3. **Starting dice.** Each starting success is a small green d10, each starting failure a small red one, with no number, before the first die of the first row; when the row is full, the first row holds fewer dice to make room (author, 2026-12-16: before the dice, never above them). Only the dice table's bands put them on a row of their own. Every place the tablet shows a Roll's dice shows them: this window, an action's roll card, the dice table (after the Roll's label) and the saves before a turn.
4. The result line shows the Roll Outcome, large, then the total and how it was reached: *Success (6 total, 7 Rolled − 1 Starting Failure)*, or *Success (6 total)* with no Starting Value; under it the Ace Count when there are any. The dice values are not written out: the dice show them.

| | Public roll | Test roll |
|---|---|---|
| Waits for the DM's **Approve** | Yes — the DM may fudge it first ([action_flow.md](action_flow.md) → Fudging) | No |
| Sent to the DM's Roll Log | Yes — `POST /dm/roll`, the same fields the web sheet's compact roll sends | Never; not shared with anyone |
| Can be rolled again from the window | No — one roll, like the web sheet's compact roll; **Replay** throws the same dice again | Yes; Public Roll stays on offer after any number of Test Rolls |

A Spell aimed at a creature or a point (Silence) is listed twice: as itself, at a creature, and as *Silence (at a point)* (`target` `point`), which reads *A point: the DM places it on the map. No save.* and rolls nothing.

A public roll asks first (`POST /api/checks`): its window reads *Waiting for DM to calculate modifiers* under its blank dice. Once approved, the heading lists the Circumstance the DM set like any other Bonus or Penalty; a fudge is never shown. An action's roll card does the same: *Waiting for DM to calculate modifiers* under a Roll the DM has yet to approve, and the Roll's Circumstance after its TN once set. The DM approves it — with a fudge, with the roll's Circumstance set to a new value, or neither (a new Circumstance moves the TN the phone rolls at; [action_flow.md](action_flow.md) → Fudging) — or denies it, in the notice on every DM page or on the DM tablet. Approved, the window shows a **Roll** button (author, 2026-12-16): nothing is rolled until the player taps it; then the phone rolls, landing the dice in the fudge's band, sends it with its `check_id`, and offers **Replay**. Denied, the window says so and offers Test Roll / Public Roll again. Closing the window while it waits withdraws the ask, and a new ask replaces the Character's earlier one. The DM tablet's own rolls from a sheet do not ask.

The roll's kind sits at the right of the title line: *TEST ROLL* (red, as *Waiting for DM* is), or for a public roll *Waiting for DM*, *Approved* until rolled, then *PUBLIC ROLL* (*Not approved* when denied, *NOT sent* when the server could not be reached).

## Phase

On the DM tablet, the title bar's **Phase** button lists the Phases — for now only **Combat** and **Social Encounter** (author, 2026-12-19; Looting, Traveling and Downtime come back later). Viewing as a Character, the tablet goes back to DM first (`POST /api/dm/phase` `{ phase, places, scene_id }`):

- **Combat** starts a fight. A pop-up asks for the **Map** first — every Map, and **No map**, starting at the Active Map (`map_id` in `POST /api/dm/phase`, `null` for none; `maps` and `active_map_id` in the DM tablet's `GET /api/initiative`) — then lists every creature with its place in the turn order: **Fudge** (the default: rolled as usual; its list starts with *No fudge*) or 1st … Nth, to make sure the big bad goes first, or last. **Start Combat** sends the places ([encounter_design.md](../common/encounter/encounter_design.md) → *Fudged Initiative*).
- **Social Encounter** asks which Scene: *None* or an active Scene, the current one ticked; picking it again while in a Social Encounter switches Scene ([scenes.md](scenes.md)).
- Social Encounter during a fight asks *End combat?* first; yes ends the fight and sets the Phase.

In a Social Encounter with a Scene, the first tab shows the **Scene card** under the Downtime bar (`scene` in `GET /api/initiative`): its title; the picture as a small square on the left (a tap opens it full screen) with the player text (and, on the DM tablet, the DM text) on the right; then its map ([scenes.md](scenes.md)).

## Roll Initiative

Start Combat rolls every creature's Initiative on the server, fudge included, and holds it back ([encounter_design.md](../common/encounter/encounter_design.md) → *Rolling Initiative*). While it waits, every tablet that has rolled, the DM's too, reads *Waiting for: Olga, Lysander, and Stumpy* — the Characters still to roll (`initiative_waiting` in `GET /api/initiative`). A tablet still to roll shows no such line, only a **Roll Initiative** button (`initiative_roll`; no card or dialog), so the player can still take Free actions first. It (`POST /api/initiative/roll`) throws those dice over the screen like any roll, on that tablet only, in plain colours with no border (Initiative has no success or failure), and the Character takes its place in the order. A Shared tablet's button rolls all of its Characters at once, each under its name and in its own dice colour. Under the line every tablet, the DM's too, shows the Rolls so far (the rolls are public; author, 2026-12-16): each creature that has rolled, in turn order, its name, its dice, small and left-aligned, and **HP** with its HP bar (below), re-ordered as each one rolls; under them each Character still to roll, its name and one greyed, blank die per die it rolls (`initiative_board` in `GET /api/initiative`). Once the last tablet has rolled, the other creatures' rolls are shown too. The DM tablet shows **Roll Initiative for Players** (`POST /api/dm/roll_all_initiative`) while some are still to roll, which shows them all. Everything stays on every screen until the DM presses **Start Combat** (`initiative_ready`; `POST /api/dm/start_first_turn`; on the web Combat Tracker too), so everyone sees the rolls (author, 2026-12-18); only then does the first turn begin. Until then there is no Round and no turn line: only **History**.

**HP bar** (author, 2026-12-18): the Combat Tracker's bar (`.hp-bar`) — green for what is left, then Minor (light red), Moderate (red) and Major (dark red) damage, each a share of max HP (`hp_bar` in the board and in `order`). Players see the bar only, never the numbers, for every creature; the DM tablet adds *current/max*.

## Damage card

On the DM tablet, an attack whose damage is up is a small card (`card` in `dm.actions` of `GET /api/initiative`; [action_flow.md](action_flow.md) → Damage card): the headline with its Successes in small print, a line per damage with its total as a gold box and its reckoning, the split under it, **Threshold** as a gold box, then Bleed and the like when not 0, and **Confirm** / **Cancel**. Tapping a gold box changes that number on the DM's page (`POST /api/dm/flows/:id/field`); **Confirm** commits (`POST /api/dm/flows/:id/command` `commit`).

## Initiative screen

This is the player's half of the web app's Turn Action Stub ([turn_action_stub.md](../common/ui/turn_action_stub.md)): the player picks an action and how many dice to commit. Targets, defenses, rolling and applying the result stay with the DM.

### Combat

Top to bottom (author, 2026-12-19):

1. **Heading** (pinned: it stays at the top however far the screen scrolls) — *INITIATIVE — ROUND 1 0/2* in large type (the Round as `round_label`), then whose turn it is: *\<name\>'s Turn* (*Your Turn* on the player's own) with that Combatant's Combat Pool dice; on the player's own turn also what is left to act with (*2 Main Actions Remaining*; *Full Round Attack* when none are left but weapon attacks can go on; else *No Actions Remaining*) and *HP 30/40   Mana 5/8   Toxicity 2/10*. A tap on either shows the **turn order** under them, and hides it again. Each creature: its place, name, *Player character* or *Enemy*, its **conditions**, its Initiative dice, Turn / Acted / Waiting and its HP bar. The conditions are shown to everyone for every creature (`states` on each `order` row): Afflictions by name without their Potency, Shock, Pain, the Conditions on it, and the states an attacker gains from — **Unaware** (Round 1, before its turn), **Helpless**, **Flatfooted** (no Combat Pool dice left to defend with). A long order scrolls on its own.
2. **Active Box** — one thing at a time, the first that applies:
   - **Approval Request** (DM tablet): the first request or action waiting on the DM's Approve (a request; a roll's fudge and Circumstance; damage to approve), with *1 of 3 waiting* when there are more. Approving or cancelling it shows the next at once; the answer is sent in the background, in order, and sent again while the connection is down until the server takes it (`ApprovalOutbox`, in memory only: after a restart the server asks again for what it still waits on). A refusal brings the request back.
   - **Pending Roll / Pending Choice**: the first step waiting on this tablet ([action_flow.md](action_flow.md)) — a roll card with its Roll button, or a choice (a defense, an ally's shield, Luck).
   - **Saves before the turn**, while the turn waits to be started (the DM tablet's Roll / Start Turn / Automate Turn).
   - **Your Turn**: the action panel (*The action panel*, below).
   - **Recent Action**: one short line saying what just happened (`latest`), e.g. *Banshee hit Lysander for 8 damage*, *Banshee is attacking you, you cannot dodge (Flatfooted)* — no dice and no buttons; History keeps the dice (author, 2026-12-19). It stays until a newer one replaces it, it is the player's turn, or the player has a roll. On anyone else's turn the Free actions and Reactions follow it.
   With nobody acting yet, the Recent Action and *Roll Initiative* (below) take its place.
3. **Bottom bar** (pinned) — the player's own row: the name in its Tier colour and the Combat Pool as small d10s. On its right **Waiting for Lysander and Cottonballs** — everyone this tablet waits on (the acting creature; the players whose step an action of theirs waits on; *the DM*) — or, on the player's own turn with nothing under way (no roll, request or step pending), an **End Turn** button. Tapping the row opens HP, Mana, Combat Pool, Conditions and Main Actions left. The player's own pool and Mana subtract this turn's pending requests. Remaining dice are filled and spent dice hollow; the fill shows how much is left (more than half green, a quarter to a half amber, under a quarter red), and while choosing how many dice an action uses, that many turn yellow, from the left.

**How many dice?** — the dice picker under a chosen action: one plain die for each die below the action's minimum (always included), then one numbered die per count. A weapon's **Speed** adds one amber die marked **S** on the far left per point of Speed; they light up with the count, so 5 dice at Speed 1 lights 6 dice while the count still reads 5. Tapping a die that cannot be picked — a Speed die, one below the minimum, or a count the player cannot afford — flashes it red and does nothing else (the action stays open).

The turn's saves ([action_flow.md](action_flow.md) → *Saves before a turn*) are rolled from the Active Box; each save already rolled reads what it will do (*Bleeding: 3 minor damage · Potency 9 → 7*), and **Automate saves** rolls the ones left without dice (`turn_saves` in `GET /api/initiative`; `POST /api/turn/saves/automate`). No action is offered until the DM starts the turn (`awaiting_start`).

#### Pending Roll

A roll waiting on this tablet (author, 2026-12-19), top to bottom:

1. **H1** — what the roll is for: *Attacking The Banshee with Greataxe*.
2. **H2** — the weapon or check and its TN: *Gary Axe (TN 4)*; then *Bonus +4* with its parts small after it: *(+1 Competency +1 Guidance +2 Circumstance)*. The weapon's name is the attacker roll's `title`; its parts are `bonuses` (each Bonus or Penalty but Circumstance, which is shown from the roll's own Circumstance). No bonus at all shows no Bonus.
3. Rerolls, small, when there are any (a Condition's, Luck's).
4. **The weapon's extra dice**, one line each, in the flavour's colour: *1 Additional Enhancement Die* for unflavoured dice (Gary Axe); *2 Additional Fire Dice (Fire does 1 more damage on a hit)*; *1 Additional Emotional Die (Emotional dice deal 3 damage on an Ace instead of 2)*. The weapon has one or the other: no choice. The flavour is the declared weapon's enchantment (`flavor { type, label, note }` on the extra line); the note is written from the Damage Type's `mechanics` in `encounter_config.yaml`, so a rule that is not in that data is not shown.
5. **The dice** — the player's dice and the extra dice in one row: the player's in their colour, the extra dice in the flavour's (fire orange, cold ice blue, electricity yellow, acid lime, emotional pink, radiant pale gold, demonic dark red, force violet, other flavours lavender; unflavoured dice in the player's colour).
6. **Roll** — rolls every line of it at once.

### Social Encounter

Top to bottom (author, 2026-12-19):

1. **Downtime bar** (pinned) — the title centred: the Scene's name, else the Phase's. The date small on the right. The time is not written: the bar is a sky, and a sun or moon on an arc from the bottom left, over the top middle, to the bottom right tells it. The sun tops the arc at noon and the moon at midnight; each is up twelve hours, so at 06:00 and 18:00 both sit in opposite corners. The sky is day blue, night blue, and reddens near 06:00 and 18:00 (`clock` `{ date, minute, title }` in `GET /api/initiative`).
2. **Scene card** (with a Scene).
3. **Recent Action**, when there is one.
4. **Second box** — an Approval Request (DM tablet), else what waits on the player, else as out of combat (below): the Skills first, then the action panel without Move; on the DM tablet the group checks and time controls.

"The player's turn" means the party's Phase is Combat, combat is running, and the player's Combatant is the acting one. When there is no combat the screen says so, and offers the character's Skills to roll: one button per Skill Category (`Skill Categories` in `docs/common/proficiencies/proficiencies_config.yaml`), three to a row, each a third of the row wide (a short last row leaves the rest empty). A tap on a category lists its Skills with their dice and bonus; a tap on a Skill rolls it as the Sheet does (*Rolling*). A category holds the Perform, Craft, Game and Profession skills the character has. Knowledge and Observation hold one **Lore (any)** in place of every Lore (author, 2026-12-16): the player never says which Lore; it is always a public roll (no Test Roll), and the window shows no dice or TN until the DM approves it. The DM must pick the Lore to approve it — one the Character knows, or Lore (Untrained), each with its dice and TN (`lore_options` on the request; `lore` in `POST /api/dm/checks/:id/approve` or the web notice's *Which Lore?*) — and the phone rolls what the server sends back (`dice_count`, `tn`, `starting_value`, `bonus_penalty_list` in `GET /api/checks/:id`). The player sees only *Lore check*. The Sheet's own Skill list still shows each Lore by name. `GET /api/initiative` answers them as `skill_categories` — none in combat, and none on the DM tablet.

### Out of combat (Social Encounter's second box)

Out of combat is combat without initiative (troubleshooting T-08): everyone acts at once, paying from the Combat Pool; Main Actions are not counted. Every way the DM passes time gives every Combat Pool back (`State#reset_all_combat_pools`, first thing in `time_passed!`), and so does ending combat (`State#end_combat`). Top to bottom, under anything waiting on the player:

1. **Loot** (Looting Phase only) — the pile, each item with **Claim** and **Give** (to anyone in the encounter; a quantity is asked when there are several). **Loot** sends what is left to the Party's Sell Pile once every player in the encounter has pressed it (*Loot (1/3)*), or at once when the DM presses it.
2. **Vitals** — two to a line: HP (with temporary HP), Mana, magic toxicity and Combat Pool; under them, only when there are any, the damage by severity (each coloured as on the web HP bar: Minor light red, Moderate red, Major dark red), ability damage, Afflictions and Effects.
3. **Skill checks** — the category buttons in one row.
4. **Casting** — each Long Cast under way (*Casting X, until …*); **Stop casting** and **Finish** are among the actions.
5. **Spells** — the action panel's Spell tiles (*The action panel*). Everything an active Spell offers — a conjured weapon's strike, **Retarget**, its channel, **Maintain**, **Stop casting** and its *End* / *(conc)* — is one tile under the Spell's name and icon, *Active* under it, opening onto those actions as cards (`tile_spell` on each option; author, 2026-12-18). The strike is named like a channeled Spell (author, 2026-12-17): *Standard Spiritual Weapon (channel)*, a target, then dice. The tile says what the strike is now: *Free attack* while one is left this turn (*2 left* when there are more), *Main Action* after. A free attack asked for and not resolved yet counts as used, so the next strike is offered as the Main Action it will be. A weapon already aimed strikes its own target: it is the only one offered, and it is picked for the player (`not_targets` on the option). A Spell that rolls nothing (Spiritual Shield, Ward) is cast as soon as the DM accepts it: no fudge, nothing left on the DM's page. A **Rituals** tile beside them opens the Ritual books' Spells (and a Cleric's Sacred Rites) as Spell-group tiles; a tap on one lists its versions with Tier, time, gold and Mana and **Draw** (greyed above the Character's Tier). Draw asks to confirm; the gold (from the Character, then the Party) and the Spell's Mana are paid at once and not refunded, as a Long Cast pays its Mana when begun.
6. **Actions** — every other action on its own card (Abilities such as Rage, a held Spell's channel, Finish, Stop casting); no groups.
7. **Consumables** — tiles as on the sheet (icon, name, *×N*). A Potion's or Oil's magic toxicity is shown as what will land on its target: the item's own plus its Spell's. A tap shows the item's description and its buttons: **Quaff** (Potion, self only), **Read** (Scroll, anyone), **Throw** / **Apply** (Oil), **Throw** for a thrown one (Alchemist's fire — fire damage — and Acid jar — acid: `thrown` in the equipment config) — at another creature or **An object**, never the thrower. A throw is a thrown weapon's attack (author, 2026-12-16): Martial, **How many dice?** from the Main Action minimum to the Dice Cap, paid from the Combat Pool with the Draw Cost as any thrown weapon's (`throw_dice` on the item). At a creature it is an attack the DM approves and finishes in the builder, which the target may Dodge; the commit uses one up. At an object the roll window opens waiting for the DM's Approve (fudge and Circumstance as any public roll), then the player rolls; the dice and one item are spent, and *Latest* reads the damage as against a flat-footed creature — *Alchemist's fire at an object: 7 fire damage* (base damage + Martial Competency + Successes), or *miss* — nothing is applied. The DM tablet acting for a creature rolls it at once. In combat a thrown one is **Attack: Alchemist's fire** under Ranged, and a Potion or a Scroll is a Consumable tile of the action panel; **Use** (anything else), then whom, then a confirmation; a Potion's or Scroll's pop-up also shows its Spell's description as that Tier reads it, with what its channel does (Heal: the bleeding); the pop-up and the confirmation name the item in its Tier's colour with *Tier 1* under it (a mundane item — no Spell, Tier 0 — stays plain); and **Give** — to anyone else in the encounter, a player's Character or an NPC, with a quantity when there are several (under 20: a box per amount, five to a row; 20 or more: a number field) — given at once (`POST /api/downtime/give`; author, 2026-12-18). One that rolls goes to the DM as an action, like the Item action in combat, after **How many dice?** (its affordable counts, as in combat); one that does not is used at once. A healing potion rolls only for a drinker who is bleeding (the drinker's best Skill reduces the bleeding). Each use costs the Main Action minimum of Combat Pool dice. A Spell held from an Item is channeled under the Item's name (*Potion of Petty Healing*), not the Spell's.

On the **DM tablet**, **Adjust a creature** (in combat and out of it, while the encounter has creatures) and, in combat, **Back to \<name\>'s turn** come first, right under the turn's heading ([device_assignment.md](device_assignment.md) → *The DM tablet* → DM tools; `InitiativeScreen#dmTools`).

The **DM tablet** shows **Pass time** (1 Round, 1 Minute, 10 Minutes, 1 Hour, 8 Hours, Rest night) and **Act for** — a chip per creature in the encounter, Player Characters first. Picking one shows that creature's view, and its actions are approved at once (`actor_id` on `GET /api/initiative` and the requests). `POST /api/downtime/use_item`, `/api/downtime/ritual`, `/api/loot/claim|give|sweep`, `/api/dm/time` (`lib/routes/downtime_api.rb`).

### Group checks

Out of combat the DM tablet opens with **Group checks** (`lib/routes/group_checks.rb`):

- **Silent / Public.** Silent rolls everyone at once on the server; only the DM sees it. Public asks each player picked to roll on their tablet (*Checks from the DM*: **Roll**, then their dice, the outcome and **Replay**). The card's title line is the check at the left — *Deception check*, or with NPCs *Deception check against Kael* (*against Kael and Bran*) — and *TN 7, Bonus +1* in the centre. Until the player has rolled, their screen shows only their vitals and the check: every action, Skill check and the Loot come back once it is rolled.
- **Players** — **All** (every Player Character in the encounter) or the ones picked.
- **NPCs** — **None**, or the NPCs picked, under a thin line that parts them from the players. Picking any turns the Skills into opposed pairs, the players' Skill first: Deception / Sense Motive, Sense Motive / Deception, Disguise / Perception, Perception / Disguise, Intimidate / Sense Motive, Sense Motive / Intimidate, Any / Any (asks the DM for both Skills). The NPCs are rolled at once. The side named by the active Skill (Deception, Disguise, Intimidate) makes the check; Any / Any has the players make it. Each player is matched against each NPC: the checking side's DoIS minus the other's, a success at the Default Success Threshold ([check_resolution_design.md](../common/check_resolution/check_resolution_design.md) → Opposed Checks).
- **Circumstance** — − / + ; it applies to the players' rolls only.
- **Skills** — Perception, Sense Motive, Investigation, Appraisal, Lore. **Lore** asks which Lore; a player without it rolls Lore (Untrained). Players see only *Lore check*, their dice and the outcome — never the Lore, the TN or the bonuses.

A player's public roll (a Skill from the tablet or the web sheet) shows on every tablet as *Latest* ([action_flow.md](action_flow.md) → Latest) until something newer replaces it. The DM tablet shows the newest group check only, every roll and match shown, until the next check replaces it; a player's tablet shows each check still to roll, else its newest rolled one. Nothing has a ✕ (author, 2026-12-18). Each player's roll goes into the Roll Log, so it is in the DM Page's Roll Log and every tablet's History. `POST /api/dm/group_check`, `/api/dm/group_checks/:id/close`, `/api/group_checks/:id/roll`; the player's part is `group_checks` in `GET /api/initiative`.

The options come from the same server code that builds the DM's turn menu (`api_turn_options` in `lib/routes/api.rb` reuses the Attack, Cast, Item and Special builders), so they match what the DM can pick:

| Option | Action type | Dice | Combat Pool cost | Mana |
|---|---|---|---|---|
| Attack: `<weapon>` (one per equipped weapon, natural attack, and Unarmed) | Main | {{Main Action Minimum}} (Main Action Minimum) up to the weapon's Martial Dice Cap | weapon Speed + dice, + the Draw Cost for a ranged weapon whose ammunition is not in hand | — |
| Break Free (`<Condition>`): held, frozen or pinned. Listed first; under frozen or pinned every other option but End Turn is closed (*pinned: break free first*, or *frozen: …*). A tile in the **Special** section. The player rolls its Athletics check on the phone once the DM approves | Main | {{Main Action Minimum}} (Main Action Minimum) up to the Athletics Dice Cap | dice | — |
| Move (closed, *you cannot move*, while held, frozen or pinned) | Main | — | Move Cost ({{Move Cost}}) | — |
| Draw `<piece>` (one per piece of ammunition or thrown weapon not in hand) | Free, own turn only | — | Draw Cost ({{Draw Cost}}) | — |
| Cast: `<spell>` (known spells, cast with the Class's Skill, and spells from an equipped Wand or Ring, cast with the Skill the Character is best at — the spell's own or Evocation) | the spell's activation | rolled spells: Action Minimum (Main {{Main Action Minimum}} / Bonus {{Bonus Action Minimum}} / Reaction {{Reaction Action Minimum}}) up to the casting skill's Dice Cap | dice (no-roll spells: the Action Minimum) | Mana Cost Per Tier |
| Cast: `<Spell>` cast as a Reaction (Glamour, Grasp, Timely Inspiration) | Reaction: on anyone's turn, while the Character can react | as Cast | as Cast | Mana Cost Per Tier |
| Use: `<potion or scroll>` (cast with the Skill the Character is best at — the spell's own or Evocation; no **Which skill?**) | Main | as Cast, up to that Skill's Dice Cap | as Cast | — |
| `<Ability>` with a free / bonus / main activation (e.g. Rage, Magical Performance) | its activation | channeled Abilities: the Action Minimum up to the pool | Action Minimum (Free {{Free Action Minimum}}, Bonus {{Bonus Action Minimum}}, Main {{Main Action Minimum}}) | the Ability's `mana_cost` |
| `<Spell> (channel)` — a strike (one per active Spell that strikes, e.g. a Spiritual Weapon; on its Spell's tile under Special; `spell` names its Spell) | Free while the Spell has a free attack left this turn that is not asked for already, otherwise Main; own turn only | {{Main Action Minimum}} (Main Action Minimum) up to the casting skill's Dice Cap | dice, less the free attack's dice | — |
| Retarget: `<Spell>` (one per active Spell that redirects and is aimed at someone, e.g. a Spiritual Weapon or a shield beside an ally; never one of range Self). Asks for the new target: not the creature it is aimed at now, nor — for a weapon — the Character. A tile in the **Special** section | Main | — | Retarget Cost ({{Retarget Cost}}) | — |
| `<Spell> (conc)` for each active persistent Spell (asks the DM to refill or end it); `End: <Spell>` for a Spell that strikes (Spiritual Weapon), whose attack is its *(channel)*. Own turn only | Main for a Reservoir Spell (a Refill is a Main Action); Free otherwise — ending a Spell takes no action (author, 2026-12-17) | — | — | — |
| `<Spell> (aim again)` (one per cast of a cone the Character holds, e.g. Surface Thoughts; beside the Spell's own Cast option) | Main | as the Spell | as the Spell | 0 |
| `<Spell> (channel)` (one per cast the Character holds and channels each turn, whatever it was cast from — a Spell, a Potion, a Scroll: Mage Hand, Lesser Phantasm, Heal; beside the Spell's own Cast option) | Main | as the Spell's channel | as the Spell's channel | 0 |
| Cast: `<Spell>` whose casting time holds the caster (begins the Long Cast) | Main | — | 0 | the Tier's Mana Cost |
| Finish: `<Spell>` (a Long Cast whose time is up; own turn only) | as the Spell | as the Spell | as the Spell | 0 |
| Maintain: `<Spell>` (one per Long Cast not yet maintained this turn; own turn only). Applied at once. Closed (*needs both Main Actions*) once a Main Action is spent, or under a Condition that leaves fewer than {{Main Actions Per Turn}}. A tile in the **Special** section | Main: both of the turn | — | — | — |
| Stop casting: `<Spell>` (one per Long Cast the Character is in the middle of; own turn only) | Free | — | — | — |
| Stop casting (a `casting` Condition the DM laid by hand, with no Long Cast behind it; own turn only) | Free | — | — | — |
| End Turn | Free | — | — | — |

A spell whose casting time is longer than the turn is a Long Cast ([encounter_design.md](../common/encounter/encounter_design.md) → *Long Cast*). Its card says so — *takes 3d10 minutes: no actions or reactions while casting, then you finish it* — and asks for neither dice nor a target: the cast is only begun, its Mana paid and its casting time rolled when the DM commits it (*Thora Stoneveil begins casting Faint Hearsay: 17 minutes (3d10: 4 + 6 + 7).*). While the Character is casting, every option but **Maintain**, **Stop casting** and End Turn is closed (*casting Faint Hearsay*), and no Reaction is offered to them. On each of their turns after the one the cast was begun in, **Maintain** keeps it up (*Long Cast → Maintaining*): it needs no approval, takes both Main Actions and is then gone from the list. Until then End Turn's card reads *Faint Hearsay is not maintained: it ends with your turn.*, and ending the turn so ends the cast. **Stop casting** shows how the time came out (*Casting Faint Hearsay: 17 minutes (3d10: 4 + 6 + 7), until 10:17*) and stops the cast at once: it needs no approval, and gives no Mana back. Once the time is up its card reads *Faint Hearsay: ready to finish*, and the spell's own option comes back as **Finish: `<Spell>`** — the cast itself, with its dice and its target, for no Mana — the one thing open beside Maintain, Stop casting and End Turn. Out of Combat the DM finishes it. A Potion or a Scroll is always a Main Action, whatever its spell's own action. A Scroll of a spell with a longer casting time begins the cast in the same way — its card reads *takes 3d10 minutes* — and is used up as the cast begins; the cast is then finished like any other. A Potion never takes longer than its Main Action.

A spell cast as a Reaction ([encounter_design.md](../common/encounter/encounter_design.md) → *A Reaction Spell* — Glamour, Grasp, Timely Inspiration) reads **Reaction** on its card and takes no Main Action. It is offered on the other creatures' turns too, for as long as the Character can react: the section then reads **Reactions**, or **Free actions and reactions**. Asked for on someone else's turn, it runs on the DM's page in the Character's own Reaction builder ([turn_action_stub.md](../common/ui/turn_action_stub.md) → *Reaction*). Healing Word is not asked for: the DM offers it as the hit it answers is resolved.

While a Condition holds the Character to no aggressive actions ([encounter_design.md](../common/encounter/encounter_design.md) → *No aggressive actions* — lulled), its attacks, a conjured weapon's strike and its aggressive spells and items are closed: *lulled: no aggressive actions*.

A cone its caster aims ([encounter_design.md](../common/encounter/encounter_design.md) → *An aimed cone* — Surface Thoughts) asks for its dice and no target (`target: area`): the DM aims it on the Map, or names the creatures it catches. A Bard's spell offers **Which skill?** with one button per trained Perform Skill and its bonus, the one the Bard is best at first; the dice stop at that Skill's Dice Cap ([encounter_design.md](../common/encounter/encounter_design.md) → *A Bard's casting Skill*). No other spell asks. A spell of the Character's Class is cast with the Class's Skill ([creatures_design.md](../common/creatures/creatures_design.md) → *Casting Skill*); a Potion, a Scroll, and a Wand's or a Ring's spell with the Skill the Character is best at.

**Held casts.** Casting a spell always casts it: Heal heals every time. Each cast the Character holds and keeps up by hand ([encounter_design.md](../common/encounter/encounter_design.md) → *Channel a held Spell*) adds an option of its own (key `cast:channel:<id>`), listed with the spells and named for what it is: `Trivial Surface Thoughts (aim again)`, `Mage Hand (channel)`, `Heal Petty Wounds (channel: Olga)` when it acts on someone other than the Character, `Mage Hand (channel 1)` / `(channel 2)` when two casts of one spell are held. Its card describes what the channel does, as the spell words it. It is a Main Action for no Mana, rolled with the Skill the cast was made with, and keeps that cast going for the turn; a turn that ends without it ends that cast and leaves the others. A channel that acts on the creatures its cast acted on asks for no target (`target: self` for the Character alone, otherwise `target: held`, which the app reads as nothing to pick), and neither does upkeep (`target: self`); a cone is aimed as at the cast (`target: area`), and a dart is aimed anew (`target: creature`). The outcome lines are *Lysander channels Mage Hand.* and *Thora Stoneveil aims Trivial Surface Thoughts again.* A potion drunk is held the same way: after a Potion of Heal the drinker's list reads `Heal Petty Wounds (channel)`, and channeling it reduces their bleeding.

A spell aimed at nobody — one that only rolls its Roll Tables, as Hearsay draws its spirits — asks for its dice and no target (`target: none`). What the tables drew goes to the DM alone ([encounter_design.md](../common/encounter/encounter_design.md) → *Roll Tables of a Spell*): the phone's outcome line names how many came and nothing else — *Thora Stoneveil cast Faint Hearsay: 3 spirits.*

### The action panel

One panel serves combat and out of combat (author, 2026-12-17), so a Spell or a Consumable is picked the same way in both. Top to bottom:

- **Abilities** (**Reactions** on anyone else's turn when only Spells are left to offer) — a tile per Spell group, then one tile per active Spell (opening onto its actions) and one per other special action (opening straight onto its card), each with its icon from [spell_icons.yaml](../common/abilities/spell_icons.yaml) (an Ability's too; no icon until its file is in `public/spell_images/`; an action ending an Ability, such as **End Rage**, shows the Ability's icon greyed, `icon_ended` on the option), the Character can cast, three across with its icon (as the Ritual tiles'), its description and, at its top right, the Tiers it has, each number in its Tier's colour (*0 2 3*; author, 2026-12-16 — the Ritual and Sheet tiles too). One of a single version goes by that version's name; a group with no version that can be cast now is dimmed. A tap moves that tile to the top left with **Back** under it and hides the other tiles; to its right, the versions known as action cards, lowest Tier first — one version opens straight onto its card. A card reads *Heal (Invocation +3)*, then *4–7 dice · 2 mana*, then its Range, Duration, activation and Save (`meta` on the option), then the spell's description. The tile or Back closes it again and unpicks the version (`group`, `group_name`, `group_description`, `icon`, `group_icon` on the option). The Abilities, a held Spell's channel, **Finish**, **Retarget**, **Maintain**, **Stop casting**, **Break Free** and an active Spell's *(conc)* are tiles here: one per active Spell for that Spell's actions, one each for the rest.
- **Mundane** (**Free actions** on anyone else's turn) — a tile per action, three across, in this order: melee attacks, ranged attacks (and **Draw**), **Move**. A weapon attack's tile carries the weapon's own icon (`icon` on the option), Move the boots. A tap opens its card as an Abilities tile does. Out of combat Move is left out. End Turn is the bottom bar's (author, 2026-12-19).
- **Items** — not on anyone else's turn. The Consumables first (in combat a `kind: item` option, opening onto its **Use** card; out of combat the item's own buttons, *Out of combat* → Consumables), then everything else the Character carries (from the Sheet's inventory), a tap showing its description. Left out: what is equipped, Tattoos, Armor, Shields, Clothing, the sell pile, and a weapon already under Mundane.

### Picking a target

When there is an Active Map (`/api/initiative` → `map`: the player's view,
with fogged and hidden Tokens left out), the target is picked by tapping its
token. Each token is ringed in its player's dice colour
([dice_colors.md](dice_colors.md)); monsters and Characters with no phone use
the DM's. An inner circle shows the token's Tier colour. The chosen target gets a gold ring outside that, with its name;
tokens that cannot be targeted are faded. A creature taken out by damage (Dying, Dead, or an attribute at 0 that stops it acting) is crossed out with a red X, on the DM's Encounter map too. Pinch to zoom, drag to move. The DM's
Encounter map rings Combatant tokens the same way. Every
target also has a name button under the map. A target whose token is not on
the Active Map (never placed, hidden, or under fog) can only be picked by its
button. Tokens are not placed automatically: the DM places them.

Picking a target — its token on the map or its button — **puts the map away**, so the rest of the action
(the dice, the button) is in view. A **Show map** / **Hide map** button sits
above the target buttons; the map comes back for the next action (on the DM tablet, also when the turn moves to another creature).

### Requests

Nothing waits for the DM to approve it (author, 2026-12-18). **Attacks, Spells, Items, Abilities and Break Free** start at once and run step by step on the server — the target chooses a defense (or rolls a save) on their own phone, allies and Luck holders are asked, everyone rolls on their phone. The DM tablet approves each Roll before it is rolled (fudge and Circumstance) and approves a hit's damage; nothing else. See [action_flow.md](action_flow.md). **Move**, **Retarget** and ending an active Spell roll nothing, so they apply at once (`POST /api/turn/requests`); a Refill stays with the DM.

Requests belong to the turn they were made in. Once the turn moves on they disappear. They are kept in memory, so restarting the server clears them.

The server rejects a request when it isn't the player's turn, the option is unknown or unaffordable, or the dice count isn't one of the choices. The app additionally greys out options that this turn's pending requests have already used up: Combat Pool, Mana, and the two Main Actions.

**End Turn** asks *End your turn?* (**End turn** / **Cancel**) and ends the turn at once: no request, no DM approval ([action_flow.md](action_flow.md) → End Turn needs no approval).

**Draw** spends its die at once, with no request either. Until then the weapon's card reads *Speed 2 + 1 to draw + 1 per die* and its dice picker shows the draw as one more **S** die; once drawn it reads *Speed 2 + 1 per die — Arrow ready*, the Draw option is gone, and Status lists *Arrow ready* under Conditions. The Ranged group stays open after a Draw.

## Settings

Reached from the gear at the top of every screen. **Done** (or back) returns to where the player was.

| Section | Contents |
|---|---|
| App | The version (`BuildConfig.VERSION_NAME`, e.g. `v0.006 a (1a2b)`). |
| Connection | **Server** — the address of the server the app is talking to, or *Not connected*; never a remembered address. While the app opens its connections on the Wi-Fi itself (Connecting → *Wi-Fi only*), a **Route** row says so: *Straight over Wi-Fi, which has no internet. Everything else on the phone uses mobile data.* While not connected, two more rows: **Last server** — the address remembered from the last connection, marked *did not answer* once a search has tried it — and **Search** — what the last search did: *No reply to the broadcast on \<addresses\>*, *\<server\> answered the broadcast, but the connection failed*, *Could not send the broadcast* (with the reason: *not on Wi-Fi* when there was no network to search on), or *Searching…* while one runs. Then the device id (the first 8 characters, as in the DM's device table), the assigned Character, whether a VPN is on, and **This phone**: one line per IPv4 address, each named for what it is (*Wi-Fi*, *Mobile data*, *VPN*, *Ethernet*; otherwise the interface name), Wi-Fi first — a phone usually has several at once. The rows are redrawn when a search starts or ends. **Search for the server again** forgets the remembered server and searches from scratch. |
| Devices | On the DM tablet only: what each tablet plays, and changing it ([device_assignment.md](device_assignment.md) → The DM tablet → Devices). |
| Debug log | **Save debug log** saves a copy as `crimson-steel-debug-<date>-<time>.log` in the phone's **Downloads** folder (Android 10+: straight into Downloads, no permission; Android 5.1–9: the system "save as" picker). There is no share sheet. **View log** shows the newest 300 lines on screen. **Clear log** empties it, after a confirmation. |

## Debug log

A plain-text file in the app's private storage (`debug.log`), one line per event: `yyyy-MM-dd HH:mm:ss.SSS [tag] message`. It is capped at 512 KB; past that the oldest half is dropped. Lines are also written to logcat.

What is logged:

- `session` — app start (version, Android release, phone model), each search step and its result, the connection (server, campaign, device id, Character), forgetting the server.
- `discovery` — the phone's network interfaces and broadcast addresses, every probe sent (or the error), every reply received, and timeouts.
- `http` — every request that fails or changes status, and every POST (turn requests, inventory actions, public rolls), with the status and time taken; the device id the first time the server issues it. Repeated polling GETs with an unchanged status are not repeated in the log.
- `main` — which screen is showing (searching, no server, waiting, playing, DM), losing the server, being unassigned.
- `route` — the phone's networks when a search starts (what each is, its addresses, whether it has internet, which one takes the app's connections), each change between the Wi-Fi itself, the phone's own route and sending nothing, and Android refusing the first.
- `crash` — any uncaught exception, with its stack trace, before the app closes.

The saved file starts with a header: the version, Android release and phone model, the same Server / Last server / Search rows as Settings, the device id and Character, whether a VPN is on, the phone's network addresses (interface name, what it is, address, broadcast address), and the time it was saved. Nothing secret is logged; the device cookie only ever appears as its first 8 characters.

## API

All endpoints answer JSON for the device's Character, or `409 {"error":"unassigned"}` while it plays nobody. Implemented in `lib/routes/api.rb`.

| Endpoint | Returns / does |
|---|---|
| `POST /api/assignment` | `{ choice }`: a tablet that plays nobody picks for itself, one of the keys in `/api/hello`'s `choices` ([device_assignment.md](device_assignment.md) → Picking on the tablet). 409 once it plays someone, 422 for a choice not offered. |
| `GET /api/dm/devices`, `POST /api/dm/devices/:id` | The DM tablet's **Devices**: every tablet with what it plays, and `{ choice }` to change one ([device_assignment.md](device_assignment.md) → The DM tablet), in its Settings. |
| `GET /api/hello` | Server identity, campaign name, the device's short id, the assigned Character (or `null`), `choices` (what a tablet that plays nobody may pick: `[{ key, label, taken }]`, else `null`), and `hotspot`, `hotspot_password`, `hotspot_bssid`: the server's hotspot by name and what rejoins it, when the request came in over it ([hotspot.md](hotspot.md)), else `null`; and `levels_owed`, the levels the Character is below the DM's (0 for a DM device or a Shared tablet), which opens Level up; and `rebuild`, true while the DM's rebuild waits on the character's New Character steps ([rebuild_characters.md](rebuild_characters.md)). |
| `GET /api/sheet` | The character sheet with server-computed Rolls, the math behind each number (`math`, `check_math`, `save_math`), and `levels_to_take`: the levels the Character is below the DM's ([level_up.md](level_up.md)). |
| `POST /api/level_up` | Body `{ "answers": [...] }`, the answers for every level owed in one list: where they lead — `owed`, `answers` (those that stand), `summary`, `question` (`{ title, kind, count, options, attributes }`, or `null` once the levels can be taken), `error` and `sheet` (the Character as the answers leave it). With `"commit": true` it takes every level owed. `403` with none owed ([level_up.md](level_up.md)). |
| `GET /api/inventory` | Equipped, carried and Sell Pile rows, as the web inventory stub shows them. |
| `GET /api/initiative` | Combat state, turn order (no vitals), the player's pool / Main Actions / Mana, and on their turn the options and this turn's requests. |
| `POST /api/turn/requests` | Body `{ "key": "<option key>", "dice": <n>, "target_id": <Combatant id> }` (`dice` and `target_id` when the option asks for them). Records a request for the DM. An option's `not_targets` lists the Combatants its target picker leaves out. |
| `POST /api/turn/requests/:id/delete` | Withdraws one of this turn's requests. |
| `GET /api/history` | What has happened: the committed actions with their outcome and shared Rolls ([action_flow.md](action_flow.md) → History). |
| `GET /api/prompts`, `POST /api/prompts/:flow_id/:task_id` | Attack steps waiting on this player, and answering one ([action_flow.md](action_flow.md)). |
| `GET /api/notes` | Chronicle entries visible to the Character (public text only), with chapter names. |
| `GET /api/scene` | Current chapter, in-game time, and the active Chronicle entries visible to the Character. |
| `POST /encounter/player_requests/:id/apply` | DM only: apply an approved Move or Retarget. |
| `POST /encounter/player_requests/:id/dismiss` | DM only: dismiss a request from the turn panel. |

## Not yet decided

- Images for notes and scene entries.
- Rerolls and Nudges.
- What the player sees after the DM resolves a request (for example the result).
