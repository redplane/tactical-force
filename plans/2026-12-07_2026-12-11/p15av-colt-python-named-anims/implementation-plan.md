# P15av: implementation plan (developer, 2026-12-10)

Task: `plans/2026-12-07_2026-12-11/p15av-colt-python-named-anims/` (`description.txt` + `architecture-design.md`, status READY). Phase: planned and implemented in one run: the human said
"I only care about the final result", which the coordinator relayed as approval of the requirement, the design and this plan (the defaults D1-D5 stand).
Base: `main` ab32baa, `game/primext` at `tf-base-187`. Fork branch `tf/p15av-colt-python-named-anims` from `tf-base-187`, tag `tf-base-188`;
hl branch `features/p15av-colt-python-named-anims`, worktree `D:\big-projects\hl-p15av` with its own `dist` (never the human's `dist\x64`).

## 1. Changes

Fork `game/primext`:
- `game_shared/weapons/colt_python.h`: the Deagle index enum, `COLTPYTHON_DEPLOY_DELAY` and the `FallbackShootAnimLength` override go; `COLTPYTHON_LAST_SHOT_ANIM -1`;
  fallback constants `COLTPYTHON_{SHOOT,SHOOT_EMPTY,DRAW,DRAW_INITIAL,RELOAD,HOLSTER}_ANIM_TIME` (frame counts and fps of the human's v_ model); `COLTPYTHON_NAMED_ANIMS true`;
  `FallbackAnimLength( Role )` replaces the override. `COLTPYTHON_CHAMBER false` (6, never 7), no shells, Semi only: unchanged.
- `game_shared/weapons/colt_python.cpp`: `Deploy` with `tf_weapon_anim::kFromSet`; `PrimaryAttack` uses `SendNamedShootAnim( m_iClip == 0 )` (the hand-set idle +2 s goes);
  `FallbackAnimLength`; `Reload` with `kFromSet`; `WeaponIdle` = `ResetEmptySound(); NamedWeaponIdle();`.
- `game_shared/weapons/tf_weapon_registry.cpp`: the Colt row gains `COLTPYTHON_NAMED_ANIMS`.
- `TACTICAL_FORCE.md`: Colt Python P15av bullet; the last-shot list corrected.
- Self-tests (section 2 and 3).

hl repo:
- `scripts/import-dev-assets.bat`: `call :skin colt-python` after `call :skin knife` (+ comment in the P11i block); the pinned total 303 is unchanged (skin lines are not counted).
- `content/tactical-force/data/weapons/weapon_coltpython.json`: `ground` row redone from `tf_dev_groundweapon_start colt-python save` on the new p_ model:
  `{ 8.1, -42.4, 50.2 } / { 6.6, 3.2, -172.5 }` (was `8.2, -42.8, 49.9 / 6.7, 3.2, -172.1`; the same placement within 0.4 u: the two p_ models share the frame), judged on a standing-view and a close side-view screenshot (old vs new in the evidence). No back row (a Secondary).
- `README.md` (Colt Python paragraph), the gitlink bump, this plan, `evidence/`.
- No FGD change (no new weapon), no data file other than the ground row, no catalogue change, no new environment variable.

Never committed: anything from `build_colt-python`.

## 2. Tests (the in-game self-tests of the test build; there is no other runner)

New:
- `TestColtPythonNamedSet` (`client/tf_weapon_anim_selftest.cpp`): `UsesNamedAnims`, `FallbackAnimLength` for every role (every branch of the switch), and the installed model's nine lengths within 1 ms (SKIP when not installed).
- `TestColtPythonNamedContext` (`client/tf_trigger_selftest.cpp`): first deploy = `draw_initial` length, second = `draw`; shot sets `m_flShootAnimEnd` = shoot length and the next shot at 0.75 s; the emptying round uses no P14i pose; reload 3 -> 6, 0 -> 6, 6 refused, no reserve refused, 5 + 1 -> 6 (never 7).
- `TestLastShotContext` now asserts that no registry row declares a last-shot index.
- `TestWeapons`: `COLTPYTHON_NAMED_ANIMS && COLTPYTHON_LAST_SHOT_ANIM == -1` and the registry row says `namedAnims`.
- `TestMigratedModelsComplete` covers the installed `v_colt-python.mdl` through the registry row (no edit).

Existing tests touched (all listed and approved in the design, section 6.2; no other existing test is edited):

| file | change |
|---|---|
| `tf_weapons_selftest.cpp` Colt constants | `COLTPYTHON_DRAW == 5 && COLTPYTHON_RELOAD == 4` dropped (the enum is gone) |
| `tf_trigger_selftest.cpp` fallback constants | Colt `0.7429 / 0.6500` -> `0.7429 / 0.7429` |
| `tf_trigger_selftest.cpp` installed-model length rows | the two Colt index rows become label rows `shoot` / `shoot_empty` |
| `tf_trigger_selftest.cpp` `TestLastShotRegistry` | Colt row 3 -> -1; message and the `== COLTPYTHON_SHOOT_EMPTY` check -> `== -1` |
| `tf_trigger_selftest.cpp` `TestLastShotContext` | the `LastShotPistolChecks<Colt>` call and the template (no caller left) replaced by the "no row declares an index" check |
| `tf_weapon_anim_selftest.cpp` `TestNonMigratedUnchanged` | `WEAPON_COLTPYTHON` joins the migrated list; the non-migrated probe moves from the Colt to the C4 (`CC4WeaponContext`: no named set, `HolsterLength() == 0`, `StartHolster()` refuses: it meets all three) |

## 3. Branch / PR plan

Fork PR `tf/p15av-colt-python-named-anims` -> `redplane/PrimeXT` `master`, merge, tag `tf-base-188`. hl PR `features/p15av-colt-python-named-anims` -> `main` bumps `game/primext` to `tf-base-188`.
P15aw starts from `tf-base-188`. Database: none. Environment variables: none new.

## 4. Evidence (`evidence/`; worktree dist, test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`, 1600x900)

`log-selftests.txt` (every `*_selftest` 0 failed), `log-play-sp.txt` / `log-play-mp.txt` (named sequences at the right moments, the revolver reload to 6), screenshots (first person shot / empty pose / reload tilt, third person in MP,
ground standing and close side, old vs new), `real-build-sp-smoke.txt`, `real-build-mp-smoke.txt`.

## 5. Results (2026-12-10)

- Test build: clean; every self-test suite 0 failed (`tf_weapons_selftest` 1055, `tf_trigger_selftest` 726, `tf_weapon_anim_selftest` 157 passed; the new Colt checks all PASS, `TestMigratedModelsComplete` and `TestColtPythonNamedSet` not skipped).
- SP and MP logs: first draw `draw_initial` (seq 3, 1.6 s), later `draw` (2) / `draw_empty` (4), shot `shoot` (5), the 6th round `shoot_empty` (6) then `idle_empty` (1), reload with rounds left `reload` (7, 4 -> 6), from empty `reload_empty` (8, 0 -> 6), switch away `holster` (9) / `holster_empty` (10) first, in the non-trivial case (the MP5 carried).
- The empty-cylinder switch case and the third-person screenshot are in the same logs and the evidence folder.
