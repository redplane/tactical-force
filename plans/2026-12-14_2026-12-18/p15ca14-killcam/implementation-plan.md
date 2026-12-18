# P15ca.14 Killcam (with the final killcam): implementation plan

Status: PLAN, awaiting approval. No code written. Design: `architecture-design.md` (READY, human approved 2026-12-19). Description: `description.txt`.

## Branches / merge order
- hl worktree `D:\big-projects\hl-p15ca14`, branch `features/p15ca14-killcam` (created from `main`). Fork `game/primext` branch `tf/p15ca14-killcam` from `tf-base-284` (created, same commit as the gitlink).
- Merges THIRD (after P15ca.16 `tf-base-285`, P15ca.15 `tf-base-286`); this fork tag will be `tf-base-287`. Plan: develop and unit-test on `tf-base-284`; before opening the PR, rebase the fork branch on the merged P15ca.15 master (and the hl branch on `main`), then wire the hooks that need it:
  - `PlayerDeathThink`: killcam early return before the P15ca.15 spectator start; pass `tf_killcam_server::EndTime( this )` as `holdUntil` to `tf_spectate_rules::StartDue`.
  - `client/r_view.cpp` branch order: final killcam, intermission, killcam, spectator, camera, third person, first person.
  - `tf_spectate::Think` pauses while the player is a final-killcam viewer.
  - Conflict files: `server/player.cpp`, `client/r_view.cpp`, `client/entity.cpp`, `client/hud*.cpp`, `server/user_messages.*`, CMake lists, `TACTICAL_FORCE.md` (append, keep both).
- P15ca.17 (merges after): if it is already merged when I rebase, I wire `tf_map_vote_server::Begin( now, FinalHoldUntil())` and skip the interim intermission hold; otherwise I add the interim hold in `CHalfLifeMultiplay::Think` (design 2.6) and P15ca.17 removes it.
- PRs: fork PR `tf/p15ca14-killcam` -> `master` (merge, tag), then hl PR `features/p15ca14-killcam` bumping the gitlink, ready for review.

## Work order (each step builds; test build first)
1. Spike (no commit): does a bot's `pev->weaponanim` change through `SendWeaponAnim`? Fix in the shared path if not. Spike the puppet technique (own `cl_entity_t` vs copy) and record which works.
2. `game_shared/tf_killcam.{h,cpp}` pure module (design 4.1) + `client/tf_killcam_selftest.cpp`.
3. `server/tf_killcam_server.{h,cpp}`: ring buffers, shot list, eligibility, build with trace budget, streaming (2 chunks/frame), playback state, skip, stop, EndTime, log lines. `TF_Occlusion_ClearLine` in `server/tf_occlusion.{h,cpp}`. `gmsgTFKillcam`.
4. Server hooks: `player.cpp` (Killed, PlayerDeathThink early return + OnButtons, Spawn), `client.cpp` (StartFrame, disconnect, `tf_killcam_ready`, SetupVisibility PVS at CameraOrigin, AddToFullPack cull for `InKillcam`), `server_weapon_layer_impl.cpp` and `tf_player_melee.cpp` (`OnShot`), `game.cpp` (cvar `tf_killcam`, dev commands).
5. Client: `tf_killcam_client.{h,cpp}` (message, replay container, playback clock, `tf_killcam_ready`), `V_CalcKillcamRefdef`, view model override, puppets, shot sound and flash, `hud_killcam.cpp` banner, `HidesHud` checks in crosshair, ammo, health, minimap, sniper scope, meter, radar.
6. Final killcam: `OnRoundEnd` in `CTeamRoundModeBase::EndRound` (restart = `RestartAt`, log `TFROUND restart-wait final=`), `OnMatchWinningKill` at the end of `PlayerKilled`, `FreezesPlayers()` read next to every `tf_mode::RoundFrozen()` that gates movement and fire (player.cpp max speed, weapon fire gate; bots read it too), final banner, shared build streamed to all humans, hold time, intermission hold.
7. Test-build commands `tf_test_killcam` (`setup`, `kill`, `check`, `final`, `finalnone`) and `tf_dev_killcam_dump`.
8. Docs: `TACTICAL_FORCE.md` section "Killcam (P15ca.14)", hl `README.md` paragraph (killcam, Space, `tf_killcam`).
9. Evidence (design 8.3), real-build smoke run, rebase, PRs.

## Files (design section 5 plus)
Create: `game_shared/tf_killcam.{h,cpp}`, `server/tf_killcam_server.{h,cpp}`, `client/tf_killcam_client.{h,cpp}`, `client/hud_killcam.cpp`, `client/tf_killcam_selftest.cpp`.
Change: `server/player.{h,cpp}`, `server/client.cpp`, `server/server_weapon_layer_impl.cpp`, `server/tf_player_melee.cpp`, `server/tf_occlusion.{h,cpp}`, `server/user_messages.{h,cpp}`, `server/game.cpp`, `server/gamerules/tf_team_round_mode.cpp`, `server/gamerules/multiplay_gamerules.cpp`, `server/gamerules/tf_mode.{h,cpp}` (only if the freeze read is centralised there), the movement/fire freeze reads, `client/r_view.cpp`, `client/entity.cpp`, `client/hud.{h,cpp}`, `client/hud_redraw.cpp`, six HUD element files, `server/CMakeLists.txt`, `client/CMakeLists.txt`, the client selftest registration, `TACTICAL_FORCE.md`; hl `README.md`.
No weapon is added: no FGD, catalogue, back-weapon, ground or ballistics rows. No database, no new environment variable (cvar `tf_killcam` only; client command `tf_killcam_ready`; message `TFKillcam`).

## Test cases
`tf_killcam_selftest` (test build; new suite, one group per function):
- `Eligible`: one case per `SkipWhy` (Off, SinglePlayer, BotVictim, Suicide, World, Npc, Bomb, ShortHistory) plus the None (start) case and the history boundary (exactly `kMinWindow`).
- `MakeWindow`: normal; spawn inside the window; kill at spawn + 0.5 s gives a short window.
- `MergeIntervals`: empty, one time, overlapping, touching, clipped at both ends, unsorted input. `InIntervals`: borders.
- `InViewCone`: ahead, 59 and 61 degrees, behind, yaw wrap at 180.
- `PhaseAt`: None, Hold, Streaming, Playing, Done and every transition; late stream; client never confirms (plays at `kDeathHold`).
- Wire: header round trip; a track that needs two chunks keeps sample order; shots round trip; position within 1/8 u; angles within 0.01 degree; truncated buffer rejected; Stop why byte.
- `SampleAt`: before, at, between, after; yaw across 180; discrete fields from the earlier sample.
- `FinalEligible`: round modes for each `Why` (SfEliminated, RebelsEliminated, AllDead, VipAssassinated yes; TargetBombed, BombDefused, TargetSaved, TimeUp, VipEscaped, VipNotEscaped no); last death suicide, world, NPC, bomb; stale last kill (over `kFinalKillMatch`); victim not last / not the VIP; match-winning kill (TDM / FFA) yes, time-limit end no; no human no; `tf_killcam` off no; bot victim allowed.
- `FinalEnd`, `FinalHoldUntil`, `RestartAt` (final later than today's, earlier, hold 0 = today's).

Server staged tests (test build, listen server, bots):
- `tf_test_killcam setup/kill/check` in TDM: asserts `TFKILLCAM start ... bot=1`, a `build` line with the killer bot in `sent` and a bot behind a wall in `hidden`, `play`, `stop why=end`, respawn at 7 s.
- Same in a bomb-defuse round: end, then spectator hand-over (after the rebase).
- `final`: one bot per team, last player killed by the enemy bot: `TFKILLCAM final start ... viewers=` includes the host, host frozen (no move, no fire), `TFROUND restart-wait final=`, restart after `FinalHoldUntil`. `finalnone`: time-out round gives `final-none` and today's timing.
- TDM with a low kill limit: match-winning kill, final killcam, intermission, `FinalHoldUntil` held.
- Negative cases, each logging `skip-none`: suicide, fall, world, NPC, bomb blast, `tf_killcam 0` (also no final, restart timing unchanged), bot victim, single-player NPC death (no `start` line).
- Space skip for one viewer only; killer dying or disconnecting mid-replay does not stop it; victim disconnect ends it with no error; classic mode: skip press does not respawn, next press does.

Existing tests touched: none (design 8.2). If a round self-test ends on a player kill and asserts the 5 s restart, its setup adds `tf_killcam 0` (setup only; I will ask first).
Regression: all existing self-test suites in the test build; real-build smoke (`scripts\smoke-map.bat`, quiet `engine.log`).

Evidence (design 8.3): own dist, `TF_NO_MOUSE=1`, scratch `TF_LOADOUT_DIR`, 1600x900, second client via `TF_INSTANCE`, 16 bots for 5 minutes, screenshots checked against references before relaying.

## Questions
No blocking questions. Choices I will make unless told otherwise:
1. Interim intermission hold vs vote wiring: decided at rebase time by what has merged (see above).
2. Puppet technique and bot `weaponanim` are settled by the step 1 spike and recorded in `TACTICAL_FORCE.md`.
