# P15ci.1: The Zombie game play (mode, sides, looks, menus): architecture design

- **Task:** P15ci.1 (`plans/2026-12-21_2026-12-25/p15ci1-zombie-game-play/`), the human's request of 2026-12-24 (`../architecture.md`, P15ci).
- **Depends on:** none. P15ci.2 to P15ci.6 build on `tf_zombie_server::MatchOn`, `IsZombie`, `IsHuman`, `LookTeam`.
- **Branches:** fork `tf/p15ci1-zombie-game-play` from the latest `tf-base-N` (347 today); hl `features/p15ci1-zombie-game-play`.
- **Status: ready.** Z1-Z9 and Z25 approved as recommended and the three existing self-test changes confirmed (Z35) by the human, 2026-12-24.
- **Author:** architect agent, 2026-12-24. Code read at fork `2e89c58b` (`tf-base-347`). No production code.

## Goal

A fifth game play, Zombie, offered by Create Server and the vote, that runs a new round mode with two sides (Human, Zombie) mapped on the two team
numbers, human looks from the joined team, the map mission off and no shields; playable end to end with humans only (the clock ends the round).

## Decisions

| # | Decision |
|---|---|
| D1.1 | **A mode, not an overlay.** `tf_game_mode::Mode::Zombie = 6` (TFMode wire value 6), word `zombie` (`FromSetting`, letter case and spaces ignored), by setting only, never by prefix. `Resolve( "zombie", map, mp )`: multiplayer and `tf_zombie_rules::MapAllowsZombie( map )` -> `Zombie`; a map that does not fit -> the prefix resolution plus `zombieRefused = true` (log `TFMODE zombie refused map=<map> reason=prefix`); single-player -> Classic with `spDowngraded`. `HasTeams( Zombie )` and `PlaysTeamRounds( Zombie )` true; `KeepsBombSites( Zombie )` false. |
| D1.2 | **Map rule (Z2):** `MapAllowsZombie` = de_, cs_, as_, zm_ prefixes, letter case ignored; `tf_create_server::MapFits( Zombie, map )` uses it (a self-test pins the agreement). |
| D1.3 | **Create Server:** `GamePlay::Zombie` (after Ghost, before `Count`), name "Zombie", `Mode::Zombie` ("zombie"), `IsRoundBased( Zombie )` true, `RoundsActive( Mode::Zombie, map )` = `MapAllowsZombie`; `kDefaultZombieRoundSeconds` 180 (Z5) is the round-time field's default when Zombie is picked (a typed time wins); `PlanGame` sends the round settings with `tf_mode zombie`. Description "Rounds: survive the zombies until the clock runs out". The loadout screen's ban marking treats Zombie as "no shield" (`BanContextForCreate`). |
| D1.4 | **Vote:** `kMaxPlayOptions` 5; `PlayOptions` adds Zombie (enum order, last) when a fitting map is installed; `CurrentPlay( "zombie" )` -> Zombie; the map stage uses `MapFits( Zombie )` (current map first when it fits). |
| D1.5 | **Handshake:** `sv_tf_gameplay` publishes "Team rounds" (`GameplayFor( Zombie )` -> `TeamRounds`, so an older menu still lists the server) plus a new optional key `sv_tf_zombie` "1"; `Answer::zombie`; `DisplayName` -> "Zombie" when `zombie`, else as today; the server list filter gains "Zombie". `kFormat` stays 1. |
| D1.6 | **Sides on the team numbers.** `tf_zombie_rules::kHumanTeam` = 2 (the Special Force slot), `kZombieTeam` = 1 (the Rebel slot). In a Zombie match `m_tfTeam` is the side; every team-aware system (relationship, damage, radar, tags, scoreboard, spectate, bots) works unchanged. Display names "Human" / "Zombie" (`SideName`), written to `m_szTeamName` and the TeamInfo / ScoreInfo messages by the mode. |
| D1.7 | **The look team.** New `CBasePlayer::m_tfLookTeam` (`tf_teams::Team`, Rebel or Special Force). In a Zombie match `RequestTeam( pl, arg, why )` sets the look (arg 1 Rebel, 2 Special Force, 0 auto: `tf_teams::AutoAssign` over the look counts) and puts the player on the Human side (a spectator joins the next round as a human, base rule). `PlayerModelKey`: a human -> `tf_teams::ModelKey( look )` (P15ci.2 adds the zombie key). `GetPlayerSpawnSpot`: `tf_teams::SpawnClass( look )` with the base spot rules (P15cg.5 telefrag check kept) (Z9). The in-game team menu keeps the two buttons; its title in a Zombie match reads "Choose your look". |
| D1.8 | **Round mode.** `CZombieMode : CTeamRoundModeBase`; `MatchKind` "zombie"; freeze time 0 (`OnRoundPrepare` forces the round's freeze to 0 without touching `mp_freezetime`); `OnRoundPlayer` moves every player on a side to Human and clears zombie state (P15ci.2 `Humanize`); `GetMissionFacts`: no mission; `KeepsBombSites` false; no C4 (`OnRoundSpawned` does nothing), no VIP. `DecideRound` = `tf_zombie_rules::DecideZombie` (D1.9). |
| D1.9 | **Round decision (pure, Z7).** `DecideZombie( const ZombieCounts &c, bool clockExpired )`: no player on the Human side and nobody selected -> none; `selected` and `humansAlive == 0` -> Zombie / `HumansInfected`; `selected` and `zombiesAlive == 0` -> Human / `ZombiesEliminated`; `clockExpired` with a human alive -> Human / `TimeUp` (a Human win, unlike the team-round draw); else none. In this task `selected` is always false, so only the clock decides. `tf_round_rules::Why` gains `HumansInfected` and `ZombiesEliminated` (appended); `Winner::Rebel` / `SpecialForce` carry Zombie / Human (D1.6). |
| D1.10 | **No shields (Z25).** `CZombieMode::WeaponBanned`: the shield class for everybody, every non-melee weapon for a zombie (P15ci.2 uses it); `tf_zombie_rules::FilterHumanLoadout` clears a shield Primary (reuses the P15cg.4 shape of `FilterSpecialForceLoadout`), applied in `tf_loadout_server` before the spawn equip, logged `TFZOMBIE equip player=<n> removed=<classes>`; `tf_bot::ShieldBotsAllowed( ..., zombieMatch )` false. |
| D1.11 | **Server flag.** `tf_zombie_server::BeginMap( res )` from `InstallGameRules`; `MatchOn()`; `IsHuman( pl )`, `IsZombie( pl )` (P15ci.2 sets it), `LookTeam( pl )`. `GetGameDescription` "Tactical Force - Zombie". Log `TFZOMBIE match=on map=<map>` / `match=off`. |
| D1.12 | **Client.** TFMode 6: the round HUD (clock, the top-centre score) as team rounds with the names Human / Zombie (from TeamInfo); the scoreboard rows by side. No version change. |
| D1.13 | **Docs.** CLAUDE.md "Maps per game play" adds Zombie (de_, cs_, as_, zm_) and "five game plays"; `TACTICAL_FORCE.md` gets "Zombie game play (P15ci)"; the memory note on the game plays is the human's to update. |

## Database changes / API changes / Environment variables

None. The existing server setting `tf_mode` gains the word `zombie`.

## Contract

```cpp
// game_shared/tf_game_mode.h
enum class Mode : unsigned char { ..., VipAssassination = 5, Zombie = 6 };
struct Resolution { ...; bool zombieRefused = false; };	// appended
bool IsZombieSetting( const char *value );

// game_shared/tf_create_server.h
enum class Mode : unsigned char { Default = 0, TeamDeathmatch, FreeForAll, Ghost, Zombie };
enum class GamePlay : unsigned char { Default = 0, TeamDeathmatch, FreeForAll, Ghost, Zombie, Count };
constexpr int kDefaultZombieRoundSeconds = 180;
int DefaultRoundSeconds( GamePlay g );		// Zombie 180, every other round play kDefaultRoundSeconds

// game_shared/tf_map_vote.h
constexpr int kMaxPlayOptions = 5;

// game_shared/tf_handshake.h
constexpr const char *kZombieKey = "sv_tf_zombie";
struct Answer { ...; bool zombie = false; };

// game_shared/tf_round_rules.h
enum class Why : unsigned char { ..., VipNotEscaped, HumansInfected, ZombiesEliminated };

// game_shared/tf_zombie_rules.h (new, pure, both DLLs)
namespace tf_zombie_rules
{
constexpr int kZombieTeam = 1, kHumanTeam = 2;			// tf_teams::Team numbers
bool MapAllowsZombie( const char *map );			// de_ cs_ as_ zm_, letter case ignored; nullptr / "" false
const char *SideName( int team );				// 1 "Zombie", 2 "Human", else ""
struct ZombieCounts { int humans, humansAlive, zombies, zombiesAlive; bool selected; };
tf_round_rules::Decision DecideZombie( const ZombieCounts &c, bool clockExpired );
int FilterHumanLoadout( tf_loadout_choice::Loadout &l );	// clears a shield Primary; returns slots cleared (0 / 1)
}

// server/player.h
tf_teams::Team m_tfLookTeam;	// P15ci.1: the look (model, spawn points) a player chose; Unassigned outside a Zombie match

// server/gamerules/tf_zombie_mode.h (new)
class CZombieMode : public CTeamRoundModeBase { /* Kind, GetGameDescription, RequestTeam, AssignTeam, PlayerModelKey, GetPlayerSpawnSpot,
	WeaponBanned, GetMissionFacts, DecideRound, MatchKind, OnRoundPrepare, OnRoundPlayer */ };

// server/tf_zombie_server.h (new)
namespace tf_zombie_server
{
void BeginMap( const tf_game_mode::Resolution &res );
bool MatchOn( void );
bool IsHuman( const CBasePlayer *pl );		// MatchOn, on the Human side
bool IsZombie( const CBasePlayer *pl );		// MatchOn, on the Zombie side (P15ci.2 makes it reachable)
tf_teams::Team LookTeam( const CBasePlayer *pl );
const char *GameDescription( void );
}
```

## Files to create / change (fork)

- New: `game_shared/tf_zombie_rules.{h,cpp}` (client and server lists), `server/gamerules/tf_zombie_mode.{h,cpp}`, `server/tf_zombie_server.{h,cpp}`,
  `client/tf_zombie_selftest.cpp` (command `tf_zombie_selftest`, registered in `client/hud.cpp`), `server/tf_zombie_test.cpp` (`tf_test_zombie`).
- `game_shared/tf_game_mode.{h,cpp}`, `tf_create_server.{h,cpp}`, `tf_map_vote.{h,cpp}`, `tf_handshake.{h,cpp}`, `tf_server_list.cpp`,
  `tf_round_rules.{h,cpp}` (Why names), `tf_vip_rules.cpp` (`BanContextForCreate`), `server/gamerules/tf_mode.cpp` (`Create`),
  `server/gamerules/gamerules.cpp` (`BeginMap`, description), `server/player.{h,cpp}` (`m_tfLookTeam`), `server/tf_loadout_server.cpp`,
  `server/tf_handshake_server.cpp`, `server/bot/tf_bot_manager.cpp` (`ShieldsOn`), `game_shared/bot/tf_bot_shieldcarry.{h,cpp}` (argument).
- `menu/tf_create_server_menu.cpp`, `menu/tf_vote_menu.cpp`, `menu/tf_join_server_menu.cpp`; client team menu title; `TACTICAL_FORCE.md`.
- hl: `CLAUDE.md` (maps per game play, five game plays), gitlink bump, plan, evidence.

## Tests to define

Client self-tests (test build, pure):
- `tf_zombie_selftest` (new): `TestMapAllowsZombie` (de_dust2_cz, CS_office, as_oilrig, zm_x yes; fy_, aim_, crossfire, tf_arena, "", nullptr no) and
  its agreement with `MapFits( Zombie )` over 12 names; `TestSideName`; `TestDecideZombie` (every row of D1.9: nobody, not selected + clock,
  selected + no human, selected + no zombie, clock with a human, clock with no human -> Zombie first); `TestFilterHumanLoadout` (shield cleared,
  every other slot kept, a loadout without a shield unchanged).
- `tf_create_server_selftest`: five names; `GamePlayFromSaved( "zombie" )`; `TestMapFits` Zombie rows; `PlanGame` Zombie sends `tf_mode zombie`;
  `DefaultRoundSeconds( Zombie )` 180.
- `tf_map_vote_selftest`: `CurrentPlay( "zombie" / "ZOMBIE" / " zombie " )`, Zombie not offered with only fy_ maps; `PickMaps( Zombie, ... )`.
- `tf_mode_selftest`: `IsZombieSetting`; `Resolve( "zombie", "de_x", true )` -> Zombie; `fy_x` -> Elimination, `zombieRefused`; single-player ->
  Classic, `spDowngraded`; `HasTeams` / `PlaysTeamRounds` / `KeepsBombSites` for Zombie.
- `tf_handshake_selftest`: no `sv_tf_zombie` -> false; "1" -> `DisplayName` "Zombie"; `GameplayFor( Zombie )` TeamRounds.

Server in-game test (test build) `tf_test_zombie match`: `MatchOn`, the resolution, every player's side and look, the description; `tf_test_zombie
look`: a Rebel-look and a Special Force-look player are both on team 2, wear terror / sas, spawn on their look's spawn class.

**Existing tests that must change (confirmed by the human 2026-12-24, Z35):**

| Test | Today | Change |
|---|---|---|
| `client/tf_create_server_selftest.cpp:170` | `(int)GamePlay::Count == 4`, four names | `== 5`, the name loop includes "Zombie" |
| `client/tf_map_vote_selftest.cpp:79` | full list -> Default, TDM, FFA, Ghost | -> Default, TDM, FFA, Ghost, Zombie |
| `client/tf_map_vote_selftest.cpp:85` | one as_ map -> 4 plays | -> 5 plays |
| `client/tf_map_vote_selftest.cpp:161` | `kMaxPlayOptions == 4`, `PlayOptions( { "de_x" } ).back() == Ghost` | `== 5`, `.back() == Zombie` |

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch)

1. Create Server screenshots: Zombie selected, its map list, the round time 3:00.
2. A Zombie round with bots on de_dust2_cz (`.pwf`) and as_oilrig: `TFZOMBIE match=on`, every player on Human with both looks (screenshot of a
   Rebel-look and a Special Force-look human side by side, scoreboard "Human"), no C4 / VIP, a shield in the scratch loadout removed
   (`TFZOMBIE equip`), the round ending at the clock with `winner=human why=time-up`.
3. The vote offering Zombie (`TFVOTE` line, screenshot).
4. Real-build smoke `+tf_mode zombie +map de_dust2_cz` (quiet `engine.log`, no Host_Error); single-player smoke unchanged.

## Done when

Self-tests pass (with the confirmed changes); the evidence above; x64 real and test builds clean; smoke runs clean; CLAUDE.md and `TACTICAL_FORCE.md`
name the Zombie game play.
