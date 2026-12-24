# P15ci.5: Human bots in a Zombie match: architecture design

- **Task:** P15ci.5 (`plans/2026-12-21_2026-12-25/p15ci5-zombie-human-bots/`).
- **Depends on:** P15ci.3. Builds before P15ci.6 (both change `server/bot/tf_bot_brain.cpp`).
- **Branches:** fork `tf/p15ci5-zombie-human-bots` from P15ci.4's tag; hl `features/p15ci5-zombie-human-bots`.
- **Status: ready.** Z26-Z30 approved as recommended by the human, 2026-12-24.
- **Author:** architect agent, 2026-12-24. Code read at fork `2e89c58b` (`tf-base-347`). No production code.

## Goal

A Zombie-match layer for human-side bots: personality mapping and drift, a hunt-or-hold role per round, camp spots and groups during the countdown,
backing away from close zombies and a fire mode chosen by "grouped or alone".

## Findings

- `tf_bot::Personality { Normal, Rusher, Careful }`, drawn 60 / 20 / 20 % (`tf_bot_profile.h:28`); `CTfBot::m_personality` is a plain member read by
  roam, pause, attack-site, blind-fire and weapon-rating rules.
- `tf_bot::WantedMode( kind, band, supportedMask, roll )` (P15cf.4) and the mode switch machinery (`kModeSwitchRetry`, `IN_ALT1`) exist; a new
  "grouped" input selects the mode in a Zombie match instead of the band.
- SyPB node flag `kNodeZmHmCamp` (1 << 10) is parsed (`tf_nav_types.h:50`) and unused; the mesh spots (P15cb.3) carry cover / sniper / ideal flags.
- P15bb.5 spacing keeps hard / expert teammates 4 m apart in a fight; P15cf.5 crouches hard / expert bots at medium / long range.
- Bots know every enemy position (`KnowSource::Server`, Q-B12); a hunter therefore needs no search, only a choice of target (the nearest known zombie).

## Decisions

| # | Decision |
|---|---|
| D5.1 | **Personality names (Z26).** Display / log names in a Zombie match: Rusher "aggressive", Normal "neutral", Careful "defensive" (`ZombieTraitName`); the enum is unchanged. |
| D5.2 | **Hunt roll (Z27).** `HuntChance( p )` 0.8 / 0.5 / 0.2; `RollRole( p, roll )` -> Hunter / Holder at the end of the countdown (phase Countdown -> Live); a Holder whose group has no living human other than him rolls once more (`RerollAllowed`). Hunter: target = the nearest known living zombie by path (the brain's normal attack, `KnowSource::Server`); Holder: goal = the group spot, faces the group's open approach. |
| D5.3 | **Drift (Z28).** Per bot per match: `InfectedRounds` (counted once per round on infection); `DriftedTrait( p, infectedRounds )` -> Careful when p == Normal and infectedRounds >= `kDriftInfectedRounds` 2, else p. Applied to `m_personality` at the round start; reset on map change (the bot keeps its original trait in `m_basePersonality`). Log `TFBOTZ drift bot=<n> neutral->defensive rounds=<k>`. |
| D5.4 | **Camp spots and groups (Z29).** At the round start the server (`tf_bot_zombie_run`) builds candidates: waypoints with `kNodeZmHmCamp`; else mesh spots with the sniper or cover flag, scored by `CampSpotScore( heightAboveSpawnU, approaches, pathFromGroupU, countdownLeft )` (higher ground, fewer approaches (links into the spot's area within 6 m), reachable in the countdown at the run speed); groups of up to `kGroupMax` 4 human bots by nearest spawn, one spot per group (spots at least 6 m apart). A human player is never ordered, but counts for "grouped". Log `TFBOTZ group id=<g> bots=<ids> spot=<node|area> score=<s> source=<waypoint|mesh|none>`. |
| D5.5 | **Grouped (Z30).** `IsGrouped( matesWithin6m )` = >= `kGroupedMates` 2 other living humans within `kGroupRadiusM` 6 m. Spacing (4 m) unchanged. |
| D5.6 | **Back away (Z30).** `BackAway( nearestZombieU, ledgeBehind, zombieBehind )` true when a known zombie is closer than `kBackAwayM` 8 m and the step behind is floor (the P15cb drop check) with no zombie within 4 m behind; the bot moves away from the zombie at the run while aiming at it (no turning its back). A Holder does not leave its spot farther than 6 m; a Hunter backs away freely. |
| D5.7 | **Fire mode (Z30).** `ZombieModeWant( kind, grouped, supportedMask, roll )`: kind Rifle / Smg with modes: grouped -> auto (if supported); alone -> burst, else semi, else auto-only short bursts of 2-3 (the P15cf.4 `ModeWant` shape); Shotgun, Pistol, Marksman, Sniper -> `mode 0` (leave as today). Replaces `WantedMode` only in a Zombie match; the switch machinery is reused. |
| D5.7a | **Grenades at zombies (Z17, 2026-12-24).** No new throw rule: the existing bot grenade rules (`tf_bot_grenade`, P15cf.5 multipliers, the carry cap 2) already target enemies, and zombies are the enemy side, so human bots throw frags and flashbangs at zombies. The flashbang is chosen for its blind (its 15 HP is incidental, D3.6a of P15ci.3); the frag for damage. One Zombie-match guard: no throw when a human (bot or player) stands within the grenade's radius of the aim point (the frag hurts no human, D3.6, but a flashbang still blinds humans who see it). |
| D5.8 | **Infected bots** stop this layer at once (`IsHuman` false) and hand over to P15ci.6. |

## Database changes / API changes / Environment variables

None. Test-build cvar `tf_dev_bot_zombie_log 1` adds the per-tick `TFBOTZ` detail lines.

## Contract

```cpp
// game_shared/bot/tf_bot_zombie.h (new, pure, both DLLs)
namespace tf_bot
{
constexpr float kGroupRadiusM = 6.0f, kBackAwayM = 8.0f, kBackAwayClearBehindM = 4.0f;
constexpr int kGroupMax = 4, kGroupedMates = 2, kDriftInfectedRounds = 2;
enum class HumanRole : unsigned char { None = 0, Hunter, Holder };
const char *ZombieTraitName( Personality p );			// "neutral" "aggressive" "defensive"
float HuntChance( Personality p );				// 0.5 / 0.8 / 0.2
HumanRole RollRole( Personality p, float roll );		// roll < chance -> Hunter; NaN -> Holder
bool RerollAllowed( HumanRole r, int livingGroupMates, bool rerolled );
Personality DriftedTrait( Personality base, int infectedRounds );
float CampSpotScore( float heightAboveSpawnU, int approaches, float pathU, float countdownLeft, float runSpeed );	// < 0 = unreachable in time
bool IsGrouped( int matesWithinRadius );
bool BackAway( float nearestZombieU, bool floorBehind, bool zombieBehindWithin4m );
ModeWant ZombieModeWant( WeaponKind k, bool grouped, int supportedMask, float roll );
}

// server/bot/tf_bot.h (CTfBot adds)
tf_bot::Personality m_basePersonality;	tf_bot::HumanRole m_zRole; int m_zGroup; int m_zInfectedRounds; bool m_zRerolled;
void ZombieHumanThink( void );		// tf_bot_zombie_run.cpp: role, spot, back away, fire mode
```

## Files to create / change (fork)

- New: `game_shared/bot/tf_bot_zombie.{h,cpp}`, `server/bot/tf_bot_zombie_run.cpp`, `server/bot/tf_bot_zombie_server.h` (the groups and spots,
  built per round), `server/bot/tf_bot_zombie_test.cpp` (`tf_test_botzombie`).
- `server/bot/tf_bot.{h,cpp}`, `server/bot/tf_bot_brain.cpp` (call `ZombieHumanThink` before the normal goal choice when `IsHuman` in a Zombie
  match), `server/bot/tf_bot_tactics_run.cpp` (the mode want source), `server/bot/tf_bot_map.cpp` (camp nodes), `game_shared/nav/tf_nav_*` read-only
  (the node flag and the spots).
- Tests: `client/tf_bot_selftest.cpp` (new functions only). `TACTICAL_FORCE.md` "Bots in a Zombie match (P15ci)".

## Tests to define

Client `tf_bot_selftest` (pure, new tests only): `TestZombieHuntRoll` (each trait at roll 0, chance - eps, chance, 0.999, NaN); `TestZombieReroll`;
`TestZombieDrift` (Normal 0, 1, 2, 3 rounds; Rusher and Careful never change); `TestCampSpotScore` (higher better, fewer approaches better,
unreachable < 0, NaN inputs < 0); `TestIsGrouped`; `TestBackAway` (7.9 / 8.1 m, no floor, zombie behind); `TestZombieModeWant` (rifle with burst
alone -> burst, semi-only -> semi, auto-only -> short burst 2 / 3, grouped -> auto, auto unsupported -> leave; shotgun, pistol, sniper -> 0).

Server `tf_test_botzombie human` (test build, de_dust2_cz with `.pwf`): 8 bots; during the countdown every bot gets a group and a spot (or
`source=none`), 80 % of groups reach their spot by 0; roles logged at 0 with the right traits; a dev zombie placed 6 m from a bot -> it backs away;
a lone rifle bot switches to burst / semi, a grouped one to auto; drift after two infections. `TestNavSourcePriority` still passes.

Existing tests that must change: none.

## Evidence (test build)

1. `TFBOTZ group / role / mode / backaway / drift` lines from a full Zombie match with 8+ bots on de_dust2_cz (waypoints win: `TFNAV source=pwf`).
2. Screenshots of a bot group at its camp spot during the countdown and of a group firing on full auto.
3. Real-build smoke; single-player unchanged.

## Done when

Self-tests and `tf_test_botzombie human` pass; the evidence shows every behaviour; builds and smoke runs clean.
