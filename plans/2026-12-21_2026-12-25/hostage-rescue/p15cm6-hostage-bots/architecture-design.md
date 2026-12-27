# P15cm.6: Bots play hostage rescue: architecture design

- **Task:** `p15cm6-hostage-bots`, feature F15cm.6. **Depends on:** P15cm.3, P15cm.3b (the hostage links, H44); P15cm.4's refusal is read when present.
- **Status:** ready. Fork branch `tf/p15cm6-hostage-bots`. Must be merged before P15cm.7 (both change `tf_bot_brain.cpp` and `tf_bot_manager.cpp`).

## Goal

Special Force bots reach the hostages, call them with the human rules, lead them to the nearest rescue zone and go back for the ones left;
Rebel bots guard the hostage groups; no bot fires a shot that a hostage is in the way of.

## Decisions applied

H37, H38; H13 (bots can hurt hostages: the line-of-fire rule only avoids it); the bots exemption of the anti-wallhack (bots know where the
hostages are, as they know the bomb sites).

## Database changes / API changes / Environment variables

- Database: none. HTTP API: none. Wire: none. Environment variables: none.
- **Console (test build only):** `tf_test_bot_hostage <stage>` (below).

## Contract

### `game_shared/bot/tf_bot_types.h` (changed)

```cpp
enum class Role : unsigned char { ..., VipEscape, DropGuard, Rescue, LeadOut, GuardHostages };	// P15cm.6: appended
struct MissionFacts { ...; bool hostageRound = false; int hostagesAlive = 0, hostagesRescued = 0; };	// defaults keep the existing initialisers valid
```

### `game_shared/bot/tf_bot_hostage.{h,cpp}` (new, pure; globbed by both CMake lists)

```cpp
namespace tf_bot
{
constexpr float kHostageGroupRadius = 6.0f * 39.37f;		// hostages within 6 m of each other form one group
constexpr float kLeadLag = 6.0f * 39.37f;			// the leader walks when his farthest follower lags more than this
constexpr float kCallAimTime = 0.25f;				// seconds on target before the Use press
constexpr float kCallRepeat = 0.6f;				// at most one Use press per this
constexpr float kHostageBodyRadius = 16.0f;			// u, the line-of-fire capsule
struct HostageView { int ent; float pos[3]; bool alive, rescued, following; int leader; bool refusesMe; bool lockedForMe; bool cowering; float pathToMe; };
int GroupHostages( const HostageView *h, int n, int *groupOf, float (*centres)[3], int maxGroups );	// single-link clustering; returns the group count

enum class HostageTask : unsigned char { None = 0, GoTo, Call, LeadOut, Return, Hunt };
struct HostageSelfIn { bool sf; int followersOfMe; bool enemySeen; int nHostages; };
struct HostageOut { HostageTask task; int targetEnt; int group; };
// Special Force: followersOfMe > 0 -> LeadOut (an enemy in view: the fight comes first, the caller of this decides);
// a callable hostage (alive, not rescued, not following anybody, not refusing me, not locked for me) within the call range -> Call (the nearest);
// else the nearest such hostage by path -> GoTo; a hostage that stopped following me (cowering, left behind) -> Return; none left -> Hunt.
// Rebel: None (the guard split is team-level).
HostageOut DecideHostageTask( const HostageSelfIn &s, const HostageView *h, int n, float callRange );
bool LeaderShouldWalk( float farthestFollowerLag );		// > kLeadLag
// the line of fire: a hostage whose body capsule (radius kHostageBodyRadius, from feet to head) comes within the ray from the muzzle to the target,
// nearer than the target -> hold the shot
bool HostageInLineOfFire( const float muzzle[3], const float target[3], const float (*hostageFeet)[3], const float *hostageHeights, int n );
// the Rebel guard split: DecideDefence over the groups (TargetKind::Hostages, below)
}
```

### `game_shared/bot/tf_bot_split.{h,cpp}` (changed)

`TargetKind` gains `Hostages`; `ExpEvent` gains `Rescue` (recorded under Special Force at the group the rescued hostage came from);
`LossScore` for the Rebel team at a hostage group: `3 * rescues + 0.5 * deaths - 0.25 * enemyDeaths`; Special Force at a hostage group: 0.
`TeamExp` gains `rescues` (appended field, zero-initialised). Existing rows are unchanged.

### Server

- `server/bot/tf_bot_hostage_run.cpp` (new): `void CTfBot::HostageMissionStep( CBasePlayer *pl, float now, const MissionFacts &f )` (called
  from `MissionStep` when `f.hostageRound`, as `VipMissionStep`): builds `HostageView`s from `tf_hostage_server` (a new read-only
  `int Snapshot( HostageView *out, int cap, const CBasePlayer *me )` there), runs `DecideHostageTask`, and drives:
  - **GoTo / Return:** a walk to the hostage's floor point (the bot's normal path following, waypoints win).
  - **Call:** `Look` at the hostage's chest; after `kCallAimTime` on target and within `kCallRange` with line of sight, one `kBtnUse` press
    (`Send( ..., kBtnUse, ... )`, as the defuse) every `kCallRepeat`. The press goes through `PlayerUse` exactly as a human's (same rolls,
    locks, 2 m rule, refusal). Logs `TFBOTH call slot=<s> ent=<e> dist=<d> result=<r>`.
  - **LeadOut:** a walk to the nearest rescue zone by path (`tf_hostage_server` zones; the zone's centre or nearest point on the navigation),
    **planned with the hostage's links (H44, P15cm.3b):** `tf_hostage_rules::kAbilityHostage` and `tf_hostage_server::HostageLinkCost()`, never
    `kAbilityPlayerLike`, so the route has no ladder, crouch-jump, boost jump, long jump or high drop the followers cannot take; on either source,
    walking when `LeaderShouldWalk`; logs `TFBOTH lead ...` and `TFBOTH rescued ...`.
  - **Hunt:** no mission (the elimination behaviour).
  - An enemy in view always wins over the hostage task (the normal fight), as in the VIP and bomb missions.
- `server/bot/tf_bot_manager.cpp`: in `RoundStartBegin` for a hostage round: group the hostages, run `DecideDefence` for the Rebel bots over the
  groups (reachable = a path exists from the Rebel spawn), give each Rebel bot `Role::GuardHostages` with its group (it camps near the group with
  the existing `CampStep`, at a camp or cover spot within 10 m); Special Force bots get `Role::Rescue`. Ghost Rebel bots (`tf_ghost_server::IsGhost`)
  are skipped and keep their P15cf brain (H37). Experience: `Rescue` and `Death` events at the group, decayed per round as today.
- `server/bot/tf_bot_brain.cpp` (`FightStep`, at the fire decision): when `tf_mode::Active()->KeepsHostages()` and `HostageInLineOfFire(
  gun position, aim point, hostages )`, the trigger is not pressed this tick; logs `TFBOTH holdfire slot=<s> hostage=<e>` at most once a second.
  Grenade throws are skipped when a hostage is within the frag blast radius of the landing point (`tf_bot_grenade` landing estimate).
- `server/gamerules/tf_hostage_mode.cpp`: `GetMissionFacts` fills `hostageRound`, the phase, the round clock and the counts.
- `server/bot/tf_bot.h`: the members (`m_hostageTask`, `m_hostageEnt`, `m_hostageGroup`, `m_callAimSince`, `m_lastUse`).

## Files to create / change (fork)

| File | Change |
|---|---|
| `game_shared/bot/tf_bot_types.h` | Role values, MissionFacts fields |
| `game_shared/bot/tf_bot_hostage.{h,cpp}` | new |
| `game_shared/bot/tf_bot_split.{h,cpp}` | TargetKind / ExpEvent / LossScore rows |
| `server/bot/tf_bot.h`, `server/bot/tf_bot_hostage_run.cpp` (new), `server/bot/tf_bot_mission_run.cpp` (dispatch), `server/bot/tf_bot_brain.cpp`, `server/bot/tf_bot_manager.cpp` | as above |
| `server/bot/tf_bot_hostage_test.cpp` (new) | `tf_test_bot_hostage` |
| `server/tf_hostage_server.{h,cpp}` | `Snapshot`, zone access for the bots |
| `server/gamerules/tf_hostage_mode.cpp` | `GetMissionFacts` |
| `client/tf_bot_selftest.cpp` | tests below |
| `TACTICAL_FORCE.md` | the bots in hostage rescue |

## Tests to define

`client/tf_bot_selftest.cpp`:
- `TestGroupHostages`: 4 hostages in a 3 m square -> 1 group; two pairs 20 m apart -> 2; a chain at 5 m steps -> 1 (single link); 0 hostages; the cap.
- `TestDecideHostageTask`: every branch: followers -> LeadOut; a callable hostage in range -> Call (the nearest of two); refused / locked /
  following-someone-else hostages skipped; out of range -> GoTo the nearest by path; a hostage that stopped following me -> Return; none callable ->
  Hunt; Rebel -> None.
- `TestHostageLineOfFire`: a hostage between muzzle and target -> true; beside the ray at 15.9 / 16.1 u; behind the target -> false; above the
  head height -> false; n = 0 -> false.
- `TestLeaderWalk`: 236.1 / 236.3 u.

Server stage addition: `lead-links` (a bot leads a hostage on a map where the player route has a ladder or a long jump: the lead route avoids it;
the `TFBOTH lead` line names the ability mask). Evidence adds one bot-led rescue on the mesh map of P15cm.3b.
- `TestHostageExperience`: the new `LossScore` row; existing site and zone rows unchanged.

**Server stages** `tf_test_bot_hostage` (on `cs_office`, 1 SF bot, then 5 v 5): `call` (a bot reaches a forced-brave hostage and its Use gives
Follow), `lead` (it leads it into the zone: rescued), `return` (a forced coward flees after a mark; the bot goes back and calls at 2 m),
`guard` (Rebel bots spread over two groups: the `TFBOTH guard` counts), `holdfire` (an SF bot with a Rebel behind a hostage: no shot fired while
the hostage is in the line).

**Existing tests that must change:** none (appended enum values and zero-default fields; every existing `MissionFacts` initialiser keeps working).
`TestNavSourcePriority` must keep passing.

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch)

`cs_office` and `cs_italy` (with `.pwf`: waypoints win), 5 v 5 bots, at least 5 rounds each: the `TFBOTH` lines (call with result, lead,
rescued, guard, holdfire), at least one round won by a bot rescue, the round results; a summary of hostages killed by bots and whether a hold
should have applied (none expected); the stages ok. Real-build smoke with bots on `cs_office`.

## Done when

Both builds compile, the tests and stages pass, the evidence is recorded, the fork PR is merged and tagged, the hl gitlink PR merged.
