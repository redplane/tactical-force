# P15ck.1: Weather, particles and fog pass through a faded model: architecture design

- **Task:** P15ck.1 (`dynamic-sky-weather/p15ck1-ghost-weather-through-body/`), feature F15ck.1, proposal part W4.
- **Depends on:** none. P15ck.5 (rain and snow) depends on it.
- **Branches:** fork `tf/p15ck1-ghost-weather-through-body` from the latest `tf-base-N`; hl `features/p15ck1-ghost-weather-through-body`.
- **Status: ready.** No existing self-test changes.
- **Author:** architect agent, 2026-12-25. Code read (read only) in the main checkout's `game/primext` (gitlink tf-base-362, tags up to tf-base-364). No production code.

## Goal

A studio model drawn faded (`kRenderTransTexture`, renderamt below 255: the ghost) no longer writes depth, so rain, snow, particles and the depth-based
post effects behind it are drawn through it; opaque models and walls still hide what is behind them.

## Findings (code)

- `R_RenderScene` (`client/render/gl_rmain.cpp:1028-1031`) draws `R_RenderTransList()`, then `R_DrawParticles( true )`, `R_DrawWeather()`,
  `HUD_DrawTransparentTriangles()`. `R_RenderTransList` (`gl_rmain.cpp:920-972`) sets `GL_DepthMask( GL_TRUE )` for the whole pass (comment: "yes, we
  rendering translucent objects with enabdled depthwrite").
- The ghost's studio meshes go through `CStudioModelRenderer::RenderTransMesh` -> the material state block in `gl_studio_draw.cpp:3940-3996`. P15cf.7 turns
  blending on for `kRenderTransTexture` (`gl_studio_draw.cpp:3985`) but leaves the depth mask on. Only the additive material path turns it off (`:3968`).
- Rain and snow (`r_weather.cpp`, TriAPI `kRenderTransAdd`) and the particles are depth-tested. Every fragment behind the ghost fails against his
  depth: today a map's own `env_rain` or any particle already shows a sharp ghost-shaped hole.
- Fog is forward fog: `scene_studio_fp.glsl:222` `result.rgb = CalculateFog(...)` changes only rgb, never alpha. The ghost's alpha stays texture alpha x
  renderamt in fog. No shader change is needed for fog.
- The pure helper `client/render/tf_studio_blend.h` (P14j) already classifies studio draw states and has a self-test (`tf_studio_blend_selftest`).

## Decisions

| # | Decision |
|---|---|
| D1.1 | **One rule in the shared studio renderer:** a studio mesh drawn in the translucent pass with entity `rendermode == kRenderTransTexture` (or `kRenderTransColor`) and `renderamt < 255` draws with `GL_DepthMask( GL_FALSE )`, with depth **test** still on. It applies to every faded studio model (players, NPCs, props). It is not ghost-only code. |
| D1.2 | The decision is a pure function `tf_studio_blend::WritesDepthInTransPass( int rendermode, int renderamt, DrawClass c )`: false for Additive (as today), false for a faded TransTexture / TransColor model, true otherwise (an opaque model and the screen-copy refraction path keep today's behaviour). `gl_studio_draw.cpp` calls it where the P15cf.7 blend is set and restores the mask after the mesh (the trans pass expects `GL_TRUE` for the next entry). |
| D1.3 | Brush surfaces (glass, water, `R_RenderTransSurface`) are unchanged: they are not "a model", and turning their depth write off would change how decals and sorted glass look. A ghost in front of a window keeps the window's existing look (no new hole: the ghost no longer writes depth). |
| D1.4 | The ghost's own view model (P15cg.3) is drawn in the view-model pass and is not touched. |
| D1.5 | Fog: no code change. The self-test pins the shader fact (fog changes rgb only) by checking that `scene_studio_fp.glsl` applies `CalculateFog` to `result.rgb` (a text check of the installed shader, test build). |
| D1.6 | Shadows (the shadow and depth passes) are unchanged: they do not use the translucent pass. |

## Database changes

None.

## API changes (network messages, commands)

None. No new message, cvar or command in the real game.

## Environment variables

None.

## Tests to define

- `client/tf_studio_blend_selftest.cpp` (existing file, **new cases only**, command `tf_studio_blend_selftest`):
  - `WritesDepthInTransPass( kRenderTransTexture, 13, Opaque )` false; `( kRenderTransTexture, 26, AlphaBlend )` false; `( kRenderTransColor, 100, Opaque )` false.
  - `( kRenderTransTexture, 255, Opaque )` true (full opacity behaves as opaque); `( kRenderNormal, 255, Opaque )` true; `( kRenderNormal, 0, Opaque )` true (renderamt is ignored for normal).
  - `( any, any, Additive )` false (unchanged P14j).
  - The fog shader check of D1.5 (skipped with a note when the shader file cannot be read).
- Runtime check (test build, `tf_dev_ghostdepth 1` command, new, in `client/tf_ghost_selftest.cpp`): during the next frame the renderer logs
  `TFGHOSTDEPTH ent=<n> mode=<m> amt=<a> depthwrite=<0|1>` for every studio entity drawn in the translucent pass. The evidence run greps it
  (ghost `depthwrite=0`, an opaque player `depthwrite=1`).
- **Existing tests that must change:** none.

## Files to create / change

| File | Change |
|---|---|
| `client/render/tf_studio_blend.h` | add `WritesDepthInTransPass` (pure, inline) |
| `client/render/gl_studio_draw.cpp` | apply it in the translucent material block (near `:3985`), restore the mask after the mesh; the test-build `TFGHOSTDEPTH` log behind `tf_dev_ghostdepth` |
| `client/tf_studio_blend_selftest.cpp` | the new cases |
| `client/tf_ghost_selftest.cpp` | register `tf_dev_ghostdepth` (test build) |
| `game/primext/TACTICAL_FORCE.md` | a short "Faded models never hide what is behind them (P15ck.1)" section |
| hl `CLAUDE.md` + the three `.claude/agents/*.md` wiring blocks | the sentence of the description, added to the "Dynamic sky and weather (P15ck)" bullet. If P15ck.2 has not merged yet, this task creates the bullet with only its own sentence, and P15ck.2 completes it (whichever merges second rebases) |

## Contract

```cpp
namespace tf_studio_blend {
    // P15ck.1: whether a studio mesh drawn in the translucent pass writes depth. A faded model (TransTexture / TransColor below 255) never hides what is behind it.
    inline bool WritesDepthInTransPass( int rendermode, int renderamt, DrawClass c );
}
```

## Evidence plan

Test build, `TF_EXPECT_KIND=test`, `scripts\run.bat x64 +maxplayers 4 +map <map>` at 1600x900, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `tf_mode ghost`:
a moving ghost bot in front of (a) particles (a smoke or spark source), (b) a map's own `env_rain` (a test map, or the P15ck.2 test-build weather command
once merged) and (c) fog (a map fog key, or the P15ck.6 command later), each side by side with the same view without the ghost. The `TFGHOSTDEPTH` log
lines. Real-build smoke run (`scripts\smoke-map.bat`, quiet `engine.log`), single-player smoke run unchanged.

## Done when

The self-test passes, the evidence shows no outline, the x64 test and real builds succeed, the smoke runs are clean, and the CLAUDE.md sentence and the
wiring blocks are in sync.
