# P15bx.1 - Five-seveN v_ model at the CS:S view-model position: architecture design

## Task

- **Folder:** `plans/2026-12-14_2026-12-18/p15bx1-five-seven-css-viewmodel/`
- **Feature:** F15bx.1 (the product-owner adds it to `features.md`).
- **Depends on:** none open. Builds on done work: **P15bl.1** (the Five-seveN), **P15bu.1** (view-model profile from the model's `$keyvalues`), **P15bw.1** (the Glock 18, the second CS:S-placed v_ model: same shape of change).
- **Status:** **BLOCKED - awaiting human confirmation** (one existing self-test assertion changes, see "Existing tests that must change"; and Q1 / Q2 below).

## Goal

Install and pin the human's rebuilt Five-seveN v_ model, now at the CS:S position with the P15bu.1 view-model block, so that it is drawn with fov 74 / znear 1, never near-clipped, with its muzzle flash and shell where the gun now is.

## Findings (read-only, 2026-12-16)

| Item | Result |
|---|---|
| `build_five-seven\v_five-seven.qc` | Carries `$keyvalues { "viewmodel" { "game" "cstrike_source" "fov" "74" "znear" "1" } }`; header says the GoldSrc / CS 1.6 placement and `push_view.py` near-plane push were removed. No action on the QC. |
| `pxstudiomdl.log` | `keyvalues 80 bytes`, `writing: v_five-seven.mdl`, no error. |
| `check_mdl.log` | 11 named sequences, frame counts and fps identical to `fiveseven.h` fallbacks (draw 26@25, draw_initial 41@30, shoot / shoot_empty 21@31.3043 with event 5001 `11`, reload 72@30, reload_empty 97@30, holster / holster_empty 14@30, idle 3@16); same 5004 sound events; attachments 0 `silencer_mount` (muzzle), 1 `wpn_body` (shell), 4-6 `target_view`; `STUDIO_HAS_BONEWEIGHTS`. |
| v_ hash | build `e987189f...` (new); `dist\x64` and `p15bu1` worktree have `d056b7c4...` = the human's `v_five-seven_before_cssplace.mdl` (old). |
| p_ hash | build = installed = `5ab9e250...`: **unchanged**, so the ground row in `weapon_fiveseven.json` stays. |
| Import | `call :skin five-seven` has no hash pin: no script change is needed to install the new v_. |
| Self-test | `TestInstalledViewModelProfiles` pins `{ galil }`, `{ glock-18 }`; every other installed v_ must carry **no** block, so the new Five-seveN fails it until pinned. |
| Fallback lengths | Unchanged: `FIVESEVEN_*_ANIM_TIME` and `TestFiveSevenNamedSet` stay. |
| Shell offset | `FIVESEVEN_SHELL_UP/FORWARD/RIGHT` (-10 / 13 / 5) were tuned on the GoldSrc placement; the event places the shell from the eye in world units, independent of the model, so it may no longer meet the drawn ejection port (the Glock 18 at CS:S uses -1.5 / 16 / 3.6). The muzzle flash follows attachment 0 (`StudioViewModelTip` with `poseToBone`): no change. |

## Decisions

| # | Decision | Source |
|---|---|---|
| D1 | The human's `build_five-seven\v_five-seven.mdl` is used **as built** (CS:S position, block present); never hand-moved, never edited by agents. | human, CLAUDE.md P15bu.1 |
| D2 | `TestInstalledViewModelProfiles` gains the pinned row `{ "five-seven", 74.0f, 1.0f }`. The existing near-clip check (every frame of the 11 sequences, skinned with `poseToBone`, nearest depth >= znear + 0.5 u) covers it with no new code. | P15bu.1 / P15bw.1 precedent |
| D3 | Shell start re-tuned by eye on shot-frame screenshots with `tf_muzzle_debug 2` only if the shell does not leave the drawn ejection port; start value the Glock 18's CS:S offsets (-1.5 / 16 / 3.6). Values stay in `fiveseven.h` (the event reads them). | P15br.1 / P15bw.1 practice |
| D4 | p_ model, ground row, sounds, HUD, handling, registry, catalogue, FGD, `BulletForWeapon`, accuracy: unchanged (re-verified by the existing self-tests, not redone). | findings |
| D5 | Docs: `TACTICAL_FORCE.md` Five-seveN section notes the CS:S placement and block; the P15bu.1 section's pinned list reads `{ galil, glock-18, five-seven }` (it still names only the Galil). `scripts\import-dev-assets.bat` Five-seveN comment line notes "a CS:S conversion that carries the P15bu.1 viewmodel block" (comment only, as the Glock 18 line). | consistency |

## Database changes

None.

## API changes

None (no network message, no cvar, no command).

## Environment variables

None. Evidence runs set the existing `TF_LOADOUT_DIR` to `<worktree>\.tools\loadout` and `TF_EXPECT_KIND=test`.

## Tests to define

No new test function. In the fork:

| Test | Change |
|---|---|
| `TestInstalledViewModelProfiles` (`client/tf_viewmodel_style_selftest.cpp`) | pinned list gains `{ "five-seven", 74.0f, 1.0f }`; it then asserts the installed v_ carries the block with fov 74 / znear 1 and that no skinned vertex of any of the 11 sequences is nearer than 1.5 u (bone-weighted: SKIP only if `poseToBone` is missing, so the developer runs the self-test inside a map). |

Run unchanged, must pass and not SKIP with the new model installed: `TestFiveSevenNamedSet` (lengths), `TestMigratedModelsComplete` (11 sequences), `TestMuzzleFlash` (Five-seveN option 11), `TestSkinFrameBoneWeights`, `TestFiveSeven` / `TestFiveSevenContext` / `TestFiveSevenProfile`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestWeaponDataFiles`, and the full self-test set of the test build.

### Existing tests that must change

- **`TestInstalledViewModelProfiles`**: today it asserts `v_five-seven.mdl carries no viewmodel block`; with the Five-seveN pinned it asserts the opposite (block present, fov 74, znear 1) and adds the near-clip check for it. Why: the human's rebuilt model now carries the block by design. The pinned list is the test's documented extension point ("a new converted model adds its row") and P15bw.1 extended it the same way, but per the team rule this changes an existing assertion, so the design waits for the human's confirmation.

## Files to create / change

Fork `redplane/PrimeXT`, branch `tf/p15bx1-five-seven-css-viewmodel` from `tf-base-264`:

- `client/tf_viewmodel_style_selftest.cpp`: the pinned row (D2).
- `game_shared/weapons/fiveseven.h`: `FIVESEVEN_SHELL_UP/FORWARD/RIGHT` and their comment, only if the evidence shows the shell is off (D3).
- `TACTICAL_FORCE.md`: Five-seveN section and P15bu.1 section (D5).

hl, branch `features/p15bx1-five-seven-css-viewmodel` (worktree `.claude/worktrees/p15bx1`):

- `game/primext` gitlink -> the fork merge (`tf-base-265`).
- `scripts/import-dev-assets.bat`: the Five-seveN comment line (D5; no row change, no hash pin).
- `plans/2026-12-14_2026-12-18/p15bx1-five-seven-css-viewmodel/{description.txt, architecture-design.md, implementation-plan.md, evidence/}`.
- Optional, only if the human approves Q2: `CLAUDE.md` and the three `.claude/agents/*.md` wiring blocks, P15bu.1 bullet "today the Galil, fov 74" -> "today the Galil, the Glock 18 and the Five-seveN, fov 74".

Never committed: the v_ / p_ models, anything from the skins folder.

## Contract

```cpp
// client/tf_viewmodel_style_selftest.cpp, TestInstalledViewModelProfiles
static const struct { const char *code; float fov; float znear; } pinned[] = {
	{ "galil", 74.0f, 1.0f }, { "glock-18", 74.0f, 1.0f }, { "five-seven", 74.0f, 1.0f } };
```

```cpp
// game_shared/weapons/fiveseven.h (only if re-tuned; names unchanged, values by eye)
#define FIVESEVEN_SHELL_UP       <float>
#define FIVESEVEN_SHELL_FORWARD  <float>
#define FIVESEVEN_SHELL_RIGHT    <float>
```

## Evidence plan (test build in the worktree's own `dist\x64`, never the user's; `run.bat` 1600x900, no mouse capture / focus steal)

1. `scripts\import-dev-assets.bat` into the worktree dist; log the `skin five-seven: v_five-seven.mdl copied (sha256 e987189f...)` line.
2. Self-tests in a map (`tf_viewmodel_style_selftest`, the weapon-anim, weapons, muzzle and ground self-tests): all pass, the Five-seveN rows not skipped; the near-clip line's nearest depth recorded.
3. `developer 2` log: `TFVIEWMODEL model=models/weapons/five-seven/v_five-seven.mdl profile=model fov=74 ... znear=1`.
4. Screenshots, SP (`+map fy_dust_c11`, `tf_dev_melee_only 0`, `tf_test_give weapon_fiveseven`) and MP listen server (`+maxplayers 4`, `tf_mode classic`): idle; draw_initial mid-frame; reload and reload_empty mid-frames (the deepest hand / magazine frames); holster; a shot frame with `tf_muzzle_debug 2` (muzzle flash at the muzzle, shell from the port).
5. Side-by-side: old model (`v_five-seven_before_cssplace.mdl` = the current main install) vs new, idle, same view, checked against each other before relaying (memory: verify visual evidence first).
6. Real-build smoke run: `scripts\build-game.bat x64`, SP map and listen server, no `Host_Error`.

## Open questions for the human

- **Q1 (confirm):** extend `TestInstalledViewModelProfiles` with the Five-seveN pinned row (the one existing assertion that flips, see above). Recommended: yes.
- **Q2 (optional):** update the P15bu.1 bullet in `CLAUDE.md` and the three agent wiring blocks from "today the Galil" to "today the Galil, the Glock 18 and the Five-seveN" (it is already stale since P15bw.1). Recommended: yes, in this PR.
- **Q3 (FYI):** the p_ model is unchanged (same hash as installed), so the ground row is kept. If the human also meant to rebuild the p_, say so and the ground row is re-tuned.

## Done when

The new v_ model is installed through the import and drawn with profile `model` fov 74 znear 1 in SP and MP; `TestInstalledViewModelProfiles` pins it and passes (no near clip in any frame); every self-test passes in the test build; test and real builds succeed; muzzle and shell sit on the gun in the shot-frame screenshots; evidence in `evidence/`; fork PR merged and tagged `tf-base-265`, hl PR bumps the gitlink; nothing third-party committed.
