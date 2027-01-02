# Implementation plan - 105. P15dd.3 The AWP without a scope, with the ACOG

Status: PLAN ONLY, awaiting the human's approval. Design: `architecture-design.md` (approved 2027-01-02), goal `../awp-acog-crosshair-p15dd/goal.md`.

## Branch / PR plan
- PrimeXT: `tf/p15dd3-awp-acog` from the latest `tf-base-N` (tf-base-511 today; re-check at start), PR into the fork's `master`, merge, tag the next free `tf-base-N+1`.
- hl: `features/p15dd3-awp-acog` from `main`: `content/tactical-force/data/weapons/weapon_awp.json`, this plan's evidence notes, the `game/primext` gitlink bump. Note: hl `main` HEAD currently has the gitlink at `b434efd5` (tf-base-508 era); the coordinator said 4a64a615 (103/104 merged). I will rebase on the main that holds the 103/104 bump before starting and stop if the gitlink is older than tf-base-511.
- Worktree `D:\big-projects\hl-p15dd3` (own dist, `git submodule update --init --recursive` in `game/primext/external/mainui_cpp`, dev assets imported, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`). Never the human's `dist\x64`. At the end check `.git/modules/game/primext/config` `core.worktree` is `../../../../game/primext`.

## Changes (exact files)
PrimeXT (`game/primext/`):
1. `game_shared/weapons/awp.h`, `awp.cpp`: `CAWPWeaponContext` derives from `CBasePlayerGun` (M4A1 pattern); `PrecacheMountZoom()`; `SecondaryAttack` = `MountedScopeSecondary()`; no `ScopedShot` / `ScopedReload` / `ScopedDeploy` / resume; shot mode = `AccuracyModeFor( WEAPON_AWP, ScopeItem(), false, IsMountZoomed() )`; `ItemPostFrameBegin` = `UpdateKick()` + base; `WriteNetExtra`/`ReadNetExtra` kick only (`iuser3` no longer written); drop the `tf_scoped_weapon.h` include and `ZoomResume` / `DecideZoomResume` aliases; constants `AWP_WEIGHT_KG 6.5`, `AWP_ZOOM_*_ACC`, `AWP_ZOOM_WORST_*_ACC`, `AWP_UNSCOPED_ADD 0.025`.
2. `game_shared/weapons/tf_scope.h/.cpp`: remove the AWP row from `kScopes`; add `TierFollowsZoom( int, ItemId )` (table `{ WEAPON_AWP }`); `AccuracyMode` and `AccuracyModeFor` use it.
3. `game_shared/weapons/tf_accuracy.h/.cpp`: rename `kAWPBest/Worst` to `kSniperScopeBest/Worst` (Scout keeps them); new AWP Settle profile from the Q1 constants; `kAWPNpc` + `NpcProfile( int )`.
4. `game_shared/weapons/tf_weapon_attach.cpp`: `kSupport` + `{ "weapon_awp", ItemId::Acog }` (seven rows; header comment).
5. `game_shared/weapons/tf_gun_weapon.h/.cpp`: `CanZoomNow()`.
6. `game_shared/weapons/tf_speed.h`: comment only (`kAwpCalibrationWeightKg` stays 7.0).
7. `server/weapons/weapon_awp.cpp` (drop the AWP-row zoom-sound precache), `server/npc/npc_human.cpp` (4 `GetProfile` -> `NpcProfile`), `server/bot/tf_bot_brain.cpp` and `server/bot/tf_bot_ghost_run.cpp` (`in.scoped = gunCtx && gunCtx->CanZoomNow()`), `server/bot/tf_bot_attack_run.cpp` (long-hall right-button press only when `CanZoomNow()`; `TFBOTH hall` gains `zoom=0|1`), `client/events/awp_fire_event.cpp` (comment).
8. Test build only: `server/tf_attach_test.cpp` AWP stage; bot stage for a Default AWP beyond `kZoomDist`.
hl:
9. `content/tactical-force/data/weapons/weapon_awp.json`: `backWeapon` slot 0 and `ground` re-fitted; new `mounts.scope` `view` and `player` rows.
10. `scripts\import-dev-assets.bat`: the existing `call :skin awp` already installs `build_awp`; I verify it (models, hash rows) and only touch it if it does not. No model is committed.
11. The `game/primext` gitlink. No FGD change (no new weapon), no new catalogue / magazine / ballistics / armour rows (the AWP already has them), no `tf_version.h` change, no DB, no env vars, no README change.

## Models and fit (AC1, AC2)
- Import `build_awp` models into the worktree dist; verify with the self-tests that v_awp holds the 11 names and both models have attachment 6 `scope_mount`. The models are read-only; if wrong (for example the p_ `scope_mount` orientation) I stop and report it for the designer.
- Fit by eye on screenshots, judged side by side against a reference before calling done: back (`tf_dev_backweapon_start awp`, `_ofs/_ang`, `_print save`; right side and behind-right, standing), ground (`tf_dev_groundweapon_start awp save`; standing and close side view), ACOG mounts (`tf_dev_attach_id 18`, `_row`, `_ofs`, `_ang`, `tf_dev_attach_print save`; first person, third person, back, floor; ACOG seated on the rail at true size). Screenshots stay out of git.

## Test cases (all test build, `TF_DEV_TESTS`)
Changed existing tests (all approved by the human 2027-01-02, listed in the design table):
- `client/scope_selftest.cpp`: AWP scope row removed; mode tests (`AccuracyMode( AWP, *, false )` = Secondary, `( AWP, *, true )` = Primary, `AccuracyModeFor( AWP, Acog, false, true )` = Primary, `( M4A1, Acog, false, true )` = Primary, `( M4A1, Acog, true, false )` = Secondary); AWP kick-only `WriteNetExtra`; P15k / P15v zoom-resume and chamber-reload checks moved to the Scout or kept without FOV.
- `client/tf_accuracy_selftest.cpp` `TestAWP`: the Q1 table (settled stand / duck / move, right after a shot stand / duck / move, air, zoomed and not); check that the Scout equals the old `kSniperScopeBest/Worst` values and `NpcProfile( WEAPON_AWP )` equals the old AWP profile (D8).
- `client/tf_weapons_selftest.cpp`: AWP 6.5 kg, 123.2 u/s, ACOG 121.5 / 103.2; "every sniper rifle has a scope row or takes a Scope item".
- `client/tf_weapon_attach_selftest.cpp`: "six" -> seven, AWP in the table, pool has seven ACOG variants.
- `tf_trigger_selftest`, `tf_killcam_selftest`, `tf_bot_selftest`, `server/tf_ghost_test.cpp`, `server/tf_zombie_test.cpp`: every check that zooms the AWP or reads its `Scope()` / `m_fResumeZoom` moves to the Scout or an ACOG AWP (grep `WEAPON_AWP`).
- `tf_scope_selftest` after task 104 (state on master): three new failures, AR-10 / Dragunov / Scout zoomed-speed values still expecting the old fixed extra (for example "AR-10: GetSpeedPenalty is 56.2 while zoomed (91.3 u/s)"). I update them to the approved 0.85 rule (`tf_speed` zoomed speed = unzoomed x 0.85, floor 68.75); this is within the approved changes (104's decision) and I list it in the PR. I touch no other expectation.

New tests:
- `TestAwpMountedScope()` (scope_selftest, client-layer harness): Default AWP right button leaves FOV 0, no log; ACOG AWP right button FOV 55, `ScopeFor` == AUG row (pointer); shot keeps FOV 55; reload start, holster start, holster drop it; `WriteNetExtra` kick only.
- `TierFollowsZoom` branches (own row, table weapon, item row, none), both mode functions.
- Attach: `Supports( "weapon_awp", Acog )`, `TestAttachModelsInstalled` / `TestAttachMountRows` / `TestMigratedModelsComplete` cover the AWP once the row is in; `TestWeaponDataFiles` for the new json.
- Server `tf_test_attach` AWP stage (give ACOG AWP, zoom, shoot, drop, pick up by another player, SP save / load) printing `TFATTACH` / `TFSCOPE`; `tf_test_gungame botguns` reports both AWP variants (`zoomed=0` for Default); a bot stage: Default AWP at a target beyond `kZoomDist` fires with no `HoldWhy::Zoom` (`TFBOTREACT`); long-hall `TFBOTH hall ... zoom=` with both variants.

## Self-test state: pre-existing failures
Pre-existing failures that also fail on unchanged code: AWP and Scout reload ammo, Serbu context, a registry HUD slot clash, shield idle, the ACOG `scope_mount` bone check. I re-run them in the new worktree with dev assets imported before any code change, record the baseline, and report which are real. I fix those this task touches (AWP reload ammo; the `scope_mount` bone check, which the new AWP models and the AWP table row affect) and list the rest untouched in the PR.

## Evidence (SP and MP, per the design)
Clean x64 real and test builds; self-tests; `tf_test_attach` AWP stage; SP: variants page Create/Equip, zoom, save / load, drop / pick-up; MP listen server with a second client: same plus bots (Default/ACOG draw, long hall), Gun game roll ("New weapon: AWP (ACOG)"), spectator / kill cam drawing; real-build smoke run with no `Host_Error`. The full acceptance set is task 106.

## Existing tests touched
Yes, exactly the approved list above (plus the 104 zoomed-speed expectations). None are edited beyond it.

## Database / env
No schema change, no new environment variables.

## Result (developer, 2027-01-02)
- PRs: PrimeXT #513 (`tf/p15dd3-awp-acog`, 2 commits, not merged, no tag), hl #579 (`features/p15dd3-awp-acog`: `weapon_awp.json` and the gitlink at the PrimeXT branch head). Not merged: the human's decision that the designer shrinks `v_awp.mdl` (ACOG looks too small) leaves `mounts.scope.view` (provisional -10 u on x) and the first-person video open.
- Tests (test build, loaded map): scope 179/0, accuracy 416/0, weapons 1313/0, trigger 997/0, killcam 346/0, npc 374/0, player_anim 199/0, weapon_anim 199/0, crosshair 222/0, bot 2778/0, loadout 659/0, attach 123/4 (MP7 p_ has no scope_mount bone in this install: 3 checks; the AWP view row is not a nudge: 1 check).
- Tests changed beyond the approved list (flagged in the PR): P13l AWP back-row fixture, AWP shoot_empty fallback (0.5429 s), TestDevHold AWP line, ReplayScoped AWP lines, the AR-10 / Dragunov / Scout zoomed speeds.
- Rows: back `[12.7, -46.7, -52.5] / [19.7, 30.6, -74.7]` (`tf_dev_backweapon_fit awp 0.3`, gap 0.30), ground `[-7.5, -49.8, 51.6] / [-2.0, -5.4, -171.2]` (automatic row), mounts player zero (seat top -0.03 u), view `[-10, 0, 0]` provisional.
- Evidence logs: Default AWP 123.15 u/s, right button does nothing (`stage=zoom off pass=1`); ACOG AWP FOV 55 zoom, stays zoomed after a shot, 103.25 u/s zoomed; `attach-awp` pass (wire v6, drop and bot pick-up keep the ACOG, AK-47 ACOG refused); pool n=7; a bot drew the ACOG AWP and zoomed for a medium-range shot (`why-held=zoom`, `zoom=1`). Real build: clean, smoke on de_dust2_cz logcheck OK.
