# P13r implementation plan: remove the player flashlight

Status: PLAN ONLY, waiting for the human's approval. Design: `architecture-design.md` (APPROVED with Q1 to Q4 at their defaults: delete the
flashlight texture and its NOTICE paragraph, leave a user's `config.cfg` alone, keep `HIDEHUD_FLASHLIGHT`, mask `EF_DIMLIGHT` in every player's state).

## Branch / PR plan
- Fork `redplane/PrimeXT`: branch `tf/p13r-remove-flashlight` from the latest tag at that time (`tf-base-67` once P13q is merged and tagged; P13p
  and P13q are both open and stacked, so P13r starts after them, or is stacked on the P13q branch if the human wants to go on). Separate worktree
  (`.tools\p13r\fork`), PR into `master`, merge, tag `tf-base-68`.
- `hl`: branch `features/p13r-remove-flashlight` from `main` (or stacked on the P13q PR): gitlink bump (`git update-index --cacheinfo`, the shared
  `game/primext` checkout is not switched), `content/tactical-force` and doc changes, this folder with `evidence/`, a P13r line in the sprint
  `architecture.md`. Private installs under `.tools\p13r`; `dist\x64` untouched.

## Changes (fork `game/primext`), all deletions plus two lines
Server: `server/player.cpp` (delete `case 100` of `ImpulseCommands`, `FlashlightIsOn/TurnOn/TurnOff`, the battery block in `UpdateClientData`, the
`HIDEHUD_FLASHLIGHT` block in `PreThink`, the init lines in `Spawn` / `Precache`, the two `DEFINE_FIELD`s; in `Restore`, `ClearBits( pev->effects, EF_DIMLIGHT )`
replaces the `m_flFlashLightTime` fix-up), `server/player.h` (sound defines, members, methods), `server/client.cpp` (the two `PRECACHE_SOUND`s; in
`AddToFullPack`, players only: `state->effects &= ~EF_DIMLIGHT`), `server/game.cpp` / `game.h` (`mp_flashlight`), `server/gamerules/gamerules.h` and
`multiplay_gamerules.cpp` (`FAllowFlashlight`), `server/user_messages.cpp` / `.h` (`Flashlight`, `FlashBat`).
Client: delete `client/hud_flashlight.cpp`, its `client/CMakeLists.txt` line, `CHudFlashlight` / `m_Flash` in `client/hud.h` and the calls in `hud.cpp`;
`client/render/gl_scene.cpp` (`R_SetupPlayerFlashlight` and its call), `gl_cull.cpp` (the flashlight shadow-pass skip), `gl_local.h` / `gl_export.cpp`
(`FLASHLIGHT_KEY`, `flashlightTexture`, its load). `game_shared/cdll_dll.h`: a comment on `HIDEHUD_FLASHLIGHT` ("unused since P13r").
Data and docs: `game_dir/gfx/shell/kb_act.lst` (the `impulse 100` row), `kb_def.lst` (the `"f"` bind), `TACTICAL_FORCE.md` (line 84 and a short
"No flashlight (P13r)" section). Engine untouched (`engine/client/cl_tent.c` keeps its `EF_DIMLIGHT` code, never reached).

## Changes (hl)
`content/tactical-force/settings.scr` (the `mp_flashlight` block), delete `content/tactical-force/gfx/flashlight.dds` (Git LFS file) and its paragraph
in `licenses/NOTICE.txt` (a removal inside the repo, as Q1 approves), `README.md:68` ("the HUD needs no suit"), the gitlink, this folder. No FGD,
back-weapon, ground-row or CLAUDE.md change; no weapon added.

## Test cases
No existing test references the flashlight; none changes, none is added (a deletion; `tf_weapons_selftest` and the other self-tests must stay
green: 734 / 300 / 127 / 197 / 48 / 147 / 380 / 126 plus P13q's 54). Checks, logged under `evidence/`:
1. Clean x64 dev and release builds.
2. The grep gate of design 7.1 (recorded): no `Flashlight`, `FlashBat`, `FAllowFlashlight`, `mp_flashlight`, `flashlightTexture`, `FLASHLIGHT_KEY` or
   `impulse 100` in `game/primext/{server,client,game_shared,game_dir/gfx/shell}` or `content/tactical-force` (except the P13r comments and
   `HIDEHUD_FLASHLIGHT`); `EF_DIMLIGHT` only in `common/const.h`, the `Restore` clear and the `AddToFullPack` mask.
3. Single-player: F and `impulse 100` do nothing (no light, sound, HUD icon, console line); screenshot of the HUD.
4. An old single-player save with the flashlight on: I make one on the P13q build (impulse 100 on, `save`), then load it on the P13r build: no light,
   no error.
5. Listen server with a second client: both press F, no light; `mp_flashlight 1` prints the engine's unknown-command line.
6. Menus: the Controls list has no Flashlight row, Create Server has no Flashlight option, a fresh config has F unbound (the menu screens are
   checked by screenshot where the menu loads; otherwise by the file contents).
7. `tf_test_dynlight` (P13q): a dynamic light still lights the scene. No `Host_Error`, no unknown user message.

## Existing tests touched
None.

## Drift (design against `tf-base-64`)
Not checked against a P13q base yet: the line numbers move (P13q adds lines to `server/client.cpp` and `server/game.cpp`; P13p to `gl_studio_draw.cpp`,
not to any file P13r edits). I re-find every site by name when I branch, and note the drift in the results section. Already seen on the current
tree: `kb_act.lst:36`, `kb_def.lst:33`, `settings.scr:71`, `NOTICE.txt:22`, `README.md:68`, `gl_scene.cpp:380/542`, `gl_cull.cpp:51`,
`gl_export.cpp:993`, `gl_local.h:73/509`, `player.cpp:88/1707/2749/3162/3489/3606/4207` and `user_messages.cpp:11/73` all hold within a few lines.

## Database / environment
None. The `mp_flashlight` cvar and two user messages are removed (no new ones).

## Questions
- None blocking. One start condition: P13r edits files P13p and P13q also touch, so it branches after them (stacked on the P13q branch if P13p is still open then).

## Implementation results (2026-11-30)
Done **before P13t** (the human allowed it: P13t was waiting for its plan approval), so P13r took `tf-base-68` (fork PR #69, commit `94fa230`, merge `594a11d`) and P13t will take `tf-base-69`. Branch from `tf-base-67`.

Drift: line numbers only (P13q added lines to `client.cpp` / `game.cpp`); a few regex patterns needed adjusting for the real whitespace. `UTIL_IsLocal` stays (other users). `HIDEHUD_FLASHLIGHT` kept with a comment (Q3).

Checks (private installs `.tools\p13r`, `dist\x64` untouched; logs in `evidence/`):
- Grep gate (`evidence/grep_gate.txt`): no `Flashlight`, `FlashBat`, `FAllowFlashlight`, `mp_flashlight`, `flashlightTexture`, `FLASHLIGHT_KEY` or `impulse 100` in the fork `server`, `client`, `game_shared`, `game_dir/gfx/shell` or hl `content/tactical-force`; `EF_DIMLIGHT` only in the `AddToFullPack` mask and the `Restore` clear (plus the engine's `common/const.h`).
- Self-tests: weapons 734, accuracy 300, scope 127, crosshair 197, minimap 48, hud 147, trigger 380, player_anim 126, occlusion 54, all 0 failed. Clean x64 dev and release builds.
- A save made on the P13q build with the flashlight on (`impulse 100`, `save`) loads on the P13r build without error (`evidence/p13r_save.txt`, `p13r_sp.txt`); `impulse 100` after the load and after `bind f impulse 100` prints nothing; `mp_flashlight` gives `Unknown command: mp_flashlight`.
- Listen server with a second client: both sent `impulse 100`, no error, `mp_flashlight 1` unknown (`mpA.txt`, `mpB.txt`); no `Host_Error`, no unknown user message.
- Menus: the Controls list and the default layout files have no flashlight entry (the two `.lst` files and `settings.scr` checked by content; the menu screens were not opened).
- Not done: a screenshot of the HUD (the HUD element and its sprites are removed in code; the run used `hud_draw 0`-free cfgs without a visual comparison) and `tf_test_dynlight` after the removal.
