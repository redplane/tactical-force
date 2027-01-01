# 72. P15cx.4 Ghost bots ambush on a hostage map, a near hostage first - architecture design

- **Task:** folder 72, P15cx.4, feature F53. Decisions H142, H143 and **H157** (`hostage-rescue-p15cx/proposal.md` section 5b; the code
  reasons the ghosts ignored near hostages: section 3c).
- **H157 (later human input, 2027-01-01, verbatim: "I didn't see ghost prioritized killing hostages when the hostages were near them")
  replaces H142's target order.** A living hostage within 10 m of a ghost bot (clear line, route at most 15 m) is its first target, ahead of
  every Special Force player, and the ghost-wait, a near Special Force player and a recent hit do not hold it back. H142 otherwise stays (route
  ambush only, never the hostage start area). **`description.txt` still states the old order in AC2 / AC3 and the fourth edge case; this
  design follows H157 (the product owner is asked to update the description).**
- **Depends on:** 71 (`tf_bot_route_ambush`, the spots server, the zone alarm) and through it 70. **Needed by:** 73.
- **Status:** ready (the ghost-hostage stages are rewritten, approved with the section 6 list on 2027-01-01; the target-order change is H157).
- **Conventions followed:** as in tasks 70 and 71; the ghost bot code stays in `server/bot/tf_bot_ghost_run.cpp`,
  `server/bot/tf_bot_ghost_ambush.cpp` and the pure `game_shared/bot/tf_bot_ghost_sneak.{h,cpp}`.

## Goal

On a hostage map in a Ghost match, every ghost bot waits in an ambush on a hostage-to-zone route (never at or toward the hostage start
area), strikes the Special Force player passing (the leader of hostages first), and goes for any hostage that comes within 10 m first,
whatever the Special Force players do.

## Why ghosts ignored near hostages (code; proposal section 3c)

In `CTfBot` ghost code (`server/bot/tf_bot_ghost_run.cpp`, P15cv.5):
1. `GhostHostagePick` drops every ghost that the Rebel split made a zone holder (`dropped why=holder`): at least half the ghosts, all of them
   with one ghost bot or as many zones as ghosts.
2. The hostage go is gated by `HostageHuntMayGo( watchers )` (the ghost-wait): two or more Special Force players seeing the way in (always
   true for a led group) -> wait 4 s, drop, pause 8 s.
3. The hostage block runs only with no Special Force player within 100 u of the ghost (`nearest > 100.0f`) and no hit in the last 3 s.
4. A hostage counts only when seen through the bot's view cone (`tf_bot_hostage_intel::SeenNow`), so one beside or behind it is ignored.

No natural Ghost log after P15cv exists; the evidence starts with a short diagnostic of the old behaviour (`tf_dev_rebel_old 1`) counting
`TFBOT ghost-hostage ... dropped why=` and `TFBOT ghost-wait ... hostage=1` to show the mix, then the same run on the new code.

## Database changes

None.

## API changes

None.

## Environment variables

None. Test-build cvars kept: `tf_dev_rebel_old` (1 = the P15cv.5 ghost behaviour too: the before), `tf_dev_ghost_sneak`, `tf_dev_ghost_b`.

## Design

### 1. Pure rules (`game_shared/bot/tf_bot_ghost_sneak.{h,cpp}`)

```cpp
namespace tf_bot
{
// H157: a near hostage
constexpr float kNearHostageM = 10.0f;		// straight line, ghost eye to hostage centre (the H142 "about 10 m", = kSneakM)
constexpr float kNearHostageRouteM = 15.0f;	// the walk to it (a hostage across a rail or a drop is not "near")
constexpr float kHostageDashM = 3.0f;		// within this the ghost dashes
struct NearHostageIn { float distU; bool clearLine; float routeU; bool living; };	// living = not rescued, not dead
bool HostageIsNear( const NearHostageIn &in );	// living && clearLine && distU <= kNearHostageM && 0 <= routeU <= kNearHostageRouteM (NaN -> false)
enum class GhostFirst : unsigned char { None = 0, Hostage, SfPlayer };
// H157 then H142: a near hostage first; else the Special Force target of the existing pick (the leader of hostages first, GhostTargetWhy::Escort); else None
GhostFirst GhostFirstTarget( bool nearHostage, bool sfTarget );
// the go for a near hostage is not held by: the ghost-wait (watchers), a Special Force player near the ghost, a recent hit, the ambush hold, an alarm answer;
// it is held only while a grenade throw of the ghost is in progress (it finishes the throw first)
bool NearHostageMayGo( bool throwing );
// the pace to it: the sneak walk while distU > kHostageDashM and no Special Force player sees the ghost; else the dash (run)
bool HostageDash( float distU, bool anySfSeesGhost );
// H142: a ghost spot on a hostage map: on an escort (hostage-to-zone) route only, AmbushScore >= 0, at least kHostageKeepAwayU from every hostage start (tf_bot_route_ambush), outside every zone
float GhostRouteSpotScore( const AmbushCand &c, float toHostageStartU, bool insideZone, bool escortRoute );	// < 0 refused; else AmbushScore( c )
}
```

`HostageHuntMayGo` stays for the old mode only.

### 2. Spots (`server/bot/tf_bot_route_ambush_server.cpp`, task 71's file; `server/bot/tf_bot_ghost_ambush.cpp`)

- `tf_bot_route_ambush_server::Assign( slot, ghost = true, ... )` uses `GhostRouteSpotScore` over the **escort route candidates only** (no approach
  routes; dealt by `DealAmbushers` with the Special Force use weights of H158), with the ghost band of `AmbushScore` (3-10 m, not seen from the route, corners first; the sightline limit of H155 is for guns and
  does not apply), the 15 m keep-away from every hostage start position (edge case: a route that passes a hostage start gives spots only on its
  part farther than 15 m) and the 8 m spread. Log `TFBOTH ambush slot=%d route=%d spot=%d dist=%.1f ghost=1`.
- `CTfBot::GhostSpotUpdate`: when `g.mission == GhostMission::Hostage` and the new mode, the hold spot is the assigned route spot
  (`spotKind = 1`, the existing ambusher behaviour: crouched hold, the intercept of a walking passer, the strike from the uncovered side). A map
  with no hostage-to-zone route: today's no-mission ambush spots (`BuildBoard`), filtered by the 15 m keep-away (edge case). A ghost that
  joins later takes the route with the fewest ambushers.

### 3. The team (`server/bot/tf_bot_team.cpp`)

- In a Ghost match on a hostage map every ghost bot is an ambusher (no holders, no hunters): the task-71 assignment with `ghost = true`.
  `HostageHunter` / `HostageHoldZone` return false / -1 for ghosts in the new mode, so `HostageHunterStep` and the known-group walk
  (`hunt-target ... source=start`) never run for a ghost.
- The zone alarm of task 71 (raise by own sight, answer by route) includes ghosts (H143); a ghost answering goes to the zone with its sneak
  pace and holds a spot within 8 m of the zone not seen from its entrances (`AmbushScore` around the zone entrances).

### 4. The near hostage (H157; `server/bot/tf_bot_ghost_run.cpp`)

- `GhostHostagePick` rewritten for the new mode (the old body kept behind `tf_dev_rebel_old` for the before run):
  - **no holder check**: every ghost bot may go;
  - candidates: living hostages with `HostageIsNear` (distance from the ghost's eye to the hostage centre, a clear `UTIL_TraceLine`
    ignore_monsters, the route from `tf_nav_world` limited to 15 m, at most one route search per ghost per 0.5 s); **no view cone** (at 10 m it
    is noticed, never through a wall); the nearest wins; kept while it stays within 12 m (hysteresis) or until it is dead / rescued;
  - logs `TFBOT ghost-hostage slot=%d hostage=%d near=1 dist=%.1f watchers=%d sf-near=%d hit-recent=%d control=%s` (the three facts that
    used to hold it back, for the evidence) and `dropped why=dead|rescued|far|no-route`.
- The hostage block before the target choice: in the new mode the gate is `NearHostageMayGo( m_throw.active )` only: the `nearest > 100 u`,
  `!hitRecently`, `g.guessing`, `g.pushing` and the ghost-wait (`HostageHuntMayGo`) do not apply to a near hostage; `g.flee` (the low-health
  flee) does not cancel it either (H157: "first target"). The ambush hold (`holdOnly`) and an alarm answer give way to it.
- `GhostFirstTarget( nearHostage, sneakEnt > 0 )` decides between the hostage and the Special Force sneak target; with no near hostage the
  existing order applies (`GhostSneakPick`: the leader of hostages first, `GhostTargetWhy::Escort`).
- `GhostHostageMove`: the pace by `HostageDash( dist, anySfSeesGhost )` (`anySfSeesGhost` from `WayWatchers` toward the ghost), the knife
  within `kHostageStrikeU` as today (`TFBOT ghost-hostage ... action=swing`), no hostage spared (H127). After the hostage is dead or out of
  reach the ghost returns to its spot (or its alarm post).
- Per-round counters for the evidence: `TFGHOST hostage-stats round=%d near-events=%d went=%d swings=%d killed=%d held-throw=%d` (a
  near-event = a hostage first becoming near to a ghost; `went` = the go started within 0.5 s) and, at Live + 30 s,
  `TFGHOST at30 slot=%d dist-hostage-start=%.1f` (closest of each ghost bot to any hostage start position in the first 30 s: AC7).

### 5. Kept

Ghost equipment, speed, knife damage and the x 1.5 from behind, the sneak pace, the flashbang flank on a held position (AC5), the ghost-wait
for **Special Force** targets, every hostage rule binding ghosts, Special Force bots' hold-fire for hostages (they still hold fire for a
hostage between them and a ghost, P15cv.6).

## Tests to define

**Client self-test `client/tf_bot_selftest.cpp`:**
- `TestHostageIsNear` (new): 10 m edge (9.99 kept, 10.01 refused), no clear line refused, route 15 m edge, route -1 refused, dead refused, NaN.
- `TestGhostFirstTarget` (new): near hostage beats a Special Force target; no near hostage -> the Special Force target; none -> None.
- `TestNearHostageMayGo` (new): only a throw in progress holds it.
- `TestHostageDash` (new): 3 m edge, seen -> dash at any distance, unseen beyond 3 m -> sneak.
- `TestGhostRouteSpotScore` (new): approach route refused, hostage start within 15 m refused, inside a zone refused, else equals `AmbushScore`.

**Server test-build stages** (`server/bot/tf_bot_ghost_rebel_test.cpp`, `tf_test_ghostrebel` hostage stages, rewritten; approved):
- `ghost-hostage-ambush` (replaces the hunt-start stage): Ghost match on cs_office / cs_italy / cs_italy_cz: every ghost bot gets a route
  spot >= 15 m from every hostage start; no ghost heads to a start position in 30 s (`TFGHOST at30` >= 15 m; no `hunt-target ... source=start`
  for a ghost).
- `ghost-hostage-near` (new, H157): a Special Force bot leads a hostage past a ghost's spot within 8 m with a second Special Force bot looking
  along the way (two watchers): the ghost goes for the hostage (`near=1 watchers=2`) and swings; variants: a Special Force bot within 2 m of the
  ghost (`sf-near=1`), the ghost hit 1 s before (`hit-recent=1`), the hostage behind the ghost (no view cone) -> it still goes; the hostage
  behind a wall at 6 m -> no go; a hostage at 12 m -> no go (stays in ambush).
- `ghost-strike-leader` (rewritten): with no hostage near, the ghost strikes the passing leader from behind (the leader first when two pass).
- `ghost-alarm` (new): a ghost sees a leader with a hostage within 30 m of a zone -> alarm; ghosts answer.
- The flashbang-flank stage: unchanged.

**Existing tests that must change:** the P15cv.5 / P15cu.6b ghost hostage stages (hunt from the start positions, the ghost-wait on a led
hostage) are rewritten as above (approved 2027-01-01 with the section 6 list; the target order by H157). The old behaviour stays reachable with
`tf_dev_rebel_old 1` for the before run.

## Files to create / change (fork `redplane/PrimeXT`, branch `tf/p15cx4-ghost-ambush`)

- `game_shared/bot/tf_bot_ghost_sneak.h`, `game_shared/bot/tf_bot_ghost_sneak.cpp`
- `server/bot/tf_bot_ghost_run.cpp`, `server/bot/tf_bot_ghost_ambush.cpp`, `server/bot/tf_bot_route_ambush_server.cpp`,
  `server/bot/tf_bot_team.cpp`, `server/bot/tf_bot.h`
- `client/tf_bot_selftest.cpp`, `server/bot/tf_bot_ghost_rebel_test.cpp`
- hl repo: evidence folder, gitlink PR.

## Evidence

Test build, own worktree and dist, `TF_LOADOUT_DIR` scratch, 1600x900, no mouse capture. Before: Ghost match (`tf_mode ghost` or the Ghost
game play) on cs_office, cs_italy, cs_italy_cz with `tf_dev_rebel_old 1`, 9 bots + host as spectator, about 3 rounds each (the dropped reasons,
`at30`); after: the same with the new code (`at30`, ambush strikes, from-behind hits, `hostage-stats` near-events / went / swings / killed,
alarms, results). Observations (H52), with one check stated in the report: in the after run every near-event has `went` (a go within 0.5 s)
unless a throw was in progress. Stages above on the three maps.

## Done when

The client self-tests pass, the stages pass on the three maps, the before / after numbers are reported, the x64 test and real builds
succeed, the PrimeXT PR is merged and tagged, the hl gitlink PR is merged.
