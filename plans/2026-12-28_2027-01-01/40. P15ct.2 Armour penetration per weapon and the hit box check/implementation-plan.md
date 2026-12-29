# P15ct.2 Armour penetration per weapon and the hit box check - implementation plan

Status: PLAN, awaiting approval. Design: `architecture-design.md` (approved 2026-12-29, incl. the TF-only twins; MP7 = P90 1.5 stays).

## Branches / worktree / dist
- New worktree `D:\big-projects\hl-p15ct2` from `hl` main (branch `features/p15ct2-armour-penetration`), its own submodule checkout and `dist` (never `D:\big-projects\hl\game\primext`, never the user's `dist\x64`). After worktree work, check the main checkout's `game/primext` `core.worktree` and restore it if touched.
- PrimeXT: branch `tf/p15ct2-armour-penetration` from tag `tf-base-445`, PR into fork `master`, merge, tag `tf-base-446` (or next free if 39/41 tag first: rebase, retag next number), then the `hl` PR bumps the gitlink. `hl` PR also holds the evidence and the `features.md` tick.

## Changes (PrimeXT, paths under `game/primext/`)
1. Create `game_shared/weapons/tf_armour_penetration.h/.cpp` (globbed): `Source`, `Row`, `Find`, `Count`, `At`, `RatioFor`; the 26 rows of the design table; each value copied from ReGameDLL_CS `player.cpp` (cited `[RGD] player.cpp:<line>` in the comment). Any value that differs from the design table is reported to the human, not silently changed.
2. Change `game_shared/tf_armour.h/.cpp`: `PenetrationFor` forwards to `RatioFor` (comment Q-PEN -> P15ct.2 H92); add `HitsToKill(...)` (loops `Absorb` on running health/armour, returns `cap` when never).
3. Change `client/tf_armour_selftest.cpp` (new cases below, register in the run list).
4. Change `server/tf_armour_test.cpp`: stage `penetration` uses a real gun (AK-47 then USP) through the bullet path; `penetration-hook` prints the table value; new stage `hitstokill <weapon code> [helmet] [head]` (SP: the host is the victim of a scripted attacker, as existing SP stages).
5. Create `server/tf_hitbox_debug.cpp` (`#ifdef TF_DEV_TESTS`): `tf_dev_hitboxes <player#> [seconds]` (red = engine hit boxes via `pfnGetBonePosition`, green = drawn pose via `PosePlayer`, `TFHITBOX snap` line, <= 40 lines/frame) and `tf_dev_hitboxes_probe <player#>` (`TFHITBOX probe` / `probe-sum` lines).
6. Change `server/tf_shield_server.h/.cpp`: expose `PosePlayer` (declaration in the header, only if file-local today; no behaviour change).
7. Change `server/CMakeLists.txt`: add `tf_hitbox_debug.cpp` to the explicit list.
8. Change `TACTICAL_FORCE.md` section "Armour: the Counter-Strike model and the helmet (P15bv.3)": the per-weapon table, the twins, the R7 commands. (CLAUDE.md and agents' wiring text are task 44, not here.)
9. No change to `server/player.cpp` (already passes the attacker's weapon id).

`hl` repo: gitlink bump, `plans/.../40.../implementation-plan.md`, evidence folder (small images only), `features.md` status line.

## Files shared with the parallel tasks (conflict watch)
- `server/CMakeLists.txt`: I add one line (`tf_hitbox_debug.cpp`); task 41 adds `tf_hostage_spawn_server.cpp` (+ `client/CMakeLists.txt`); task 39 uses globbed `game_shared/bot/` files. Trivial one-line merges; whoever merges second rebases.
- `TACTICAL_FORCE.md`: all three add text; mine is only inside the armour section, 41 in the hostage sections, 39 in bot sections.
- `tf-base-N` tag and the `hl` gitlink: the second and third merger rebase on the new master and take the next tag number.
- `features.md` (hl): one status line each.
- `client/tf_armour_selftest.cpp`, `server/tf_armour_test.cpp`, `tf_shield_server.*`, `game_shared/tf_armour.*`: only mine (39 touches `client/tf_bot_selftest.cpp`; 41 `client/tf_mode_selftest.cpp`, `server/tf_hostage_test.cpp`).

## Test cases
`client/tf_armour_selftest.cpp` (`tf_armour_selftest`):
- `TestArmourPenetrationTable` (replaces `TestArmourPenetration`, change approved with Q12): every registry gun (pistol, shotgun, SMG, rifle, marksman, sniper) has exactly one row (fails for a gun without one); all 26 rows pinned (ratio, csWeapon, source); the six TF-only guns are `CsTwin` with the named twin; no row for grenades, knife, shield, C4, tools, dev weapons (skip list printed); `RatioFor` of 0, -1, 9999, a grenade = 1.0; every ratio in (0, 2]; no duplicate id.
- `TestArmourHitsToKill`: real damage at 20 m per gun on 100 HP + 100 Kevlar chest: AK-47 4, M4A1 5, P90 8, every other gun matches an independently written CS formula in the test; unarmoured unchanged; a shotgun pellet counts as one hit; head without helmet ignores armour; the hit that uses up the last armour gives the rest to health; `HitsToKill` returns `cap` for 0 damage; ratio capped at the whole damage.
- Untouched cases (Protects, Absorb, DamageKind 0.98 / concussion / melee 0.90) must keep passing.
`server/tf_armour_test.cpp` (test build): stages `penetration` (AK-47 0.775, USP 0.5) and `hitstokill` for all 26 guns, SP and MP. Branches covered: helmet/no helmet, head/chest, last-armour hit, cap.
R7: `tf_dev_hitboxes` and `_probe` on a human and a bot, standing, running, crouched, crouch-walking, front and side screenshots (`sys_timescale 0.05` around the snapshot); a mismatch is reported to the human, not fixed.

## Existing tests touched
- `TestArmourPenetration` is replaced by `TestArmourPenetrationTable` (the human confirmed with Q12). The `penetration` stage and `penetration-hook` line of `tf_armour_test.cpp` change for the same reason. Nothing else.

## Evidence
Table (gun, class, twin, damage at 20 m, hits before (1.0) / after / CS count), SP and MP; hit-box screenshots and probe summaries; test build with `TF_EXPECT_KIND=test` and `TF_LOADOUT_DIR` scratch folder; real-build smoke run (`scripts\smoke-map.bat`); clean x64 real and test builds.

## Database / env / API
No schema change (no DB diagram), no new environment variables, no wire change. New test-build console commands only.
