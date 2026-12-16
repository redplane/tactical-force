# P15bu.1 implementation plan: CS:S view models drawn the CS:S way, declared by the model

Status: plan approved by the human 2026-12-16; phases A and B DONE (see "Phase A/B result" at the end); phase C waits for the rebuilt v_galil.mdl. Source: `description.txt` and `architecture-design.md` revision 2 (read as the contract; Q2-Q8 answered 2026-12-16; Q7 = Galil fov 74, znear 1). `description.txt` is not edited.

## 0. Phases and what waits for the Galil rebuild

The skins folder is read-only for this task. The rebuild of `build_galil\v_galil.mdl` with the `$keyvalues` block (`make_v_qc.py` then `pxstudiomdl`, then `scripts\import-dev-assets.bat`) is the human's or the designer agent's step.

| Phase | Content | Needs rebuilt Galil? |
|---|---|---|
| A | Fork code: `tf_viewmodel_style` (parser, projection, origin), renderer wiring, `SkinFrame` poseToBone fix, test-build overrides, self-test T1-T4, T6, T7 | No |
| B | Before/after shots with `tf_dev_viewmodel_fov 74` (Source projection on the current block-less Galil) vs `tf_dev_viewmodel_goldsrc 1`; unchanged-weapons shots; SP and MP runs; real-build smoke | No |
| C | T5 "Galil carries the block" (FAILs with the message "v_galil.mdl has no viewmodel block: rebuild build_galil with the P15bu.1 $keyvalues" until the rebuild), the near-clip check on the real block, the Galil evidence 8.3 items 2, 4, 5, 7 with the real block | **Yes** |
| D | CLAUDE.md and 3 agent wiring blocks, `TACTICAL_FORCE.md`, PRs, tag, gitlink | No (the PR can be opened after A and B; the final merge waits for C, per the design "done when") |

Plan: open the fork PR after A+B with T5's Galil row reported as the one expected failure, hold the merge until the rebuild and C are done and the human approves the screenshots.

## 1. Branch / PR plan

- Worktree `D:\big-projects\hl\.claude\worktrees\p15bu1` with its own `dist` (never the human's `dist\x64`, never kill his game).
- Fork `redplane/PrimeXT`: branch `tf/p15bu1-css-viewmodel-support` from `tf-base-257` (latest tag now; re-check, rebase on the tag after P15br.1 if a newer one exists), PR into `master`, merge commit, tag `tf-base-258` (or next free).
- Fork commits with no `Backport-of` trailer (no upstream backport).
- hl: branch `features/p15bu1-css-viewmodel-support` from `master`: gitlink bump, `CLAUDE.md`, `.claude/agents/{architect,developer,product-owner}.md` wiring blocks, this plan, `evidence/`. PR base `master`. Not stacked (P15br.1 is merged, PR #293).
- No engine, mainui, asset, FGD, loadout catalogue, weapon header, registry, back/ground data or version change. No database, no new real-game environment variable or cvar.

## 2. Changes

Fork (`game/primext`):

| File | Change |
|---|---|
| `client/tf_viewmodel_style.h`, `.cpp` | New. Pure (no engine calls): `Profile`, `ParseResult`, `ParseKeyValues`, `ParseResultName`, `Projection`, `Compute`, `OriginUp`, constants (`kDefaultZNear` 1, fov 20-170, znear 0.25-8, `kBlockName`). GoldSrc branch of `Compute` / `OriginUp` is a verbatim copy of today's arithmetic. Parser: quoted or bare tokens, nesting, `//` comments, optional `mdlkeyvalue` wrapper, first `viewmodel` block at any depth, case-insensitive keys, unknown keys ignored. |
| `client/render/gl_studio.h`, `gl_studio_draw.cpp` | `ViewModelProfile( model_t* )` (reads `studiohdr2index` -> `studiohdr2_t` keyvalue text with offset/length checks, parses, one `TFVIEWMODEL warning` per model per session, caches one entry); `ComputeCustomFov` goes through `Compute` and sets `m_flViewmodelFov = fovX`, installs the matrix when `custom`; both call sites (about lines 2251, 3166) use it; `StudioPoseSequence( model_t*, matrix3x4*, int sequence, float frame )` (`StudioPoseSequence0` delegates with 0, 0); `StudioViewModelTip` passes `poseToBone`; `TFVIEWMODEL model=.. profile=.. fov=.. fovX=.. fovY=.. znear=.. up=.. custom=..` line at `developer 2`, once per change of model or window size (both builds). Depth-range hack, scope hide, mirror branches untouched. |
| `client/r_view.cpp` | `view->origin.z += OriginUp( profile, viewsize )` via a small exported `R_ViewModelProfile()`; GoldSrc returns today's sum exactly. |
| `client/tf_back_fit.h`, `.cpp` | `SkinFrame( ..., int onlyBodypart = -1, int *outBone = nullptr, const mposetobone_t *poseToBone = nullptr )`; used as `bones[b].ConcatTransforms( poseToBone->posetobone[b] )` when non-null. |
| `client/tf_back_weapon_draw.cpp`, `client/tf_ground_weapon_draw.cpp` | pass their model's `poseToBone` (null on every installed p_ model, so unchanged). |
| `client/tf_viewmodel_style_selftest.cpp` | New, `#ifdef TF_DEV_TESTS`: command `tf_viewmodel_style_selftest`, cvars `tf_dev_viewmodel_fov` (0 = from model; >0 = treat drawn model as if its block said that fov, znear 1) and `tf_dev_viewmodel_goldsrc` (1 = force GoldSrc). The override hooks sit in `ViewModelProfile` under `#ifdef TF_DEV_TESTS`; the real build has no cvar and no command. |
| `client/CMakeLists.txt` | add the two new .cpp files (the selftest only in the test build, as the neighbouring self-tests). |
| `client/hud_spread_debug.cpp` | register `TF_ViewModelStyle_RegisterSelfTest()` under `TF_DEV_TESTS`. |
| `TACTICAL_FORCE.md` | section "View-model profile (P15bu.1)": the block, fallback, projection, logs, self-test, the model-builder convention (design section 7). |

hl:

| File | Change |
|---|---|
| `game/primext` | gitlink bump to the new tag |
| `CLAUDE.md` | add the section 11 bullet below to Conventions |
| `.claude/agents/architect.md`, `developer.md`, `product-owner.md` | same bullet in each "Project wiring" block (keep in sync; `README.md` of agents only if it mirrors the list: checked at implementation) |
| `plans/.../implementation-plan.md`, `evidence/` | this plan, small screenshots and logs only (no large images, no Valve/CS content) |

Convention text to add (design section 11, verbatim):

> - **Converted view models carry their view settings (P15bu.1):** a v_ model converted from another game (CS:S today) and kept at that game's position carries a `$keyvalues { "viewmodel" { "game" "cstrike_source" "fov" "74" "znear" "1" } }` block in its QC, compiled with pxstudiomdl. `fov` is the source game's view-model FOV in 4:3 degrees (CS:S 74). `znear` defaults to 1. The client reads the block from the model (`client/tf_viewmodel_style.h`) and draws the model with that FOV (offset by zoom and `cl_viewmodel_fov`, widened for the window), that near plane, and no GoldSrc 1-unit drop. A model without the block (every GoldSrc model, and a CS:S model re-placed for GoldSrc) is drawn as before. No weapon header or registry entry is involved, and a CS:S model is never hand-moved. `TestInstalledViewModelProfiles` pins which installed v_ models carry the block (today the Galil, fov 74) and fails if one comes nearer than its near plane + 0.5 u in any frame of its set. A bone-weighted model is skinned with its `poseToBone` (`tf_back_fit::SkinFrame`).

The designer-agent side (`designer.md` section 4a) is already written by the human; not touched here.

## 3. Test cases (`client/tf_viewmodel_style_selftest.cpp`, command `tf_viewmodel_style_selftest`)

- **T1 TestParseKeyValues** (every parser branch): exact pxstudiomdl text of the section 7 block -> Ok, fov 74, znear 1; no znear -> 1; upper-case keys; bare block with no `mdlkeyvalue`; `//` comments; another block before `viewmodel`; nested unknown blocks; unknown keys ignored; null / size 0 / no block -> NoBlock; fov missing, `abc`, 10, 200 -> BadFov; znear 0, 20, `abc` -> BadZNear; unbalanced braces (missing close, extra close) -> Malformed; every non-Ok leaves `fromModel` false; `ParseResultName` for each result; boundary values fov 20 / 170, znear 0.25 / 8 accepted.
- **T2 TestProjectionGoldSrcUnchanged:** GoldSrc profile equals an in-test copy of the legacy formula at 1600x900 cvar 90 (custom false, fovX 106.26), cvar 80, cvar 40 and 130 (clamped), a zoomed view, 1024x768, cvar znear 4 and 2; `OriginUp` -1 / 0 / +1 / 0 / -0.5 for viewsize 120 / 110 / 100 / 90 / 80.
- **T3 TestProjectionModelProfile:** fov 74 at 1600x900 -> 90.27 x 58.95 (+-0.05), near 1, custom; 1024x768 -> fovX 74.0; 1920x1080 equals 1600x900; zoom (player 4:3 40) -> vm 24; fov 54 -> 4:3 54; cvar 100 -> +10; clamps 1 and 170; fovX/fovY ratio equals the world's; `OriginUp` 0 for any viewsize; znear taken from the profile.
- **T4 TestReadProfileFromHeader:** synthetic in-memory `studiohdr_t` + `studiohdr2_t` + text through the header-read helper: valid, `studiohdr2index` 0, keyvalue index/size zero, index past header length, size past end (all -> NoBlock, no crash).
- **T5 TestInstalledViewModelProfiles:** each registry weapon's installed v_ model (SKIP when missing). Pinned list: exactly `{ galil: fov 74, znear 1 }` carry the block (Galil FAILs until rebuild, with the rebuild message). Near-clip check for each model with the block: every sequence of its named set, every frame, `StudioPoseSequence` + `SkinFrame( ..., poseToBone )` (specks skipped), `OriginUp`, project at 1600x900, player fov 90, frustum +6 deg per side; FAIL if a vertex is nearer than zNear + 0.5 (offline expectation 2.16 u for the Galil). GoldSrc models: `INFO` lines only.
- **T6 TestSkinFrameBoneWeights:** installed v_galil idle frame 0 with `poseToBone`: forward-most vertex within 3 u of attachment 0; AK-47 identical with and without (null); SKIP when not installed.
- **T7 TestDevOverrides:** `tf_dev_viewmodel_fov 74` turns a block-less model into fov 74 / znear 1; `tf_dev_viewmodel_goldsrc 1` forces GoldSrc; both restored after.
- **Rebuild-independent T6 caveat:** the installed v_galil is already bone-weighted (flags 0xC0000000), so T6 runs before the rebuild.

Branch coverage: every branch of the parser, `Compute`, `OriginUp` and the header read is hit by T1-T4. The renderer glue (GL calls) is covered by evidence runs, not unit tests (cannot be unit tested without a GL context).

## 4. Existing tests touched

None expected (design 8.4). The new `SkinFrame` parameter is defaulted; T2 pins the GoldSrc branch. If a self-test pinning a literal `view->origin.z -= 1` turns up, I stop and report (design becomes BLOCKED). All existing self-test commands (view tilt, weapon anim, back, ground, tip) are re-run and must pass; `TestBackWeapon`, `TestBackPenetration`, `TestGroundDataFiles` guard the `SkinFrame` change.

## 5. Verification and evidence

Environment for every run: own worktree `dist`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1` (no mouse capture, no focus steal), `scripts\run.bat x64` (1600x900), `developer 2`, `TF_EXPECT_KIND=test` for the test build; `tf_mode classic` for MP.

1. Builds: `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64`, both clean. Real build: `TFVIEWMODEL` lines present, no `tf_dev_*` cvar, no self-test command (checked with `cvarlist`/`cmdlist`).
2. Phase B (no rebuild): all self-tests except T5-Galil green. Galil before/after pairs: `tf_dev_viewmodel_goldsrc 1` (clipped, today) vs `tf_dev_viewmodel_fov 74` (Source projection, same frames: idle, draw_initial, draw, shoot, reload, reload_empty, holster; standing and crouched). Unchanged weapons AK-47, M4A1, AWP, HK USP, Five-seveN, UMP-45, knife, M61 idle: before vs after identical, log `profile=goldsrc custom=0`.
3. Phase C (rebuilt Galil): `tf_viewmodel_style_selftest` 0 failed; Galil SP screenshots of all listed animations, log `profile=model fov=74 fovX=90.27 fovY=58.95 znear=1.00 up=0.00`; CS:S reference by offline render (eye at origin, vertical 58.95 deg, 16:9, near 1) side by side, or the human's CS:S screenshot; `tf_muzzle_debug 2` shot frame for muzzle and shell; zoom behaviour check.
4. MP: listen server `+maxplayers 4`, own Galil view and first-person spectating of a bot holding the Galil; `cl_viewmodel_fov` shift check (SP and MP).
5. Real-build smoke: SP and MP with the Galil in hand, no `Host_Error`.
6. Evidence screenshots are checked against the reference side by side before being called done (visual-evidence rule); human approves on screenshots.

## 6. Database / environment

No database change (no diagram). No new environment variables (`TF_LOADOUT_DIR`, `TF_NO_MOUSE` are existing). README unchanged.

## 7. Risks

- `StudioFormatAttachment` / tracers depend on `m_flViewmodelFov`; set it to the model fov so the muzzle stays right (checked by evidence item 5).
- The Galil rebuild is outside this task; if the designer's block differs from the pinned `{fov 74, znear 1}`, T5 fails and is the signal.

## 8. Questions for the human

1. Hold the fork merge and tag until the Galil is rebuilt and the screenshots approved (plan above), or merge after phase B with T5-Galil as a known failure? The plan assumes: open PR after B, merge after C.
2. Who tells me when the rebuilt `v_galil.mdl` is installed in my worktree `dist` (via `scripts\import-dev-assets.bat`)? I will not touch the skins folder.

## Phase A/B result (2026-12-16)

- Fork PR: redplane/PrimeXT#260 (branch `tf/p15bu1-css-viewmodel-support` from `tf-base-257`, commit 8fa9061e). NOT merged, NOT tagged (held until phase C).
- `tf_viewmodel_style_selftest`: 78 passed, 1 failed; the one failure is the expected "v_galil.mdl carries the viewmodel block" (rebuild missing). `PREVIEW` check: the Galil under fov 74 / znear 1 has its nearest on-screen depth 2.16 u in every frame of its set (the architect's offline value). T6: forward-most Galil vertex 0.26 u from the muzzle with poseToBone, 10.19 u without.
- All other self-test commands run: 0 failed (extract-selftests.txt). `tf_eye_height_selftest` is not a registered command (it printed Unknown command, as before this task).
- Evidence: `evidence/` (cfgs, scripts, extracts, comparison jpgs). Raw PNGs and engine logs stay in the git-ignored `.tools/evidence-raw`.

### Deviations from the plan
1. `StudioPoseSequence( model, out, sequence, cycle )` takes a cycle (0 to 1), not a frame number; T5 converts frame / ( numframes - 1 ).
2. `OriginUp` takes the viewsize as a float (the legacy code compared `pparams->viewsize` as a float with `==`), so a non-integer viewsize keeps its legacy result.
3. `SkinFrame` ignores `poseToBone` for a model without the STUDIO_HAS_BONEWEIGHTS flag (safety; no installed p_ model is affected). The back and ground dev-fit callers pass their model's `poseToBone`.
4. An extra T5 check, `near clip PREVIEW`, measures the Galil under the profile the block will give (fov 74 / znear 1) while the block is not installed, so the projection and pose are verified before the rebuild. It is skipped automatically once the block is installed (the real check takes over).
5. First-person spectating of a bot holding the Galil was NOT screenshot-verified: no spectator harness was found (killing the host starts a new round). The renderer reads the profile from `gHUD.m_iViewModelIndex`, the same index the client uses for a spectated weapon, so it needs no extra code; to be checked with the human or in phase C. MP own-view was run on a listen server (`+maxplayers 4`) with the override: profile=model, no `Host_Error`.
6. The "before" baseline is a real tf-base-257 client build (client dll swapped into the same dist), not only the forced-GoldSrc switch.
7. The worktree reuses the human's imported maps and models (copied without overwriting) because the fy_dust_c11 import hash mismatch skips that map.

## Phase C result (2026-12-16, the rebuilt v_galil.mdl with the block installed by import-dev-assets.bat)

- `tf_viewmodel_style_selftest`: 79 passed, 0 failed. T5: `v_galil.mdl carries the viewmodel block fov 74 znear 1` PASS; real near-clip check PASS (nearest 2.16 u at sequence 5 frame 7, limit 1.5); T6 PASS. All other self-test commands 0 failed (`evidence/extract-selftests-phaseC.txt`).
- Galil with the real block, no override: SP standing and crouched (idle, draw, shoot, reload, holster), MP listen server (own view, firing): `TFVIEWMODEL ... profile=model fov=74.00 fovX=90.27 fovY=58.95 znear=1.00 up=0.00 custom=1`, no cut edge. `tf_muzzle_debug 2`: the marker sits at the barrel tip, shells leave the port. Real-build SP and MP smoke with the real block: no Host_Error.
- First-person spectating cannot be driven: the game code has no spectator or observer-follow mode (only the free-roaming intermission `StartObserver`; the `iuser1` / `iuser2` observer fields are commented out in `client/entity.cpp`; `spectate` is proxy-only). The renderer reads the held model from `gHUD.m_iViewModelIndex`, so it will follow whatever a future spectator sets.
- CS:S reference: not rendered offline (no CS:S install here); the placement and size follow from the same projection (fov 74, near 1, eye at the model origin) and the near-clip proof. A CS:S screenshot from the human would replace it.
- Phone images: `evidence/phone/`.
