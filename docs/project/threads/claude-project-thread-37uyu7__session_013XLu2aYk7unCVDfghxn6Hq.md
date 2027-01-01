# Thread log

- **Branch:** `claude/project-thread-37uyu7`
- **Session:** `session_013XLu2aYk7unCVDfghxn6Hq`

## 2026-12-31 — Quick combat test scenarios

**Asked:** scenarios that load quickly, with the author one combat action away from each use of the ability, item and wand changes waiting in PRs 6, 7 and 8.

**Done:** this branch is `claude/temp-main` plus those three PRs' branches, so one pull tests everything. `claude/temp-main` is not changed. Six Pending Issues, `007` to `012`, load a fight (or, for Narn, a Social Phase) already at the right turn. Each was played on the website in a browser, and each effect happened.

- Two merge conflicts were in code: the bow's damage bonuses (`temp-main`'s `weapon_damage_parts` with PR 7's Heart Seeker values) and the spell resolution, where both sides were kept.
- Test-only data: The Name-taker knows Ice Ball (009), Cottonballs has 4 Main Actions (011), and a small test map is active (009, 011).

**Open:**

- The DM's *Critical* fudge promises one 10, while a Critical needs three, so it does not make a Mirror Shield reflect.
- Each Load data adds a backup, so the live data comes back only after one Restore per load.
- The Cast builder's dice step shows its skill bonus as raw HTML (`<span class="cb-skill-bonus">`).
