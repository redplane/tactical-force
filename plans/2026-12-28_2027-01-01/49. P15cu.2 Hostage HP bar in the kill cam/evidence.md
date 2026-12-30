# P15cu.2 evidence

Test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` in the worktree `.tools`, run.bat 1600x900, no mouse capture, own dist (`D:\big-projects\hl-p15cu2\dist\x64`), `cs_office`, a listen server with the
host as the only human and 8 bots (the host's team is set with `tf_test_hostage hpbar-team`). Stage: `tf_test_killcam hostages <options>` then `kill` (4.5 s later) then `check`; `hurt` = the led hostage takes 25 damage at
1.5 s and 3 s (100 -> 75 -> 50 %). Screenshots every 0.2 s from 1.4 s after the kill; the pictures here are crops of them.

`tf_killcam_selftest`: **347 passed, 0 failed** (335 before, plus `TestNpcBarWire`, `TestNpcBarPerView`, `TestNpcBarSampleAt`).

| AC | Run | Server log | Picture |
|----|-----|-----------|---------|
| AC1 own team | host Special Force, `led hurt` (he leads hostage 1, an enemy bot kills him) | `npc-hp build=1 view=sf hostages=2 samples=104 with-bar=46`; `npc-view viewer=1 view=sf`; client `npc-bars key=9 frames=31`; `check`: `leaderTeam=2 bars sf=46 rebels=0 everyone=46` ok | `evidence/ac1-own-team-bar-two-moments.jpg`: the bar at 100 % and later at 50 % |
| AC2 other team | host Special Force, `ledrebel hurt` (the Rebel bot leads it) | `view=sf ... with-bar=0`, `view=rebels ... with-bar=51`, `view=everyone ... with-bar=51`; no client `npc-bars` line; `check`: `leaderTeam=1 bars sf=0 rebels=51 everyone=51` ok | `evidence/ac2-other-team-no-bar.jpg`: no bar on the hostage in either moment |
| AC3 control changes | host Special Force, `led hurt stop` (his second Use stops it after 2.5 s) | `with-bar=29` of 108 samples; client `npc-bars frames=24`; `check ... bars sf=29` ok | `evidence/ac3-takeover-led-then-stopped.jpg`: bar while led, none after it was stopped |
| AC4 other watchers | host Rebel, `ledrebel hurt` (he leads, an SF bot kills him); host with no team (`hpbar-team none`), `ledrebel hurt` (an SF bot leads) | Rebel: `view=rebels with-bar=48 / sf 0`; team-less: `npc-view viewer=1 view=everyone`, `with-bar=53` (client `npc-bars frames=35`) | `evidence/ac4-rebel-watcher-and-teamless.jpg` |
| AC5 size | every hostage sample is 17 bytes (was 16); `TestNpcBarWire` pins 7 + 3 x 17 | the three streams of one build differ only in the bar byte | |
| AC6 logs | server `npc-hp` per build and view, `npc-view` per watcher, client `npc-bars` per track | see above | |

Regression: `tf_test_killcam hostages` (plain) and `hostages follow die hide` + `kill` + `check`: ok (`sent=2 hidden=6` and `sent=3 hidden=5`, no bar sample without a leader).

Not shown: the **final** kill cam with hostages (as in P15cq.11 the staged hostages are not in the final killer's view, `npcs sent=0`): it plays the same `Build` through the same `Viewer` code (`WatcherView` at the first chunk), covered by the
selftests and the personal runs of every view above. A Rebel and a Special Force watcher of the *same* replay were not shown with two human clients; the three views of one build are logged side by side instead (`with-bar` per view).
