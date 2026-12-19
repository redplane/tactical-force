# P15ca.19 evidence

Test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`, 1600x900, maps `de_dust2_cz`, `as_oilrig`, `de_crossfire` (the CZ / Valve maps that are installed; `de_dust2` / `cs_office` are not). Screenshots are large and stay out of git: `.tools/p19-evidence/` in the worktree (`sp/`, `mp/`, `real-build-*.png`), logs next to them.

- **Before the fix (cause confirmed on the real driver)** `before-fix-baseline.txt`: tf-base-293 + the new self-test + a temporary probe in `FreeAlphaTextures`.
  - SP map changes (`map` x3): at the first crosshair draw on the new map the probe logs `crosshair frees slot 640 it does not own: has='*tfhud_cross'` / `'*tfhud_vest'` / `'*tfhud_hd8'` / `'*tfhud_hd9'`: the crosshair deletes the HUD's own textures.
  - Self-test on the old code: `FAIL FREE_TEXTURE( h ) leaves the handle empty`, `FAIL the crosshair bake after a map change does not free another texture (the victim keeps its name)`; 2 passed, 2 failed.
  - The probe is not in the fix.
- **After the fix** `after-fix-selftest-and-map-changes.txt`: `tf_hud_texture_selftest` 19 passed, 0 failed (twice, around three real map changes); between the map changes no `TFTEX stale` line (the 200 in that log are the self-test's deliberate thieves).
- **SP** (`maxplayers 1`) four maps in a row `de_dust2_cz -> as_oilrig -> de_crossfire -> de_dust2_cz`, scripted per map (`after-fix-sp-run-markers.txt`): pistol crosshair, scout hip, scope, scope first after a map change, switch to pistol and back, health / ammo / minimap on each map. 0 `TFTEX stale`, no `Host_Error`. Looked at: scope mask and reticle on map 2 and 4, USP crosshair on map 4, health and ammo on all.
- **MP** (`+maxplayers 4`, listen server) the same four maps (`after-fix-mp-run-markers.txt`): the round clock (icon, colon, digits), team score panel, crosshair, scope mask and reticle, health / ammo, minimap are all present on map 4 after three map changes. 0 `TFTEX stale`.
  - Limit: in the agent's unfocused run the plain `map` / `changelevel` command with a connected listen-server client leaves the client on the loading plaque and never reconnects, on unmodified tf-base-293 too (checked, a pure baseline build). The MP map changes therefore run `disconnect`, then `map`. That is a full client reload and VidInit, the same path; `changelevel` itself was not covered by an evidence run.
  - Limit: the scout is VIP-banned on `as_oilrig` (as_ rule), so MP map 2 has no scope shots.
- **Real build** (`kind=game`): `scripts\smoke-map.bat de_dust2_cz 60 --no-world-lights`: logcheck OK, 0 warnings. A scripted MP run of the four maps on the real build shows the clock, crosshair and scope on map 4 (`.tools/p19-evidence/real-build-mp-dust2-*.png`); engine.log clean.
