# P15ck.4: Dawn, dusk and night darkness and colour, with fair visibility: architecture design

- **Task:** P15ck.4 (`dynamic-sky-weather/p15ck4-darkness-and-tint/`), feature F15ck.4, proposal section 5 (W3).
- **Depends on:** P15ck.2 (`tf_weather_client::Current()`). P15ck.6 and P15ck.7 depend on it.
- **Branches:** fork `tf/p15ck4-darkness-and-tint` from the latest `tf-base-N` that contains P15ck.2; hl `features/p15ck4-darkness-and-tint`.
- **Status: ready.** No existing self-test changes.
- **Author:** architect agent, 2026-12-25. No production code.

## Goal

The client darkens the map's main light style by the plan's time of day, keeps player models at a visible floor, tints the 3D scene, and leaves the HUD,
menus, minimap and the player's own brightness alone.

## Findings (code)

- `R_AnimateLight` (`client/render/gl_dlight.cpp:188-252`) fills `tr.lightstyle[i]` (256 = normal) from the engine light styles, times `tr.diffuseFactor`.
  It returns early when `gl_lightstyles 0` (after the first frame). World lightmaps (`gl_world_new.cpp:2724`), decals, grass and studio models
  (`gl_studio_draw.cpp:4175`, `UT_LIGHTSTYLES` per instance, `inst->styles`) read `tr.lightstyle`. GoldSrc / CS maps bake sun and lamps into style 0.
  Switchable lights use styles 32+; fullbright textures and dynamic lights do not use styles.
- The minimap bake runs through `R_RenderScene` with `RP_MINIMAPVIEW` after the light styles are valid (`gl_backend.cpp:427`, `gl_minimap.cpp`).
- `CPostFxController` (`client/postfx_controller.h`) holds brightness, saturation, contrast, R/G/B levels...; `RenderPostprocessing`
  (`gl_postprocess.cpp:678`) applies `g_PostFxController.GetState()` only when `r_postfx_enable` (client cvar, default 1). A map's `env_postfx`-like message
  sets the controller (`hud_msg.cpp:541`).
- The post pass works on the 3D scene before the engine draws the HUD and the menus.

## Decisions

| # | Decision |
|---|---|
| D4.1 | **Pure light rules** in `game_shared/tf_weather_light.{h,cpp}`: `StyleFactor( TimeOfDay )` = Original 1.00, Dawn 0.80, Dusk 0.60, Night 0.38; `kPlayerFloor` 0.50; `Tint( TimeOfDay )` = Original none; Dawn R 1.05 G 1.00 B 0.95 sat 1.00; Dusk R 1.08 G 0.95 B 0.85 sat 0.95; Night R 0.85 G 0.92 B 1.10 sat 0.80. All tuned on screenshots and confirmed by the human in P15ck.10; the self-test pins the values the PR ends with. |
| D4.2 | **World and models:** `R_AnimateLight` keeps the unscaled value in a new `tr.lightstyleBase[i]` and writes `tr.lightstyle[0] = base[0] x factor x flash` where factor = `StyleFactor` when `tf_weather_client::Active()`, else 1, and `flash` = 1 until P15ck.7. Only style 0 changes. The factor is applied even when `gl_lightstyles 0` (style 0 is recomputed every frame when the factor is not 1; with factor 1 nothing changes from today). |
| D4.3 | **Player floor:** in the studio uniform block (`UT_LIGHTSTYLES`, `gl_studio_draw.cpp:4175`) an entity that is a player (index 1..maxClients, bots included) gets each style-0 slot as `base x max( factor, kPlayerFloor )` instead of `base x factor`. The floor only lifts colour, never alpha (the ghost's opacity is unchanged). Other studio models (props, weapons on the floor, NPCs) get the plain factor. Pure helper `tf_weather_light::ModelStyleScale( factor, isPlayer )`. |
| D4.4 | **Tint:** applied in `RenderPostprocessing` as a multiplication on top of the controller state (`levels x tint`, `saturation x tintSat`), so a map's own post effect still works and nothing calls `UpdateState`. The weather tint is applied **even when `r_postfx_enable` is 0** (only the colour-grade part, with the controller defaults), because no client setting may turn weather off (Q11). With no weather the pass behaves exactly as today. |
| D4.5 | **Minimap:** the bake pass (`RP_MINIMAPVIEW`) uses `tr.lightstyleBase` for style 0 (factor 1, no floor, no tint), so the radar image is as bright as by day. |
| D4.6 | **Unaffected by construction:** HUD, crosshair, scope overlay, name tags, player marks, kill feed, menus, vote screen (2D, drawn after the scene); the flashbang white-out (a 2D overlay); dynamic lights and muzzle flashes (no style); fullbright and switchable map lights (styles other than 0). `brightness` / `gamma` are never read or written (Q10). |
| D4.7 | Spectator and kill-cam views use the same renderer state, so they show the same darkness. A map change resets `tf_weather_client` (P15ck.2) -> factor 1, nothing left over. |
| D4.8 | **Test build:** `tf_dev_weather_light <factor> [floor]` (client) overrides the factor and floor live for tuning screenshots; `tf_weather_selftest` covers the pure rules. Log (client, developer >= 1): `TFWEATHERCL light time=<t> factor=<f> floor=<f> tint=<r,g,b,s>` once when the plan arrives. |

## Database changes

None.

## API changes

None in the real game (no cvar, no message). Test-build client command `tf_dev_weather_light`.

## Environment variables

None.

## Tests to define

- `client/tf_weather_selftest.cpp` (new cases): `StyleFactor` for the four times; `ModelStyleScale` (player at night = floor, player at dawn = factor, non-player = factor, Original = 1); `Tint` values and Original = identity; the minimap rule (`MinimapStyleScale` returns 1 for every time); the `r_postfx_enable 0` rule (`TintApplies( active=true, postfxEnabled=false )` true; inactive false).
- Runtime check in the same command (test build, needs a map): with a plan forced to Night, `tr.lightstyle[0]` equals `tr.lightstyleBase[0] x 0.38` within 1 %, and after `tf_dev_weather original clear` it equals the base again.
- **Existing tests that must change:** none.

## Files to create / change

| File | Change |
|---|---|
| `game_shared/tf_weather_light.{h,cpp}` | new (client build; listed in `client/CMakeLists.txt`) |
| `client/render/gl_local.h` | `float lightstyleBase[MAX_LIGHTSTYLES]` in `tr` |
| `client/render/gl_dlight.cpp` | `R_AnimateLight` factor (D4.2) |
| `client/render/gl_studio_draw.cpp` | player floor (D4.3) |
| `client/render/gl_minimap.cpp` (or the bake call site) | base styles during the bake (D4.5) |
| `client/render/gl_postprocess.cpp` | tint (D4.4) |
| `client/tf_weather_client.cpp`, `client/tf_weather_selftest.cpp` | log line, dev command, tests |
| `TACTICAL_FORCE.md` | the darkness values and what is never touched |

## Contract

```cpp
namespace tf_weather_light {
float StyleFactor( tf_weather_rules::TimeOfDay t );
constexpr float kPlayerFloor = 0.5f;
float ModelStyleScale( float factor, bool isPlayer );       // isPlayer ? max( factor, kPlayerFloor ) : factor
float MinimapStyleScale( void );                            // 1
struct Tint { float r, g, b, saturation; };
Tint TintFor( tf_weather_rules::TimeOfDay t );               // identity for Original
bool TintApplies( bool weatherActive, bool postfxEnabled );   // weatherActive
}
```

## Evidence plan

Test build, 1600x900, `TF_LOADOUT_DIR` scratch, a listen server with bots: de_dust2 Original / Dawn / Dusk / Night from the same view (`tf_dev_weather`);
a bot in shade at night; HUD, crosshair, scope and minimap at night beside day; a Zombie round (`tf_mode zombie`) at dusk and at night with the zombie HUD;
the `TFWEATHERCL light` line. Real-build smoke run; single-player smoke run with unchanged light.

## Done when

`tf_weather_selftest` passes, the screenshots are approved by eye (values recorded in the PR), both builds succeed, the smoke runs are clean.
