# P15ce.3: The final kill cam shows the victim the spectator was watching: implementation plan

Developer, 2026-12-22. Design APPROVED, plans pre-approved by the human ("Go with your suggestions"): straight into implementation.
Fork branch `tf/p15ce3-final-killcam-spectated-victim` from `tf-base-319`; hl branch `features/p15ce3-final-killcam-spectated-victim`.

## Changes (fork `redplane/PrimeXT`)

- `game_shared/tf_spectate_rules.{h,cpp}`: `HideWatchedBody( watchesInEye, killcamActive )` = `watchesInEye && !killcamActive`.
- `client/entity.cpp`: `HUD_AddEntity` hides the watched player only when `HideWatchedBody( WatchesInEye( index ), tf_killcam_client::Active())`.
- `client/tf_killcam_client.cpp` (test build only): `TFKILLCAM client puppet-skip slot=<n> why=no-model` once per replay and slot; a per-slot drawn counter and `TFKILLCAM client puppet slot=<n> drawn=<frames> victim=<0|1>` at the end of a replay.
- `server/tf_killcam_server.cpp` (test build only): stage `tf_test_killcam finalspec`.
- `TACTICAL_FORCE.md`: kill cam section bullet.
- No weapon, FGD, catalogue, cvar, env var or database change.

## Tests

- `client/tf_spectate_selftest.cpp` `TestHideWatchedBody`: (true,false) hidden; (true,true) drawn; (false,*) never hidden.
- Stage `finalspec` (server, test build): a dead human spectating a living bot V of his team in first person, an enemy bot K, every other living player killed, then K kills V (the round-winning kill); the client must log `TFKILLCAM client puppet slot=<V> drawn=<n> victim=1` with n > 0 (read from the same engine.log in a listen server).

## Existing tests touched

None.

## Evidence

Test build, scratch `TF_LOADOUT_DIR`: `tf_spectate_selftest`; listen server `de_dust2_cz` with bots: `tf_test_spectate setup` then `finalspec`; screenshots of the final kill cam with the victim drawn; a personal kill cam screenshot (unchanged); real-build smoke run SP and MP.

## Result (2026-12-22)

- `tf_spectate_selftest` 43 passed / 0 failed (3 new checks in `TestHideWatchedBody`).
- Stage `finalspec` (listen server `de_dust2_cz`, host dead and watching a bot of his team in first person, 3 bots; the stage holds the killer bot 250 u in front of the watched bot for 2.5 s, kills every other player, then the round-winning kill): the final kill cam starts and the client logs `TFKILLCAM client puppet slot=3 drawn=230 victim=1` (`evidence/after-engine.log`); `checkfinal` ok. Screenshot `evidence/after-victim-drawn.jpg`: the victim is drawn (collapsing) with his marker.
- Before (the old filter put back for one run): the same stage logs no `drawn` line for the victim and the screenshot shows only the marker on an empty doorway (`evidence/before-victim-missing.jpg`, `before-engine.log`): the reported bug reproduced.
- Deviations: the drawn counter counts the puppets that pass both `HUD_AddEntity` filters (`tf_killcam_client::NotePuppetPassed`), because `CL_CreateVisibleEntity`'s return value is false for a visible puppet under the PrimeXT renderer; the stage's expectation (drawn > 0) is read from the client line in the same engine.log, the server cannot see it. The personal kill cam screenshot of the design was not retaken (the code path of a personal kill cam, where the local player is the victim and is not watched, is untouched).
- Real build smoke: SP `smoke-map.bat de_dust2_cz` logcheck OK, MP with 3 bots no `Host_Error`.
