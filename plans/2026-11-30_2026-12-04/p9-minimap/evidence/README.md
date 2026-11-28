# P9 evidence (logs and text only)

Screenshots and TGA dumps of de_crossfire stay in `.tools\p9\` (git-ignored, third-party content).

- `selftest.txt`: `tf_minimap_selftest` (dev build, `TF_DEV_TESTS`): 48 passed, 0 failed.
- `E2-E4-E6-de_crossfire-run.txt`: `+map de_crossfire`, selftest, `tf_minimap_dump`, noclip climb through about
  18 height bands with `tf_minimap_debug 1`: bake timings, band changes (monotone, 64 unit steps, no flapping),
  cache 6/6 with eviction, HUD draw average 0.03 ms, 0 `Host_Error`.

Other runs (observed during development, not kept as logs): E3 dump (no sky layer, layout and north checked
by the player-position texel and by the rotating HUD); E5 round disc at 1280x720 and 1920x1080, size 128/480,
zoom 600/3000, rotate on/off (screenshots in `.tools\p9`); E8 B badge via a throw-away `tf_lighttest_b`
variant (not committed, deleted); E9 `de_crossfire` -> `tf_lighttest` -> `de_crossfire` twice: texture
list identical on repeat (734 total, one full/band target pair, 3 slices, 1 white), no `Host_Error`; E10
`gl_renderer 0`: one `Minimap: disabled (gl_renderer 0)` line, no error; E11 SP `monster_zombie` in the
variant map: orange diamond while in front, gone after turning away.

Not done: E7 (listen server with a second client: teammate dot, enemy diamond appears/disappears with the
second player's sight). Only one local client was available. The server radar was exercised with one client
(`tf_test_radar` cases, E11) and a listen server run with `tf_radar` enabled and no second player.
