# P15cm.3 evidence (2026-12-26)

Own worktree and `dist\x64` (engine `bc1b451`, fork branch `tf/p15cm3-hostage-call-follow` from `tf-base-394`), scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, `cs_office` (waypoints win: it has a `.pwf`), listen server, 6 bots, a Special Force host in
`god` / `notarget` / `noclip`. Configs, logs and screenshots are in `evidence/` (`run_evidence.sh <cfg> <log> [engine args] +map cs_office`; the screenshot runs add `+tf_weather off` so the weather plan does not darken the pictures).
Every screenshot below was looked at before it was named; the state lines of the logs back up what each one shows.

## 1. Self-tests (`evidence/extract-selftests.txt`, test build)

`tf_hostage_selftest` 141 passed, 0 failed, 0 skipped (52 new: `TestDecideCall`, `TestObeyChance`, `TestGunfightLog`, `TestReactToFight`, `TestPickCover`, `TestFollowStep`); `tf_occlusion_selftest` 56 (2 new: `CullClass::Npc`);
`tf_nav_selftest` 327; `tf_navmesh_selftest` 233 (it holds `TestNavSourcePriority`: `PASS NavSource: all 60 combinations`, waypoints win); `tf_mode_selftest` 270; `tf_npc_selftest` 372; `tf_ghost_selftest` 125; `tf_zombie_selftest` 263;
`tf_bomb_selftest` 339; `tf_create_server_selftest` 135: all 0 failed. No existing test was edited.

## 2. Live stages on cs_office (`evidence/extract-stages.txt`, from `log-stages.txt`; one run, 13 stages, all ok)

```
call-coward  ok crosshair=1 | 10 m roll 0.99: yield following=0 | 10 m roll 0.00: yield following=0 | 1.7 m roll 0.99: follow following=1
call-neutral ok crosshair=1 | 10 m roll 0.99: roll-failed following=0 | 10 m roll 0.00: follow following=1 | 1.7 m roll 0.99: follow following=1
call-brave   ok crosshair=1 | 10 m roll 0.99: roll-failed following=0 | 10 m roll 0.00: follow following=1 | 1.7 m roll 0.99: follow following=1
stop         ok followed=1, second Use: stop, then following=0 state=yielding move=stand
takeover     ok first leader=1, second member (1.7 m): follow, leader now 4 (the second member is 4)
rebel-use    ok a Rebel's Use: scared, state=scared following=0
lock         ok t=0 roll 0.99: roll-failed (lock 5.0 s); t=4.0 roll 0.00: locked following=0; t=5.1 roll 0.00: follow following=1
gunfight-coward ok after 1 s: state=cowering cowering=1; at cover: state=cowering hasCover=1 moved=337 u hidden=1; Use at 1.7 m: follow, then following=1 cowering=0
gunfight-neutral ok following=1, a gunfight 8 m away: state=paused paused=1 move=stand; a call during it: gunfight; 5 s later: state=following paused=0
leader-dead  ok followed=1, the leader died: following=0 move=stand ... moved=0 u in 0.6 s
doorway      ok followed=1, the leader walked into it: it moved 26 u, 26 u of it to the side (a 32 u step-aside)
real-shot    ok 3 real bullets 8 m away: 6 marks logged (3 shots + their impacts), the coward: state=cowering cowering=1 hasCover=1
cull         ok behind a wall (host at (1423 460 -123), 6.1 m): following hostage decision=culled; in the open (6 m): sent; a hostage that follows nobody: class 0, never decided = always sent
```
The `TFHOSTAGE call ...` lines carry the roll, the chance, the distance and the result (`log-shots-call.txt`: brave refused `roll=0.99 chance=80 result=roll-failed`, then `locked=1 result=locked`, then `result=follow`; coward at 10 m `chance=0 result=yield`,
at 1.8 m `result=follow`). The gunfight stage logs `TFHOSTAGE flee ... candidates=`, `cover ... path=`, `cowering ... after=`; `real-shot` proves the hooks of the shared bullet loop (`tf_bullets`): the marks come from `TF_FireBullets`, not from the test.
The 2 m rule uses the eye to the body centre, so the stages place the member at 1.7 m on the floor (about 1.8 m measured).

## 3. A rescue that ends the round (`evidence/extract-lead.txt`, from `log-shots-lead.txt`)

A Special Force member calls the first hostage at 1.7 m (`TFHOSTAGE follow ent=243 leader=2`) and walks to the rescue zone along the route the hostage's own search finds (29 waypoints, 5656 u; the harness moves the leader at 147.5 u/s node by node, see the deviations).
The hostage follows at the same speed 17 to 77 m behind, through rooms, corridors, doorways and the courtyard, then: `TFHOSTAGE near-zone`, `TFHOSTAGE rescue ent=243 leader=2 trait=brave frag=1`, `TFHOSTAGETEST lead: ok rescued=1 after 54.9 s, the leader's frags 0 -> 1`.
The other three hostages are then sent to the zone by the stage (their own routes would take as long), each rescue gives the leader +1 frag, and the round ends in the same frame as the last one:
`TFHOSTAGE end why=hostages-rescued winner=sf hostages=4 alive=0 rescued=4`, `TFROUND end winner=sf why=hostages-rescued round=1 score=0-1`, `TFHOSTAGETEST lead-round: ok winner=sf why=hostages-rescued`.
The next round starts with every hostage back (`TFROUND start round=2`).

## 4. Screenshots (`evidence/shots/`, JPEG 1280 px; the host is an invisible chase camera: `tf_dev_hostage_cam`). The pink line is the navigation path the test build draws for the last search.

The best five:
- `shots/lead-08.jpg`: the following hostage runs through the EXIT doorway of a corridor (a Rebel bot stands beside the route; the path line enters the door). Round clock 01:23.
- `shots/lead-06.jpg`: the same hostage running down a long corridor toward the next doorway, upright, on the path line. 01:33.
- `shots/lead-11.jpg`: the courtyard outside, the hostage running along the path to the garage where the rescue zone is. 01:09, a few seconds before `TFHOSTAGE rescue`.
- `shots/call-00.jpg`: a brave hostage whose call just failed (`roll=0.99 chance=80 result=roll-failed`): it stays in the yielding state with its arm raised (the wave) and says a `hunuse` line (`say voice=hunuse file=hostage/hunuse/dontleaveme.wav`); the state lines of `log-shots-call.txt` give `idle->yielding` before and `yielding->idle` after it.
- `shots/call-03.jpg`: the same hostage 5 s later, after the lock ran out (`locked=0 result=follow`): walking behind its leader, state `idle->following`.

More: `lead-00..11` (the whole route, 4 to 5 s apart, round clock 02:01 down to 01:09), `call-00..07` (`call-00..02` the refused brave, `call-03..05` the same hostage following after the lock, `call-06`, `call-07` the coward at 10 m with its arm up: `result=yield`, state `yielding`, it does not follow; its follow at 1.8 m is in the log), `flee-00..07` (`gunfight-coward`): `flee-00` a hostage sitting in the cowering pose (`cowering_in_corner`) after its run to cover, `flee-01` one hostage crouched at the cover while the second runs to it, `flee-05` both crouched at the cover spot (`TFHOSTAGE cover ... node=92`, `cowering ... after=0.7s`).
Not every frame shows the pose its name suggests (the shots run on a timer): the state lines of the logs are the exact states.

## 5. Real-build smoke (`scripts\build-game.bat x64`, kind game)

`scripts\smoke-map.bat cs_office 45` (single-player): `logcheck: engine log OK (0 warnings)` (`smoke-real-sp.txt`); a listen server on `cs_office` (`+maxplayers 8`, 4 bots, a Special Force host, about 35 s;
`log-real-mp-engine.txt`, `run-real-mp.out`): `python scripts\maps\logcheck.py --map cs_office --quiet engine ...` OK (`logcheck-real-mp.txt`), no `Host_Error` / `Sys_Error` / crash line. The real game is quiet, so its log holds no `TFHOSTAGE` lines; the behaviour is shown by the test build above.

## Deviations

See `implementation-plan.md` (the `PathLinkCost` hook, the C4 blast file, the `FollowStep` argument, the replan rate and the goal filter found by the evidence run, the cover arrival distance, the test helpers).
The architecture also asked for the evidence on `cs_italy`; the human narrowed it to `cs_office` in P15cm.2 and this task was given `cs_office` only, so `cs_italy` was not run.
