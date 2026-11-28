# P10b evidence (text logs only)

Screenshots (3 styles x weapons x states, 1280x720 and 1920x1080, fullscreen and windowed, before/after the size
caps and the alpha change) are in `.tools\p10b\shots\` and `dist` captures, not committed. Map: de_crossfire; dev build
(`-DTF_DEV_TESTS`) for the self-test and the runs; the release build was also built and run (defaults, no `Host_Error`).
`circle.awk` pairs each `TFCROSS shot` line (circle drawn the frame before the shot) with the server `TFSPREAD` line of the
same spread and reports the share of impacts with `hypot(dx, dy) <= circle_tan`.

| ID | Result |
|---|---|
| E1 | clean x64 release and dev builds, no warnings in new files |
| E2 | `tf_crosshair_selftest` 60 passed, 0 failed; `tf_accuracy_selftest` still 78/0 (`selftest.txt`) |
| E3 | styles 0/1/2 on Glock, MP5, Python, crowbar at rest, crouched, running, airborne, spray: lines and circle react as designed; crowbar reacts to movement only; Python/Shotgun do not widen when spraying; stock crosshair never shown with the new one (screenshots) |
| E4 | `E4-circle-tables.txt`: after the CS caps, inside-the-circle share per state; see the PR text for the numbers and limits |
| E5 | fresh config: style 0, colour 50 250 50, alpha 130, dynamic 1 |
| E6 | bad values (style 7, size -5, thickness 0, gap 99, alpha 999/0, colour "zzz", dot 0, size/thickness 1000) clamp or fall back, crosshair visible, no crash; values persisted in `config.cfg` across runs |
| E7 | `tf_crosshair_dynamic 0`: the crosshair stays at its resting size while running and spraying; `tf_spread_log` still shows the real spread |
| E8 | listen server plus second client: host set style 2, client stayed on style 1; client death hides, respawn shows |
| E9 | `crosshair 0` hides, `1` shows; `hud_draw 0` hides; death and respawn (listen server). Not run: intermission, SP start without suit |
| E10 | crossbow zoom: vis `stockzoom` with the stock sprite only while zoomed, `dynamic` with sprite 0 after; 8 rounds of weapon switch spam: no visibility change, never the stock sprite |
| E11 | `E11-resolutions-windowed-fullscreen.txt`: radius_px scales exactly with height (Glock at rest 4.8 / 5.2 / 7.2 / 9.6 px at 720 / 768 / 1080 / 1440 lines); windowed and fullscreen 1920x1080 are identical |
| E14 | dev-only `tf_test_profile 6 7` gives the crossbow the M3 profile: crouched circle 24 px at 1080p, readout "next shot 0.0338", no crosshair code change |
| Not run | E12 `net_fakelag`, E13 frame cost, intermission and SP no-suit cases of E9, frame-by-frame 100 fps capture of E10 |

## tf-base-8 (circle minimum raised, 2026-11-28)

The minimum circle radius is `max(5 units, dot/2 + thickness + 2)`: 11.25 px at 1080p (7.5 px at 720p, 15 px at 1440p), was 6.5 px.
Self-test 63 passed, 0 failed (3 new `MinRadiusPx` cases), P10a self-test 78/0. E4 after the change
(`E4-circle-tables-tf-base-8.txt`, share of impacts inside the circle): Glock primary 100 / 100 / 100 % (duck / move / stand),
Python 100 / 100 / 100 %, MP5 100 / 95 / 97 %, Shotgun duck 100 %; air and the Shotgun above the cap are unchanged by design;
the Glock secondary stand 46.7 % (was 26.7 %). E11: radius at rest 7.5 / 11.25 / 15 px at 720 / 1080 / 1440 lines.

## tf-base-9 (real transparency and smooth ring, 2026-11-28)

Root cause of the jagged circle and the "cheap" solid colour: the engine TriAPI `Color4f(r, g, b, a)` in `kRenderTransTexture` mode
multiplies the colour by `a` and sends alpha 1.0 to OpenGL (`ref/gl/gl_triapi.c` `TriColor4f`). So vertex alpha only darkened the colour
(alpha 130 was a dark opaque green) and the 1 px edge feather faded to black instead of transparent (black specks around a stair-stepped
ring). Full write-up: `circle-diagnosis.md`. Fix: alpha moved into small 2x1 RGBA textures (12 levels, baked only when
`tf_crosshair_alpha` changes; the fire dip picks a level), vertex colour is plain rgb, ring = 3 strips with at least 48 segments, outline drawn
beside the shapes. Evidence: zoomed crops (not committed, `.tools\p10b\shots\diag` before and `diag2`, `e3-alpha` after) show black specks and
opaque dark green before; after: a smooth anti-aliased ring and dot, no black fringe, the wall visible through the ring and the lines at alpha
130, alpha 255 bright, alpha 60 faint; the fire dip lines are visibly dimmer. Self-test 73 passed, 0 failed (10 new alpha-bake cases); P10a 78/0.
E4 shares as tf-base-8 (circle floor unchanged); E11 radii unchanged (7.5 / 11.25 / 15 px at 720 / 1080 / 1440); E13 CPU draw time
0.010 to 0.030 ms average (outline on and off, three styles, firing), occasional 0.4 to 0.5 ms spikes, within the 0.05 ms budget on average.
