# P15bi.2 implementation plan: a player who joins during the intermission sees the end-of-match view

Follows `architecture-design.md` (READY, approved by the main session on the human's authorization, 2026-12-15) with no deviation.

## Branches / PRs
- Fork `redplane/PrimeXT`: branch `tf/p15bi2-intermission-late-joiner` from tf-base-243; PR into `master`, merged, then the next free `tf-base-N` (re-checked right before tagging).
- hl: branch `features/p15bi2-intermission-late-joiner` from `main`: gitlink bump, `scripts\run.bat` (D10), this plan with its Result, small evidence, F15bi.2 done in `features.md`.

## Changes (fork `game/primext`)
| File | Change |
|---|---|
| `server/tf_intermission_join.{h,cpp}` | New, pure: `HoldOnSpawn`, `SendHudNow`, `PickSpot`, `SpotClassOrder`, `RefuseCommand` (design 3.1). |
| `server/tf_intermission_server.{h,cpp}` | `HoldsNewPlayers`, `PlaceHeld`, `Hold`, `IsHeld`, `JoinerThink`, D6 lines; test build: `OnClientConnect`, cvar `tf_dev_intermission_on_connect`, `tf_test_intermission_join`, `tf_intermission_join_selftest`. |
| `server/player.{h,cpp}` | `m_bTfIntermissionHeld`, `m_vecTfHoldOrigin`, `SendInitHUD( bool )` (the `m_fInitHUD` block of `UpdateClientData` moved unchanged); `Spawn` hold branch; `PreThink` game-over branch calls `JoinerThink`. |
| `server/gamerules/gamerules.cpp` | `CGameRules::ClientCommand` refuses `jointeam` while `g_fGameOver` (D7). |
| `server/bot/tf_bot_manager.cpp`, `server/bot/tf_bot.cpp` | D4: no kit for a held bot, no `RefillReserve`, `RunAlive` freeze branch also on `IsHeld`. |
| `server/client.cpp` | test build: `OnClientConnect` after the handshake check. |
| `server/CMakeLists.txt` | `tf_intermission_join.cpp`. |
| `client/tf_intermission_view.{h,cpp}` | `EyeSource`, `PlayerEye`, `EyeSourceName` (D5). |
| `client/r_view.cpp` | `g_drewPlayFrame`; `V_ChooseIntermissionView` uses `PlayerEye`, appends `eye=` to the client line. |
| `client/tf_intermission_selftest.cpp` | new checks (`PlayerEye`, `EyeSourceName`, joiner latch sequence). |
| `TACTICAL_FORCE.md` | "Late joiner (P15bi.2)" paragraph in the intermission section. |

hl: `scripts\run.bat` (`TF_INSTANCE`, `TF_INSTANCE_PORT`), gitlink, plan, evidence, `plans/2026-12-14_2026-12-18/features.md`.
No FGD, weapon, content, data file, `tf_version.h` or engine change. No new real-game setting. Database: none.

## Test cases
- `tf_intermission_join_selftest` (server, test build): `HoldOnSpawn`, `SendHudNow` (4 combinations), `PickSpot` (0, negative, 1, 5 over 10000 draws), `SpotClassOrder` (dedupe, nullptr, empty, max 1, null out), `RefuseCommand` (5 cases).
- `tf_intermission_selftest` (client): `PlayerEye` predicted / packet / none / null arrays, `EyeSourceName`, latch joiner sequence.
- `tf_test_intermission_join` (live): held, hud, bot-add, bot-still, place, kick.
- Existing tests touched: none. Re-run and keep green: `tf_intermission_selftest`, `tf_test_intermission` (MP and SP), `tf_mode_selftest`, `tf_locked_rules_selftest`, `tf_test_ffa`, `tf_test_tdm`, `tf_bot_selftest`, `tf_weapons_selftest`.
- Evidence runs 7.1 to 7.10 of the design (unfixed run, spots / no spots, connect-before, two joiners and a bot, disconnect and reconnect, round-mode, last second, self-tests, real-build smoke).

## Environment variables
`TF_INSTANCE`, `TF_INSTANCE_PORT`: read only by `scripts\run.bat`, optional (documented in the run.bat header; the project has no README env table for run.bat switches).

## Result (implemented)

Fork `redplane/PrimeXT` PR #248 (branch `tf/p15bi2-intermission-late-joiner`, merged with master tf-base-246 before the merge), tagged **tf-base-247**. hl branch `features/p15bi2-intermission-late-joiner`: gitlink bump, `scripts\run.bat`, this plan, evidence, F15bi.2 done in `features.md`. As designed (sections 3 and 4 of `architecture-design.md`), no deviation in behaviour. No existing test changed, no FGD, content, `tf_version.h`, engine or database change, no new real-game setting.

### Root cause: confirmed (run 7.1, unfixed tf-base-243 test build, `evidence/run71_unfixed.txt`)
FFA de_dust2_cz, 4 bots, autospots 4, `tf_dev_match_end`, joiner j1 during the intermission: j1 prints **no** `TFMODE client`, **no** `TFINTERMISSION client` line, its latch stays empty (`latch has=0 kind=player-view serial=0` in `tf_dev_intermission_dump`) and it **was spawned with the knife** (`TFMELEE set/draw w=knife` right after `client connected`), exactly as design section 0 predicted. After the fix (7.2) the same sequence gives `TFMODE client`, `TFINTERMISSION client n=1 view=spot`, no `TFMELEE` line during the intermission.

### What changed (fork)
New `server/tf_intermission_join.{h,cpp}` (pure rules); `tf_intermission_server.{h,cpp}` (`HoldsNewPlayers`, `PlaceHeld`, `Hold`, `IsHeld`, `JoinerThink`, the `TFINTERMISSION join / inithud / refuse` lines; test build: `OnClientConnect`, `DevFrame`, cvar `tf_dev_intermission_on_connect`, `tf_test_intermission_join`, `tf_intermission_join_selftest`); `player.{h,cpp}` (`m_bTfIntermissionHeld`, `m_vecTfHoldOrigin`, `SendInitHUD`, the `Spawn` hold branch, `JoinerThink` in the `PreThink` game-over branch); `gamerules.cpp` (`jointeam` refused); `bot/tf_bot_manager.cpp`, `bot/tf_bot.cpp` (D4); `client.cpp` (test hook, `DevFrame` call); `client/tf_intermission_view.{h,cpp}`, `r_view.cpp` (`PlayerEye`, `eye=` field), `tf_intermission_selftest.cpp` (+6 checks); `TACTICAL_FORCE.md` ("Late joiner (P15bi.2)"); `client/render/gl_world_new.cpp` (see finding 2).

### Findings during implementation
1. `CBasePlayer::RemoveAllItems` ends with `UpdateClientData()`. Called from `Hold` with `m_fInitHUD` set it sent the whole HUD start inside the spawn (before the joiner could take it, no `inithud` line, no client line). `Hold` now clears `m_fInitHUD` around the call; `JoinerThink` sends the HUD start on the first `PreThink`.
2. **A client crash at the map change, found by this task's runs and fixed here.** Twice a joiner (j1 in the first run, j2 after a `reconnect`) crashed on the map change to de_crossfire: `Crash: address 00007FFACBB659F4, code C0000005`, `R_TextureAnimation (gl_rsurf.cpp:34)` <- `Mod_ShaderSceneForward (gl_world_new.cpp:822)` <- `Mod_PrecacheShaders (:1245)` <- `R_ProcessWorldData (:2264)` <- `Mod_LoadWorld` <- `CL_PrecacheResources`. `R_TextureAnimation` reads `RI->currententity->curstate.frame`; at a world load the engine has freed the client entity array (the P15at finding), and `RI->currententity` still pointed into it (an intermission frame draws no view model, which is what normally clears it). `Mod_PrecacheShaders` now sets `RI->currententity = NULL` (nothing is drawn there). The crash is heap-dependent (the P15be.1 runs and most runs here did not hit it), so the cause is confirmed by the stack and the code, but the fix is proven only by the absence of the crash in the later runs (about 10 joiner map changes, none crashed, including a `reconnect` one); the crash logs of the two hits were overwritten by later runs (the stack above is copied from them).
3. The late joiner's first drawn frame is, in every run, a predicted one (`eye=predicted` in the client line, origin = his spawn point + the stand eye): the `PlayerEye` packet fallback (D5) never triggered in a live run; it is covered by the pure checks only.
4. A console `kick` is executed only when the command buffer reaches it; the evidence driver keeps a `wait` poll loop at the front of the buffer, which starves server-queued text, so the live test reports the bot's slot being free as `INFO` only (the checks are: the bot was found and kicked, the intermission goes on, no other held player changed).
5. Evidence harness: a host and a joiner on the default port 27015 can talk to another process listening there (other agents' hosts run on the same machine): twice a joiner stayed in "connecting" for minutes. The final runs use the host port 27115 (`-port 27115`, `connect 127.0.0.1:27115`).

### Self-tests (test build, x64, after merging master tf-base-246; `evidence/run79_selftests.txt`)
`tf_intermission_join_selftest` 12/0, `tf_intermission_selftest` 18/0 (12 P15be.1 + 6 new), `tf_test_intermission` MP 6/0 (SP 5/0), `tf_occlusion_selftest` 54/0, `tf_mode_selftest` 230/0, `tf_locked_rules_selftest` 37/0, `tf_test_ffa` 39/0, `tf_test_tdm` 11/0, `tf_test_round` 11/0 (fy_dust_c11, elimination), `tf_bot_selftest` 964/0, `tf_weapons_selftest` 1192/0 (the dist needed the weapon assets copied from the user's dist first; without them 1 case fails: the same on the unfixed build). `tf_test_intermission_join` (live): 13/0 on the FFA and TDM joins, 16/0 with two joiners (held, hud, place for every held human and bot; bot-add, bot-still, kick).
No coverage tool exists for this C++ project; every branch of the new pure functions is exercised by the self-tests; the `PlayerEye` packet arm only by them.

### Evidence runs (all in `evidence/`; `TF_LOADOUT_DIR` scratch folder, `TF_NO_MOUSE=1`, every client through `scripts\run.bat`, joiners with `TF_INSTANCE`; worktree dist; driver scripts in `evidence/scripts/`)
- **7.1 unfixed**: above (`run71_unfixed.txt`).
- **7.2 (a) with spots** (`run72_a_spots.txt`, `joiner_intermission_spot_view.jpg`): `TFINTERMISSION join` + `inithud` on the server, j1 `TFMODE client` then `view=spot ent=21` (a spot present in its own `tf_dev_intermission_dump`), no `TFMELEE` line; B gives `TFLOADOUT client B decision=nothing verdict=not-playing`; `jointeam 1` gives `TFINTERMISSION refuse cmd=jointeam`; through the map change j1 prints `TFMODE client` again and spawns normally. The screenshot: the spot view, the scoreboard with "Player (1)" 0 / 0, no weapon and no other HUD.
- **7.3 (a) no spots, TDM** (`run73_a_nospots_tdm.txt`, `joiner_intermission_player_view_tdm.jpg`): `view=player-view ent=-1 spots=0/0 eye=predicted`, origin = the server `join` origin + the stand eye 18.3 on z (a spawn point at z -87 gives -68.8): the place he would be put at; the screenshot shows the Special Force spawn tunnel, no weapon, the scoreboard lists him under Special Force with 0 / 0.
- **7.4 (b) connects before, loads during** (`run74_*`): `tf_dev_intermission_on_connect 1`: `dev match-end why=connect` before the `join` line, client line n=1, once with 4 spots (`view=spot`) and once with none (`player-view eye=predicted`); both through the map change.
- **7.5 two joiners + bots + disconnect + reconnect** (`run75_*`): j1 and j2 each print their client line (n=1) during the same intermission; `tf_bot_add` and a quota raise add 4 bots, all `join ... bot=1` held, the live test 16/0; j1 `disconnect` (nothing crashes, the intermission goes on); j2 `reconnect`: a second `join` and client line n=2; the map change follows on time; no crash on any side.
- **7.6** is covered by 7.5 (disconnect, reconnect) and by the live test's `kick` case.
- **7.7 round-mode map end** (`run76_*`): elimination on fy_dust_c11 (match end forced with `tf_dev_match_end`): same result as 7.2 (`join ... team=sf spot=info_player_start`, `view=spot`).
- **7.8 last second** (`run77_*`): `mp_chattime 8`. Joiner 3 s after the begin line: held (`join` line), the map changes 4 lines later, j1 goes on into the next map through the engine reconnect and spawns normally (`TFMODE client`, knife draw), no crash. Joiner 5 s after: its connect only completes on the next map (no `join` line on the first map), then the normal join; no crash. Recorded: both outcomes are "arrives on the next map normally".
- **7.9** self-tests above; **SP** fy_dust_c11 `deathmatch 0` (`run78_sp.txt`): the intermission twice in one session, client lines n=1 and n=2, **no** `TFINTERMISSION join` line (SP never holds), `TFGAMERULES rules=singleplay`.
- **7.10 real build** (`scripts\build-game.bat x64`, `TF_EXPECT_KIND=game`, `TFBUILD kind=game` on both sides; `run710_real_smoke.txt`): FFA de_dust2_cz, 8 bots, `mp_ffa_fraglimit 10`, the bots end the match (`TFMATCH handover`, no dev command): server `TFINTERMISSION join player=10` and `inithud player=10`, j1 `TFINTERMISSION client n=1 view=player-view eye=predicted`, both instances go through the map change, no `Host_Error`, no crash. Real SP fy_dust_c11 loads (`run710_real_sp.txt`). Both x64 builds (real and test) compile and link.

### Not done / limits
No coverage tool; the `PlayerEye` packet arm never occurred live; the renderer crash fix (finding 2) cannot be proven by one run (heap-dependent); the console `kick` slot-free check is informational (finding 4); bots already in the match keep the stock intermission behaviour (design D4, out of scope); on the elimination map the held joiner has no knife either (as designed).
