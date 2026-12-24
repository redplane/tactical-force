# P15ci.5: Human bots in a Zombie match: implementation plan

Developer, 2026-12-24. Follows `architecture-design.md` (D5.1 to D5.8, D5.7a). The human approved the whole P15ci design ("I only care about the final result"), so the plan was written and then implemented without a stop for approval.

## Branches and PRs

- Fork `redplane/PrimeXT`: `tf/p15ci5-zombie-human-bots` from `tf-base-353`; PR into `master`, merge, tag the next free `tf-base-N` (tags fetched again before tagging: another developer may tag).
- `hl`: `features/p15ci5-zombie-human-bots` from `main`: the `game/primext` gitlink bump, this plan, the evidence.
- Work in the worktree `D:\big-projects\hl-p15cg6` (own `dist`, the one the P15ci.4 developer used and left free); the user's `dist\x64` is never used. `scripts\import-dev-assets.bat` looped on this machine: it was replaced by a one-line stub locally for the builds and restored before the commit (never committed).

## Changes (fork, `game/primext/`)

- New `game_shared/bot/tf_bot_zombie.{h,cpp}` (pure, both DLLs): `ZombieTraitName`, `HumanRoleName`, `HuntChance`, `RollRole`, `RerollAllowed`, `DriftedTrait`, `CampSpotScore`, `IsGrouped`, `BackAway`, `ZombieModeWant`, `GrenadeHumanGuard`, `MakeGroups` and the constants.
- New `server/bot/tf_bot_zombie_server.h` and `server/bot/tf_bot_zombie_run.cpp`: the per-round groups and spots (`Frame` from `tf_bot_manager::Frame`, `LevelStart`, `OnInfected`), and the `CTfBot` members `ZombieHuman`, `ZombieHumanThink` (10 Hz: round sync and drift, the spot, the roll, the reroll, the hunt), `ZombieHumanMove` (every frame: the walk to the place, the stand or crouch, the look), `ZombieBackAway`, `ZombieNoteInfected`.
- `server/bot/tf_bot.{h,cpp}`: the members, `m_basePersonality`, the `ZombieHumanMove` call in `RunAlive`.
- `server/bot/tf_bot_brain.cpp`: `ZombieHumanThink` in `BrainDecide`; a holder (or a bot holding its countdown place) is "on a mission" (no news hunt, no hunt after a lost target, no advance on a far or long-fought target); the fire mode of a rifle or SMG in a Zombie match is `ZombieModeWant( grouped )` instead of the range band (a log line `TFBOTZ mode`); `closeEligible` is false for a human of a Zombie match (no close-in rush at zombies); `ZombieBackAway` in `FightStep` before the close-in step.
- `server/bot/tf_bot_grenade_run.cpp`: the guard in `ThrowSafe` (`GrenadeHumanGuard`, why `human-in-radius`, log `TFBOTZ grenade-guard`).
- `server/bot/tf_bot_manager.cpp`: `tf_bot_zombie_server::LevelStart` / `Frame`, registers the test command. `server/tf_zombie_server.cpp`: `Infect` calls `tf_bot_zombie_server::OnInfected( victim )` (one line).
- **Extra fix (asked by the human):** `client/tf_zombie_hud.{h,cpp}` `State` / `Save` / `Restore`; `client/tf_zombie_selftest.cpp`: the check "a client that is told nothing shows the stock health and armour" saves the live state, resets it, checks, restores it (and checks the restore). It no longer depends on the host being a zombie; the check itself is not weakened.
- Tests (test build): `client/tf_bot_selftest.cpp` (new functions only), `server/bot/tf_bot_zombie_test.cpp` (`tf_test_botzombie human ...`).
- `TACTICAL_FORCE.md`: "Bots in a Zombie match: the human side (P15ci.5)".

No weapon is added (no FGD, catalogue, ballistics, back or ground row). No database, no environment variable, `tf_version.h` untouched, no engine change.

## Test cases

- `tf_bot_selftest` (client, pure): hunt roll (every trait at roll 0, chance - eps, chance, 0.999, NaN; the same roll split by trait; out-of-range rolls; names), reroll (the four branches and a negative count), drift (0, 1, 2, 3, 100 rounds, a negative count, Rusher and Careful never change), camp spot score (reachable > 0, higher ground, fewer approaches, nearer, exactly reachable vs one unit too far, the height and approach caps, a spot below the spawn, NaN inputs, negative inputs), grouped (0 to 3 mates, -1), back away (7.9 m, 8.1 m, exactly 8 m, no floor, a zombie behind, NaN, negative, in touch), zombie mode want (burst alone, semi alone, auto-only 2 / 3 / NaN, grouped auto, grouped without auto, no mode, every other kind), groups (4 / 4 / 1 by nearness, never more than 4, no input), grenade guard (inside, exactly the radius, none, no list, NaN).
- `tf_zombie_selftest`: the HUD check runs with the live state saved and restored (also run with the host a zombie).
- `tf_test_botzombie human`: `groups` (everybody grouped, at most 4, spots 6 m apart), `arrived` (the share of groups at the spot), `roles`, `place` + `backaway` (a frozen zombie 6 m ahead: the bot steps back and the distance grows), `mode` (the weapon's mode is the one `ZombieModeWant` asks, a kind with no want counts as keeping today's rules), `huddle` + `beside` (the grouped and grenade-guard scenes), `infect` + `drift` (two infected rounds, a neutral bot is defensive).
- Evidence runs (test build, de_dust2_cz, 9 bots, waypoints win `TFNAV source=waypoints`): groups, spots and arrival in the countdown with screenshots of a group at its spot, the roll split by trait over several rounds, the back away, the fire mode lines, the grenade guard, the infection counting and the Neutral to Defensive switch at the third round start, then the real-build smoke run and the single-player smoke run.

## Existing tests touched

None changed. The HUD check is made independent of the host (above).

## Database / environment

No schema, no new environment variable, no new cvar in the real game. The test-build cvar `tf_dev_bot_zombie_log` of the design was not added: the `TFBOTZ` lines (group, arrive, role, hunt, backaway, mode, drift, grenade-guard) carry what the evidence needs.

## Design decisions beyond the architect's text (deviations)

- **Camp candidates:** a map with a `.pwf` (always, where waypoints exist, P15cb R1) has no mesh spots, so its camp and sniper waypoints are the candidates when the map has no `kNodeZmHmCamp` node (source `waypoint-camp`); mesh spots arrive as the same node flags when a mesh is the source (source `mesh`). Approaches = the node's link count.
- **Spot reach:** the route must fit in 50 % of the countdown left at 80 % of the slowest member's speed (the real walk takes about twice the route's ETA); the best 10 candidates by straight line get a real path from the member farthest from the group's centre (a spot he reaches, all reach), else from the nearest one, else (third pass) the spot with the shortest route within 3 x the time (the countdown is too short: the group stops where it is at 0, `TFBOTZ stop`). The routes use `tf_nav::FindPath` with the build's own scratch: the world's `FindPath` allows only a few searches per frame and answered `Busy` for most of the 30+ searches of a build (found with the `TFBOTZ nospot` lines).
- **Places in a group:** the spot node, then nodes within 3 m 1.5 m apart, else places abreast of the spot (all within 6 m, so the group is "grouped").
- **Hunter target:** the nearest living zombie by straight distance (not by path); the brain's HuntEnemy task walks the path.
- **Reroll:** only for a group that had 2 or more members; a lone bot never rerolls.
- **First zombies** picked at the countdown's end are not counted as infected rounds (only `Infect`).
- **Grenade guard:** `ThrowSafe` already refuses a throw with any teammate inside the blast radius; the explicit Zombie guard is the same rule stated for humans (bots and players) with its own reason and log line.
- The back away is also blocked when a holder is more than 6 m from its place; SMG and shotgun bots no longer close in on zombies (a human of a Zombie match).

## Results (2026-12-24)

Fork PR `redplane/PrimeXT#354`, merged, tag `tf-base-354` (merge commit `cf3d2c76`; `tf-base-353` was the latest when the tag was made, tags fetched again before tagging). Test build (`TF_EXPECT_KIND=test`), own dist in `D:\big-projects\hl-p15cg6`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, 1600x900, `de_dust2_cz` (`TFNAV source=waypoints`, `.pwf` valid), `+tf_mode zombie`. Scripts `run_ci5a.sh` to `run_ci5d.sh`, filtered logs, notes and screenshots are in `evidence/`.

- **Self-tests** (`evidence/selftests.txt`, run a): 37 lines, all 0 failed. `tf_bot_selftest` 1346 passed (1300 + 46 new), `tf_zombie_selftest` 177 (176 + the restore check), the other 35 suites with the P15ci.4 counts (`tf_weapons_selftest` 1305, `tf_bomb_selftest` 325 ...; `tf_navmesh_selftest` 233 keeps `TestNavSourcePriority`). **HUD test fix:** `tf_zombie_selftest` was run with the host a human and again right after `tf_dev_zombie_make 1` made the host a zombie: 177 passed 0 failed both times (the check used to read the zombie's health).
- **Groups and spots** (`run-b-groups-roles.txt`, 4 rounds with 9 bots): every round `TFBOTZ group` gives 3 groups (4 + 4 + 1) with a spot each (`source=waypoint-camp`, 29 camp or sniper waypoints, the map has no zombie-camp node), spots 16 to 51 m apart; `tf_test_botzombie human groups` ok in every round. `TFBOTZ countdown-end`: members at their place at 0: 5 of 9, 6 of 9, 7 of 9, 6 of 9 (groups with all members there: 1 to 2 of 3; the stage `arrived` reports 67 %, below the plan's 80 % figure for a whole group: one slow member of four fails its group; the rest stop where they are, `TFBOTZ stop`). Bots stand or crouch alternately (`TFBOTZ arrive ... crouch=`). Screenshots `shots/group-at-spot-*.jpg` (a member at its spot with the group's dots on the minimap; taken in an earlier run of the same rules).
- **Hunt or hold** (`TFBOTZ role`, all runs, 72 rolls): aggressive 12 hunters / 4 holders, neutral 25 / 16, defensive 2 / 13 (design 80 / 50 / 20 %). The reroll fired once in a holder whose group was infected (`TFBOTZ reroll`). Hunters: `TFBOTZ hunt bot=<n> zombie=<z> dist=<m>`.
- **Drift** (`run-c-drift-backaway.txt`): the infection path counts the round (`TFBOTZ infected bot=4 rounds=1`, `rounds=2`, a repeat in the same round counts once) and the next round start logs `TFBOTZ drift bot=4 neutral->defensive rounds=2` (also bot 7 and others by the natural infections); `tf_test_botzombie human drift`: a neutral bot becomes defensive, an aggressive one stays aggressive.
- **Back away** (`run-c`): a zombie frozen 6.0 m ahead: `steps=40 placed=6.0m now=8.5m` ok; natural `TFBOTZ backaway ... dist=7.9m` lines in every run.
- **Fire mode** (`run-d`, `TFBOTZ mode` and `TFTRIGGER switch`): alone a rifle with burst / semi goes to burst or semi (26 switches in the runs, e.g. `sg-552 full-auto -> burst`, `m4a1 full-auto -> semi`), grouped it wants full auto (`grouped=1 want=2`, `p-90 semi -> full-auto`); pistol, shotgun, sniper bots show `want=0` (today's rules).
- **Grenades:** the existing rules target zombies (`TFBOT throw-roll ... why=duel target=<zombie> won=1`); the guard fires with a human inside the radius (`TFBOTZ grenade-guard ... inside=1`, `note=human-in-radius`, 12 lines). No throw landed on a zombie in these scenes (`no-aim` / `no-landing` on the de_dust2_cz geometry), so a completed throw at a zombie is not shown.
- **Real build** (`BUILD_KIND game`): a Zombie match with 8 bots for 150 s on de_dust2_cz: `logcheck: engine log OK (0 warnings)`, no Host_Error / Sys_Error / crash, the quiet log holds no TF line; `shots/real-build-zombie-match-*.jpg` shows the match (HUM 2, ZOM 2, the host a 2500 HP zombie, the infections in the kill feed). Single-player `scripts\smoke-map.bat de_dust2_cz 40`: `logcheck: engine log OK (0 warnings)` (`smoke-real-sp.txt`); single-player never reaches this code (`MatchOn()` is false).
- **Not done:** the test-build cvar `tf_dev_bot_zombie_log`; the 80 % whole-group arrival figure (above).
