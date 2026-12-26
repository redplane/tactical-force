# P15cm.3b evidence (2026-12-27)

Own worktree and `dist\x64` (engine `bc1b451`, fork branch `tf/p15cm3b-hostage-nav-sources` from `tf-base-396`), scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, listen server (`+maxplayers 12`), 6 bots, a Special Force host in `god` / `notarget` / `noclip` (the host is the chase camera: `tf_dev_hostage_cam`), `mp_roundtime 9`.
Configs, logs and screenshots are in `evidence/` (`run_evidence.sh <cfg> <log> [engine args]`). Every screenshot named below was looked at before it was named. The leader of every stage is a Special Force bot moved by the test (the hostage plans its own way to him).

## 1. Self-tests (`evidence/extract-selftests.txt`, test build)

`tf_hostage_selftest` **204 passed, 0 failed, 0 skipped** (25 new: `TestHostageLinks`, `TestHostageBlocked`, `TestFollowHysteresis`, the changed `TestFollowStep` lines, the `Jump` / `Fall` roles; `TestHostageModelComplete` found `ickyjump_sci` and `fallingloop` in the installed model); `tf_occlusion_selftest` 56; `tf_nav_selftest` 327; `tf_navmesh_selftest` 233 (holds `TestNavSourcePriority`); `tf_mode_selftest` 270;
`tf_npc_selftest` 372; `tf_ghost_selftest` 125; `tf_zombie_selftest` 263; `tf_bomb_selftest` 339; `tf_create_server_selftest` 135: all 0 failed. The only existing test edited is `TestFollowStep` (the no-route line, as the design lists).

## 2. Waypoints, `cs_office` (`extract-stages.txt`, `log-stages.txt`)

`TFNAV source=waypoints map=cs_office pwf=valid`. `nav-source`: 357 nodes, 1309 links; a hostage may take 225 crouch, 3 jump and 108 drop links and refuses 12 crouch-jump, 38 long-jump ones (`refused-by-rule`). Stages, one run, all ok:

- `link-crouch`: link 64 -> 63 (crouch passage between a container and a wall), arrived 2.9 m from the crouched leader after 7.2 s, `ducked=1`.
- `link-drop`: link 255 -> 75 (160 u down, off a container stack), arrived after 4.7 s, `airborne=1`, `TFHOSTAGE link ... style=drop`.
- `link-jump 2`: link 81 -> 82 (32 u up onto a counter, 87 u across; start 8 nodes earlier), arrived after 12.6 s, `airborne=1`.
- `link-refused`: node 24 -> node 19 joined only by a long jump: the hostage waited (`TFHOSTAGE wait ... why=no-route`), moved 0 u in 8 s, never left the ledge.
- `blocked`, `blocked 1`: two bots side by side in an 80 / 83 u doorway on the route: `TFHOSTAGE blocked ... action=slide`, then `action=wait for=1.7s route=979->3314` (the detour is 3.4 times the route, over the 2 times limit); the bots leave after 8 s of blocking and the hostage reaches its leader (4 block events each).

## 3. The mesh, `cs_militia` with its `.pwf` moved to `.tools\pwf-aside` in my own dist (`extract-mesh-stages.txt`, `log-mesh-first.txt`)

First load: `TFNAV source=mesh-generate map=cs_militia pwf=missing cache=missing`, `TFNAV mesh start ... reason=no-cache`; the mesh (934 nodes, 2386 links) was built and saved as `maps\cs_militia.tfnav`. Second load: `TFNAV source=mesh-cache map=cs_militia pwf=missing cache=valid`. On it:
`link-crouch` ok (681 -> 194, ducked, 2.8 s), `link-drop` ok (480 -> 178, 181 u down, 7.4 s), `link-jump`: three candidates failed and `link-jump 5` passed (629 -> 409, `extract-mesh-jump.txt`, 2.6 s): a jump onto a crate whose top the mesh samples 15 u too low leaves the hostage on the crate (the same data stops the zombie NPC), `link-refused` ok (a crouch-jump link: waited, 0 u moved), `link-refused ladder`: no ladder on this map (not run), `blocked`: the hostage got past the pair of bots with no block event (84 u wide, it slid round; 3.5 and 3.8 s).
**Waypoints win again:** the `.pwf` put back with the `.tfnav` still there: `TFNAV source=waypoints map=cs_militia pwf=valid cache=not-read` (`extract-pwf-back.txt`).

## 4. Zombie NPC regression (`extract-zombie.txt`): the moved code, on the test build

`zombie-<style>`: a hunting zombie NPC at the start of a link, the host (god) at the far end. `zombie-crouch` ok (ducked and airborne seen, 1.8 m from the host after 15.9 s), `zombie-jump 1` ok, `zombie-crouchjump` ok, `zombie-drop 1` ok (drop executed, `TFNPC drop` / `landed`); `zombie-drop` candidate 0 executed the drop but stopped on an intermediate ledge after 30 s (a map-data case, no regression visible: the moved code is the old text; a baseline run was not made). No water on the map: the swim branch is moved verbatim and was not run live.

## 5. Screenshots (`evidence/shots/`, 1280 px; the pink line is the navigation path of the last search)

- `office-crouch-13.jpg`, `office-crouch-12.jpg`: the hostage ducked, hunched with an arm up, moving through the gap between a container and a wall; the crouched leader waits at the far end.
- `office-drop-39.jpg`, `office-drop-40.jpg`: the hostage in the air, falling off a container stack (the `fallingloop` sequence); `office-drop-44.jpg` it has landed beside its leader.
- `office-jump-85.jpg`: mid-jump over a reception counter (`ickyjump_sci`); `office-jump-84.jpg` the hostage on the counter. The camera is behind a ceiling beam and the room is dark: the pose is clear, the framing is poor.
- `office-blocked-102.jpg`, `office-blocked-99.jpg`: the hostage (white shirt) behind the two bots in the doorway.
- `mesh-drop-25.jpg`, `mesh-drop-45.jpg`: the hostage tumbling off crates on the mesh map, then beside its leader. No usable crouch picture on the mesh (the camera ended inside the wall; the log line is the evidence there).

**The crouch look (honest verdict):** the hostage model has no crouch walk. While ducked it plays its `crouch_idle` (a hunched pose, one arm raised) and slides along at 49 u/s with no leg movement. On the screenshots it reads as a person ducking under something and is acceptable for a passage of a few metres; it is not a convincing crouch walk, and a long crouched walk would look like gliding. A real crouch-walk sequence would need a new model.

## 6. Real-build smoke (`scripts\build-game.bat x64`, kind game)

See `logcheck-real-mp.txt` and `log-real-mp-engine.txt`: listen server on `cs_office`, 4 bots, no `Host_Error` / `Sys_Error`.

## Deviations

See `implementation-plan.md` (branch name, `m_ability` was never applied, walk / run switching and the 1 m hysteresis, `WideBodyScan`, the debug log line, the 1 s no-route memory, the stage rules).
Not done: the P15cm.6 bot leaders (H44) use `tf_hostage_server::HostageLinkCost()` and `kAbilityHostage` once they exist; a baseline run of the zombie stages on `tf-base-396`; ladder evidence (no map used has a ladder a hostage route needs).
