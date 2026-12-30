# P15cu.6 Ghost bots sneak and play the mission - architecture design

- **Task:** 53, P15cu.6, feature F36 (`features.md` section P15cu). Goal Q11 (from behind, sneaky, never charge a group, flash to flank, mission first, ambush where there is no mission), Q11a (cs_: the escort leader first, a led hostage only under `HunterPick`), Q7a / Q7b (shield holders are humans; go for the uncovered side), Q12. Changes parts of P15cf.10 (approach and targets); the P15cj.1 shield styles were removed by task 50.
- **Depends on:** 50 (no ghost shield, the style-free `NextGhostApproach`), 51 (Special Force with shields and without snipers), 52 (`tf_ghost_rules::RearOffDeg`, `FromBehind`, the `TFGHOST knife` line). Branch from the tag that holds all three.
- **Shares files with:** the P15ct.4 follow-up (hunter ambush, in progress) in `game_shared/bot/tf_bot_hostage.{h,cpp}` / `server/bot/tf_bot_hostage_run.cpp`: this task only **reads** `HunterPick` and the hostage control state; no edit of those files.
- **Needed by:** 56.
- **Code read:** PrimeXT `tf-base-451`: `game_shared/bot/tf_bot_ghost.{h,cpp}` (`SafeToRun`, `GhostAttackSafe`, `ShouldFlee`, `GhostStepRuns`, `NextGhostApproach`, groups `GhostGroups`, `PickGroupTarget`, `GroupChargeSafe`, `GroupFlashStartAsk`, `GuessBlindLeft`, `FlashChargeWorth`, `ChooseLowHealth`), `server/bot/tf_bot_ghost_run.cpp` (`GhostRebelStep`: known Special Force, walk / run, the carrier rush, flee, group orders, target choice with the `vip` / `behind` / `side` reasons, approach steps, `GhostRebelMove`), `server/bot/tf_bot_ghost_rebel_test.cpp` (`tf_test_ghostrebel` stages), `game_shared/bot/tf_bot_hostage.h` (`HunterPick`, `HuntPickIn`), `server/tf_hostage_server.h` (`ControlOfIndex`, `ControlLeaderOf`, `Snapshot`), `server/tf_shield_server.h` (`BoxFor`, `tf_shield::Carry`), `game_shared/bot/tf_bot_flank.h` (route variety), `tf_mode::Active()->VipIndex()`, `tf_bot_map::SiteCount / Centre`.
- **Scope:** multiplayer only (bots, Ghost match). Special Force bots unchanged.
- **Branches:** PrimeXT `tf/p15cu6-ghost-bots-sneak`; `hl` `features/p15cu6-ghost-bots-sneak`.

## Goal

Ghost bots pick their target by the map's mission, approach it unseen from its uncovered rear or side at a walk or crouch, never start an approach that two or more Special Force players can watch, flash a held position and go in from the side or back, and ambush on maps without a mission.

## Design decisions (architect defaults within Q11)

| # | Decision |
|---|---|
| D6.1 | **Target order (mission first, Q11 / Q11a):** each think a ghost bot ranks the Special Force players it knows (its own senses and its group's shared guesses, as today; a bot never uses positions it could not know beyond today's P15cf.10 rules): **as_**: the VIP while alive and known (reason `vip`); **de_**: the C4 carrier goes to plant (P15cf.10 carrier rule, the rush rule kept); one other ghost of the carrier's group is the **cover** (reason `plant-cover`: it holds a spot within 15 m of the carrier's site, out of the Special Force approach view, and attacks a Special Force player who comes within 10 m of the site or the carrier); the others target as below; after the plant, the planted site's defusers first (reason `defuser`); **cs_ with hostages**: a Special Force player who leads hostages (control `LedBySf`, `ControlLeaderOf`) first (reason `escort`); the led hostage itself only when `tf_bot::HunterPick` returns the hostage (the last living one with none rescued, or one within 5 m of a zone while the leader cannot be reached) (reason `hostage-hunt`); a hostage Special Force does not lead is never a target and never hit (H58; the hold-fire rule `RebelProtects` already applies to ghost bots as Rebels); **no mission** (no bomb site, no VIP, no hostages): **ambush** (D6.6). Within a reason class: the **lone** target first (the fewest other Special Force players who see the way in, D6.3), then the shortest path. Log per choice: `TFBOT ghost-target slot=<n> target=<n> why=<vip|plant|plant-cover|defuser|escort|hostage-hunt|ambush|lone|nearest> watchers=<n> path=<m>`. |
| D6.2 | **The side to attack (Q7b, AC6):** `AttackSideFor( carry, ... )`: no shield -> **Back**; a shield in hand -> Back (Left / Right when the back is watched); a shield on the back -> **Front** or the sides (Left / Right), never the back. The approach goal is a point `kStandOffU` (64 u) from the target on that side (`SidePoint`), refreshed every 0.3 s from his current yaw; the bot circles to it outside his view cone (`kSfViewHalfDeg` 50) with the existing stalk movement. A swing is started only when the bot's eye is inside the chosen side's arc (Back: `FromBehind`, rear 90 degrees; Left / Right: 45-135 degrees off his facing on that side; Front (only for a shield on the back): within 45 degrees of his facing), so a knife never meets the covered face of a shield (AC6). Log `TFBOT ghost-side slot= target= carry=<none|hand|back> side=<back|left|right|front>`. |
| D6.3 | **Never charge a group (AC3):** before a bot starts an approach (Stalk -> Charge, or a new target within `kGhostApproachM` 20 m), it counts the living Special Force players other than the target who see **the way in** (a clear trace from their eye to any of 3 points of the bot's path's last 10 m, within their view cone): `MayStartApproach( watchers, targetBlindOrBusy )` is false when watchers >= 2 (`kGroupWatchers`), unless the target is blinded or busy (P15cl.4 charge: planting, defusing, leading a hostage, reloading). A refused approach waits in cover (the hold step) and re-checks every 0.5 s, or the bot picks another target (a lone one) after `kWaitSwitchS` 4 s. Log `TFBOT ghost-wait slot= target= watchers=<n>`. The group rush of P15cl.5 (`GroupChargeSafe`) stays: a group of ghosts may rush when it outnumbers the watchers as today. |
| D6.4 | **Sneaky pace (AC2):** within `kSneakM` 10 m of the target the bot moves at the **walk** (68.75 u/s, silent) or **crouches** when the target's view cone is within 15 degrees of its path or another Special Force player sees it (`PaceFor`); it runs only when the target is blinded or busy, when it charges the last `kFinalDashU` 96 u (the swing), when it flees, or for the carrier's rush. Beyond 10 m today's P15cf.10 rule (run only when safe) is kept. Log per approach: `TFBOT ghost-approach slot= target= dist=<m> pace=<run|walk|crouch> seen-by=<n>`. |
| D6.5 | **Flashbang flank (AC4):** a **held position** = a known Special Force player who has moved less than 1 m in the last 3 s (`kHeldS`) and is not busy. A bot with a flashbang, a held target within the throw range (`kGhostFlashM` 12 m; it walks closer, unseen, to reach that), and a landing spot (the existing `GuessBlind` landing search) throws at the target's position, waits for the burst (`kGhostFlashWaitMax`), then enters from the side or the back: the entry goal is the D6.2 side point chosen at least 60 degrees off the target's facing (`FlankEntryOk`). It applies on every Ghost map (cs_ too, where the request saw none). Log `TFBOT ghost-flank slot= target= holders=<n> throw=<ok|no-landing>` then `TFBOT ghost-flank-entry slot= target= angle=<deg>`. Without a flashbang: the flank by route only (the side point, D6.2). |
| D6.6 | **Ambush (no mission, AC5):** at the round start each ghost bot is given an **ambush spot**: a waypoint 3-10 m off a likely Special Force route (the shortest graph route from the Special Force spawn area to the Rebel spawn area and up to 2 more different routes from `tf_bot_flank`), not seen from the route within the 15 m before the spot (one trace per candidate from 3 route points), preferring a corner (a node whose route-facing neighbours are out of sight); the bots of the team are spread over different spots (at least 8 m apart, one route each when there are several). The bot walks there unseen and holds (crouched) until a Special Force player passes within 10 m with his back or side to it (D6.2 arc), then attacks; it re-picks a spot after 45 s with no passer or when seen. Log `TFBOT ghost-ambush slot= spot=<node> route=<k> dist-route=<m>` and `ghost-ambush-hit`. |
| D6.7 | **Still a fight (AC7):** after a first hit that does not kill, the bot keeps attacking (re-enters the side arc) until the kill, or breaks off by today's P15cf.10 rule (`ShouldFlee`: below half health and seen, or a second Special Force player aware); a **freeze guard**: a ghost bot within 3 m of a living Special Force player who faces it for 2 s (`kFreezeS`) must swing or leave (`FrozenInFront` true -> it charges when `GhostAttackSafe` else flees). Log `TFBOT ghost-freeze slot= target= action=<swing|leave>`. |
| D6.8 | **Baseline and a switch:** a test-build cvar `tf_dev_ghost_sneak` (default 1) turns D6.1-D6.7 off (0 = the pre-task target and approach code), so the same bot rounds can be run before / after for AC1 and AC3 in one build. The real game has no switch. |

## Database changes

None.

## API changes

None.

## Environment variables

None (the test-build cvar `tf_dev_ghost_sneak` is not an environment variable).

## Contract

### Pure rules: `game_shared/bot/tf_bot_ghost_sneak.{h,cpp}` (new; client and server DLL, no engine calls)

```cpp
namespace tf_bot
{
constexpr float kSneakM = 10.0f, kStandOffU = 64.0f, kFinalDashU = 96.0f, kHeldS = 3.0f, kHeldMoveU = 39.37f, kFreezeS = 2.0f, kFreezeM = 3.0f, kWaitSwitchS = 4.0f;
constexpr int kGroupWatchers = 2;
constexpr float kFlankEntryMinDeg = 60.0f, kAmbushMinM = 3.0f, kAmbushMaxM = 10.0f, kAmbushSpreadM = 8.0f, kAmbushRepickS = 45.0f, kPlantCoverM = 15.0f;

// D6.1
enum class GhostMission : unsigned char { None = 0, Vip, Bomb, Hostage };
enum class GhostTargetWhy : unsigned char { None = 0, Vip, Plant, PlantCover, Defuser, Escort, HostageHunt, Ambush, Lone, Nearest };
struct GhostTargetCand { int ent; bool known, isVip, defusing, leadsHostages; int watchersOfWay; float pathU; };
struct GhostTargetIn { GhostMission mission; bool iCarryC4, iAmPlantCover, bombPlanted; };
int PickGhostTarget( const GhostTargetIn &in, const GhostTargetCand *c, int n, GhostTargetWhy &why );	// index into c, -1 none; order: the mission reason, then lone (fewest watchers), then path
const char *GhostTargetWhyName( GhostTargetWhy w );
// D6.2
enum class ShieldCarry : unsigned char { None = 0, InHand, OnBack };
enum class AttackSide : unsigned char { Back = 0, Left, Right, Front };
AttackSide AttackSideFor( ShieldCarry carry, bool backWatched, bool leftNearer );
bool InSideArc( AttackSide s, float offFacingDeg /* signed, -180..180, 0 = in front of him, + = his left */ );
void SidePoint( const float target[3], float targetYawDeg, AttackSide s, float standOffU, float out[3] );
const char *AttackSideName( AttackSide s );
// D6.3
bool MayStartApproach( int watchersOfWay, bool targetBlindOrBusy );	// watchers < kGroupWatchers || targetBlindOrBusy
// D6.4
enum class SneakPace : unsigned char { Run = 0, Walk, Crouch };
struct PaceIn { float distU; bool targetBlindOrBusy, finalDash, fleeing, rush, inHisViewNear /* his cone within 15 deg of the path */; int otherSeers; bool farSafeRun; };
SneakPace PaceFor( const PaceIn &in );		// fleeing / rush / finalDash / blind-or-busy -> Run; dist > kSneakM -> Run if farSafeRun else Walk; else Crouch if inHisViewNear || otherSeers > 0, else Walk
const char *SneakPaceName( SneakPace p );
// D6.5
bool IsHeld( float movedU, float sinceS, bool busy );	// movedU < kHeldMoveU over sinceS >= kHeldS and !busy
bool FlankEntryOk( float offFacingDeg );		// |off| >= kFlankEntryMinDeg
// D6.6
struct AmbushCand { float distToRouteU; bool seenFromRoute; bool corner; float nearestMateU; };
float AmbushScore( const AmbushCand &c );		// < 0 refused (outside 3-10 m, seen from the route, a mate within 8 m); corner adds; nearer the route (within the band) adds
// D6.7
bool FrozenInFront( float distU, bool targetFacing, float heldS );	// distU <= kFreezeM && targetFacing && heldS >= kFreezeS
}
```

### Server: `server/bot/tf_bot_ghost_run.cpp` (+ `server/bot/tf_bot.h` state)

- `GhostRebel` gains: `int target; GhostTargetWhy why; AttackSide side; float waitSince; int ambushNode, ambushRoute; float ambushSince; float heldSince[33]; Vector heldAt[33]; float frontSince;`.
- `GhostRebelStep`: the target choice moves to `PickGhostTarget` (inputs built from `tf_mode::Active()` (`VipIndex`, mission facts), `tf_hostage_server::ControlLeaderOf`, `Snapshot`, the bomb state); the approach uses `AttackSideFor` (carry from `tf_shield_server::BoxFor` of the target: the bots may know a shield they see, it is a visible item), `MayStartApproach`, `PaceFor` (applied through the existing `m_moveCap` and duck commands), the flank (`IsHeld` with the known positions, then the existing flash ask / throw and `FlankEntryOk`), the ambush (`AmbushScore` over the waypoint graph at the round start, `server/bot/tf_bot_ghost_ambush.cpp` new for the route and spot search), the freeze guard. The cs_ led-hostage choice calls `tf_bot::HunterPick` exactly as the Rebel hunters do and never targets another hostage.
- `tf_dev_ghost_sneak` (test build): 0 restores the previous code path (kept behind the cvar until task 56's acceptance, then the developer may remove the old path in a follow-up only if the human asks; it is test-build only).

## Tests to define

- `client/tf_bot_selftest.cpp`, new:
  - **`TestGhostTargetPick`:** as_: the known VIP wins over a nearer lone player; unknown VIP -> lone then nearest; de_: the carrier gets `Plant` (no target), the cover bot `PlantCover`, after the plant a defuser first; cs_: an escort leader first, then lone; none -> `Ambush` reason when the mission is None and no target is within reach, else lone / nearest; ties by path.
  - **`TestGhostAttackSide`:** None -> Back; InHand -> Back, Left / Right when the back is watched (the nearer side); OnBack -> Front or the nearer side, never Back; `InSideArc` edges at 45 / 135 degrees inclusive, Front within 45; `SidePoint` geometry for yaw 0 and 90.
  - **`TestGhostMayStartApproach`:** 0, 1 watchers -> true; 2, 5 -> false; 2 with the target blind or busy -> true.
  - **`TestGhostPace`:** every row of `PaceFor`, distance exactly 10 m inclusive (sneak), NaN distance -> Walk.
  - **`TestGhostHeldAndFlank`:** `IsHeld` 0.9 m over 3 s -> true, 1.1 m -> false, 2.9 s -> false, busy -> false; `FlankEntryOk` 59 / 60 / -60 / 180.
  - **`TestGhostAmbushScore`:** outside the band, seen, a mate within 8 m -> refused; a corner beats a non-corner at the same distance.
  - **`TestGhostFrozen`:** 3 m facing 2 s -> true; 3.01 m, not facing, 1.9 s -> false.
- `server/bot/tf_bot_ghost_rebel_test.cpp` (`tf_test_ghostrebel`), new stages (each prints PASS / FAIL):
  - `side <none|hand|back>`: a Special Force dummy (a bot held still, `tf_test_give weapon_ballisticshield` for hand / back) facing a fixed yaw; a ghost bot 15 m in front: it circles out of view and its first swing lands in the side arc of D6.2 (the `TFGHOST knife` angle of task 52); `hand`: never within 45 degrees of his facing; `back`: never from behind.
  - `group`: two Special Force dummies 3 m apart watching the corridor the ghost must take: no approach starts in 20 s (`ghost-wait watchers=2`), and with one dummy removed the approach starts.
  - `sneak`: the ghost's speed in the last 10 m is <= 68.75 u/s except the last 96 u (`ghost-approach pace=`).
  - `flank`: a dummy holding still 10 m away with the ghost carrying a flashbang: a throw, then an entry angle >= 60 degrees.
  - `freeze`: the ghost placed 2 m in front of a facing dummy: it swings or leaves within 2 s.
  - `mission <as|de|cs>`: on as_ the first target is the VIP; on de_ the carrier walks to a site and one mate logs `plant-cover`; on cs_ (hostages, a Special Force bot leading one) the first target is the leader and no non-led hostage takes damage.
- **Bot-round evidence (AC1-AC5, AC7, AC8):** 5 v 5 bots of mixed difficulty, at least 10 rounds each on a de_ map, a cs_ map with hostages, an as_ map and a cs_ map without hostages, first with `tf_dev_ghost_sneak 0` (baseline) and then 1, both with the test build of this task; extract scripts in `.tools` count from the logs: the back-attack share (`TFGHOST knife behind=` over the hits; target >= 60 %), approaches started with 2+ watchers (target 0), ghost deaths while running at 2+ Special Force players (lower than the baseline), flank throws per round on cs_ and de_ (target >= 1 per 3 rounds), the target reasons per map, freezes (target 0 stands > 2 s within 3 m); clips of a back stab, a flank and an ambush (`scripts\record-clip.ps1` or `scripts\make-clip.py`); `TestNavSourcePriority` passes and one of the maps has a `.pwf` (waypoints win: the ambush routes use the waypoints).

### Existing tests that must change

None expected: the P15cf.10 / P15cl pure rules keep their signatures and results (`SafeToRun`, `GhostAttackSafe`, `ShouldFlee`, `GhostStepRuns`, groups); the new behaviour is in new rules and in the server step. If an existing `tf_test_ghostrebel` stage that pins the old target reason (`behind` / `side` words of `ghost-attack`) or the old pace needs its expected word changed, it is a direct consequence of Q11 and is listed in the PR (the description's AC8 orders that); the developer runs every stage before and after and lists any such change.

## Files to create / change (PrimeXT)

- Create: `game_shared/bot/tf_bot_ghost_sneak.{h,cpp}`, `server/bot/tf_bot_ghost_ambush.cpp` (+ its declarations in `server/bot/tf_bot_ghost_server.h`).
- Change: `server/bot/tf_bot_ghost_run.cpp`, `server/bot/tf_bot.h`, `server/bot/tf_bot_ghost_rebel_test.cpp`, `client/tf_bot_selftest.cpp`, `client/CMakeLists.txt` and `server/CMakeLists.txt` (the new files), `TACTICAL_FORCE.md` ("Ghost bots sneak and play the mission (P15cu.6)", the P15cf.10 parts marked replaced).
- `hl`: `evidence.md` with the before / after table, small images, the clips kept in `.tools` (never committed), the gitlink.

## Done when

The self-tests and stages pass, the bot-round numbers meet AC1-AC5 and AC7 with the baseline beside them, clean x64 real and test builds, a real-build smoke run, PR merged, tag and gitlink bumped.

## Status

**Ready** once 50, 51 and 52 are merged.
