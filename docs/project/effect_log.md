# Effects log

For troubleshooting (author, 2026-12-18: the banshee and the fox showed damage
nobody could account for). Every change to a creature's Conditions is written
to `device-logs/<yyyymmdd>-effects.log` as it is saved, so it is committed with
the [device logs](device_logs.md) and follows their rules.

Each entry is the time, the request that made the change and the game as it
stood, then a line per creature changed:

```
20:56:45  POST /api/turn/requests (tablet of #7) · social · scene 121 · no combat
  Thora Stoneveil (#7): Minor damage 0 → 3; Bleeding potency 0 → 2; + prone
```

- **What** — damage and ability damage by severity, temporary HP, Mana spent,
  magic toxicity, Shock, Pain, elemental wound, lost Mana maximum, each
  Affliction's Potency, and each Condition or spell effect gained (`+`) or
  lost (`−`).
- **Who made it** — `DM page`, `DM tablet` or `tablet of #<Character id>`;
  `no request` for what the server does on its own (start-up).
- **When in the game** — the Phase, the Scene, the Round or *no combat*.

A deleted creature's Conditions going, and a turn taken back (Back a Turn), are
logged as the changes they make. The server writes it from start-up
(`EffectLog.enabled`, `app.rb`); the specs never do. Code:
`lib/effect_log.rb`, called from `Conditions::Store#persist!`.
