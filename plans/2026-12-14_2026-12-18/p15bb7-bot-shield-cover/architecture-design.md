# P15bb.7: shield cover: a teammate bot follows the shield holder: architecture design

- **Task:** `p15bb7-bot-shield-cover/`. Feature **F15bb.7** (human 2026-12-14; Q14, Q20, Q22).
- **Depends on:** P15bb.5 (spacing: the follower is its one exception, through the `SpacingExempt` hook), P15bb.6 (bot shield carriers). Builds on P15ba.8
  (the holder's posture and facing), P15ba.6 (escort role), P15bb.1 (`FriendInLine` hold-fire and the side-step).
- **Branches:** fork `tf/p15bb7-bot-shield-cover` from the latest `tf-base-N` (after P15bb.5 and P15bb.6); hl `features/p15bb7-bot-shield-cover`.
- **Status: READY** once P15bb.5 and P15bb.6 are merged. No open question.
- **Author:** architect agent, 2026-12-14. No production code.

## 0. What the code does today (after P15bb.5 / P15bb.6)

- A shield holder (a bot carrier, the bot VIP or a human) raises the shield while moving; the box covers his front (31 x 62 u, about 20 u in front of him,
  following his yaw); a bot holder faces the threat (`m_face`, P15ba.8 D2). Nobody uses him as cover.
- `FriendInLine` (three traces 16 u apart along the aim) stops a bot firing with a teammate in its line; P15bb.1 adds a side-step after 0.8 s of held fire.
- P15bb.5 keeps hard / expert bots 157 u apart in a fight and exposes `CTfBot::SpacingExempt( otherEnt )` (false until this task).
- On as_ maps the Special Force escort bots walk to the VIP or along his route (P15ba.6 `Escort` / `VipRoute`); the VIP (bot or human) has the shield.

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | Who is a holder | A living player of the bot's team who **carries** a ballistic shield (`tf_shield_server::BoxFor` true: in hand or on the back): bot carriers, the bot VIP, a human. The holder needs no change: a human is not steered; a bot holder keeps its P15ba.8 posture and pace (it is never slowed by its follower). | Q14: "a human shield holder also attracts a bot follower". |
| D2 | Who follows | A team board (`tf_bot_cover`, in the manager, refreshed at 2 Hz) keeps **at most one follower per holder** (AC2). A bot is a candidate when it is **hard or expert** (AC4), alive, a teammate, not a holder itself, not the VIP, not on PlantBomb / DefuseBomb / EscapeFromBomb, not carrying the C4, not already following, and within `kRecruitRadius` **800 u** of the holder with a path no longer than 1200 u. Pure `PickFollower( cands )`: the shortest path wins, ties: the lower entity index. A follower is kept (no re-pick churn) while it stays valid. | AC1, AC2, AC4; edge case "as_ maps: an escort bot may follow the VIP's shield" (an escort is a candidate like any bot; on as_ maps only escorts are teammates of the VIP). |
| D3 | When following is on | Pure `FollowActive( in )`: the holder is alive and carries a shield **and** (a fight is on for the holder or the follower: an enemy Seen by either in the last 3 s, or an enemy known near the holder by the P15bb.5 rule, Server notes excluded) **or** the holder is moving toward a known enemy / the objective (a bot holder whose current task is Move / Hunt; a human holder whose speed is above 50 u/s with a known enemy within 2000 u). Off -> the follower is released at once (no follow while camping in spawn). | Following only makes sense when the shield is between the team and the enemy; outside that it would glue a bot to a player forever. |
| D4 | Where the follower stands (the "slot") | Pure `FollowSlot( holderPos, coverYaw, side )`: `kFollowBack` **56 u** behind the holder along the **cover direction** (the holder's facing while his shield is in hand; the direction from the holder to the nearest known threat otherwise), offset `kFollowSide` **24 u** to one side (`side` +1 / -1). The slot is valid when a hull trace from the holder to it is clear and its floor is within 24 u; else the other side; else straight behind (no side offset); else follow at `kFollowLoose` 96 u along the holder's path. | Q14: "follows close behind a shield holder and fires past him". |
| D5 | How it moves | The new task `FollowShield` (appended `TaskId`, log name `follow`, desire **65**: above Hunt 60 and the mission walk tasks, below FightEnemy 85). FollowStep: `WalkTo( slot )` along the graph while farther than 128 u, straight (`direct`) inside 128 u, standing still inside 16 u; the view follows the cover direction (`m_face` on the threat when one is known, else the holder's facing). When the follower fights (FightEnemy current), **FightStep keeps it in the slot**: if it is more than 40 u from the slot it walks there while aiming (the P15ba.8 FlankStep pattern), else it stands and shoots. | AC1. |
| D6 | Firing past him, never through | `FriendInLine` is unchanged: a shot is never fired with the holder (or anyone of the team) in the line. When the follower held fire for `teammate-in-line` 0.3 s, it switches its slot to the **other side** (D4 `side` flips) instead of the P15bb.1 random side-step; a flip at most every 1 s. The side offset of 24 u plus the 16 u capsule clears the holder's 16 u half-width at fighting range in most geometry; when both sides fail (a corridor), it holds fire as today. | AC1 "fires past him, never through him". |
| D7 | The end (AC3) | The follower is released (task removed, `TFBOT follow end why=<dead|no-shield|far|inactive|mission|holder-left>`) when the holder dies, no longer carries a shield, is farther than `kReleaseRadius` 1200 u or unreachable, D3 turns off, or the follower takes a mission task above 65 (plant, defuse, escape) or the C4. It then fights normally (its FightEnemy, if any, continues). A released follower may be re-picked after 3 s. | AC3. |
| D8 | Spacing exception (AC edge, Q22) | `CTfBot::SpacingExempt( other )` returns true for the follower's own holder and, on the holder (a bot), for its own follower. Every other teammate is still spaced (P15bb.5 D1). | Q22: "the one shield follower is the spacing exception". |
| D9 | Mode and map rules | Team modes only (no teammates in Classic / FreeForAll). as_ maps: an escort may follow the VIP (D2). fy_ / aim_: no shields, so no followers. Bots are multiplayer only. | |

## 2. Database / API / network / environment

None. No new real-game cvar.

## 3. Contract

### 3.1 `game_shared/bot/tf_bot_cover.{h,cpp}` (new, pure, both DLLs)

```cpp
namespace tf_bot
{
constexpr float kRecruitRadius = 800.0f, kRecruitPathMax = 1200.0f, kReleaseRadius = 1200.0f;
constexpr float kFollowBack = 56.0f, kFollowSide = 24.0f, kFollowLoose = 96.0f, kFollowDirect = 128.0f, kFollowStand = 16.0f, kFollowFightTol = 40.0f;
constexpr float kFollowDesire = 65.0f, kSideFlipHold = 0.3f, kSideFlipGap = 1.0f, kRepickWait = 3.0f;
struct FollowCand { int ent; Difficulty d; bool alive, teammate, isHolder, isVip, onBombTask, carriesC4, following; float pathLen; float sinceReleased; };
int PickFollower( const FollowCand *c, int n );		// D2; -1 none
struct FollowActiveIn { bool holderAlive, holderHasShield, fightNear, knownNear, holderAdvancing; };
bool FollowActive( const FollowActiveIn &in );		// D3
Vec3 FollowSlot( const Vec3 &holderPos, float coverYaw, int side, float back, float sideOff );	// D4 (z = holder's)
enum class FollowEnd : unsigned char { None = 0, Dead, NoShield, Far, Inactive, Mission, HolderLeft };
FollowEnd FollowCheck( bool holderAlive, bool holderHasShield, float dist, bool reachable, bool active, bool missionTask );	// D7
const char *FollowEndName( FollowEnd e );		// "none" "dead" "no-shield" "far" "inactive" "mission" "holder-left"
bool ShouldFlipSide( float heldFor, float sinceFlip );	// D6
}
```

### 3.2 Engine-free shared types

`TaskId` gains `FollowShield` appended before `Count`; `DefaultDesire( FollowShield )` = 65; the brain's log-name table gains `"follow"`.

### 3.3 Server

- `server/bot/tf_bot_cover_run.cpp` (new): the team board (`holder -> follower`, per team, 2 Hz from `tf_bot_manager`'s StartFrame update), `FollowStep`,
  the slot traces, the end checks, the logs.
- `server/bot/tf_bot.h`: `int m_followHolder = 0; int m_followSide = 1; float m_followFlipAt = -100, m_followReleasedAt = -100, m_lineHeldAt = -1;`
  `int FollowingHolder() const; int Follower() const;` `bool SpacingExempt( int other ) const` (now real, D8).
- `server/bot/tf_bot_brain.cpp`: `RunTask` runs `FollowStep`; `FightStep` keeps a follower in its slot (D5) and uses the side flip (D6) instead of the P15bb.1
  side-step when following.
- `server/bot/tf_bot_manager.cpp`: calls the board update; a holder that disconnects releases its follower.
- `server/bot/tf_bot_cover_test.cpp` (new, `#ifdef TF_DEV_TESTS`): `tf_test_botcover` (5.2).

### 3.4 Logs (both builds)

- `TFBOT follow start slot=<n> holder=<ent> holder-kind=<bot|human|vip> dist=<u>`; `TFBOT follow end slot=<n> holder=<ent> why=<name>`.
- `TFBOT follow-side slot=<n> side=<left|right|behind> why=<line|blocked>` (at most 1/s).
- `TFBOT follow-gap slot=<n> holder=<ent> gap=<u> behind=<0|1>` every 2 s while following (`at_aiconsole`; the evidence sampler).

## 4. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/bot/tf_bot_cover.{h,cpp}` (new) | 3.1 |
| fork | `game_shared/bot/tf_bot_types.h`, `tf_bot_tasks.cpp` | 3.2 |
| fork | `server/bot/tf_bot.h`, `tf_bot_brain.cpp`, `tf_bot_manager.cpp`, `tf_bot_cover_run.cpp` (new), `tf_bot_cover_test.cpp` (new), `server/CMakeLists.txt`, `client/CMakeLists.txt` | 3.3 |
| fork | `client/tf_bot_selftest.cpp` | 5.1 |
| fork | `TACTICAL_FORCE.md` | "Shield cover (P15bb.7)": D1-D9 |
| hl | plan folder | implementation plan, evidence, gitlink bump |

## 5. Tests

### 5.1 Self-tests (`client/tf_bot_selftest.cpp`)

- `TestBotFollowPick`: easy / normal never; the shortest path wins; ties -> lower index; the VIP, a holder, a bomb-task bot, a C4 carrier, a bot already following,
  one released less than 3 s ago, one beyond 1200 u of path -> never; nobody -> -1.
- `TestBotFollowActive`: each input alone; no shield or dead holder -> false.
- `TestBotFollowSlot`: 56 u behind along the yaw and 24 u to the chosen side (both sides), side 0 -> straight behind; NaN yaw -> straight behind the position.
- `TestBotFollowCheck`: every `FollowEnd` branch; names.
- `TestBotFollowFlip`: held 0.2 s -> no; 0.3 s -> yes; a flip 0.5 s ago -> no.
- `TestBotSpacing*` (P15bb.5) still pass; a new case: an exempt mate is skipped by `NearestTooClose` and `SpacingWalk`.

### 5.2 `tf_test_botcover <stage> [args]` (server, test build; `TFBOTCOVERTEST stage=<s> ... ok|FAIL`)

- `bot <holder#> <bot1#> <bot2#> <enemy#>`: a bot carrier (P15bb.6) and two hard teammates 300 u behind it, an enemy known 1500 u ahead; ok when exactly one
  `follow start` names the holder within 2 s, the other does not follow, and over 10 s of the holder's advance the follower's sampled gap is within 40-120 u and
  behind the holder (the dot of the holder's cover direction with holder -> follower below -0.5) for at least 80 % of the samples.
- `human <bot#> <enemy#>`: the host holds the shield (scratch profile) and walks toward the enemy (the stage moves the host along a route with `tf_dev` teleports
  every 0.5 s); ok as `bot`.
- `fire <enemy#>`: the enemy is put in view 800 u ahead; ok when the follower fires at him (`TFBOT fire` lines), there is no `TFBOT friendly-damage` line naming the
  holder, and if `holdfire why=teammate-in-line` occurred, a `follow-side` flip followed within 1 s.
- `release`: the test kills the holder; ok when `follow end why=dead` and the bot's next task is a fight or its mission within 1 s; the same with the holder dropping
  the shield (`why=no-shield`).
- `easy`: normal-difficulty teammates only; ok when no `follow start`.
- `vip`: as_oilrig, the bot VIP with the shield and two hard escorts; ok when one escort follows him, the other escorts normally, and the VIP is never slowed (his
  speed samples equal a VIP without escorts within 10 %).
- `spacing`: during `bot`, ok when no `spacing-move` line names the follower and its holder as a pair, and the second teammate keeps at least 140 u from both.

### 5.3 Existing tests that must change

None.

### 5.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture, MP `+maxplayers 10`)

1. Self-tests green.
2. de_dust2_cz bomb defuse (`tf_dev_bot_shieldcount 1`): `bot`, `fire`, `release`, `easy`, `spacing` ok; a screenshot sequence (every 0.5 s, from above and from
   the side) of a bot walking behind a bot shield holder and firing past him.
3. The same map, the host with the shield: `human` and `fire` ok; screenshots of the bot behind the host firing past him (from the host's view: the follower's
   tracers or muzzle flash beside him).
4. as_oilrig: `vip` ok, screenshots of an escort behind the VIP.
5. A 5-round de_dust2_cz match, 8 hard / expert bots: `follow start` / `follow end` pairs, the follow time per round, no `friendly-damage` line from a follower.
6. Real-build smoke: MP de_dust2_cz with bots for 2 rounds, as_oilrig 1 round, no `Host_Error`; SP fy_dust_c11 loads.

## 6. Risks

- Corridors: both side slots blocked -> the follower holds fire behind the holder (never through him); in narrow maps the follower helps less.
- The follower walks while it fights when the holder moves: its accuracy does not recover while moving (project rule); expected for an advancing pair.

## 7. Done when

5.1 self-tests pass; the 5.2 stages are ok in the 5.4 runs with screenshots in the evidence folder; x64 test and real builds succeed; the real-build smoke run is
clean; the fork PR is merged and tagged; the hl PR bumps the gitlink and adds the plan and evidence.
