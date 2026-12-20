# P15ca.20.1 - remove the dead crosshair status bar code (follow-up to P15ca.20)

Status: authorised directly by the human 2026-12-20 ("merge code and clean up the things relate to player name for me"); no approval stop. No behaviour change: P15ca.20 already deleted the server sender (`CBasePlayer::UpdateStatusBar`), so `StatusText` / `StatusValue` were never sent.

## Changes (fork `tf/p15ca201-remove-status-bar` from `tf-base-296`, tag `tf-base-297` or the next free one)
- client: delete `client/statusbar.cpp` (CHudStatusBar, the two message hooks, `hud_centerid` use); remove it from `client/CMakeLists.txt`; remove class `CHudStatusBar` and member `m_StatusBar` from `client/hud.h`; remove `m_StatusBar.Init()` / `VidInit()` from `client/hud.cpp`. `GetClientColor` stays (kill feed, chat, killcam, name tags).
- server: remove `gmsgStatusText` / `gmsgStatusValue` (externs, definitions, `REG_USER_MSG`) in `user_messages.{h,cpp}`.
- test build: remove the `nocrosshair` case of `tf_test_nametags`, its counter, `NoteMessage` and the `MESSAGE_BEGIN` hooks (`enginecallback.h`, `util.h`, `tf_name_tags_server.{h,cpp}`).
- docs: `TACTICAL_FORCE.md` (P15ca.20 section, colour paragraph). CLAUDE.md / agent wiring do not mention it.
- hl: gitlink bump, this folder.

## Tests
No new test (pure deletion). Clean test and real x64 builds; `tf_nametags_selftest` (79), `tf_mode_selftest`, `tf_killmark_selftest`; `tf_test_nametags list|spectator|modes` in MP; SP and MP evidence runs (name tags still draw, nothing on the crosshair); real-build smoke (`logcheck --quiet`). Existing tests touched: only the `nocrosshair` case of `tf_test_nametags` is removed (human-authorised). No FGD, weapon, env var or database change.

## Outcome
Fork PR #297 merged, tag `tf-base-297`. Test and real x64 builds clean. `tf_nametags_selftest` 79, `tf_mode_selftest` 246, `tf_killmark_selftest` 79, `tf_hud_selftest` 239: all pass (`evidence/01-*`). `tf_test_nametags list|spectator|modes` PASS in TDM (modes also classic and FFA, `03-*`). Screenshots `02-mp-tags-crosshair-1..3.jpg`: MP, crosshair on a teammate shows only the overhead tag ("Victor"), nothing at the crosshair; `04-sp-crosshair.jpg` + `04-sp.log`: SP boots, HUD and crosshair fine, no Host_Error (no NPC was in view, so the SP crosshair shot shows an empty crosshair only). Real-build smoke: `smoke-map.bat de_dust2_cz 45` and a listen server (as_oilrig, 4 bots) `logcheck --quiet` OK (`05-*`). Grep after the change: no `StatusText`, `StatusValue`, `CHudStatusBar`, `hud_centerid` left in code (one historic comment in `server/player.cpp` and the docs sentence remain). Not done: the test dist lacks some dev-asset models (awp, famas p_ models, 556nato ammo; partial import in the worktree), harmless to the run.
