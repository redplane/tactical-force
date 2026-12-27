# P15cm.6 evidence (2026-12-27)

Own worktree and `dist\x64` (engine `bc1b451`, fork branch `tf/p15cm6-hostage-bots` from `tf-base-398`, merged as `tf-base-399`), scratch `TF_LOADOUT_DIR` (`.tools\loadout`), `TF_NO_MOUSE=1`, `tf_weather off`, test build for the rounds and stages (`TF_EXPECT_KIND=test`), real build for the smoke. Listen server (`+maxplayers 12`), **10 bots, no scripted leader**; the host is on the Rebel side and killed every 12 s (`st_rounds.cfg`: a Special Force host stood in the spawn doorway of the first runs and blocked the bots), so every call, lead and shot below is a bot's own. Both maps use their waypoint file (`TFNAV source=waypoints map=cs_office pwf=valid`, `cs_italy` the same: waypoints win, `TestNavSourcePriority` is in `tf_navmesh_selftest`, 0 failed). `extract-*.txt` are the `TFBOTH`, `TFBOTHTEST`, `TFROUND`, `TFHOSTAGE`, `TFNAV` lines of each run (the full engine logs are 1 to 3 MB and are not committed); `stats-*.txt` is `round_stats.py` over them. Every screenshot named below was looked at.

## 1. Self-tests (`extract-selftests.txt`, `log-selftests.txt`, test build)

`tf_bot_selftest` **1881 passed, 0 failed** (the new `TestGroupHostages`, `TestDecideHostageTask`, `TestHostageLineOfFire`, `TestLeaderWalk`, `TestHostageExperience`), `tf_killmark_selftest` 84 / 0 (`TestNpcKillCounts`), `tf_hostage_selftest` 240 / 0, `tf_nav_selftest` 327 / 0, `tf_navmesh_selftest` 233 / 0 (with `TestNavSourcePriority`), `tf_mode_selftest` 270, `tf_npc_selftest` 372, `tf_ghost_selftest` 125, `tf_zombie_selftest` 263, `tf_bomb_selftest` 339, `tf_create_server_selftest` 135: all 0 failed. No existing test was edited. (`tf_hud_selftest` crashes in `CHudHealth::VidInit` in this worktree's dist, which has no HUD sprites imported: unrelated, it passed in the P15cm.5 dist; skipped.)

## 2. Whole rounds, natural play (`stats-cs_office.txt`, `stats-cs_italy.txt`; `extract-rounds-*.txt`)

10 bots (5 v 5), default round clock 150 s, the final build (commit `a2a8994e`):

| Map | Rounds | Special Force wins by rescue | by elimination | Rebel wins by time-out ("hostages not rescued") | Rebel wins by elimination | Hostages killed | Hostages hurt by a bot |
|---|---|---|---|---|---|---|---|
| `cs_office` | 6 | 0 | 4 | 2 | 0 | 0 | 3 hits (1 bullet, 2 grenade blasts), none lethal |
| `cs_italy` | 6 | 0 | 1 | 5 | 0 | 0 | 0 |

What the bots did (`cs_office`: calls 2 judged + 12 call tasks, 5 leads, 20 guard assignments, 409 `holdfire` and 120 `holdfrag` lines; `cs_italy`: 21 call tasks, 12 leads, 10 lead-backs, 31 `holdfrag`): Special Force bots walk to a hostage group, call (`TFHOSTAGE call ... dist=1.1m via=crosshair result=follow`), lead (`TFBOTH lead slot= zone= by=path path=... abilities=0x4f`), Rebel bots guard (`TFBOTH guard slot= group=`, 4 of 5 Rebels at the 70 % rule, `TFBOT split ... kind=hostages mode=stack|split`). **No natural round was won by a rescue (0 of 12).** The leaders mostly do not get a whole group to the zone in the 150 s: see "Why" below. No hostage was killed by a bot in the final build (an earlier build without the aim margin killed one hostage in some rounds (logs not kept): `holdfire` / `holdfrag` and the margin are the fix).

`abilities=0x4f` is `tf_hostage_rules::kAbilityHostage` (walk, run, crouch, jump, drop; no ladder, no swim): every `TFBOTH lead` line of every run carries it, on waypoints.

## 3. The rescue itself (`stats-cs_office-rescue-near.txt`, `extract-rounds-cs_office-rescue-near.txt`, `-cs_italy-`)

Because natural play never reached a rescue, the stage `tf_test_bot_hostage arm-rescue` puts, 8 s into every round, up to four hostages and one Special Force bot on the floor about 20 m from the nearest rescue zone (a **position only**; the host is a god, unseen Rebel so the round cannot end by elimination, round clock 5 minutes). Everything after that is the bots' own: the call, the collect, the lead on the hostage's links, the walk pace, the wait in the zone, the rescue.

| Map | Rounds | won by rescue | by time-out | by elimination | hostages rescued by bots | by bot |
|---|---|---|---|---|---|---|
| `cs_office` | 4 | **2** (108.7 s, 124.4 s) | 2 (300 s) | 0 | 11 | slot 6 x5, 8 x3, 2 x2, 10 x1 |
| `cs_italy` | 4 | 0 | 0 | 4 (host not counted as alive) | 4 (one bot) | slot 6 x4 |

Lines: `TFBOTHTEST stage=rescue-near ok bot=2 hostages=... route-cost=777`, `TFBOTH call slot= ent= dist= result=follow`, `TFBOTH lead slot=8 zone=0 by=path path=1004 followers=1 abilities=0x4f`, `TFBOTH lead-pace slot= pace=walk|run lag=`, `TFBOTH rescued slot=6 ent=257 alive=3 rescued=1 dead=0`, `TFROUND end winner=sf why=hostages-rescued round=1 t=108.7` (`why=hostages-rescued` is the P15cm.5 text "All hostages have been rescued"). An earlier build of the same stage (the logs of the earlier builds are not kept) won 4 of 4 rounds by rescue on `cs_office` (16 hostages, 5 different bots), and a three-hostage collect deadlocked in a doorway on `cs_italy`, which is why a leader now collects at most two.

## 4. The stages (`extract-stages-cs_office.txt`, `shots/`)

`st_stages.cfg` (host a god, unseen Rebel): `arm-return`, `arm-shots`, `holdfire`.

- **Going back for a coward:** `arm-return` waits for a hostage that follows a bot, makes it a coward and fires a shot at it: `TFBOTHTEST arm-return ent=257 leader=8: a coward now, a shot fired at it`, `... ent=257 fled (cowering=1 state=cowering)` (`TFHOSTAGE unfollow ... why=gunfight`, `flee`), then `TFBOTH task slot=.. task=return ent=257` and `TFBOTHTEST stage=arm-return ent=257 fled and followed a bot again after 52.1 s (leader 8) ok`.
- **A bot that holds fire because a hostage is in the line:** `TFBOTHTEST stage=holdfire hostage=256 sf=8 rebel=5 ... ok` (a Special Force bot, a hostage and a frozen Rebel in one line, the hostage between them), then `TFBOTH holdfire slot=9 hostage=256 target=8` (both sides hold) and the hostage's health unchanged. In every run: `TFBOTH holdfire slot= hostage= target=` lines (409 in the `cs_office` run) and `TFBOTH holdfrag slot= radius=315 hostages=4` (a frag not thrown: 120 times).
- **Guards:** `TFBOTHTEST stage=guard groups=2 rebels=5 guards=4 (rule 4) ... alloc=H0:1,H1:3` (the experience stacked the guards on the group where Special Force had rescued / Rebels had died), guards walk to within 10 m of their group (`arrived-within-10m=1`, then more).
- **`shots/call-bot-calls-hostage.jpg`**: a Special Force bot standing beside a hostage (the man in the white shirt) at the call (`TFBOTH task ... task=call`). (The magenta lines and the yellow cone are the test build's path and aim overlays.)
- **`shots/lead-bot-fights-hostage-beside.jpg`**: a leader firing (muzzle flash) at an enemy while its hostage walks beside it: a fight always comes before the lead; no shot is fired through the hostage.
- **`shots/guard-rebel-near-hostages.jpg`**: a Rebel guard standing in the hostage room (`TFBOTHTEST shot kind=guard`).
- `shots/return-bot-and-fled-hostage.jpg`, `shots/holdfire-bot-and-hostage.jpg`: the same scenes at the moment of the return and of the held shot (less clear: the camera is a noclip host beside the bot).

## 5. The hostage-kill medal is gone (`extract-medal.txt`, `shots/kill-no-medal-*.jpg`)

`st_medal.cfg` (the host, a Rebel, kills hostages with the P15cm.5 stage `hud-kill`): `TFKILLMARK none killer=1 victim=243 why=hostage` for each of the four hostage kills (no `TFKILLMARK player=1 mark=kill_1` line), `TFKILLMARKTEST multiplayer hostage-kill: ok` (the new stage: two hostage kills send no mark and leave the streak at -1).
- `shots/kill-no-medal-1-hostage.jpg` (1600 x 900): ALIVE 3, RESCUED 0, DEAD 1, the kill-feed row "Player [skull] a hostage" top right, **and no red "KILL" medal in the middle** (the P15cm.5 `kill-feed.jpg` showed it in the same situation).
- `shots/kill-no-medal-2-hostages.jpg`: ALIVE 2, DEAD 2, two kill-feed rows, still no medal and no "2 KILL".

## 6. Real-build smoke (`smoke-real-sp.txt`, `log-real-mp-engine.txt`, `logcheck-real-mp.txt`)

`scripts\build-game.bat x64` (kind game): `scripts\smoke-map.bat cs_office 45`: `logcheck: engine log OK (0 warnings)`; a listen server on `cs_office` (`st_smoke.cfg`, 8 bots, the host, about 60 s): `logcheck.py engine ... --quiet`: OK, no `Host_Error`, `Sys_Error` or crash line (the 31 "Could not load sound / model" lines are the AWP and FAMAS dev assets this worktree's dist does not have). `core.worktree` of `game/primext` in the main checkout was not touched (the fork and the engine were cloned standalone inside the worktree).

## Why natural rounds rarely end in a rescue (for the human)

Found and fixed here (each in the plan and the fork commits): five bots chose the nearest hostage at the same instant and crowded one spawn exit (stuck reports closed the exits for the map); the leader stood on the zone edge so its follower was outside the box; two leaders waited on one point; three hostages in one doorway; a stale entity list crashed; a first line of fire killed hostages.

What is **not** fixed (outside this task, the hostage code of P15cm.3b and the waypoint files):
1. **Hostage follow deadlocks.** `TFHOSTAGE wait ... why=no-route` and `TFHOSTAGE blocked ... action=wait for=20.2s`: two hostages (or a hostage and a bot) each wait for the other in a doorway, and a hostage waits at any distance when its route search fails once; the leader then goes back (`TFBOTH lead-back`) and nothing moves.
2. **Cowards flee at every gunfight** (by design, H22), and the hostages are guarded by 70 % of the Rebels, so gunfights are everywhere near the groups.
3. **Waypoint pits:** `TFNAV stuck from=334 to=336 ...` on `cs_office`: a bot that dropped into the pit at node 334 cannot leave (`TFBOT no-progress ... links=334->335`).
4. **Distance:** the zone is 7000 to 9000 path units from the hostages on `cs_office` (`path=8008`), a minute of running with no stop, in a 150 s round.

Possible follow-ups for the human to decide: an H43 tie-break for two waiting hostages, a longer hostage round clock, or the fixes of the pit links; the bots' own side (calls, leads, zone, line of fire, guards) is shown working in sections 3 and 4.

## Deviations

See `implementation-plan.md` (items 1 to 7): the Rebel split runs from `tf_bot_team` at Live, the view fields, the 1.6 m call stand, no new task id, the line of fire inside `FriendInLine`, the fixes found in the evidence runs, and the known limit above.
