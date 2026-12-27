# P15cm.5 evidence (2026-12-27)

Own worktree and `dist\x64` (engine `bc1b451`, fork branch `tf/p15cm5-hostage-hud` from `tf-base-397`, merged as `tf-base-398`), scratch `TF_LOADOUT_DIR` (`.tools\loadout`, `.tools\loadout-<instance>`), `TF_NO_MOUSE=1`, `cs_office` (waypoints win), listen server (`+maxplayers 12`), bots, the host a human Rebel (`jointeam 2`), in `god`; `mp_freezetime 1`, `tf_weather off`.
Configs, logs and screenshots are in `evidence/` (`run_evidence.sh <cfg> <log> [engine args]` for the server, `run_client.sh <instance> <port> [engine args]` for a second game instance). Every screenshot named below was looked at.

## 1. Self-tests (`evidence/extract-selftests.txt`, `extract-selftests-new.txt`, `log-selftests.txt`, test build)

`tf_hostage_selftest` **240 passed, 0 failed, 0 skipped** (36 new `P15cm.5` checks: `TestHostageMsg`, `TestHostageEndText`, `TestShowsHostageCounts`, `TestHostageLayout`); `tf_occlusion_selftest` 56, `tf_nav_selftest` 327, `tf_navmesh_selftest` 233, `tf_mode_selftest` 270, `tf_npc_selftest` 372, `tf_ghost_selftest` 125, `tf_zombie_selftest` 263, `tf_bomb_selftest` 339, `tf_hud_selftest` 239, `tf_create_server_selftest` 135: all 0 failed. No existing test was edited.

## 2. The counts, the kill feed and each end text (`log-shots-hud.txt`, `log-shots-timeout.txt`, `extract-stages.txt`; `evidence/shots/`, 1280 px)

Every `tf_test_hostage hud-*` line compares the live counts with the last `TFHostage` send (`TFHOSTAGE sent counts alive= rescued= dead= to=<0 = everybody>`):
`hud-kill: ok alive 4->3 dead 0->1; sent alive=3 rescued=0 dead=1 killer=1`, `hud-rescue: ok alive=2 rescued=1 dead=1; last sent alive=2 rescued=1 dead=1 killer=1`.

- `shots/counts-1-start.jpg`: round start, **ALIVE 4, RESCUED 0, DEAD 0** (three frames centred above the 02:06 clock; RESCUED in the Special Force blue, DEAD in grey).
- `shots/kill-feed.jpg`: one hostage killed by the host: **ALIVE 3, RESCUED 0, DEAD 1** and the kill-feed row top right "Player [skull] a hostage"; `shots/kill-feed-zoom.jpg` is the row enlarged (four rows, the Rebel killer's name in Rebel red, the skull icon, "a hostage"). (The red "Kill Knife" medal in the middle is the existing P15ca.6 kill mark, see "For the human".)
- `shots/counts-2-rescued.jpg`: a Special Force bot led one hostage into the zone: **ALIVE 2, RESCUED 1, DEAD 1**; a second kill-feed row "Xray [icon] Mike" is the bots' own kill in the same second.
- `shots/end-rescued.jpg`: "**All hostages have been rescued**" with MISSION FAILED (the host is a Rebel; Special Force won); counts 0 / 3 / 1.
- `shots/end-last-killed-by-rebel.jpg`: "**Player killed the last hostage**" (the host, a Rebel, killed all four: four feed rows) with MISSION FAILED, counts 0 / 0 / 4.
- `shots/end-last-killed-by-sf.jpg`: "**Bravo killed the last hostage**" (a Special Force bot; the Rebels win: MISSION SUCCESS), counts 0 / 0 / 4, the feed shows Bravo four times.
- `shots/end-all-dead.jpg`: the world killed every hostage: "**Every hostage is dead**" (it replaces the base class's "Round draw"), counts 0 / 0 / 4.
- `shots/end-time-out.jpg`: the clock ran out: "**The hostages have not been rescued**" with MISSION SUCCESS (Rebels), counts 4 / 0 / 0 (a first run took its shot 5 s after the end and the text had faded; this shot is from the second run).
- Log lines: `TFHOSTAGE end-text why=hostages-rescued | last-hostage-killed | hostages-dead | hostages-not-rescued` before each `TFROUND end ...`; the four `lastkill-*` / `rescue` / `timeout` stages report `ok` with the expected winner and why.

## 3. A late joiner (`log-join-new-server.txt`, `log-join-new-client.txt`, `shots/latejoin-d.jpg`, `latejoin-f.jpg`)

Server first wave (kill, rescue: 2 / 1 / 1); a second game instance (new build, `TF_INSTANCE=new`) joins afterwards: server `TFHOSTAGE sent counts alive=2 rescued=1 dead=1 to=5` (the late joiner only), client its first line `TFHOSTAGE client counts alive=2 rescued=1 dead=1`, so he has the counts at once. The next round: `client counts alive=4 rescued=0 dead=0`, then `3/0/1` with `client killed killer=1` and `2/1/1` (the same numbers as the server's sends). `latejoin-d.jpg` is the joiner at the next round's start: **ALIVE 4, RESCUED 0, DEAD 0** under "Round draw" (the stage called the round off); `latejoin-f.jpg` the joiner with **ALIVE 2, RESCUED 1, DEAD 1** after the second wave, the clock 02:13.

## 4. An older client joins a hostage server (`log-join-old-server.txt`, `log-join-old-client.txt`, `shots/oldclient-f.jpg`)

The client is the `client_amd64.dll` built from `tf-base-397` (before this change, saved before the first rebuild; its own `tactical-force\bin` with every other file linked from the new dist, so server and menu are the new ones), joining the new listen server. Result: **it does not drop**. Its log: `Error: CL_ParseUserMessage: No pfn TFHostage 81` once (developer line; the engine reads the message by its size and drops it, `engine/client/parse/cl_parse.c`; the same line appears for the old `ServerName` message), no `TFHOSTAGE client` line, no `Host_Error`. The server's `status` before and after the second wave (kill, rescue, new round, `TFHostage` sent each time) lists `"Player (1)"` still connected (ping 16 / 14, 01:08 / 01:23); the old client's screenshot `oldclient-f.jpg` shows the normal HUD (score frames, clock, hostages in the room) and no hostage counts, as intended. `tf_version.h` is unchanged.

## 5. Real-build smoke (`scripts\build-game.bat x64`, kind game)

`scripts\smoke-map.bat cs_office 45` (single-player): `logcheck: engine log OK (0 warnings)` (`smoke-real-sp.txt`); a listen server on `cs_office` (`+maxplayers 8`, 4 bots, the host, about 35 s; `log-real-mp-engine.txt`, `run-real-mp.out`): `logcheck --quiet` OK (`logcheck-real-mp.txt`), no `Host_Error` / `Sys_Error` / crash line, no `TFHOSTAGE` line (the real game is quiet; the code is in both builds, the stages only in the test build).
`core.worktree` of `game/primext` in the main checkout is still `../../../../game/primext` (checked after the runs).

## Deviations

See `implementation-plan.md`: the counts are above the bottom clock (the clock is at the bottom centre since P15y), text labels, three stage names instead of one.

## For the human

- **A hostage kill shows the kill medal.** `tf_kill_mark_server::OnNpcKilled` (P15ca.6) counts any non-ally monster killed by a player: a Rebel who kills a hostage gets the red "KILL" / "4 KILL" streak medal in the middle of the screen (visible in `kill-feed.jpg`, `end-last-killed-by-rebel.jpg`). The design does not mention it; it is not changed here. Excluding `hostage_entity` is a one-line change if you want it.
