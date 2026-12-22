# P15ce.7: A diagonal walk is as slow and as silent as a straight walk: architecture design

- **Task:** P15ce.7 (`plans/2026-12-21_2026-12-25/p15ce7-diagonal-walk-silent/`). No `description.txt`; the requirement is the human's words.
- **Depends on:** none.
- **Branches:** fork `tf/p15ce7-diagonal-walk-silent` from the latest `tf-base-N`; hl `features/p15ce7-diagonal-walk-silent`.
- **Status: APPROVED** by the human 2026-12-22 (Q7.1 changed from the proposed default: single-player walking is silent too; Q7.2 as designed). No
  existing test changes. Build order: 6th.
- **Author:** architect agent, 2026-12-22. Code read at fork `e7d6e1b6` (tf-base-318).

## Requirement (the human's words)

> When player walks, if I move left, move right, forward or backward only, there will be no footstep sound, this is intended. But if I use move left +
> forward, move right + forward or move right combination, the footstep sound still play, this is not intended, I want the footstep sound not to be
> played.

## Goal

Holding the walk key, any direction (straight or diagonal, forward or backward) moves at the walk speed, 68.75 u/s (1.75 m/s), and makes no
footstep, in single-player and multiplayer alike (Q7.1).

## Findings (code)

- The walk key scales each axis of the command separately: `forwardmove *= cl_movespeedkey; sidemove *= cl_movespeedkey`
  (`client/input.cpp:593-598`; the touch / gamepad path the same, `client/input_xash3d.cpp:217-222`). With `cl_forwardspeed`, `cl_backspeed` and
  `cl_sidespeed` all 400 (`input.cpp:850-852`) and `cl_movespeedkey` 0.171875 (`:853`), a straight walk is 68.75 u/s, but a diagonal walk is
  sqrt( 68.75² + 68.75² ) = **97.2 u/s**. The clip that follows (`input.cpp:600-613`) only caps the magnitude at the player's maxspeed (147.5), so it
  never touches a walk.
- Multiplayer footsteps are silent only up to `tf_speed::kRunThreshold` 75 u/s (`game_shared/playermove.cpp:197`), and the step is "walking"
  (quiet volume, slow cadence) only below `velrun` = 75 (`:357-360`). 97.2 > 75: a diagonal walk is heard as a run. It is also 41 % faster than the
  walk and shows the run gait (`tf_player_anim::kRunGaitSpeed` = 75). Every diagonal is affected (forward or backward plus left or right), which is the
  "move right combination" of the report.
- A crouched player is not affected: `tf_speed::CrouchCommandScale` already normalises the horizontal command by its magnitude
  (`playermove.cpp:1806-1815`, P15az.12).
- Bots do not use the walk key; NPCs have their own speeds.

## Decisions

| # | Decision |
|---|---|
| D7.1 | New pure rule `tf_speed::WalkCommandScale( float inputMagnitude, float walkTop )` (`game_shared/weapons/tf_speed.{h,cpp}`): `walkTop / inputMagnitude` when the horizontal input is longer than `walkTop`, else 1 (no input, NaN, infinite or non-positive values: 1). The walk key keeps its direction and caps its length at the straight walk. |
| D7.2 | `CL_CreateMove` (`client/input.cpp`), inside the `in_speed` branch, after the per-axis scaling: `walkTop = cl_forwardspeed * cl_movespeedkey` (68.75 with the defaults; it follows the player's own settings), and `forwardmove` and `sidemove` are multiplied by `WalkCommandScale( hypot( forwardmove, sidemove ), walkTop )`. The same in the `ac_` path of `client/input_xash3d.cpp:217-222`. The upmove (swimming, ladders) is untouched. |
| D7.3 | No server or protocol change: the server and the client prediction run the same `playermove.cpp` on the command the client sent, so the walk is 68.75 u/s for both, the footstep rule (`playermove.cpp:197`) and the walk / run split are unchanged and simply see a walk. A modified client could still send any command (as today); slow movement being silent is the rule. Alternative considered: send `IN_RUN` for the walk key and cap in `PM_PlayerMove` (authoritative); not needed for this bug, more change (Q7.2). |
| D7.4 | SP / MP parity (Q7.1, human 2026-12-22): the input code is shared, so the diagonal walk is 68.75 u/s in both, and the walk is silent in both. The silence test moves into a pure rule `tf_speed::FootstepHeard( bool onLadder, float speed2d )` = `onLadder \|\| speed2d > kRunThreshold`; `PM_PlayStepSound` (`playermove.cpp:197`) returns when it is false **whatever `pmove->multiplayer` says** (today the test is guarded by `pmove->multiplayer`). The `mp_footsteps` switch (`:191`) stays multiplayer-only. Consequence, same as multiplayer today: a crouched player (at most 49.1 u/s) is silent in single-player too; ladder steps are still heard. NPC footsteps are not affected (their own code). |

## Contract

```cpp
// game_shared/weapons/tf_speed.h (P15ce.7)
// The walk key caps the horizontal command at the straight walk: a diagonal (forward or back plus a side) walk would be sqrt( 2 ) x 68.75 = 97.2 u/s, above kRunThreshold.
float WalkCommandScale( float inputMagnitude, float walkTop );	// > walkTop: walkTop / inputMagnitude; else 1 (also 0, NaN, inf, walkTop <= 0)
// P15ce.7 (Q7.1): a player's footstep is heard on a ladder or above the walk / run split, in single-player and multiplayer alike
bool FootstepHeard( bool onLadder, float speed2d );	// onLadder || speed2d > kRunThreshold (NaN: false)
```

## Tests to define

- `client/tf_weapons_selftest.cpp` (it already covers `tf_speed::CrouchCommandScale`): new `TestFootstepHeard()`: ladder -> true; 75 -> false; 75.1 -> true; 68.75 and 49.1 -> false; NaN -> false. `TestWalkCommandScale()`: straight walk 68.75 -> 1; diagonal 97.2 -> 0.7071
  (result 68.75); 30 (partial analog input) -> 1; 0, NaN, +inf -> 1; walkTop 0 or negative -> 1; and the property that 68.75 x 0.7071 < kRunThreshold.
- Evidence (test build, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900): listen server with a second client: walk forward-left, forward-right,
  back-left, back-right and straight, 3 s each; `cl_showpos 1` (test build: debug cvars are left alone) shows 68.75 u/s for each, and a new test-build line
  `TFSTEP p=<i> speed=<u/s> played=<0|1>` in `PM_PlayStepSound` (`game_shared/playermove.cpp`, under `TF_DEV_TESTS`, server side) shows played=0 while
  walking and 1 while running diagonally. SP: the diagonal walk speed is 68.75 and `TFSTEP` shows played=0 for every walk direction and played=1 for a run. Real-build
  smoke run.

## Existing tests that must change

None.

## Files to change (fork)

`game_shared/weapons/tf_speed.h`, `.cpp`; `game_shared/playermove.cpp` (`FootstepHeard` replaces the multiplayer-only test at line 197; the test-build `TFSTEP` line); `client/input.cpp`; `client/input_xash3d.cpp`; `client/tf_weapons_selftest.cpp`; `TACTICAL_FORCE.md` (speed
section). hl: the "Real-life movement speed" convention bullet gains "the walk key caps a diagonal walk at the same 68.75 u/s, and walking is silent in single-player and multiplayer (P15ce.7)".

## Decisions of the human (2026-12-22, relayed by the coordinator)

- **Q7.1** Changed from the proposed default: walking is silent in single-player too (SP / MP parity), as in multiplayer (D7.4).
- **Q7.2** Approved as designed: the cap is applied by the client input only.

## Done when

The self-test passes; the evidence shows 68.75 u/s and no footsteps for every diagonal walk; clean builds.
