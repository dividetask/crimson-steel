# Player-Driven Actions

How an action — an **Attack**, a **Spell**, an **Item** (Potion / Scroll), a **Special Ability** or a **Break Free** — runs between the DM's web controls and the players' phones ([android_app.md](android_app.md)). The DM's own Action Builder is the one set of controls ([turn_action_stub.md](../common/ui/turn_action_stub.md) → Attack, Cast, Item, Special, Break Free); every player with a part in the action answers on their phone, and their answers show up in the builder.

**Move** and **Retarget** (an active Spell's — below) stay plain requests: the DM's **Approve** applies each (it spends its Combat Pool cost). **End Turn** and **Draw** are the player's own call: each happens at once, with no approval (below). An active Spell's **strike** (Spiritual Weapon) is an Attack like any other (below); its `End: <Spell>` request (`<Spell> (conc)` for a Spell that does not strike: refill or end it) is resolved by the DM by hand, and takes no Main Action unless it is a Refill.

## Two ways in

- **A player asks.** The player picks the action on the phone (Initiative screen): Attack — target, weapon and dice; Spell / Item — the Spell (a held cast's channel is listed with them: *Mage Hand (channel)*, and so is a conjured weapon's strike: *Standard Spiritual Weapon (channel)*) or the Potion / Scroll, its dice, and its target (a creature, themselves included, themselves, an object, or an area); Ability — the Ability and, when channeled, its dice; Break Free (of held, frozen or pinned) — its dice. It appears in the DM's **Player actions** panel with **Approve** and **Cancel**. When the DM approves, the matching builder opens on the turn panel with the player's choices already made — exactly as if the DM had pressed the action. From there it runs like any other action in the builder.
- **The DM starts it** in the builder, as usual. Nothing appears in the Player actions panel.

Either way, everything below happens in the builder — the one on the DM's Encounter page, or, for an action approved on the DM tablet, the same builder run by the server with no page open (*On the server*, below).

## Rules

- **The builder is in charge.** The steps run in the builder's order.
- **A player's choice goes to their phone.** When the builder reaches a step that is another player's choice, that player is asked on their phone:
  - the target's **Defense** (No defense, Dodge, Block, Parry, Ring of Parry, Better Lucky Than Good — each with its dice);
  - an ally's **Shield** (Shield of Faith or similar): whether to interpose it, and with how many dice;
  - each **Luck** source's **Bardic Inspiration** (and Unsettling Words).

  The builder shows *Waiting on \<player\>'s phone, or choose for them here.* The player's answer is picked in the builder by itself. If the DM picks first, the builder moves on and the prompt leaves the phone. The DM can still **Change** any step.
- **Who is asked:** a player Character with a phone — one the DM assigned to a device on the Status page. Enemies, NPCs, players without the app and the DM's own Luck are decided by the DM in the builder, as before. The actor's own steps (target, weapon, Spell, dice) are made in the builder (or came from the player's request).
- **A Saving Throw is not asked**: it always spends the full Dice Cap, so the builder applies it by itself, and the target just rolls it.
- **Rolls.** Once the dice are up:
  - A Roll that belongs to a player with a phone is theirs to roll on the phone. Its row in the builder is locked (Roll All leaves it alone) and shows where it stands, with **Roll for \<player\>** (the DM rolls it instead).
  - **Every Roll has its own button** beside it: **Roll**, then **Roll again** once it has dice — the DM's own Rolls, and a player's (the DM's throw then replaces the player's). The DM may roll again as often as they like.
  - **The DM approves a player's Roll before it is made, never after.** Once every player Roll in play has dice (rolled on the phone, or by the DM's *Roll for*), the builder rolls any Rolls of its own that are left and presses Confirm by itself: everyone sees the dice, and the action moves on. A builder with only the DM's own Rolls still waits for Confirm, and until then only the DM sees them.
  - **Roll All** rolls only the unclaimed Rolls: enemies, NPCs, and players without a phone.
  - **Confirm** shares every Roll with the players: the unclaimed ones the DM rolled, and every claimed Roll with dice.
  - **Luck rerolls show.** The dice Luck rerolled are struck out, with their new values under them; when Luck found no die to reroll, the row says so and why (*No dice rerolled (none below the TN)* for a helping reroll, *(no Successes)* for a hindering one).
  - **A Condition's reroll shows the same way.** An attack against a concealed target, or by a blind attacker, rerolls by itself ([encounter_design.md](../common/encounter/encounter_design.md) → *Rerolls from Conditions*): the Roll's Reroll column reads `−all` (every Success) or `−Aces`, named for the Condition on hover; *No dice rerolled (no Aces)* when there was nothing to reroll.
  - Until then, a Roll the players may not see looks exactly like one nobody has rolled. The players are never told whether the DM rolled more than once.
  - If the DM changes a step that changes a Roll's dice or TN, that Roll is rolled again.
- **When the DM confirms, every phone in combat sees it**: the action as a title (*Garroth Vask Attacks Wolf with Great Sword*) and every Roll thrown on its dice table as if just rolled — first as rolled, then the Luck rerolls thrown again and any nudged die hopping to its new value (below). Each phone throws each Roll once.
- **A weapon's +X extra dice** (the `enchant` Roll, e.g. Flaming dice) are the attacker's dice too and are thrown **with the attack**: one **Roll** button throws both, in the builder and on the phone. They stay a Roll of their own, listed right under the attack and marked **✦**.
- **Nothing is spent until the DM commits** from the usual damage screen. The commit closes the action, and **every phone says what happened** (*Garroth Vask hit Wolf with Great Sword for 7 slashing damage (Vicious 3).*) — and names each creature the action took out (Dying, Dead, or unable to act): *Wolf collapses from their wounds.*, or *Wolf is killed.* — once, from any tab; the Initiative screen lists it under *Just happened* for a couple of minutes. The player who took the action has their action menu closed.
- **Damage cards.** Whenever damage is done — a hit, a Spell, Burning or a lingering Area at the start of a turn, a fall — every phone in combat shows a card over the middle of the screen: *Garroth Vask did 7 slashing damage to Wolf*, with the Afflictions the same hit laid under it (*Bleed 9*). The amount is what the target took, after every reduction; the math stays with the DM. A card stays until tapped or until a minute after the damage. Several stack, newest on top (four at most). Damage only: a miss or a hit for 0 makes no card, and keeps its toast; a hit's toast is left out, since its card says it.
- **What a player may ask for.** Every player may send requests at any time, limited by two things:
  - **Whose turn it is.** On their own turn, once the DM has started it (*Start Turn*), anything; before that, nothing — End Turn included. On anyone else's turn, only **Free actions** (e.g. Rage) — never End Turn, a Draw or a conjured weapon's free attack — and, while the Character can react, the **spells cast as a Reaction** (Glamour, Grasp — [encounter_design.md](../common/encounter/encounter_design.md) → *A Reaction Spell*). Every other Reaction is not requested: it is offered as a prompt, in response to someone else's action.
  - **A die roll waiting on them.** While one of their Rolls is waiting to be rolled (or the DM rolled it and has not confirmed — they may still roll over it), their actions are hidden on the phone and the server refuses new requests, until it is rolled.
- **Saves before a turn.** The Affliction saves a player's Character owes are rolled before their turn starts ([encounter_design.md](../common/encounter/encounter_design.md) → *Saves at the start of a turn*). They come to the phone as one card, *Your saves*, a line per save, and read *Waiting for the DM* until the DM has approved each — with a fudge and the Roll's Circumstance, as for any Roll (*Fudging*). One **Roll** then throws them all. The dice are thrown on every phone at once, with no Confirm: the DM approved the Roll beforehand. **Automate saves** on the phone, or the DM's **Roll for \<name\>**, rolls them without dice instead: nobody sees dice, and the player reads what each save will do. Nothing lands until the DM starts the turn; the DM may change the numbers until then. A Non-Player Character's saves are the DM's, rolled without dice and never shown to the players.
- **End Turn needs no approval.** The phone asks *End your turn?* (**End turn** / **Cancel**) and the turn moves on at once, exactly as the DM's own End Turn. It is refused while an action of that player's is still under way (asked for, or open in a builder): the DM finishes or cancels it first. The DM's Encounter page follows by itself — it loads again for the new turn; while the DM is typing somewhere outside a builder, a bar (*The turn moved on to \<name\>* — **Show it**) offers it instead, and the page loads once the DM leaves the field. While a DM tablet is on, nobody types on the page: it always loads at once.
- **Draw needs no approval.** Drawing ammunition, or a thrown weapon, in advance ([encounter_design.md](../common/encounter/encounter_design.md) → Draw) spends its Combat Pool cost at once, on the player's own turn only. Left undrawn, the attack draws it: the cost shows as part of the weapon's Speed.
- **Maintain and Stop casting need no approval.** A player in the middle of a Long Cast ([encounter_design.md](../common/encounter/encounter_design.md) → *Long Cast*) keeps it up on their own turn with **Maintain**, which takes both Main Actions at once, or stops it; a cast that is neither maintained nor finished ends with the turn. These are the only things their turn offers besides End Turn — and, once the casting time is up, **Finish**, which is a cast like any other and runs as one (the DM confirms it). The DM maintains a cast from its caster's turn panel (**Maintain**), and stops anyone's cast at any time: the turn panel's **Stop casting**, the `×` on the Combat Tracker's *Casting* badge, or the line on the DM page. A `casting` Condition the DM laid by hand closes the turn in the same way, and the player's **Stop casting** takes it off.
- **An active Spell's strike is an Attack.** A Spell that strikes while it lasts (Spiritual Weapon — [turn_action_stub.md](../common/ui/turn_action_stub.md) → *Active Spells*) is activated like a channeled Spell (author, 2026-12-17): offered on the tablets on its Spell's tile as *\<Spell\> (channel)*, with a target and its dice — the same dice its builder offers — and listed the same way in the DM page's Cast builder, where picking it opens the Spell's own strike builder (*Active Spells* → **Attack**). While the Spell has a free attack left this turn ([encounter_design.md](../common/encounter/encounter_design.md) → *Free attacks and blocks are used first*) the strike is a **Free action**: it takes no Main Action and its free dice cost no Combat Pool, though it is still asked for on the caster's own turn only. With none left it is a Main Action — and no weapon attack, so a full round attack does not carry it past the two Main Actions (*No Main Actions left*). A weapon already aimed at someone strikes only that creature — asking for anyone else is refused, with the reason. Approved, it opens in that Spell's own builder (*Active Spells* → **Attack**) with the target and dice chosen. **Refill** and **End** stay with the DM.
- **Retarget is asked for with its new target.** An active Spell that redirects ([turn_action_stub.md](../common/ui/turn_action_stub.md) → *Active Spells* → *Retarget* — a Spiritual Weapon, a Spiritual Shield set beside an ally) is offered on the phone as *Retarget: \<Spell\>* once it is aimed at someone: a weapon not aimed yet is pointed by its first strike, for nothing, and a Spell of range Self stays on its caster. The player picks whom it turns to — anyone but the creature it is aimed at now; a shield may come back to its own caster, a weapon is never turned on them. Nothing is spent until the DM presses **Approve (retarget)** — in the turn panel's *Player requests*, or the top bar on any other page. It is then applied as the DM's own Retarget is (a Main Action and the Retarget Cost), except that it is refused, with the reason in the Player actions panel, when the Combat Pool cannot pay it, the Spell has ended, or it is aimed there already. The DM's own **Retarget** still points a Spell at any Combatant, and spends what is left of a short Combat Pool.
- **A conjured shield** needs no request: its caster is asked on their phone when the creature it guards is attacked (above), and a free block's dice are marked in the prompt (*Standard Spiritual Shield (4 free)*).
- **An Ability with no builder** (Rage…) is used as soon as the DM approves it — on anyone's turn, from any page.
- **A Spell that rolls nothing, out of combat** (Spiritual Shield, Ward…) is cast as soon as the DM accepts it, as Rage is: no fudge is offered and nothing opens on the DM's page (author, 2026-12-16; `commit_plain_cast!` in `lib/routes/action_flows.rb`).
- **The DM on another page.** Requests wait, and every DM page shows them in the top bar (*Player actions* with a count, kept live): **Approve** (an Ability with no builder is used at once; anything else takes the DM to the Encounter page with its builder open) or **Cancel**; a Move can be approved there too. An action already running in a builder carries on: its phone prompts stay up and players can answer and roll. The notice lists it as *in progress*, and when the DM comes back to the Encounter page its builder reopens where it was — every step chosen, the phones' answers and dice kept (the DM's own Roll All dice are rolled again).
- **There is no time limit.**
- **A prompt stays until it is answered** or the builder moves on — however long the player takes. (A phone's answer reaches the DM's page at once over its live-updates connection.)
- A builder the DM closes by picking another action takes its prompts off the phones; an action the DM started is then dropped, and a player's request stays in the Player actions panel with **Open in … builder**. Leaving the Encounter page or reloading it does not drop anything (above).

## Reactions (Kesser's Gambit)

Kesser's Gambit (a Roll Table reaction, from Kesser's Ring or a Cleric's
Channel Divinity) may answer **any attack or spell roll, by anyone**.

- Each Combatant has **one reaction per action** made by another creature.
  Spending Luck on an action uses that reaction, so a player who used Luck
  is not offered the Gambit on that action; a player who used the Gambit has
  their Luck options greyed out on it, and the phone says why (*Your
  reaction on this action went to Kesser's Gambit.*).
- A target's **Dodge, Parry or Block** uses its reaction too
  ([encounter_design.md](../common/encounter/encounter_design.md) → *Defensive
  Actions*): it is offered neither the Gambit nor Luck nor Timely Inspiration
  on that attack. A Luck or Inspiration step left with nothing to pick but
  *No luck* is answered that way for them (`by: auto`): no phone is asked.
- A **Saving Throw** uses no reaction: it is a Free Action
  ([encounter_design.md](../common/encounter/encounter_design.md) → *Saving
  Throws*). Whoever rolls one keeps the Gambit, their Luck on the caster's
  roll and the damage reactions. Their Luck on **their own save** is greyed
  out (*You cannot react to your own Saving Throw.*).
- Both are read from where the action stands **now**. A Luck pick the
  builder took back (the DM changed an earlier step, so Luck is asked again)
  frees the reaction: the player may choose again. Luck is never refused
  for want of Combat Pool — it costs none.
- When the actor's dice come up in the builder, every other phone player
  who holds it (and has the Mana and at least the Reaction Action Minimum in
  their Combat Pool) is asked: *Kesser's Gambit? (your reaction)* — No
  reaction, or a dice count.
- Choosing a dice count gives the player a roll prompt for the Channel
  check, rolled on the phone.
- The DM's builder shows the reaction and, once rolled, **Roll the table**:
  the d10 on the Kesser Reversal Table, with Reroll and Confirm (Confirm
  spends the Combat Pool dice and Mana). The DM adjusts the outcome by hand.

## Damage reactions

After the DM's first Confirm shows the damage, before the Commit applies it, everything that can lessen it is offered — for an Attack and for a Spell's damage alike:

- **Healing Word**, to every creature on the hurt creature's side (itself included) that knows it, still has its reaction on this action (no Luck, Shield or Timely Inspiration spent on it), has the Mana, and has the Combat Pool for its dice. Several creatures may cast it on one hit: their Healing Words stack. The caster rolls it on their own device.
- **Danger Sense** and **Primal Tenacity**, to the hurt creature itself, unless it used its reaction to defend.
- **Karthak's Resolve**, to the hurt creature itself: a free action, so it is offered even after a Block or Dodge. Only when the attacker is a higher Tier, or two or more enemies are within 5 feet and no ally within 15 feet. Its +5 Morale damage resilience lands before the damage and lasts the turn.

A creature that cannot act is not asked. A player is asked on their phone; every other creature on the DM tablet ([device_assignment.md](device_assignment.md) → The DM tablet). With no DM tablet on, the damage screen still has its own Defender reactions and one Healing Word for the DM to fill in; the others' choices are not shown there yet. **The DM can always Commit**: anyone who has not answered counts as *no*, and so does a Healing Word picked but not yet rolled.

## Ending Rage

**End Rage** appears in a raging player's actions. It takes 1 minute and
goes to the DM for approval like any request. Approved, the rage's Effects
end and the Creature gains **Exhausted** for 10 minutes (100 Rounds) — the
last stage of the fatigue track (Winded → Tired → Exhausted: Strength,
Combat Pool and speed −25% / −50% / −75%, reductions rounded down; see
[conditions_effect_names.yaml](../common/conditions/conditions_effect_names.yaml)).
Already exhausted, it adds **Unconscious** (helpless, unaware; Strength,
Dexterity, Wisdom, Intelligence and Combat Pool 0). Rage cannot be used at any fatigue
stage.

## Fudging

The DM may fudge any Roll a player rolls on their phone. Nobody else ever sees it — not the players, not the builder after the fact.

- **With the request:** a dropdown next to **Approve** (on the Player actions panel and the notice on every DM page) — *No fudge*, *Success*, *Failure*, *Critical*, *Fumble* — for the requesting player's own Roll. The DM tablet asks it once, on the Roll itself (author, 2026-12-16): its Approve of an action asks no fudge (`hold` in `POST /api/dm/flows/:id/approve`), and the requester's own Roll then waits like any other, with its fudge, its Circumstance and **Approve**.
- **In the builder:** the same dropdown on every Roll that belongs to a phone (the target's Dodge, an ally's shield…), until that player has rolled.
- **The Circumstance of any Roll** (author, 2026-12-09), on the same line as the fudge (or on a line of its own for a Roll with no fudge — the DM's own): a number box that starts at what the Roll's Circumstance amounts to — its highest Circumstance Bonus and its worst Circumstance Penalty, combined. Changing it **removes every Circumstance Bonus and Penalty the Roll has** (those that crossed from the other side included) and puts one in their place: a Bonus for a positive number, a Penalty for a negative one, nothing for zero. Left alone, or put back to what it showed, the Roll keeps its own. It stays on that Roll — it does not cross to the other side — and moves the Roll's TN (overflow becoming Starting Value, as always). It can be changed until the Roll is in; the DM's page and the DM tablet show the same value, and the phone simply rolls at the new TN. A weapon's extra dice and a Damage Rider take none. A public check is approved the same way. A request is approved before its Roll exists, so its box starts empty (the tablet shows —): empty leaves the Roll alone, a number sets it. There is no Untyped Bonus.
- **Every player's Roll waits for the DM's Approve,** so the DM always gets the chance to fudge it. The requester's own Roll was approved with the request (unless the DM tablet approved it: above); any other (a Dodge, a shield, a reaction's roll) shows **Approve** beside its fudge dropdown in the builder and on the DM tablet, and the phone reads *Waiting for the DM* until then (a roll sent earlier is refused). A weapon's extra dice go with the attack. The DM's own **Roll for …** needs no approval. Public checks from a player's sheet wait the same way ([android_app.md](android_app.md) → Rolling); test rolls never do.

The phone rolls the dice as usual; then, **before any Luck reroll**, if the result is not in the chosen band, it changes the fewest dice it must, each to a random value of the kind needed, and shows those dice as rolled. The bands, by Degree of Success (Starting Value included; a 10 counts +2, a 1 −1):

| Fudge | Degree of Success |
|---|---|
| No fudge | unchanged |
| Success | 2 or more |
| Failure | −1 to 1 |
| Critical | 4 or more, with at least one 10 |
| Fumble | −2 or less |

Luck rerolls then apply as usual. If the band cannot be reached at all (e.g. a large Starting Value), the dice are left as rolled. The DM's own rolls (Roll for …, Roll All) are never fudged.

## On the phone

- **Spell / Item:** a Spell aimed at a creature asks for a **Target** too — enemies, allies, and the player themselves last (e.g. a heal); the button reads *Cast \<spell\> on \<target\>* (or *on yourself*). A self, object or area Spell says so instead of asking. An area Spell is placed on the map by the DM. **Attack:** a **Target** (enemies first), then the dice; the button reads *Attack \<target\> with \<weapon\>*.
- **Your move:** a choice waiting on the player appears at the top of the Initiative screen, on anyone's turn:
  - the action as a heading — *Garroth Vask Attacks Wolf with Great Sword* (an attack by its weapon type, not the item's full name; *You* when it is the player);
  - the question — *Choose your defense*, *Shield \<ally\>?*, *Use your luck?* with *3 Luck remaining*;
  - the choices, each group under its bold name with the same dice picker as actions. A Parry spends its weapon's Speed on top of the dice: the name reads *Parry with Rapier (Speed 2)*, the picker leads with one amber **S** die per point, and once a count is picked the cost is spelled out (*4 dice + Speed 2 = 6 Combat Pool dice*). One picker per defense: the builder's quick button for a defense is one of that defense's dice counts, not a second picker. Luck: *Help Garroth Vask's Attack*, *Hinder Garroth Vask's Attack*, *Help Wolf's Dodge*, *Hinder Wolf's Dodge* (Hinder only for a source that may hinder); then *No luck*;
  - the button with the choice (*Help Garroth Vask's Attack — reroll 2 dice*): green to help, red to hinder.
- **From any tab:** when a step is waiting, the Initiative tab shows a badge (●) and the phone says *Your move: …* once.
- **Waiting roll card.** As soon as the DM opens a player's attack or Spell in the builder, its card is up on the player's phone: their declared dice, blank, *TN ?*, and **Roll** greyed out, with a line saying what it waits on — *Goblin deciding on defence*, *Waiting on Reaction Opportunities* (an ally's Shield, Luck, Timely Inspiration), or *Waiting on the DM*. When the builder reaches the dice the card fills in; while the DM has not approved the Roll yet, **Roll** stays greyed out under *Waiting on the DM*.
- **Cannot dodge.** A defense prompt with nothing to defend with says so instead of the dice pickers — *Cannot dodge (flatfooted)* when the creature may not react, *Cannot dodge (no dice)* when every defense is out of reach — with **Confirm**, which answers *No defense*. The same on the DM tablet.
- **Roll card** — the action as a header from the player's side (*Casting Fire Dart at Wolf*; a target sees *Ash Windmere casting Fire Dart at you*), then every Roll of the action:
  - a bold label: the player's own roll by skill and bonus (*Arcana +3*), the others by name, what they roll and their bonus (*Wolf Dodging +2*, *Garroth Vask Wisdom save +1*);
  - its dice count and TN (and any Starting Value and Luck rerolls) in small print;
  - a Starting Value as small squares above the dice, as on the DM's page: one red square per automatic failure, one green per automatic success;
  - one die image per die — blank until shared;
  - under the player's own dice, the **Roll** button.

  Pressing **Roll** throws the player's dice on the **dice table** (below); when they stop, the result goes to the DM. The card stays until the DM commits the action.
- **One card per action, one Roll button.** When several Rolls of one action are the player's (their attack roll and its weapon's extra dice), they are all on that action's card, and one **Roll** button under the last of them throws them all. A weapon's extra dice are their own line, marked **✦** (*✦ Flaming dice +2*).
- **Luck on a Roll**, under its dice: *Luck rerolled 2 dice* (the small dice in the corners show which, and from what — below), or *Luck: no dice rerolled (none below the TN)* / *(no Successes)*.
- **A Condition's reroll on a Roll**: its small print adds *Full Concealment rerolls every Success* (or *Partial Concealment rerolls every Ace*), and under its dice *Full Concealment rerolled 3 dice* — *Full Concealment and Luck rerolled 4 dice* when both did — or *Blurred: no dice rerolled (no Aces)*.
- **In play** — every other action with dice on the table, for **every** player on the Initiative screen, whether or not they roll in it: the same card, read-only, until the turn ends (or a couple of minutes after the DM confirms it, whichever comes first). Each Roll shows once it is shared.
- **Closing a finished card.** Once the DM has committed an action, its *In play* card has a **✕** at its top right, and so does *Just happened*: the player puts them away without waiting. An action still under way cannot be closed. A closed card stays closed while the app runs; the History still has it.
- **History.** The **History** button on the Initiative screen (beside the *Initiative* heading; out of combat beside the vitals, or on the DM tablet beside *Group checks*) shows what has happened in place of the live screen, newest first under each Round: one card per committed action — what it did (*Garroth Vask hit Wolf with Great Sword for 7 slashing damage.*), then every Roll that was shared, with its dice as on the action cards. A Roll that was never shared stays out. Between them, by time, every public roll in the Roll Log — a tablet's or the web sheet's public check, and each player's part of a public group check — as a card of its own: *Olga: Sense Motive check — Success (3)* and its dice (a Lore check's TN is not shown). **Back** returns; a step that starts waiting on the player closes it by itself. The last 50 actions are kept while the server runs (in memory, like the actions themselves): a restart empties it.
- **A turn ending clears the table.** End Turn (the DM's, or a player's own), the DM setting whose turn it is, and End Combat take every shared Roll off every phone at once: the *In play* cards, and the dice thrown on the dice table, without a tap — so the next player sees whose turn it is. Dice still in the air stop first. An action still open in a builder stays. *Just happened* still says what the action did.
- Under an action, the dice show the roll in one row, each with its final value; a die a Luck reroll changed has a small die at its **top left** showing the value it was first thrown at, and a nudged die a small die at its **top right** with its value before the nudge (the same small dice as on the dice table). The other dice are coloured by what each counts for (soft green a Success, blue an Ace, red a 1, grey no effect) for easy reading; the roller's own dice colour is for dice thrown on the dice table. Every die that counts for something also has a **border** in that colour (below).
- **Repeat**, at the bottom of a card with dice: throws all of its dice again on the dice table — the same results (first throw, then rerolls and nudges), a fresh throw.

### Rolling on the phone

The phone throws the dice, shows them tumbling, then — when Luck applies — rerolls the chosen dice (a positive reroll the lowest non-Successes, a negative reroll the highest Successes, each die at most once; [dice_resolution_design.md](../common/dice_resolution/dice_resolution_design.md) → Reroll). A Condition's reroll (the Roll's `condition_reroll`: `successes` or `criticals`) takes its dice first — every Success, or every Ace — and Luck picks from the rest. The server re-scores the dice itself (the phone's total is not trusted), and makes a Condition's reroll the phone left out, so an app from before the rule still plays by it: the player sees the changed dice on the roll's card, not in the throw. When the DM rolls for a player, the server throws the dice the same way.

### The dice table

The dice are thrown right over the screen — no backdrop, no box; only the screen's edges stop them, and the Initiative screen stays visible underneath. Each die flies in from a side of the screen, bounces off the edges and the other dice (everyone's), spins and slows down, flickers through faces while it tumbles, and stops on its real value (about a second and a half). A second after a die stops it turns upright, so its number is easy to read. Luck rerolls are thrown again once the first throw has stopped — after a pause of about four seconds, so the first throw can be read; as soon as the dice have turned upright, a gold **↻** (or **±** for a nudge) under each die shows which will change.

Each Roll of the action has its own strip of the screen — two rolls, two halves; three rolls, three thirds — the player's own first. Its dice are thrown into that strip and bounce off its edges, so different Rolls never mix (no line is drawn). Each strip has a short label at its top left: the character's name and the Roll's TN (*Wolf (TN 9)*) — a weapon's extra dice by their name (*Garroth Vask (✦ Flaming dice)*), each of their dice carrying a white **✦** badge at its bottom left, since they share the attacker's colour; the action's title is above the first. (Only the dice table's labels are this short; the action cards keep their full labels.) Each Roll is in its roller's own dice colour, the same on every phone ([dice_colors.md](dice_colors.md)). When another Roll is shared, its dice are thrown into its part of the screen, whether or not the player's own dice are already there. A stopped die shows what it counts for twice over: a thick **border** — green for a Success, blue for an Ace, red for a 1, none for no effect — and its number in the matching dark colour (dark grey for no effect). On the dice table a die rerolled by Luck carries a small gold **↻** badge (a nudged die **±**) at its bottom right, and a much smaller die with its earlier value: at its top left before a reroll, at its top right before a nudge. **The dice stay on the screen until the player taps it, or the turn ends.**

## On the server

An action approved on the **DM tablet** runs on the server, with no Encounter page open (author, 2026-12-17): a player's request the tablet approves, and what the tablet asks for a creature it plays (approved at once). An action approved on the DM's page, or started there, runs in that page's builder as before.

- **Same steps, same order, same data.** The server builds the action's builder as the page would and makes the request's choices in it. Every step left is asked as a prompt: a player's own (a defense, an ally's shield, Luck, Timely Inspiration) on their phone; any other on the DM tablet — the step of a creature no phone plays, and a choice the request did not carry.
- **Rolls** are asked of their owners as always; fudge, Circumstance and the DM's Approve of a player's Roll are unchanged (*Fudging*). Each Roll's TN is worked out on the server, crossing Bonuses and Penalties as [check_resolution_design.md](../common/check_resolution/check_resolution_design.md) says.
- **Once every Roll is in, the Rolls are shared and the outcome shows.** There is no *Approve rolls* to press: nothing is rolled without the DM (each player's Roll waits for its own Approve). A Spell that rolls nothing shows what it will do at once, and **Approve Changes** applies it.
- **The outcome** is on the tablet under *Being resolved*: an attack's damage card (below); a Spell's or Item's Mana, Combat Pool, heals and damage, then each target's outcome; a Special's Luck; Break Free's Combat Pool and result. The numbers the DM may change are the ones the page lets them change. **Approve damage** (or **Approve**) applies it, through the same resolvers the page posts to.
- **Rend** ([talents.yaml](../common/abilities/talents.yaml)) is asked on the tablet as a step: *Second claw* or *Stop at one claw*.
- **An area Spell** has no point on the Map here: the tablet lists the creatures in the encounter and the DM ticks the ones it catches, then **Done**. Their Saves are asked next. A burst's neighbours are ticked the same way.
- **An action that cannot go on** (the resolver refused it) says why in a *Stopped* line; the DM cancels it. Nothing was spent.
- **On the DM's page** the Player actions panel lists it as *On the DM tablet*, with **Cancel**; no builder opens for it.

Not built for these actions ([open_items.md](open_items.md) → Engine): Kesser's Gambit is not offered; an area Spell draws no Zone on the Map; a pick cannot be changed once made (cancel the action and ask again).

## On the DM's Encounter page

Confirm is refused while a player's phone
roll has no dice yet — Roll All leaves those rows alone. The row flashes and
a note names who is still to roll; "Roll for …" rolls it instead.


- **Player actions** panel, above the Turn Action panel: each request from a phone — who does what to whom — with **Approve** (opens it in the builder) and **Cancel** (drops it; nothing was spent). An action cancelled while open in a builder (here or on the DM tablet) closes its pane on the DM's page, every builder starting over, so none of its answers (a target's Dodge) carry into the next action; a builder reused for a new request starts over too (author, 2026-12-16). An approved request that is not open in a builder (e.g. after a page reload) has **Open in Attack builder / Cast builder / Item builder / Ability / Break Free**. A Reaction Spell asked for on someone else's turn opens on that turn's panel, in the reactor's own Reaction builder; any other request whose player is not the one acting reads *Open the turn of \<name\> to run it.* The panel refreshes itself every few seconds.
- **In the builder:** *Waiting on \<player\>'s phone* under a step a player may answer; under each Roll that belongs to a phone, its status (*Waiting for \<player\> to roll*, *\<player\> rolled on their phone*, *You rolled for \<player\>…*, *Shared with the players*) with **Roll for \<player\>** / **Roll again**. A weapon's extra dice have no button of their own (*Rolled with the attack*).
- **Damage screen:** the damage, its Minor / Moderate / Major split, and **Threshold** — the target's weapon Threshold plus its Damage Resilience, one Severity bucket. Its reckoning follows the box: *8 weapon + 2 Damage Resilience*. Changing the Threshold re-splits the damage; the commit buckets with it (a one-shot Reaction's Resilience still adds).
- **Damage card on the DM tablet.** Once the hit is shown, the DM tablet shows the attack as a small card, and the DM approves it there with **Confirm** (the page's Commit):
  - *Olga Hits Goblin with Greataxe (13 successes)* — *Misses* and nothing more on a miss;
  - a line per damage, its total first: *30 Damage (8 Strength + 4 Bonus + 13 successes)*. A typed weapon's enchantment has a line of its own, and the weapon's line then names its type: *8 Physical Damage (4 Strength + 4 successes)*, *12 Emotional Damage (5 Bonus + 1 success + 6 Ace)* — the base is named for the attribute its formula uses; an Ace counts 2 successes, as on any Roll, and what the Damage Type adds beyond that is the *Ace* term. Armor and tier mismatch follow as *− 2 armor*;
  - under each line its split: *12 Minor, 12 Moderate, 6 Major*;
  - **Threshold** with its reckoning after it (*8 weapon + 2 Damage Resilience*; one the DM set: *set; was 10: …*), then any Bleed, Poison, Combat Pool or self damage that is not 0.

  Tapping a line's total or the Threshold changes it on the page; the split follows. A total the DM set keeps the reckoning it replaced (*set; was 30: …*).
- **Automate Turn** on a player's turn asks first (*Automate Olga's turn?*), on the page and on the DM tablet.
- **A builder that did not load** (the server did not answer in time) says so where the action is shown, with **Try again**; nothing is lost. An approved request opening its builder waits for it and tries once more by itself before saying so.

## Implementation

- `lib/server_builder.rb` and `lib/routes/server_flows.rb` — an action run on the server (*On the server*). `ServerBuilder` is the page's builder as a model: the steps, each option's effect on the Rolls, the TNs, Luck. `server_flows.rb` steps it: it mirrors the builder onto the devices with the same `sync!` the page uses (a step marked `dm` is asked on the DM tablet), takes the answers, and after the last Roll previews and commits through `resolve_attack_request`, `resolve_cast_request`, `use_special_request` and `break_free_request` — the bodies of the four resolve routes. It runs before and after every `/api` request, so a tablet or phone always reads where the action stands. `ActionFlow#runner` holds its state; `server_run?` tells the page's sync to leave the action alone.
- `lib/action_flow.rb` — the action: `declare` (a player's request) → `builder`. The builder's state mirrored onto the phones (`sync!`): choice tasks for player steps, roll tasks for every Roll (claimed when the owner has a phone), who sees which roll, Luck → rerolls, server-side scoring, and the request's choices for opening the builder.
- `POST /encounter/live/:id/rolls/:task_id/circumstance` (and the tablet's `POST /api/dm/flows/:id/rolls/:task_id/circumstance`) — the DM sets a Roll's Circumstance, `{ circumstance }` (blank: back to its own). `ActionBuilder._previewTns` works out what each Roll's Circumstance amounts to and `liveSync.js` reports it with the Roll (`circumstance`); the builder view answers each Roll's `circumstance` (what the box shows) and `circumstance_set` (the DM's value, or null), which `liveSync.js` keeps on the builder (`root._lrCirc`) and `propagation.js` puts in place of the Roll's Circumstance entries after crossing (`setCircumstance`). The release and approve routes take `circumstance` too; a public check's is `CheckRequests#approve` with `DiceResolution.circumstance_of` / `with_circumstance`, and its status answers the `bonus_penalty_list` to roll with. An app from before v0.156 sends `modifier` (an amount to add) and reads `modifier` (how far the DM moved it): both are still answered.
- `POST /encounter/live/:id/rolls/:task_id/release` (and the tablet's `POST /api/dm/flows/:id/rolls/:task_id/release`) — Approve a player's Roll with its fudge; until then its prompt carries `roll.locked`.
- `POST /encounter/live/:id/rolls/:task_id/fudge` — the builder's fudge dropdown; the request's goes with `POST /encounter/flows/:id/tasks/:task_id/approve` (`fudge`). The phone gets it as its roll prompt's `roll.fudge` (only on its own Roll) and lands the dice in `DiceRules.fudge`.
- `GET /encounter/live/open` — the actions running in a builder, which the Encounter page reopens on load (replaying `GET /encounter/flows/:id/prefill`, which then holds every choice the builder had made). `POST /encounter/live/left` — sent as the page closes. `GET /dm/notices` and `views/_dm_notices.erb` / `public/js/ui/dmNotices.js` — the notice on every DM page, which also holds the page's live-updates connection.
- `GET /api/initiative` → `shared`: the actions whose Rolls the DM shared in the last two minutes and since the last turn ended, from the viewer's side, with every Roll's first dice, rerolls and final dice. `table_clears` (also on `GET /api/prompts`) counts the turns ended (`ActionFlows#clear_table!`): when it moves on, the phone takes its thrown dice off the screen. `POST /encounter/live/reset` — the Encounter page loaded: no builder is open, so the last page's prompts are dropped.
- `public/js/ui/liveSync.js` — every builder on screen sends its state whenever it changes (`POST /encounter/live/sync`, which creates the action for a builder the DM opened), and fetches the phones' answers and Rolls when the server says something changed (`GET /encounter/live/:id`; [live_updates.md](live_updates.md)), picks a phone's answer, shows the phone Rolls' rows, and shares the Rolls on Confirm (`POST /encounter/live/:id/share`). `POST /encounter/live/:id/rolls/:task_id/roll` — the DM's Roll for / Roll again (it throws the Roll's companions too: `ActionFlow::COMPANION`). `GET /encounter/live/turn` — whose turn it is, checked on every change so the page follows a turn a player ended. `public/js/ui/builderLoad.js` — a builder pane's load, and its **Try again**.
- `public/js/ui/flowsPanel.js` and `views/_action_flows.erb` — the Player actions panel; opens the builder for an approved request and replays the player's choices (`GET /encounter/flows/:id/prefill`). A strike's prefill names its Spell (`strike_spell`), and the panel opens that Spell's builder; `liveSync.js` sends the same name for a strike the DM starts, so a reload reopens it in its own pane.
- `GET /api/history` → `actions`: the committed actions (`ActionFlows#history`), each with its outcome, Round, and shared Rolls from the viewer's side.
- Player prompts: `GET /api/prompts`, `POST /api/prompts/:flow_id/:task_id`. `POST /api/turn/requests` with an `attack:`, `strike:` (an active Spell's strike), `cast:`, `item:` or `special:` key, or `break_free` (and a `target_id` when one is needed) starts a request; `GET /api/initiative` carries `targets`, `prompts` and the player's `flows`.
- `/encounter/resolve_attack`, `/encounter/resolve_cast`, `/encounter/use_special` and `/encounter/break_free` close the action when their payload carries `flow_id` and commits. `POST /encounter/player_requests/:id/apply` applies an approved Move or Retarget: a `retarget:<Spell>` request carries its `spell_name` and `target_id`, and both it and the DM's own `POST /encounter/retarget_active_spell` run through `retarget_active_spell!` (`lib/routes/encounter_attack_ui.rb`; `retarget_refusal` is what a player may not ask). `POST /api/turn/requests` with the `end_turn` key ends the turn at once.
- Saves before a turn: `lib/routes/encounter_turn_saves.rb`. A player's are roll prompts (`turn_save_prompts`, in `GET /api/prompts` and `/api/initiative`; `flow_id` `saves~<combatant>~<round>`, `roll.locked` until approved), answered with `POST /api/prompts/:flow_id/:task_id`, which scores the dice, keeps the outcome on the Combatant (`Encounter::State#turn_saves`) and puts the Roll in every phone's `shared` and `actions` until the turn ends (`TurnSaveFeed`, in memory). `POST /api/turn/saves/automate` rolls them on the server.
- Actions in progress are kept in memory; restarting the server drops them (nothing has been spent).
