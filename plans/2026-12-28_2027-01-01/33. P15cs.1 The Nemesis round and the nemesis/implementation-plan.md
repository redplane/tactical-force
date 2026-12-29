# P15cs.1: The Nemesis round and the nemesis: implementation plan

Developer, 2026-12-29. Approved under the human's standing authorisation ("Do it, I only care about the final result", 2026-12-29), so no stop for approval.
Design: `architecture-design.md` (decisions D1.1 - D1.13, contract). Goal: `../zombie-nemesis-p15cs/goal.md` (APPROVED, 20 of 20 questions; Q11 gravity and Q16 ammo changed).

## Branches / PRs
- Fork `redplane/PrimeXT`: branch `tf/p15cs1-nemesis` from `tf-base-440`, PR into `master`, merge commit, tag `tf-base-441` (tasks 34-37 start from it).
- `hl`: branch `features/p15cs1-nemesis-round` from `main`: this plan, the evidence and the `game/primext` gitlink bump, PR into `main`, merge commit.
- Worktree `D:\big-projects\hl-p15cs1` with its own `dist` and `.tools`.

## Changes (fork, `game/primext/`)
New:
- `game_shared/tf_nemesis_rules.{h,cpp}`: `NemesisCount`, `PickNemeses`, `InfectsOnHit`, `SidesMayHurt`, `Decide`, `CentreText`, `PickText`, `SideLabel`, `TagName`.
- `client/tf_nemesis_selftest.cpp` (`tf_nemesis_selftest`), `server/tf_nemesis_test.cpp` (`tf_test_nemesis <type|pick|heal|hit|shove|death|late|wire|god|kill|leave|classic|survivor>`, cvars `tf_dev_nemesis_pick`, `tf_dev_nemesis_cmd`).
Changed:
- `game_shared/tf_zombie_type.{h,cpp}` (Nemesis type 2, Mix 3, round kind Nemesis), `tf_zombie_class.{h,cpp}` (Nemesis row, `capPercent`, `handDamageScale`, `shoveScale`, `staggers`, `infects`, `skillGravity`, `GravityFactorFromPhysKey`),
  `tf_zombie_rules.{h,cpp}` (`kMaxWireHealth` 16383, `HealCap( start, percent )`, `HealStep` uses the row's cap), `tf_survivor_rules.cpp` (dispatch of the Nemesis kind), `tf_round_rules.{h,cpp}` (`Why::HumansKilled`),
  `tf_knockback.{h,cpp}` (`ShoveIn::strength`, `stagger`), `tf_map_vote.h` (`kZombieKinds` = `ZombieType::Count`).
- `server/tf_zombie_server.{h,cpp}` (`IsNemesis`, `SelectNemeses`, `HandDef` scales the hand damage, `Shove` uses the class row, `SendState` kind 0-2 and a trailing `maxHealth` short, heal log cap), `server/gamerules/tf_zombie_mode.cpp`
  (the pick branch, `DecideRound`, previous nemeses), `server/tf_map_vote_server.cpp` (four counts in the logs), `server/tf_zombie_type_server.cpp` (comment), `server/game.cpp`, `game_dir/delta.lst` (health 15 bits).
- Client: `tf_zombie_hud.{h,cpp}` (kind 0-2, `MaxHealth`, `TeammatesAreNemeses`, the pick text, the red Mix line), `hud_panels.{h,cpp}`, `hud_panels_draw.cpp` (`HealthCellsFor`, `DigitsWide`, `LayoutHealth( m, cells )`, five-digit health),
  `scoreboard.cpp` (the Zombie row reads "Nemesis"), `tf_name_tags_client.cpp` ("Nemesis <name>"), `hud_spread_debug.cpp`.
- `client/CMakeLists.txt`, `server/CMakeLists.txt`, `TACTICAL_FORCE.md` ("Nemesis round (P15cs.1)").
No weapon, FGD, loadout, ballistics, back-weapon or ground change. Database: none. Environment variables: none. New real-game cvar: none (`tf_zombie_type` accepts `nemesis`).

## Tests
- Client `tf_nemesis_selftest`: `TestNemesisType`, `TestNemesisClassRow`, `TestNemesisHealCap`, `TestNemesisCountPick`, `TestNemesisDecide`, `TestNemesisDamage`, `TestNemesisShove`, `TestNemesisTexts`, `TestHealthCells`.
- Server `tf_test_nemesis` stages (live, with bots): `type`, `pick` (2, 9 and 16 players), `heal`, `hit`, `shove`, `death`, `late`, `wire`, `classic`, `survivor`, `god` / `kill` / `leave` (win rows).
- Existing tests touched (authorised by the human's standing approval): `tf_zombie_selftest` (class table 2 rows, `ClampHealth` and `kMaxWireHealth` 16383), `tf_map_vote_selftest` (`kZombieKinds` 4, Mix is index 3, `kMaxPlayStageOptions` 9, a four-way tie),
  the `TFVOTE zombie-type` / `tf_test_mapvote check zombie` logs print four counts.
- Evidence: `evidence/results.md` (test build, own dist, TF_EXPECT_KIND=test, TF_LOADOUT_DIR scratch, TF_NO_MOUSE=1, de_dust2_cz, bots) and a real-build smoke run.
