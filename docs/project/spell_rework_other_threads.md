# Spell Rework — Decisions Made on Other Branches

Rulings the author made in another thread, on `claude/wizardly-allen-y2tj56` (the "allen" branch: Clerics, Arcane Trickster, Wizard), 2026-12-02. They affect this rework. Digest of that conversation; for the code and exact spell texts read the branch itself (`docs/review/cleric_spells_review.md`, `docs/review/arcane_trickster_spells_review.md`, `docs/review/spells_conventions.md`, `docs/common/creatures/creatures_glossary.md`, `talents.yaml`). The author is bringing wizardly-ride's work into allen slowly; nothing here is merged into this branch.

## Clerics

- A Cleric gets **no spells by default.** A Cleric has a candidate list: every series marked `invocation` (open to any Cleric) plus the candidate series of each chosen domain (series carrying that `domains:` key). Candidates are not granted; picking a domain grants nothing.
- Each Cleric chooses **8 series** from the candidates and has **every version at their Tier or lower**: `(Tier + 1) × 8` spells (Tier 2 = 24). Domain spells count toward the 8.
- A Cleric has **2 domains**. A domain their deity does not grant costs a Channel Divinity ability.
- Spells that are not yet full series are **removed from Cleric options** until fleshed out.
- Surgery has no domain. The character sheet does not show "8/8" or other creation bookkeeping.
- Stumpy (War + Healing) and Thora (Healing domain, changed from Strength) carry a ritual book with Surgery. Stumpy keeps Ward; Thora takes Sacred Flame and Command (the exact swaps are in `docs/review/cleric_spells_review.md` on allen). Open on allen: Heal lists the Healing domain, so a Cleric without Healing cannot pick it.
- **Spiritual Shield / Spiritual Weapon:** the caster can always spend dice to attack or block. Some tiers add free attacks or blocks per round; if one is free the app uses it first, costs no Combat Pool and no Main Action, and shows the count on the spell's button. Free blocks and attacks can be supplemented with dice.
- **Healing Word** is a reaction taken after damage is announced, so combat gains a step between damage being shown and applied.

## Arcane Study (Arcane Trickster and Wizard)

- These classes buy spells with **Arcane Study points (AP)** (the name is the author's pick). A version cannot be bought without every lower version of the series. Cost by Tier: 1, 2, 4, 8, 16, 32 *(the author wrote "Tier 0 = 1, Tier 1 = 2, Tier 3 = 4"; doubling is the other thread's reading and is unconfirmed)*.
- **Arcane Trickster:** AP = Intelligence ÷ 4 + 2 × level + 2, from level 3. May learn Arcana spells that are Enchantment or the Resonance **illusion subschool**, plus the Combat Trickery list: Message, Silent Portal, Mage Hand, Sift, Grease, Obscuring Mist, Darkness, Dimensional Space, Grace. The author chose 12 AP for Lysander; effective Intelligence gives him 13 (open: use effective or base Intelligence).
- **Wizard:** AP = Intelligence ÷ 2 + level² + 5; any Arcana spell. The Arcane Trickster is the priority; Wizard is non-essential.
- **Elven Study** (high elf feat): one Tier 0 spell, free, from Fire Dart, Light, Message, Mage Hand, Detect Magic. Fire Dart is racial and does not use AP.
- Spells may carry a **subschool**, shown as `resonance (illusion)`. The author argued glamour (a false appearance on the viewer's mind) would be Enchantment; unresolved whether the subschool name stays `illusion`.
- Roguish additions the author did **not** want: Doom, Hold Person.

## Wording and terms (allen branch)

- **Combat Save:** the defender's Dodge or Block against an attack-roll spell; "save to reduce". Sacred and Fire Dart/Bolt use it. This is what [abilities_design.md](../common/abilities/abilities_design.md) now calls the single-target save in the Elemental Ladder (decision 1 of the handoff is settled by it).
- **Light Block / Heavy Block** (minimum / maximum dice) mirror Light Attack and Heavy Attack. The author said "weak block"; the other thread chose Light/Heavy and asked for confirmation. **Direct Control** (a conjured thing "under your direct control" needs dice spent) is also defined there.
- Description style, from the author's notes: say "Bonus Action", not "Activation bonus"; do not mention the save type or other tiers' behavior; do not say a spell is a Wisdom save when the details already show it; "spells requiring verbal components cannot be cast" (Silence); Command: "Creatures failing their save are unable to move / must obey one command: drop, approach, flee, or stay"; Healing Word low tiers "Prevent N damage per success after damage is rolled", high tiers grant temporary hit points before damage.
- **Open on allen:** whether the Naming rule in `spells_conventions.md` should allow named Tiers and `tier_words.yaml` instead of only tier adjectives.

## Conflicts to resolve when the branches meet

- **Duplicated drafts.** Allen drafted full series for **Silent Portal** (Silent Portal, Hushed Steps, Silent Entry, Muffled Room, Silent Company, Soundless Hall), **Hideous Laughter** (Giggles, Hideous Laughter, Uncontrollable Laughter, Hysterical Laughter, Mass Hysteria, Endless Laughter) and **Mage Hand** (Mage Hand, Deft Hand, Telekinetic Hand, Telekinesis, Greater Telekinesis, Supreme Telekinesis). This branch has its own Hideous Laughter (Giggle … Mad Laughter, from the author's tier notes) and Mage Hand (Strength 2–32) drafts, and keeps Silent Portal at Tier 0. The author must pick one version of each; do not merge both.
- **Spell text rewrites.** Allen rewrote Spiritual Shield, Spiritual Weapon, Silence, Divine Favor, Healing Word, Ward, Heal, Command and the Sacred/Fire series texts. Wizardly-ride edited several of the same entries. Merge by spell, not by file.
- **Tier 0 Giggles** on allen is a prerequisite for Hideous Laughter under Arcane Study; this branch's draft (Giggle) fills the same role.
- **Mockery/Grease/Obscuring Mist:** Grease and Obscuring Mist have no Tier 0 version on either branch, so "learn lower versions first" cannot apply to them.
