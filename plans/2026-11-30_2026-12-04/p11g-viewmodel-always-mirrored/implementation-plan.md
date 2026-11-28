# P11g — View model always mirrored (remove `cl_righthand`): implementation plan

Phase 1 (plan only). Authority: `description.txt` (criteria 1-9). Design: `architecture-design.md` (option A). Feature F11.7.
Human answers: tracer eye fallback on the right; asset rule in `game/primext/TACTICAL_FORCE.md` only; attachment-1 shells out of scope.
Where design §12 differs from `description.txt`, `description.txt` wins (e.g. shells come from the fixed origin 4 units right).

## Changes

### Fork `redplane/PrimeXT` — branch `tf/p11g-viewmodel-always-mirrored` from tag `tf-base-15` (current gitlink), PR into `master`, merge, tag `tf-base-16`

| File | Change |
|---|---|
| `client/render/tf_viewmodel_hand.h` | NEW, header-only: `namespace tf_viewmodel { constexpr bool kMirrored = true; }` with a TF comment. |
| `client/render/gl_studio.h` | Remove `cvar_t *m_pCvarHand;` (line 550). |
| `client/render/gl_studio_init.cpp` | Remove `CVAR_REGISTER( "cl_righthand", ... )` (line 120) and `m_pCvarHand = NULL;` (line 152). |
| `client/render/gl_studio_draw.cpp` | Include the new header. Line 471: `RI->currententity == GET_VIEWMODEL() && tf_viewmodel::kMirrored`. Lines 2658 and 2693: `if( tf_viewmodel::kMirrored )` (the two `GL_FrontFace` swaps stay paired). `// TF (P11g)` comments. |
| `client/events/game_event_utils.cpp` | Remove the `pfnGetCvarPointer( "cl_righthand" )` lookup (lines 121-122). Eye fallback becomes `EyeFallbackMuzzle( eye, forward, right, up, false )` for every shooter, with a comment. |
| `client/tf_weapons_selftest.cpp` | Add `TestViewModelHand()` and call it from the runner (next to `TestEyeFallback();`, ~line 484). Added code only. |
| `TACTICAL_FORCE.md` | New "View model" item: always mirrored, `cl_righthand` removed, old `config.cfg` line harmless (one `Unknown command` warning, dropped on the next save), `gl_renderer 0` not mirrored, asset rule "v_ models must use Counter-Strike handedness (they are always mirrored)". Line 152: "it follows `cl_righthand` and `cl_viewmodel_fov`" becomes "it follows the mirrored view model and `cl_viewmodel_fov`". Line 154: fallback "for every shooter, the local player included". |

Not touched: `tracer_math.h`, `hkusp_fire_event.cpp` (shell origin stays), build files (headers are not listed), the engine, and the historical P11e files and `features.md` P11e text.

### Repo `hl` — branch `features/p11g-viewmodel-always-mirrored` from `main`
- Bump the `game/primext` gitlink to `tf-base-16` (after the fork PR is merged and tagged).
- Add this plan and `evidence/` (smoke logs and screenshots) in the task folder.
- PR into `main` (not stacked: P11e and P11f are already merged).

Final check: `grep -rn cl_righthand game/primext` matches only comments and docs.

## Test cases

There is no automated suite. Tests are the dev self-test plus a logged smoke run (`developer 2`, `tf_tracer_debug 1`).

### `tf_weapons_selftest` — new `TestViewModelHand()` (`TF_DEV_TESTS`)
1. `static_assert( tf_viewmodel::kMirrored, ... )` plus `Check( tf_viewmodel::kMirrored, "view model is mirrored" )` (criterion 7, mirror on).
2. `Check( gEngfuncs.pfnGetCvarPointer( "cl_righthand" ) == NULL, "cl_righthand is not registered by the game" )` (criterion 7). It can fail only after a manual `set cl_righthand`; the check name says so.

Existing `TestEyeFallback` (pure function, both flag values) stays valid and unchanged. Existing tests changed or deleted: none.

The tracer fallback branch and the render sites are not unit-testable (GL state and engine calls). They are covered by smoke cases G2, G3, G8.

### Smoke cases (evidence in `evidence/`)
- G0: `scripts\build-game.bat` clean x64, no warnings from the changed files.
- G1: `scripts\run.bat x64 +map de_crossfire`, `tf_weapons_selftest`: all pass, including the 2 new checks.
- G2: USP on the right of the screen, idle and firing, no inside-out or missing faces, muzzle flash at the barrel (screenshots). **Stop and report to the human if the USP shows on the left** (OQ-G1).
- G3: 5 shots at a wall 512 units away: `TFTRACER viewmodel` muzzle has a positive right component, the streak points back to the barrel tip, shells come out on the right.
- G4: copy a pre-change `config.cfg` that has `cl_righthand "0"`, start, quit: one `Unknown command "cl_righthand"`, view model mirrored, the line is gone from `config.cfg` after quit.
- G5: console `cl_righthand 0`, `cvarlist cl_right`: unknown command, no game cvar listed, still mirrored.
- G6: `cl_viewmodel_fov` 50, 90, 120: the tracer points back to the barrel.
- G7: listen server `+maxplayers 4` with a second client, each fires at the other: both own view models mirrored, remote `p_` model and `TFTRACER weaponmodel` unchanged, no `Host_Error`. Also a single-player run with no `Host_Error` (criterion 9).
- G8: `r_drawviewmodel 0`, fire: `TFTRACER eye` line, muzzle = eye + 4 right, -4 up, +16 forward.

## Existing tests touched
None.

## Database impact
None (no DB diagram).

## Environment variables
None. Cvar change: `cl_righthand` removed (client, was archived, default 0); no new cvars.

## Questions for the human
1. Nothing blocking. Note for the product-owner (informational): design §12 says criterion 4 "shell ejection matches the mirrored model" and is silent on the fixed origin. I follow `description.txt` (fixed origin 4 units right, no change to `hkusp_fire_event.cpp`).
2. Process note: I will tag `tf-base-16` and bump the gitlink only after the fork PR is merged, as per the wiring. Merging my own PRs follows the standing merge authorization once G0-G8 pass.

## Addendum after implementation (2026-11-28)
Finding: `matrix3x3::GetRight()` is the Quake +Y axis, the shooter's left. The first run showed shells and the eye fallback on the
left. Added to the plan (approved by the coordinator): `hkusp_fire_event.cpp` negates `right` (shell origin and velocity) and
`game_event_utils.cpp` passes `-right` to `EyeFallbackMuzzle`, so both are on the true right for every shooter. Criterion 5 wins over
6 for other players' fallback (left to right). Evidence: `evidence/`. Results: self-test 119/0; G0-G8 pass (G7 with a second client,
no Host_Error); shell on the right in a firing screenshot (not committed, 2-3 MB). Not verified: client B's own view-model screenshot,
`gl_renderer 0`. description.txt wording for the product-owner: criteria 4/5 say "true right (the code's GetRight is the left)";
criterion 6 "unchanged from P11e except the eye-fallback point, now on the right for every shooter".
