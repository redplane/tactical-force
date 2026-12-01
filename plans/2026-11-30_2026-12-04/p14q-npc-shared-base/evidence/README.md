# P14q evidence (2026-12-02)

Test build (`TF_EXPECT_KIND=test`) unless a line says real build. Own worktree and dist (`D:\big-projects\hl-p14q`), never the user's `dist\x64`; every game process was started
by the run and only that one was ever stopped (one crashed `xash3d.exe` of my own, see "Observations"). Runs: `scripts\run.bat x64 [+set ...] +map <map> +exec <cfg>` (cfgs in `cfg/`, 1600x900 window).
Builds compared: **before** = fork `tf-base-90`, **after commit 1** = pure moves (`797b18b2`), **after commit 2** = Idle (final fork head). Screenshots are 1600x900 PNGs shrunk to 1000 px JPGs (`shots/`).

| Design item / acceptance criterion | Evidence |
|---|---|
| Regression: the Black Ops behaves as before (7.2.1, AC2) | `regression-table.txt` (the same scenario on all three builds: default spawner mission 3, `hunt`, `patrol`, `defend`, all three, guard (mission 0), killall, break trial; counts of schedules, mission goals, hunt picks, shots, stuck, return, corpse armed / settled / removed, death, mean walk and run speed); `obstacle-breaking-before-after.txt` (P14g map `tf_breaktest`: decision trial of 40 gives 11 / 14 / 14 breaks = 27.5 % / 35 % / 35 %, inside the 15 to 45 % band of the P14g design; a whole run with `tf_npc_break_chance 100`: roll, start, `result=broken` on all three builds); `death-on-floor-table.txt` (corpse settle numbers); weapon drop: `TFNPC death ... box=` in the reg logs (4 per run). The random choices are seeded from the clock, so the runs differ in numbers (for example `return` 45 / 67 / 28, `stuck` 4 / 12 / 12) but not in shape: every schedule, goal, hunt pick, shot, break decision and corpse event the old build produces, the new one produces. Mean walk speed 110 to 126 and mean run speed 275 to 278 u/s on all three builds |
| Self-tests pass, old groups unchanged (7.2.2, AC8) | `selftests-before-after.txt`: 12 groups, 0 failed everywhere; `tf_npc_selftest` 284 -> 310 (the 26 checks of `TestIdleMission`); no existing check edited |
| Death on the floor, project rule (7.2.3, AC3) | `shots/death_*.jpg` (below), `death-on-floor-table.txt`: standing (MP7) and crouched (AWP sniper killed while kneeling, `sched=TfEngage` in the `tf_npc_info` line before the kill), flat ground, stairs, ledge edge, ramp, before and after: every case ends with `gap=0.0` (the box rests on the floor) and `restafter` within 0.2 of 0.0 (the lowest bone touches the step / ramp / floor); the exceptions are two ledge-edge runs of the old build and one of the new (see Observations) |
| Idle looks around every 3 to 6 s (7.2.4, AC5) | `idle-log-excerpts.txt` phase A: 14 `TFNPC idlelook` lines in 60 s, hold time 3.0 to 5.4 s, successive turns 47 to 173 degrees |
| Idle: sees a player, fights, searches, walks back, idles (AC5) | `idle-log-excerpts.txt` phase B: `idle` -> `chase` -> `engage` (shots) -> host hidden -> `search` -> `idle_return` (`TFNPC return dist=1179`) -> `idle`, back within 6 u of the spot; phase C: moved 1280 u away -> `idle_return` -> `idle` |
| Idle \| Defend stays in the area (AC6) | `idle-log-excerpts.txt` (`p14q_idle2`): `mission=defend\|idle idlegoal=idle`, the chase goal is clamped (`TFNPC leash ... goal clamped to node`), the NPC engages from inside the area and walks back |
| Off the waypoints; cannot path back; no path to the enemy (edge cases) | `idle-log-excerpts.txt` (`p14q_idle3` on `fy_dust_c11`, which has no waypoints: `TFNAV load result=missing`): the Idle NPC idles, chases / engages and fights with no error; `TFNPC chase idx=48 no path: facing it for 3 s` then it engages from its spot; moved 400 u behind a wall: `TFNPC idle idx=48 return failed: idling here dist=400` once; moved to (3000, 3000, 3000): the same line once (`dist=4847`) |
| Save and restore, SP (AC4) | `idle-log-excerpts.txt` (`p14q_idlesave`): `mission=idle idlegoal=idle sched=TfIdle` after `load`, anchor kept; `old-save-load.txt`: a save made with the `tf-base-90` build loads in the new build, NPCs keep `mission=hunt\|patrol`, `ability=walk\|run`, and hunt and walk |
| Listen server with a second client (AC8) | `idle-log-excerpts.txt` (test build and real build): `client connected`, `players : 2 active (4 max)`, two Idle NPCs and four hunting Black Ops, no `Host_Error` / `Sys_Error` in any log |
| Real build (7.2.7, AC7, AC8) | clean `scripts\build-game.bat x64` (`TFBUILD kind=game`); `idle-log-excerpts.txt`: `"tf_npc_test_mission" is "32"`, `Unknown command: tf_npc_info`, `tf_npc_mission`, `tf_npc_selftest`; 80 s with the setting 32: 0 `TFSHOT` lines (idle NPCs stay passive), with 3: 12 `TFSHOT` lines, 3 hits on the player; real-build listen server with a second client: 2 active, no error |

## Screenshots (`shots/`, after commit 2; camera `tf_npc_camcorpse`, `r_fullbright 1`, no HUD)

- `death_flat_standing.jpg`, `death_flat_crouched_sniper.jpg`: body flat on the floor, the dropped weapon beside it.
- `death_ramp_standing.jpg`, `death_ramp_crouched_sniper.jpg`: body lying on the ramp floor.
- `death_stairs_standing.jpg`: body across the stairs of the stairwell; `death_ledge_edge_standing.jpg`: body at the top edge of the stairs, the head over the lower step;
  `death_ledge_edge_crouched_sniper.jpg`: the kneeling sniper killed on the same edge, lying across the steps.
  A body across steps cannot touch every step (P14o limit): it rests on the step under its lowest-clearance bone (`restafter 0.0`), a part of it hangs over the lower step.

## Observations (honest limits)

- **No picture of the stairs / crouched body.** In the stairwell the camera has to be inside a wall (noclip); with the sniper killed on the stairs the body was not drawn in four camera angles
  while the dropped AWP was (log: `TFNPC corpse settled ... gap=0.0`). The same happened in the `tf-base-90` runs (it depends on the camera, not on this task), so the stairs-crouched case is proven by the numbers only.
  The ledge-edge numbers vary run to run in the same build (`lowbone` 0.5 to 19.5, `restafter` 0.0, once -16.8 / -18.5 in an edge run of the old and the new build) because the body falls while it dies; `gap` is always 0.0.
- One `xash3d.exe` of my own crashed (`Sys_Crash`) while running all twelve self-test groups on `de_dust2_cz` with the `tf-base-90` build (after `tf_occlusion_selftest`, inside the player-animation group). The same twelve groups run fine on `fy_dust_c11`
  (all three builds, `selftests-before-after.txt`); not caused by this task (the old build crashed), not investigated.
- The Idle return after a fight: the first Idle test run showed `SCHED_TF_RETURN` would not be interrupted by a new enemy; the design's walk back therefore uses `SCHED_TF_IDLE_RETURN` (a new enemy or a heard shot interrupts it). See the plan, deviations.
- A new test-build log line `TFNPC chase idx= no path: facing it for 3 s` was added to make the unreachable-enemy case visible; `TFNPC idle idx= return failed: idling here dist=` is in both builds.
