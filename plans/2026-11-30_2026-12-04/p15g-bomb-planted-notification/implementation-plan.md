# P15g — Bomb-planted notification: implementation plan

Follows `architecture-design.md` (approved 2026-12-03). Fork `tf/p15g-bomb-planted-notification` from `tf-base-119` (`ed408d3d`); hl `features/p15g-bomb-planted-notification` from `main` (after P15f, PR #138). No departure from the design except the two notes under "Deviations".

## Changes

Fork (`game/primext`):
- `client/tf_bomb_notify.h/.cpp` (new): pure rules (N3): `PercentLeft`, `BandColour`, `Pulse`, `PulseAfterHide`, `Place` (N6 constants), plus `TgaToRgba` (a small decoder of the 32-bit / 24-bit uncompressed TGA, used to bake the fade textures, see Deviations).
- `client/hud_bomb_notify.cpp` (new), `client/hud.h`, `client/hud.cpp`: `CHudBombNotify` (Init, VidInit, Draw). Reads `gHUD.m_tfBombState/Stamp/Elapsed/Timer` (P15e handler already stores them on the client clock; plant time = stamp - elapsed, so `hud_msg.cpp` needs no change). Detects plant / hide edges, logs `TFBOMBHUD show timer=` / `hide why=`, `TFBOMBHUD pulse k= pct= rgb=` per pulse. Test build: `tf_dev_bomb_notify <elapsed> [timer] [freeze]` / `off`, cvars `tf_dev_bomb_notify_scale`, `tf_dev_bomb_notify_y`.
- `client/CMakeLists.txt`: the two new sources.
- `client/tf_bomb_selftest.cpp`: the P15g tests (added to `tf_bomb_selftest`).
- `TACTICAL_FORCE.md`: "Bomb defuse: the bomb-planted notification (P15g)" with the plugin mapping table.

hl:
- `scripts/import-dev-assets.bat`: `TF_TFM_TGA_DIR`, row `NOTIFY_BOMB.tga` -> `gfx\icons\bomb_notification.tga` (SHA-256 pinned), 248 -> 249 files; `README.md` count and mention.
- This plan and the evidence notes. The TGA is never committed. No FGD / weapon data file (no weapon).
- Gitlink bump to the new tag.

PRs: fork `tf/p15g-bomb-planted-notification` -> `master`, tag next free `tf-base-N` (checked with `git ls-remote --tags` before tagging; P15h runs in parallel, whoever merges second merges master in and re-tests); then hl PR bumps the gitlink.

## Tests (`tf_bomb_selftest`, test build)
`TestNotifyPulseTiming`, `TestNotifyBands` (every band boundary, p<0, rounding, timers 10/45/90, timer <= 0), `TestNotifyHide`, `TestNotifyPlacement` (1600x900, 1920x1080, 1024x768), `TestNotifyTga` (decoder: bottom-left and top-left origin, 24/32 bit, rejects compressed / truncated / null). Then the logged MP runs (plant, defuse, explosion, round end, late joiner, both teams), SP classic check, screenshots, real-build smoke run.

Existing tests touched: none. Database: none. New env var: `TF_TFM_TGA_DIR` (import script only, optional).

## Deviations
1. The engine TriAPI cannot fade a textured quad by vertex alpha (kRenderTransTexture multiplies the colour by alpha and sends alpha 1; see `hud_crosshair.cpp`). The fade therefore uses a few baked copies of the image with scaled texture alpha (created lazily from the decoded TGA, vertex colour = the band colour), as the crosshair does. The design's `LOAD_TEXTURE` is replaced by `LOAD_FILE` + the decoder; missing file behaviour (one console line, nothing drawn) is as designed.
2. `hud_msg.cpp` is not changed (handler lives in `hud_progress_bar.cpp` since P15e and already holds the needed values).

## Result (2026-12-03)
Fork PR #122 merged (P15h's tf-base-120 merged in first), tag `tf-base-121` (`18542fbc`). Self-tests: `tf_bomb_selftest` 230 passed, 0 failed (test build). Logged runs: MP two clients (Rebel host, Special Force client): plant, explosion, defuse, round end; late joiner (joined 21.3 s in, first pulse k=21 at once, in phase); SP classic (nothing drawn without the dev command); real build: MP two rounds and SP, no `Host_Error`, `tf_dev_bomb_notify` and `tf_bomb_selftest` unknown. Placement tuned on screenshots: `kScale` 1.5 (320 x 160 at 1600 x 900, top edge 0). Overlap with P15h's mission image (centre 0.38 of the height): notification ends at y=160 (900 high) / 137 (768 high), the mission image starts at 235 / 201: no overlap. A real plant in the real build was not run (calibrated noclip path of P15e no longer matches the random team spawn); the plant path is the same code as the test build run. Evidence in `evidence/` (contact sheets and logs).
