# P15ci.1: The Zombie game play: implementation plan

Developer, 2026-12-24. Follows `architecture-design.md` (D1.1 to D1.13). The human approved the whole P15ci design on 2026-12-24 ("I only care about the final result"), so this plan was written
and then implemented without a stop for approval.

## Branches and PRs

- Fork `redplane/PrimeXT`: `tf/p15ci1-zombie-game-play` from `tf-base-347`; PR into `master`, merge, tag `tf-base-348`.
- `hl`: `features/p15ci1-zombie-game-play` from `main`: the `game/primext` gitlink bump, `CLAUDE.md` and the four `.claude/agents/*.md` blocks (Maps per game play: five game plays, Zombie plays de_, cs_, as_, zm_), this plan, the evidence.
- Work happens in the worktree `D:\big-projects\hl-p15cg6` (own `dist`, own build folders); the user's `dist\x64` is never used.

## Changes (fork, `game/primext/`)

New:
- `game_shared/tf_zombie_rules.{h,cpp}`: `kZombieTeam` 1, `kHumanTeam` 2, `MapAllowsZombie` (forwards to `tf_game_mode::MapAllowsZombie`, so the menu DLL needs no new file), `SideName`, `ZombieCounts`, `DecideZombie`, `FilterHumanLoadout`.
- `server/tf_zombie_server.{h,cpp}`: `BeginMap`, `MatchOn`, `IsHuman`, `IsZombie`, `LookTeam`, `GameDescription`, `ApplyLoadout`; logs `TFZOMBIE match=on|off`, `TFZOMBIE equip`.
- `server/gamerules/tf_zombie_mode.{h,cpp}`: `CZombieMode : CTeamRoundModeBase` (assign, request team = look, model, spawn spot by look, shield ban, round decision, no freeze, humanize at the round start, round-end log).
- `client/tf_zombie_selftest.cpp` (`tf_zombie_selftest`), `server/tf_zombie_test.cpp` (`tf_test_zombie match | look`), both test build only.

Changed:
- `game_shared/tf_game_mode.{h,cpp}`: `Mode::Zombie` 6, `IsZombieSetting`, `MapAllowsZombie`, `Resolution::zombieRefused`, `Resolve`, `HasTeams`, `PlaysTeamRounds`, `Name`.
- `game_shared/tf_create_server.{h,cpp}`: `Mode::Zombie`, `GamePlay::Zombie` (Count 5), names, `MapFits`, `RoundsActive`, `IsRoundBased`, `ModeFor`, `kDefaultZombieRoundSeconds`, `DefaultRoundSeconds`.
- `game_shared/tf_map_vote.{h,cpp}`: `kMaxPlayOptions` 5, `CurrentPlay( "zombie" )`.
- `game_shared/tf_handshake.{h,cpp}`, `tf_server_list.cpp`, `server/tf_handshake_server.cpp`: key `sv_tf_zombie`, `Answer::zombie`, `DisplayName`, the change text; `GameplayFor( Zombie )` = Team rounds.
- `game_shared/tf_round_rules.{h,cpp}`: `Why::HumansInfected`, `Why::ZombiesEliminated` (appended) and their names.
- `game_shared/tf_teams.{h,cpp}`: `FromDisplayName` reads "Zombie" (Rebel slot) and "Human" (Special Force slot).
- `game_shared/tf_team_choice.cpp` (the Team / look row is active for Zombie), `tf_score_panel.cpp`, `tf_name_tags.cpp`, `tf_spectate_rules.cpp` (mode 6 shows the team frames, name tags and spectate rules of the team rounds).
- `game_shared/tf_vip_rules.{h,cpp}`: `kBanZombie`, `BanContextForMode( 6 )`, `BanContextIsZombie`, `kShieldClasses`, `BannedChoiceIn` (the loadout screen marks the shield only).
- `game_shared/bot/tf_bot_shieldcarry.{h,cpp}`: `ShieldBotsAllowed( ..., zombieMatch )`; `server/bot/tf_bot_manager.cpp`.
- `server/gamerules/tf_team_mode.{h,cpp}`: `SideName` virtual (the team name written), `PickSpot` protected; `tf_team_round_mode.{h,cpp}`: `FreezeSeconds()` hook (default the `mp_freezetime` clamp: unchanged); `tf_mode.cpp` (`Create`), `gamerules.cpp` (`BeginMap`, the refusal log).
- `server/player.{h,cpp}`: `m_tfLookTeam` (saved field); `server/tf_loadout_server.cpp` (`tf_zombie_server::ApplyLoadout` before the VIP ban); `server/game.cpp` (test registration).
- `client/scoreboard.cpp`: the two team rows are named Human / Zombie in a Zombie match; the wins column reads the side through `FromDisplayName`.
- `menu/tf_create_server_menu.cpp` (fifth entry, round-time default 3:00 for Zombie with a typed time winning, the Team row labelled Look, the shield ban context), `menu/tf_vote_menu.cpp` (five tiles, the Zombie line), `menu/tf_join_server_menu.cpp` (the mode filter entry), `menu/tf_loadout_menu.{h,cpp}` ("Not in Zombie").
- `server/CMakeLists.txt`, `client/CMakeLists.txt`; `TACTICAL_FORCE.md` ("Zombie game play (P15ci.1)").

No weapon is added, so no FGD, catalogue, ballistics, back-weapon or ground row. `tf_version.h` is not touched. No database, no new environment variable.

## Deviations from the design (small, listed in the PR)

- The no-freeze rule is a `FreezeSeconds()` virtual on `CTeamRoundModeBase` (the design said `OnRoundPrepare` forces it): the freeze is read after `OnRoundPrepare`, so a hook is the clean way; `mp_freezetime` is still untouched.
- `DecideZombie` with nobody picked, the clock out and no human alive returns a Draw / `time-up` (the design said "else none", which would leave the round without an end when the last human dies of a fall).
- There is no in-game team menu in this build (a human picks his team in Create Server / Join Server), so "Choose your look" became the Create Server row label "Look" and the loadout-screen text.

## Test cases

Existing tests changed (confirmed by the human, Z35): `tf_create_server_selftest.cpp` (`GamePlay::Count == 5`, the name list adds "Zombie"), `tf_map_vote_selftest.cpp` (the full list and the one as_ map offer five plays, Zombie last; `kMaxPlayOptions == 5`, `PlayOptions( { "de_x" } ).back() == Zombie`).

New `tf_zombie_selftest` cases: `MapAllowsZombie` (12 names) and its agreement with `MapFits( Zombie )`; a zm_ map fits no other game play; `SideName`; the side numbers; `FromDisplayName` Zombie / Human; `DecideZombie` (every row: nobody, not picked and the clock running, clock with a human, picked with both sides, no human, no zombie, the clock with no human and zombies picked, the draw, `WhyName`); `FilterHumanLoadout` (shield cleared, gun kept, empty unchanged); `IsZombieSetting`; `Resolve` (de_, as_, cs_, zm_, fy_ refused, unprefixed refused, single-player downgraded, no prefix plays Zombie); `HasTeams` / `PlaysTeamRounds` / `KeepsBombSites`; the score panel and spectate rules for mode 6; Create Server (names, `ModeFromSaved`, `GamePlayFromSaved`, `IsRoundBased`, `RoundsActive`, `DefaultRoundSeconds` 180 / 150, `PlanGame` with a default, a typed and a bad time and an fy_ map, the team row for Create and Join); the vote (`CurrentPlay`, `kMaxPlayOptions`, `PlayOptions` with fy_ / zm_ / de_, `PickMaps`); the handshake (no key, 1, 0 / x / empty, the key name, `GameplayFor`, `DisplayName`, the server list filter and change text); the shield rules (bots, `BanContextForMode`, `BannedChoiceIn`, the shield class list inside the VIP ban list).

New server `tf_test_zombie match | look` (test build, in-game): `MatchOn` against the map and `tf_mode`, the resolution, the description, `sv_tf_zombie`, `sv_tf_gameplay`; every player on team 2, named Human, wearing the model and spawning on the spawn class of his look.

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE`)

Create Server with Zombie (3:00, its map list); a Zombie round with bots on de_dust2_cz and as_oilrig (both looks, the mission off, a shield removed, Humans win at the clock); the vote offering Zombie; a real-build smoke run (`+tf_mode zombie`) and an unchanged single-player smoke run. Paths are in the PR.

## Results (2026-12-24)

Test build, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, scratch `TF_LOADOUT_DIR` (`.tools\loadout-zm`, a profile with a Ballistic Shield Primary), own dist in `D:\big-projects\hl-p15cg6`, 1600x900. cfgs and logs are in `evidence/`.

- **Self-tests** (`evidence/selftests.txt`): `tf_zombie_selftest` 62 passed 0 failed; `tf_create_server_selftest` 111; `tf_map_vote_selftest` 82; `tf_mode_selftest` 267; `tf_handshake_selftest` 29; `tf_server_list_selftest` 39;
  `tf_team_choice_selftest` 30; `tf_ghost_selftest` 112; `tf_bot_selftest` 1300; `tf_vip_selftest` 72; `tf_hud_selftest` 239; `tf_nametags_selftest` 119; `tf_playermarks_selftest` 76; `tf_spectate_selftest` 43;
  `tf_intermission_selftest` 18; `tf_loadout_selftest` 355; `tf_locked_rules_selftest` 37; `tf_map_capacity_selftest` 27; `tf_version_selftest` 33; `tf_killcam_selftest` 307; `tf_shield_selftest` 79; navmesh 233, nav 184, nav danger 66:
  all 0 failed. `tf_weapons_selftest` 1301 passed, 4 failed: the same four P13l / P13p missing-file cases fail on the P15cf.11 baseline log (they depend on the scratch install), unchanged by this task.
- **Create Server** (`shots/create-server-*.jpg`, `create-server-lines.txt`): the game play list has five entries (Zombie last); Zombie selected shows Round time 3:00, Rounds, the row labelled Look, and the map list of de_ / cs_ / as_ / zm_ maps
  (`TFCREATE state ... play="Zombie" mode=zombie ... roundtime=3:00`). A typed 4:00 survives Default -> Zombie; Default shows 2:30 again, Zombie 3:00 again. The loadout screen opened from the Zombie form marks the Ballistic Shield "not in Zombie"
  (`loadout-screen-shield-not-in-zombie.jpg`, `TFCREATE loadouts ban=zombie`).
- **Zombie round on de_dust2_cz** (`run-zm-a-dust2.log`, `run-zm-c-looks.log`, `shots/zombie-*.jpg`): `TFZOMBIE match=on`, `TFGAMERULES mode=zombie`, `TFHANDSHAKE ... gameplay="Team rounds"`; host (Special Force look) and 4 bots: every player on team 2 named Human,
  Rebel-look bots wear terror and spawn on `info_player_deathmatch`, Special Force-look bots wear sas and spawn on `info_player_start` (`tf_test_zombie look` 25 passed 0 failed, `match` 6 passed); the HUD frames read HUM / ZOM, the Tab scoreboard lists Human and Zombie;
  `TFZOMBIE equip player=1 removed=weapon_ballisticshield` then `TFLOADOUT equip ... given=weapon_hkusp,weapon_knife` (the shield is gone, every round); no freeze (`TFROUND live ... t` at the start); the clock out gives
  `TFZOMBIE round-end winner=human why=time-up`, `TFROUND end winner=sf why=time-up`, `TFMISSION winner=sf success=1`, HUM 1 on the HUD, and the next round starts with `TFZOMBIE ... ` spawns.
- **as_oilrig** (`run-zm-b-as_oilrig-vote.log`): same round (the VIP is not drawn: no `TFVIP` line; no C4: no `TFROUND give-c4`, `kept-c4=0`), Humans win at the clock.
- **Vote** (`shots/vote-game-play-offers-zombie.jpg`, `TFVOTE begin ... plays=Default,Team Deathmatch,Free For All,Ghost,Zombie ... current=Zombie`; voting 5 gives `TFVOTE result stage=play winner=Zombie`; the map stage offers de_ / as_ maps).
- **Refusal and single-player**: `+tf_mode zombie +map fy_zmtest` (a copy of de_dust2_cz under an fy_ name) in multiplayer: `TFMODE zombie refused map=fy_zmtest reason=prefix`, plays team rounds, `TFZOMBIE match=off` (`run-zm-d-refused-fy.log`);
  single-player `+tf_mode zombie`: `TFMODE singleplayer: zombie is multiplayer only, using classic`, `match=off` (`run-zm-e-singleplayer.log`).
- **Real build** (`BUILD_KIND` game): `+maxplayers 8 +tf_mode zombie +tf_bot_quota_mode fill +tf_bot_quota 6 +map de_dust2_cz` for 150 s: quiet `engine.log` (60 lines), `logcheck --quiet` OK, no Host_Error / Sys_Error (`smoke-real-zombie-engine.log`);
  single-player `scripts\smoke-map.bat de_dust2_cz 40`: logcheck OK (`smoke-real-sp.txt`).
- Not run: a second human client joining the Zombie server (the handshake, the server list filter and the change text are covered by `tf_handshake_selftest` / `tf_zombie_selftest`; the server publishes `sv_tf_zombie 1` and `sv_tf_gameplay "Team rounds"`, checked by `tf_test_zombie match`).
