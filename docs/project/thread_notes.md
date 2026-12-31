# Notes for Other Threads

Where the work on `claude/nice-tesla-ln9n7a` stands on 2026-12-04, written when the author split it into several threads. Each section is for the thread that takes that part over. Dates are the author's (US Pacific).

Backlog: [open_items.md](open_items.md). Issues from play, numbered `T-NN`: [troubleshooting_issues.md](troubleshooting_issues.md). Spells: [spell_review/pc_spells_review.md](spell_review/pc_spells_review.md) (PC spells against the engine), [spell_rework_handoff.md](spell_rework_handoff.md), [spell_rework_context.md](spell_rework_context.md), [spell_rework_other_threads.md](spell_rework_other_threads.md). Level up: [level_up.md](level_up.md). Data to migrate: [production_data_todo.md](production_data_todo.md).

## 1. Working here

- **Rules:** [/CLAUDE.md](../../CLAUDE.md). `main` is the author's; every thread works on its own `claude/` branch.
- **Server tests:** `bundle exec rspec` runs about 2280 examples and all pass, so any failure is new. The three that always failed were deleted on the author's word (2026-12-07): the two Darkvision potion tests of `spec/dm_out_of_combat_spec.rb`, and `spec/store_recipient_and_sell_delete_spec.rb` whole, so the Sell Pile's Delete and the Store's recipient list have no spec now. `npm test` runs 92 JavaScript tests. `spec/api_spec.rb:519` fails when it runs right after `spec/dm_tablet_spec.rb` alone; the full run passes.
- **`data/` holds the author's campaign** and is tracked on this branch since v0.134: never change it, never commit it, never `rm -rf` it. Commit with explicit paths; undo a stray change with `git checkout -- data` and `git clean -fdX data`. A spec that saves a Creature uses a temporary folder.
- **The app has no compile check here** but the build automation ([/CLAUDE.md](../../CLAUDE.md) → *After pushing*): it runs `assembleDebug` only, so the unit tests in `android/app/src/test` are never run by it.
- **A local check, gone with the session that made it:** the Kotlin 2.0.21 compiler (`K2JVMCompiler`, from the Maven cache) type-checks `android/app/src/main/java` against Robolectric's `android-all` 15 jar, with a one-file stub for `BuildConfig`; the tests then compile against that output plus JUnit 4.13.2 and run with `JUnitCore`. It caught every compile error before a push, and the tests were at 55 passing. It is not the real build: resources and the manifest are not checked.

## 2. Phone connection and hotspot

Design: [android_app.md](android_app.md) → Connecting, [hotspot.md](hotspot.md).

### What happened

- **2026-12-03:** a phone left the hotspot for the venue's Wi-Fi in the middle of play. Built since: the *Not on the hotspot* screen and the hold ([hotspot.md](hotspot.md) → When a phone drops off it).
- **2026-12-04, at a coffee shop whose Wi-Fi kept cutting out:** the author's phone (Pixel 7, Android 17, NetGuard on) joined the hotspot and found the server by broadcast, and every connection after it timed out, leaving from NetGuard's tunnel address. The hotspot had no internet at the time; the computer's own Wi-Fi was on no network when the hotspot started.

### What the author decided

- **The app never uses mobile data, only Wi-Fi** (2026-12-04).
- **The venue's Wi-Fi cutting out should not matter**, since the phones reach the server over the computer's hotspot (2026-12-04).
- **NetGuard on the author's phone:** Crimson Steel is allowed on Wi-Fi and blocked on mobile data (confirmed 2026-12-04). The app does not ask for that to be changed.
- Earlier, still standing: no hotspot made by hand; a connection that goes around the player's firewall rule for Wi-Fi was removed in v0.008; the app may go around NetGuard while it holds the phone on the hotspot (2026-12-03).

### What is built

| Version | What |
|---|---|
| v0.107 | The app opens its connections on the server's Wi-Fi itself when the phone would send them over mobile data. The Hotspot card says when the computer has no internet. |
| v0.108 | **Wi-Fi only:** no connection is made again on the phone's own route after Android refuses the Wi-Fi; nothing is sent on a phone with no Wi-Fi; the search probes no mobile-data or VPN interface. *Can't reach the server* names two things to do on the phone, with an **Internet settings** button. The hotspot's record gets an entry each time the computer's internet comes or goes. |

### What it does not solve

- **A phone with a firewall app.** While NetGuard holds Crimson Steel under its mobile-data rule, Android refuses the app the Wi-Fi, and no app can get around that. The phone then needs **mobile data off**, or **staying connected** when Android says the Wi-Fi has no internet. Mobile data off is the surer one: staying connected is Android's to keep, and it has not been tried with an internet that comes and goes. On a phone without such an app the computer's internet no longer matters.
- **The hold fails the same way** on such a phone ([hotspot.md](hotspot.md) → The hold).
- **A browser on a phone** is not helped by any of this.

### Not tested

**Nothing here has run on a phone.** Android's refusal (`EPERM` from `Network.bindSocket` when a VPN that cannot be bypassed applies to the app) is from Android's source. What a test on the author's phone should show, with the hotspot up and the computer offline:

1. **NetGuard off, mobile data on:** the app connects. Settings → Connection has a **Route** row: *Straight over Wi-Fi, which has no internet…*
2. **NetGuard on, mobile data on:** *Can't reach the server*, with the two things to do. The saved debug log has a `[route]` line *Android would not open a connection on the Wi-Fi itself (… EPERM …)*. A timeout *from /10.1.10.1* there instead means the app did not take the Wi-Fi, and the reasoning above is wrong somewhere.
3. **Then mobile data off:** the app searches again by itself and connects.
4. **Or staying connected** on Android's notice: the same.

Every search writes the phone's networks to the debug log (`[route] networks: …`): what each is, whether it has internet, and which one takes the app's connections.

### Open

- **What the hotspot does when the computer's own Wi-Fi drops and comes back.** The card has one radio, so the hotspot and the computer's connection share a channel. A network that returns on another channel may not be rejoined, or may take the hotspot down. The new record entries (`this computer's internet: full to limited`) are there to show it; read `device-logs/hotspot.log` after the next session at such a venue.
- **Should the hotspot pass on the computer's internet at all?** Not asked, not built. With none, every phone would always be in the one state the app now handles, instead of changing each time the venue's Wi-Fi cuts out. Phones with a firewall app would then always need mobile data off.
- **The Wi-Fi card's PCIe errors.** On 2026-12-04 the `ath9k` card logged 51 corrected errors in 5 seconds. That usually comes from the link's power saving (ASPM); the kernel option `pcie_aspm=off` is worth trying. Asked, not answered: should the hotspot switch the link's power saving off while it runs, and put it back when it stops (question 13 below)?
- **The times of 2026-12-04 do not line up.** The phone was on the hotspot at 17:16:40 by its own clock; the computer's record starts the hotspot at 17:17:51. Either the clocks differ by more than a minute or another copy of the server had started it. It does not change the finding.
- **The card's note** on a hotspot without internet was kept and reworded without the author saying keep or drop.
- **An emulator whose only network is mobile data** can no longer connect. That follows from the rule; nobody has used one.

## 3. Questions the author has not answered

Asked on 2026-12-04, numbered as asked so they can be answered by number. Question 14 (what the phone did on 2026-12-04) was answered by its log.

1. **Other branch:** is there newer work to push to `claude/wizardly-allen-y2tj56`? Its spirit tables point to three tables that do not exist yet: *Wild Agenda*, *Human Agenda*, *Druid Agenda*.
2. **Lull's sides:** the app knows two sides, Player Characters and everyone else, so an NPC fighting beside the party counts with the monsters. Should the Combat Tracker's NPC group count as the party's side, or should each Combatant have a side switch?
3. **Critical:** the docs say 3 Aces and the author remembered 2. Set `Critical Ace Threshold` to 2? (It is 3, with `Critical Success Threshold: 4`, in `dice_resolution_config.yaml`.)
4. **Magic toxicity:** the threshold was Charisma × Tier, at least 1. Was Charisma alone meant? *Answered 2026-12-31: Charisma × (1 + Tier).*
5. **New Class:** its first level trains the full budget, `floor(int / 4)` plus the Class's bonus Skills (5 for a Fighter at Intelligence 13). Right, or fewer?
6. **Budget rise:** every Class the character has trains a new Skill, so a Bard/Fighter gets 2. Or one for the character?
7. **Barbarian:** it has 3 Archetypes, so Olga must choose one at her next Barbarian level. Correct? Should she be able to choose one without levelling?
8. **Granting:** players can level only after the DM grants a level. Keep that, or let them level freely?
9. **Intelligence item worn a week:** nothing records when an item was put on. A DM **Train a Skill** button, or should the app track the week?
10. **Same attribute twice at one Tier:** the config comment forbids it; the design doc and tests allow it; Level up allows it. Which is right?
11. **Spiritual Weapon +0 and +1:** their text does not say they change targets, but the app offers it. Allow?
12. **Silence:** answered 2026-12-07: a Main Action. "Move Action" is used only when the creature itself moves.
13. **Wi-Fi card:** see *The Wi-Fi card's PCIe errors* above.

Older, also unanswered. Each is all that was written down:

- Should the DM page's dice get the result border the app's dice got?
- What "trouble disconnecting" meant.
- Whether a `data/hotspot.json` on the DM's computer still holds an older password than the default ([hotspot.md](hotspot.md) → The switch).
- `claude/game-session-tests-qesi72`: named by the author; no branch of that name is on the remote.
- Should the app's History survive a server restart?

## 4. Found, not changed

- `silenced` does not stop a verbal Spell; the Condition is shown so the caster knows not to cast (TODO in [open_items.md](open_items.md)).
- The docs still use "Shield of Faith" as an example; it is no longer in the catalog.

Found by the review thread and told to the author on 2026-12-08. Not answered:

- **A damage card hides the other news of the same poll** on the phone (`MainActivity.kt`): an unrelated action's toast that arrives with it is not shown.
- **The DM tablet** (native since v0.132; reviewed through v0.155, 2026-12-09). The laptop's Encounter page still runs every action in its builder, and the tablet drives it. Reproduced in a browser at v0.133, not fixed: after a Cancel from the tablet the next action starts in the old builder with the old answers (`public/js/ui/flowsPanel.js` → `openBuilder`); with two Encounter pages open one *Approve damage* is applied twice (`public/js/ui/liveSync.js` → `runCommand`). Since v0.139 the page reloads for a new turn even while the DM types, when a tablet is on. Advised: run the builder on the server ([open_items.md](open_items.md) → *Engine*).
- **The DM's Circumstance box** (v0.156, author 2026-12-09): the box on a Roll shows its net Circumstance and a changed value replaces every Circumstance entry; "Untyped" is gone again. An APK older than v0.156 still sends `modifier` (an amount to add) and the server converts it ([action_flow.md](action_flow.md) → *Fudging*). Feats give no untyped bonus, and a Feat's Competency raises the roll's own ([feats_design.md](../common/feats/feats_design.md)); no code reads Feats yet.
- **Merged and Defined Skills** (v0.156, author 2026-12-09): eleven skills were merged (`Merged Skills` in `docs/common/proficiencies/skills.yaml`); an old key in a Creature Record is read as its successor, so the campaign files were not edited. `lore_` and `perform_` list Defined Skills; a sheet shows one only when the Creature has it, the DM's pickers show all (v0.157). A Bard is unaligned with Arcana and Nature; every Lore is aligned for a Bard and a Wizard (v0.158). Knowledge checks are Lore rolls: a sheet has a Lore (Untrained) row (v0.159); the tablet's Initiative tab offers the Skills by category when there is no combat (v0.160). A Bard casts with the Perform a Spell names, trained or not (v0.159), at the ranks Jack of All Trades gives (v0.160). Versatile Performance works through the chosen Perform only, and Animal Handling is merged into Nature (v0.160). Open: [open_items.md](open_items.md) → *Skills*.
- **The issues log** ([troubleshooting_issues.md](troubleshooting_issues.md), another thread's): T-09, T-10 and T-13 carry the author's decisions of 2026-12-09. T-03, T-05, T-07 and T-08 were corrected against the code in v0.157. Its doc-only commits did not bump `versionBase`, so the APKs v0.150–v0.155 are labelled `v0.149 a`.
- **Damage reactions** (v0.130): a Healing Word can be counted twice (the DM's own box and the caster's device); Karthak's Resolve is offered among the free actions without its condition check.
- **`data/` is tracked on this branch** since v0.134 (the migrated `PRODUCTION` campaign): a pull replaces a checkout's own files, and `main` tracks none. The author has not said whether `main` should.

Found while the author's answers of 2026-12-08 were put in ([spell_rework_context.md](spell_rework_context.md) → Mechanics); none answered yet:

- **Bloodrager spellcasting is not wired**: `bloodrager_spellcasting` is not one of the abilities that grant a Class's spell picks (`Creatures::Accessor::SPELLCASTING_ABILITIES`), so a Bloodrager's picks give it no Spell.
- **A ritual is run by hand.** The sheet lists a Ritual book's Spells with what drawing each takes; nothing casts one. The Game Master lays `casting`, moves the clock and takes the gold ([encounter_design.md](../common/encounter/encounter_design.md) → *`casting` laid by hand*). A Spell's Tier above its caster's is not held back from that list.
- **A race's Spell is still cast in a turn** (a Doppelganger's Surface Thoughts, a Cloaker's Darkvision): a spell-like ability, not a Class's Spell ([abilities_design.md](../common/abilities/abilities_design.md) → *Who casts a Spell*).

Bardic Inspiration's Luck, as the author set it on 2026-12-08: the Bard's own pool, spent as a Reaction on any other creature's roll whatever its side — never in the Bard's own action: a Reaction is not used on one's own action — and gone when the Bard's next turn comes round, taken or passed over ([encounter_design.md](../common/encounter/encounter_design.md) → *Apply Per-Turn Setup*). Found, not changed:

- **A Reaction Spell on its caster's own turn** — answered on 2026-12-08: the caster's own turn is open to a Reaction; the chain its own Main Action starts is not — the action itself, and the Reactions others make to it. Nobody is expected to cast one on their own turn, so nothing was built for it and nothing taken away: the caster's own list still offers Glamour, Grasp and Timely Inspiration, marked as Reactions and not checked against that rule ([encounter_design.md](../common/encounter/encounter_design.md) → *A Reaction Spell*). Asked of the author: whether they should come off that list.
- **The tracker's *Set* button** (`/encounter/set_acting`) points the turn at a Combatant without beginning it: no Combat Pool is refilled, no Luck is cleared and no Main Actions are granted — so a Long Cast can seldom be maintained on a turn that was only set, and ends with it ([encounter_design.md](../common/encounter/encounter_design.md) → *Long Cast → Maintaining*).
- **Two Bards on phones** can each take the same side of one roll: the live sync does not apply the one-inspirer rule the Action Builder applies.
- **The Afflictions section counts in absolute Rounds** (*next at Round 173101* beside the tracker's *Round 1*): `CreatureSheet.afflictions`, `views/_creature_minimal.erb`, `SheetScreen.kt`.

## 5. Other branches

| Branch | State |
|---|---|
| `claude/wizardly-allen-y2tj56` | Merged up to `2d30c968` (2026-12-03), without its `data/`. The author said spirit tables and minor changes were added to it; nothing newer had been pushed by the evening of 2026-12-04. Fetch it and merge again when there is. |
| `claude/keen-dijkstra-cgxzmn` | The Feats docs. Merged up to `4c4b2bb3` (2026-12-07), without its APKs and build log. Docs only: no code reads Feats yet ([open_items.md](open_items.md) → Feats). Still moving: fetch it and merge again when there is more. |
| `claude/wizardly-ride-tbxz4c` | Nothing more is to be brought from it (author, 2026-12-04). |
| `PRODUCTION` | Its campaign data needs migrating when these rules go there: [production_data_todo.md](production_data_todo.md). |

When merging, keep the target's `android/build-logs/` and `device-logs/` ([/CLAUDE.md](../../CLAUDE.md)).

## 6. Limits the author set on the rules work

- **Only spells up to Tier 3 are coded**; anything above is a TODO ([open_items.md](open_items.md) → Engine).
- **Combat Maneuvers: not yet.**
- **No Search** before the author approves merging Sift into it; **no draft** from [spell_review/spells_not_approved.yaml](spell_review/spells_not_approved.yaml) is loaded; drafts are approved and moved by the author only.
- The open decisions in [spell_rework_handoff.md](spell_rework_handoff.md) §4 are not to be implemented around.
