# P15ct.9 evidence - hit boxes follow the drawn player pose

Test build (`TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` a scratch folder, `run.bat` 1600x900, no mouse capture), own worktree and dist (`D:\big-projects\hl-p15ct9`), de_dust2, listen server + a second client as the shooter for the gap tables.
PrimeXT PR #452 (branch `tf/p15ct9-hitbox-pose`, merged, tag `tf-base-451`). Raw outputs are in `evidence/` (text files); `scripts/hitbox_gap.py` is the analyser (`python -I`). No engine file was changed.

## What was wrong, and the fix in one paragraph
The engine posed a player's hit boxes with its own bone code: the upper sequence only (no gait layer), the Half-Life 4-way blend, no torso twist, at "now", through a hull cache. `Server_GetBlendingInterface` now installs `tf_hitbox_pose`:
a living player is posed with the client's own rule (`game_shared/tf_drawn_pose`) from the entity states that shooter's client had received (`game_shared/tf_drawn_view`), at the time its client drew him; bots, NPC shots and single-player use the current pose.
Two findings on the way: the stock Half-Life `server.cfg` sets `sv_clienttrace 3.5` (every box 1.75 u fatter; the game now keeps it at 1) and the CS shield box was dropped by count, which hit the `Bomb` back box of `zombie.mdl` (now only a model whose last box is group 8 drops it).

## AC1 - the gap between the boxes the server traced and the boxes the shooter's client drew (`evidence/gap-*.txt`)
Shooter = a second client process (loopback, ping 0 to 18 ms). Gap = distance between the world centres of the 21 hit boxes, per box, 90th percentile (p90) over the paired boxes of each cell; samples = commands (one command = one sample of 21 boxes).
Limits of the description: p90 <= 2 u core (head, chest, stomach, pelvis), <= 4 u limb (arms, legs).

| target, stance | samples | engine pose (before) core p90 / limb p90 | drawn pose (now) core p90 / limb p90 | now: median core |
|---|---|---|---|---|
| bot standing | 604 | 3.47 / 13.08 | 0.10 / 0.10 | 0.00 |
| bot crouched | 119 | 7.88 / 19.17 | 0.10 / 0.10 | 0.00 |
| bot crouch-walking | 117 | 6.53 / 16.54 | 0.95 / 1.29 | 0.22 |
| bot running | 105 | 9.06 / 21.40 | **4.15 / 4.71 (FAIL)** | 1.17 |
| human standing | 643 | 4.70 / 12.39 | 0.10 / 0.10 | 0.00 |
| human crouched | 123 | 6.87 / 22.08 | 0.10 / 0.10 | 0.00 |
| human crouch-walking | 118 | 5.84 / 20.07 | 0.85 / 0.98 | 0.32 |
| human running | 63 | 10.23 / 19.46 | **2.25 (FAIL, limit 2) / 2.48** | 0.57 |

Every other cell passes. Running at 147 u/s is the one family that does not meet 2 u core: **not met**. Across five runs of the same cell the running p90 was 2.2 to 4.2 u (bot) and 2.3 to 3.5 u (human), the median 0.5 to 1.2 u. Cause (measured): the rebuilt client time.
`hitbox_gap.py` prints "clock error": the server's rebuilt client time at the command minus the client's own `cl.time` at the command: mean -3 ms, median -2 ms, p10 -18 ms, p90 +12 ms. The client's clock is free-running (`cl.time += frametime`, servo-locked to the packets only slowly), the engine's ping is clipped below one update interval, so +-10 ms is the floor from the server side; at a run that is 1.5 u, and the rest is jitter of a single sample. The estimator (`tf_hitbox_pose::ShouldRewind`): the packet's commands run back to back, so a command is older than the last of its packet by the rest of the packet; the round trip is the minimum of the recent pings plus the update interval the engine took off (0 when the ping reads 0), never less than one client frame.
Stair samples: 0 dropped in this run (the corridor has none; the script counts and drops them, `stair-dropped`). Table of the whole run: `evidence/gap-drawn-0ms.txt`; the old pose: `evidence/gap-engine-0ms.txt` (`tf_dev_hitbox_pose engine`).

**About 100 ms, not reached.** The engine's `fakelag` cannot be used on the shooting client: it is a privileged variable (a server-sent or aliased command is refused) and set before the connect the client never connects ("couldn't connect"). The fallback is the listen-server host as the shooter with `fakelag 50` (up and down: a round trip of about 100 ms, ping median 91 ms), but the host process runs the server, the other client and the log and draws the targets too rarely: 34 paired samples (`evidence/gap-drawn-100ms.txt`, `gap-engine-100ms.txt`: n < 30 in every cell, bot running core p90 3.3 u over 27 samples, clock error mean -21 ms on the few samples), so **no 100 ms cell has the 30 samples the criterion asks**. An earlier host-shooter run (not kept: its geometry was changed afterwards) gave bot crouch-walking 4.1 / 4.9 u, bot running 4.3 / 5.3 u, human crouch-walking 1.6 / 2.6 u, standing and crouched 0.1 to 0.2 u p90 over 120 to 650 samples: the same picture as at 0 ms with the running and bot crouch-walk cells a little worse.

## AC2 - one pose rule (`evidence/drawncheck.txt`)
`tf_dev_hitbox_drawncheck 1`: `tf_drawn_pose::Build` from the renderer's own inputs against the renderer's bones: largest bone origin difference **0.0000 u** (terror 270 checks, sas 61, zombie 13; running, crouching and standing bots and humans). The `vip` model was never drawn in the runs (the as_oilrig round did not give the VIP to a drawn player): vip is covered by `TestDrawnPoseLive` (`Supported`) and the `TFHITBOX model=vip` / `tf_test_hitbox setup` lines, not by a live check.

## AC3 - headshots and limbs (`evidence/headshots.txt`)
Zero-spread test weapon (`tf_dev_hitbox_nospread 1`, the HK USP with 10 single shots per case), the client's crosshair turned onto the drawn box (`tf_dev_hitbox_aim <group>`, from the predicted eye), target seen from behind on level ground, `TFSHOT hit player hitgroup=` counted:
head, running bot **10/10 group 1**; head, crouched bot **10/10**; head, crouch-walking bot **10/10**; head, running human **10/10**. Legs: group 6 10/10, group 7 9/9. Arm (hand box, target side-on): group 4 10/10, group 5 (the far arm, hidden behind the body from that side) hit the stomach 10/10: the near arm registers group 4/5, a hidden arm is not shot. Group 8 was never reported. The `tf_dev_hitboxes_probe` summaries and the overlay screenshots were not repeated (task 40's overlay is unchanged; the `hook-gap` of `TFHITBOX snap` is 0.00 for running, crouched and standing players in single-player and multiplayer).
Before (task 40 overlay, same models): head box 1 to 9 u, arms 7 to 26 u, legs up to 36 u off.

## AC4 - limbs outside the player box (`evidence/stages-and-selftests.txt`)
`tf_test_hitbox scope`: with the target's hull box shrunk to +-2 u, a line through the drawn box farthest from his origin (reach 17.8 to 24.3 u) misses without the shot scope and hits with it (both stages `ok`); `far`: a player no segment can touch gets the far pose and is never hit (`ok`). Triggers, pick-ups, physics never see the wider box (it exists inside the scope only).

## AC5 - ballistic shield (`evidence/regress-az6_*.txt`, `regress-bshield.txt`)
`tf_test_shield` suite (held and on the back, shots, melee, blast; the original az6 script): multiplayer 38 lines, 0 FAIL; single-player (holder on open floor) 26 ok, 0 FAIL (the first single-player run flagged two "INVALID SETUP" shots whose probe stood inside the wall at the default spawn: a test-setup guard, not a result; the rerun with `tele` has none). `tf_test_botshield` (the P15ba.11 shield regress script): 50 ok, 0 FAIL. The shield box and the body are posed and rewound together (`tf_hitbox_pose::PoseFor`).

## AC6 - single-player and multiplayer
Single-player (`TFHITBOX snap` lines, `evidence/` not kept, run `h9sp`): `setup` ok, `memo` ok, running host: old engine pose gap pelvis 2.4 to 3.0 u, core 3.9 u, worst box 35.7 u; traced pose against drawn `hook-gap=0.00`; crouched host the same; an NPC (`tf_dev_npc_spawn ... awp`) shoots the host with the current pose. Multiplayer: humans' shots use the rewound pose (AC1), bots' shots and the bot aim the current pose (`tf_test_hitbox context`: the rewind context picks the states 20 ms back and 300 ms back: seq / frame differ, `ok`). NPC hit boxes (hostages, human NPCs) are unchanged (pass-through with a memo).

## AC7 - kill cam (`evidence/killcam-personal.jpg`)
The personal kill cam after a kill (`tf_test_pitch killscene` / `killnow`): the killer's view with the victim tagged "YOU" on his drawn body. The kill cam code is unchanged (it records and replays poses, no hit test).

## AC8 - CPU, 32 players (`evidence/cost-cpu_d.txt`, `cost-cpu_e.txt`)
`+maxplayers 32`, 31 bots + the host (god), de_dust2, 190 s, `tf_dev_hitbox_cost 1`, one `TFHITBOX cost` line every 5 s (36 lines each):

| | hook per server frame, mean of the intervals | worst 5-s 99th percentile | max | server frame (ms, 60 fps cap) | builds |
|---|---|---|---|---|---|
| drawn pose | **0.153 ms** (limit 0.5) | **1.56 ms** (limit 2) | 1.91 ms | 16.32 | 29 941 (45 to 50 us each) + memo hits |
| engine pose | 0.056 ms | 2.76 ms | 5.88 ms | 16.29 | 321 |

The server frame time is the same within 0.2 % (the dedicated frame cap is 60 fps; there is no headroom number beyond that).

## AC9 - boxes per model, setup (`evidence/stages-and-selftests.txt`)
`TFHITBOX setup hook=on studiocache=0 clienttrace=1` at every map start; `TFHITBOX model=terror|sas|vip boxes=21 last-group=8 skip-last=1`, `model=zombie boxes=21 last-group=0 skip-last=0`; stage `setup ok`. The zombie's `Bomb` back box is no longer dropped (`skip-last=0`); a live shot at it was not fired (the zombie has no hit group but 0 anyway).

## AC10 / AC11 - tests
- `tf_hitbox_selftest`: **68 passed, 0 failed** (`TestHitboxLagTimes`, `TestDrawnViewFrame`, `TestDrawnViewGait`, `TestDrawnViewBlends`, `TestDrawnViewCrossFade`, `TestDrawnViewRoot`, `TestDrawnViewNow`, `TestHitboxSkipLastBox`, `TestSegmentMeetsCylinder`, `TestHitboxBoxClass`, `TestDrawnPoseLive`).
- All 61 client self-tests were run: every one 0 failed, including `tf_player_anim_selftest` (191 passed, `TestGaitMask`), `tf_nav_selftest` (350, `TestNavSourcePriority`), `tf_bot_selftest` (2132), `tf_weapons_selftest` (1305).
- `tf_test_hitbox setup`, `memo`, `scope`, `context`, `far`: all `ok`.
- Existing stages re-run: `tf_test_shield`, `tf_test_botshield`: 0 FAIL (AC5). `tf_test_armour_hit 1 all` / `hitstokill-all`: single-player 54 pass, multiplayer (bot victim) 54 pass, 0 fail; `tf_test_pitch set` lines: 18, 0 FAIL.
- `tf_test_melee` (SP and MP, the P15as.1 scripts): single-player with the drawn pose 2 FAIL (`holdreport`: the gap between two held slashes 0.398 s against a 0.40 s cycle, 0.336 against 0.35: a frame-timing check), engine pose (baseline, same dist, same script) 0 FAIL; multiplayer 3 FAIL (`holdreport` timing 0.344 against 0.35, `deathdrop`, `deathdropreport`) with the drawn pose and the same 3 FAIL with the engine pose: they are not caused by this task (the timing check fluctuates by 1 to 14 ms between runs, the death-drop stage does not fire in this environment). `evidence/regress-melee_*.txt`, `regress-me_*.txt`.
- **Bot aim (the one allowed change).** `tf_test_botaim ray` before (stock engine pose, old table): easy 32.0 / 44.1 standing, 30.2 / 45.2 crouched, expert 63.9 / 67.9 and 64.1 / 67.3, all `ok`. With the drawn pose and the old table: easy 27.8 / 38.2 and 32.3 / 50.7, expert 59.0 / 62.9 and 71.7 / 75.1: FAIL (outside +-5). `ModelAccuracy` re-measured exactly as P15bb.3 (6000 rays per model accuracy, now with the new test-build stage `tf_test_botaim ident 1` so the axis is the rectangle model accuracy itself): standing knots 40/50/60/70/80/85/88/90 -> 43.2 / 51.3 / 58.9 / 69.4 / 83.7 / 90.7 / 92.4 / 93.6 (was 36.1 / 46.9 / 54.6 / 63.4 / 75.4 / 84.0 / 92.9 / 97.2); crouched 40/50/60/70/80/85/88/90 -> 33.8 / 42.8 / 54.0 / 61.4 / 69.5 / 75.0 / 81.5 / 90.0 (was 36.3 / 50.3 / 60.2 / 67.0 / 75.4 / 79.9 / -- / 84.8). The expected hit shares of the test are unchanged. After: easy 32.0 / 43.9 standing, 30.0 / 44.5 crouched, expert 64.2 / 68.3 and 64.2 / 68.4: all `ok` (`evidence/botaim-*.txt`; the test's `place` occasionally puts the target behind a wall, `centre hit=0`: those runs were repeated). The `ghost` stage ratio 0.68 to 0.76 is inside its band.

## AC12 / AC13 - builds and documents
- Clean x64 test build and clean x64 real build (`scripts\build-game.bat x64`); no file under `engine/` changed (`git diff --stat engine` empty). One real-build-only error was found and fixed on the way (`tf_hitbox_pose.h` was included inside `#ifdef TF_DEV_TESTS` in `server/client.cpp`).
- Real-build smoke: `scripts\smoke-map.bat de_dust2 50` -> `logcheck: engine log OK (0 warnings)`; a listen server (`+maxplayers 4`, two bots) and a second client connecting to it ran for 2.5 minutes, both quiet `engine.log`s pass `logcheck engine --quiet` (no Host_Error, no Sys_Error, no crash line).
- `TACTICAL_FORCE.md` has the section "Hit boxes follow the drawn pose (P15ct.9)" (overlay and CS shield paragraphs updated); `CLAUDE.md` and the three agent wiring blocks have the "Hit boxes = the drawn pose (P15ct.9)" bullet.
- No network message, delta field or `tf_version.h` change; the debug cvars, commands and log lines exist only in the test build (the real build keeps the hook, the memo, the shot scope, `sv_clienttrace` 1 and `r_studiocache` 0).

## Reported, not changed
- `zombie.mdl` has every hit group 0: no head box, zombies take no headshot multiplier.
- NPC hit boxes keep the engine pose (the same kind of gait gap exists for an NPC: a possible follow-up).
- `sv_clienttrace` is forced to 1 in multiplayer; the stock `valve/server.cfg` sets 3.5. A server that wants fatter boxes cannot have them (the hook poses the boxes as drawn).
