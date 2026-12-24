# P15ck.1 implementation plan: faded models never hide what is behind them

Approved by the human 2026-12-25 (whole feature, every gate). Design: `architecture-design.md`.

## Changes

Fork `redplane/PrimeXT`, branch `tf/p15ck1-ghost-weather-through-body` from `tf-base-366`:

| File | Change |
|---|---|
| `client/render/tf_studio_blend.h` | `WritesDepthInTransPass( rendermode, renderamt, DrawClass )` (pure, inline) and the two rendermode constants it uses |
| `client/render/gl_studio_draw.cpp` | in `DrawSingleMesh`'s translucent material block (after the P15cf.7 blend): when called from `RenderTransMesh` (file-static `g_bTransMeshPass`) and not the screen-copy path, `GL_DepthMask( GL_FALSE )` for a faded mesh; `RenderTransMesh` already restores `GL_TRUE` after the mesh. Test build: `TFGHOSTDEPTH` log |
| `client/tf_studio_blend_selftest.cpp` | new cases only (`TestWritesDepthInTransPass`), incl. the fog shader text check |
| `client/tf_ghost_selftest.cpp` | test-build command `tf_dev_ghostdepth` (logs the next 0.25 s) |
| `TACTICAL_FORCE.md` | section "Faded models never hide what is behind them (P15ck.1)" |

hl `features/p15ck1-ghost-weather-through-body`: `game/primext` gitlink bump; the P15ck.1 sentence in `CLAUDE.md` and the three `.claude/agents/*.md` wiring blocks (the existing "Dynamic sky and weather (P15ck)" bullet); this plan and the evidence.
Tag: next free `tf-base-N` at merge (366 is taken; 367 expected).

No FGD, loadout, weapon, database, network, cvar (real game) or environment-variable change.

## Test cases

`tf_studio_blend_selftest` (existing file, new cases only): faded TransTexture 13 / 26 / 102 / 254 and TransColor 100 do not write depth; 255 TransTexture, kRenderNormal 255 and 0 do; additive never; the rendermode constants equal `const.h`; fog applied to `result.rgb` only in `scene_studio_fp.glsl` (SKIP if unreadable).
Runtime: `tf_dev_ghostdepth` log (ghost `depthwrite=0`, opaque `depthwrite=1`).

## Existing tests touched

None.

## Evidence

Test build, `TF_EXPECT_KIND=test`, own worktree dist, `TF_LOADOUT_DIR` scratch, Ghost match (MP, `tf_mode ghost`): moving ghost in front of particles and fog (and a map's own env_rain when one is available), side by side with the same view without him; `TFGHOSTDEPTH` lines. Real-build smoke run (`scripts\smoke-map.bat`), single-player smoke run.

## Results (fork PR #367, tag tf-base-367)

- Builds: x64 test and x64 real both succeed. Self-tests (test build): `tf_studio_blend_selftest` 46 passed / 0 failed (11 new P15ck.1 cases incl. the fog shader text check), `tf_ghost_selftest` 125 / 0.
- Evidence (`evidence/ev1.cfg`, `evidence/ghost-depth-ab.jpg`, `evidence/ghostdepth-log.txt`; Ghost match, MP listen server, de_dust2, ghost bot held still and shown with `tf_dev_ghost_reveal 2`, red smoke particles and the ghost's purple shimmer behind him): left = `tf_dev_ghostdepth_legacy 1` (old behaviour: the purple effect behind the ghost is cut out by his depth), middle = new behaviour (the effect shows through his body), right = same view without the ghost. `TFGHOSTDEPTH ent=2 mode=2 amt=26 depthwrite=0` for the walking ghost (amt 13 when seen at 5 %).
- A moving-ghost A/B was attempted but the bot attack moved the camera; the moving ghost's log lines show `depthwrite=0`. Fog: no shader change (fog changes rgb only, pinned by the self-test); no fog map or fog command exists before P15ck.6, so there is no fog screenshot. The opaque player never appears in the log (opaque models are not in the translucent pass).
- Real build: `smoke-map.bat de_dust2 40` (single-player): logcheck OK, 0 warnings.
