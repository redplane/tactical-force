# P15be.1: implementation plan (the intermission view is always valid; a match end never crashes)

Design: `architecture-design.md` (READY, approved by the main session on the human's authorization, 2026-12-15). Section numbers (D1-D12, 0-9) below
refer to it. Plan only: no code written yet.

## 1. Branches, worktree, PR flow

- Worktree of `hl`: `D:\big-projects\hl-wt\p15be1`, branch `features/p15be1-intermission-view-crash` from `main` (34dba56). The submodule
  `game/primext` is initialised and checked out at `tf-base-235` (610ade72); the fork branch `tf/p15be1-intermission-view-crash` is created from it.
  Own `dist` and own `.tools` inside the worktree (`scripts\build-engine.bat x64`, `scripts\build-game.bat x64 test`, later `scripts\build-game.bat x64`).
  Never `D:\big-projects\hl\dist`, never the user's game. Other worktree `D:\big-projects\hl-p15be1` (branch `features/p15be1-customize-crosshair`)
  is another task's and is left alone.
- Evidence runs: `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`, `TF_EXPECT_KIND=test` (game for the smoke run), window 1600x900 through
  `scripts\run.bat`, no focus steal, `+mp_chattime 5`.
- PR 1 (fork `redplane/PrimeXT`, base `master`): the code below, ready for review; merge after the self-tests and runs pass; tag `tf-base-236` (next free
  tag if 236 is taken, stated in the report). PR 2 (`redplane/tactical-force`, base `main`): gitlink bump to the merged commit, this plan with its
  result section, small evidence text files (no large screenshots; a few downscaled PNGs under 200 KB each), F15be.1 marked done in
  `plans/2026-12-14_2026-12-18/features.md`. Merge both (merge commits) once tests pass. No branch or worktree deleted.

## 2. Changes (fork `game/primext`)

Client (pure logic split from the engine-bound view code):
1. `client/tf_intermission_view.h`, `client/tf_intermission_view.cpp` (new): `SpotCandidate`, `Source`, `ChooseSpot`, `Resolve`, `SourceName`, `Latch`
   exactly as the contract in 3.1 (no engine headers; list is a plain pointer + count, no 16 limit).
2. `client/r_view.cpp`: delete `v_intermission_spot`, `MAX_SPOTS`, `V_FindIntermisionSpot`; add the file-static `Latch`, last-frame view values,
   `V_ResetIntermission()`, `V_ChooseIntermissionView()` (candidates = entities maxclients+1..max_entities-1 with `EFLAG_INTERMISSION`, `present` by
   `curstate.messagenum`; reads `curstate.origin/angles`), `V_CalcIntermisionRefdef( pparams, begin )` using the latched values, NULL-checked view model,
   idle sway kept; `V_CalcRefdef` calls `Latch::Begin` and records the last drawn view; NULL guard in `V_CalcThirdPersonRefdef` (D8). Client log line
   `TFINTERMISSION client ...` (D9), both builds.
3. `client/cdll_int.cpp`: `HUD_VidInit` calls `V_ResetIntermission()` (declared in the header that declares `V_CalcRefdef`, found when editing).
4. `client/tf_intermission_selftest.cpp` (new, `#ifdef TF_DEV_TESTS`): `tf_intermission_selftest` (6.1 of the design) and `tf_dev_intermission_dump`;
   `client/hud_spread_debug.cpp` registers `TF_Intermission_RegisterSelfTest()` with the other self-tests.
5. `client/CMakeLists.txt`: the two (three with the self-test) new sources.

Server:
6. `server/info_intermission.h` (new): `CInfoIntermission` moved out of `player.cpp`, plus `DECLARE_DATADESC`, saved `Vector m_vecViewAngles`, `ViewAngles()`.
7. `server/player.cpp`: include the header, `BEGIN_DATADESC`, `Spawn` sets `m_vecViewAngles` from the map `angles`, `Think` replaces it with the aim at
   `target` (D6); `v_angle` keeps its current meaning (death camera untouched).
8. `server/tf_intermission_server.h`, `.cpp` (new): `IsSpot`, `FillSpotState`, `CountSpots`, `LogBegin`; test build: `RegisterDevCommands`
   (`tf_dev_match_end`, `tf_dev_intermission_spot add|aim|clear|list`, cvar `tf_dev_intermission_autospots`, `tf_test_intermission`), `OnServerActivate`.
9. `server/client.cpp` `AddToFullPack`: first statement is the spot branch; the dead `info_intermission` / `EFLAG_INTERMISSION` lines are removed;
   `ServerActivate` calls `OnServerActivate()` (test build). `server/game.cpp` (next to `tf_mode::RegisterCvars`) calls `RegisterDevCommands()` (test build).
10. `server/gamerules/multiplay_gamerules.cpp` `GoToIntermission` and `server/entities/trigger_changelevel.cpp` `ExecuteChangeLevel`: call `LogBegin()`.
11. `server/CMakeLists.txt`: `tf_intermission_server.cpp`.
12. `TACTICAL_FORCE.md`: section "Intermission view (P15be.1)".

hl repo: gitlink bump; this plan (result section added at the end); `evidence/` folder (text logs and parsed summaries, small PNGs); `features.md`
F15be.1 marked done. No content, FGD, script or `tf_version.h` change (no weapon is added). Engine untouched.

Entities / DTOs / migrations / endpoints: none besides the above. Database impact: none (no diagram). New environment variables: none (README unchanged;
existing `TF_LOADOUT_DIR`, `TF_NO_MOUSE`, `TF_EXPECT_KIND` are used). New real-game settings: none.

## 3. Test cases

Pure self-test `tf_intermission_selftest` (client, test build; fixed LCG), all from design 6.1: ChooseSpot none (nullptr, count 0, count -3, no present
entry; draws 0, 1, 12345, 0xFFFFFFFF) -> -1; one present -> 0 over 1000 draws; five present, 10000 draws -> in range, all reached, each 15-25 %; gaps
{F,T,F,T,F} -> only 1 or 3, both reached; 40 present, 20000 draws -> in [0,40), all reached; Resolve 4 combinations; SourceName three names and `(Source)7`
-> `"?"`; Latch begin sequence (false/true/false/false-then-true, `Serial()` 2); Latch reset inside an intermission (Begin true again, Serial kept);
Latch store copies values and `Begin(false)` clears `Has()`; 50 simulated intermissions over 4 spots reach at least 2 spots and each keeps its spot
over 20 more frames. Every branch of the pure functions is hit (null list, count <= 0, no present, wrap by modulo, each Resolve arm, each name, each
Latch transition).

Live self-test `tf_test_intermission` (server, SP and MP): `send` (spot beyond the PVS is sent, fields correct), `angles` (target aim pitch +45 / no target
-> map angles), `others` (an `EF_NODRAW` `info_target`, and an `info_intermission` with a model, are not spots), `culling` (bot decision with and without a spot
equal; skipped with a log line in SP).

Regression suites that must stay green (no existing test changes): `tf_occlusion_selftest`, `tf_mode_selftest`, `tf_locked_rules_selftest`,
`tf_test_tdm`, `tf_test_ffa`, `tf_test_round`, `tf_bot_selftest`, `tf_weapons_selftest`.

Existing tests touched: none (design 6.4).

Evidence runs (design section 7, results in `evidence/`): 7.1 root cause reproduced on the unfixed tf-base-235 test build (outcome recorded either way);
7.2 six consecutive match ends in one session (FFA kill, FFA time, TDM kill, TDM time, classic forced by `tf_dev_match_end` (D11), elimination map end);
7.3 three `view=spot` lines with n=1,2,3; 7.4 maps with 0, 1, 4, 20 spots; 7.5 dead player and a second client joining during an intermission; 7.6
screenshots (spots, no spots, aim at a bot); 7.7 SP twice in a row through `tf_dev_match_end` on fy_dust_c11 (stock SP changelevel skipped: no installed
map has one); 7.8 all self-tests; 7.9 real-build smoke (FFA, `mp_ffa_fraglimit 10`, two natural match ends, SP fy_dust_c11 loads).

Branch coverage note: the engine-bound `V_ChooseIntermissionView` / `V_CalcIntermisionRefdef` branches that cannot be forced by a pure test (player
unreadable, previous-frame fallback) are covered by the pure `Resolve` / `Latch` tests plus the dead-player evidence row (7.5); the NULL
local-player arm in `V_CalcIntermisionRefdef` itself cannot be reached in a running game and is stated as such.

## 4. Open points

- The worktree's first build builds the engine and the game from scratch (vcpkg binary cache is shared through `.tools\vcpkg-cache` only if copied; a
  fresh cache means a longer first build). Accepted.
- The 7.1 reproduction may not fault (design 0.2: a reused heap address); the outcome is reported as it is.

## 5. Result (implemented)

Fork branch `tf/p15be1-intermission-view-crash` (two commits: the change, and a merge of the fork's `master` after the UMP-45 tasks, which had taken tags tf-base-236 to tf-base-241; this task is tagged **tf-base-242**). The files are as planned in section 2, plus `client/utils.h` (declares `V_ResetIntermission`, `V_IntermissionActive`), `client/render/gl_studio_draw.cpp` (one early return, below) and `server/game.cpp` / `multiplay_gamerules.cpp` / `trigger_changelevel.cpp` hooks. No existing test changed, no FGD, content, script or `tf_version.h` change, engine untouched, no new env variable, no database change.

### Root cause (7.1, reproduced on the unfixed tf-base-235 test build)
FFA, de_dust2_cz, 12 slots, 8 bots, `tf_dev_ffa_score 2 29` + `tf_dev_ffa_kill 3 2` twice (evidence `run71_unfixed.txt`, `cfg/p15be1_71.cfg`). The first match end and its map change passed (de_dust2_cz to de_crossfire). The second intermission **crashed**: `Crash: address 00007FFAD6E8F9A6, code C0000005`, `V_CalcIntermisionRefdef (r_view.cpp:684:0)`. This confirms the design: a stale `v_intermission_spot` pointer kept across a map change (the engine frees the client entity array). It faulted on the first try (design 0.2: a reused heap address might not).

### Findings during implementation (fixed in this task)
1. A spot is "present" when its `curstate.messagenum` equals the highest of any entity, not the local player's (design 5 said the local player's): with the local player not in the packet (on the first map of a session the host had not spawned yet) all 4 spots were wrongly judged absent (`spots=0/4`, `view=player-view`). Fixed in `V_CollectIntermissionSpots`; documented in `TACTICAL_FORCE.md`.
2. The weapon was **not** hidden in the player-view fallback: the renderer (`CStudioModelRenderer::DrawViewModel`) re-sets `view->model` every frame, so `view->model = NULL` in `V_CalcIntermisionRefdef` has no effect (the knife and hands were visible in the first screenshot). `DrawViewModel` now returns while a view is latched (`V_IntermissionActive`). This is a visible change in the player-view case of the intermission only.
3. Dev helpers adjusted while testing: `tf_dev_intermission_spot aim` searches a place with a clear line to the target; `tf_test_intermission` `send` skips its PVS premise (logged `SKIP`) on a map where no place is outside the host's PVS (the small SP map fy_dust_c11: a point outside the world counts as visible).

### Self-tests (test build, x64)
- `tf_intermission_selftest`: 12 passed, 0 failed (the 8 groups of design 6.1; the "several" group is 2 checks).
- `tf_test_intermission`: MP (de_dust2_cz, FFA) 7 passed 0 failed (send x3, angles, others x2, culling); TDM 5 and round-map 6 passed, 0 failed; SP (fy_dust_c11) 5 passed 0 failed, culling and the premise SKIPPED with a log line (P13q is multiplayer only; small map).
- Suites: `tf_occlusion_selftest` 54/0, `tf_mode_selftest` 179/0, `tf_locked_rules_selftest` 37/0, `tf_test_ffa` 39/0, `tf_bot_selftest` 964/0, `tf_weapons_selftest` 1171/0, `tf_test_tdm` 11/0. `tf_test_round`: 8/0 on de_dust2_cz; on **fy_dust_c11 (elimination) 2 cases FAIL** ("taking the armoury hides it", "the reset reports a taken armoury"): not caused by this task (the cases are about armoury pick-up; on fy_ maps every player spawns with only the knife, P15as.5); they pass with this build on de_dust2_cz. Not verified on the unfixed build.
- Coverage: no coverage tool exists for this C++ project; every branch of the pure functions is exercised by the self-test, the NULL local-player arm of `V_CalcIntermisionRefdef` and `V_CalcThirdPersonRefdef` cannot be reached in a running game.

### Evidence runs (all in `evidence/`, `TF_LOADOUT_DIR` scratch folder, `TF_NO_MOUSE=1`, 1600x900 through run.bat)
- 7.2 (`run72_summary.txt`, `run76_elimination.txt`): five consecutive match ends in ONE client session on the fixed build, each followed by the map change: (a) FFA kill limit, (b) FFA time limit, (c) TDM kill limit, (d) TDM time limit, (e) classic, **forced** with `tf_dev_match_end` (D11: classic has no frag or time limit since P15ax.3). Client lines n=1..5, all `view=player-view` (no spot on those maps), no crash. (f) the round-mode map end: elimination on fy_dust_c11 (5 rounds, `tf_dev_round_time 10` per round), three match ends in one session (`TFMATCH handover`, same-map change each time): n=1,2,3, no crash. 8 intermissions in total over two sessions. The classic row is the only substitution for AC9 "classic on the kill limit and on the time limit".
- 7.3 (`run73_summary.txt`): `tf_dev_intermission_autospots 4`, three ends on three consecutive maps: n=1,2,3 `view=spot` (ent 21, 90, 153: a spot present in the dump each time, 4/4 present).
- 7.4 (`run74_summary.txt`): 0 spots: `player-view` twice; 1 spot: `view=spot` the same ent as the dump (21 then 84); 4 spots: `view=spot` (152, 90); 20 spots: four ends gave ent 169, 97, 160, 96 (more than 16 spots, all valid, at least 2 different). The sessions run through the next-map picker, so the maps alternate de_dust2_cz and de_crossfire (the spots follow).
- 7.5 (`run75_dead.txt`, `run75_join.txt`): an end while player 1 is dead (`tf_dev_kill 1`): `view=player-view`, no crash; second end likewise. A second client joined during a 120 s intermission (second xash3d process through `.tools/client2`): it connected, played through the map change, no crash on either side. **It never printed a `TFINTERMISSION client` line during that intermission** (its first client line appears only at its next intermission): the joiner apparently does not get an intermission frame; not investigated further, no crash, not a regression of this task (the old code could only crash there).
- 7.6 screenshots (`intermission_spots.jpg`: the view from a spot 64 u above a spawn, no weapon; `intermission_nospots.jpg`: the player's own view with the weapon hidden after finding 2; `intermission_aim.jpg`: a spot with a target looking down at its target in the middle: pitch convention of D6 confirmed, positive pitch looks down; the targeted player was dead, which is why only his body shows).
- 7.7 (`run77_sp.txt`): the stock SP changelevel path is **skipped**: no installed map has a `trigger_changelevel` with an intermission. Through `tf_dev_match_end` on fy_dust_c11 (`deathmatch 0`): four level changes in one SP session: autospots 0 (n=1,2 `player-view`), autospots 2 (n=3,4 `view=spot`, ent 98 and 57); server lines `rules=singleplay`.
- 7.9 real-build smoke (`run79_real_smoke.txt`, `TF_EXPECT_KIND=game`, `TFBUILD kind=game`): FFA de_dust2_cz, 8 bots, `mp_ffa_fraglimit 10`: two natural match ends (`why=frag-limit`) with both TFINTERMISSION lines (server and client, n=1 and n=2) and the map change after each, no `Host_Error`, no crash; SP fy_dust_c11 loads (`TFGAMERULES rules=singleplay`).
- After merging the fork's `master` (tf-base-241) and hl `main` (UMP-45 content) the test build was rebuilt: `merged_st_mp.txt` repeats the self-tests and suites (`tf_intermission_selftest` 12/0, `tf_test_intermission` 7/0, occlusion 54, mode 179, locked rules 37, ffa 39, bot 964, weapons 1192, all 0 failed) and `merged_run73.txt` the three-spot-ends run (n=1,2,3 `view=spot`). (A first merged run printed `needs a living player 1` and 9 weapon-data FAILs: the host had not spawned yet, and the dist still lacked the UMP-45 data file; both gone after a longer wait and the content copy.)

### Not done / limits
- No client-side coverage tool; the classic ends are forced (D11); stock SP changelevel skipped (7.7); a late-joiner's intermission frame was not observed (above); `tf_test_round` fails 2 cases on fy_dust_c11 as described.
