# P15cm.3: Calling and following: architecture design

- **Task:** `p15cm3-hostage-call-follow`, feature F15cm.3. **Depends on:** P15cm.2.
- **Status:** done (merged, `tf-base-395`). **Amended 2026-12-26 by P15cm.3b** (H41 to H43): the hostage also takes crouch, drop and small jump
  links on both navigation sources, waits whenever it has no route (not only beyond 25 m) and goes round a blocking non-leader body. Fork branch `tf/p15cm3-hostage-call-follow`.

## Goal

The Use call within 15 m with the characteristic rolls, the 2 m rule, the gunfight reactions (coward flees to cover, neutral pauses), following
the leader on the navigation, the rescue in a zone with +1 frag, and the anti-wallhack culling of a following hostage.

## Decisions applied

H15 to H24, H28 (the rescue frag), H29 (the rescue). The refusal and the braveness drop enter as inputs that P15cm.4 fills (`refusesCaller`
false and `followingDeaths` 0 until then).

## Database changes / API changes / Environment variables

- Database: none. HTTP API: none. Environment variables: none.
- **Wire:** none new. A following hostage uses the anti-wallhack's per-client send decision (no message).
- **Console (test build only):** `tf_dev_hostage_follow` (P15cm.1) is **removed** (the real call replaces it); new
  `tf_dev_hostage_gunfight <x y z>` (injects a gunfight event at a point), `tf_dev_hostage_roll <0..1|off>` (forces the next roll, evidence only).

## Contract

### `game_shared/tf_hostage_rules.{h,cpp}` (added to)

```cpp
constexpr float kCallRange = 15.0f * kInchesPerMeter;		// H15
constexpr float kCloseRange = 2.0f * kInchesPerMeter;		// H17
constexpr float kCallLock = 5.0f;				// H16
constexpr float kNeutralObey = 50.0f, kBraveObey = 80.0f;	// percent, before the P15cm.4 drop
float ObeyChance( Trait t, int followingDeaths );		// Coward 0; Neutral / Brave as P15cm.4 defines (here followingDeaths is always 0: 50 / 80)

enum class CallResult : unsigned char { Follow = 0, StopFollow, ScaredOnly, OutOfReach, Refused, Yield, Locked, RollFailed, GunfightRefused };
struct CallFacts
{
	bool callerSf;		// a Special Force member (a Rebel: ScaredOnly, H19)
	bool callerIsLeader;	// he leads it now: StopFollow (H18)
	float dist;		// eye to body centre, u
	bool lineOfSight;	// the crosshair trace hit the hostage (or the short Use search found it)
	Trait trait;
	float obeyChance;	// ObeyChance( trait, deaths )
	bool refusesCaller;	// P15cm.4 (H32)
	bool lockedForCaller;	// a failed roll of this caller less than kCallLock ago (H16)
	bool gunfightNear;	// GunfightNear for this hostage now (H21)
	bool cowering;		// the coward hid after a gunfight (H22)
	float roll;		// [0,1)
};
// first match wins: !callerSf -> ScaredOnly; callerIsLeader -> StopFollow; dist > kCallRange || !lineOfSight -> OutOfReach; refusesCaller -> Refused;
// dist <= kCloseRange -> Follow (every trait, cowering or not, gunfight or not: H17, H22); cowering -> Yield; trait Coward -> Yield;
// lockedForCaller -> Locked; gunfightNear && trait Neutral -> GunfightRefused; roll * 100 < obeyChance -> Follow; else RollFailed (the caller is locked kCallLock)
CallResult DecideCall( const CallFacts &f );
const char *CallResultName( CallResult r );	// "follow", "stop", "scared", "out-of-reach", "refused", "yield", "locked", "roll-failed", "gunfight"

// H21: a gunfight near the hostage
constexpr float kGunfightRadius = 10.0f * kInchesPerMeter, kGunfightWindow = 3.0f, kQuietToResume = 3.0f;
enum class FightEvent : unsigned char { Shot = 0, Impact, Explosion };
struct FightMark { float pos[3]; float time; FightEvent kind; };
constexpr int kFightMarks = 64;	// a ring
struct FightLog { FightMark marks[kFightMarks]; int next, count; };
void AddFight( FightLog &log, const float pos[3], float time, FightEvent kind );
// the nearest mark within radius and window of `at` (index into marks, -1 none)
int GunfightNear( const FightLog &log, const float at[3], float now, float radius = kGunfightRadius, float window = kGunfightWindow );

// what a gunfight does to a hostage in each state (H21, H22)
enum class FightReaction : unsigned char { None = 0, FleeToCover, Pause };
FightReaction ReactToFight( Trait t, bool following );	// Coward -> FleeToCover (following or not); Neutral && following -> Pause; else None

// H22: the cover spot
constexpr float kCoverMaxDist = 15.0f * kInchesPerMeter;
struct CoverCand { float pathLen; bool reachable; bool hiddenFromFight; };
int PickCover( const CoverCand *c, int n );	// reachable, hidden, pathLen <= kCoverMaxDist, the shortest path; -1 none (then it cowers where it is)

// H23: following
constexpr float kFollowNear = 1.5f * kInchesPerMeter, kFollowFar = 3.0f * kInchesPerMeter, kLeaderLost = 25.0f * kInchesPerMeter;
constexpr float kRunBeyond = 5.0f * kInchesPerMeter;	// walks between kFollowFar and this, runs beyond it
enum class FollowMove : unsigned char { Stand = 0, Walk, Run, Wait };
FollowMove FollowStep( float dist, bool hasPath );	// dist <= kFollowNear: Stand; !hasPath && dist > kLeaderLost: Wait; <= kFollowFar: Stand (hysteresis: keeps the last move until kFollowNear); <= kRunBeyond: Walk; else Run
```

### `server/npc/npc_hostage.{h,cpp}` (added to)

```cpp
void Use( CBaseEntity *activator, CBaseEntity *caller, USE_TYPE useType, float value ) override;	// the short Use search (H15): Call( activator )
void Call( CBasePlayer *pl, bool fromCrosshair );		// builds CallFacts, DecideCall, applies the result, logs TFHOSTAGE call
CBasePlayer *Leader( void ) const;
void StopFollowing( const char *why );				// "called-off", "leader-dead", "leader-left", "leader-team", "gunfight", "rescued"
int TF_OcclusionClass( void ) override;				// Following (and Paused): (int)tf_occlusion::CullClass::Npc; otherwise 0 (always sent, H24)
// state machine additions: Following (FollowStep along a route to the leader's floor point, re-planned every 0.5 s or when he moved 1 m),
// Paused (neutral: crouch, CrouchIdle, until kQuietToResume without a mark within the radius, then Following),
// Cowering (coward: route to PickCover's spot, then Cower; leaves only by a Follow result)
float m_lockUntil[33];						// per caller (H16)
```

- **The 15 m call (H15):** `CBasePlayer::PlayerUse` (server/player.cpp), on `IN_USE` pressed, before the standard search: a trace from the eye
  along the view for `kCallRange` (`dont_ignore_monsters`); a hit on a `CNpcHostage` -> `hostage->Call( this, true )` and return. Otherwise the
  standard search runs; a hostage it finds (within `PLAYER_SEARCH_RADIUS`) gets `Use` -> `Call( pl, false )`.
- **Results:** Follow -> leader = caller, `Say( Obeyed )`; a hostage already following someone else switches leader (H18). StopFollow -> Idle,
  stays. ScaredOnly -> the Scared state 2 s. Yield / Refused / RollFailed / GunfightRefused / Locked -> the P15cm.2 Yielding (turn, Wave),
  `Say( Refused )` (not for Locked). OutOfReach -> nothing.
- **Gunfight log:** one server `FightLog` in `tf_hostage_server` (`NoteShot`, `NoteImpact`, `NoteExplosion`), fed only while
  `KeepsHostages()`: a shot from the shared bullet path in `server/tf_bullets.cpp` (players, bots and NPC gunmen) at the shooter's gun position;
  its impact at the trace end; an explosion from `TF_FragBlast`, `TF_FlashBlast` (`server/tf_player_grenade.cpp`) and the C4 blast
  (`server/tf_bomb.cpp`). Each hostage checks `GunfightNear` at 10 Hz; the fight position is the mark's position.
- **Cover (H22):** candidates are the navigation nodes within `kCoverMaxDist` straight-line (`tf_nav_world`, waypoints or mesh, waypoints win),
  path length from the NPC route search, hidden = a world trace from the mark position (+ 48 u) to the node's floor point + 36 u is blocked.
  At most 24 candidates, nearest first.
- **Following (H23):** the CNpcBase route to a goal (`BuildRoute`) with the leader's floor point; an edge filter refuses links into a waypoint node
  flagged `kNodeNoHostage` (the mesh has no such flag); speed by `FollowStep` (walk 68.75 u/s, run 147.5 u/s from `tf_speed`); upright always
  (no crouch with the leader, H23 architect conservative). Leader dead, disconnected or no longer on Special Force -> `StopFollowing`.
  **Blocking a doorway:** when the leader is within 1 m and walking into it (his velocity toward it above 40 u/s), the hostage side-steps 32 u to
  the free side (a hull trace) once per second.
- **Rescue:** P15cm.1's zone check now runs in the Following and Paused states; on rescue: `Say( Rescued )`, `leader->AddPoints( 1, FALSE )`
  and the ScoreInfo update as the multiplayer rules do after a kill (H28), `Mode()->OnHostageRescued`, removed. Near a zone (within 6 m, first time
  this round): `Say( NearZone )`. A grenade (an armed `CPlayerGrenade`) within 6 m: `Say( Grenade )`.
- **Anti-wallhack (H24):** `game_shared/weapons/tf_occlusion.h` `CullClass` gains `Npc = 3` (and `server/cbase.h` `TF_OCCLUSION_NPC 3`):
  `server/tf_occlusion.cpp` treats it as `Player` for the visibility test (box, lead, peek, linger) but **without** the player shadow points
  (`ShadowPointsOf` takes a `CBasePlayer`: skipped for Npc). Bots are exempt as for players.

## Files to create / change (fork)

| File | Change |
|---|---|
| `game_shared/tf_hostage_rules.{h,cpp}` | call, gunfight, cover, follow rules |
| `server/npc/npc_hostage.{h,cpp}` | Use, Call, states, follow, rescue, voice cues, occlusion class |
| `server/tf_hostage_server.{h,cpp}` | `FightLog` and the three Note functions; the test-build commands |
| `server/player.cpp` (`PlayerUse`) | the 15 m crosshair call before the standard search |
| `server/tf_bullets.cpp`, `server/tf_player_grenade.cpp`, `server/tf_bomb.cpp` | one `tf_hostage_server::Note*` call each (no effect outside hostage rescue) |
| `game_shared/weapons/tf_occlusion.h`, `server/cbase.h`, `server/tf_occlusion.cpp` | `CullClass::Npc` |
| `client/tf_hostage_selftest.cpp`, `client/tf_occlusion_selftest.cpp` | tests below |
| `TACTICAL_FORCE.md` | the call, gunfight, follow and rescue rules |

## Tests to define

`client/tf_hostage_selftest.cpp`:
- `TestDecideCall`: one check per row in the first-match order, and the order itself: a Rebel caller at 1 m -> ScaredOnly; the leader -> StopFollow;
  590.6 u -> OutOfReach, 590.5 u with no line of sight -> OutOfReach; refused at 1 m -> Refused; coward at 78.7 u -> Follow, at 78.8 u -> Yield;
  cowering at 1 m with a gunfight -> Follow; cowering at 5 m -> Yield; locked brave -> Locked; neutral with a gunfight -> GunfightRefused; brave
  with a gunfight -> rolls; neutral roll 0.49 -> Follow, 0.50 -> RollFailed; brave 0.79 / 0.80; `CallResultName` all + out of range.
- `TestObeyChance` (followingDeaths 0): 0 / 50 / 80.
- `TestGunfightLog`: an empty log; a mark at 393.6 u in, 393.8 u out; 2.99 s in, 3.01 s out; the nearest of two; the ring overwrite after 64 marks.
- `TestReactToFight`: the four (trait, following) combinations per trait.
- `TestPickCover`: none reachable -> -1; a hidden one beyond 15 m refused; the shortest hidden reachable picked; ties -> the first.
- `TestFollowStep`: each band boundary (59.0, 118.1, 196.9, 984.3 u), Wait only without a path.

`client/tf_occlusion_selftest.cpp`: `CullClass::Npc` value 3 and the class-to-test mapping (Npc uses the player test without shadows).

**Server stages** (added to `tf_test_hostage`, on `tf_hostage` and `cs_office`): `call-coward`, `call-neutral`, `call-brave` (bot SF at 10 m with
a forced roll, then at 2 m: the result lines), `stop` (second Use), `takeover`, `rebel-use`, `lock` (a failed roll, a second call at 4 s -> Locked,
at 5.1 s -> rolls), `gunfight-coward` (a mark at 8 m: Cowering at a hidden spot; Use at 2 m: Following), `gunfight-neutral` (Paused, resumes after
3 s quiet), `lead` (a bot leads it into the zone: rescued, +1 frag), `leader-dead`, `cull` (a following hostage behind a wall is not in the
human's packet: the `TFOCCLUSION` summary counts it).

**Existing tests that must change:** none (`CullClass` gains a value; existing checks of 0 / 1 / 2 are unchanged). `TestNavSourcePriority`
must keep passing.

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch)

`cs_office` and `cs_italy` (both have a `.pwf`: waypoints win): each characteristic called at 10 m and at 2 m (the `TFHOSTAGE call` lines with
the roll); a hostage led to the zone (rescued, +1 frag, the round won when it was the last); a coward fleeing from shots fired 8 m away to a
hidden spot (screenshot) and re-called at 2 m; a neutral pausing and resuming; the cull stage; every stage ok; `tf_hostage_selftest`,
`tf_occlusion_selftest`, `tf_nav_selftest` passed. Real-build smoke on `cs_italy`.

## Done when

Both builds compile, every test and stage passes, the evidence is recorded, the fork PR is merged and tagged, the hl gitlink PR merged.
