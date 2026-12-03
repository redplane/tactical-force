# P15h — Mission-result image at round end: architecture design

- **Task:** P15h (`plans/2026-11-30_2026-12-04/p15h-mission-result-message/`). Feature ID **F15.8**.
- **Depends on:** **P15f** (round end, winner, `TFRound`), **P15c** (teams). Fork branch `tf/p15h-mission-result-message` from P15f's tag (or
  P15g's if P15g lands first; the two touch different files); hl branch `features/p15h-mission-result-message`.
- **Status: READY once P15f is merged.** No open question: the plugin settles the behaviour; the position is judged on screenshots.
- **Author:** architect agent, 2026-12-03. Code at `tf-base-110`.
- **References** (read only, the human's own TFM plugins): `cstrike\addons\amxmodx\scripting\examples\TFM_MissionMessage.sma`,
  `SDK_Hook.sma:25-72` (when the round forwards fire), `scripting\include\mmcl.inc:26` (`MMCL_DrawTGA`), `cstrike\TFM_TGA\MISSION_MESSAGE\`.

## 1. Goal

When a bomb-defuse round ends with a winner, every player of the winning team sees `mission_success` and every player of the losing team
sees `mission_failed`, centred on the screen for 5 s, as the human's TFM plugin did; no voice is played.

## 2. Findings

### 2.1 `TFM_TGA\MISSION_MESSAGE` (read only)

| File | Size | Image | SHA-256 | Used |
|---|---|---|---|---|
| `MISSION_SUCCESS.tga` | 524 332 | 512 x 256, 32-bit, alpha, bottom-left origin; opaque part x 87-404, y 137-213; coloured | `99e9ae81abeb00c3a4e774f6c202c4225bb5f08dda7dd1ae3610f4d35deab0d9` | **yes** -> `gfx/icons/missions/mission_success.tga` |
| `MISSION_FAILED.tga` | 524 332 | 512 x 256, same format; opaque part x 56-383, y 127-212; grey | `3ab2afaab5660f200fb4e1cc1d872b69b074997c24254673f63f6b8a09f0e909` | **yes** -> `gfx/icons/missions/mission_failed.tga` |
| `ESCAPE_FAIL`, `ESCAPE_SUCCESSFULLY`, `GAME_OVER`, `SOLDIER_WIN`, `TEAM_CHANGE`, `ZOMBIE_WIN` (.tga, 256 x 128 each) | — | other TFM modes | — | no |

There is **no `ROUND_DRAW.tga`** although the plugin names one (`ROUND_DRAW_SPR`): on a draw the plugin's `file_exists` check fails and nothing is drawn.

### 2.2 The plugin, read line by line

| Plugin | Behaviour |
|---|---|
| `RoundEvent_TerWin` (forward from `SDK_Hook.sma:31,53-55`, the CS `MRAD_terwin` round-end audio, i.e. **every round the Terrorists win**) | for every connected human (bots skipped): Terrorist -> `MISSION_SUCCESS`, Counter-Terrorist -> `MISSION_FAILED`; spectators / unassigned: nothing. |
| `RoundEvent_CtWin` (`MRAD_ctwin`) | the reverse: CT success, T failed. **Confirms the coordinator's reading: winners see success, losers see failed.** Dead players are included (team, not alive, decides). |
| `RoundEvent_Draw` (`Round_Draw` log) | `ROUND_DRAW` for everybody -> missing file -> nothing shown. |
| `RoundEvent_Begin` (`Round_Start` log = the end of the freeze time) and `RoundEvent_Restart` (`#Game_Commencing`, `#Game_will_restart_in`) | remove the image for everybody. |
| `draw_message_hud` | removes the previous image on its channel, then `MMCL_DrawTGA( id, path, 255, 255, 255, 255, x, y, iCenter 1, fullscreen 0, fadeIn 0.0, fadeOut 0.0, hold 5.0, CHANNEL_MISSION_MESSAGE )`: **untinted (white), fully opaque, centred, no fade, shown 5 s**; x / y come from per-player commands `TFM_HUD/Message/Mission_X|Y` (default 0). The `HUD_FADE_IN_TIME 2.0` / `HUD_FADE_OUT_TIME 2.0` / `HUD_HOLD_TIME 1.0` constants are defined but **unused**. |
| `TDM_game_over`, `FFA_game_over`, `GunGame_GameExit`, the zombie block | other TFM modes (Team Deathmatch game end, FFA, Gun Game, zombie, commented out): not part of bomb defuse; not ported. |

## 3. Design

| # | Decision |
|---|---|
| M1 | **Server decides per player** (as the plugin): at the P15f round end with a winner, `TFMission` (new user message, `MSG_ONE`, byte: 1 success, 2 failed) to every connected player on a team, by `tf_teams::SameTeam( player, winner )`; Unassigned: none. Draw (P15f "Round draw" text): no message. Log `TFMISSION round=<n> winner=<rebel|sf> success=<count> failed=<count>`. |
| M2 | **Clear:** `TFMission` byte 0 to all when P15f's next round enters `Live` (the plugin's `Round_Start`, the end of the freeze; with the 0 s freeze of Q-F2 that is the restart itself), on a match end / level change, and on disconnect (client side). A newer result replaces the old one at once (same channel). |
| M3 | **Client:** `CHudMissionResult` (`client/hud_mission_result.cpp`): two textures `LOAD_TEXTURE( "gfx/icons/missions/mission_success" ... )` / `mission_failed` per `VidInit`; a missing file draws nothing and logs `TFMISSION missing <path>` once (the plugin's `file_exists`). Drawn untinted, alpha 1.0, `kRenderTransTexture`, for **5.0 s** from receipt, no fade (the plugin's 0 / 0 / 5). |
| M4 | **Placement (by eye):** the 512 x 256 canvas centred horizontally, its centre at a fixed fraction of the screen height (starting value 0.38, above the crosshair), scaled by `ScreenHeight / 1080`, integer pixels; constants in `tf_mission_result.h` set from the human's screenshots at 1600 x 900 and one other size (the plugin's per-player X / Y commands are not ported). Must not cover the P15g notification (top centre) or the P15f clock (bottom centre). |
| M5 | **Pure rules** `client/tf_mission_result.{h,cpp}`: `ResultFor( myTeam, winner )` (for the server side too, so it lives in `game_shared/`), `Visible( secondsSinceShown )`, `Place( w, h )`. |
| M6 | **Multiplayer only** (P15f Q-F1). Classic mode and SP: never sent. Test build: `tf_dev_mission <success|failed|off>` shows an image for screenshots. |
| M7 | **Asset:** `import-dev-assets.bat` block "mission result (P15h)", env `TF_TFM_TGA_DIR` (P15g's, default `...\cstrike\TFM_TGA`), rows `MISSION_MESSAGE\MISSION_SUCCESS.tga` -> `gfx\icons\missions\mission_success.tga` and `MISSION_MESSAGE\MISSION_FAILED.tga` -> `gfx\icons\missions\mission_failed.tga`, hashes above, all-or-nothing. Never committed. |

## 4. Database / API / environment

Database: none. API: none. Settings: none (test-build command only). Import env var `TF_TFM_TGA_DIR` (optional, shared with P15g). No secrets.

## 5. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/tf_mission_result.{h,cpp}` | pure rules (M5). |
| fork | `server/gamerules/tf_mode.cpp`, `server/user_messages.{h,cpp}` | `TFMission` send / clear (M1, M2). |
| fork | `client/hud_mission_result.cpp`, `client/hud.h`, `client/hud.cpp`, `client/hud_msg.cpp`, `client/CMakeLists.txt` | M3, M6. |
| fork | `client/tf_bomb_selftest.cpp` | tests. |
| fork | `TACTICAL_FORCE.md` | "Bomb defuse: the mission-result image (P15h)" with the table of 2.2. |
| hl | `scripts/import-dev-assets.bat` | M7. |

## 6. Tests to define (`client/tf_bomb_selftest.cpp`)

| Test | Branches |
|---|---|
| `TestMissionResultFor` | Rebel / Rebel win -> success; Rebel / SF win -> failed; SF / SF win -> success; SF / Rebel win -> failed; Unassigned / any -> none; any / Draw -> none; any / None -> none. |
| `TestMissionVisible` | 0, 4.99 visible; 5.0, 6 hidden; negative (clock jump) hidden. |
| `TestMissionPlacement` | 1600 x 900, 1920 x 1080, 1024 x 768: centred to the pixel, integer, inside the screen, not overlapping P15g's rectangle. |
| logged run (test build), listen server, 2 clients (Rebel, SF) | round won by Rebels (explosion): the Rebel client logs success, the SF client failed (`TFMISSION`), screenshots of both; a SF win (defuse): reversed; a dead player of the winning team also sees success; a draw: no image, "Round draw" text; the image is gone at the next round's start; a third client unassigned (joins during the round-end delay): none. |
| logged run, SP `de_dust2_cz` | classic: no `TFMISSION` line. |
| real-build smoke | two rounds on a listen server, images shown, no `Host_Error`. |

**Existing tests that must change:** none.

## 7. Contract

```cpp
// game_shared/tf_mission_result.h
namespace tf_mission_result
{
enum class Result : unsigned char { None = 0, Success = 1, Failed = 2 };	// wire value of TFMission
constexpr float kHoldSeconds = 5.0f;		// MMCL_DrawTGA hold 5.0, fade 0 / 0
Result ResultFor( int myTeam, int winner );	// tf_teams numbers; winner 1 Rebel, 2 SF, other -> None
bool   Visible( float secondsSinceShown );
struct Rect { int x, y, w, h; };
Rect   Place( int screenW, int screenH );
}
```

## 8. Done when

Builds clean; self-tests pass; the screenshots (success and failed, both teams) approved by the human; logged runs match the plugin; real-build
smoke passes; import script and TACTICAL_FORCE.md updated; PRs merged, tag, gitlink.
