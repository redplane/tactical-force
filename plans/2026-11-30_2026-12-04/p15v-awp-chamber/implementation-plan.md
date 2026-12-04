# P15v implementation plan (for the record; pre-approved by the human 2026-12-04, no approval stop)

Design: `architecture-design.md` (unblocked 2026-12-04: Q-V1 yes, Q-V2 yes, Q-V3 accepted).

## Changes
Fork `redplane/PrimeXT`, branch `tf/p15v-awp-chamber` from `tf-base-141`, PR into `master`, tag `tf-base-142`:
- `game_shared/weapons/awp.h`: `AWP_CHAMBER true`, file header comment.
- `game_shared/weapons/awp.cpp`: `Reload` comment only.
- `game_shared/weapons/tf_reload.h`: `kDefaultCanChamberRound = true`.
- `game_shared/weapons/m3.h`, `xm1014.h`, `colt_python.h`: comments only (values stay false).
- `client/tf_weapons_selftest.cpp`: existing checks changed to the new values (default, AWP constants, AWP reload math); new `TestChamberRule`.
- `client/scope_selftest.cpp`: new `TestAWPChamberReload`.
- `TACTICAL_FORCE.md`: chamber rule, default, AWP examples and zoom note.

hl, branch `features/p15v-awp-chamber` from `main`:
- `game/primext` gitlink bump to `tf-base-142`.
- `CLAUDE.md`, `.claude/agents/{architect,developer,product-owner}.md`: the "Round in the chamber" bullet (the already-made edits, with the AWP sentence updated; the four copies identical).
- `plans/2026-11-30_2026-12-04/features.md`: F11.6 / OQ-F1 new default (human-approved 2026-12-04, P15v).
- `plans/.../p15v-awp-chamber/{architecture-design.md (unblocked), implementation-plan.md, evidence/}`.
No FGD change (no new weapon), no `weapon_awp.json` change, no assets, no database, no environment variable.

## Test cases
- `TestAWP` (changed): `AWP_CHAMBER` true; `ReloadTarget` 5 -> 11, 0 -> 10, 11 -> 11; `RoundsToLoad` 5+30 -> 6, 0+30 -> 10, 10+30 -> 1, 5+3 -> 3, 11+30 -> 0; `CanReload` false at 11 / true at 10 / false without reserve; `ForNewWeapon( 10, 30, 0, 60 )` -> 10 + 30.
- `TestReload` (changed): default is true, USP true.
- `TestChamberRule` (new): one context per registry weapon; false exactly for M3, XM1014, Colt Python, C4; the exception macros; a default Probe chambers.
- `TestAWPChamberReload` (new): 5+30 zoomed, 0+30, 10+30 zoomed, 11+30 zoomed, 5+3, 10+0, bot last round to 10.
- Unchanged and must pass: `TestScopedContext`, `TestScopedZoomAfterLastRound`, accuracy AWP tests.

## Existing tests touched
Three existing check groups (human-approved, Q-V1/Q-V2): the default-chamber static_assert and Check, the AWP constants Check and static_assert, the AWP reload-math Check. None deleted.

## Evidence
Test build SP and MP (listen server + second client + a bot), real-build smoke SP and MP: see `evidence/`.

## Result (2026-12-04)
Fork PR redplane/PrimeXT#143 merged, tag `tf-base-142`. Self-tests (test build): tf_weapons 945/0 (938 before), tf_scope 139/0, accuracy 339/0, bot 379/0, trigger 656/0, all other suites 0 failed (`evidence/log-selftests.txt`).
Evidence (`evidence/`): SP play (`log-play-sp.txt`, `log-play-sp-drop.txt`: fresh 10/30, R at 10 zoomed -> `target=11 load=1` + `zoom=0 (reload)`, R at 11 no TFRELOAD, 5 -> 11, last round zoom resumes then R `target=10`, drop 11 with USP carried and repick keeps 11); MP listen server + second client (`log-play-mp-host.txt`, `-client2`, `log-play-mp2-*`: client 2 reloads 10 -> 11 and 5 -> 11 with HUD 11/23, host drop / client 2 pickup holds 11); bot (`log-play-mp3-bot.txt`: clip 2 and 3 -> 11, clip 0 -> 10); real build smoke SP and MP (`log-real-sp.txt`, `log-real-mp.txt`, no Host_Error). Screenshots: `*.jpg`.
Not verified: a real bot in a natural AWP loadout was driven by test commands (ammo set), not played out in a match; a SyPB-named bot line does not exist (TFRELOAD lines carry no name).
