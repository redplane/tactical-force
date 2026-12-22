# P15cd.4: In Free For All a shooter within 25 m shows on the minimap: implementation plan

Developer, 2026-12-22. The design is confirmed and the human approved everything on 2026-12-22 ("Approve all": the `TestRadarPolicy` / `TestBotShotNews` changes, Q4.1 classic gets it too, Q4.2 bots learn the shooter), so the plan goes straight into implementation (pre-authorized).
Fork branch `tf/p15cd4-ffa-minimap-shooters` from `tf-base-317`; hl branch `features/p15cd4-ffa-minimap-shooters`. Multiplayer only (single-player unchanged).

## Changes (fork `redplane/PrimeXT`)

- `game_shared/tf_radar_rules.{h,cpp}`: `Policy::everyoneEnemy` (multiplayer without teams and not coop: heard enemies on, teammates and monsters off, everyone-enemy on; every other policy as before), `RelationIn`, the trailing `everyoneEnemy` flag of `Hears` and `RevealBook::NoteShot` (the team checks Unassigned / Teammate are skipped; Self, Dead, Suppressed, Far, Flashed apply in the same order).
- `server/tf_radar.{h,cpp}`: `OnShot` passes the flag to `NoteShot`; the send loop gives a living receiver his heard enemies when `heardEnemies && alive && ( teamed || everyoneEnemy )` and tests the enemy with `RelationIn`; the log line `TFRADARPOLICY` gains `everyone=<0|1>`; the dev audit and `tf_test_bot_shotnews` use `RelationIn` and the flag. No client change (the client draws the enemy entries it is sent), no wire change (the frozen firing position only: anti-wallhack P13q unchanged).
- Docs: `game/primext/TACTICAL_FORCE.md` (the minimap section), hl `CLAUDE.md` and the three agent wiring blocks (convention bullet).
- No cvar (the range and hold cvars are shared), environment variable or database change.

## Tests (`client/minimap_selftest.cpp`, `tf_minimap_selftest`)

`TestRadarPolicy` (changed), new `TestRelationIn`, `TestHearsEveryoneEnemy`, `TestRevealBookFfa`; `TestBotShotNews` (changed: news under the FFA policy), `TestShareShotNews` (FFA: only the hearing bot is told).

## Existing tests touched (approved 2026-12-22)

`TestRadarPolicy` "MP without teams (FFA, classic) -> nothing" (now heard enemies + everyone-enemy), `TestBotShotNews` "no news under the FFA / classic and SP policies" (now FFA news, SP none).

## Evidence

Test build (`TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, own dist): `tf_minimap_selftest`; FFA, classic and TDM runs with bots placed 20 m and 30 m from the host (`tf_test_radar_shot`, `tf_test_radar_audit`, `tf_test_bot_shotnews`, `TFRADAR*` lines), a near / far minimap screenshot pair; real-build smoke runs.

## Result (2026-12-22)

- Fork PR https://github.com/redplane/PrimeXT/pull/318 merged, tag `tf-base-318`.
- `tf_minimap_selftest`: 199 passed, 3 failed. The 3 failures are the existing HUD-font checks ("badge font matched the engine HUD font", "live glyph A / B"), which also fail in the earlier evidence logs of other tasks when the game runs unfocused (`plans/2026-11-30_2026-12-04/p14v-ak47/evidence/sp-testbuild-engine.log`); every radar check, new and changed, passes.
- FFA (`evidence/ffa.log`): `TFRADARPOLICY mode=free-for-all teammates=0 enemies=1 monsters=0 everyone=1`; a shooter 20 m away: `result=heard`, `TFRADARREVEAL hearer=1 target=2 state=heard why=shot`, then `state=hidden why=expired` after the 3 s hold; a shooter 30 m away: `result=far`; `tf_test_radar_audit` PASS (5 checks) three times; `tf_test_bot_shotnews 3 2` PASS (`entry=radar action=hunt`: the bot learns the firing position). Screenshots: `ffa-minimap-shooter-near-8m-red-marker.png` (red frozen diamond 8 m ahead) and `ffa-minimap-shooter-far-30m-no-marker.png` (no marker).
- Classic (`evidence/classic.log`): `everyone=1`, audit PASS, bot shot news PASS. TDM (`evidence/tdm.log`): `teammates=1 enemies=1 everyone=0`, audit PASS (6 checks), unchanged. Single-player: policy unchanged (monsters only, pinned by `TestRadarPolicy`; no live single-player radar run was done for this task).
- Not shown live: a flashed hearer (`result=flashed`; pinned by `TestHearsEveryoneEnemy`), the shooter dying within the 3 s hold (the loop requires a living target; the classic log shows `hidden why=death`).
- Real-build smoke runs: SP `smoke-map.bat de_dust2_cz` (logcheck OK), MP FFA with bots: no `Host_Error`.
