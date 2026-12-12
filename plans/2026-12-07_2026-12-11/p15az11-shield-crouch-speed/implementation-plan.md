# P15az.11: a crouched player never runs slower than the empty-handed crouch run

Human 2026-12-12: "The movement when player hold shields and crouches is very slow, player needs to have minimum movement speed and the shield will reach that minimum speed". Approved by the coordinator on the human's behalf (no plan-approval stop). Design: `architecture-design.md`.

## Finding (measured, before)
`PM_Duck` scaled the command by 0.333, so the shield (maxspeed 117.5) asked for 39.1 u/s crouched. Below about 40 u/s the pmove friction (`sv_stopspeed` 100 x `sv_friction` 4 per second) beats the acceleration (`sv_accelerate` 10 x the wish speed), so the player never reaches the wish speed: **3.9 u/s measured** (SP and MP). Empty-handed: 49.0.

## Changes (fork PrimeXT PR #211, tag tf-base-210; branch `tf/p15az11-crouch-speed-floor` from tf-base-208)
- `game_shared/weapons/tf_speed.h/.cpp`: `kCrouchFactor` 0.333, `kMinCrouchSpeed` = `kBaseMaxSpeed` x `kCrouchFactor` = 49.1175 u/s, `CrouchMoveScale( maxspeed )` = max( 0.333, 49.1175 / maxspeed ), never above 1; maxspeed 0, negative, NaN or a frozen speed (`IsFrozenSpeed`) give 0.333; a static_assert keeps the floor under the walking floor.
- `game_shared/playermove.cpp` `PM_Duck`: the three `*= 0.333` use `tf_speed::CrouchMoveScale( pmove->maxspeed )` (shared by server, client prediction, SP, MP and bots).
- `game_shared/npc/tf_npc_player.h`: `kCrouchFactor = tf_speed::kCrouchFactor` (the NPC crouch speed is unchanged).
- Test build only: `server/tf_shield_test.cpp` stage `tf_test_shield <n> empty` (nothing in hand); `server/player.cpp` `tf_dev_speed_log` with a value under 1 is the interval in seconds and the `TFSPEEDLOG` line carries `t=`.
- `TACTICAL_FORCE.md`: the crouched floor, next to the speed rules.
- hl: `CLAUDE.md` and the three agent wiring blocks (one sentence in "Real-life movement speed"), this folder, `features.md` row F15az.11, the `game/primext` gitlink to tf-base-210.

No existing test was changed. No FGD, loadout, back-weapon, ground or asset change (no new weapon). No database. No new environment variable.

## Self-tests (`client/tf_weapons_selftest.cpp`, `TestSpeed`, 11 new checks)
The constants (0.333, 49.1175 u/s, floor under the walk floor); the NPC constant is the same; the shield held is 117.5 and crouches at 49.1 (was 39.1); an M3 load (134) and a 90 u/s load both give 49.1; empty-handed unchanged (49.1); the walking floor 68.75 gives 49.1; the crouched walk key scales by the same factor (shield 28.7); frozen (1, 1.5) keeps 0.333; maxspeed 0, -5, NaN, +inf keep 0.333; 1.6 and 30 give 1 (never faster than maxspeed), 60 gives 49.1. Branches of `CrouchMoveScale`: no limit / NaN / negative, frozen, floor above maxspeed (>= 1), floor between, plain factor: all covered.

## Evidence (`evidence/`, test build, own dist, `TF_NO_MOUSE=1`, scratch `TF_LOADOUT_DIR`, `TF_EXPECT_KIND=test`, map fy_dust_c11)
- `speed-{sp,mp}-{before,after}.txt`: the measured speed of each case from `tf_dev_speed_log 0.1` (the plateau; the player holds +duck then +forward with the real client input). The "before" runs are the same build with `PM_Duck` temporarily back to the literal factor.
- `log-selftests-summary.txt`: all 29 suites, 0 failed (`tf_weapons_selftest` 1132 passed).
- `real-build-smoke-{sp,mp}.txt`: the real build, the shield given, crouch + forward: no `Host_Error`, `TFSPEED max=117.532 weapon=43`.
- `cfg/`: the scripts (`az11_speed_sp.cfg`, `az11_speed_mp.cfg` generated; `az11_selftests.cfg`, `az11_real_*.cfg`).

| case (u/s) | before SP | before MP | after SP | after MP |
|---|---|---|---|---|
| shield crouch run | 3.9 | 3.9 | 48.9 | 48.9 |
| HK USP crouch run | 48.0 | 48.0 | 49.1 | 49.1 |
| empty-handed crouch run | 49.0 | 44.6 (MP maxspeed 134.8) | 49.0 | 48.8 |
| shield standing run | 117.0 | 117.0 | 117.0 | 117.0 |
| standing walk key | 68.0 | 68.0 | 68.0 | 68.0 |

## Limits and notes
- Every weapon load now crouch-runs at 49.1 u/s (maxspeed x 0.333 is under 49.1 for every maxspeed under 147.5): lighter loads went up by up to 1 u/s (USP 48.0 to 49.1), nothing went down, nothing exceeds its maxspeed.
- The crouched walk key (a wish speed of 23 to 29 u/s) still stalls at 2.3 to 2.8 u/s, empty-handed and with the shield alike, for the same friction reason (pre-existing, not changed; the request is the crouch run).
- Bots use the same pmove (not measured separately).
- The user's `dist\x64` needs `scripts\build-game.bat` (game DLLs: server and client).
