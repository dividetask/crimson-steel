# Thread log

- **Branch:** `claude/project-thread-hyr79n` (from `main`: it holds only logs and CLAUDE.md, no app, so its builds fail)
- **Session:** `session_013XLu2bWE6PrFkFwipr8PP8`
- **Thread:** "Keep notes on project conversations"

## 1. Notes for every conversation (2026-12-30)

**Asked:** the CLAUDE file says each session makes its own file and keeps notes about what is being said. Do this for every conversation, the project conversations and any spawned threads the author responds in included.

**Done:**
- Wrote the project chat's log from its first message, in [claude-project-thread-hyr79n__session_013XLu2bpgLx1xcVK44Rzvy9.md](claude-project-thread-hyr79n__session_013XLu2bpgLx1xcVK44Rzvy9.md). This thread keeps it current, because the chat has no repository.
- Checked the project's other five threads. Each has its own log, brought up to date today by the thread itself. The author has written in four of them; "Finish the 16 draft spell series" has no message from the author yet.

| Thread | Log on branch |
|---|---|
| Finalize spells for next version | `claude/project-thread-13xxim` |
| Roll free saves with afflictions | `claude/project-thread-y7ug8k` |
| Finish the light level effects | `claude/project-thread-qfue10` |
| Find unfinished work in old sessions | `claude/project-thread-8stsn1` |
| Finish the 16 draft spell series | `claude/project-thread-enrelj` |

**Gathered:** copies of all the logs are on `claude/project-thread-13xxim` (2db388f6), by the coordinator's decision, not the author's. Only the logs were copied; no branch was merged. Each thread still writes its log on its own branch, so the copies need refreshing.

## 2. CLAUDE.md covers projects too (2026-12-30)

**Asked:** "Please make sure the CLAUDE file is updated so that projects take notes as well as sessions."

**Done:** the *Thread log* section of CLAUDE.md says every conversation keeps a log: each session, a project's main chat and every thread the author responds in. A new point says how a main chat's log is kept, since the chat has no branch.

**Open:** new threads start from `main`, so the rule reaches them once the author merges the pull request into `main`. `claude/temp-main` and `claude/project-thread-13xxim` have the same section and need the same change.

## 3. Approved work goes to `claude/temp-main` (2026-12-30)

**Asked:** "Is this merged into temp-main". It was not: the CLAUDE.md change was only on this thread's branch, in pull request 5 into `main`.

**Said:** "Yes. When things are approved, you can merge them into temp-main. Once temp-main is good i will start merging it into main." The "Yes" answers whether to push the CLAUDE.md change and the notes there now.

**Done:** both are on `claude/temp-main` as v0.200 a, copied without merging a branch. The spell thread merges the approved spell work there, and its own log with it.

Pull request 5 into `main` was closed unmerged: `main` gets the change with the rest of `claude/temp-main`. The build automation also builds this branch, which has no app, so it fails after each push and commits a build log that must not reach `main`.

**Open:** new threads start from `main`, so until then they read the old CLAUDE.md. In this project the project instructions carry the rule.
