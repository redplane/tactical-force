# P15cv.3 Rescue or kill half wins - implementation plan

Task 61, feature F42. Design: `architecture-design.md` (final, approved 2026-12-31; the existing self-test changes it lists are approved). Base: PrimeXT `tf-base-468` (task 60 merged).
Branches: PrimeXT `tf/p15cv3-half-wins` (PR into `master`, tag `tf-base-469`), `hl` `features/p15cv3-half-wins` (gitlink bump, plan, evidence). Own worktree and dist (`dist\x64` copied from the main checkout, never used in place).

## Changes (PrimeXT, `game/primext`)

- `game_shared/tf_round_rules.{h,cpp}`: `HostageFirst`, `HostageCounts { total, alive, rescued, dead, target, first }`, `HostageTarget( n )` = ceil( n / 2 ), `DecideHostage` by counts only (the latch first, then elimination, then the clock); `HostageKiller`, `lastKiller`, `lastKilledLed` removed; `Why::HostagesKilled` appended (`hostages-killed`); `LastHostageKilled` / `HostagesDead` stay in the enum (wire numbering) and are never produced.
- `game_shared/tf_hostage_rules.{h,cpp}`: `KillerOf` -> `HostageFragFor( team )` (+1 / -1 / 0); new pure `KnowsHostages( team )` (Special Force 2 and team-less 0; task 62 reuses it); `HudCounts` + `target`, `EncodeCounts` 5 bytes, `kMsgMaxSize` 5, `DecodeHostageMsg` takes 4 or 5 bytes (refuses more); `RoundEndText` three new texts, retired reasons nullptr; `ShowsHostageCounts( mode, phase, localTeam )` false for a Rebel.
- `server/tf_hostage_server.{h,cpp}`: `g_target` (set in `ResetRound` from the hostages created, kept when one is removed) and the `g_first` latch (`OnKilled` / `OnRescued`, `target-late` logged for the second event of a frame); frag by killer team in `OnKilled` (no medal); per-client counts pass (`SendCounts`, `CountsFrame` at 4 Hz, per-slot sent state keyed by edict serial; a Rebel is never sent a message, a team switch re-sends); `SendKilled` only to `KnowsHostages` clients; logs `TFHOSTAGE killed ... frag=`, `target`, `sent counts ... to= team=`, `sent killed ... to= team=`; last-killer name and index removed.
- `server/gamerules/tf_hostage_mode.cpp`: `CountsFrame()` in the mode think, round-end text without a killer name, end log with target / first; test stages `killhalf-rebel|sf|world`, `rescuehalf`, `sametick` (old `lastkill-*` removed), the frag check in the stage report.
- `client/hud_hostage.cpp`, `client/hud.h`, `client/hud_spectate.cpp`: the target, the local team read every frame (a switch to Rebel clears the counters), `ShowsHostageCounts` with the team.
- `client/hud_panels.{h,cpp}`, `client/hud_panels_draw.cpp`: `RESCUED 1 / 2`, `DEAD 1 / 2` (a `suffix` rect in `HostageLayout`, a "/" glyph).

## Tests

- `client/tf_hostage_selftest.cpp`: `TestDecideHostage` (rewritten: N = 1..6 and 12, both latches, elimination rows, the clock, no hostage, no draw, retired reasons never produced), new `TestHostageTarget`, `TestKnowsHostages`, `TestHostageFrag` (replaces `TestHostageKiller`), `TestHostageMsg` (5 bytes, 4-byte compat, 6 refused), `TestHostageEndText`, `TestShowsHostageCounts` (team argument, Rebel never).
- In game (test build `tf_test_hostage`): `killhalf-rebel` / `killhalf-sf` / `killhalf-world` (frag +1 / -1 / 0), `rescuehalf`, `sametick`, `timeout` (existing), natural rounds on one cs_ map with bots; the per-client send log shows no Rebel in a `to=`.

## Existing tests touched

`TestDecideHostage`, `TestHostageKiller` (replaced), `TestHostageMsg`, `TestHostageEndText`, `TestShowsHostageCounts`: each forced by C2, H123, H124 or H129 and approved with the design.

## Not in this task

Minimap (62), Rebel bot targets (63), documents in `CLAUDE.md` / agent blocks / `TACTICAL_FORCE.md` (64). Single-player unchanged.

## Database / environment

None.
