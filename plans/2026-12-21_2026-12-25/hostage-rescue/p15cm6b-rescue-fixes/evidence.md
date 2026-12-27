# P15cm.6b evidence (2026-12-27)

Own worktree, fork and engine cloned inside it, own `dist\x64` copies (`.tools\fix`, `fix4`, `fix5` hold the test build of each column), scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, `tf_weather off`. Natural play: a listen server, 10 bots (5 v 5), no staging, the host a Rebel killed every 12 s (`st_rounds.cfg`), `mp_roundtime` 2.5 / 3 / 5 as a **test setting only** (the product default 150 s is untouched). Both maps use their waypoint file. Counted rounds = rounds that started with at least 10 players (the warm-up round and the first round of a restarted match are dropped). Run scripts: `evidence/run_rounds_new.sh`, tables `evidence/tables.py` -> `evidence/tables.md`, per-run extracts `evidence/extracts/<column>-<map>-<time>.txt`.

Columns: **before** = `tf-base-399`; **fix, cap 2** = tie-break + no-route hop / lead-back + pit rule + Rebel fire (the first fix build, `kMaxLeadFollowers` 2); **fix, cap 4** = the same with `kMaxLeadFollowers` 4 (decided by the main session under the human's final-result pre-approval); **cap 4 + stuck fix** = cap 4 and the leader's own stuck-link avoid (`HandleStuck`, see below), the shipped build. The cap-2 build predates three later small fixes (the hop starts one step higher and stops short of the leader, the boxed-in blocker asks its neighbour, the stuck fix); the cap-4 build has the first two.

## 1. Round statistics (natural play)

| Map | Round time | Build | Valid rounds | **Rescue wins** | Elimination | Time-out (Rebel) | Hostages rescued by bots | Hostages killed (by Rebel) | yields / hops / pits | blocked waits |
|---|---|---|---|---|---|---|---|---|---|---|
| cs_office | 150 s | before | 8 | **0** | 4 | 4 | 1 | 0 (0) | 0 / 0 / 0 | 4 |
| cs_office | 150 s | fix, cap 2 | 9 | **0** | 3 | 3 | 0 | 2 (2) | 0 / 0 / 0 | 0 |
| cs_office | 150 s | fix, cap 4 | 9 | **0** | 5 | 4 | 2 | 1 (0) | 0 / 0 / 1 | 0 |
| cs_office | 150 s | cap 4 + stuck fix | 9 | **0** | 6 | 3 | 0 | 1 (0) | 20 / 0 / 1 | 64 |
| cs_office | 3 min | before | 7 | **0** | 5 | 2 | 0 | 0 (0) | 0 / 0 / 0 | 1 |
| cs_office | 3 min | fix, cap 2 | 9 | **0** | 2 | 4 | 0 | 0 (0) | 0 / 0 / 1 | 3 |
| cs_office | 3 min | fix, cap 4 | 9 | **0** | 3 | 6 | 0 | 2 (2) | 3 / 0 / 2 | 0 |
| cs_office | 3 min | cap 4 + stuck fix | 9 | **0** | 5 | 4 | 2 | 0 (0) | 2 / 0 / 1 | 0 |
| cs_office | 5 min | before | 8 | **0** | 4 | 4 | 3 | 0 (0) | 0 / 0 / 0 | 0 |
| cs_office | 5 min | fix, cap 2 | 9 | **0** | 9 | 0 | 0 | 0 (0) | 0 / 0 / 1 | 0 |
| cs_office | 5 min | fix, cap 4 | 9 | **0** | 6 | 3 | 0 | 0 (0) | 4 / 0 / 1 | 1 |
| cs_office | 5 min | cap 4 + stuck fix | 9 | **0** | 4 | 4 | 0 | 0 (0) | 0 / 0 / 1 | 8 |
| cs_italy | 150 s | before | 7 | **0** | 3 | 4 | 0 | 2 (2) | 0 / 0 / 0 | 0 |
| cs_italy | 150 s | fix, cap 2 | 9 | **0** | 7 | 2 | 0 | 0 (0) | 0 / 0 / 0 | 3 |
| cs_italy | 150 s | fix, cap 4 | 9 | **0** | 6 | 1 | 0 | 0 (0) | 0 / 0 / 0 | 0 |
| cs_italy | 150 s | cap 4 + stuck fix | 9 | **0** | 7 | 2 | 0 | 0 (0) | 2 / 0 / 0 | 0 |
| cs_italy | 3 min | before | 7 | **0** | 6 | 1 | 0 | 0 (0) | 0 / 0 / 0 | 51 |
| cs_italy | 3 min | fix, cap 2 | 9 | **0** | 7 | 0 | 0 | 0 (0) | 4 / 0 / 1 | 0 |
| cs_italy | 3 min | fix, cap 4 | 9 | **0** | 5 | 1 | 0 | 1 (1) | 4 / 0 / 0 | 1 |
| cs_italy | 3 min | cap 4 + stuck fix | 9 | **0** | 7 | 2 | 0 | 1 (1) | 4 / 0 / 0 | 1 |
| cs_italy | 5 min | before | 8 | **0** | 7 | 1 | 0 | 0 (0) | 0 / 0 / 0 | 11 |
| cs_italy | 5 min | fix, cap 2 | 9 | **0** | 7 | 0 | 0 | 4 (4) | 0 / 0 / 0 | 2 |
| cs_italy | 5 min | fix, cap 4 | 9 | **0** | 8 | 0 | 0 | 1 (1) | 8 / 0 / 0 | 2 |
| cs_italy | 5 min | cap 4 + stuck fix | 9 | **0** | 7 | 1 | 0 | 1 (1) | 0 / 0 / 0 | 0 |

(Round counts are 7 to 9 per setting: a run stops after 9 to 11 round-end lines and the warm-up / restart rounds are dropped. The `before` runs have 7 or 8 counted rounds, not 8 or more on `cs_italy` 150 s, 3 min and `cs_office` 3 min: below the 8 asked for, noted as a deviation.)

**Result, honestly: 0 rescue wins in every one of 24 settings (about 200 natural rounds), at 150 s, 3 min and 5 min alike.** A hostage was rescued by a bot in 4 rounds before and in 4 rounds after (one round of the shipped build rescued 2 of 4: `TFBOTH rescued slot=4 ... rescued=1` and `slot=10 ... rescued=2`, a `cs_office` 3 min round that ended 2 of 4 by time-out). The change is not measurable at this sample size.

### Why it is still 0, even at 5 minutes

- **A rescue win needs every living hostage out** (`tf_round_rules::DecideHostage`: `alive == 0 && rescued > 0`; unchanged, approved), and a round ends at once when a team is eliminated. With the 5 minute clock, 9 of 9 / 6 of 9 / 4 of 9 rounds on `cs_office` and 8 of 9 / 7 of 9 on `cs_italy` still ended by **elimination, mostly in 55 to 120 s** (the bots fight each other near the hostage rooms, 70 % of the Rebels guard there): the clock is not the limit, the fighting is.
- The escort is 9000 to 13500 path units (`TFBOTH lead ... path=`), 60 to 90 s of running per trip, with a coward that flees at every gunfight (`TFHOSTAGE unfollow ... why=gunfight`, 92 to 130 per setting, unchanged by design) and a leader that is shot before the zone.
- What the fixes do show: the deadlock lines disappeared where they were measured (`cs_italy` 3 min before: **51** `blocked ... action=wait`, 11 at 5 min; after: 0 to 3), and the tie-break resolved 15 to 24 body blocks per column (`TFHOSTAGE yield`) that used to wait for ever.

## 2. What was found and fixed

1. **Mutual waits (H43).** Reproduced with the new stage `tf_test_hostage blocked-hostage` on `cs_italy` (before: the hostage 11.3 m from its leader, 293 no-route thinks in 45 s, the standing hostage never moved). With the tie-break three of four stage runs reach the leader (`extract-yield-final3.txt`: 31.8 s, 13.4 s, 16.8 s, one yield each); the failing run is a different case, see "Failed / skipped".
2. **No route.** Logs now say why (`TFHOSTAGE wait ... from= to= dz= search=`): the typical cases are a leader far below (`dz` -129, search NoPath: dropped where the hostage cannot follow) and a hostage next to the leader's body. The hop never fired in natural play (0 `hop` lines), the 5 s lead-back is the working part.
3. **The ladder pit** (`cs_office` node 334): `TFNAV pit node=334 ... outgoing-failed=3 closed-in=1` fired for 5 different bots and `node=19` once (a second pit on `cs_office`, `at=(556 -152 -772)`) in the runs (`extract-pit-*.txt`). It repeated within one run, so a closed entry is not permanent for the whole run (not investigated; the ledger is per map load, a re-learn per match is the probable cause).
4. **Leader stuck next to its own hostage (found in the cap-4 logs):** `HandleStuck` skipped the bot's own 30 s link avoid whenever a hostage was within 96 u, and a leader always has one, so a leader on a bad link retried it for ever (two 300 s rounds with a lead and no further event). Now only the map-wide report is skipped, the bot's own avoid is kept (`tf_bot.cpp`).
5. **Follower cap 2 -> 4** (main session's decision under the human's pre-approval): not worse (no new deadlock: blocked waits 0 to 8 per setting except one `cs_office` 150 s run with 64, which also has 20 yields that resolved them; hostages rescued by bots 2 vs 0 for cap 2). Kept at 4.
6. **H37 (human, 2026-12-27):** Rebel bots keep fighting with a hostage in the line, Special Force bots hold. Stage output (`extract-holdfire.txt`, `extract-holdfire2.txt`): the plain `holdfire` stage: `holds=45`, hostage health 100 -> 100 (a Special Force bot holds); `holdfire-rebel`: the Rebel is the shooter, the Special Force bot the frozen target behind the hostage: `rebel-passes=96` (shots taken with the hostage in the line), hostage health **100 -> 4**. (The check line says FAIL in `extract-holdfire2.txt` because the first version of the check also required zero holds by *other* Special Force bots; the check was relaxed to `passes > 0`, the numbers are the evidence.) **Hostage deaths from Rebel fire:** 6 of 6 (cap 2), 4 of 5 (cap 4), 2 of 3 (cap 4 + stuck fix) hostage kills were by a Rebel (before: 2 of 2); **no round was decided by a hostage death** (no `last-hostage-killed` / `hostages-dead` round end in any of the 70+ counted rounds of the three fix columns): the outcome statistics did not change; the round rule only counts all hostages dead.

## 3. Self-tests (`extract-selftests.txt`, final build, test build)

`tf_bot_selftest` 1882 / 0 (the cap lines in `TestDecideHostageTask` were edited: cap 2 -> 4, recorded in the plan), `tf_killmark_selftest` 84 / 0, `tf_hostage_selftest` 250 / 0, `tf_nav_selftest` 338 / 0, `tf_navmesh_selftest` 233 / 0 (with `TestNavSourcePriority`), `tf_mode_selftest` 270, `tf_npc_selftest` 372, `tf_ghost_selftest` 125, `tf_zombie_selftest` 263, `tf_bomb_selftest` 339, `tf_create_server_selftest` 135: all 0 failed. Re-run on the final binary (cap 4, neighbour-yield, stuck fix); the numbers above are from that run.

## 4. Screenshots (looked at)

- `shots/escort-near-zone-natural-italy.png`: `cs_italy`, natural play: two Special Force bots (one leader, one following hostage) walking on a ledge toward a rescue zone (`TFBOTHTEST shot kind=escort-near-zone`, the bot 6 to 25 m from a zone, HUD ALIVE 4 RESCUED 0 DEAD 0).
- `shots/escort-group-natural-italy.png`: `cs_italy`, natural play, `escort-in-zone` trigger: a group of four bots/hostages crossing the cobbled yard (leader and followers); rescued 0 at that moment. **No screenshot shows a completed natural rescue: none occurred in the screenshot run.** The only natural rescues are the `TFBOTH rescued` / `TFHOSTAGE rescued` log lines (`extracts/cap4s-cs_office-3.txt`).
- The earlier ladder shots (`cs_office`, a bot climbing the node-334 ladder wall) were looked at; they were used to find the pit, not cited as evidence.

## 5. Real build

`scripts\build-game.bat x64` (kind game), `scripts\smoke-map.bat cs_office 45`: `logcheck: engine log OK (0 warnings)`; a listen server with 8 bots on `cs_office` (`st_smoke.cfg`, 75 s, kind game): `logcheck.py engine ... --quiet`: engine log OK, no `Host_Error`, `Sys_Error` or crash line (`log-real-mp-engine.txt`).

## Failed / skipped

- **`blocked-hostage` stage, 3 of 4 ok** on the final build: the failing run (stage 1) ends with the hostage 6.9 m from a leader that stands still (the stage's leader is a placed bot with no brain, so no lead-back), the hostage off the waypoint graph on a stair (`from=-1`, `dz` 55 to 63); the hop was widened to a step higher but did not free it. In natural play a leader goes back after 5 s.
- Rounds per setting 7 to 9 (target 8 or more): the `before` runs on three settings have 7.
- The hop (`HopToward`) never fired in natural play.
