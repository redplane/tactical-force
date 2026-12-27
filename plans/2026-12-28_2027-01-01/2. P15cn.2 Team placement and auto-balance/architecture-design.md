# P15cn.2: Team placement and auto-balance: architecture design

- **Task:** `2. P15cn.2 Team placement and auto-balance`, feature F2 (P15cn.2); goal Q5 to Q9, Q11 to Q14.
- **Depends on:** `1. P15cn.1 Team stage in the end-of-match vote` (the Team stage, `tf_team_vote::Voter` with pick and order, `FinishTeam`, the
  Show "Your team" hook).
- **Branches:** fork `tf/p15cn2-team-balance` from the `tf-base-N` that contains P15cn.1; hl `features/p15cn2-team-balance`.
- **Status: ready** (after P15cn.1). No existing test changes.
- **Author:** architect agent, 2026-12-27. No production code.

## Goal

When the Team stage closes, decide one team for every connected human (voters keep their pick unless the teams, humans and bots counted together,
would differ by more than 1; then the last voters of the bigger team move), show it on the Show screen, carry it across the level change, and
give each returning human that team at his first spawn on the voted map, for that map only.

## Findings (code, `tf-base-392` + P15cn.1)

- `CTeamModeBase::AssignTeam` (`server/gamerules/tf_team_mode.cpp:71`) is the single first-spawn placement for Default (bomb, VIP, team rounds),
  Team Deathmatch and Ghost; it counts with `CountTeams( except, counts )` (also used by the auto branch of `RequestTeam`, i.e. the bots).
- Bots are dropped by the engine at every level change and re-added by the quota from about 2 s after the level start with
  `RequestTeam( pl, tf_bot_join_team, "bot" )` (`tf_bot_manager::Add`, `LevelStart`). A human's slot and user id survive `changelevel`
  (engine `SV_New_f`). The server DLL stays loaded, so namespace statics survive the level change (`g_expectedBack` already relies on it).
- `InstallGameRules` (`server/gamerules/gamerules.cpp:469`) resolves the mode (`tf_game_mode::Resolution`) and calls the per-map
  `BeginMap` hooks (ghost, zombie, weather) before any player spawns.
- `tf_bot_join_team` (`any` / `rebel` / `sf`) is parsed by `tf_bot::ParseTeamArg` (`game_shared/bot/tf_bot_profile.h`).
- `tf_bot::kReturnWindow` = 60 s is the time the quota waits for the humans of the last level to come back.

## Decisions

| # | Decision |
|---|---|
| D2.1 | **The rule is pure** (`tf_team_vote::Decide`, `game_shared/tf_team_vote.cpp`), input = the humans connected at the Team close (`Voter`: slot, user id, pick, order), the number of bots connected then, the bot force from `tf_bot_join_team`, and a seed. Steps: (1) every voter (Rebel / SF pick) on his pick, why `Voted`; (2) bots: forced -> all on the forced team; Any -> one by one on the smaller team, a tie to Rebel (exactly `tf_teams::AutoAssign`, what the quota does on the new map); (3) non-voters (no pick or Random) in a seeded shuffle, each on the smaller team, a tie by a seeded coin, why `Random`; (4) while the teams differ by more than 1: from the bigger team, the voter (why `Voted`) with the highest `order` (the latest final pick; a tie by the higher slot) moves to the other team, why `Moved`; when the bigger team has no such voter (only forced bots there) the loop stops with `unbalanced = true` (goal Q13: the host's bot setting wins). Balanced = `|rebels - sf| <= 1` (`Balanced`). Ghost uses the same rule (Rebel = ghost). The seed comes from `RANDOM_LONG`, the generator is the same small LCG as `PickMaps`, so a seed reproduces a decision. |
| D2.2 | **When:** in `FinishTeam()` (P15cn.1) right after the picks are logged. Log `TFTEAMVOTE decide humans=<n> bots=<n> force=<any|rebel|sf> rebels=<n> sf=<n> botsRebel=<n> botsSf=<n> moved=<n> unbalanced=<0|1>` and per human `TFTEAMVOTE place player=<slot> userid=<u> pick=<none|rebel|sf|random> team=<rebel|sf> why=<voted|random|moved>`. A human whose HUD was not ready at the close is not in the decision (he is placed as a late joiner). |
| D2.3 | **Show screen:** `YourTeamLabel( idx )` (P15cn.1 hook) returns `tf_team_vote::TeamLabel( placement.team, ghost )` for a human in the decision (matched by slot and user id), so every voter and non-voter sees "Your team: X", including a move; a human not in the decision sees no line. |
| D2.4 | **Handoff:** `tf_map_vote_server::Outcome` gains `tf_team_vote_server::Plan teamPlan` (map = the voted map, `ghost`, one `Entry` per placed human; empty when no Team stage ran). `CHalfLifeMultiplay::Think` calls `tf_team_vote_server::Commit( out.teamPlan )` just before `ChangeLevel( ... )` when the plan is not empty (`TFTEAMVOTE commit map=<m> entries=<n>`). `ChangeLevel`'s signature is unchanged. The plan is process memory in `server/tf_team_vote_server.cpp` (several players, slot + user id keys: a cvar like `tf_weather_vote` would need its own text format for no gain). If the host stops the vote by changing the map by hand, the vote never finishes and nothing is committed. |
| D2.5 | **Activation (next map only):** `tf_team_vote_server::BeginMap( res, multiplayer )` is called in `InstallGameRules` after `tf_weather_server::BeginMap`. A pending plan becomes the **active** plan only when multiplayer, `gpGlobals->mapname` equals the plan's map (letter case ignored) and `tf_team_vote::StageApplies( res )`; otherwise it is dropped (`TFTEAMVOTE plan dropped why=<singleplayer|other-map|no-teams> plan=<m> map=<m>`). Either way the pending plan is cleared, and the previous active plan is always cleared at a new map load, so the map after the voted one uses the menu team choice again (goal Q11). `TFTEAMVOTE plan active map=<m> entries=<n>`. |
| D2.6 | **Apply:** in `CTeamModeBase::AssignTeam`, before the `_tfteam` preference, a human (not `FL_FAKECLIENT`) asks `tf_team_vote_server::PlannedTeam( pl, team, why )`: the entry whose slot is `pl->entindex()` **and** whose user id is `GETPLAYERUSERID( pl->edict())`, not yet applied and not gone; it is marked applied. The team is applied with reason `vote` / `vote-random` / `vote-moved` (`tf_team_vote::AssignWhy`); the existing `TFTEAM assign ... why=<reason>` line carries it, plus `TFTEAMVOTE apply player=<slot> userid=<u> team=<t> why=<voted|random|moved>`. The team then holds for the whole match (no team change exists between rounds today; nothing else to do). Zombie and FFA override `AssignTeam` and never see a plan (D2.5). A human with no entry (late joiner, new player, a different user id in the slot) is placed exactly as today: `_tfteam` choice with no balance check (goal Q12), else the smaller team. |
| D2.7 | **Reservation (so early bots stay fair):** the quota adds bots about 2 s into the map, often before slower humans have loaded. `CTeamModeBase::CountTeams` adds `tf_team_vote_server::AddReserved( except, counts )`: each active entry not yet applied and not gone counts on its team while `tf_team_vote::Reserving( now - levelStart )` (`kReserveSeconds` = 60 s = `tf_bot::kReturnWindow`). So a bot (and an Auto late joiner) joins the team that is smaller once the voters are back, reproducing the decision instead of filling the voters' slots. An entry is gone when its player disconnects (`OnDisconnect`, from `ClientDisconnect`) or when its slot holds a player with another user id. When the window ends with entries never applied: `TFTEAMVOTE reserve end missing=<n>` once; nobody already placed is moved (goal Q9). |
| D2.8 | **Bots:** never vote, never get an entry; on the new map they are placed by the quota as today (forced team, else the smaller team, with D2.7's reservation). A quota change on the new map moves nobody. |
| D2.9 | **SP:** no vote, so no plan; a pending plan met by a single-player map load is dropped (D2.5). The SP/MP parity rule does not apply: the vote and the teams are multiplayer only (goal, "Single-player is unaffected"). |

## Database changes

None.

## API changes

| Kind | Name | New / changed | Contract |
|---|---|---|---|
| Server log | `TFTEAMVOTE` | new | D2.2, D2.4, D2.5, D2.6, D2.7 |
| Server log | `TFTEAM assign ... why=` | changed values | adds `vote`, `vote-random`, `vote-moved` |
| User message | `TFVote` (Show) | per-player suffix now filled | `"^<team label>"` (P15cn.1 format) |
| Test command | `tf_test_teamvote` | new (test build) | below |

## Environment variables

None.

## Tests to define

All in the test build.

- `client/tf_team_vote_selftest.cpp`, new functions:
  - `TestDecideKeepsVotes()`: 4 voters Rebel + 4 bots (Any) -> 4 v 4, `moved 0`, `botsSf 4`; 2 Rebel + 2 SF voters + 1 non-voter + 1 bot -> balanced, voters kept.
  - `TestDecideMovesLatest()`: 6 voters Rebel + 2 bots -> 4 v 4, exactly the 2 highest `order` moved; 3 voters Rebel, 0 bots -> 2 v 1, the latest moved; 2 voters the same team, 0 bots -> 1 v 1; 5 voters Rebel -> 3 v 2 (odd total, difference 1 accepted), the 2 latest moved; equal `order` broken by the higher slot; the move uses `order`, not slot (slots in reverse order of picks).
  - `TestDecideForcedBots()`: `force Rebel`, 2 bots, 2 voters Rebel -> both moved, 2 v 2; `force SF`, 3 bots, 1 voter SF -> 1 moved, 3 v 1, `unbalanced true`; forced bots never change team in the result.
  - `TestDecideNonVoters()`: Random picks and no picks get why `Random` and are never moved; 3 non-voters + 1 Rebel voter -> balanced; the same seed gives the same placement; over seeds 1..64 a tie case puts the first non-voter on both teams at least once; no humans -> empty placements, bot counts only; no humans, no bots -> 0 v 0.
  - `TestBalanced()`: `Balanced( 3, 2 )`, `( 2, 2 )` true, `( 4, 2 )`, `( 0, 2 )` false.
  - `TestReservation()`: `Reserving( 0 )`, `( 59.9 )` true, `( 60 )`, `( 600 )` false; `kReserveSeconds == tf_bot::kReturnWindow`; `FromBotTeamArg` for Auto / Rebel / SpecialForce; `WhyLogName`, `AssignWhy`.
- `server/tf_team_vote_server.cpp`, `tf_test_teamvote` (prints `TFTEAMVOTETEST <stage>: ok|FAIL <what>` and a summary):
  - `status`: pending / active plan, map, entries (slot, user id, team, why, applied, gone), seconds of reservation left.
  - `check <slot> <rebel|sf> <voted|random|moved|none>`: the player's team now and how his entry was applied (`none` = no entry, placed as today).
  - `counts`: `CountTeams` with and without the reservation (`rebel=<n> sf=<n> reserved=<n>`).
  - `balance`: the current teams differ by at most 1 (ok / FAIL with the counts).
  - `plan_fake <map> <slot>:<rebel|sf>:<voted|random|moved> ...`: commits a plan without a vote (user id taken from the connected player in the slot), for the other-map, single-player and P15cn.3 evidence.
- `tf_test_mapvote check team ...` (P15cn.1) is reused for the picks.

### Existing tests that must change

None. (`tf_test_teamchoice quota` and `pref` keep their meaning: with no active plan `CountTeams` is unchanged.)

## Files to create / change (fork `redplane/PrimeXT`)

| File | Change |
|---|---|
| `game_shared/tf_team_vote.{h,cpp}` | `BotForce`, `Why`, `Placement`, `Decision`, `Decide`, `Balanced`, `kReserveSeconds`, `Reserving`, `FromBotTeamArg`, `WhyLogName`, `AssignWhy` |
| `server/tf_team_vote_server.{h,cpp}` (new) | `Plan`, `Entry`, `Commit`, `BeginMap`, `PlannedTeam`, `AddReserved`, `OnDisconnect`, `Frame` (reservation end), dev `tf_test_teamvote` |
| `server/tf_map_vote_server.{h,cpp}` | `FinishTeam` calls `Decide`, keeps the decision, `YourTeamLabel`, `Outcome::teamPlan` |
| `server/gamerules/multiplay_gamerules.cpp` | `Commit` before `ChangeLevel`; `tf_team_vote_server::Frame()` in `Think` |
| `server/gamerules/gamerules.cpp` | `tf_team_vote_server::BeginMap( res, bMultiplayer )` in `InstallGameRules` |
| `server/gamerules/tf_team_mode.cpp` | `AssignTeam` plan branch; `CountTeams` reservation |
| `server/client.cpp` | `ClientDisconnect` -> `tf_team_vote_server::OnDisconnect` |
| `server/game.cpp` | register `tf_test_teamvote` (test build) |
| `server/CMakeLists.txt` | `tf_team_vote_server.cpp` |
| `client/tf_team_vote_selftest.cpp` | new cases |
| `TACTICAL_FORCE.md` | "End-of-match vote": placement, balance, the handoff, the reservation, the logs |

## Contract

```cpp
namespace tf_team_vote {
enum class BotForce : unsigned char { Any = 0, Rebel, SpecialForce };
enum class Why : unsigned char { Voted = 0, Random, Moved };
struct Placement { int slot; int userId; Pick pick; tf_teams::Team team; Why why; };
struct Decision { std::vector<Placement> humans; int rebels, specialForce, botsRebel, botsSf, moved; bool unbalanced; };
Decision Decide( const std::vector<Voter> &humans, int bots, BotForce force, unsigned seed );
bool Balanced( int rebels, int specialForce );               // |a - b| <= 1
constexpr float kReserveSeconds = 60.0f;                     // == tf_bot::kReturnWindow (pinned by the self-test)
bool Reserving( float sinceLevelStart );                     // sinceLevelStart < kReserveSeconds
BotForce FromBotTeamArg( tf_bot::TeamArg a );
const char *WhyLogName( Why w );                             // "voted", "random", "moved"
const char *AssignWhy( Why w );                              // "vote", "vote-random", "vote-moved"
}
namespace tf_team_vote_server {
struct Entry { int slot; int userId; tf_teams::Team team; tf_team_vote::Why why; tf_team_vote::Pick pick; bool applied, gone; };
struct Plan { std::string map; bool ghost = false; std::vector<Entry> entries; };
void Commit( const Plan &p );                                               // replaces any pending plan
void BeginMap( const tf_game_mode::Resolution &res, bool multiplayer );     // activate or drop; clears pending and the old active plan
bool PlannedTeam( CBasePlayer *pl, tf_teams::Team &team, tf_team_vote::Why &why );
void AddReserved( CBasePlayer *except, int counts[3] );
void OnDisconnect( CBasePlayer *pl );
void Frame( void );                                                         // CHalfLifeMultiplay::Think
}
// tf_map_vote_server::Outcome gains: tf_team_vote_server::Plan teamPlan;
```

## Evidence plan

Test build, `run.bat` 1600x900, `TF_LOADOUT_DIR` scratch, agent dist / worktree, listen host + a second client instance, bots by
`tf_bot_quota`; matches ended with `tf_test_mapvote start`; picks by `tf_dev_mapvote_script` / `tf_test_mapvote vote_as`.

1. **Default, nobody moved:** de_ map, quota 2, both humans vote Rebel -> `decide ... moved=0`, Show "Your team: Rebel" on both (screenshots);
   new map: `TFTEAM assign ... why=vote` for both, the bots join Special Force, `tf_test_teamvote balance` ok; after the next round the teams are the same.
2. **Team Deathmatch, a move:** quota 0, both vote Rebel, the host picks last -> the host is `moved`, his Show line reads "Your team: Special
   Force"; new map `why=vote-moved`.
3. **Ghost, forced bots:** `tf_bot_join_team rebel`, quota 2, both humans vote Rebel -> both moved to Special Force (2 ghost bots v 2 human hunters);
   one human on Random in a second run -> `why=random`.
4. **Voter who does not come back:** the second client quits during the level change -> the bots join with the reservation (`counts`), then
   `reserve end missing=1`; nobody already placed moves.
5. **Late joiner / new player** on the voted map (a client reconnecting gets a new user id) -> `why=choice` or `auto`, no balance (Q12).
6. **Next map only:** on the voted map end the match and vote Free For All (no Team stage) or let the host `changelevel` -> no `why=vote` line,
   `TFTEAM assign ... why=choice|auto`.
7. **Plan safety:** `tf_test_teamvote plan_fake de_dust2 ...` then `changelevel cs_office` -> `plan dropped why=other-map`; `plan_fake` then a
   single-player `map` -> `plan dropped why=singleplayer`, single-player unchanged.
8. Free For All and Zombie wins: no `TFTEAMVOTE decide`, no plan.
9. `tf_team_vote_selftest` and `tf_map_vote_selftest`: 0 failed. Real-build smoke run.

## Done when

The self-tests and `tf_test_teamvote` checks pass, the evidence above matches (including P15cn.1's "Your team" line), both builds succeed,
`TACTICAL_FORCE.md` is updated; fork PR merged and tagged, hl gitlink PR merged.
