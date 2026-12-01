# P14j implementation plan: studio additive (and masked) embedded textures

STATUS: IMPLEMENTED (plan approved by the human 2026-12-01, Q-A and Q-B at their defaults). Result in section 7. Developer plan, 2026-12-01. Contract: `description.txt` + `architecture-design.md`
(APPROVED 2026-12-01, Q1 every model, Q2 masked too). 

## 1. Branch / PR plan and workspace

| Repo | Branch | Base | Result |
|---|---|---|---|
| fork `redplane/PrimeXT` | `tf/p14j-studio-additive-textures` | tag `tf-base-81` (created and checked out in the worktree) | PR into fork `master`, merge, tag **`tf-base-82`** |
| `redplane/tactical-force` (hl) | `features/p14j-studio-additive-textures` | `origin/main` (15f446a, has PR #94) | gitlink -> `tf-base-82`, this plan with a result section, `evidence/` screenshots and logs; PR ready for review; merged by me after the tests pass |

Nothing unmerged to stack on. No Backport trailer (upstream SNMetamorph/PrimeXT master has the same logic, checked by the architect).
Workspace: worktree `D:\big-projects\hl-p14j` (created), fork submodule initialised. Engine, both game kinds and
`import-dev-assets.bat` run in that worktree's own `dist\x64`. I never touch `D:\big-projects\hl` or its `dist\x64`; I record
`xash3d.exe` PIDs before each launch and `taskkill /pid` only my own; a second instance uses `-rodir D:/Games` and its own `-log`.
The engine submodule is never edited.

## 2. Changes (fork `game/primext`)

New:
- `client/render/tf_studio_blend.h`: header-only, no GL. `namespace tf_studio_blend { enum class DrawClass : unsigned char { Opaque, AlphaTest, AlphaBlend, Additive }; DrawClass Classify( int flags, bool textureHasAlpha, bool alphaToCoverage ); bool CastsShadow( DrawClass ); bool InTransList( DrawClass ); }`, rules exactly as design section 5. It takes plain ints and uses `static_assert`-checked local copies of the bit values from `engine/studio.h`, so the self-test does not need renderer headers.
- `client/tf_studio_blend_selftest.cpp` (`TF_DEV_TESTS` only): command `tf_studio_blend_selftest`, registered like `TF_Scope_RegisterSelfTest` (a `TF_StudioBlend_RegisterSelfTest()` called next to it), plus the CMake entry in `client/CMakeLists.txt` next to `scope_selftest.cpp`.

Changed:
- `engine/studio.h` (renderer-local flag block, next to `STUDIO_NF_HAS_ALPHA`): `#define STUDIO_NF_TF_ADDITIVE_BLEND (1<<22)`. I grep the whole fork that bit 22 is unused before taking it, else the next free bit. Never written to a model file (set at load time on the in-memory material only).
- `client/render/gl_studio_init.cpp` `LoadStudioMaterials`, in the `else` (embedded texture) branch after `gl_diffuse_id = embeddedTexture`:
  - masked: if the uploaded embedded texture reports an alpha channel (`GetFlags() & TF_HAS_ALPHA`), set `STUDIO_NF_HAS_ALPHA` (the existing alpha path, shader unchanged);
  - additive without alpha: set `STUDIO_NF_TF_ADDITIVE_BLEND`.
  The external-texture branch (`IMAGE_EXISTS( diffuse )`) is not touched (acceptance 2).
- `client/render/gl_studio_draw.cpp`:
  - `AddMeshToDrawList` (~2322): `transparent` / `solid` derive from `Classify`; an `Additive` mesh goes to `trans_list` with the same view-distance code as other translucent meshes; skipped in `RP_SHADOWVIEW` (`!CastsShadow`) and in a light pass (no dynamic light on additive).
  - `ShaderSceneForward` (~3247): an `Additive` class adds the directive `ADDITIVE_BLENDING` (not `ALPHA_BLENDING`). Every other material compiles exactly the defines it has today (risk 9.1). The shader cache key does not change.
  - diffuse-factor uniform (~3937): the `a = 0.65` additive factor is not used for the `Additive` class (alpha 1; rgb scaled by `renderamt` only for a translucent entity).
  - `RenderTransMesh` (~4128): for `Additive`, `pglBlendFunc( GL_ONE, GL_ONE )` and `GL_DepthMask( GL_FALSE )`, depth test stays on, state restored after the mesh.
- `game_dir/glsl/forward/scene_studio_fp.glsl`: `#if defined( ADDITIVE_BLENDING )` branch: output `rgb * diffuseFactor.rgb`, alpha 1. `scene_studio_vp.glsl` only if a varying turns out to be needed (not expected).
- `TACTICAL_FORCE.md`: a short renderer note (rule, flag bit, test command).

Test-build helper (see Q-A): `tf_dev_npc_head` cvar in the NPC code, `#ifdef TF_DEV_TESTS`, so the head is reproducible for before/after pairs.

Embedded-masked fallback (design risk 9.2): if FWGS does not report `TF_HAS_ALPHA` for an embedded masked texture I log it and say so in the result; I add no shader palette-index-255 code without asking (no installed model has a masked texture, so it cannot be seen on screen). Default: document the gap.

hl: gitlink `tf-base-82`, this folder (plan, evidence). No FGD change, no back-weapon or ground data file (no weapon), no env var, no DB diagram change.

## 3. Test cases

Self-test (test build, `tf_studio_blend_selftest`, prints `tf_studio_blend_selftest: N passed, M failed`; the log goes in `evidence/`):
- `TestStudioBlendClassify`: none -> Opaque; additive, no alpha -> Additive; additive + alpha -> AlphaBlend; additive + alpha + alpha-to-coverage -> not AlphaBlend; additive + fullbright -> Additive; additive + chrome -> Additive; masked, no alpha -> AlphaTest; masked + alpha -> AlphaBlend; masked + alpha + a2c -> AlphaTest; flatshade / chrome / fullbright alone -> Opaque. `CastsShadow` and `InTransList` asserted for all four classes (shadow false only for Additive; trans list true only for AlphaBlend and Additive). Every branch of `Classify` is hit.
- `TestStudioBlendBlackops`: when `models/npc/blackops/blackops.mdl` is readable, a small header reader lists the textures: `Laser_beam`, `Laserfront`, `Glass2`, `lens`, `dot2`, `nvg_beam` (and the chrome-additive `GlassEfect_Chrome`, `Lente_Chrome`, `reflection`) classify `Additive` with no external texture; every other texture `Opaque`. SKIP with a printed line when the file is absent.
- Untestable here: the GLSL, draw list and blend state (need a GL context); covered by the screenshots in section 4.

Existing tests touched: none. The self-test is compiled out of the real build.

## 4. Screenshot and run evidence (judged by eye by the human; saved under `evidence/`)

Test build, own `dist\x64`, `gl_renderer 1`, `scripts\run.bat x64 +map <map>`. Before = game DLLs of `tf-base-81`, after = this branch; same map, same spot, same head.

1. **Laser** (head 01), before and after, on a **dark** background (dark wall or dim corner) and a **bright** background (white or sky-lit wall), at about 2 m and 10 m: 8 images.
2. **Head 02 goggles** (glass), close side view, before and after: 2 images.
3. **Head 03** night-vision lens and dot, close, before and after: 2 images.
4. After only: the beam hidden behind a wall (depth test), and no beam shadow on the floor.
5. **Unchanged check:** two view models (the default pistol and one rifle) and a second player model on a listen server, before and after, same pose (about 6 images), plus a close-up of an NPC head with no additive texture. The human compares the pairs for any difference.
6. Logs: the self-test result; listen server `+maxplayers 4` with a second client, no `Host_Error`, no GL error lines; real-build smoke run (`scripts\build-game.bat x64`, single-player map with an NPC and the listen server). Evidence runs use `TF_EXPECT_KIND=test`; the smoke run the real kind.

Screenshots are cropped or downscaled and size-checked before commit; no Valve or CS content is committed.

## 5. Verify and PR order

1. `scripts\build-engine.bat x64`, `scripts\build-game.bat x64 test`, `scripts\build-game.bat x64`: clean, no new warnings in touched files.
2. Self-test, then the screenshot set; report the pairs to the human for approval.
3. Fork PR `P14j: studio renderer draws embedded additive and masked textures`, merge, tag `tf-base-82`; then the hl PR (gitlink, plan with a result section, evidence), ready for review, merged after the checks pass.

## 6. Questions (defaults in bold)

- Q-A: add the test-build-only `tf_dev_npc_head` cvar for reproducible head choice (the head is random today, `npc_human.cpp:480`, with no command)? **Yes.** Alternative: spawn repeatedly and read the head from the `TFNPC` spawn log line.
- Q-B: if FWGS reports no alpha for embedded masked textures, add the shader palette test (untestable on screen) or document the gap? **Document the gap, ask before adding shader code.**

No contradiction found in `description.txt`.

## 7. Result (2026-12-01)

Fork PR redplane/PrimeXT#83 (merge commit c1918823), tag **tf-base-82**; hl gitlink = tf-base-82.

**Deviations from the plan (all small)**
- **Embedded masked textures: no change.** The existing code already alpha-tests a `STUDIO_NF_MASKED` mesh without `STUDIO_NF_HAS_ALPHA` (`DrawSingleMesh`: `GL_AlphaTest( GL_TRUE )`, the solid path). Setting `HAS_ALPHA` would have moved it into the sorted alpha-blend path (worse, not GoldSrc). So `LoadStudioMaterials` only sets the new flag for embedded additive textures; `Classify` still returns `AlphaTest` for a masked mesh without alpha (rule, self-test, documented). No installed model has one, so nothing to check on screen (Q-B gap documented, no shader workaround added).
- Bit `1<<22` of the material flags was unused anywhere in the fork (grep of client, engine, common, game_shared), so `STUDIO_NF_TF_ADDITIVE_BLEND = (1<<22)` in `engine/studio.h`.
- `Classify( additive/masked, alpha, a2c )` for alpha + a2c returns `Opaque` (as the design table: that case is drawn in the solid pass with alpha-to-coverage today).
- `tf_dev_npc_head` added (Q-A): server cvar in `tf_npc_spawner.cpp`, test build only (`ForcedHead()` returns -1 in the real game).
- The test-build `TestStudioBlendBlackops` strips the `.bmp` of the model's texture names (they are stored as `Laser_beam.bmp`).

**Files (fork):** new `client/render/tf_studio_blend.h`, `client/tf_studio_blend_selftest.cpp` (+ `client/CMakeLists.txt`, registered in `hud_sniper_scope.cpp` next to the scope self-test); changed `engine/studio.h` (flag), `client/render/gl_studio_init.cpp`, `client/render/gl_studio_draw.cpp`, `game_dir/glsl/forward/scene_studio_fp.glsl`, `server/npc/npc_human.cpp`, `server/npc/tf_npc_spawner.{h,cpp}`, `TACTICAL_FORCE.md`. No FGD, back-weapon or ground file (no weapon).

**Tests**
- `tf_studio_blend_selftest` (test build): 19 passed, 0 failed, 0 skipped (`evidence/selftest-testbuild-engine.log`).
- Clean x64 builds of both kinds (`build-game.bat x64 test` and `x64`), no new warnings in the touched files.
- Listen server with a second client (`+maxplayers 4`, second instance `-rodir D:/Games`): test build `evidence/mp-test-host-engine.log`, real build `evidence/smoke-real-mp-host-engine.log`; both log `2 active (4 max)`, 0 `Host_Error`.
- Real-build single-player smoke (`evidence/smoke-real-sp-engine.log`): `TFBUILD kind=game`, NPCs spawn, `tf_studio_blend_selftest`, `tf_dev_npc_head` and `tf_npc_info` answer `Unknown command`, 0 `Host_Error`. The only `Error:` lines (missing `sound/materials/pstep_*.wav`, unhandled `u_Color`/`u_ProjectionMatrix` uniforms, `Monster ... stuck in wall` from the close-up spawns) are old, also present before this change.

**Screenshots (evidence/screenshots, JPEG, left = before = tf-base-81 renderer with the same test helpers, right = after; test build, `gl_renderer 1`, de_dust2_cz, 1600x900 crop 800x450 each side)**
- `01` laser dark close, `02` laser dark farther, `03` laser bright close, `04` laser bright farther, `05` laser against the sky close: the beam is a solid dark-edged line before and a translucent red glow after (on the bright sky it is a faint pink line, as in the model viewer; on the dark wall it fades into the wall).
- `06`/`07` head 02 goggles front and side: the lens was an opaque dark disc, the eyes now show through the glass.
- `08`/`09` head 03 lens front and side: the red beam block was solid and is now a translucent glow; the red lens dots glow.
- `10` unchanged check (MP7 view model, AWP view model, third-person player model; before | after): identical.
- The pairs compare the same spot, but the NPC head turn differs a little between runs (idle look direction), so the laser angle differs between the two columns; this is not part of the change. "Before" is a build of the same source with the three renderer files reverted, so both columns have `tf_dev_npc_head`.
- Not done: a dedicated screenshot of the beam hidden behind a wall and of "no shadow". The depth test stays enabled (the beam in `01`/`02` ends at the wall it hits), and the shadow and light passes return before the mesh is added (code review only).
- `evidence/mkcfg.py`, `p14j_run.cfg`, `p14j_u.cfg` are the scripted-run generators and configs.

**Cleanup state:** no branch or worktree deleted; the worktree `D:\big-projects\hl-p14j` keeps its own `dist\x64`; only my own xash3d PIDs were stopped; `D:\big-projects\hl` and its `dist\x64` were not touched.
