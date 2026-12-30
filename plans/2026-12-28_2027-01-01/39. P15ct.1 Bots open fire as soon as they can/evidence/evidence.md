# P15ct.1 evidence (test build, `TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, worktree dist)

Raw lines are in this folder; the numbers below are copied from them. "Before" = `tf_dev_botfire_old 1` (the pre-P15ct.1 rules: mode hold, 1 s pause while moving, 600 first-come budget with a refused trace = not seen, no shot on the leash walk, no fast first turn); "after" = the default.

## 1. Self-tests
`tf_bot_selftest`: 2196 passed, 0 failed (`selftest.txt`); the new groups `mode switch`, `burst pause`, `trace budget`, `keep`, `first sight turn`, `hold log` all PASS.

## 2. `tf_test_botreact` (the 18 cases: rifle, SMG, pistol x 8, 15, 30 m x standing, moving)
| bot | rules | passed | first shot after the sighting |
|---|---|---|---|
| expert | before (`botreact-expert-before.txt`) | 12 of 18 | rifle 0.73-0.82 s, `why-held=mode` (the rifle born in Full-Auto, Medium wants Semi); SMG and pistol 0.12-0.13 s |
| expert | after (`botreact-expert-after.txt`) | 18 of 18 | 0.13-0.14 s everywhere (budget 0.24 s = reaction 0.12 + turn 0.02 + 0.1), `why-held=none` |
| easy | after (`botreact-easy-after.txt`) | 18 of 18 | 0.50-0.52 s (reaction 0.50 s, budget 0.73 s) |

`moving` sets the bot's speed to its run speed every frame (it never walks, so it stays on its line); the stage measures reaction, turn and holds, not walking.

## 3. Fire mode between contacts (`mode-switch-live.txt`, `tf_test_bottactics`, M4A1 and FAMAS G2 born in Full-Auto)
- `check nohold`: the bot fired at once in the mode its weapon had (90 and 82 rounds), 0 presses while the target was in sight (ok).
- `hide 2`: the target is out of sight; the bot pressed the switch once (`TFBOT firemode ... presses=1 result=ok`: auto -> semi, auto -> burst), then fired in the new mode (259 semi rounds; 289 burst rounds) (ok, ok).
- Band crossing in a fight (12 m -> 5 m): no press, no hold (ok). A target that appeared during a switch gives `result=abandoned why=target` (seen in the natural runs).

## 4. Natural 5 v 5 rounds (`natural-rounds-stats.txt`; easy, normal, hard, expert, expert per team; 12 players; about 10 min each)
`delay` = first shot minus the first sighting of that enemy (includes time spent on another target or out of sight); contacts without a shot are enemies forgotten before the bot shot.

| map (game play) | rules | holds counted before the first shot (dominant reason) |
|---|---|---|
| cs_office (hostage) | before | burst 13, teammate 7, zoom 9, release 6, hostage 1 |
| cs_office (hostage) | after | burst 0, mode 0, budget 0 (teammate 8, zoom 12, release 7) |
| cs_italy (hostage) | before | burst 10, mode 1, teammate 20, zoom 18 |
| cs_italy (hostage) | after | burst 0, mode 0, budget 0 (teammate 18, zoom 8, release 3) |
| de_dust2_cz (Team Deathmatch) | before | burst 10, mode 1, teammate 10, zoom 52 |
| de_dust2_cz (Team Deathmatch) | after | burst 0, mode 0, budget 0 (zoom 32, nogun 9, other 7, teammate 5, release 4) |

Median / 90th percentile of `delay` (seconds), before -> after:
| map | easy | normal | hard | expert |
|---|---|---|---|---|
| cs_office | 0.51 / 1.67 -> 0.50 / 0.52 | 0.37 / 1.05 -> 0.35 / 0.37 | 0.23 / 0.93 -> 0.24 / 1.11 | 0.13 / 0.64 -> 0.14 / 0.81 |
| cs_italy | 0.51 / 1.58 -> 0.52 / 2.55 | 0.36 / 1.26 -> 0.36 / 0.53 | 0.23 / 1.01 -> 0.23 / 0.39 | 0.14 / 0.96 -> 0.13 / 1.16 |
| de_dust2_cz | 0.50 / 1.48 -> 0.51 / 1.36 | 0.37 / 2.37 -> 0.37 / 0.81 | 0.23 / 1.33 -> 0.23 / 0.85 | 0.13 / 1.42 -> 0.13 / 0.66 |

The medians are the difficulty's reaction delay in both (the delay is unchanged by design); the 90th percentile shrinks on 8 of the 12 rows and grows on 4 (cs_office hard and expert, cs_italy easy and expert; each of those runs is one 10-minute sample with 20 to 130 contacts per difficulty, and the contacts that grew are the teammate-in-line, zoom and out-of-sight cases listed next). What is left in the tail after the change: a teammate or a hostage in the line (P15ct.4 changes that geometry, not this task), a scoped gun zooming first, the semi trigger release, and a bot with a grenade or no gun in hand. Mode holds and budget holds do not occur after the change; burst holds are 0 in all three maps (before: 10 to 13 each).

## 5. Trace budget
`TFBOT trace-budget` lines in the natural runs (one per second with a denial), before -> after: cs_office 149 -> 4, cs_italy 163 -> 29, de_dust2_cz 154 -> 6. In the before runs the lines read `used=600 denied=22..52 bots=10` (the whole budget gone); with 19 bots after: `used=1497 denied=95 bots=19` (the share is 2000 / 19 = 105 traces per bot per second, the busiest bots are refused first, never the target).

## 6. CPU (`cpu-perception.txt`; 19 bots, Team Deathmatch on de_dust2_cz, `tf_dev_bot_perception_time 1`, 128 windows of 5 s each)
| rules | frames | average cost of `tf_bot_perception::Update` per server frame |
|---|---|---|
| before | 36 799 | 0.221 ms |
| after | 38 192 | 0.265 ms |
After minus before: +0.044 ms per frame, inside the 0.2 ms limit (the after run does more traces by design: budget 2000 against 600).

## 7. Guard shoots while it walks back (`leash-fire-live.txt`, `tf_test_bot_hostage leash-far` / `leash-near` / `leash-check`, cs_office)
`TFBOTH leash slot=4 back dist=17 target=26 fire=1` (the guard shoots while it walks back; the walk ends at 15.9 m from the centre, never beyond the leash, 271 walk-back frames): ok; leash-near: no walk back: ok. The stage now refills the guard's magazine every frame: it shoots at an invulnerable frozen target for the whole walk, and the ammo rules (cover, reload) would otherwise take it away from the walk the stage measures.

## 8. Real build smoke (after the rebase on tf-base-448, `BUILD_KIND` game)
- `scripts\smoke-map.bat de_dust2_cz 60`: `logcheck: engine log OK (0 warnings)`.
- Multiplayer listen server on cs_office with 8 bots (easy to expert, both teams), about 5 min, real build (quiet): clean start and `Stopped with reason "command"`, no `Host_Error`, `Sys_Error` or crash line in `engine.log`.

## 9. After the rebase on master (tf-base-448: tasks 40 and 41 merged first)
Test build rebuilt on the merged code: `tf_bot_selftest` 2196 passed, 0 failed; `tf_test_botreact all` 18 of 18; the mode stages ok (nohold, switch between contacts to semi and burst). `tf_test_bot_hostage leash-far` on cs_office no longer finds a pair as before: on the master build without this change it finds no guard at all (`guard=0`, task 41 changed the Rebel spawns); with this change it finds one but the guard is already back at 10 m without a walk-back frame. The leash walk with a shot (section 7) was measured before the rebase; it is not re-shown on the merged build.
