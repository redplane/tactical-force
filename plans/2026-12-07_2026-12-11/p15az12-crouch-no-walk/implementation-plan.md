# P15az.12: the walk key has no effect while crouched

Human 2026-12-13: "Crouch-walking: Fix it, player cannot walk while crouching". Approved by the coordinator on the human's behalf (no plan-approval stop). Design: `architecture-design.md`. Shipped together with P15az.13 in one fork PR (branch `tf/p15az12-13-crouch-walk-blast-head` from tf-base-210, tag tf-base-211) and one hl PR.

## Changes
- `game_shared/weapons/tf_speed.h/.cpp`: `kCrouchFullInput` 0.95 and `CrouchCommandScale( maxspeed, inputMagnitude )` (pure).
- `game_shared/playermove.cpp` `PM_Duck`: forward and side move use `CrouchCommandScale`, upmove keeps `CrouchMoveScale` (shared by server, client prediction, SP, MP, bots).
- `game/primext/TACTICAL_FORCE.md`: the crouch-walk paragraph next to the P15az.11 floor; hl: `CLAUDE.md` and the three agent wiring blocks (one sentence), `features.md` row F15az.12, this folder, the `game/primext` gitlink to tf-base-211.
- Player-model NPCs (`tf_npc_player`): no walk key, `CrouchSpeed( run )` unchanged (checked).
- No FGD, loadout, back-weapon, ground or asset change (no weapon). No database. No new environment variable. No existing test changed.

## Self-tests (`client/tf_weapons_selftest.cpp`, `TestSpeed`, 11 new checks)
Crouch + walk (68.75) gives 49.1, empty-handed and with the shield; crouch without the walk (full run) unchanged 49.1; an unclipped 400 command gives 49.1; partial input is proportional (and under the top speed); an input within 95 % of the walk is the top speed; input 1..400 never exceeds 49.1 nor reaches 0; frozen speed (1, 1.5), maxspeed 0 / -5 / NaN / +inf keep the plain 0.333; no input (0, -3, NaN, +inf) keeps the plain factor; maxspeed 60 gives 49.1; 49.1 is below `kRunThreshold` (footsteps not louder). Standing walk is not touched by the code (PM_Duck only runs the crouched branch); the evidence shows it at 68.

## Evidence (`evidence/`, test build, own dist, `TF_NO_MOUSE=1`, scratch `TF_LOADOUT_DIR`, `TF_EXPECT_KIND=test`, fy_dust_c11)
See `evidence/README.md` (the measured table, before and after, SP and MP).
