# P15cm.3b: The hostage navigates on waypoints and on the navigation mesh, with crouch, drop and small jump links: architecture design

- **Task:** `p15cm3b-hostage-nav-sources`, feature F15cm.3b. **Depends on:** P15cm.3. **Order:** after P15cm.4 is merged (both change
  `server/npc/npc_hostage.{h,cpp}`), before P15cm.6 (H44).
- **Status:** ready (H41 to H44 decided by the architect under the human's pre-approval of 2026-12-26). Fork branch `tf/p15cm3b-hostage-nav-sources`
  from the tag P15cm.4 produces (`tf-base-396` or later).
- **Code read:** fork `tf-base-395` (`server/npc/npc_hostage.{h,cpp}`, `npc_base.h`, `npc_base_nav.cpp`, `npc_player.{h,cpp}`),
  `game_shared/nav/tf_nav_graph.cpp` (`Graph::LinkAllowed`), `game_shared/nav/tf_nav_types.h`; P15cm.3 `evidence.md` and `implementation-plan.md`.

## Goal

The hostage routes exactly like every bot and NPC on the source `tf_nav_source::Choose` picks (waypoints when a valid `.pwf` exists, else the saved
or generated mesh), and follows its leader over the crouch, drop and small jump links a person can take; a body that is not its leader no longer
stops it for good.

## Findings (why the P15cm.3 hostage is left behind)

| Fact | Consequence |
|---|---|
| `CNpcHostage` takes `CNpcBase::DefaultAbilities()` = `kAbilityFootOnly` (walk, run). `Graph::LinkAllowed` closes every jump / double link without `kAbilityJump`, every crouch-jump without `kAbilityCrouchMove`, every derived drop without `kAbilityDrop`; a node that needs crouching (`NodeAllowed`) is closed without `kAbilityCrouchMove`. | Its route search never uses a crouch, drop or jump: a leader who takes one leaves it with NoPath. |
| `CNpcBase::Move` asks the type's `ExecuteStyle( steer )` for a non-walk style; the base answers false. Only `CBaseNpcPlayer` (the player-model NPCs: the zombie NPC) implements it: duck / stand with the hull, `Launch` (jump, crouch-jump, drop velocity), `AirSteer`, landing and route refill, `TakeoffReady` (P15cb.6), the 3-launches stuck report, the step hop (18 to 46 u), swim, and `WalkToward` (slides 25 / 50 / 80 degrees along a wall or a body). Ladders: **no NPC type climbs a ladder** (no `MoveStyle::Ladder` execution anywhere). | Giving the hostage the abilities alone would make it plan links it cannot execute. The execution exists and is proven on the zombie NPC; it must be shared, not copied. |
| The hostage's route search already goes through `tf_nav_world` (`BuildRoute`, `FindPath`, `PathLinkCost`), which serves the graph of the chosen source (P15cb). | Waypoints and mesh are already the same code path; only the waypoint case was exercised. The mesh needs evidence, not new routing code. |
| `CNpcBase::HandleStuck`: a body in the way (`BodyInTheWay`) is logged `TFNPC crowd ... not learned` and nothing else; the stock monster walk stops at it. | A standing non-leader player blocks the hostage in a corridor until he moves. |
| The mesh has no `kNodeNoHostage` flag (P15cm.3 decision). | Unchanged: on the mesh every node is allowed to a hostage. |

## Decisions (recorded in `../proposal.md` section 8)

- **H41 (sources):** the hostage uses `tf_nav_world` like every agent: the SyPB waypoints when a valid `.pwf` exists, else the mesh (the saved
  `.tfnav` when valid, else generated at map load and saved). No hostage-specific source rule and no setting; `TestNavSourcePriority` holds.
- **H42 (links, "as well" read as "a person's moves"):** the hostage's ability mask becomes walk, run, **crouch move**, **jump** and **drop**
  (`kAbilityHostage`), and its link cost closes what a person cannot do:
  - crouch links and crouch nodes: **open** (it ducks with a 36 u hull, as the zombie NPC);
  - drops: **open up to 210 u** (5.3 m: the player's safe fall, `PLAYER_MAX_SAFE_FALL_SPEED` 580 u/s at `sv_gravity` 800: 580² / 1600 = 210 u); higher: closed;
  - plain jump links: **open when the rise is at most 46 u and the horizontal gap at most 96 u** (the step-hop height of `CBaseNpcPlayer` and a
    running person's jump); longer or higher: closed;
  - crouch-jump links (`kLinkCrouchJump`) and boost jumps (`kLinkDouble`): **closed** (a game technique, not a person's move);
  - ladders: **closed** (no NPC type can climb one; adding ladder climbing is not asked); swimming: **closed** (no swim sequence in the hostage
    model; not asked).
  With no route to the leader it **waits where it is** at any distance (it never walks straight at him off a ledge) and re-plans every 1 s;
  P15cm.3's "wait only beyond 25 m" becomes "wait whenever there is no route" (H23 amended).
- **H43 (blocking body):** when a living player who is not its leader, or another hostage, blocks its next link: it slides past
  (the `WalkToward` side offsets) when there is room; blocked for 1.5 s, it re-plans with that link avoided for 5 s if the new route is at most
  2 x the old remaining length; else it waits, facing its leader. Its own leader blocking it keeps the P15cm.3 side-step. Nothing is learned
  map-wide (a body is not a wall).
- **H44 (bot leaders, P15cm.6):** a Special Force bot leading hostages plans its way to the rescue zone with the hostage's ability mask and link
  cost, so it never leads over a ladder or a long jump the hostages cannot follow.

## Database changes / API changes / Environment variables

- Database: none. HTTP API: none. Wire: none. Environment variables: none.
- **Console (test build only), new:** `tf_test_hostage` stages listed below; `tf_dev_hostage_route` (P15cm.3) prints the link styles of the route.

## Contract

### `game_shared/tf_hostage_rules.{h,cpp}` (added to)

```cpp
constexpr tf_nav::AbilityMask kAbilityHostage = tf_nav::kAbilityWalk | tf_nav::kAbilityRun | tf_nav::kAbilityCrouchMove | tf_nav::kAbilityJump | tf_nav::kAbilityDrop;	// H42
constexpr float kMaxJumpRise = 46.0f, kMaxJumpGap = 96.0f;	// u (H42)
constexpr float kMaxDrop = 210.0f;				// u (H42): 580^2 / ( 2 * 800 )
struct LinkFacts { uint16_t flags; uint8_t derived; float rise; float gap; };	// rise = to.z - from.z (floor points), gap = horizontal distance
bool HostageMayTake( const LinkFacts &l );	// kLinkDouble or kLinkCrouchJump -> false; kLinkJump: rise <= kMaxJumpRise && gap <= kMaxJumpGap;
						// kLinkDerivedDrop: -rise <= kMaxDrop; anything else true (walk, crouch; the node flags are the graph's)
// H43
constexpr float kBlockedReplan = 1.5f, kBlockedAvoid = 5.0f, kBlockedDetour = 2.0f;
enum class BlockedAction : unsigned char { Slide = 0, Reroute, Wait, SideStep };
BlockedAction OnBlocked( bool bodyIsLeader, bool slideMoved, float blockedFor, bool rerouteFound, float rerouteLen, float remainingLen );
	// leader -> SideStep; slideMoved -> Slide; blockedFor < kBlockedReplan -> Slide; rerouteFound && rerouteLen <= kBlockedDetour * remainingLen -> Reroute; else Wait
const char *BlockedActionName( BlockedAction a );
```

`FollowStep` (P15cm.3) changes: `!hasPath` -> `Wait` at any distance (was: only beyond `kLeaderLost`).

### `server/npc/tf_npc_move.{h,cpp}` (new): the link-style execution shared by every NPC type that takes non-walk links

Moved **unchanged in behaviour** from `CBaseNpcPlayer` (`npc_player.cpp`): `Launch`, `AirSteer`, `WalkToward`, the landing refill, the
`TakeoffReady` wait, the step hop and the 3-launches stuck report, as free functions over a small adapter, so `CBaseNpcPlayer` and `CNpcHostage`
call the same code:

```cpp
namespace tf_npc_move
{
struct Agent	// what the movement needs from an NPC type
{
	CNpcBase *npc;
	Vector feet;			// FeetPos()
	float runSpeed, walkSpeed;	// the type's speeds (tf_speed for the hostage)
	float moveSpeed;		// the current stance speed
	bool canDuck, ducked;
	int *air, *launchNode, *launches; float *lastLaunch;	// the type's saved state fields
};
bool ExecuteStyle( Agent &a, const tf_nav::Steer &s, float interval, bool (*setDucked)( CNpcBase *, bool ), bool allowSwim );	// CBaseNpcPlayer::ExecuteStyle's body
void WalkToward( Agent &a, const Vector &target, float interval );	// slide along a wall or a body (the 0 / 25 / 50 / 80 degree tries); returns via a.npc
bool WalkTowardMoved( Agent &a, const Vector &target, float interval );	// the same, true when it moved at least 1 u (H43 "slideMoved")
}
```

`CBaseNpcPlayer::ExecuteStyle` / `WalkToward` / `Launch` / `AirSteer` become thin calls into `tf_npc_move` (swim allowed); their logs and
numbers are unchanged. **Regression guard:** the zombie NPC (`npc_zombie`) evidence of P14r / P15cb.6 (a jump, a crouch-jump, a drop, a swim)
is re-run.

### `server/npc/npc_hostage.{h,cpp}` (changed)

```cpp
tf_nav::AbilityMask DefaultAbilities( void ) const override { return tf_hostage_rules::kAbilityHostage; }	// H42
bool ExecuteStyle( const tf_nav::Steer &s, float interval ) override;	// tf_npc_move::ExecuteStyle (no swim); sequences: crouch link -> CrouchIdle while moving
									// (the model has no crouch walk: judged on screenshots), jump -> "ickyjump_sci" else Run, in the air -> "fallingloop" else Run
bool SetDucked( bool duck );		// hull 36 u high when ducked (head_hull), standing only when the standing hull fits
const tf_nav::ILinkCost *PathLinkCost( void ) const override;	// P15cm.3 rules (kNodeNoHostage, breakables) + HostageMayTake for every link (rise / gap from the two nodes' floor points)
void HandleBlocked( const tf_nav::Steer &s, float now );	// H43, from the CNpcBase stuck hook when BodyInTheWay is a player or a hostage
```

- The `Seq` table (P15cm.2) gains `Jump` ("ickyjump_sci", "run") and `Fall` ("fallingloop", "fall", "run"); `TestHostageModelComplete` covers them.
- `CNpcBase` gets one protected virtual hook `OnBodyInTheWay( CBaseEntity *body, const Steer &s )` (default: the current log, nothing else),
  called by `HandleStuck` where it logs `TFNPC crowd`; `CNpcHostage` overrides it with `HandleBlocked`. Other NPC types are unchanged.
- Logs (both builds): `TFHOSTAGE link ent=<e> style=<crouch|jump|drop> from=<n> to=<n>`, `TFHOSTAGE blocked ent=<e> by=<ent> action=<a>`,
  `TFHOSTAGE wait ent=<e> why=no-route dist=<m>` (once per 10 s), and the existing `TFNAV source=<waypoints|mesh>` line of the map load.

### P15cm.6 (bot leaders, H44)

`CTfBot::HostageMissionStep` LeadOut plans its route to the zone with `kAbilityHostage` and the hostage link cost
(`tf_hostage_server::HostageLinkCost()`, the same object `CNpcHostage::PathLinkCost` uses), not with `kAbilityPlayerLike`; written into the P15cm.6
design.

## Files to create / change (fork)

| File | Change |
|---|---|
| `game_shared/tf_hostage_rules.{h,cpp}` | `kAbilityHostage`, `HostageMayTake`, `OnBlocked`, `FollowStep` wait rule |
| `server/npc/tf_npc_move.{h,cpp}` | new (moved code) |
| `server/npc/npc_player.{h,cpp}` | thin calls into `tf_npc_move` |
| `server/npc/npc_base.h`, `server/npc/npc_base_nav.cpp` | `OnBodyInTheWay` hook |
| `server/npc/npc_hostage.{h,cpp}` | abilities, `ExecuteStyle`, `SetDucked`, link cost, blocked handling, sequences |
| `server/tf_hostage_server.{h,cpp}` | `HostageLinkCost()` for the bots (P15cm.6) |
| `client/tf_hostage_selftest.cpp` | tests below |
| `TACTICAL_FORCE.md` | the hostage navigation paragraph (sources, links, blocked rule) |

## Tests to define

`client/tf_hostage_selftest.cpp`:
- `TestHostageLinks`: walk and crouch links -> true; `kLinkDouble` -> false; `kLinkJump | kLinkCrouchJump` -> false; jump rise 46.0 / 46.1, gap
  96.0 / 96.1 (each with the other inside); a drop of 210.0 / 210.1 u; a jump that is also a drop down (rise negative) bounded by the gap and the drop;
  `kAbilityHostage` has walk, run, crouch, jump, drop and **not** ladder or swim.
- `TestHostageBlocked`: every `OnBlocked` row in order: leader -> SideStep; slid -> Slide; 1.49 s -> Slide; reroute 2.0x -> Reroute, 2.01x -> Wait;
  none -> Wait; `BlockedActionName` all + out of range.
- `TestFollowStep` (changed, P15cm.3's test): no path at 2 m and at 30 m -> Wait (was Walk / Run at 2 m). **This is an existing assertion that
  changes;** it follows from H42 / H23-amended, decided under the human's pre-approval ("I only care about the final result"): no stop for it.
- `TestHostageModelComplete`: the `Jump` and `Fall` roles.

**Server stages** (added to `tf_test_hostage`; the leader is a teleport-walked host or a bot moved node by node, as P15cm.3's `lead`):
`nav-source` (prints the source and the node count; on a map with a `.pwf`: waypoints), `link-crouch`, `link-drop`, `link-jump` (a route that
contains that style is chosen by `tf_dev_hostage_route`; the leader walks it; the hostage arrives within 3 m of him; the `TFHOSTAGE link` line),
`link-refused` (a ladder, crouch-jump, long jump or high drop on the leader's route: the hostage waits, `why=no-route`, and never moves off the
ledge), `blocked` (a bot stands still in a corridor on the route: Slide or Reroute or Wait with the log; the hostage reaches the leader once the bot
moves).

**Existing tests that must change:** `TestFollowStep` (above). `TestNavSourcePriority`, `tf_npc_selftest`, `tf_navmesh_selftest` keep passing
unchanged.

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch, the worktree's own dist, never the human's)

1. **Waypoints:** `cs_office` (valid `.pwf`): the `TFNAV source=` line names the waypoints; every stage above ok; screenshots of the hostage ducked in a crouch link,
   mid-drop and mid-jump (side views).
2. **Mesh, a map with no `.pwf`:** `cs_militia` in the worktree dist with `maps\cs_militia.pwf` moved to `.tools\` for the run (the manifest maps
   all have a `.pwf`; this is the honest way to have a `cs_` map without one). First load: the `TFNAV source=... pwf=... cache=...` line shows the mesh
   generated (and saved as `.tfnav`); second load: the same line shows the saved `.tfnav` used. The same stages and screenshots on the mesh routes; a ladder or long-jump link where the hostage waits, if the mesh has one
   on the chosen route, else the `link-refused` stage on a crouch-jump or high-drop link.
3. **Waypoints win again:** the `.pwf` put back: the `TFNAV source=` line names the waypoints although the saved `.tfnav` exists (the P15cb rule's evidence).
4. **Zombie NPC regression:** the P14r / P15cb.6 zombie NPC jump, crouch-jump, drop and swim checks re-run (the moved code).
5. Self-tests: `tf_hostage_selftest`, `tf_npc_selftest`, `tf_navmesh_selftest` (TestNavSourcePriority), `tf_nav_selftest` passed.
6. Real-build smoke on `cs_office`.

## Done when

Both builds compile, every test and stage passes on both sources, the evidence is recorded, the fork PR is merged and tagged, the hl gitlink PR
merged.
