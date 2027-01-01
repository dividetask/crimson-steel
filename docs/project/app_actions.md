# App: Actions

What a Character can do from the tablet, what each action costs, and how it is sent. How the actions look on the screen is in [action_panel.md](../tablet_design/action_panel.md); how an action runs once it is asked for is in [action_flow.md](action_flow.md).

## Sending an action

Nothing a player asks for waits for the DM's approval. **Attacks, Spells, Items, Abilities, Break Free and Combat Maneuvers** start at once and run step by step on the server — the target chooses a defense (or rolls a save) on their own tablet, allies and Luck holders are asked, everyone rolls on their own tablet. The DM tablet approves each Roll before it is rolled (fudge and Circumstance) and approves a hit's damage; nothing else. See [action_flow.md](action_flow.md). **Move**, **Retarget** and ending an active Spell roll nothing, so they apply at once (`POST /api/turn/requests`); a Refill stays with the DM.

Requests belong to the turn they were made in. Once the turn moves on they disappear. They are kept in memory, so restarting the server clears them.

The server rejects a request when it isn't the player's turn, the option is unknown or unaffordable, or the dice count isn't one of the choices. The app also greys out options that this turn's pending requests have already used up: Combat Pool, Mana, and the two Main Actions.

**End Turn** asks *End your turn?* (**End turn** / **Cancel**) and ends the turn at once: no request, no DM approval ([action_flow.md](action_flow.md) → End Turn needs no approval).

**Draw** spends its die at once, with no request either. Until then the weapon's card reads *Speed 2 + 1 to draw + 1 per die* and its dice picker shows the draw as one more **S** die; once drawn it reads *Speed 2 + 1 per die — Arrow ready*, the Draw option is gone, and the bottom bar's status lists *Arrow ready* under Conditions.

## The options

The options come from the same server code that builds the DM's turn menu (`api_turn_options` in `lib/routes/api.rb` reuses the Attack, Cast, Item and Special builders), so they match what the DM can pick. Out of combat the same options are offered without Move, and Main Actions are not counted ([social_encounter.md](../tablet_design/social_encounter.md)).

| Option | Action type | Dice | Combat Pool cost | Mana |
|---|---|---|---|---|
| Attack: `<weapon>` (one per equipped weapon, natural attack, and Unarmed) | Main | {{Main Action Minimum}} (Main Action Minimum) up to the weapon's Martial Dice Cap | weapon Speed + dice, + the Draw Cost for a ranged weapon whose ammunition is not in hand | — |
| Break Free (`<Condition>`): held, frozen or pinned. Listed first; under frozen or pinned every other option but End Turn is closed (*pinned: break free first*, or *frozen: …*). A tile under **Abilities**. The player rolls its Athletics or Acrobatics check, whichever is better, on the tablet once the DM approves the Roll | Main | {{Main Action Minimum}} (Main Action Minimum) up to the Athletics Dice Cap | dice | — |
| Bull Rush, Steal, Disarm ([combat_maneuvers_design.md](../common/combat_maneuvers/combat_maneuvers_design.md)): at a creature within {{Maneuver Reach}} ft on the Map (refused farther off; with no Map the DM judges). The player then answers how far they charged (Bull Rush) or which held item (Steal, Disarm; asked only when there are several); the target picks its Athletics defense dice, or No defense, on its own tablet. On a success the target's token is pushed directly away, or the item falls onto the Map's ground pile (Steal, Disarm). On a Steal's Critical with a free hand, the attacker's tablet asks *Catch it* or *Let it fall* | Main | {{Main Action Minimum}} up to the Athletics (Steal: Larceny) Dice Cap; the defense {{Reaction Action Minimum}} up to the target's Athletics Dice Cap | dice, each side | — |
| Move (closed, *you cannot move*, while held, frozen or pinned; *you took a Five-Foot Step this turn*) | Main | — | Move Cost ({{Move Cost}}) | — |
| Five-Foot Step: one square, taken at once. Closed once taken (*already taken this turn*), after a Move (*you moved this turn*), and while held, frozen or pinned | Free, own turn only | — | — | — |
| Draw `<piece>` (one per piece of ammunition or thrown weapon not in hand) | Free, own turn only | — | Draw Cost ({{Draw Cost}}) | — |
| Cast: `<spell>` (known spells, cast with the Class's Skill, and spells from an equipped Wand (for a charge) or Ring, a spell that restores Mana once more for each Wand it can recharge, cast with the Skill the Character is best at — the spell's own or Evocation) | the spell's activation | rolled spells: Action Minimum (Main {{Main Action Minimum}} / Bonus {{Bonus Action Minimum}} / Reaction {{Reaction Action Minimum}}) up to the casting skill's Dice Cap | dice (no-roll spells: the Action Minimum) | Mana Cost Per Tier |
| Cast: `<Spell>` cast as a Reaction (Glamour, Grasp, Timely Inspiration) | Reaction: on anyone's turn, while the Character can react | as Cast | as Cast | Mana Cost Per Tier |
| Use: `<potion or scroll>` (cast with the Skill the Character is best at — the spell's own or Evocation; no **Which skill?**) | Main | as Cast, up to that Skill's Dice Cap | as Cast | — |
| `<Ability>` with a free / bonus / main activation (e.g. Rage, Magical Performance) | its activation | channeled Abilities: the Action Minimum up to the pool | Action Minimum (Free {{Free Action Minimum}}, Bonus {{Bonus Action Minimum}}, Main {{Main Action Minimum}}) | the Ability's `mana_cost` |
| `<Spell> (channel)` — a strike (one per active Spell that strikes, e.g. a Spiritual Weapon; on its Spell's tile under **Abilities**; `spell` names its Spell) | Free while the Spell has a free attack left this turn that is not asked for already, otherwise Main; own turn only | {{Main Action Minimum}} (Main Action Minimum) up to the casting skill's Dice Cap | dice, less the free attack's dice | — |
| Retarget: `<Spell>` (one per active Spell that redirects and is aimed at someone, e.g. a Spiritual Weapon or a shield beside an ally; never one of range Self). Asks for the new target: not the creature it is aimed at now, nor — for a weapon — the Character. A tile under **Abilities** | Main | — | Retarget Cost ({{Retarget Cost}}) | — |
| `<Spell> (conc)` for each active persistent Spell (asks the DM to end it); `End: <Spell>` for a Spell that strikes (Spiritual Weapon), whose attack is its *(channel)*. Own turn only | Free — ending a Spell takes no action | — | — | — |
| `<Spell> (aim again)` (one per cast of a cone the Character holds, e.g. Surface Thoughts; beside the Spell's own Cast option) | Main | as the Spell | as the Spell | 0 |
| `<Spell> (channel)` (one per cast the Character holds and channels each turn, whatever it was cast from — a Spell, a Potion, a Scroll: Mage Hand, Lesser Phantasm, Heal; beside the Spell's own Cast option) | Main | as the Spell's channel | as the Spell's channel | 0 |
| Cast: `<Spell>` whose casting time holds the caster (begins the Long Cast) | Main | — | 0 | the Tier's Mana Cost |
| Finish: `<Spell>` (a Long Cast whose time is up; own turn only) | as the Spell | as the Spell | as the Spell | 0 |
| Maintain: `<Spell>` (one per Long Cast not yet maintained this turn; own turn only). Applied at once. Closed (*needs both Main Actions*) once a Main Action is spent, or under a Condition that leaves fewer than {{Main Actions Per Turn}}. A tile under **Abilities** | Main: both of the turn | — | — | — |
| Stop casting: `<Spell>` (one per Long Cast the Character is in the middle of; own turn only) | Free | — | — | — |
| Stop casting (a `casting` Condition the DM laid by hand, with no Long Cast behind it; own turn only) | Free | — | — | — |
| End Turn (the bottom bar's button) | Free | — | — | — |

## Casting

A spell whose casting time is longer than the turn is a Long Cast ([encounter_design.md](../common/encounter/encounter_design.md) → *Long Cast*). Its card says so — *takes 3d10 minutes: no actions or reactions while casting, then you finish it* — and asks for neither dice nor a target: the cast is only begun, its Mana paid and its casting time rolled when the DM commits it (*Thora Stoneveil begins casting Whisper to Spirits: 17 minutes (3d10: 4 + 6 + 7).*). While the Character is casting, every option but **Maintain**, **Stop casting** and End Turn is closed (*casting Whisper to Spirits*), and no Reaction is offered to them. On each of their turns after the one the cast was begun in, **Maintain** keeps it up (*Long Cast → Maintaining*): it needs no approval, takes both Main Actions and is then gone from the list. Until then End Turn's card reads *Whisper to Spirits is not maintained: it ends with your turn.*, and ending the turn so ends the cast. **Stop casting** shows how the time came out (*Casting Whisper to Spirits: 17 minutes (3d10: 4 + 6 + 7), until 10:17*) and stops the cast at once: it needs no approval, and gives no Mana back. Once the time is up its card reads *Whisper to Spirits: ready to finish*, and the spell's own option comes back as **Finish: `<Spell>`** — the cast itself, with its dice and its target, for no Mana — the one thing open beside Maintain, Stop casting and End Turn. Out of Combat the DM finishes it. A Potion or a Scroll is always a Main Action, whatever its spell's own action. A Scroll of a spell with a longer casting time begins the cast in the same way — its card reads *takes 3d10 minutes* — and is used up as the cast begins; the cast is then finished like any other. A Potion never takes longer than its Main Action.

A spell cast as a Reaction ([encounter_design.md](../common/encounter/encounter_design.md) → *A Reaction Spell* — Glamour, Grasp, Timely Inspiration) reads **Reaction** on its card and takes no Main Action. It is offered on the other creatures' turns too, for as long as the Character can react: the section then reads **Reactions**, or **Free actions and reactions**. Asked for on someone else's turn, it runs on the DM's page in the Character's own Reaction builder ([turn_action_stub.md](../common/ui/turn_action_stub.md) → *Reaction*). Healing Word is not asked for: the DM offers it as the hit it answers is resolved.

While a Condition holds the Character to no aggressive actions ([encounter_design.md](../common/encounter/encounter_design.md) → *No aggressive actions* — lulled), its attacks, a conjured weapon's strike and its aggressive spells and items are closed: *lulled: no aggressive actions*.

A cone its caster aims ([encounter_design.md](../common/encounter/encounter_design.md) → *An aimed cone* — Surface Thoughts) asks for its dice and no target (`target: area`): the DM aims it on the Map, or names the creatures it catches. A Bard's spell offers **Which skill?** with one button per trained Perform Skill and its bonus, the one the Bard is best at first; the dice stop at that Skill's Dice Cap ([encounter_design.md](../common/encounter/encounter_design.md) → *A Bard's casting Skill*). No other spell asks. A spell of the Character's Class is cast with the Class's Skill ([creatures_design.md](../common/creatures/creatures_design.md) → *Casting Skill*); a Potion, a Scroll, and a Wand's or a Ring's spell with the Skill the Character is best at.

**Held casts.** Casting a spell always casts it: Heal heals every time. Each cast the Character holds and keeps up by hand ([encounter_design.md](../common/encounter/encounter_design.md) → *Channel a held Spell*) adds an option of its own (key `cast:channel:<id>`), listed with the spells and named for what it is: `Trivial Surface Thoughts (aim again)`, `Mage Hand (channel)`, `Heal Petty Wounds (channel: Olga)` when it acts on someone other than the Character, `Mage Hand (channel 1)` / `(channel 2)` when two casts of one spell are held. Its card describes what the channel does, as the spell words it. It is a Main Action for no Mana, rolled with the Skill the cast was made with, and keeps that cast going for the turn; a turn that ends without it ends that cast and leaves the others. A channel that acts on the creatures its cast acted on asks for no target (`target: self` for the Character alone, otherwise `target: held`, which the app reads as nothing to pick), and neither does upkeep (`target: self`); a cone is aimed as at the cast (`target: area`), and a dart is aimed anew (`target: creature`). The outcome lines are *Lysander channels Mage Hand.* and *Thora Stoneveil aims Trivial Surface Thoughts again.* A potion drunk is held the same way: after a Potion of Heal the drinker's list reads `Heal Petty Wounds (channel)`, and channeling it reduces their bleeding.

A spell aimed at nobody — one that only rolls its Roll Tables, as Hearsay draws its spirits — asks for its dice and no target (`target: none`). What the tables drew goes to the DM alone ([encounter_design.md](../common/encounter/encounter_design.md) → *Roll Tables of a Spell*): the tablet's outcome line names how many came and nothing else — *Thora Stoneveil cast Whisper to Spirits: 3 spirits.*

A Spell aimed at a creature or a point (Silence) is listed twice: as itself, at a creature, and as *Silence (at a point)* (`target` `point`), which the DM places on the map: no save, and nothing rolled.

## Active Spells

Everything an active Spell offers — a conjured weapon's strike, **Retarget**, its channel, **Maintain**, **Stop casting** and its *End* / *(conc)* — sits behind one tile under the Spell's name and icon, with *Active* under it. The tile opens onto those actions as cards (`tile_spell` on each option).

- **The strike** is named like a channeled Spell — *Standard Spiritual Weapon (channel)* — and asks for a target, then dice.
- The tile says what the strike costs now: *Free attack* while one is left this turn (*2 left* when there are more), *Main Action* after. A free attack asked for and not resolved yet counts as used, so the next strike is offered as the Main Action it will be.
- A weapon already aimed strikes its own target: it is the only one offered, and it is picked for the player (`not_targets` on the option).

## Rituals

A **Rituals** tile beside the Spell tiles opens the Ritual books' Spells (and a Cleric's Sacred Rites) as Spell-group tiles. A tap on one lists its versions with Tier, time, gold and Mana, each with **Draw** (greyed above the Character's Tier). Draw asks to confirm; the gold (from the Character, then the Party) and the Spell's Mana are paid at once and not refunded, as a Long Cast pays its Mana when begun (`POST /api/downtime/ritual`).

## Consumables

How they look: [action_panel.md](../tablet_design/action_panel.md) → Consumables. A Potion's or Oil's magic toxicity is shown as what will land on its target: the item's own plus its Spell's. A Potion's or Scroll's pop-up also shows its Spell's description as that Tier reads it, with what its channel does (Heal: the bleeding).

**In combat** a Potion or a Scroll is a tile under **Items** that opens onto its **Use** card, and a thrown item is **Attack: Alchemist's fire** among the ranged attacks under **Mundane**.

**Out of combat** a tap on the tile shows the item's description and its buttons:

| Button | Item | Target |
|---|---|---|
| **Quaff** | Potion | The drinker only. |
| **Read** | Scroll | Anyone. |
| **Throw** / **Apply** | Oil | A creature, then a confirmation. |
| **Throw** | A thrown item (`thrown` in the equipment config: Alchemist's fire, fire damage; Acid jar, acid) | Another creature or **An object**, never the thrower. |
| **Use** | Anything else | Whom, then a confirmation. |
| **Give** | Any | Anyone else in the encounter, a player's Character or an NPC. Several ask how many: under 20, a box per amount, five to a row; 20 or more, a number field. Given at once (`POST /api/downtime/give`). |

- **A use that rolls** asks **How many dice?** (the affordable counts, as in combat) and then runs as an Item action does in combat. One that rolls nothing is used at once (`POST /api/downtime/use_item`).
- A healing potion rolls only for a drinker who is bleeding: the drinker's best Skill reduces the bleeding.
- Each use costs the Main Action minimum of Combat Pool dice.
- A Spell held from an Item is channeled under the Item's name (*Potion of Petty Healing*), not the Spell's.

**A throw** is a thrown weapon's attack: Martial, **How many dice?** from the Main Action minimum to the Dice Cap, paid from the Combat Pool with the Draw Cost as any thrown weapon's (`throw_dice` on the item).

- **At a creature** it runs as an Attack, which the target may Dodge; the commit uses one item up.
- **At an object** the roll window opens waiting for the DM's Approve (fudge and Circumstance, as for any public roll), then the player rolls. The dice and one item are spent, and the Recent Action reads the damage as against a flat-footed creature — *Alchemist's fire at an object: 7 fire damage* (base damage + Martial Competency + Successes, +1 for fire), or *miss*. Nothing is applied.
- The DM tablet acting for a creature rolls it at once.

## Items

What the Sheet's item card offers ([sheet.md](../tablet_design/sheet.md) → Item card), through the web sheet's routes ([equipment_inventory_stub.md](../common/ui/equipment_inventory_stub.md)):

| Group | Actions |
|---|---|
| Equipped | **Unequip** (`/inventory/unequip`) |
| Carried | **Equip** for equippable items (`/inventory/equip`); **Discard** to the Sell Pile (`/inventory/discard`), always confirmed, asking how many when the stack has more than one. A Tattoo has no Discard. |
| Sell Pile | **Claim**, asking how many (`/inventory/claim`); **Equip** to claim one and equip it (`/inventory/claim_equip`) |

The server refuses to discard a Tattoo, and the web sheet's Discard asks for confirmation too. The Sell Pile's **Delete** stays DM-only, as on the web. What an item does by the rules comes from the server (`mechanics`, `lib/item_mechanics.rb`); a magic item is one `ItemMechanics.magic?` says is.

### Equip rules

[troubleshooting_issues.md](troubleshooting_issues.md) → T-07; the web sheet the same. A two-handed weapon is equipped alone; at most two other weapons, one-handed or ranged; one body Armor, one Shield, two rings, and one Item in every other worn Slot (one Tattoo per Tattoo Slot); the `bag` Slot holds any number. Natural weapons are not counted. An **Equip** that breaks a rule asks first: *Unequip and equip* when everything in the way must go, or one **Unequip \<item\>** button per item when any one is enough (a third weapon, a third ring). The server checks again (`EquipRules`, `lib/equipment/equip_rules.rb`): each inventory row carries `equip_block` (`message`, `unequip` indexes, `choose`), the routes take the agreed `unequip` indexes, and a refused Equip answers 409 when the request asked for `reply=json` (the tablet), or goes back to the sheet unchanged.
