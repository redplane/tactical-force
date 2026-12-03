# P15g — Bomb-planted notification (gfx/icons/bomb_notification.tga, top centre): architecture design

- **Task:** P15g (`plans/2026-11-30_2026-12-04/p15g-bomb-planted-notification/`). Feature ID **F15.7**.
- **Depends on:** **P15e** (`TFBomb` message and its client state), **P15f** (round end / restart send state 0), **P15b** (`gHUD.m_tfMode`).
  Fork branch `tf/p15g-bomb-planted-notification` from P15f's tag; hl branch `features/p15g-bomb-planted-notification`.
- **Status: READY once its dependencies are merged** (no question of its own; placement and size are judged on screenshots). Multiplayer only (human 2026-12-03, P15f Q-F1): single-player never
  runs bomb defuse, so the notification never shows there. The image carries no bomb position (it is allowed for both teams under P15e 3.9).
- **Author:** architect agent, 2026-12-03. Code at `tf-base-110`.
- **References** (read only): `cstrike\addons\amxmodx\scripting\examples\TFM_BombNotification.sma` (the human's own plugin, author
  "Nguyen Duy Linh"), `scripting\include\mmcl.inc:26` (`MMCL_DrawTGA( id, tga, r, g, b, a, x, y, iCenter, fullscreen, fadeIn, fadeOut, hold, channel )`),
  `cstrike\TFM_TGA\NOTIFY_BOMB.tga`.

## 1. Goal

While a bomb is planted, every human client draws `gfx/icons/bomb_notification` at the top centre, pulsing once per second and tinted from
green to red as the timer runs out, exactly as the TFM plugin did, and hides it on defuse, explosion and round end.

## 2. The plugin, read line by line (what it does)

| Plugin | Behaviour |
|---|---|
| `plugin_init` | runs only in the Death Match game-play, Bomb Defuse sub-mode (`CS_DM_DE`); registers `TFM_HUD/BOMB_X`, `TFM_HUD/BOMB_Y` (per-player position) and a round-end log hook. |
| `bomb_planted` | stores the plant time (`get_gametime`) and the timer (`mp_c4timer` at that moment); for **every connected human (bots skipped), any team, alive or dead**: (re)start a task **1.0 s later** (`TASK_REACTIVE_TIME`). |
| `NotifyTheBomb_TASK` (every 1.0 s, re-arms itself) | skips if the bomb is no longer planted or the TGA file is missing; `percent = 100 - round( elapsed / timer * 100 )`; picks a colour by band and draws the TGA **centred** (`iCenter` 1) at the player's X/Y with **fade-in 0.5 s, fade-out 0.5 s, hold 0** (one 1-second pulse), alpha 255, on its own channel (a new draw replaces the old). |
| colour bands | `0 <= p <= 20` red **(255, 0, 0)**; `20 < p <= 40` orange **(255, 127, 0)**; `40 < p <= 60` yellow **(255, 255, 0)**; `60 < p <= 80` yellow-green **(144, 248, 8)**; `p > 80` green **(0, 255, 0)**; **`p < 0` draws nothing** (the task keeps running but nothing shows). |
| `bomb_defused`, `bomb_explode` | stop every player's task (the current pulse fades out by itself), clear "planted". |
| round end (`Round_End`, `Round_Draw`) | when a bomb was planted: stop the tasks. |
| `client_disconnect` | stop the task, forget the position. |

Image: 256 x 128, 32-bit, alpha, bottom-left origin (header type 2, descriptor 8); the opaque glyph is about 94 x 84 px at x 80-173, y 22-105 of the
canvas; desaturated grey (average RGB 108/107/84), so the band colour tints it. SHA-256
`e29048c3c85bf3633a44b26a6b6a1305a30e53a1032a8033dca72428d6452401` (131 116 bytes).

## 3. Design (client)

| # | Decision |
|---|---|
| N1 | **Asset:** `import-dev-assets.bat` block "bomb notification (P15g)", env `TF_TFM_TGA_DIR` (default `%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\TFM_TGA`), row `NOTIFY_BOMB.tga` -> **`gfx\icons\bomb_notification.tga`** (renamed as the human asked; hash above). Never committed. |
| N2 | **State:** P15e's `TFBomb` handler stores `{ state, plantClientTime = now - elapsed, timer }` (`now` = `gHUD.m_flTime` at receipt, so a late joiner lines up with the server's elapsed time). State 0/2/3 -> "not planted". |
| N3 | **Pure timing** (`client/tf_bomb_notify.{h,cpp}`, no engine calls): `Pulse( secondsSincePlant, timer )` -> `{ visible, alpha 0..1, r, g, b }`. Pulse k (k = 1, 2, ...) starts at plant + k seconds; its colour is taken from `percent` computed at the pulse start (`100 - roundf( k / timer * 100 )`, `roundf` = AMX `floatround` default, half away from zero); within the pulse `phase = t - start`: alpha = `phase / 0.5` for phase < 0.5, else `(1 - phase) / 0.5`. Before plant + 1 s nothing; `percent < 0` nothing. |
| N4 | **Hide:** state not planted -> nothing new starts; the pulse in progress **finishes its fade-out** (plugin behaviour: `remove_task` does not erase the image already drawn). Level change, `VidInit`, disconnect: cleared at once. Shown to every client in bomb defuse (both teams, alive, dead), never in the classic mode. |
| N5 | **Draw:** new HUD element `CHudBombNotify` (`client/hud_bomb_notify.cpp`, added in `CHud::Init`), `Draw` after the panels, texture `LOAD_TEXTURE( "gfx/icons/bomb_notification", NULL, 0, TF_CLAMP | TF_NOMIPMAP )` once per `VidInit` (missing file: nothing drawn, one console line `TFBOMBHUD missing gfx/icons/bomb_notification.tga`, as the plugin's `file_exists` check), drawn with TriAPI as the other textured HUD quads (`GL_Bind`, `kRenderTransTexture`, colour = band RGB, alpha = pulse alpha). |
| N6 | **Placement (top centre, by eye):** the whole 256 x 128 canvas centred horizontally, its top edge at `y = 0`, scaled by `ScreenHeight / 1080` (the canvas' own 22-px transparent top margin gives the gap), at integer pixels. The human judges it on screenshots at 1600 x 900 (`run.bat` default) and one other size; the scale and the top offset are constants in `tf_bomb_notify.h` tuned from those screenshots. The per-player X/Y commands of the plugin are not ported (one position for everybody, decided by the human on screenshots). |
| N7 | **Overlap:** the radar (top-left, P9/P14s) and the round clock (bottom-centre, P15f R8) do not overlap a top-centre icon at 16:9 and 4:3; checked on the screenshots. |
| N8 | **Test build only:** `tf_dev_bomb_notify <elapsed> [timer]` shows the notification as if a bomb had been planted `elapsed` seconds ago (for screenshots of each colour band without planting), `tf_dev_bomb_notify off`; `tf_dev_bomb_notify_scale` / `_y` (client cvars) for the live tuning session. Removed values become the constants of N6. |

Log (client, developer 1): `TFBOMBHUD show timer=<s>`, `TFBOMBHUD hide why=defused|exploded|round|level`.

## 4. Database / API / environment

Database: none. API: none. Settings: none in the real game (test-build tuning cvars only, N8). Import env var `TF_TFM_TGA_DIR` (optional). No secrets.

## 5. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `client/tf_bomb_notify.{h,cpp}` | pure pulse rules (N3) and the placement constants (N6). |
| fork | `client/hud_bomb_notify.cpp`, `client/hud.h`, `client/hud.cpp` | `CHudBombNotify` (N4, N5, N8). |
| fork | `client/hud_msg.cpp` (P15e's `TFBomb` handler) | store the plant time on the client clock (N2). |
| fork | `client/CMakeLists.txt` | sources. |
| fork | `client/tf_bomb_selftest.cpp` | tests. |
| fork | `TACTICAL_FORCE.md` | "Bomb defuse: the bomb-planted notification (P15g)", with the plugin mapping table of section 2. |
| hl | `scripts/import-dev-assets.bat` | N1. |

## 6. Tests to define (`client/tf_bomb_selftest.cpp`)

| Test | Branches |
|---|---|
| `TestNotifyPulseTiming` | t < 1 -> hidden; t = 1.0 -> alpha 0; 1.25 -> 0.5; 1.5 -> 1.0; 1.75 -> 0.5; 2.0 -> next pulse alpha 0; fractional pulses at 37.3 s. |
| `TestNotifyBands` (timer 45) | pulse 1 (p = 98) green; boundaries exactly: p 80 -> (144, 248, 8), 81 -> green, 60 -> yellow, 61 -> yellow-green, 40 -> orange, 41 -> yellow, 20 -> red, 21 -> orange, 0 -> red, -1 -> hidden; the pulse at 45 s (p = 0) red; at 46 s hidden. Rounding: `100 - roundf( 9 / 45 * 100 )` = 80 exactly; a 0.5 case rounds away from zero. Timer 10 and 90. Timer 0 / negative -> hidden (no division by zero). |
| `TestNotifyHide` | planted then defused at 10.3 s: the pulse started at 10 finishes (alpha at 10.75 = 0.5), nothing at 11.0; round state 0; level reset clears at once. |
| `TestNotifyPlacement` | 1600 x 900 and 1920 x 1080 and 1024 x 768: the canvas rectangle is centred (left = (W - w) / 2 to the pixel), top = the constant, integer pixels. |
| screenshots (test build) | `tf_dev_bomb_notify 2`, `12`, `21`, `30`, `40` (green, yellow-green, yellow, orange, red) at 1600 x 900, plus one real plant on `de_dust2_cz`; side by side with the plugin's colour table; approved by the human. |
| logged run | listen server, 2 clients: plant -> both clients log `TFBOMBHUD show` about 1 s later, the SF client sees it too; defuse -> hide; next round explosion -> hide; a third client joining with a bomb ticking shows it in phase. SP on `de_dust2_cz` (classic): `TFBomb` is never sent, nothing is drawn; `tf_dev_bomb_notify 12` still draws it (test aid). |
| real-build smoke | plant / explode on a listen server, icon shown, no `Host_Error`, no test commands present. |

**Existing tests that must change:** none.

## 7. Contract

```cpp
// client/tf_bomb_notify.h
namespace tf_bomb_notify
{
constexpr float kFirstDelay = 1.0f, kPulse = 1.0f, kFadeIn = 0.5f, kFadeOut = 0.5f;	// TASK_REACTIVE_TIME and its halves
constexpr int kCanvasW = 256, kCanvasH = 128;
struct Look { bool visible; float alpha; unsigned char r, g, b; };
int  PercentLeft( int pulseIndex, float timer );		// 100 - roundf( pulseIndex / timer * 100 )
bool BandColour( int percent, unsigned char &r, unsigned char &g, unsigned char &b );	// false when percent < 0
Look Pulse( float secondsSincePlant, float timer );
Look PulseAfterHide( float secondsSincePlant, float hiddenAt, float timer );	// the pulse running at hide time completes its fade-out
struct Rect { int x, y, w, h; };
Rect Place( int screenW, int screenH );			// N6 constants
}
```

## 8. Done when

Builds clean; self-tests pass; the colour-band and real-plant screenshots approved by the human; the logged runs match the plugin behaviour;
real-build smoke passes; import script and TACTICAL_FORCE.md updated; PRs merged, tag, gitlink.
