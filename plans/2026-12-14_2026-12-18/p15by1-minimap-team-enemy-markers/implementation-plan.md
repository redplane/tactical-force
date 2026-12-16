# P15by.1 implementation plan (developer)

Task: minimap teammate/enemy markers + bot shot news. Design: `architecture-design.md` (approved 2026-12-17, D1..D20). Status: **PLAN, awaiting human approval; no production code written.**

## 1. Branch / PR plan

1. Fork `redplane/PrimeXT` (`game/primext`): branch `tf/p15by1-minimap-team-enemy-markers` from tag `tf-base-267` (the worktree submodule is at `tf-base-266`; fetch tags and branch from 267). PR into `master`, merge, tag `tf-base-268` (or next free).
2. `hl`: branch `features/p15by1-minimap-team-enemy-markers` (the worktree branch is `worktree-agent-a09be27318de2200e`; rename or push to the convention name before the PR). Contains the gitlink bump to the new tag, this task folder (`implementation-plan.md`, `evidence/`). PR into `main`, ready for review.
3. No engine, mainui, menu, content or `tf_version.h` change. No database, no env var, no README change. No FGD / loadout / ballistics / back-weapon / ground row (no weapon is added).

## 2. Changes (all paths under `game/primext/`)

New:
- `game_shared/tf_radar_rules.h`, `game_shared/tf_radar_rules.cpp`: pure rules of design section 4 (`PolicyFor`, `RelationOf`, `HearRangeUnits`, `ShotIsHeard`, `FlashBlocksHearing`, `Hears`, `HearResultName`, `StateName`, `RevealBook`) plus the bot helpers of 10.3 (`BotGetsShotNews`, `ShareShotNews`). No engine calls.

Changed:
- `client/CMakeLists.txt`, `server/CMakeLists.txt`: add `game_shared/tf_radar_rules.cpp`.
- `server/tf_radar.h`: `TFRADAR_FLAG_LASTKNOWN (1<<6)`, `TFRadar_OnPlayerShot`, `TFRadar_OnPlayerSpawn`, `TFRadar_OnPlayerDisconnect`, `tf_radar_server::IsFlashed`.
- `server/tf_radar.cpp`: split members / receivers (bots included); `PolicyFor` gate; teammates via `RelationOf`; remove the MP player sight-spotting loop (keep SP monster loop and P15i bomb-carrier test); `RevealBook` per tick -> `SPOTTED|LASTKNOWN` entries at the firing position; dead receiver gets no player entries; cvars `tf_radar_shot_hear_range_m` (25, 0..200) and `tf_radar_reveal_hold` (3, 0..10) in `TFRadar_RegisterCvars`; `static_assert` against `tf_grenade::kInchesPerMeter`; logs `TFRADARREVEAL`, `TFRADARPOLICY` (both builds); bot calls to `OnShotHeard` for bot hearers and bot teammates (D15, D20); test-build: `tf_dev_radar_log`, `tf_test_radar ... enemy_lastknown`, `tf_test_radar_shot`, `tf_test_radar_audit` (per-client last list kept in the test build).
- `server/server_weapon_layer_impl.cpp`: `FireBullets` calls `TFRadar_OnPlayerShot( m_pWeapon->m_pPlayer )` before `TF_FireBullets`.
- `server/player.h`, `server/player.cpp`: fields `m_flTfFlashAt/Img/T`; `TF_ApplyFlash` (line ~5328) records them with `tf_flashbang::NewFlashWins`; `Spawn` resets them and calls `TFRadar_OnPlayerSpawn( this )`.
- `server/client.cpp`: `ClientDisconnect` calls `TFRadar_OnPlayerDisconnect( pEdict )`.
- `client/minimap_markers.h/.cpp`: `MinimapMarker::lastKnown`, `kTeammateRgb`, `kEnemyRgb`, `Collect` keeps the message origin for `SPOTTED|LASTKNOWN` (never the PVS origin), `TFRADARRX players` log (developer 1).
- `client/hud_minimap.cpp`: red enemy diamond, named colour constants, comment update.
- Bots: `game_shared/bot/tf_bot_knowledge.h/.cpp` (`kRadarShotFresh` 3.0, `Server`-note-does-not-replace-fresh-`Radar` rule, `FreshShotNews`); `server/bot/tf_bot_manager.h/.cpp` (`OnShotHeard`, `TFBOT shot-heard` log, test `tf_test_bot_shotnews`); `server/bot/tf_bot_perception.cpp` (pre-aim override); `server/bot/tf_bot_brain.cpp` (fresh shot news before the `Best` news, skips the 4 s wait, re-targets a running hunt, mission/fighting gates kept).
- `client/minimap_selftest.cpp`, `client/tf_bot_selftest.cpp`: new tests (section 3). No existing test edited.
- `TACTICAL_FORCE.md`: Radar section (flag 64, members incl. bots, policy per game play, no sight reveal of players, heard-shot rule, hold, cvars, colours, test commands, logs); P15i line orange -> red; bot knowledge contract gains the `Radar` source and the `Server`/`Radar` note rule.

Order of work (each step compiles): (1) rules module + its tests; (2) client markers/draw + tests; (3) server flash fields, radar rewrite, hooks; (4) bot knowledge + tests; (5) bot manager/perception/brain; (6) docs; (7) evidence runs in a worktree-own dist.

## 3. Test cases (test build, `#ifdef TF_DEV_TESTS`)

`client/minimap_selftest.cpp` (`tf_minimap_selftest`), new functions exactly as design 6.1 and 10.4:
- `TestRadarPolicy` (MP+teams; MP no teams; SP; coop without / with teams).
- `TestRadarRelation` (same, different, Unassigned either/both, out of range).
- `TestHearRange` (25 -> 984.25, 0, negative).
- `TestHears` (20 m, exactly 984.25 u, 30 m, dead, flashed, teammate, Unassigned, self, suppressed, range 0, 3D distance, `ShotIsHeard`, four `FlashBlocksHearing` combinations).
- `TestRevealBookShot` (scenario S/A/B/C/D/E, returns 1, results array).
- `TestRevealBookHold` (+0, +3.0 heard, +3.01 hidden; restart from new position; non-hearing second shot does not refresh; hold 0; future record; `Forget` as shooter and hearer; `Reset`; indices 0, 33, -1 with no out-of-bounds write).
- `TestParseRadarLastKnown` (LASTKNOWN enemy keeps message origin; SPOTTED alone false; TEAMMATE|LASTKNOWN stays teammate, false; bit 7 and unknown bits ignored).
- `TestMarkerColours`.
- `TestBotShotNews` (bot-only scenario; `BotGetsShotNews` true only for heardEnemies && Heard).
- `TestShareShotNews` (hearer + far teammate both told = 2; flashed, dead, shooter's team, nobody hears, human-only hearer, two hearers once each, Unassigned).

`client/tf_bot_selftest.cpp`: `TestShotNewsMemory` (Radar kept against Server notes at 10.1/12.9/13.0; replaced at 13.01; never `CanAimAt`; fresh `Seen` replaces; second Radar note restarts) and `TestFreshShotNews` (empty/other sources none; newest of two; none at 3.01 s; none when `time <= after`, incl. equal).

Branch coverage: each `if`/`switch` case of the new pure functions is hit by the above; server-only glue (`IsFlashed`, hooks, brain branch) is covered by the live test-build commands `tf_test_radar_audit`, `tf_test_radar_shot`, `tf_test_bot_shotnews` (PASS/FAIL lines) and the evidence runs. Not unit-testable (engine calls): `CTFRadar::Think` send path, `TF_ApplyFlash` field recording; covered by audit + evidence.

## 4. Existing tests touched

None (design 6.2). Must still pass unchanged: `tf_minimap_selftest`, `tf_bomb_selftest`, `tf_mode_selftest`, `tf_bot_selftest`, `tf_grenade_selftest`.

## 5. Database / env vars

No schema change, no DB diagram. No new environment variables. New server cvars only (`tf_radar_shot_hear_range_m`, `tf_radar_reveal_hold`; test build `tf_dev_radar_log`).

## 6. Verification and evidence

Test build `scripts\build-game.bat x64 test` then real build `scripts\build-game.bat x64`, both clean; the five self-test suites 0 FAIL; evidence runs 6.3 (1-9) and 10.6 (1-7) from the design, in the worktree's own dist, with `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `scripts\run.bat` at 1600x900, never touching the human's `dist\x64` or game; screenshots checked by eye, kept small, stored in `evidence/`; real-build smoke run (SP map + listen server with bots in TDM, no `Host_Error`). No linter exists.

## 7. Risks / points to flag during implementation

- Hearer distance uses origins (design D6); fine.
- `Memory::Note` rule (D17) is a behaviour change to a shared bot function; guarded by new tests only, existing cases verified not to cover Server-over-Radar.
- `tf_base` gitlink in this worktree is 266 while 267 exists: branch from the tag explicitly.
- Worktree branch name differs from the convention `features/...`; I will create/push the conventional branch name before the PR unless told otherwise.

## Result (implemented 2026-12-17)

- Fork PR: redplane/PrimeXT#268 (merged, tag `tf-base-268`, commit `ebf001f7`). hl PR bumps the gitlink.
- Deviations from the plan, all small:
  - `tf_test_bot_shotnews` is registered in `server/tf_radar.cpp` (test build) instead of `tf_bot_manager.cpp`, next to the other radar test commands (it needs the same hearing helpers). It reports the bot's `Radar` entry and action; it does not print the pre-aim target (the walking and turning is shown by `tf_dev_bot_info` samples).
  - `tf_test_radar_audit` accepts a record that is newer than the last sent list (a shot between two 5 Hz sends), as the audit runs between sends.
  - The bomb-carrier sight test (P15i) uses the receivers (humans) as viewers, exactly as before; a spotted enemy player is sent only as the carrier with the bomb flags (a Special Force client), never as a plain diamond.
- Self-tests (test build): `tf_minimap_selftest` 183 passed 0 failed, `tf_bot_selftest` 993/0, `tf_bomb_selftest` 316/0, `tf_mode_selftest` 240/0, `tf_grenade_selftest` 181/0 (`evidence/extract-selftest.txt`). No existing test changed.
- Builds: `build-game.bat x64 test` and `build-game.bat x64` clean.
- Evidence (cfgs and log extracts in `evidence/`, small minimap crops in `evidence/shots/`; full screenshots under `.tools/shots/p15by1`, not committed):
  - TDM with bots (`tdm20`): enemy at 19.9 m behind a wall: `result=heard`, red diamond at the firing position (`shots/tdm-20m-heard-red-diamond.png`), `state=hidden why=expired` after 3 s; enemy at 30.1 m: `result=far`, no marker (`shots/tdm-30m-no-marker.png`); blue teammate dots (`shots/tdm-before-blue-dots.png`); `tf_test_radar_audit` PASS every time.
  - Per hearer, two human clients (`twoclient_*`): host at 19.9 m `heard`, the second client at 73.6 m `far`, its minimap log shows `enemies=0`; audit PASS 12 checks on both.
  - Flashed human hearer (`human_flash_dead`): 23 shots while flashed `result=flashed`, the marker from before expires at 3 s and does not come back, the first shot after the ringing ends `heard`; dead human: `result=dead`, `players teammates=0 enemies=0`, audit PASS.
  - FFA (`ffa`): `TFRADARPOLICY mode=free-for-all teammates=0 enemies=0`, a bot 11 m away draws nothing (`shots/ffa-no-markers.png`), no `shot-heard`. SP (`sp`): an NPC is a red diamond (`shots/sp-npc-red-diamond.png`).
  - Team rounds, bomb defuse (`rounds`): 4 enemy bots within 4 to 17 m: bots with a mission role log `action=mission`, the bot with no role `action=hunt`. C4 square next to a red diamond (`shots/c4-square-next-to-red-diamond.png`): legible (square vs diamond, dark outline); kept as decided, yellow stays the fallback if the human dislikes it.
  - Bots (`bot20`, `botflash`, `human_hearer_only`): human fires an AK-47 at 19.9 m (wall between): `shot-heard slot=2 via=heard action=hunt`; the enemy teammate at 32.7 m `via=team:2`; both walk toward the firing position and face it (view-yaw samples); a 30 m or a flashed bot hears nothing; a flashed bot teammate is not told; a human hearer alone tells no bot (assumptions A-HUMANHEARER and A-FLASHEDMATE confirmed, nothing contradicted them).
  - Real build smoke (`real_sp`, `real_mp`): SP map and a 10-player TDM with 8 bots, no `Host_Error`; `TFRADARREVEAL state=heard` and `TFRADARRX players ... enemies=1` seen, `shot-heard` lines from the bots.
- Not done: nothing skipped. The `fy_dust_c11` map is not imported on this machine, so the Default game play was run on `de_dust2_cz` (bomb defuse). A round restart `why=spawn` line was not captured; `TFRADARREVEAL ... why=death` (receiver and target) and `expired` were.
