# P15ck.6 evidence (test build, TF_EXPECT_KIND=test, scripts\run.bat 1600x900, TF_NO_MOUSE=1, TF_LOADOUT_DIR scratch, own worktree dist)

Files are in `evidence/`: `shots/` (full-size JPEGs), the contact sheets (`sheet-*.jpg`), the `ev-*.cfg` console scripts and the engine logs of every run.
Fork PR #374 (`redplane/PrimeXT`) merged and tagged `tf-base-374`. Builds: `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` both succeed on the branch merged with fork `master` at `tf-base-373` (P15ck.5 rain and snow, P15ck.9).

## Tests
- `tf_weather_selftest` (client): **70 passed, 0 failed** after the merge with ck5 (was 41 before the merge: 34 from ck4, 7 new fog cases: round trip, the old-expression bug case, visible share, the two distances, colours, the renderer path `R_UpdateFogParameters` with a packed fog in the movevars, and no fog). Same 70 in single-player (`post-merge-sp-tests-engine.log`).
- `tf_test_weather` (server): **145 passed, 0 failed** in multiplayer (119 before + 24 new fog cases: `TestFogRules` pure rules and `TestFogServer` on a temporary Dense / Light plan with fake edicts: PackedFog passthrough, the cull for a human, bots exempt, the viewer, NPC vs item, portal pass, no PVS, Light 5000 / 8000 u); **136 passed, 0 failed** in single-player (the plan-based cases are skipped: no plan).
- Existing tests touched: none (additions only).
- Found by the first run: the design's "Dense half visible at about 385 u" is the natural-exponent figure; the fog shader uses `exp2`, so Dense is half visible at about 555 u (Light 1250 u). The cases and the docs use 555 u. Density bytes (16 / 36) and every distance of the design (cull 7055 / 3135 u, bot cap 4150 / 1846 u) are unchanged.

## Fog look (`evidence/sheet-fog-light-dense-day-dusk-night.jpg`, `shots/fog_matrix_0..6.jpg`)
de_dust2, multiplayer, same view and two paused bots, `tf_dev_weather <time> fog light|dense`. Judged by eye against real haze and dusk / night mist:
- Light, day: a slight grey haze, the far gate and the sky soften; players stay clearly visible. Dense, day: a cool grey mist, the far gate is ghosted and the right wall melts away at about 900 u; a bot at about 350 u stays readable. Both look like natural overcast mist, no flat grey wall.
- Dusk: the fog is a warm grey-brown (Light barely, Dense strongly), it tints the sky and the far walls the same colour as the low light, no bright grey patch. Dawn: a pink-grey mist.
- Night: a dark blue-grey, the far scene sinks into the dark instead of lifting to grey; it stays dark with the scene tint. Night is always Light (a requested Dense becomes Light by the P15ck.2 fairness rule, shown in the sheet: the 5th and 6th pictures are the same).
- The sky is fogged less than the world, as for a map fog.
- Rain with Dense fog at dusk (`sheet-fog-with-rain-post-merge.jpg`, merged with ck5): the rain streaks stay visible and the fog is unchanged.

## Map fog colour fix (`evidence/sheet-map-own-fog-colour-before-after.jpg`, `shots/ownfog_*.jpg`)
A copy of de_dust2 given the key `"fog" "200 120 60 14"` through `maps/de_dust2.ent` (the engine's entity override; dev dist only, nothing committed), `+tf_weather off` so the map's own fog is used, same view.
- Before (the unfixed client): the fog colour reads (14, 14, 14), a near-black picture (the density byte used for red, green and blue).
- After, multiplayer and single-player (`TFWEATHER ... family=sp`): the warm orange-brown dust haze the author wrote; identical in both.

## A ghost in fog (`evidence/sheet-ghost-in-fog.jpg`, `sheet-ghost-crops-...jpg`, `shots/ghost_*.jpg`)
`+tf_mode ghost`, `tf_dev_ghost_reveal 2`, the camera on a Rebel ghost bot about 7 m away, Dense fog at dusk and Light fog at night: the ghost is fogged like the rest (his colour moves toward the fog colour) and stays see-through: the crate behind his torso shows through him in the close crop; he never turns solid.

## A far player is not sent to a human; bots still know him (`cullZ-engine.log`)
de_dust2 (a pair 3328 u apart inside the PVS; `tf_anti_wallhack 0` so the P13q line cull does not hide him first, `tf_dev_fogcull 1`), a Counter bot and the human host:
```
TFFOGCULL host=1 ent=2 dist=3328 cull=1 cap=3135      (Dense: not sent to the human)
TFFOGCULL host=1 ent=2 dist=3328 cull=0 cap=7055      (Light: sent; ev-cullY run, in the same pass)
TFBOTFOG bot=2 target=1 dist=3328 cap=1846 seen=0     (the bot does not see him)
TFVISION bot=2 target=1 sees=0 memory=server age=0.02 ...
TFKNOWS slot=2 ent=1 source=server pos=(-1920 2048 20) ...   (but still knows where he is: the server position note, which never allows aim or fire)
```
Bots are never culled (`FogCullsAt` returns false for a fake client; the self-test pins it).

## Bots do not shoot beyond the cap (`fireX-engine.log`, cs_assault, a 3.4 km straight lane, an enemy bot and the human)
```
===DENSE-1500   TFVISION bot=2 target=1 sees=1 ...   TFBOT fire slot=2 target=1 ... dist=1500
===DENSE-2500   TFBOTFOG bot=2 target=1 dist=2500 cap=1846 seen=0 (x5, sees=0, no TFBOT fire in the 3.4 s window)
===LIGHT-2500   TFVISION bot=2 target=1 sees=1 ...   TFBOT fire slot=2 target=1 ... dist=2500
```
Night without fog changes nothing (the cap reads the plan's fog only; `TestFogServer` and the code path `WeatherFogByte() == 0`).

## Real build (`real-mp-engine.log`, `real-sp-engine.log`, `shots/real_mp_fog_dusk.jpg`)
`scripts\run.bat x64 +maxplayers 4 +tf_weather fog +tf_weather_time dusk +map de_dust2` and single-player `+map de_dust2` on the real build (BUILD_KIND game): `logcheck engine --quiet`: `engine log OK (0 warnings)` for both, no Host_Error / Sys_Error / crash; the real-game picture shows the dusk fog with a clean HUD (no debug text).

## Notes for later tasks
- **P15ck.7 (thunderstorm):** the lightning flash multiplies style 0 (ck4 API); the fog colour is a plain packed colour set once per plan, so the flash does not change it. A flash that should brighten the fog would need a client override of `tr.fogColor` after `R_UpdateFogParameters` (not done). The fog cull and the bot cap read `tf_weather_server::WeatherFogByte()` (0 with no plan).
- **P15ck.10:** the fog colours (`tf_weather_fog::ColourFor`), Light 16 / Dense 36 and the two shares (`kCullShare` 0.02, `kBotSightShare` 0.10) are the values to approve; one place each.
- A map's own fog is never used for the cull or the bot cap (only a plan's fog), as designed.
