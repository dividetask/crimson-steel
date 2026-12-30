# Thread log

- **Branch:** `TEMP-PRODUCTION`
- **Session:** `session_013XLu2b1rnJkkB8f29ttwhi`

## 1. The app is very slow (2026-12-17)

**Asked:** "The app is very slow. The message waiting for server is constantly
popping up and taking a long time to resolve. Please look through the code for
ways to optimize it and minimize this lag"

**Decisions:** none asked of the author. Assumed without confirmation: the
optimizations were wanted applied, not only listed.

**Done:** server only; recorded as
[troubleshooting_issues.md](../troubleshooting_issues.md) → 9, rules in
[server_performance.md](../server_performance.md).

- Found by profiling a fight of 18 combatants with four phones: every change
  wakes every phone, each sends three requests (its tab, `/api/hello`,
  `/api/prompts`), and each fetch worked the same rules out from the start
  (`/api/initiative` 110–120 ms, `/api/sheet` 150–215 ms per phone, one at a
  time). The app drops none of them when the next notice comes: twenty changes
  in five seconds left 6 simulated phones 6.7 s behind.
- Kept what the rules files say until a file changes: Spell versions, Feat
  Lists, Races, Item Types, formula tokens, the Conditions catalog, Loot
  Tables, and what the sheet cards and the Compendium read from
  `docs/common/`. Granted Abilities are kept by race, Tier and Classes.
  Effective Attributes read equipment and ability modifiers once for all six.
  The open Feat Slot is looked up once for a list.
- `ApiQueue`: the app's reads are answered one at a time.
- Website: versioned URLs for static files (`asset_path`), templates compiled
  once, gzip for a browser on another device.
- Result on the development machine, 6 phones: one change kept the server busy
  0.78 s before and 0.22 s after, the DM's Encounter page during it 0.73 s
  before and 0.09 s after; after twenty quick changes the phones were 6.7 s
  behind before and 0.4 s after.
- Checked: 793 pages and `/api` answers are the same before and after; the
  specs pass except `pending_issues_spec.rb:88`, which fails without this work
  too.

**Not done:**

- The message the author sees was not identified: no screen says "waiting for
  server", and the app's *Looking for the Crimson Steel server…* needs an
  answer slower than 8 seconds, which was not measured.
- The first hour was spent on a checkout 23 commits behind the branch. That
  work was redone on the current code; what the branch had already fixed
  (device registry writes, the initiative editor's redirect) was dropped.
- Nothing was tested on a phone, a tablet or the author's server.
- The app was not changed: it cannot be built or tested from this branch.
- gzip was left off for everything the app's own requests fetch (not testable
  here).
- A second, independent review of the change was started and ran out of usage
  before it reported: the change was re-read by its author only.

## 2. Why so many requests; batch them? (2026-12-18)

**Asked:** "Why so many requests? Wouldn't it be better to batch them?"

**Done:** answered, and measured with simulated phones; nothing in the code
changed for it.

- Why: a notice only says "changed", so each phone fetches again: three
  requests for every notice (its tab, `/api/hello`, `/api/prompts`), none
  dropped when the next notice comes. Every POST that succeeds is a notice,
  the DM's builder posting its state on each click included.
- One combined request instead of three would save little: two of the three
  cost about 2 ms each. It needs a new route and a new APK.
- Merging the changes is what bounds the lag. Tried on a copy of the server,
  not committed: a phone told at most once every 0.5 s. With 8 phones and
  twenty changes in five seconds: 264 requests instead of 480, at most one
  round waiting on a phone instead of 15 requests, the phones up to date 0.6 s
  after the last change instead of 1.2 s. With 6 phones it changes little
  (0.6 s against 0.4 s). A single change is told as fast as now.

**Left open:** whether to space the notices on the server (no new APK), merge
in the app (needs an APK this branch cannot build), or neither: asked of the
author.

## 3. Space notices 0.5 s (2026-12-18)

**Asked:** "Space notices 0.5 s", in answer to "Space the phones' change
notices 0.5 s apart on the server (no new APK)?"

**Decisions:** the author's: half a second, on the server, for the app. Mine:
the DM's page is still told every time (not asked); a change after a quiet
moment is told as fast as before; the wait is cut short when the server stops.

**Done:** `ChangeFeed::APP_NOTICE_GAP`, used by `GET /api/events`
([live_updates.md](../live_updates.md),
[server_performance.md](../server_performance.md) → What a change costs,
[troubleshooting_issues.md](../troubleshooting_issues.md) → 9). Measured with
simulated phones, twenty changes in five seconds: 8 phones 264 requests instead
of 480 and up to date 0.6 s after the last change instead of 1.2 s; 6 phones
198 instead of 342, 0.5 s (0.4 s before).

**Also done, not asked for:** measuring the above showed every live notice
leaving the server 0.2 s late (the web server corks a connection while it
writes a response; an event stream is one long response). Its connection is now
uncorked (`ChangeFeed.send_at_once`): a phone and the DM's page hear of a
change after 0.15 s instead of 0.36 s. Done under instruction 1 (minimize the
lag), in its own commit (v0.101 l) so it can be taken out alone.

**Not done:** nothing tested on a phone or the author's server.

## 4. Keep notice fix (2026-12-18)

**Asked:** "Keep notice fix", in answer to "Keep the extra fix that sends each
notice 0.2 s sooner (not something you asked for)?"

**Decisions:** the author's: the uncorked event stream of entry 3 (v0.101 l,
commit `3bdedf3`) stays.

**Done:** nothing in the code; this entry.

## 5. Spiritual Weapon verified; DM tools: Adjust a creature, Back a Turn (2026-12-18)

**Asked:** verify Spiritual Weapon works correctly. The free attack some Tiers
give each turn should be a button, pushed as a Free action, that makes the
attack and lets the target dodge as normal; further attacks, as a Main Action,
are again a button. Add a button on the DM tablet to adjust by hand a
creature's damage, mana, Combat Pool, remaining Main Actions, bleeding and
toxicity, and one to go back to the last creature's turn, undoing an End Turn.
Both are buttons shown to the DM.

**Verified** (through the phone's and the DM tablet's routes, on the example
data; `spec/strike_flow_spec.rb`):
- A Standard weapon's free attack is a Free action: its free dice cost no
  Combat Pool and it takes no Main Action. The target is asked for its defense
  (its phone, or the DM tablet for a creature the DM plays) and may Dodge.
- Further attacks are Main Actions at a Combat Pool die per die, refused once
  no Main Action is left. The free attack is back on the caster's next turn.
- By Tier: Trivial and Lesser none (Main Action only), Standard one, Improved
  two, Advanced two heavy.

**Found and fixed:** two strikes asked before the first was resolved were both
told they were free, and the second was then charged a Main Action and its
dice. A free attack asked for now counts as used: the next strike is offered,
and asked, as the Main Action it will be (`free_attacks_asked`).

**Found, not changed:**
- The campaign's Cleric, Stumpy, still lists his spells in the old form
  (`spiritual_weapon`) and has his Spells Spot Check open. Read that way he
  has Trivial Spiritual Weapon only, which gives no free attack.
- Superior's weapon for each enemy is not built: it acts as Advanced, with one
  weapon.

**Decided by me, not by the author:**
- The strike is a tile of its own under Special on the tablets, named
  *\<Spell\> (channel)* and saying *Free attack* or *Main Action*: one button,
  the free attack first and the Main Action attack after. The answer of
  2026-12-17 had put it on its Spell's tile; "a button" is the author's word,
  the place is mine.
- Adjust: damage is three fields (Minor, Moderate, Major); Mana and Combat
  Pool are what is left; Main Actions only for the creature whose turn is
  under way; Bleeding is its Potency (0 ends it; new bleeding takes the
  creature's own Tier). What is typed lands as written; the one thing it does
  by itself is end the channels and casts of a creature left unable to act.
  Offered out of combat too.
- Back a Turn: a copy of the fight (Combat State, Conditions, Tokens and
  Zones, the clock) is kept at every End Turn, `Turns Kept` (10) of them, in
  memory. One press goes back one turn; actions in progress are cancelled;
  inventories and the roll history are not put back. Also a button on the
  DM's Encounter page.

**Done:** `lib/routes/dm_adjust.rb` (`GET`/`POST /api/dm/adjust/:combatant_id`,
`POST /api/dm/back_turn`, `POST /encounter/back_turn`), `lib/turn_undo.rb`,
`dm.back_turn` in `GET /api/initiative`, `POST /encounter/set_resource` takes
every Adjust field; the app's `InitiativeScreen#dmTools`. Rules:
[device_assignment.md](../device_assignment.md) → DM tools,
[encounter_design.md](../../common/encounter/encounter_design.md) → *Back A
Turn* and *Set Main Actions Remaining*,
[conditions_design.md](../../common/conditions/conditions_design.md) → *Set
Hit Point Damage*, *Set Affliction Potency*. Specs: `spec/dm_tools_spec.rb`,
`spec/strike_flow_spec.rb`, `spec/api_strike_spec.rb`.

**Checked:** the whole suite (2876 examples; the one failure,
`spec/pending_issues_spec.rb:88`, expects `development` where this branch says
`production`). The app's Kotlin was compiled with kotlinc 2.0.21 against a
framework jar, and its model classes read the server's own JSON for these
screens: no Gradle build (no Android SDK here) and nothing run on a tablet.

**Left open (asked of the author):** how this branch's APK gets built; Stumpy's
Spells Spot Check; one strike button or two, and where; Superior's weapons;
items not given back by Back a Turn.

## 6. Keep Spot Check (2026-12-18)

**Asked:** "Keep Spot Check", in answer to "Stumpy gets no free attack until
his Spells Spot Check is confirmed. Leave it to that?"

**Decisions:** the author's: spell picks in the old form stay unread as series
(the rule of 2026-12-17 stands); Stumpy gets his free attack by confirming his
Spells.

**Done:** nothing in the code; this entry. Run on a copy of the campaign's
data, his **Confirm Spells** asks:
- his deity and domains first: Karthak gives two and he holds three (War,
  Healing, Glory). Spiritual Weapon is a War series, so War has to stay;
- then 8 spell series, none picked beforehand (his old picks are not read as
  series).

Confirmed with Spiritual Weapon among them, he holds its Trivial, Lesser and
Standard versions, and the Standard weapon's strike is offered as a Free
action.

**Left open:** entry 5's other questions (this branch's APK, the strike's
place, Superior's weapons, items not given back by Back a Turn).

## 7. Keep own tile (2026-12-18)

**Asked:** "Keep own tile", in answer to "Keep the strike as a tile of its
own, or put it back on the Spell's tile?"

**Decisions:** the author's: on the tablets a conjured weapon's strike stays a
tile of its own under Special. This replaces the answer of 2026-12-17 that put
it in the Spell group, and settles what entry 5 lists as decided by me.

**Done:** nothing in the code or the rules
([android_app.md](../android_app.md) → Spells and
[action_flow.md](../action_flow.md) already say so); this entry.

**Left open:** this branch's APK, Superior's weapons, items not given back by
Back a Turn. Found since: inventories are kept in a store of their own
(`equipment_data.yaml`), so Back a Turn could put them back like the rest;
asked of the author.

## 8. Back a Turn undoes no actions; is there an android directory, are APKs built? (2026-12-18)

**Asked:** "Back a turn won't undo actions just let the creature take actions"
and "Do we have an android directory and is apks being generated for your
commits?"; then, while that was being worked on: "Sometimes end turn is hit on
accident. That is the only reason I want a back a turn button".

**Decisions:** the author's: Back a Turn is only for an End Turn hit by
accident. It undoes no actions; the creature whose turn ended takes actions
again. This corrects entry 5, where it put the whole fight back as it stood
before that End Turn, and the question left open since then (items not given
back) falls away.

Mine, not the author's:
- **Nothing has happened since the End Turn:** the End Turn itself is taken
  back whole. What it ended is held again (a Concentration not yet channeled,
  a cast not yet kept up), and the Round and the clock are what they were. No
  action is undone, since none was taken.
- **Something has happened since:** nothing is put back. The creature has the
  turn again with the Combat Pool and Main Actions it has left, and asks for
  no Start Turn. What its End Turn ended stays ended. Ending that turn again
  is not a second End Turn (nothing ends or counts down twice, no time
  passes): the turn returns to whoever was up, their turn as they left it.
- One press with no confirmation, on the tablet and on the DM's page: End
  Turn returns from it.
- An action in progress stays in progress. What the creature that was up had
  asked for, and the DM had not answered, is asked again.
- No turn is given back to a dead creature, or to one whose next turn is
  under way already.
- One turn a press, `Turns Kept` (10) deep; End Turn then comes forward
  through the same turns. The ended turns and who waits are saved with the
  Combat State. The copies that let an End Turn be taken back whole are in
  memory: after a restart the turn is given back the second way.

**Done:** `Encounter::State#back_turn`, `back_turn_to`, `ended_turns` and
`turn_returns`, and *Advance Turn* returning from a turn given back
(`lib/encounter/state.rb`); `lib/turn_undo.rb` keeps each End Turn's before
and after; `back_turn!` cancels no action (`lib/routes/dm_adjust.rb`); the
confirmation is gone from the app (`InitiativeScreen#dmTools`) and from the
DM's page. Rules:
[encounter_design.md](../../common/encounter/encounter_design.md) → *Back A
Turn* (rewritten) and *Turns Before*,
[encounter_tests.md](../../common/encounter/encounter_tests.md) → Back A Turn,
[device_assignment.md](../device_assignment.md) → DM tools. Specs:
`spec/encounter/back_turn_spec.rb` (new), `spec/dm_tools_spec.rb`.

**Checked:** the whole suite (2893 examples; the one failure is still
`spec/pending_issues_spec.rb:88`). A server run on a copy of the campaign's
data: the DM page's routes, the tablet's API, and the page's button clicked in
a browser. The app's Kotlin compiled with kotlinc against a framework jar: no
Gradle build, and nothing run on a tablet.

**Answered:** `android/` is on this branch. The build automation has made no
APK here: it has never committed to `TEMP-PRODUCTION` (it builds `claude/*`
branches), so none of this thread's commits was built by it. The two APKs here
are the author's own commits: `v0.100.apk` (`021b040c`; its version name reads
`v0.294 a (f948)`, a build of another branch) and `v0.101.apk` (`8fd080c6`,
committed while this entry was being worked on; it reads `v0.101 q (e82be)`,
so it was built from this thread's last push and has the DM tools and the
strike tile, with the old confirmation on Back a Turn).

**Left open (asked of the author):** whether this branch's APKs stay built by
hand; Superior's weapons.
