# P15bu.1: CS:S view models are drawn the CS:S way, declared by the model itself: architecture design

- **Task:** P15bu.1 (`plans/2026-12-14_2026-12-18/p15bu1-css-viewmodel-support/`). Feature: F15bu.1 (not yet in `features.md`; the product-owner adds it). `description.txt` is an architect draft, owned by the product-owner.
- **Revision 2 (2026-12-16):** the human approved Q2-Q6 as proposed. For Q1 he asked that the field of view come from information in the model. This revision replaces the hard-coded CS:S profile and the registry column `viewModelStyle` with a `$keyvalues` block compiled into the v_ model (sections 3 and 4).
- **Depends on:** **P15br.1** (the Galil on the human's ACE 23 CS:S model), then **a rebuild of `build_galil\v_galil.mdl` that carries the block** (section 6; the model builder does it, not this task). The code can be built and self-tested before the rebuild. The Galil evidence needs it. Builds on done work: P15p (`tf_viewmodel::kMirrored false`), P15r (`target_view` tilt), P15u (named set), P13t (`StudioViewModelTip`), P13j (`tf_back_fit::SkinFrame`).
- **Branches:** fork `tf/p15bu1-css-viewmodel-support` from the latest `tf-base-N` (after P15br.1's tag), PR into `master`, tag `tf-base-N+1`; hl `features/p15bu1-css-viewmodel-support` (gitlink, CLAUDE.md + the three agent wiring blocks, plan, evidence). No engine, mainui, asset, FGD, catalogue or weapon-header change. Work in a worktree with its own `dist`.
- **Status: ready, awaiting human confirmation** of this revision (Q7-Q8 answered by the human 2026-12-16, section 10). No existing self-test has to change (section 8.4).
- **Author:** architect agent, 2026-12-16. No production code.

## 1. Goal

A v_ model converted from Counter-Strike: Source carries its view-model settings (field of view, near plane) in a `$keyvalues` block. The client draws any model that has the block with those settings and at the CS:S eye position, so it is never clipped and looks as in CS:S. A model without the block is drawn exactly as today.

## 2. Root cause (confirmed on the installed file; unchanged from revision 1)

- **Affected model:** only the Galil. The installed `models\weapons\galil\v_galil.mdl` (MD5 `658379da...`) is byte-identical to `skins\build_galil\v_galil.mdl`. Its QC says "At the ORIGINAL CS:S position". The Five-seveN and the UMP-45 are CS:S-format models that were re-placed for GoldSrc.
- **How the game draws a v_ model today:**
  - With the world projection: 106.26 x 73.74 deg at 16:9 and near plane `Z_NEAR` 4 u.
  - `ComputeCustomFov` (`gl_studio_draw.cpp:3057`) sets a custom projection only when `cl_viewmodel_fov` differs from 90.
  - `r_view.cpp` lowers the model 1 u, plus the viewsize fudge.
- **Measured nearest on-screen depth** (every vertex, every frame, bone x poseToBone for bone-weighted models). The Galil in the GoldSrc projection:

  | idle | draw | shoot | reload |
  |---|---|---|---|
  | 3.84 | 3.19 | 3.21 | 3.11 |

  All are inside the 4 u near plane, so the model is **clipped**. With the CS:S projection (FOV 74 -> 90.27 x 58.95 deg, near 1, no lowering) the nearest depth is 2.71 or more, and 2.16 or more with the frustum widened 6 deg for the tilt, so nothing is clipped. GoldSrc-built weapons stay at 4.4 u or more (the AWP draw 3.66 and the M4A1 reload 3.81 are slight existing dips: Q5, left).
- **Second finding:** `tf_back_fit::SkinFrame` ignores `poseToBone`. On bone-weighted models (flags `0xC0000000`: the installed v_galil and v_five-seven) this can misplace the P13t first-person muzzle tip. It is fixed here (D7).

## 3. Research: what CS:S uses, and what our .mdl can carry

**V** = verified on this machine. **M** = from memory of the Source code, not checkable here (the CS:S client code is not public; the public Source SDK 2013 has only the HL2-family games).

| # | Fact | Source |
|---|---|---|
| R1 | The CS:S v_ model files hold **no** field of view: `v_rif_galil.mdl`, `v_pist_fiveseven.mdl` and `v_pist_glock18.mdl` (IDST v48, `skins\raw\`) have `eyeposition` (0, 0, 0), an **empty** keyvalue section (`keyvaluesize` 0) and `flags` 0x1 (auto hitboxes). | V (header read) |
| R2 | The Crowbar decompiles (`skins\output\v_rif_galil.qc`, `v_pist_fiveseven.qc`, `v_pist_glock18.qc`, `v_smg_ump45.qc`) have no `$keyvalues`, `$eyeposition`, `$origin` or FOV. They contain only `$illumposition` (a lighting point), `$attachment`, `$bbox`, `$cbox`, `$definebone` and the sequences. | V |
| R3 | The CS:S weapon script (`Downloads\ace23-galil_mrdfps\custom\Galil\scripts\weapon_galil.txt`) has **no** FOV key. It has `viewmodel`, `BuiltRightHanded`, `MuzzleFlashScale` and `ModelBounds { Viewmodel { Mins "-6 -8 -15" Maxs "36 4 0" } }`. | V |
| R4 | In Source the view model is drawn at the eye: the model origin is the eye point, with no lowering. Our measurement agrees: at the CS:S projection with origin = eye, the ACE 23 sits where a CS:S rifle sits and nothing is clipped. | M, consistent with V measurement |
| R5 | The view-model FOV is set **per game in client code**, not per model or weapon: `ClientModeCSNormal::GetViewModelFOV()` returns **74** in CS:S. HL2 uses the cheat cvar `viewmodel_fov` 54. CS:GO uses `viewmodel_fov` 60 (54-68). Garry's Mod is the per-weapon exception (`SWEP.ViewModelFOV`, default 62). | M |
| R6 | Source `CViewRender::SetUpView`: `zNearViewmodel = 1`; `fovViewmodel = GetViewModelFOV() - (default_fov - fov)` (zoom offset); then widened for the screen like the world (`ScaleFOVByWidthRatio`, the FOV being 4:3 horizontal degrees). | M |
| R7 | Our pipeline compiles CS:S conversions with **PrimeXT `pxstudiomdl`** (needed for `$boneweights`; `build_galil\pxstudiomdl.log`). It supports the Source **`$keyvalues { ... }`** QC command (`utils/pxstudiomdl/studiomdl.cpp:4793`, `Option_KeyValues` 1019) and writes the text into `studiohdr2_t.keyvalueindex / keyvaluesize` (`write.cpp:64`, `1284`; `engine/studio.h:205-224`), reachable from `studiohdr_t.studiohdr2index`. The text is `mdlkeyvalue\n{\n<block> {\n"key" "value" ... }\n}\n`. | V (source read) |
| R8 | Installed v_ models: galil, five-seven and ump-45 (pxstudiomdl) have a `studiohdr2` with an **empty** keyvalue section. Every other installed v_ model (Valve `studiomdl.exe`) has `studiohdr2index` 0. Today no model carries the block, so "no block = GoldSrc" keeps every weapon unchanged. | V |
| R9 | Fields that survive in our v10 .mdl: `name`, `eyeposition` (vec3), `flags`, bone, attachment (`name[32]`), sequence, texture and bodypart names, and with pxstudiomdl also `studiohdr2` keyvalues and per-sequence keyvalues. | V (`engine/studio.h`) |

Conclusion: CS:S has no per-model FOV to copy, so the model builder must **record the CS:S game's value** (R5, R6) when converting. The carrier is the one built for this purpose: the model's keyvalues (R7).

## 4. Decisions

| # | Point | Decision |
|---|---|---|
| D1 | Carrier | **A `$keyvalues` block named `viewmodel`** in the v_ model's QC, compiled by pxstudiomdl into the model's `studiohdr2` keyvalues. Rejected: `$eyeposition` (holds one point, its meaning is the monster eye, and a FOV would have to be hidden in a coordinate); a marker attachment or bone named like `fov_74` (takes attachment slots that are pinned 0 muzzle / 1 shell / 3-5 `target_view`, and puts a value inside a name); sequence or texture name conventions (fragile, collide with the named sets); the registry / header column of revision 1 (the setting would sit apart from the model it describes; dropped). |
| D2 | Block contents (convention, section 7) | `fov` (required): the source game's view-model FOV in **4:3 horizontal degrees**, Source convention. `znear` (optional, default 1): the near plane in units. `game` (optional, informative, e.g. `cstrike_source`). Keys are case-insensitive. Unknown keys are ignored. Valid ranges: `fov` 20-170, `znear` 0.25-8. |
| D3 | Fallback | No `studiohdr2`, no keyvalues, or no `viewmodel` block: **GoldSrc**, today's code path exactly. A `viewmodel` block with a missing or out-of-range `fov`, or a bad `znear`: GoldSrc, plus one `TFVIEWMODEL warning model=<name> reason=<...>` line per model per session. |
| D4 | Projection (pure, testable) | `tf_viewmodel_style::Compute( const Profile &p, cvarFov, cvarZNear, viewFovX, viewFovY, width, height )` returns `{ fovX, fovY, zNear, custom }`. **GoldSrc profile:** today's arithmetic, unchanged: fovX = clamp(cvarFov, 50, 120) - (90 - viewFovX); fovY from fovX and the aspect; zNear = cvarZNear; custom = (fovX != viewFovX). **Model profile:** the player's 4:3 FOV is pl = 2 atan( tan(viewFovY/2) x 4/3 ); vm = p.fov + (clamp(cvarFov) - 90) - (90 - pl), clamped to [1, 170]; fovY = 2 atan( tan(vm/2) x 3/4 ); fovX = 2 atan( tan(fovY/2) x width/height ); zNear = p.zNear; custom = true. For the Galil with `fov 74` at 1600x900: 90.27 x 58.95, near 1. |
| D5 | Eye position | `view->origin.z += tf_viewmodel_style::OriginUp( profile, viewsize )`. GoldSrc returns today's sum: -1, then 0 / +1 / 0 / -0.5 at viewsize 110 / 100 / 90 / 80. A model profile returns 0 (Q2, approved). Bob, sway and shake stay the game's (Q4, approved). The `target_view` tilt is unchanged. |
| D6 | Which model, when | The renderer reads the profile from the **drawn model's header** (`GET_VIEWMODEL()->model` / `gHUD.m_iViewModelIndex`), cached per `model_t*`. `r_view.cpp` uses the same cache. First-person spectating, weapon switches and the dev meter need no extra code. There is no registry or header change. |
| D7 | Bone-weighted skinning | `tf_back_fit::SkinFrame` gets an optional `const mposetobone_t *poseToBone = nullptr`, used as `bones[b].ConcatTransforms( poseToBone->posetobone[b] )`, like the renderer. `StudioViewModelTip` passes its model's `poseToBone`; the back and ground draws pass theirs (null on every installed p_ model: results unchanged). |
| D8 | Renderer | `ComputeCustomFov` calls `Compute` with the model's profile, sets `m_flViewmodelFov = fovX` (so `StudioFormatAttachment` maps attachments, the tip and tracers between the projections) and installs the matrix when `custom`. Both call sites (2251, 3166) use it. The depth-range hack, the scope hide and the (dead) mirror branches are unchanged. |
| D9 | `cl_viewmodel_fov` | Shifts a model profile by the same degrees as a GoldSrc one (Q3, approved). No new real-game cvar. |
| D10 | Logs | Both builds, `developer 2`: `TFVIEWMODEL model=<name> profile=<goldsrc\|model> fov=<block fov or -> fovX=.. fovY=.. znear=.. up=.. custom=<0\|1>`, once per change of model or window size. Also the warning line of D3. |
| D11 | Test-build tools | `tf_dev_viewmodel_fov` (test build only): 0 = from the model (default); > 0 = treat the drawn model as if its block said `fov <value>` (znear 1). This allows Source-projection screenshots of the not-yet-rebuilt Galil and quick FOV comparisons. `tf_dev_viewmodel_goldsrc 1` forces GoldSrc for before/after pairs. Plus the self-test command (section 8). |
| D12 | SP / MP | Client rendering only, the same in SP and MP. Evidence covers both, plus first-person spectating. |

## 5. Contract

`client/tf_viewmodel_style.h` (pure: no engine calls; the header read is in the renderer):

```cpp
namespace tf_viewmodel_style
{
constexpr float kDefaultZNear = 1.0f;	// a block without znear: the Source zNearViewmodel
constexpr float kMinFov = 20.0f, kMaxFov = 170.0f, kMinZNear = 0.25f, kMaxZNear = 8.0f;
constexpr const char *kBlockName = "viewmodel";

struct Profile { bool fromModel = false; float fov = 0.0f; float zNear = 0.0f; };	// fromModel false = GoldSrc
enum class ParseResult { NoBlock, Ok, BadFov, BadZNear, Malformed };
// text = the model's keyvalue text (studiohdr2 keyvalueindex / keyvaluesize; may be null / 0)
ParseResult ParseKeyValues( const char *text, int size, Profile &out );
const char *ParseResultName( ParseResult r );

struct Projection { float fovX; float fovY; float zNear; bool custom; };
Projection Compute( const Profile &p, float cvarFov, float cvarZNear, float viewFovX, float viewFovY, int width, int height );
float OriginUp( const Profile &p, int viewsize );
}
```

Parser: tokens are quoted or bare, `{` `}` nest, `//` comments are skipped. The optional `mdlkeyvalue { ... }` wrapper of R7 is accepted, as is a bare block. The first `viewmodel` block at any depth wins.

Renderer (`gl_studio.h` / `gl_studio_draw.cpp`): `const tf_viewmodel_style::Profile &ViewModelProfile( model_t *mod )` reads `hdr->studiohdr2index` -> `studiohdr2_t` -> keyvalues, parses, warns once, and caches one entry (`m_profileModel`, `m_profile`). `r_view.cpp` reaches it through a small exported `R_ViewModelProfile()`. Also new: `bool StudioPoseSequence( model_t *mod, matrix3x4 *out, int sequence, float frame )` (`StudioPoseSequence0` calls it with 0, 0).

`tf_back_fit::SkinFrame( ..., int onlyBodypart = -1, int *outBone = nullptr, const mposetobone_t *poseToBone = nullptr )`.

## 6. The current Galil

`build_galil\v_galil.mdl` must be **recompiled with the block**: `make_v_qc.py` emits it after `$flags 0` (section 7), then pxstudiomdl compiles, then `scripts\import-dev-assets.bat` (`call :skin galil`, no hash pin) installs it.

- **Who:** the human or his designer / model-build agent. The skins folder is read-only for the hl agents (P15br.1 D2), so the developer of this task does not edit it.
- **Order:** P15br.1 merged, then the Galil rebuild, then this task's Galil evidence. The code, the self-tests T1-T4 / T6-T7 and the before/after pairs (with `tf_dev_viewmodel_fov 74`) can be done before the rebuild. T5's "the Galil carries the block" check fails until the rebuild, with a message naming the missing rebuild.
- **Other models:** the Five-seveN and UMP-45 get **no** block (they are placed for GoldSrc).

## 7. Model-builder convention (for the designer / model-build agent and the human)

When a v_ model is converted from another game and **kept at that game's position**, its QC carries:

```
// view-model settings of the source game (P15bu.1); the game reads them from the compiled model
$keyvalues
{
	"viewmodel"
	{
		"game"	"cstrike_source"
		"fov"	"74"
		"znear"	"1"
	}
}
```

- **Compile:** with pxstudiomdl (Valve's `studiomdl.exe` has no `$keyvalues`; it would drop the block).
- **CS:S values:** `fov` 74, `znear` 1 (R5, R6; the CS:S defaults, chosen by the human for the Galil, Q7).
  - For a model from another Source game, use that game's view-model FOV: HL2 54, CS:GO 68 at the default setting.
  - `fov` is in 4:3 horizontal degrees.
- **When to omit the block:** if the model is re-placed for GoldSrc (pushed back for the 4 u near plane, as the Five-seveN and UMP-45 were). Never hand-move a model that carries the block.
- **Checking a build:** the builder checks the block with his check script: the keyvalue text of the compiled .mdl contains `viewmodel` and `fov`. `tf_viewmodel_style_selftest` T5 is the game-side check.

## 8. Tests

### 8.1 Build

`scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` clean in the worktree. The real build has the profile code and the `TFVIEWMODEL` lines, and no `tf_dev_*` cvar or self-test command.

### 8.2 New self-test `client/tf_viewmodel_style_selftest.cpp` (`#ifdef TF_DEV_TESTS`, command `tf_viewmodel_style_selftest`)

- **T1 `TestParseKeyValues`:** the exact text pxstudiomdl writes for the section 7 block -> Ok, fov 74, znear 1. Also:
  - no `znear` -> 1; upper-case keys; a bare block without `mdlkeyvalue`; comments; another block before `viewmodel`; nested unknown blocks;
  - null / size 0 / no block -> NoBlock;
  - `fov` missing, `abc`, 10 or 200 -> BadFov; `znear` 0 or 20 -> BadZNear; unbalanced braces -> Malformed;
  - every non-Ok result leaves `fromModel` false;
  - `ParseResultName` for each result.
- **T2 `TestProjectionGoldSrcUnchanged`:** the GoldSrc profile equals a copy of the legacy formula for:
  - 1600x900 at cvar 90 (custom false, fovX 106.26), cvar 80, cvar 40 / 130 (clamped), a zoomed view, 1024x768, znear 4 and 2.
  - `OriginUp` -1 / 0 / +1 / 0 / -0.5 for viewsize 120 / 110 / 100 / 90 / 80.
- **T3 `TestProjectionModelProfile`:** fov 74 at 1600x900 -> 90.27 x 58.95 (+- 0.05), near 1, custom. Also:
  - 1024x768 -> fovX 74.0; 1920x1080 = 1600x900;
  - zoom (player 4:3 40 deg) -> vm 24; fov 54 -> 4:3 54; cvar 100 -> +10;
  - clamps 1 / 170; the fovX / fovY ratio equals the world's; `OriginUp` 0.
- **T4 `TestReadProfileFromHeader`:** a synthetic in-memory `studiohdr_t` + `studiohdr2_t` + text goes through the renderer's header-read helper (pure part: offset checks). An index past the header length -> NoBlock, no crash.
- **T5 `TestInstalledViewModelProfiles`:** for every registry weapon's installed v_ model (SKIP when missing):
  - **Pinned list:** the models that carry the block are exactly `{ galil: fov 74, znear 1 }`. A new converted model adds its row here. The Galil row FAILs with "v_galil.mdl has no viewmodel block: rebuild build_galil with the P15bu.1 $keyvalues" until the rebuild.
  - **Near-clip check, for each model with the block:** every sequence of its set (found by name), every frame. Pose with `StudioPoseSequence`, skin with `SkinFrame( ..., poseToBone )` (specks skipped), apply `OriginUp`, and project with its profile at 1600x900, player FOV 90, frustum widened 6 deg per side for the `target_view` tilt. FAIL if a vertex is nearer than `zNear + 0.5`. The offline value for the Galil at fov 74 is a worst of 2.16 u.
  - GoldSrc models get the same measurement as `INFO` lines only.
- **T6 `TestSkinFrameBoneWeights`:** the installed v_galil, idle frame 0, with `poseToBone`: the forward-most vertex is within 3 u of attachment 0 (the muzzle). An AK-47 gives identical points with and without (null). SKIP when not installed.
- **T7 `TestDevOverrides`:**
  - `tf_dev_viewmodel_fov 74` turns a block-less model into fov 74 / znear 1;
  - `tf_dev_viewmodel_goldsrc 1` forces GoldSrc;
  - both are restored after.

### 8.3 Evidence (test build, worktree `dist`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`, no focus steal, `scripts\run.bat x64` 1600x900, `developer 2`)

1. `tf_viewmodel_style_selftest` with 0 failed after the Galil rebuild; every other self-test command as before (view tilt, weapon anim, back, ground).
2. **Galil, SP** (rebuilt model): screenshots of idle, draw_initial, draw, shoot mid-burst, reload, reload_empty and holster, standing and crouched. No cut edge. The log shows `TFVIEWMODEL ... profile=model fov=74 fovX=90.27 fovY=58.95 znear=1.00 up=0.00`.
3. **Before/after pairs** of the same frames: `tf_dev_viewmodel_goldsrc 1` (today's look, clipped) next to the default.
4. **CS:S reference:** there is no CS:S install here. Use an offline render of the same model with the CS:S camera (eye at the model origin, vertical 58.95 deg, 16:9, near 1) side by side with the game shot. A CS:S screenshot from the human replaces it if he has one (Q7).
5. **Muzzle and shell** on a shot frame (`tf_muzzle_debug 2`).
6. **Unchanged weapons:** AK-47, M4A1, AWP, HK USP, Five-seveN, UMP-45, knife and M61 idle shots, before vs after, identical. The log shows `profile=goldsrc custom=0`.
7. **MP:** listen server `+maxplayers 4`, `tf_mode classic`. Own Galil view, and first-person spectating of a bot that holds the Galil.
8. **Real-build smoke:** SP and MP load with the Galil in hand, no `Host_Error`, no `tf_dev_*` cvar.

### 8.4 Existing tests that must change

None. The new `SkinFrame` parameter is defaulted, no registry or weapon header changes, and T2 pins the GoldSrc branch. If a self-test pinning the literal `view->origin.z -= 1` turns up, it is reported and this design becomes BLOCKED.

## 9. Files

Fork (`game/primext`):

| File | Change |
|---|---|
| `client/tf_viewmodel_style.h`, `.cpp` | new (section 5) |
| `client/render/gl_studio_draw.cpp`, `gl_studio.h` | `ViewModelProfile`, `ComputeCustomFov` through `Compute`, `StudioPoseSequence`, `StudioViewModelTip` passes `poseToBone`, `TFVIEWMODEL` lines |
| `client/r_view.cpp` | `OriginUp` |
| `client/tf_back_fit.h`, `.cpp`; `client/tf_back_weapon_draw.cpp`, `client/tf_ground_weapon_draw.cpp` | `poseToBone` (D7) |
| `client/tf_viewmodel_style_selftest.cpp` | new; command and the two `tf_dev_` cvars |
| `client/CMakeLists.txt` | add the two new .cpp files |
| `client/hud_spread_debug.cpp` | register `TF_ViewModelStyle_RegisterSelfTest()` |
| `TACTICAL_FORCE.md` | "View-model profile (P15bu.1)": the block, the fallback, the projection, the logs, the self-test |

hl: the gitlink, `CLAUDE.md` plus the three agent wiring blocks (section 11), the plan and the evidence. The model-builder convention of section 7 is in the designer agent's instructions, section 4a (Q8).

## 10. Open questions

- Q1-Q6 from revision 1 are answered. Q1 is replaced by this design; Q2-Q6 keep their defaults.
- **Q7 CS:S FOV value (answered by the human, 2026-12-16):** use the CS:S defaults for the Galil: `fov 74`, `znear 1`.
- **Q8 Designer instructions (answered by the human, 2026-12-16):** the section 7 convention is written into the designer agent, `D:\big-projects\tactical-force\blender\.claude\agents\designer.md` section "4a. View-model settings of a CS:S (Source) v_ model"; the hl CLAUDE.md line (section 11) points to it.

## 11. Proposed convention (CLAUDE.md and the three agent wiring blocks)

> - **Converted view models carry their view settings (P15bu.1):** a v_ model converted from another game (CS:S today) and kept at that game's position carries a `$keyvalues { "viewmodel" { "game" "cstrike_source" "fov" "74" "znear" "1" } }` block in its QC, compiled with pxstudiomdl. `fov` is the source game's view-model FOV in 4:3 degrees (CS:S 74). `znear` defaults to 1. The client reads the block from the model (`client/tf_viewmodel_style.h`) and draws the model with that FOV (offset by zoom and `cl_viewmodel_fov`, widened for the window), that near plane, and no GoldSrc 1-unit drop. A model without the block (every GoldSrc model, and a CS:S model re-placed for GoldSrc) is drawn as before. No weapon header or registry entry is involved, and a CS:S model is never hand-moved. `TestInstalledViewModelProfiles` pins which installed v_ models carry the block (today the Galil, fov 74) and fails if one comes nearer than its near plane + 0.5 u in any frame of its set. A bone-weighted model is skinned with its `poseToBone` (`tf_back_fit::SkinFrame`).

## 12. Done when

- Fork and hl PRs are merged with the tag and the gitlink bump.
- The Galil is rebuilt with the block.
- Test and real builds are clean.
- `tf_viewmodel_style_selftest` shows 0 failed, and every existing self-test passes.
- The section 8.3 evidence is in `evidence/` and approved by the human on screenshots.
- CLAUDE.md, the three wiring blocks and `TACTICAL_FORCE.md` carry the rule.
- No engine file or human model file was edited by this task.
