# CLAUDE.md — Project Guidelines for Crimson Steel DM Tools

## Project Overview

Crimson Steel DM Tools runs a tabletop campaign over the local network. It has two parts:

- **The server** (Ruby, Sinatra; `ruby app.rb`) holds the rules and the campaign. Its website is the DM's: character sheets, combat, hit points, monsters, loot, the store, notes and the Compendium.
- **The Android app** (`android/`) is where players play. Each tablet shows the Character picked on it: its sheet, inventory, notes, the rules, and whatever its current choices need. One tablet can be the DM's.

### Documents

| Where | What |
|---|---|
| `docs/common/` | General, project-agnostic rules: dice and check resolution, combat, glossary terms, shared UI conventions. One folder per concept, each following the file contract in [docs/common/file_conventions.md](docs/common/file_conventions.md) — read it before adding or editing anything there. |
| `docs/project/` | Crimson Steel–specific rules: the app's screens, menu layout, page access, server behavior, and anything that customizes the common rules for this project. Start at [docs/project/android_app.md](docs/project/android_app.md) for the app and [docs/project/menu_layout.md](docs/project/menu_layout.md) for the website. [docs/project/developers_guide.md](docs/project/developers_guide.md) maps the code and lists the rules not built yet. |
| `docs/common/<concept>/*.yaml` | Rule data the server reads: `<concept>_config.yaml` holds tunable values, the other YAML files are catalogs (spells, feats, loot tables). `*.example.yaml` and `*.example.json` are example campaign data. |
| `data/` | The live campaign's data (`.json`, `.yaml`). It is the author's: never change it unless asked. |

A concept's `*_design.md` holds the player-facing prose and the implementer rules in one file, split by `@player` / `@implementation` markers. Config values are referenced as `{{Config Key}}`, never written as literals.

### Documentation precedence

When a rule in `docs/project/` conflicts with a rule in `docs/common/`, the `docs/project/` rule wins. Treat `docs/common/` as the default behavior and `docs/project/` as the Crimson Steel override.

### DM vs. player identification

There is no login, password, or account selection. A viewer is identified by where the request comes from:

| Request | Is |
|---|---|
| From the server's own machine (loopback: `127.0.0.1`, `::1`) | The **DM**. |
| From the **DM device**, recognized by its device cookie | The **DM** too. There is one DM device. |
| Anything else | A **player**. |

- **The DM device.** A tablet that plays nobody makes itself the DM device in the app, with no approval, while there is none. After that the DM changes it, on the Status page or the DM tablet. The hotspot switch stays on the server's own machine. See [docs/project/device_assignment.md](docs/project/device_assignment.md).
- **Players** play in the Android app, on the Character picked on their tablet. A player's device reaches the app's `/api` routes and the Status page (to download the app), and no other page of the website ([docs/project/menu_layout.md](docs/project/menu_layout.md) → Players). A browser is not a device: only the app is listed and plays a Character.

## Working With Me

### Do not loop on errors — stop and explain

- If an approach fails twice, stop immediately. Do not retry the same strategy.
- Explain what went wrong, what was attempted, and suggest alternatives — let me decide how to proceed.
- Do not silently retry file operations, compilations, or code execution hoping for a different result.
- If a tool call or code execution returns an error, analyze the error before taking any further action.
- When stuck on a problem, present the situation clearly rather than burning through tokens on repeated attempts.

### Ask questions often

- Ask questions often, especially when there is ambiguity or you believe I have made a mistake.
- Every question carries its own context: what the thing is, where it stands now, and what each answer would change. Never point back at an earlier message for it.
- Ask questions in plain chat text, not via the `AskUserQuestion` / multiple-choice prompt tool. Do not use that tool in this project — write the question(s) as normal prose and wait for a reply.

### Say what's missing first

- Before answering, list the information you'd need that I haven't given you. Skip the list when nothing is missing.
- If something on the list blocks the work, ask about it and stop (see *Stop after asking questions*).

### Stop after asking questions

- Whenever you have a question, or multiple questions, stop immediately after asking them.

### No filler text or comments

- Don't add text to the UI that tells the user what they already know or what happens anyway (e.g. "Sent to the DM, who resolves it." under every action). Every line on a screen must earn its space.
- Don't write code comments that only restate the code. Comment the why, a non-obvious rule, or a link to the design doc — nothing else.
- Keep chat messages and commit messages short and to the point.

### End with an 80/20 summary

- End your answer to each of my prompts with a line (`---`), then a `## 80/20` section as the very last thing. It restates the bottom line only and adds nothing new.
- One 80/20 per prompt: only in the final reply to it. Replies to automated events (scheduled build checks, notifications) get none.
- Include a line only when it has something real to say:
  - ✅ **Result:** always; one line.
  - 👉 **Next:** only when I have to do something. A bullet per step, the action in bold.
  - ❓ **Decide:** only when the choice is mine.
  - ⚠️ **Watch out:** only for a real risk.
  - 🔀 **Git:** only when a repo changed.
- Bold the key actions, so the bold words alone answer the question.

### Tell me what to update: server, APK, or both

After every push (and in the final message of any task that changed code), state plainly what I need to do to get the change, using one of:

| Say | When | I do |
|---|---|---|
| **APK only** | The change touches only `android/`. | Grab the newest APK; the server can keep running as is. |
| **Server update** | The change touches anything the running server loads: `app.rb`, `config.ru`, `lib/`, `views/`, `public/`, `Gemfile` / `Gemfile.lock` (also run `bundle install`), or the shape of the `data/` files. | Pull the branch and restart the server (`ruby app.rb`). Say whether the **old APK still works** with the new server, or whether I must also install the new APK. |
| **Both** | The app calls a new or changed `/api` route, for example. | Server update and the new APK. Say which to do first if the order matters (normally: server first, then APK). |
| **Nothing to update** | Docs, specs, or `CLAUDE.md` only. | — |

- Changes under `public/` (JS/CSS) only need a browser refresh, not a restart, but say "Server update" anyway so I pull them; mention that a refresh is enough.
- Server state held in memory (e.g. actions in progress) is lost on restart; warn me if a restart would drop something I'm likely mid-way through.
- Put the same line at the end of the commit message body, e.g. `Update: APK only` or `Update: server + APK`.

## Git

### Never touch `main`

- Never commit to, push to, or otherwise change `main`. It is mine to merge into; your work goes on your `claude/` branch.

### Never force-push a `claude/*` branch

- The build commits and APKs live on it. Always pull before pushing.

### Never merge build output or device logs

When merging another branch in, never take its `android/versions/`, `android/build-logs/` or `device-logs/`: keep the target branch's as they are, whatever the other branch has. Each branch's APKs, build log and device logs belong to that branch; another branch's APKs would be offered to the tablets as this branch's build. Resolve this without asking, and leave it out of the report.

### Release channel

`config/release_channel` says `development` everywhere but on `PRODUCTION`, where it says `production`. When merging into `PRODUCTION`, keep its own file.

## Design Document Conventions

- All formulas use `floor()` for division (round down) unless explicitly stated otherwise.
- Use "Wisdom save" and "Dexterity save" — never "will save" or "reflex save".
- Use "magic toxicity" — not "mana saturation".
- Tier 0 is treated as 0.5 in all formulas.
- Cross-reference between documents using relative markdown links: `[scenes.md](scenes.md)`.
- A device running the app is a *tablet*. Only [docs/project/app_connecting.md](docs/project/app_connecting.md) and [docs/project/hotspot.md](docs/project/hotspot.md) say *phone*, where mobile data matters.

## Android App (`android/`)

### Build versioning

The build automation (`build_branches.sh`) builds pushed `claude/*` branches and commits each new APK as `android/versions/vMAJOR.MINOR.apk`, using the highest version already on the branch with the minor bumped by one. Several commits can be pushed before the next build, so the app's `versionName` has three parts, e.g. `v0.037 a (e687)`:

| Part | Example | Set by | Rule |
|---|---|---|---|
| **Number** | `v0.037` | Hand | The predicted APK filename: the highest `vMAJOR.MINOR.apk` in the versions folder on the current branch, with the minor + 1. Keep the same digit width as the existing files. |
| **Letter** | `a` | Hand | `a` for the first commit after a new APK lands. Each further commit pushed before the next APK lands moves to `b`, `c`, …. When a new APK lands, the number goes up and the letter resets to `a`. |
| **Commit** | `(e687)` | Gradle, at build time | The first 4 characters of the commit the APK was built from, matching the build commit's `(from e687bc0)`. Never write it by hand — a commit can't contain its own hash. |

- **Version 0.2** is the app's version once everything is migrated to `main`: the docs first, then the code. Until then no build is numbered 0.2.
- **To decide the number and letter:** fetch the branch first, then check whether the build automation committed a new APK since the version was last changed. New APK → next number, `a`. No new APK → same number, next letter. A failed build produces no APK, so it does not reset the letter.
- **Bump the number/letter on every commit you push**, even one that changes only the server or docs: the build automation makes an APK from every pushed tip, so a skipped bump leaves that APK labelled with the previous version. Put the hand-set part at the end of the commit message, e.g. `Bigger aspect glyph tiles (v0.024 b)`.
- **`versionCode`** is generated at build time from a timestamp (`(System.currentTimeMillis() / 60000).toInt()` — minutes since epoch), so every build is higher than the last, whatever the branch, and APKs from different `claude/*` branches install over each other without uninstalling first. Never set `versionCode` by hand.
- The build file is Groovy (`android/app/build.gradle`): the hand-set part is `versionBase`, and the commit hash comes from `git rev-parse`. `buildConfig = true` stays on so the app can show `BuildConfig.VERSION_NAME`.

### After pushing — read the build result

There is no Android SDK in the agent's environment, so the build automation is the only compile check. It picks up the tip of a pushed `claude/*` branch and commits the result back onto the **same branch**:

- `Build vX.XXX.apk (from <sha>)` — it compiled; that APK is `<sha>`.
- `Build failed, no APK change (from <sha>)` — it did **not** compile.

Older versions of the script prefix the message with `<app>/<branch>:`. Either way, a build commit that names an APK version means it built; one that doesn't means it failed.

**How long to wait.** The script checks each app on its own schedule, by commit time, not push time:

| The app is | When | Checked every |
|---|---|---|
| **Active** | Any `claude/*` branch has a commit made in the last hour (the script's own build commits included). | 5 minutes |
| **Quiet** | Otherwise. | 15 minutes |

A push does not move the next check forward, so the first push after a quiet spell can wait up to 15 minutes before it is even picked up, plus the Gradle build time.

**After every push:**

1. Before pushing, look at the newest commit on any `claude/*` branch (usually yours, or the script's last build commit): within the last hour → first check-in about 5 minutes after the push; older → about 15 minutes. Schedule a one-shot check-in rather than polling with `sleep`.
2. At each check-in, `git pull` and find the build commit whose `(from <sha>)` matches the commit you pushed. Read the result; never guess it.
   - **Built** → done.
   - **Failed** → read `android/build-logs/build.log` for the Gradle error, fix it, push, and check again.
   - **No build commit for your sha yet** → check again in about 5 minutes. Only the branch tip is built, so if you pushed again in the meantime, look for your newest sha instead.
   - **Still nothing about 25 minutes after the push** → the script may not be running. Stop and tell me rather than continuing to wait.
3. Pulling the build commits is not enough — read them before pushing again. Don't stack new work on top of a build that failed.

## Records the Repo Keeps

### Thread log (`docs/project/threads/`)

Every conversation keeps its own log file, so the work can be traced back to the instructions that caused it. That covers every session, and in a claude.ai project both the project's main chat and every thread I respond in. Below, *thread* means any of these.

- **Name:** `docs/project/threads/<branch>__<session-id>.md`. `<branch>` is the thread's branch with `/` replaced by `-` (`claude-nice-tesla-ln9n7a`); `<session-id>` is the session id from the attribution lines (`session_013XLu…`). The name is unique to the thread: never reuse or share another thread's file.
- **Header:** the full branch name and the full session id.
- **Body:** one entry per instruction the author gave, in order, each with its date and a full summary: what was asked, the decisions and answers the author gave, what was done, and what was left open or recorded elsewhere (for example an issue number in [troubleshooting_issues.md](docs/project/troubleshooting_issues.md)). Corrections the author makes to earlier instructions are new entries, not edits of old ones.
- **When:** create the file at the thread's first instruction, and add each instruction's entry in the same commit as the work it caused (or in its own commit when nothing else changed).
- **Merging:** keep your own thread's file; never delete or edit another thread's.
- **A project's main chat** has no branch or repository of its own, so one thread of the project keeps its log. The file is named with that thread's branch and the chat's session id, and its header says which thread writes it. That thread reads the chat itself, never a summary of it, and adds what was said each time the chat moves on: what I asked and decided, what I rejected and why, and what is still open. Work done in another thread is linked, not repeated.

### Device logs (`device-logs/`)

The server saves the logs and screenshots the tablets send into `device-logs/` at the repo root (see [docs/project/device_logs.md](docs/project/device_logs.md)). Each `.log` starts with a header: the device, the app version (with the APK's commit) and the server's commit.

- Whenever a new branch is made, empty `device-logs/` (delete everything but `.gitkeep`) in the branch's first commit — the logs belong to the branch they were taken on.
- Never merge `device-logs/` (see *Never merge build output or device logs*).
- To read a log the user mentions: `git pull`, then look in `device-logs/` (newest file name first; names start with the date and time).
- Delete a log or screenshot once it is no longer needed: when the problem it shows is fixed, or the question it answers is settled. Delete it in the commit that makes it unneeded, and say so. Leave one another thread is still using, and ask about any whose owner is unclear. Git history keeps them, so the repo needn't.

### Pending issues (`pending_issues/`)

The website's **Pending Issues** tab (DM only, development only) lists issues that need testing with particular data. **Load data** backs the live campaign's `data/` up to `data_backups/live/` (once, however many issues are loaded after it), replaces `data/` in full with the issue's `data/`, and reloads it without a restart; **Restore live data** puts the live campaign back. Rules: [docs/project/pending_issues.md](docs/project/pending_issues.md).

When I ask for a pending issue (or a test that needs set-up data):

- Make `pending_issues/<NNN>-<slug>/`. `NNN` is the next free three-digit number across all folders on the branch (fetch first).
- `issue.yml`: `title`, `session` (this thread's full session id), `test` (the data it sets up and what to check), and optionally `reference` (e.g. `troubleshooting_issues.md → 7`). Format: `pending_issues/README.md`.
- `data/`: a copy of the branch's tracked `data/` files (`git ls-files data`), without `devices.json`, `hotspot.json` and `hotspot_state.json` (never touched), then changed as I asked. Use the keys the code reads (e.g. Ability Damage by `str` / `cha`), and load it once to check the server accepts it.
- Ask when a value is ambiguous (which poison, which Tier, which Creature).
- Delete the folder in the commit that settles the issue, once I say it is tested.

### Imported icons (`imported-icons*/`)

The author drops new icons into a folder at the repo root (`imported-icons/`, `imported-icons2/`, …). Whenever one is there, move every image in it into `public/spell_images/` (or `public/item_images/` for an Item) under a name that says what it shows, map the ones that fit in the icon maps, and delete the folder in the same commit.

## File Structure

```
CLAUDE.md
app.rb, config.ru        The server's entry points (ruby app.rb)
lib/                     Server code: one folder per rules concept, plus lib/routes/
views/, public/          The website's templates, JS, CSS and images
spec/                    Server tests (bundle exec rspec)
config/                  release_channel, puma.rb, action_sounds.yml
data/                    The live campaign (the author's)
docs/
  common/                General rules, one folder per concept (file_conventions.md)
    <concept>/           <concept>_design.md, _glossary.md, _tests.md, _config.yaml, catalogs
    ui/                  Website page specs (stubs) and ui_conventions.md
  project/               Crimson Steel–specific docs
    threads/             Thread logs
  domain_index.md        The concepts
  rulebook_index.md      The player's manual assembled from them
android/                 The Android app (Gradle project)
  versions/              Built APKs, committed by the build automation
  build-logs/            The last build's log
device-logs/             Logs and screenshots the tablets send
pending_issues/          Test set-ups for the Pending Issues tab
```
