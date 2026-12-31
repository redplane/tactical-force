# 71. P15cx.3 Rebel bots ambush the escort routes - evidence (short, measured, honest; the human said "Go faster")

Test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` a scratch folder, `run.bat` 1600x900, `TF_NO_MOUSE=1`, the worktree's own dist (never the main checkout's `dist\x64`). 9 bots + the host as Special Force (god, notarget), Default game play
(`tf_mode hostage` by the map), `mp_roundtime 3.0`, 16 x 25 s of play per map (about 3 complete rounds). Files in `evidence/`: `natural_<map>.txt` (per-round summary made by `summ3.py` from the engine log), `stages_cs_italy_cz.txt` and
`stages2_cs_italy_cz.txt` (the live stages), `routes_cs_italy.txt`, `approach_routes_cs_italy_cz_keep300.txt`, `chat_zone_alarm_rebel_lines.txt`, the cfgs.

## Self-tests

`tf_bot_selftest`: **2541 passed, 0 failed** (2486 at tf-base-475 + 55 new: `TestAmbushSpotScore`, `TestDealAmbushers`, `TestAmbushFireGate`, `TestZoneAlarm`, `TestRebelAmbusherGoal`, `TestRelaxedShare`). No existing test was changed
(`TestZoneHolderCount`, `TestDealZones`, `TestRebelHunterGoal` and the holder stages stay for the P15cv.5 split, which a Ghost match and `tf_dev_rebel_split 1` still use). The shipped `chat.json` test covers the new `zone-alarm` group
(at least 3 lines, no direction word, at most 100 characters).

## The cs_italy routes (task 70's open item, H151, H158)

cs_italy found 1 route under the 25 % middle rule (`found=1 rejected=10`: every candidate shared 37 to 78 % of its middle with route 1). **Change (the smallest that works):** when a hostage map's search keeps only one route, the same search runs once
more with `tf_bot_flank::kHostageRelaxedShare` = 50 % of the compared middle shared (`FindOptions::maxShare`); a map that finds several routes keeps the strict 25 % rule, the planted-bomb retake never relaxes. Result on cs_italy
(`routes_cs_italy.txt`): `escort-routes-relaxed group=0 strict-routes=1 (found=1 rejected=10) relaxed-routes=2 share=0.50` -> `routes=2 found=2 rejected=9 len=208/216` m (2 usable candidate routes, 63 usable ambush spots, 37 of them seeing at most 15 m).
cs_italy_cz keeps its 5 routes (155 / 191 / 211 / 223 / 178 m: unchanged, it never needs the second search), cs_office 4 + 5 (two hostage groups). The deviation is logged below.

## Live stages (`tf_test_bot_hostage`, cs_italy_cz, 4 Rebel ambushers; every line `ok`)

- `ambush-spots`: `ambushers=4 holders=0 hunters=0 preferred=4 bad=0 to-route=3.0..3.4 m min-hostage=25.9 m max-sight=8.0 m routes=5`: every spot 3-12 m from its route, 15 m or more from every hostage start, outside every zone, sight under 40 m, no holder and no hunter.
- `ambush-fire far` / `-check`: an HK USP ambusher with a Special Force bot 32 m away in the open (beyond every Rebel weapon's useful range): `fires=0 gate=1` (the shot is held: `TFBOTREACT ... why-held=ambush`).
  `near` (12 m): `fires=147` (a pistol inside 20 m fires). `selfdef` (32 m, the ambusher hurtable and shot at, MAC-10): `fires=100`, the first shot logged `why=self-defence`.
- `ambush-hostage` (the old `holdershot` stage run for an ambusher): the hostage walked past the ambusher in sight is shot (`dead=1` or `health=28 (was 100)`): H127 kept.
- `zone-alarm nolead` + `zone-alarm-check none`: a Special Force bot 8 m from the zone that leads no hostage, seen by an ambusher: `alarms=0`. `zone-alarm` (leads a hostage): `TFBOTH alarm zone=0 by=<seer> leader=2 dist=8.1 answer=9,7 want=2` (4 Rebel bots -> 2 answerers;
  the answerers are the nearest ambushers not in a fight), `TFBOTH answer slot=... zone=0` for both (they hold the zone like a holder), the checks 5 s and 12 s later: `alarms=1 answers=2` (no second alarm inside 15 s), after the Special Force bot was
  put away: `TFBOTH alarm-end zone=0 after=21.5 released=2` and `answering-now=0` (they go back to their spots; the 10 s linger is counted from the last sight near the zone). A sight through a wall is structurally excluded (the alarm reads the bot's own
  seen list, as H143 says); no stage places a bot behind a wall.
- `TFBOTCHAT` (`chat_zone_alarm_rebel_lines.txt`): the `zone-alarm` plan line goes through the team channel of the speaker (`channel=team team=rebel`), e.g. "Special Force is at the rescue zone with the hostages. Move!"; Special Force bots only say it when a test forces it (`tf_dev_bot_chat plan ... force`),
  a real alarm is raised by a Rebel bot only. The P15co.6 gates (setting On or Team plans only, 5 s after the spawn, 20 s per bot, 4 per team per minute) apply; with `tf_bot_chat off` nothing is sent (`CanSay`).
  Not shown on a screen: no human Rebel was in the runs (the host was Special Force), the lines are the engine log's `TFBOTCHAT line`.

## Natural rounds (observations, not targets, H52)

Per map `natural_<map>.txt` (spots taken, deal by weight, first shots by weapon, alarms). 4 Rebel ambushers in every round (5 v 5 with the host a Special Force spectator); no `holder` / `hunter` line anywhere (`old-role-lines 0`).

| map | routes watched | round | result | hostages rescued / killed | alarms |
|---|---|---|---|---|---|
| cs_italy | 2 escort | 1 | Rebels, `hostages-not-rescued` (180 s) | 0 / 0 | 0 |
| cs_italy | | 2 | Special Force, `rebels-eliminated` (78.9 s) | 0 / 0 | 0 |
| cs_italy | | 3 | Rebels, `hostages-killed` (156.5 s) | 0 / 2 | 0 |
| cs_italy_cz | 5 escort | 1 | Rebels, `hostages-not-rescued` (180 s) | 0 / 0 | 0 |
| cs_italy_cz | | 2 | Rebels, `hostages-not-rescued` (180 s) | 0 / 0 | 0 |
| cs_office | 4 + 5 escort (2 groups) | 1 | Special Force, `rebels-eliminated` (30.6 s) | 0 / 0 | 0 |
| cs_office | | 2 | Rebels, `hostages-not-rescued` (180 s) | 1 / 0 | 0 |
| cs_office | | 3 | Special Force, `rebels-eliminated` (43.7 s) | 0 / 0 | 0 |

(2 + 3 + 3 complete rounds; each run also holds a fourth, unfinished round.) Result mix: Rebels 5 of 8, Special Force 3 of 8; **hostages rescued per round: 1 in 8 rounds (cs_office round 2), 0 in the other 7**; task 70's sample had 0 in 9.
The Rebel hunters of task 70 (40 to 90 s to the hostages) are gone: the Rebels now wait on the routes, and the round is mostly decided by the clock (4 rounds) or by the Special Force attackers meeting the ambushers (3 rounds). No alarm was raised in a natural round
because no Special Force player led a hostage to within 30 m of a zone in these samples (the rescue itself rarely gets that far, as in task 70); the alarm is shown by the live stage above. The ambushers' first shots in the natural rounds (`TFBOTH ambush-fire`, 53 in all) are inside the useful range of the weapon (SMG 14-26 m, shotgun 12-14 m, pistol 6-19 m); **all 5 first shots beyond the range** (shotgun 31.0, 25.1 and 23.8 m, pistol 29.1 m, SMG 36.6 m) are logged `why=self-defence` (the bot was shot at first); the gate held the shot in `TFBOTREACT why-held=ambush` 3 times on cs_italy round 1 and once in two other rounds.

## Unswapped map (approach routes)

Almost every hostage map swaps the Special Force spawns (`swap=1`), so approach routes exist only on a map where the Special Force spawn is within 60 m of the hostages by route. Shown with the test-build `tf_dev_hostage_spawn_keep 300` on cs_italy_cz in round 2
(`approach_routes_cs_italy_cz_keep300.txt`): `swap=0 ... why=keep-changed`, `TFBOTH ambush-approach group=0 routes=2`, `TFBOTH ambush-routes routes=7 escort=5 approach=2 usable-spots=182 preferred=92`, `ambush-spots ... routes=7 ... ok` (spots on the approach routes 22 and 28).

## Builds

x64 test build clean (`scripts\build-game.bat x64 test`), x64 real build clean (`scripts\build-game.bat x64`), real-build quiet smoke run on cs_italy_cz (`smoke-map.bat cs_italy_cz 40`): `logcheck: engine log OK (0 warnings)`. The one real-build smoke run of the batch with bots is in task 73.

## Deviations from the design

1. **The 50 % retry** for cs_italy (the human's "look for more routes", H151 / H158): a second search with 50 % of the middle shared only when the strict search kept one route (design: a plain relaxed limit). Chosen because it changes no map that already finds several routes (cs_italy_cz and cs_office are unchanged; cs_747, cs_havana and cs_estate found several routes in their short runs).
2. **No new `Role::AnswerAlarm`**: an answerer takes the existing `Role::HoldZone` of the alarm's zone (the holder's post, leash and hostage rule are reused), `HostageHoldZone` returns the alarm zone while it answers (`TFBOTH answer`); the route-based "nearest by route" is the straight distance to the zone.
3. **The ambusher does not crouch** at its spot and **does not close in** on a seen enemy (the existing hostage-role rule keeps it standing and shooting from the spot); it walks back after a fight like the other hostage roles.
4. **The test cvar is `tf_dev_rebel_split 1`** (the P15cv.5 holders and hunters), not `tf_dev_rebel_old` (that cvar also turns the Special Force rescue plan off, so it cannot mean "only the Rebels as before"). A Ghost match keeps the P15cv.5 split (task 72 replaces it).
5. The alarm raises only from Default ambush mode (ghost bots raise and answer in task 72); the fire gate also applies to an answerer of an alarm (it is a HoldZone bot with `m_fireGate`).
6. `HoldWhy::Ambush` is appended before `Count`; the fire gate stops applying for a contact once the bot has fired in it (a fight that started is fought on).
