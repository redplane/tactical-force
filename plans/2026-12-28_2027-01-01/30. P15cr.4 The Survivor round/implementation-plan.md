# P15cr.4: The Survivor round: implementation plan

Developer, 2026-12-29. Approved under the human's standing authorisation ("Go ahead and I only care about the final result", 2026-12-29), so no stop for approval.
Design: `architecture-design.md` (decisions D4.1 - D4.11, contract). Goal: `../zombie-survivor-p15cr/goal.md` (APPROVED, all 18 questions).

## Branches / PRs
- Fork `redplane/PrimeXT`: branch `tf/p15cr4-survivor` from `tf-base-433` (pushed early, task 31 branches from it), PR into `master`, merge commit, tag the next free `tf-base-N`
  (`git fetch --tags` right before tagging; rebase / merge the fork's master first if it moved: tasks 27 and 28 share `server/tf_zombie_server.cpp`, `client/CMakeLists.txt`, `TACTICAL_FORCE.md`
  and the ammo code; additive edits only, the second to merge keeps both and re-runs its evidence).
- `hl`: branch `features/p15cr4-survivor` from `origin/main`: the evidence and this plan, and the `game/primext` gitlink bump (rebase on `origin/main` first), PR into `main`, merge commit.
- Worktree `D:\big-projects\hl-p15cr4-survivor` with standalone clones of `game/primext` and its nested submodules (no `git submodule update`), own `dist` and `.tools`.

## Changes (fork, `game/primext/`)
New:
- `game_shared/tf_zombie_type.{h,cpp}`: `ZombieType`, `RoundKind`, `Word`, `Label`, `FromWord`, `FromSaved`, `RoundKindFor`, `RoundKindWord`, `RoundAnnounce`, `DisplayLabel` (the exact contract task 31 uses).
- `game_shared/tf_survivor_rules.{h,cpp}`: `SurvivorCount`, `PickSurvivors`, `InfectsOnHit`, `SidesMayHurt`, `Decide`, `UnlimitedReserve`, `KeptReserve`, `ReserveFloor`, `CentreText`, `MixLine`, `PickText`, `SideLabel`, `KillIcon`.
- `server/tf_zombie_type_server.{h,cpp}`: cvars `tf_zombie_type` (`FCVAR_SERVER`, `classic`) and `tf_zombie_type_vote` (`FCVAR_UNLOGGED`, `""`), `RegisterCvars`, `BeginMap( zombieMatch )`, `MatchType`, `NextRoundKind( round )`.
- `client/tf_survivor_selftest.cpp` (`tf_survivor_selftest`), `server/tf_survivor_test.cpp` (`tf_test_survivor <type|pick|hit|death|reserve|late|classic|god|kill>`, cvar `tf_dev_survivor_pick`).
Changed:
- `game_shared/tf_round_rules.{h,cpp}`: `Why::SurvivorsKilled` (appended last), `WhyName` "survivors-killed".
- `server/gamerules/tf_zombie_mode.cpp`: round kind per round (`OnRoundReset`), the pick branch (`SelectSurvivors`, previous survivors kept), `DecideRound` (`tf_survivor_rules::Decide`), `FPlayerCanTakeDamage`
  (`tf_survivor_rules::SidesMayHurt`), `TFZOMBIE round-end ... kind=`.
- `server/tf_zombie_server.{h,cpp}`: `BeginRound`, `RoundKind`, `IsSurvivor`, `SelectSurvivors`, `KillIconFor`, `SurvivorFrame` (physics key `tfsv`, reserve floor; one call at the end of `Frame`), `OnMeleeHit` never infects in a
  Survivor round, `SendState` +2 bytes (round kind, type flags) and resent when the kind changes.
- `server/gamerules/gamerules.cpp` (`tf_zombie_type_server::BeginMap` right after `tf_zombie_server::BeginMap`, before `Publish`), `server/game.cpp` (cvars, test), `server/gamerules/multiplay_gamerules.cpp` (`DeathNotice` icon),
  `game_shared/weapons/tf_gun_weapon.cpp` (`SetReserveAmmo` keeps a survivor's reserve: server and prediction agree).
- Client: `client/tf_zombie_hud.{h,cpp}` (kind and Mix flag from `TFZombie`, "Survivors are chosen in N", the Mix line "Classic round" / "Survivor round", "You are a SURVIVOR / ZOMBIE" 3 s),
  `client/scoreboard.cpp` (Human row reads "Survivor"), `client/hud_panels.{h,cpp}` + `hud_panels_draw.cpp` (the infinity glyph `~`, drawn instead of the reserve number), `client/hud_spread_debug.cpp`.
- `CMakeLists.txt` (menu: `tf_zombie_type.cpp` for task 31), `client/CMakeLists.txt`, `server/CMakeLists.txt`, `TACTICAL_FORCE.md` ("Survivor round (P15cr.4)").
No weapon, FGD, loadout, ballistics, back-weapon or ground change (no new weapon). Database: none. Environment variables: none. New cvars: `tf_zombie_type`, `tf_zombie_type_vote`, test `tf_dev_survivor_pick`.

## Tests
- Client `tf_survivor_selftest`: `TestZombieTypeWords`, `TestRoundKindFor`, `TestSurvivorCount`, `TestPickSurvivors`, `TestSurvivorDecide`, `TestSurvivorDamageRules`, `TestKeptReserve`, `TestSurvivorTexts`
  (every branch of the pure files: bad words, null, NaN roll, Count, both kinds of every function).
- Server `tf_test_survivor` stages (live, with bots): `type`, `pick` (2, 9 and 16 players), `hit`, `death`, `reserve`, `late`, `classic`, plus `god` / `kill` (win rows with the TFZOMBIE round-end lines).
- Existing tests touched: none. `TFZOMBIE round-end` gains a trailing `kind=` field; no test parses it exactly. Existing self-tests (`tf_zombie_selftest`, `tf_weapons_selftest`, `hud_panels` selftest) re-run.

## Evidence (test build, own dist, TF_EXPECT_KIND=test, TF_LOADOUT_DIR scratch, TF_NO_MOUSE=1, de_dust2_cz, bots) and a real-build smoke run: see `evidence/results.md`.
