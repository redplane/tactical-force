# P15as.2: the knife stab: implementation plan

Task: `plans/2026-12-07_2026-12-11/p15as2-knife-stab/` (description.txt, architecture-design.md). Goal: `../p15as-melee-knife/goal.md`.
Delegated by the human ("I only care about the final result"): the plan is written, not gated. Open points taken as the design says: O1 `tf_melee::kSlashSwitchLock` stays `WholeAnimation`
(switches during slash and stab animations are queued), O2 `kAutoSelectWeight` = 4, O3 the stab sequences tilt the view, O4 `KNIFE_STAB_MIN_REACH` = 16 u.

## Branches and PRs

- Fork `redplane/PrimeXT`: `tf/p15as2-knife-stab` from tag `tf-base-180`; PR into `master`; merge; tag `tf-base-181`.
- `hl`: `features/p15as2-knife-stab` from `main` (6b32a7e); bumps the `game/primext` gitlink to `tf-base-181`; carries the planning files (`p15as-melee-knife/goal.md`, `features.md`,
  `architecture.md`, this task folder with the evidence). No engine change, no mainui change, no third-party asset committed.
- Worktree: `D:\big-projects\hl-p15as1` (the merged P15as.1 worktree, re-used on the new branches), its own `dist\x64`; the human's `dist\x64` is never touched.

## Changes (fork, `game/primext/`)

| File | Change |
|---|---|
| `game_shared/weapons/knife.h` | stab constants: `KNIFE_STAB_MAX_DAMAGE` 80, `_REACH` 48, `_MIN_REACH` 16, `_MIN_PROGRESS` 0.5, `KNIFE_THRUST_START_FRAME` 2, `KNIFE_FULL_EXTENSION_FRAME` 4, `KNIFE_THRUST_END_FRAME` 13, `KNIFE_STAB_FPS` 35 (fallback) |
| `game_shared/weapons/tf_melee.{h,cpp}` | `Def` stab fields filled (+ `stabFps`), `IsValid` checks them; `Step` completed (Windup / Hold / Reverse / Thrust rows, the latch); helpers `FrameTime`, `ReverseLength`, `ReverseFrame`, `InThrustWindow`, `StabReachAt`, `StabProgressAt`, `BladeTimeFor`, `StabDamage` |
| `game_shared/weapons/tf_melee_weapon.{h,cpp}` | `CPlayerBaseMelee`: `StartWindup`, `StartReverse`, `StartThrust`, `BackToIdle`, `CancelStab`, `ProbeStab` (server), `StabFps`, `SendIdle`, `OnMeleeHolsterStart`, `ViewFrameOverride`; members `m_flReverseLen`, `m_flStabReleaseLen`, `m_fStabResolved`, `m_flStabPrevElapsed`; `Holster` / `Deploy` reset the stab |
| `game_shared/weapon_context.h` | `virtual bool ViewFrameOverride( float &frame, int &numFrames )` (default false) |
| `server/tf_player_melee.{h,cpp}` | `Stab` (probe: reach at that moment, first target, progress of the moment the blade reached it, damage, sounds, decal, log), `StabMiss`, `ApplyMeleeDamage` takes the flesh sound; test build: the stab records |
| `server/tf_melee_test.cpp` | stages `stabreset`, `stabexpect`, `stabstate`, `stabslashes`, `stabreq`, `stabrep`, `stabg`, `stabedge`, `tgtmove`; `target` takes a mission (32 = idle: a still NPC) |
| `client/tf_view_frame.{h,cpp}` (new, `client/CMakeLists.txt`) | the view model held at a frame the predicted weapon gives (the reverse) |
| `client/weapon_predicting_context.cpp`, `client/r_view.cpp` | note the override after each command; apply it after the first-person view is calculated |
| `client/tf_view_tilt.h` | `IsTiltSequenceLabel` gains the `stab` prefix |
| `client/tf_melee_selftest.cpp`, `client/tf_view_tilt_selftest.cpp` | new groups (below) |
| `TACTICAL_FORCE.md` | the knife stab section |

Entities / DTOs / migrations: none. FGD: none (no new weapon). Back-weapon / ground rows: none (no new weapon). Environment variables: none new. Database: not applicable.

## Test cases (test build, `tf_melee_selftest`, `tf_view_tilt_selftest`)

- `TestMeleeStepStab`: every row of design 3.1: Idle (attack2 starts a wind-up, cycle not over, latched, release clears the latch, deferred switch, both buttons with the latch -> slash), Windup (attack ignored,
  waits, EnterHold at phase 0 and -0.001, release at 0 / -0.001 -> StartThrust, at +0.001 -> StartReverse with the latch), Hold (waits, attack ignored, release -> StartThrust), Reverse (inputs ignored, BackToIdle,
  the latch stays), Thrust (inputs ignored, BackToIdle), held after the reverse -> nothing until released and pressed again, an out-of-range state reads as Idle.
- `TestStabFormula`: the table row and `IsValid` (each stab field refused when wrong), `StabReachAt` / `StabProgressAt` before, at and after the thrust frames, `BladeTimeFor` (0, 16, 32, 48, 60 u),
  `StabDamage` (10 / 16 / 32 / 40 / 48 u -> 40 / 40 / 60 / 70 / 80; 48.01, 49, 1000 u and NaN -> 0; clamped progress; minimum 1; 60.5 -> 61), `InThrustWindow` edges, `FrameTime`, `ReverseLength`, `ReverseFrame`.
- `TestKnifeStabContext` (the knife driven command by command, fallback lengths): wind-up, ignored attack, hold (6 s, nothing sent), thrust, ignored inputs, back to idle with the cycle ready, a slash after the stab;
  release on / after the last frame vs just before; the cancel at 0.2 s (reverse length, frame 7 falling to 0, nothing sent, latch, override ends); held through the reverse; a tap; holster from the hold; queued switches
  in Windup, Reverse, Thrust (via `tf_weapon_switch::OnRequest`); a queued switch blocks a new stab; `NotDroppable` in every stage; network round trip of Windup, Hold, Reverse, Thrust.
- `TestMeleeModelsComplete` (installed model): `stab_start` 0.4 s and `stab_release` 1.143 s at 35 fps; both tilt the view.
- `tf_view_tilt_selftest`: `stab_start`, `stab_release`, `Stab_Start` tilt; `slash` does not.

## Existing tests touched (flagged by the architect, section 6.2; the human delegated the gates)

All are P15as.1's own placeholders for this task, in `client/tf_melee_selftest.cpp`:

1. `TestMeleeStepSlash`: "attack2 alone does nothing" -> "attack2 alone -> StartWindup" (the architect's change).
2. `TestMeleeStepSlash`: "both buttons down -> the slash" -> "both buttons down in Idle -> StartWindup" (the design's row order: attack2 first, as `ItemPostFrame` checks it first; with the latch set both buttons still slash, tested).
3. `TestMeleeStepSlash`: "no slash in a stab state (declared, never entered)" used a Windup that is already over with attack2 up (now a thrust); it now uses a running wind-up with attack2 held (same intent).
4. `TestMeleeStepSlash`: "the latch passes through" used attack2 up in Idle (the design clears the latch there); it now keeps attack2 down (same intent).

`tf_view_tilt_selftest` only gains one additive line. No test was deleted; no assertion was weakened.

## Evidence and verification (`evidence/`)

- Test build in this worktree's own `dist\x64`; `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` a scratch folder (`.tools\loadout`), `TF_NO_MOUSE=1`, 1600x900.
- All self-tests (`p15as2_selftests.cfg`), SP and MP functional runs (`p15as2_func_sp.cfg`, `p15as2_func_mp.cfg`: real `+attack2` input, the `tf_test_melee` stages judge), first-person and third-person
  screenshots (`p15as2_shots.cfg`: wind-up, hold, thrust frame by frame, the reverse, the thrust frames 2 / 4 / 13 judged by eye), the real-build smoke runs (`p15as2_real_sp.cfg`, `p15as2_real_mp.cfg`).

## Result

- Fork PR: redplane/PrimeXT#182 (merged), tag `tf-base-181`.
- Self-tests: all groups 5226 passed, 0 failed (`evidence/log-selftests.txt`, the stab cases `evidence/log-selftests-stab-cases.txt`; `tf_melee_selftest` 161, `tf_view_tilt_selftest` 28).
- Functional runs (`tf_test_melee` stages, real `+attack2` input): single-player 91 ok / 0 FAIL, multiplayer 110 ok / 0 FAIL (`evidence/log-func-sp.txt`, `evidence/log-func-mp.txt`): a stab on an NPC (SP, MP) and on a player (MP),
  a close target (40, less than full), full extension (80), a target at the reach (47.9 u: 80), just out of reach (miss), a wall, a breakable, a target stepping into the extended blade (80), a cancel mid wind-up
  (reverse 0.2 s, no damage), attack and attack2 ignored in every stage, a tap, a holster from the hold, a queued switch during the thrust, the wind-up and the reverse, G in every stage, strip mid-thrust and in the hold, a kill mid-thrust.
- Real-build smoke runs (SP `fy_dust_c11`, MP listen server with a bot): a full stab, a cancel, a 3 s hold, a switch from the hold, a queued switch during the thrust, G; no `Host_Error` (`evidence/real-build-*.txt`).
- Screenshots (1600x900, fixed step 1/60 s, `evidence/*.jpg`, contact sheets): idle, wind-up, hold, thrust frame by frame (the blade starts at frame 2, is fully out by frame 4, stays out until about frame 13, then returns: the
  constants 2 / 4 / 13 match what is drawn), the hit with blood, the cancel (the knife rises back to the idle pose as `stab_start` is drawn backwards), the third-person thrust gesture.
- Findings kept honest: (1) a weapon switch typed right after releasing the button is a reliable console command and can reach the server before the release command: the server then still sees the hold and cancels the
  stab (no damage). The same happens in single-player. (2) The bots' stab is not shown (out of scope: P15as.4); the third-person thrust gesture is the host's own model seen from behind. (3) `cl_lw 0` has no reverse drawing.
