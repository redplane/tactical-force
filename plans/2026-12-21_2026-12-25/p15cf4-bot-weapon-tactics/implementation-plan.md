# P15cf.4: Bots fight by the weapon they hold: implementation plan

Follows `description.txt` and `architecture-design.md` (decisions D4.1 to D4.9). Approved in advance by the human (2026-12-23, "Approve. I only care about the final result"; the P15cf approval gates are delegated to the main session). No description change needed; no deviation from the design that changes a decided behaviour.

## Branches / PRs

- Fork `redplane/PrimeXT`: `tf/p15cf4-bot-weapon-tactics` from `tf-base-330`, PR into `master`, tag `tf-base-331`.
- `hl`: `features/p15cf4-bot-weapon-tactics` from `main` (after #381): gitlink bump of `game/primext` to the merge of the fork PR, this plan, evidence, task folder (description, design).

## Changes (fork, `game/primext/`)

- New `game_shared/bot/tf_bot_weapon_tactics.{h,cpp}` (pure, both DLLs): `BandFor` (8 m / 30 m, 0.5 m hysteresis), `KindOf`, `WantedMode`, `ZoomWant`, `CloseInTargetU`, `ApproachFor`, `FireWhileClosing`, names.
- `game_shared/bot/tf_bot_combat.{h,cpp}`: `FireInput::zoomWant` (default -1 = today's `kZoomDist` rule); `DecideFire` uses it. No existing test changes.
- New `server/bot/tf_bot_tactics_run.cpp`: `CTfBot::WantTriggerMode` (the weapon's own `IN_ALT1` switch; no press while the weapon is deploying or reloading, retry 0.6 s, give up 1.5 s, cooldown 3 s), `CloseInStep` (cover to cover over the waypoint graph, rush over the last 4 m, hold at 5 m / 10 m, resume 2 m beyond, stuck after 3 s without 32 u of progress), `PickCoverHop`, `WalkAtEnemy`, `TacticsLog`.
- `server/bot/tf_bot.h`: `TacticsNow` (read by the tests), members, test-only `TestResetTactics`.
- `server/bot/tf_bot_brain.cpp` `FightStep`: band, kind, wanted mode / `WantTriggerMode`, the shot rules follow the weapon's real mode, `zoomWant`, short bursts (2-3 rounds) for an auto-only rifle, D4.7 no spray beyond the useful range while closing, `CloseInStep` before the 6 s duel advance, tactics log.
- `server/bot/tf_bot_manager.cpp`: test-build cvar `tf_dev_bot_tactics_log`, registration of the test command.
- New `server/bot/tf_bot_tactics_test.cpp` (test build): `tf_test_bottactics <bot#> <target#> setup|place|reset|check|status`.
- `client/tf_bot_selftest.cpp`: `TestRangeBands`, `TestWeaponKinds`, `TestWantedMode`, `TestZoomWant`, `TestCloseIn`, `TestFireWhileClosing`.
- `TACTICAL_FORCE.md`: "Bot weapon tactics (P15cf.4)".

No FGD change (no weapon added), no loadout, ballistics, back-weapon or ground rows (no weapon added). No database, no environment variable. `TestNavSourcePriority` is untouched (waypoints still win: the hop nodes and walks use the same graph the bot already uses; evidence runs on `de_dust2_cz`, which has a `.pwf`).

## Tests

Self-test `tf_bot_selftest` (new): band boundaries and hysteresis both ways, kind per registry row, wanted mode per kind / band / mask (FAMAS, M4A1, auto-only, semi-only, SMG, pistol, shotgun, sniper, AUG), zoom want and `DecideFire` with `zoomWant` 1 / 0 / -1, close-in targets and `ApproachFor` rows, fire-while-closing limits.
In-game `tf_test_bottactics` (test build, MP, `de_dust2_cz`): FAMAS burst at medium and auto at close, M4A1 semi / auto, AWP zoomed at medium and unzoomed at 5 m, M3 ends within 5.6 m, MP5 within 10.6 m, M3 vs an unreachable (hanging) target gives `move=stuck` and still fires.

## Existing tests touched

None.

## Evidence (`plans/.../p15cf4-bot-weapon-tactics/evidence/`)

Self-test output, `tf_test_bottactics` lines with the `TFBOT tactics` / `TFBOT firemode` / `TFBOT closein` logs, screenshots (shotgun and SMG bot closing in, rifle bot mode, sniper zoomed and hip), the real-build smoke run.
