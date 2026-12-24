# P15ck.4 implementation plan: dawn, dusk and night darkness and colour, with fair visibility

Approved by the human on 2026-12-25 (whole feature, every gate). Contract: `description.txt`, `architecture-design.md` (unchanged).

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15ck4-darkness-and-tint` from `tf-base-369`; PR into `master`, merge, tag the next free `tf-base-N` (checked with `git ls-remote --tags` at merge time; ck8 runs in parallel, merge `master` into the branch and rebuild if it moved).
- hl: `features/p15ck4-darkness-and-tint` from `origin/main`: plan, evidence, the `game/primext` gitlink bump, the CLAUDE.md / agent wiring sentence.

## Changes
Fork (`game/primext`)
- NEW `game_shared/tf_weather_light.{h,cpp}`: `StyleFactor` (perceived level: 1.00 / 0.80 / 0.60 / 0.38), `ShaderFactor` (perceived ^ 2.2, the display gamma the renderer applies after lighting, as for the sky in P15ck.3), `StyleShaderFactor`, `kPlayerFloor` 0.5, `PlayerFloorShader`, `ModelStyleScale( factor, isPlayer, floorOverride )`, `MinimapStyleScale` (1), `TintFor`, `TintApplies`. Listed in `client/CMakeLists.txt`.
- `client/render/gl_local.h`, `gl_dlight.cpp`: `tr.lightstyleBase[]`; `R_AnimateLight` fills the base, `R_ApplyWeatherLight` copies it to `tr.lightstyle[]` and multiplies style 0 by `tf_weather_client::LightFactor()` (also on the `gl_lightstyles 0` early return, so the factor never depends on that cvar).
- `client/render/gl_studio_draw.cpp`: `UT_LIGHTSTYLES` / `UT_LIGHTSTYLEVALUES` give style 0 as base x `ModelLightFactor( isPlayer )` (a player or bot never below the floor; colour only, alpha untouched).
- Found while tuning (plan amendment, same files family): the HDR auto exposure (`game_dir/glsl/postfx/generate_exposure_fp.glsl`, new uniform `u_WeatherLight` / `UT_WEATHERLIGHT` in `gl_shader.{h,cpp}`, set in `RenderExposureStorage`) divides the measured luminance by `LightFactor()`, otherwise the eye adaptation brightens dusk and night back toward day; the model light is sampled on the CPU (`StudioStaticLight`), so the player floor also lifts that sample (not only the style uniforms); `kStyleGamma` is 1.6 (measured), final levels Dawn 0.85 / Dusk 0.62 / Night 0.32 and the tints are in `evidence.md`.
- `client/render/gl_minimap.cpp`: the bake pass swaps style 0 to the base (x `MinimapStyleScale`) and restores it.
- `client/render/gl_postprocess.cpp`: the tint multiplies the colour levels and saturation on top of the map's own post state, applied even with `r_postfx_enable 0`; nothing calls `UpdateState`.
- `client/tf_weather_client.{h,cpp}`: `LightFactor`, `ModelLightFactor`, `SetLightFlash` (the hook P15ck.7's lightning boosts), `TintActive`, test-build `DevLightOverride`; log `TFWEATHERCL light time= factor= floor= tint=` when the plan arrives (developer 1).
- `client/tf_weather_selftest.cpp`: `TestWeatherLight` (in `tf_weather_selftest`), test-build command `tf_dev_weather_light <perceived factor> [perceived floor] | off`.
- `TACTICAL_FORCE.md`: section "Darkness and tint (P15ck.4)".

hl: this plan, `evidence.md` and `evidence/`, `game/primext` gitlink bump, the P15ck bullet of `CLAUDE.md` and the three agent wiring blocks (one sentence for the darkness and what is never touched).

No weapon, loadout, FGD, back-weapon or ground change (not a weapon task). No database, no new environment variable, no real-game cvar or message. No `description.txt` change.

## Tests
`tf_weather_selftest` (client, new cases): the four perceived levels, the gamma shader factor and Original exactly 1, the player floor (night lifted, dawn untouched, prop plain, Original 1, tuning override), the minimap rule, the tint identity / direction per time, `TintApplies` with `r_postfx_enable` 0 and 1, and the runtime check on the real `tr` arrays (Night: `tr.lightstyle[0]` = base x factor within 1 %, a lamp style 40 untouched, a lightning boost, Reset and an inactive single-player plan restore the base, the tuning override). `tf_test_weather` (server) is unchanged and must still pass (119). Existing tests touched: none.

## Evidence (test build, 1600x900, own worktree dist, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`)
de_dust2 in multiplayer from the same view at Original / Dawn / Dusk / Night; a bot in shade at night; HUD, crosshair, scope and minimap at night beside day; a Zombie match at dusk and night; a Ghost match; single-player unchanged; the `TFWEATHERCL light` line; real-build smoke runs (multiplayer and single-player) with a quiet `engine.log`. Values tuned by eye against a reference of real dusk and early night (recorded in `evidence.md` and the PR).
