# P15ar implementation plan: Dragunov on the named 11-animation set

Design: `architecture-design.md` (confirmed 2026-12-09; Q1 to Q4 defaults accepted; the six existing self-test edits of its section 6.2 approved).
Template: the AR-10 (P15ab, `ar10.{h,cpp}`), FAMAS (P15am) for the fallback test pattern. Phase: PLAN (no code yet).

## Branches and PRs

1. Fork `redplane/PrimeXT`: branch `tf/p15ar-dragunov-named-anims` from tag `tf-base-178`; PR into `master`; merge; tag `tf-base-179`.
2. `hl`: branch `features/p15ar-dragunov-named-anims` from `main`; bumps `game/primext` to `tf-base-179`; PR into `main` (not stacked).
No `Backport-of` trailer (not an upstream fix). Nothing from `D:\big-projects\tactical-force\skins\build_dragunov` is ever committed.

## Changes

Fork (`game/primext`):
- `game_shared/weapons/dragunov.h`: remove `enum dragunov_e`, `DRAGUNOV_DEPLOY_DELAY`, `DRAGUNOV_IDLE_AFTER_SHOT`, `DRAGUNOV_IDLE_TIME`, the
  `FallbackShootAnimLength` override; add `DRAGUNOV_SHOOT_ANIM_TIME` (kept value), `_SHOOT_EMPTY_`, `_DRAW_`, `_DRAW_INITIAL_`, `_RELOAD_`,
  `_RELOAD_EMPTY_ANIM_TIME`, `DRAGUNOV_NAMED_ANIMS true`, `DRAGUNOV_SHELL_UP/FORWARD/RIGHT` (-8 / 4 / 6 to start); `FallbackAnimLength(Role)` override.
  Gameplay constants and `DRAGUNOV_CHAMBER true` untouched.
- `game_shared/weapons/dragunov.cpp`: `Deploy` (`kFromSet`, no hand-set delays), `PrimaryAttack` (`SendNamedShootAnim( m_iClip == 0 )`, no idle-after-shot),
  `FallbackAnimLength` switch, `Reload` (`DefaultReload( DRAGUNOV_MAX_CLIP, kFromSet, DRAGUNOV_RELOAD_TIME )`), `WeaponIdle` (`NamedWeaponIdle`).
- `game_shared/weapons/tf_weapon_registry.cpp`: Dragunov row gains `DRAGUNOV_NAMED_ANIMS`.
- `client/events/dragunov_fire_event.cpp`: shell origin from `DRAGUNOV_SHELL_*`; stale mirrored-view comment removed. Offsets then tuned by eye (Q4).
- `client/tf_weapons_selftest.cpp`, `client/tf_trigger_selftest.cpp`, `client/tf_weapon_anim_selftest.cpp`: tests below.
- `TACTICAL_FORCE.md`: Dragunov P15ar bullet, corrected reload and last-shot lines, Tests line gains `TestDragunovNamedSet`.

hl:
- `game/primext` gitlink to `tf-base-179`.
- `scripts/import-dev-assets.bat`: `call :skin dragunov` (with the 2026-12-09 P15ar rem) after the `famas-g2` / `mac-10` lines; P13d block comment updated;
  block itself unchanged.
- `README.md`: Dragunov section (human's model on the named set) and the stale move-speed line corrected to 129.9 / 90.6 u/s.
- `plans/.../implementation-plan.md`, `plans/.../evidence/` (logs, screenshots, before/after shell frames).
- Product-owner (not me): P15ar entry in `plans/2026-12-07_2026-12-11/features.md`.

Not changed: p_ model, `weapon_dragunov.json` (back and ground rows exist; none added: not a new weapon), FGD (not a new weapon), loadout catalogue,
`tf_npc_weapon`, `tf_accuracy`, `tf_scope`, server entity, event script.

Database impact: none (no database, no diagram). New environment variables: none (`TF_SKINS_DIR`, `TF_LOADOUT_DIR` already exist).

## Test cases (in-game self-tests of the test build; no unit runner, no endpoints, so no host smoke test)

New:
- `tf_weapon_anim_selftest.cpp` `TestDragunovNamedSet()` (called after `TestScoutNamedSet` in `WeaponAnimSelfTest_f`):
  `UsesNamedAnims()`; `FallbackAnimLength` for each role: Draw, DrawEmpty 32/30; DrawInitial 42/30; Shoot, ShootEmpty 31/30; Reload 73/38;
  ReloadEmpty 102/38; Idle, Holster (default branch) 0. Installed model (SKIP line if absent): draw 1.067, draw_initial 1.4, draw_empty 1.067,
  shoot 1.033, shoot_empty 1.033, reload 1.921, reload_empty 2.684, holster 0.433, holster_empty 0.433 (1 ms), found by label.
- `tf_weapons_selftest.cpp` `TestDragunov`: `DRAGUNOV_NAMED_ANIMS`, `DRAGUNOV_LAST_SHOT_ANIM == -1`, registry `namedAnims`; `DRAGUNOV_SHOOT_EMPTY_ANIM_TIME`
  31/30; `DRAGUNOV_SHELL_*` finite, right offset positive.
- `tf_trigger_selftest.cpp` `TestDragunovContext` (sim, fallback timing): shot sets `m_flShootAnimEnd` = shoot time, reload pressed during it waits;
  first `Deploy` next attack = draw_initial time, second = draw time; tactical reload in reload time to 11, empty reload in reload_empty time to 10
  (both chamber branches).
- `TestMigratedModelsComplete` covers the installed model automatically (registry flag); must not be skipped in the evidence run.

Existing tests touched (approved by the human 2026-12-09, design 6.2; nothing else):
1. `tf_weapons_selftest.cpp:1215` drop `DRAGUNOV_DEPLOY_DELAY` check and message.
2. `tf_weapons_selftest.cpp:1221` index-enum check replaced by the named-set check.
3. `tf_weapons_selftest.cpp:1222` fallback shoot check gains shoot_empty (same value).
4. `tf_trigger_selftest.cpp:2005-2007` `FallbackShootAnimLength(...)` replaced by `FallbackAnimLength( Role )` per role.
5. `tf_trigger_selftest.cpp:2087-2108` `TestDragunovModelLength`: look up shoot / shoot_empty by label, keep SKIP.
6. `tf_weapon_anim_selftest.cpp:534-536` `TestNonMigratedUnchanged`: add `WEAPON_DRAGUNOV` to the migrated list and message.

## Verification and evidence

1. `scripts\build-game.bat x64 test` in a worktree install (never `dist\x64`), `import-dev-assets.bat`, run every `tf_*_selftest`: all green
   (`evidence/log-selftests.txt`).
2. SP (`fy_dust_c11`) and MP (`+maxplayers 4`) play logs with `TF_LOADOUT_DIR` scratch, no mouse capture: draw_initial 3 first draw, shoot 5,
   last round shoot_empty 6 then idle_empty 1, reload 7 (to 11), reload_empty 8 (to 10), holster 9/10 before switching to a carried secondary,
   draw back 2/4, zoom dropped by reload (`log-play-sp.txt`, `log-play-mp.txt`).
3. 1600x900 first-person screenshots: two reload frames with the tilt; shot frame with the shell leaving the port; before / after frames for the
   shell-offset tuning (Q4), checked side by side with the AR-10 frame.
4. Real build (`scripts\build-game.bat x64`) SP and MP smoke: fire, zoom, both reloads, no `Host_Error` (`evidence/real-build-*-smoke.txt`).

Result is a clean x64 test and real build; no lint step exists.

## Result (2026-12-09)

Fork PR https://github.com/redplane/PrimeXT/pull/180 merged, tag `tf-base-179`. Evidence in `evidence/`:
- `log-selftests.txt`: all 21 self-test suites, 0 failures (test build); `TestDragunovNamedSet` and `TestMigratedModelsComplete` (dragunov: all 11 animations) not skipped.
- `log-play-sp.txt`, `log-play-mp.txt` (cfgs `p15ar_play.cfg`, `p15ar_play_mp.cfg`): draw_initial 3, shoot 5, last round shoot_empty 6 then idle_empty 1, reload 7 (clip 7 -> 11), reload_empty 8 (0 -> 10), holster 9 / holster_empty 10 before the switch to the carried HK USP, draw 2 / draw_empty 4 back, zoom dropped by the reload, drop with the pistol carried.
- `real-build-sp-smoke.txt`, `real-build-mp-smoke.txt`: the same run on the real build, no Host_Error, same sequences.
- Screenshots (1600x900): `view-reload-tilt-1.jpg`, `view-reload-tilt-2.jpg` (the target_view tilt), `view-idle.jpg`, `view-shot-2frames-final-build.jpg`, `shell-before-offsets-minus8-4-6-1frame.jpg` / `shell-after-offsets-minus6-10-5-1frame.jpg` (Q4 tuning).

Deviations from the plan, for the reviewer:
- The planned "tactical reload completes in `DRAGUNOV_RELOAD_ANIM_TIME`" sim check cannot hold: the sim has no readable model, so `DefaultReload` uses its fallback delay (`DRAGUNOV_RELOAD_TIME`, 3.5 s, the AR-10 pattern). The new check asserts that fallback and both chamber branches (5 -> 11, 0 -> 10); the model's 1.92 s / 2.68 s are proven by `TestDragunovNamedSet` (installed model) and by `TFWANIM reload ... src=model len=1.9211 / 2.6842` in the play logs.
- Shell offsets tuned to -6 / 10 / 5 (design start was -8 / 4 / 6, from where the shell was never visible). A temporary cvar tuning aid was used and removed before commit.
- MP run is a listen server (`+maxplayers 4`) driven by one client; no second client.
