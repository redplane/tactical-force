# P14r evidence (2026-12-02)

Test build (`TF_EXPECT_KIND=test`) unless a line says real build. Own worktree and dist (`D:\big-projects\hl-p14r`), never `D:\big-projects\hl\dist\x64`; every game process was started by the run, none of anyone else was touched.
Runs: `scripts\run.bat x64 +map <map> +exec <cfg>` (cfgs in `cfg/`, 1600x900 window). Screenshots are 1600x900 PNGs shrunk to 1000 px JPGs (`shots/`). Maps: `de_dust2_cz` (with its SyPB waypoints),
`tf_breaktest` (P14g), and a dev copy `de_dust2_cz_zmb` of de_dust2_cz with two `npc_zombie` entities patched into its entity lump and its waypoint file renamed (dist only, never committed).

## Index (acceptance criteria of description.txt)

| # | Criterion | Evidence |
|---|---|---|
| 1 | Class tree | `selftests.txt`: `tf_npc_server_selftest` 8 passed (zombie is a `CBaseNpcPlayerZombie`, `CBaseNpcPlayer`, `CNpcBase`, not a `CNpcHuman`; `npc_blackops` still a `CNpcHuman`; `npc_dev_player`), two compile-time `static_assert`s |
| 2 | Animated like a player | `shots/zombie_stands_next_to_player.jpg` (zombie and player standing side by side, both on the floor), `zombie_side_stand.jpg`, `zombie_side_crouch.jpg`, `zombie_runs_at_player.jpg` (run gait), `zombie_strikes_player_1/2.jpg`, `zombie_strike_side.jpg` (the swing plays on the upper body while the legs are in the run gait); logs `TFNPC panim` (gait 1 idle, 3 walk, 4 run, 2 crouch idle, 6 jump; `blend0` aim pitch) |
| 3 | Hand weapon, muzzle flash, none on the zombie | `shots/devplayer_mp7_in_hand.jpg`, `devplayer_*_side_flash.jpg`, `devplayer_*_front_flash.jpg`, `compare_*_npc_vs_player.jpg` (p_ model in hand, class animation set, third-person muzzle flash); `tf_npc_spawn type=zombie mp7` -> `TFNPC spawn refused: a zombie never holds a weapon (mp7)` (`cfg/p14r_weapon.cfg`); `zombie_*` shots show empty hands |
| 4 | Movement | `log-excerpts.txt`: `TFNPC crouch on/off`, `jump`, `drop`, `landed`; a hunter crossing de_dust2_cz (3500 u) to a still player and striking it at t = 30 s (`dbg4`); 93 strikes at the crouch passage and 9 at the jump in `cfg/p14r_nav2.cfg`; no ladder: the row has no ladder bit, the map has `ladder=0`. **Swim: not shown** (de_dust2_cz and fy_dust_c11 have no water, see open issues) |
| 5 | Attacks | `melee-stats.txt`: 379 strikes, primary 15 HP, secondary 65 HP, never more than 45 u (primary) / 30 u (secondary) away, 0.40 s between primaries, 1.20 s between secondaries (one swing at a time: after a secondary the next primary is 0.4 s later), the secondary on 19 % of the strikes within 32 u (a one-in-three roll per decision, taken only when the secondary is ready); pure rules in `TestNpcMelee` |
| 6 | Teams | `TestNpcFaction` (every cell of the table); 375 strikes at the host and none at a zombie in every multi-zombie run; `cfg/p14r_team2.cfg`: Black Ops shoot a zombie (`TFNPC shot ... hit=npc_zombie`, the zombie dies); `cfg/p14r_team4.cfg`: zombie strikes a Black Ops (secondary 100 -> 35, then primaries, killed) |
| 7 | Missions | `log-excerpts.txt` (idle: two `idlelook`, sees the host, charges, strikes; patrol: wanders in its area, chases the host, loses him, wanders again; teleported 2300 u away it walks back to its area; hunt: the other runs); `TestMissionNames` |
| 8 | Obstacle | `log-excerpts.txt` (`tf_breaktest`: `TFNPC break ... result=start dist=57` then `broken`, two zombies) |
| 9 | Health, damage taken, sounds | 100 HP default, `health 150` keyvalue honoured (`TFNPC spawn ... health=150`); the Black Ops damage lines `hit=npc_zombie` go through `CNpcBase::TraceAttack` (player hit-group multipliers); the sounds are precached from `sound/npc/zombie/` (no `Could not load sound npc/zombie` in any log); not listened to |
| 10 | Death on the floor | `death-on-floor-table.txt`; `shots/death_*`, below. Black Ops unchanged: same table, `blackops_death_flat_lying.jpg` |
| 11 | Not a bot | `shots/mp_scoreboard_two_players.jpg` and `log-excerpts.txt`: a listen server (`+maxplayers 4`) with a second client, 3 zombies and 2 Black Ops: `status` and the scoreboard show 2 players, no join / leave line for an NPC, frags 0 / 0, no `Host_Error` |
| 12 | Map entity, FGD, assets | real build and test build on `de_dust2_cz_zmb`: `TFNPC spawn ... health=150 mission=hunt`, `TFNPC model missing idx=142 file=models/npc/zombie/nothere.mdl, using models/npc/zombie/zombie.mdl`; FGD diff (CRLF kept); `scripts\import-dev-assets.bat` 207 of 208 files (the one mismatch is the hand-edited fy_dust_c11, as in P14q) |
| 13 | Test build only | real build (`cfg/p14r_real.cfg`): `Unknown command: tf_npc_spawn`, `tf_npc_info`, `tf_npc_selftest`, `tf_dev_npcplayer`; `TFBUILD kind=game`; the map-placed zombie spawns there |
| 14 | Builds, self-tests, runs | clean x64 test build and real build (the only warnings are the old `BIT` / `GLboolean` ones); all 13 self-test groups pass (`selftests.txt`: `tf_npc_selftest` 310 -> 371, the 61 new checks of five new groups, no old check edited; `tf_npc_server_selftest` 8); single-player runs, one listen server with a second client, a real-build run, no `Host_Error` / `Sys_Error` in any log; Black Ops regression `bo-regression-table.txt` (the p14q_reg.cfg scenario, same shape as P14q) and `death-on-floor-table.txt` (Black Ops part) |

## Screenshots (`shots/`)

- `zombie_stands_next_to_player.jpg`: a zombie (left) beside the player model of the host (third person, from behind): both stand on the floor, the zombie's origin is its hull centre.
- `zombie_side_stand.jpg`, `zombie_side_crouch.jpg`: side view (`tf_npc_camside`), standing and crouched (`tf_dev_npc_crouch 1`; the duck hull, the feet on the floor).
- `zombie_runs_at_player.jpg`: a hunting zombie running at the player. `zombie_strikes_player_1/2.jpg`, `zombie_strike_side.jpg`: the primary / secondary swing on the player (the host is in god mode).
- `devplayer_*`, `compare_*`: `npc_dev_player` holding an MP7 and an AWP, firing; the flash at the p_ model muzzle (follow-up).
- `death_flat_alive_before.jpg`, `death_flat_lying.jpg`: the same zombie before and after the kill, lying flat on the floor. `blackops_death_flat_lying.jpg`: the Black Ops, unchanged.
- `mp_scoreboard_two_players.jpg`: the scoreboard of the listen server: two players, no zombie, no Black Ops.
- `death_ledge_edge_standing.jpg`, `death_ramp_standing.jpg`, `death_stairs_crouched_side_level_a/b.jpg`: bodies on the stairs, at the ledge edge and on the ramp (standing zombie, and the zombie ducked with
  `tf_dev_npc_crouch 1`, the `crouch_die` sequence); a body across steps rests on the highest step under it and cannot touch every step. The flat standing case is `death_flat_lying.jpg`; the mid-jump case is in the table (`midjump`).


## Follow-up (tf-base-93, after review of the first screenshots)

- **Muzzle flash at the p_ model's muzzle.** The 5001 flash of a drawn shooter that holds a weapon (a player or a player-model NPC) was placed at attachment 0 of the PLAYER model, which on `zombie.mdl` is the right hand (bone 14), so it appeared at the hip / hand.
  `HUD_StudioEvent` now takes the weapon's muzzle (attachment 0 of the p_ model, `R_StudioGetWeaponMuzzle`, already used by the tracers) for 5001 / 5011 / 5021 / 5031 and the dynamic light. The AWP was drawn in the NPC's hands before too; the first screenshot only showed it from too far.
  New shots (`cfg/p14r_cam.cfg`, `cfg/p14r_cmp.cfg`): `devplayer_awp_side_flash.jpg`, `devplayer_awp_front_flash.jpg`, `devplayer_mp7_side_flash.jpg`, `devplayer_mp7_front_flash.jpg`, and `compare_awp_npc_vs_player.jpg` / `compare_mp7_npc_vs_player.jpg`
  (NPC from the side, front and behind while firing; bottom right: the real player model of the host holding the same weapon next to the NPC, third person from behind). The single-player third-person camera cannot be moved around the host, so the player
  reference is the rear view only; the host and the NPC use the same p_ model, the same hand bone and the same animation set.
- **Corpse first seen after its death drawn standing: fixed (client).** Cause found with `tf_npc_ground_debug 3`: the corpse's first draw fell inside the 0.2 s fade of the previous gait sequence (gait idle -> none); the bone cache stored that
  blended pose, and a body frozen on its last frame never recomputed it (the cache compares sequence, frame, blending and gait, not the time). `CheckBoneCache` now never keeps a pose that includes a fading blend.
  The 4-of-4 repro (`cfg/p14r_death_flat2.cfg`, case A) now lies flat: `shots/death_flat_first_corpse_lying.jpg`.
- **Scoreboard.** `mp_scoreboard_two_players.jpg` was a wrong file (another shot); recaptured with `+showscores` on the listen server with 3 zombies spawned (`cfg/p14r_mpA.cfg`): full shot and `mp_scoreboard_zoom.jpg` (two players, no NPC).
- **Stairs, crouched, level with the step:** `death_stairs_crouched_side_level_a.jpg`, `_b.jpg` (`cfg/p14r_stairs.cfg`): the body lies on the top of the stair block. The ambiguous low-camera shots (stairs standing, ledge edge crouched, ramp crouched) were removed.
- **Swim:** no map with water in the dev install; not shown, no map was built.

## Observations (honest limits, open issues)

1. **(Fixed in the follow-up, see above.) A corpse first seen after its death could be drawn standing.** In `cfg/p14r_death.cfg` / `p14r_death_flat2.cfg` the very first zombie of a session (killed 110 u from a camera that then teleports to it with `tf_npc_camcorpse`) is drawn
   in the first frame of its death animation (standing) in 4 of 4 runs, while the log says the body is dead and settled (`gap 0.0`) and the renderer's bounds are those of a lying body. Every later corpse, and a corpse watched dying
   (`cfg/p14r_death_flat3.cfg`: camera beside it before the kill), lies flat. Tried: `EF_NOINTERP` at the end of the death animation (no effect, removed). Not found. The test spawner creates the first zombie after the map has loaded, so the engine logs `late precache of models/npc/zombie/zombie.mdl`
   for it (a map-placed zombie is precached with the map); that is the one thing that differs for the first zombie, but the flat3 run (also a late-precached first zombie, watched dying) is fine. Needs a look at the client.
2. **Zombie rest on steps and ramps.** The settle (`restafter`) of a zombie stayed at -14 .. -24 u on stairs, ramps and crouched on a ledge with the single rest move of P14o; the rest move is now repeated until no bone is below the surface
   under it (`restafter` 0 in all nine zombie cases of `death-on-floor-table.txt`). A body across steps rests on the highest surface under it and hangs over the lower steps (`lowbn` 28 to 32 u on the ramp and the crouched stairs).
   The Black Ops keeps the single P14o move; its rows vary from run to run as in P14q (the body falls while it dies: `restaft` -20.8 / -19.4 on the stairs and the ledge edge in this run, 0.0 in the previous one; P14q recorded -18.5 / -16.8 on its old build).
3. **Swim could not be shown.** No map in the dev install has water; the swim style (`FL_SWIM`, 3D velocity, whole-body `swim` / `treadwater`) is written, built and covered by the shared animation code only. Needs a map with water and a waypoint file.
4. **Navigation on de_dust2_cz is poor for every engine-walker** (the Black Ops too): the waypoint links run along wall corners the stock monster walk stops at (`Failed to move`, 92 lines for three Black Ops, 150 for three zombies before the change).
   The zombie's own walk slides along walls, hops onto steps and learns blocked links: 35 `Failed to move` lines, 102 strikes in `cfg/p14r_nav2.cfg`, but in the last two legs (host teleported to a drop bottom and to the far corner) the zombies
   did not reach him within 30 s (they were still searching the old position of the host). A zombie placed 3500 u away reaches a still host in 30 s (`dbg4`, `cfg/p14r_dbg.cfg`).
5. In the real build there is no `TFNPC melee` log line (debug level 0), so the real-build fight is shown only by the test build running the same map entity (`cfg/p14r_mapent.cfg`: the map zombie strikes the host at t = 5 s).
6. Sounds were not listened to (the log shows no load error). The strike sounds are the CS knife files, the voices the Zombie Plague ones.
7. **map keyvalues** `team`, `health`, `max_health`, `model` are entvars keys applied by the engine side before `KeyValue`: P14d's `CNpcBase::KeyValue("team")` and `("max_health")` have therefore never been called for a map entity; `CBaseNpcPlayer::Spawn`
   reads the entvars values. A `team` of 0 cannot be chosen by a map (the entvars default); the Black Ops has the same behaviour, untouched.

## Files

- `cfg/`: every run config (`p14r_selftests`, `side`, `anim3`, `run`, `melee`, `flash`, `weapon`, `jump`, `nav2`, `dbg`, `death`, `death_flat2`, `death_flat3`, `bo_death`, `bo_reg`, `team2`, `team4`, `mission`, `brk`, `save`, `mapent`, `mpA` / `mpB`, `real`, `real2`).
- `selftests.txt`, `melee-stats.txt`, `death-on-floor-table.txt`, `bo-regression-table.txt`, `log-excerpts.txt`.
