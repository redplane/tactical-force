# P15bg.3: remove the cl_himodels body switch: implementation plan and result

Fork branch `tf/p15bg3-remove-himodels` from `tf-base-238`, redplane/PrimeXT#240 (merged, tag `tf-base-239`); hl branch
`features/p15bg3-remove-himodels`. Worktree `D:\big-projects\hl-p15be1`.

## Changes (fork)

| File | Change |
|---|---|
| `client/render/gl_studio_init.cpp` | `CStudioModelRenderer::Init` no longer looks up `cl_himodels`; `StudioSetEntity` no longer sets a player's body to 255. The terror / sas / vip test stays for the other HL hack (the multiplayer "force helmet" body 1, which would replace the C4 backpack body), so the team models draw exactly as before |
| `client/render/gl_studio.h` | `m_pCvarHiModels` removed |
| `menu/tf_customize_menu.cpp`, `TACTICAL_FORCE.md` | mentions updated |

## Does the cvar still do anything?

- PrimeXT game code: no read of `cl_himodels` remains (`grep -i himodel` outside `external/` finds none).
- The engine (read only, not edited) still creates it (`engine/client/dll_int/ref_common.c`, default 1, archived) and its studio
  renderers (`ref/gl/gl_studio.c`, `ref/soft/r_studio.c`) read it. That code draws studio models only when the client DLL does not
  supply its own studio renderer; ours does (`HUD_GetStudioModelInterface` returns 1 and `g_StudioRenderer` draws every studio model,
  players included). The one other user of the engine path, mainui's player model preview (`PlayerModelView`), is only in the old
  `menus/PlayerSetup.cpp`, which is no longer built (P15bg.1). So in our game the cvar has no effect anywhere.

## Results

- Test build and real build x64: clean.
- Self-tests: the 29 client suites (accuracy, bomb, bot, corpse, create_server, crosshair, eye, grenade, handshake, hud, loadout,
  locked_rules, melee, meter, minimap, mode, nav, npc, occlusion, player_anim, scope, server_list, shield, studio_blend, version,
  view_tilt, vip, weapon_anim, weapons) give identical counts on tf-base-238 and on this branch, in the same MP run
  (`evidence/log-selftests-before-after.txt`); the one failure, `P13p precache` in `tf_weapons_selftest`, is pre-existing (a dev
  asset not imported on this install). `tf_trigger_selftest` not run (crashes on the baseline, as noted in P15ba.2).
- Team model: third-person view of the local player (terror model, MP listen server, classic) before and after: same model and body;
  only the idle pose differs by animation timing (`evidence/team-model-before-after-side-by-side.jpg`, `evidence/team-model-thirdperson-after.jpg`).
  The C4 backpack body was not shown in game; its code path is unchanged (terror / sas / vip skipped both hacks before and the
  remaining one after).
- Real-build smoke: SP de_dust2_cz loads and quits cleanly, no `Host_Error` (`evidence/log-real-build-smoke.txt`).
