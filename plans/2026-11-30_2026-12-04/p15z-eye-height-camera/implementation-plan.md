# P15z: first-person camera at the player model's eyes: implementation plan

Status: IMPLEMENTED (phase 2; the human approved this plan on 2026-12-04; fork PR and tag `tf-base-146`, hl PR: see the end of this file). Contract: `architecture-design.md` (READY; the human approved it on 2026-12-04 and accepted Q-Y1 = (A), the duck pressed in the air stays an instant switch, and Q-Y2 = the swimming height comes from `treadwater`, falling back to `swim`). `description.txt` is not edited.

## 1. Branches, worktree, PRs

- Worktree: `D:\big-projects\hl-p15z-eye` (new, from `origin/main`; its own `dist\x64`, test build + dev assets via `scripts\import-dev-assets.bat`). The existing `D:\big-projects\hl-p15y` is on `features/p15y-free-for-all` (another task) and is not reused. I never build or run in `D:\big-projects\hl\dist\x64`, never kill the user's game, and launch runs through `scripts\run.bat` (1600x900) with the opt-in switch that stops mouse capture and focus steal.
- Fork `redplane/PrimeXT`: `tf/p15z-eye-height-camera` from tag `tf-base-145`; PR into `master`, merge, tag `tf-base-146`. No `Backport-of` trailer (new feature).
- hl: `features/p15z-eye-height-camera` from `origin/main`; PR into `main`: gitlink bump to `tf-base-146`, the test map and its generator, this folder (plan + evidence). No engine change, not stacked (no unmerged dependency).

## 2. Changes

### 2.1 Fork (`game/primext`)

| File | Change |
|---|---|
| `game_shared/tf_eye_height.h`, `.cpp` | new, namespace `tf_eye`, exactly the 4.1 signatures (`Stock`, `StateName`, `StockFor`, `HullTop`, `HullBottom`, `Quantize`, `ApplyHullRule`, `Format`, `Parse`, `PickState`, `NonDuckState`, `Approach`, `DuckBlend`). Pure, no engine or studio dependency. |
| `game_shared/tf_eye_model.h`, `.cpp` | new, namespace `tf_eye_model`, 4.2 (`Evaluate`, `FindBone`, `FindSequence`, `kEyeOffset` (9, 3, 0), name lists). Uses a function-static `CStudioBoneSetup`, `CalcAnimation`, `SlerpBones`, `tf_gait::BuildGaitWeights`. Header validation never reads outside the buffer. |
| `game_shared/tf_gait_mask.h` | `git mv` from `client/render/tf_gait_mask.h`, content unchanged; `client/tf_npc_selftest.cpp` include changes to `"tf_gait_mask.h"` (include path only, not a test change). |
| `game_shared/playermove.cpp` | include `tf_eye_height.h`; replace the local `VEC_VIEW` / `VEC_DUCK_VIEW` defines; add `PM_TF_Heights` (per `player_index` cache of the `tfeye` physinfo text, `Stock()` on a missing or bad key, client-side `TFEYE client` log on change), `PM_TF_MoveInput`, `PM_TF_EyeHeight` (called right after `PM_Duck()`); `PM_Duck` blend through `tf_eye::DuckBlend`, finish at `H[kDuck]` (instant also in the air, Q-Y1 A); `PM_UnDuck` no longer snaps `view_ofs[2]`. Dead view (-8) and observers untouched. |
| `server/tf_eye_server.h`, `.cpp` | new, 4.3: `ResetForMap`, `PrecachePlayerModel` (PRECACHE_MODEL, then one `Evaluate` per path per map from `MODEL_HANDLE` data, fallback `LOAD_FILE`), `Lookup`, `ApplyToPlayer`, `ApplyForModelIndex`, logs `TFEYE model= / fallback / cached / set / stock`; test build: `ComputeCount`, `EntryCount`, `DevFrame`. |
| `server/client.cpp` | `ClientPrecache`: `ResetForMap()` first; the three player-model `PRECACHE_MODEL` calls go through `PrecachePlayerModel` (file-size checks and `TFPLAYERMODEL` lines stay). |
| `server/player.cpp` | `Spawn`: `pev->view_ofs = VEC_VIEW` becomes `ApplyToPlayer( this, "spawn", true )` after `SET_MODEL` and `UTIL_SetSize`; `Restore`: `ApplyToPlayer( this, "restore", false )`; `PostThink`: test-build `DevFrame`. `util.h` `VEC_VIEW` / `VEC_DUCK_VIEW` stay (NPC players and HL monsters keep 28 / 12). |
| `game_dir/delta.lst` | `clientdata_t.view_ofs[2]`: `DT_SIGNED \| DT_FLOAT, 16, 64.0`. Client and server must be the same build. |
| `server/game.cpp` (`#ifdef TF_DEV_TESTS`) | cvars `tf_dev_eye_ofs`, `tf_dev_eye_marker`, `tf_dev_eye_log`; command `tf_test_eye <client#> [team \| report]`. |
| `server/bot/tf_bot_manager.cpp` (`tf_dev_bot_cam`, test build) | `eyeUp - 28.0f` becomes `eyeUp - host->v.view_ofs.z` (both lines). No other bot change: the bots already use `pl->EyePosition()`. |
| `server/server_weapon_layer_impl.cpp`, `client/client_weapon_layer_impl.cpp`, `client/weapon_predicting_context.cpp` | test-build only `TFEYE gun` / `TFEYE view side=client` logs (levels 2 / 1 of `tf_dev_eye_log`). |
| `client/tf_eye_height_selftest.cpp` | new, section 3.1; command `tf_eye_selftest`, registered in `client/hud_spread_debug.cpp` beside `TF_ViewTilt_RegisterSelfTest`. |
| `server/CMakeLists.txt`, `client/CMakeLists.txt` | add `game_shared/tf_eye_height.cpp` and `tf_eye_model.cpp` to both shared source lists; `tf_eye_server.cpp` to the server; `tf_eye_height_selftest.cpp` to the client (confirm by reading both lists; neither is globbed for `game_shared`). |
| `TACTICAL_FORCE.md` | new section "Eye height (P15z)" (the four states, pose per state, eye offset, hull rule, `tfeye` key, approach speed, duck / unduck, logs, test-build cvars and commands, "a new player model needs no numbers: precache it through `tf_eye_server::PrecachePlayerModel`", Q-Y1 / Q-Y2 answers). |

### 2.2 hl repo

| File | Change |
|---|---|
| `scripts/maps/gen_eyetest_map.py` | new (D14): lit room, `func_water` pool (`skin -3`, 40-deep shallow end, 128-deep deep end), `func_ladder` to a 128-high ledge, 36-high vent, stairs, 4 `info_player_start`, 4 `info_player_deathmatch`. |
| `scripts/maps/tests/test_gen_eyetest_map.py` | new (section 3.3). |
| `content/tactical-force-src/maps/tf_eyetest.map` | new, generated; built with `scripts\build-maps.bat tf_eyetest`. |
| `content/tactical-force-src/texgen/tf_dev.json` | add a flat blue `tf_dev_water` recipe. |
| `plans/.../p15z-eye-height-camera/{implementation-plan.md, evidence/}` | this plan and the evidence. |
| `game/primext` | gitlink bump to `tf-base-146`. |

Not touched: FGD, back-weapon, ground-row data, `import-dev-assets.bat` (no new weapon or model), `CLAUDE.md` and the agent wiring, the engine, collision hulls, maps other than the new test map, v_ models.

## 3. Test cases

All tests, commands, cvars and debug drawing are compiled only in the test build (`TF_DEV_TESTS`); the `TFEYE` log lines and the game logic are in both builds. Every branch of `tf_eye` and every failure path of `tf_eye_model::Evaluate` is covered.

### 3.1 Client self-test `tf_eye_selftest` (`client/tf_eye_height_selftest.cpp`)

- `TestEyeConstants`: `Stock()` = {28, 12, 28, 28}; hull tops / bottoms 36 / -36 / 18 / -18; `kApproachPerMsec * 16 == 1`; `kDuckOriginShift == 18`; `StateName` 0..3 and 9 (`"?"`).
- `TestEyeQuantize`: 21.9 -> 22; 21.87 -> 21.75; 21.875 -> 22; -7.9 -> -8; 22.25 -> 22.25; NaN stays NaN.
- `TestEyeHullRule`: (stand, 21.83, computed) -> 21.75 Eye; (stand, 36) -> 36 Eye; (stand, 36.2) -> 28 Hull; (duck, 26.5) -> 12 Hull; (duck, 18) -> 18 Eye; (stand, -36) -> 28 Below; (jump, NaN) -> 28 Missing; (swim, 20, computed false) -> 28 Missing; (duck, -18.5) -> 12 Below.
- `TestEyeFormatParse`: `Format({21.75,12,21.5,23})` = `"21.75,12,21.5,23"` and `Parse` round-trips exactly; `Format( Stock())` = `"28,12,28,28"`; a 4-byte buffer -> 0; `Parse` fails and leaves `*out` untouched for nullptr, `""`, `"abc"`, `"1,2,3"`, `"1,2,3,4,5"`, `"21,12,21,nan"`, `"40,12,28,28"`, `"21,19,28,28"`, `"21,-18,28,28"`; the text has no `\` or `"`.
- `TestEyePickState` (table, every branch): dead, noMove, inDuckBlend -> false; ducking on ground / in air / on a ladder / in water -> duck; ladder -> stand; ladder in water -> stand; noclip in the air -> stand; water on the ground -> swim; water in the air -> swim; air -> jump; ground -> stand. `NonDuckState`: ducking on ground -> stand, in water -> swim, in air -> jump.
- `TestEyeApproach`: (12, 21.75, 16) -> 13; (12, 21.75, 1000) -> 21.75; (21.75, 12, 8) -> 21.25; equal unchanged; msec 0 and -5 unchanged; from 12 in 1-msec steps reaches exactly 21.75 after 156 steps, every intermediate value times 16 an integer.
- `TestEyeDuckBlend`: f 0 -> `h[start]`; f 1 -> `h[duck] - 18`; `Stock()` + stand + f 0.5 -> 11 (the stock formula); water start uses `h[swim]`.
- `TestEyeSurfaceNoFlicker` (AC5): from the swim height, 200 commands of 10 msec with `inWater` toggling every command and `onGround` false: each command moves at most 10/16, and the value stays between `min( swim, jump )` and `max( swim, jump )`.
- `TestEyeModelInstalled` (terror and sas, SKIP when not installed): `Evaluate` true; `Bip01 Head` found; stand computed, Eye, height in [15, 30]; duck verdict Hull, height 12 (AC3); jump and swim computed with finite raw z; labels `ref_aim_ak47` + `idle1`, `crouch_aim_ak47` + `crouch_idle`, `jump`, `treadwater`; a second `Evaluate` is bit-identical. Heights and raw values are printed.
- `TestEyeModelFallbacks` (AC17, a copy of terror.mdl's buffer, SKIP when not installed): head bone renamed -> all Missing `no-head`, key `28,12,28,28`; `jump` renamed -> only jump Missing; `treadwater` and `swim` renamed -> only swim Missing (and with only `treadwater` renamed, swim falls back to `swim`: computed, Q-Y2); every `ref_aim_*` `numblends` = 3 -> stand and jump Missing `blends:3`, duck and swim unchanged; `seqgroup` of `jump` = 1 -> jump Missing; id `XXXX` and a 100-byte buffer -> false, all `bad-header`, no read outside the buffer.
- `TestEyeParity` (AC9 / AC15): in game with a terror or sas local model, client `Evaluate` of that file gives a key equal to `PhysInfo_ValueForKey( "tfeye" )`, and a steady `view_ofs` equals one of the four heights. SKIP when not in game or when `tf_dev_eye_ofs` is set.
- `TestEyeDelta`: the loaded `delta.lst` has `clientdata_t.view_ofs[2]` signed float, 16 bits, multiplier 64; SKIP when unreadable.

### 3.2 Server self-test `tf_test_eye <client#> [team | report]`

Lines `TFEYETEST <single-player|multiplayer>: ok|FAIL <what>`, ending PASS / FAIL.
- No stage: store holds terror, sas (when installed) and `models/player.mdl`; each `ComputeCount` is 1 (AC1); a second `PrecachePlayerModel( terror )` returns the same index with `ComputeCount` still 1; the client's `tfeye` equals the store key for its model index (lookup on set, AC8); standing still, not ducked: `view_ofs.z` equals the stand height; AC18: `ApplyForModelIndex( pl, -1, ... )` -> key `28,12,28,28`, a `TFEYE stock` line, no new compute, then `ApplyToPlayer` restores the key; AC13: `VEC_VIEW.z == 28`, `VEC_DUCK_VIEW.z == 12`, equal to the `tf_eye` stock constants, and every live `CBaseNpcPlayer` has `view_ofs.z` 28 or 12 (`skip` when none); the rules class is reported (SP and MP, D13).
- `team` (MP team modes, `skip` in SP): move the client to the other team with the P15o `jointeam` body and respawn; the model changed (terror <-> sas), the key equals the new model's entry, every `ComputeCount` unchanged (AC8).
- `report`: every store entry (path, index, four heights, verdicts, key) and each client's key and `view_ofs.z`.

### 3.3 Map generator test `scripts/maps/tests/test_gen_eyetest_map.py`

As `test_gen_lighttest_map.py`: generation succeeds and `--check` matches the committed `.map`; one `func_water` with `skin -3`, one `func_ladder`, at least 4 `info_player_start` and 4 `info_player_deathmatch`, deep part at least 128, vent 36 high, every texture name passes `check_texture_name`.

### 3.4 Evidence runs (test build, `TF_EXPECT_KIND=test`, worktree dist, `scripts\run.bat`)

As in design 5.5, saved under `evidence/`:
1. SP `+developer 2 +map tf_eyetest`: `TFEYE model=` lines (player.mdl, terror, sas) and `fallback ... state=duck reason=hull`; `tf_test_eye 1` PASS; `tf_eye_selftest` 0 failed; side screenshots with `tf_dev_eye_marker 1` (green = new eye, red = old height) standing, crouched, mid-jump, falling, wading, treading water, on the ladder; first-person standing and crouched before / after; `tf_dev_eye_log 2` server vs client z and gun offsets equal, steps at most msec/16; the dead view -8.
2. MP listen server `+maxplayers 4 +tf_mode tdm`, second client: terror vs sas screenshots from each other; `tf_test_eye 1`, `2`, `2 team` PASS on `multiplayer`; client 2 `TFEYE client key=... src=physinfo` before its first `TFEYE view`; a bot's `TFEYE set` and marker; client 2 `tf_eye_selftest` with `TestEyeParity` not skipped. Screenshots are compared side by side with the old height before I relay them (judged by the human).
3. Optional fallback (renamed terror.mdl in the worktree dist only).
4. NPC (SP `fy_dust_c11`, a Black Ops): `tf_test_eye 1` reports 28 / 12 (AC13).
5. Real build smoke (`scripts\build-game.bat x64`) SP and MP: `TFEYE model=` / `TFEYE set` lines present; `tf_test_eye`, `tf_eye_selftest`, `tf_dev_eye_*` absent; no `Host_Error`.
6. Every other client self-test suite keeps its count with 0 failed.

## 4. Existing tests touched

None changed. Only `client/tf_npc_selftest.cpp` gets a changed include path (the gait header move). The occlusion self-tests pass their own head heights and are untouched. If I find a test that assumed the live eye at 28, I stop and ask.

## 5. Database, environment variables

- Database impact: none (no database, no diagram).
- New environment variables: none. Test-build console variables only: `tf_dev_eye_ofs`, `tf_dev_eye_marker`, `tf_dev_eye_log`.
- Network: physinfo key `tfeye` and `view_ofs[2]` delta width (same build on both sides).

## 6. Build and verification order

1. Fork branch, then pure modules and their self-test first (build test x64, run `tf_eye_selftest`), then `tf_eye_model`, server store, `playermove`, `delta.lst`.
2. `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` clean; map generator test; evidence runs; the eye offset (D4) is judged on screenshots by the human, and the constant is changed if asked.
3. Fork PR (merge, tag `tf-base-146`), then the hl PR (ready for review). No lint step.

## 7. Risks I will watch

Prediction equality (same physinfo text, exact 1/16 steps, 1/64 delta); the eye offset is a visual judgement; the PVS ducked offset keeps its stock -18; fog volumes count as standing / jumping (no shipped map has them).

## 8. Implementation result (phase 2)

Built to sections 2 to 6 (approval of this plan relayed by the coordinator on 2026-12-04). Differences from the plan:

- **Eye offset tuned on screenshots: `kEyeOffset` = ( 3, 3, 0 ), not ( 9, 3, 0 ).** With ( 9, 3, 0 ) the camera sat at the very top of the head (terror stand 25.75, about 62 above the feet). Five offsets were compared side by side with the green / red markers (`evidence/screens/tuning-*.jpg`): x = 3 puts the camera at the eye slit of the balaclava. Resulting keys (stand, duck, swim, jump): terror `20.25,12,18.5,13.5`, sas `18.25,12,18.5,11.25`, models/player.mdl `31,12,20.5,32.5`. Crouched keeps 12 for terror (computed 21.28) and sas (18.76) by the hull rule, so AC3 holds, sas only by 0.76 (a lower offset would let sas use its eye when crouched). The human judges the offset; changing it is one constant (`tf_eye_model.cpp`), and `tf_dev_eye_ofs "x y z"` + `tf_dev_eye_recompute` tries a value live.
- **Extra test-build tools** (not in the real game): `tf_dev_eye_recompute` (re-evaluates the store with the current `tf_dev_eye_ofs` and hands the new key to the players), `tf_dev_eye_goto x y z [yaw]` (moves the host, for the evidence runs), `tf_dev_eye_ofs "stock"` (stock 28 / 12 for the "before" screenshots). `tf_test_eye <client#> team` only requests the team change (the kill and respawn are asynchronous); the new stage `teamcheck` verifies it after the respawn.
- **Pose maths through the public `CStudioBoneSetup` API:** `CalcAnimation` / `SlerpBones` are private in this fork, so the model code uses `InitPose` + `AccumulatePose` with pose parameters 0.5 / 0.5 (the middle blend of the 9-way aim sequences) and `SetBoneWeights( NULL )`; the gait overlay replaces the gait bones' local pose. Extra reason `bad-anim` when a sequence's animation data would leave the buffer.
- **Test map** needed `env_cubemap` entities (the BSP check requires one) and deep floor / pool brushes so the room and pool seal (`gen_eyetest_map.py`, 12 generator tests).
- No `Backport-of` trailers (new feature). `util.h` `VEC_VIEW` / `VEC_DUCK_VIEW` untouched. Q-Y1 (A) and Q-Y2 (`treadwater`, falling back to `swim`) implemented as answered.

### Follow-up (human decision 2026-12-04, option A): jump height = stand height

Fork branch `tf/p15z-eye-jump-stand` from `tf-base-146` (next tag `tf-base-147`) and hl branch `features/p15z-eye-jump-stand`. `tf_eye_model.cpp`: the jump row of the state table and `kJumpGaitNames` are removed, `state[kJump] = state[kStand]` after the loop. Tests updated (same counts): `tf_eye_selftest` `TestEyeModelInstalled` (jump height, raw z and labels equal the stand ones; swim computed) and `TestEyeModelFallbacks` (a renamed `jump` sequence or a `jump` in sequence group 1 changes nothing, `ref_aim` with 3 blends still makes stand and jump Missing); `tf_test_eye` (no stage) gains one check per store entry: `jump height == stand height` (terror, sas, `models/player.mdl`). Keys now: terror `20.25,12,18.5,20.25`, sas `18.25,12,18.5,18.25`, player.mdl `31,12,20.5,31`. Evidence in `evidence/jump-stand/` (selftests, SP and MP jump shots, real smoke). `description.txt` (product-owner): AC4 should read "given a player who jumps or falls with the standing hull, the STANDING height is used (no change in the view on take-off or landing); given a player ducked in the air, the crouched height", and requirement 1's state list "jumping / falling" now shares the standing height.

### Verification

- Test build `scripts\build-game.bat x64 test` and real build `scripts\build-game.bat x64`: clean. No lint step. `python -m unittest test_gen_eyetest_map test_gen_textures` OK (12 generator tests).
- Client self-tests (test build, SP): `tf_eye_selftest` 71 passed, 0 failed, 0 skipped (also 71 / 0 / 0 on the real second client of the listen server, `TestEyeParity` not skipped). Every other suite keeps its count with 0 failed: view_tilt 22, weapon_anim 83, trigger 688, weapons 950, accuracy 339, player_anim 180, hud 192, crosshair 211, scope 139, occlusion 54, bot 391, mode 165, bomb 288, nav 145, corpse 35, npc 372 (`evidence/log-selftests.txt`). The AWP and FAMAS dev assets are not in this machine's Downloads folder, so they were copied (read only) from the main checkout's dist into the worktree dist; without them 3 asset checks fail, unrelated to this task.
- `tf_test_eye 1` PASS on single-player; `tf_test_eye 1`, `2` PASS on multiplayer (host and a real second client; client 3, a SyPB bot, also reports the right key); `tf_test_eye 1 team` + `teamcheck` and `tf_test_eye 2 team` + `teamcheck` PASS (terror <-> sas, key = the new model's store entry, every model computed once); NPC players keep 28 / 12 (`fy_dust_c11`, a Black Ops and a zombie spawned: `1 NPC player(s) keep view_ofs.z 28 or 12`).
- Server and client heights are equal in every state in the `tf_dev_eye_log 1` logs (`TFEYE view side=server` and `side=client` carry the same z for the same step, steps of at most msec / 16, the duck blend values equal on both sides). The client received `TFEYE client key=... src=physinfo` before its first `TFEYE view` line (AC19).
- Real build smoke SP and MP (host + a real second client + a bot, `evidence/log-real-*.txt`): `TFEYE model=` / `TFEYE set` / `TFEYE client` lines present, `tf_test_eye`, `tf_eye_selftest` and `tf_dev_eye_*` are unknown commands, no `Host_Error`.

### Evidence index (`evidence/`)

`log-*.txt` (filtered logs: `log-sp*.txt` single-player states, `log-mp-host.txt` and `log-mp-client2.txt` the listen server and its real second client, `log-selftests.txt`, `log-npc.txt`, `log-real-*.txt`), `p15z_*.cfg` (the console scripts that drove the runs), `screens/*.jpg` (contact sheets; markers: green = the new eye, red = the old stock height): `tuning-eye-offset-x0-to-x6`, `tuning-closeup-x2-x3-x4`, `sp-firstperson-and-side-stand-crouch` (first person new / old, side stand and crouch), `sp-jump-and-tread`, `sp-first-pass-jump-wade-ladder`, `sp-walk-off-ledge`, `mp-terror-and-sas` (terror stand, crouch, wade; sas stand, crouch, wade, jump).

### Not done / honest notes

- The falling shots (walking off the 128 ledge) were taken in slow motion but only reach the start of the fall; the falling height is the same `jump` state shown in the jump shots and in the logs (`state=air`, z moving toward 13.5).
- First-person "old vs new" shots look at a wall, so the difference is small there; the numbers (28 -> 20.25) are in the logs and the side shots with markers show the difference.
- The v_ model was not re-tuned (AC14): it is drawn at the camera and moves down with it.
- `tf_dev_eye_marker` draws with `TE_LINE` (0.2 s life), so slow-motion shots show several afterimage crosses.
- `description.txt` still carries the old ID "P15y" in its first lines: it belongs to the product-owner (the rename of its ID / title needs their edit); every other planning file of this folder and `goal.md` use P15z.
