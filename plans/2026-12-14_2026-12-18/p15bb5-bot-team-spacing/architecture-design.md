# P15bb.5: hard and expert bots keep apart in a fight: architecture design

- **Task:** `p15bb5-bot-team-spacing/`. Feature **F15bb.5** (human 2026-12-14; Q20-Q23).
- **Depends on:** none. P15bb.7 (shield cover) later plugs its follower into the exception hook defined here (D7).
- **Branches:** fork `tf/p15bb5-bot-team-spacing` from the latest `tf-base-N`; hl `features/p15bb5-bot-team-spacing`.
- **Status: READY.** No open question.
- **Author:** architect agent, 2026-12-14. No production code.

## 0. What the code does today

- A bot walking a path steps aside from a teammate close ahead (`CTfBot::Avoid`, P15o phase A, a lateral strafe), nothing more. In a fight it stands still
  (`FightStep`: "standing still keeps the accuracy") wherever it was when it saw the enemy, so bots that walked one path arrive and fight in a clump. Camp
  nodes are claimed per bot (`tf_bot_team::ClaimCamp`) but two claimed nodes may be 1 m apart.
- An M61 does damage to 315 u (8 m) with a linear fall-off (P15ba.10: 131 at 40 u); two bots 1-2 m apart both take most of it.
- Memory sources: Seen, LastSeen, Heard, Hit, Team, Server. **Server** (every enemy's position, Q-B12) is always present, so "an enemy is known" must not
  count it, or spacing would be on from the spawn.

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | Who keeps apart | A **hard or expert** bot (the "spacer") keeps `kSpacingDist` **157 u (4.0 m)** from **every living teammate** (bots of any difficulty and humans): an easy teammate or a human is still caught by the same grenade. Easy and normal bots never run the rule (their own movement is unchanged, AC5); a hard bot may still move away from them. | Q20 (team tactics: hard and expert), Q21 (about 4 m). |
| D2 | When | Pure `SpacingActive( in )`: true only when the bot is in a fight (FightEnemy current, or an enemy Seen in the last 2 s, or hit in the last 3 s) **or** an enemy is known nearby: a memory entry with source Seen, LastSeen, Heard, Hit or Team, newer than `kSpacingKnownFresh` 5 s, within `kSpacingEnemyNear` 1500 u. Server notes do not count. | Q23; edge case "spawn areas before contact: no spacing". |
| D3 | Narrow places | Pure `SpacingRadius( freeWidth, linkStyle )`: when the free width at the bot (two horizontal traces at waist height, left and right, perpendicular to its walk or view, at most 128 u each) is below `kNarrowWidth` **128 u** (3.25 m), or the bot is on a crouch, jump, ladder, swim or drop link, the radius drops to `kSpacingNarrow` **40 u** (bodies only: the rule never pushes a bot out of a passage it must use). | Q21 "relaxed in narrow passages and doorways"; AC2. |
| D4 | Moving (a path task: Hunt, Move, Escort, Normal roam, SeekCover) | Pure `SpacingWalk( in )` -> `{ waitFwd, lateral }`: a spaced teammate **ahead** (within the radius, in front of the walk direction, dot > 0.7) -> the bot stops forward input (`waitFwd`) until the gap is the radius, for at most `kSpacingWaitMax` 1.5 s per teammate, then walks on (never stuck behind him); a spaced teammate **beside** (dot between -0.7 and 0.7) -> a lateral offset of up to 0.5 x speed away from him (added like today's `Avoid`, only when the side hull trace 32 u out is clear and the floor trace finds ground within 24 u below). Deadlock rule: of two spacers waiting on each other, the one with the **higher entity index** waits, the other walks. | AC1, edge case "never makes a bot block a teammate or get stuck". |
| D5 | Fighting (FightEnemy, standing) | When a teammate is within the radius, the bot slides away from him (the direction away from the teammate, projected perpendicular to the aim so it keeps facing the target) at walk speed until the gap is the radius, at most 128 u per slide and once per `kSpacingSlideGap` 2 s, only when the hull and floor traces of D4 pass. It slides **between shots** (trigger not down: reload, reaction wait, tap wait, a semi-auto release) unless the gap is below `kSpacingUrgent` 96 u (then at once). Both bots of a pair may slide (they split). | AC1. Moving pauses the accuracy recovery and the sustained-fire rule still applies (project rule); sliding between shots keeps the cost low. |
| D6 | Choosing where to stand | When spacing is active: `PickCamp`, the SeekCover node and the P15ba.9 retreat node reject a node within the radius of a teammate's position or of a node a teammate has claimed (`tf_bot_team::ClaimCamp` / the cover claim) when another valid node exists; if none, the best node as today. | The cheapest separation: arrive apart instead of moving apart. |
| D7 | Exceptions | Never spaces: a bot in PlantBomb, DefuseBomb, EscapeFromBomb, ThrowGrenade, Retreat (P15ba.9), PickupItem, AnswerHit (P15bb.2, when merged), on a ladder or swimming; the bomb carrier and the VIP never **wait** (they lead; the others space from them). **The shield follower**: the hook `bool CTfBot::SpacingExempt( int otherEnt ) const` returns false in this task; P15bb.7 makes it return true for the follower's own holder (and the holder's for his follower), the one exception of AC4 / Q22. | AC4, edge case "never leaves its mission". |
| D8 | Bots and SP / MP | Bot code only, multiplayer only. Team modes only: in free-for-all and classic there are no teammates, so nothing happens. | |

## 2. Database / API / network / environment

None. No new cvar in the real game.

## 3. Contract

### 3.1 `game_shared/bot/tf_bot_spacing.{h,cpp}` (new, pure, both DLLs)

```cpp
namespace tf_bot
{
constexpr float kSpacingDist = 157.0f, kSpacingNarrow = 40.0f, kNarrowWidth = 128.0f, kSpacingUrgent = 96.0f;
constexpr float kSpacingEnemyNear = 1500.0f, kSpacingKnownFresh = 5.0f, kSpacingWaitMax = 1.5f, kSpacingSlideGap = 2.0f, kSpacingSlideMax = 128.0f;
bool SpacerDifficulty( Difficulty d );				// hard, expert
struct SpacingActiveIn { Difficulty d; bool fightTask; float sinceSeen, sinceHit; bool knownNear; bool exemptTask; bool onLadderOrSwim; };
bool SpacingActive( const SpacingActiveIn &in );		// D1, D2, D7
float SpacingRadius( float freeWidth, int linkStyle );		// D3 (link styles as tf_nav::MoveStyle numbers)
struct Mate { Vec3 pos; int ent; bool exempt; };
struct SpacingWalkIn { Vec3 self; float walkYaw; int selfEnt; float radius; const Mate *mates; int n; const float *waitedFor; bool selfLeads; };
struct SpacingWalkOut { bool waitFwd; int waitOn; float lateral; };	// lateral in [-1, 1] (left negative)
SpacingWalkOut SpacingWalk( const SpacingWalkIn &in );		// D4 (waitedFor[i]: seconds already waited on mates[i])
bool SpacingSlide( const Vec3 &self, const Vec3 &aimDir, float radius, const Mate *mates, int n, Vec3 &dirOut, float &needOut );	// D5: false when nobody is within the radius
int NearestTooClose( const Vec3 &self, float radius, const Mate *mates, int n );	// -1 none (exempt mates skipped)
}
```

### 3.2 Server

- `server/bot/tf_bot.h`: `CTfBot` gains `bool SpacingExempt( int otherEnt ) const { return false; }` (P15bb.7 fills it), `float m_spaceWait[33] = {};`
  `float m_slideAt = -100, m_slideLeft = 0; Vector m_slideDir;` `bool m_spacingOn = false;` and `int Teammates( CBasePlayer *pl, tf_bot::Mate *out, int max ) const;`
  (living teammates' origins; a human teammate's position is known to his team: the radar, P13q).
- `server/bot/tf_bot_spacing_run.cpp` (new): `SpacingTick` (10 Hz, in `BrainDecide`: D2 and the log), `SpacingWalkInput` (called by `StepWalk` and
  `WalkTo` before `Send`: D4), `SpacingSlideStep` (called by `FightStep` when it stands: D5), the width traces (D3), node filtering helper for D6.
- `server/bot/tf_bot.cpp` `StepWalk`, `tf_bot_brain.cpp` `WalkTo` / `FightStep`, `tf_bot_mission_run.cpp` `PickCamp`, `tf_bot_retreat.cpp` (cover / retreat node):
  the calls above.
- `server/bot/tf_bot_spacing_test.cpp` (new, `#ifdef TF_DEV_TESTS`): `tf_test_botspacing` (5.2).

### 3.3 Logs (both builds)

- `TFBOT spacing slot=<n> on|off why=<fight|known|calm>` on change (`at_aiconsole`).
- `TFBOT spacing-move slot=<n> mate=<ent> gap=<u> mode=<wait|side|slide> radius=<u>` at most 1/s per bot.
- `TFBOT spacing-narrow slot=<n> width=<u>` when the radius relaxes (at most 1 per 3 s).

## 4. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/bot/tf_bot_spacing.{h,cpp}` (new) | 3.1 |
| fork | `server/bot/tf_bot.h`, `tf_bot.cpp`, `tf_bot_brain.cpp`, `tf_bot_mission_run.cpp`, `tf_bot_retreat.cpp`, `tf_bot_spacing_run.cpp` (new), `tf_bot_spacing_test.cpp` (new), `server/CMakeLists.txt`, `client/CMakeLists.txt` | 3.2 |
| fork | `client/tf_bot_selftest.cpp` | 5.1 |
| fork | `TACTICAL_FORCE.md` | "Bots keep apart (P15bb.5)": D1-D7 |
| hl | plan folder | implementation plan, evidence, gitlink bump |

## 5. Tests

### 5.1 Self-tests (`client/tf_bot_selftest.cpp`)

- `TestBotSpacingActive`: easy / normal never; hard / expert in a fight, seen 1 s ago, hit 2 s ago, an enemy known near -> on; Server-only knowledge (`knownNear`
  false) and no fight -> off; an exempt task or a ladder -> off.
- `TestBotSpacingRadius`: width 300 -> 157; width 100 -> 40; a crouch / ladder / jump link -> 40 at any width; NaN width -> 40.
- `TestBotSpacingWalk`: a mate 100 u ahead -> wait; the same after 1.5 s waited -> no wait; a mate 100 u to the left -> lateral right; a mate 200 u ahead -> nothing;
  an exempt mate -> nothing; two spacers facing each other: the higher index waits, the lower does not; `selfLeads` never waits.
- `TestBotSpacingSlide`: the slide direction is perpendicular to the aim and away from the mate; nobody within the radius -> false; two mates on both sides ->
  the side with the larger gap; `needOut` capped at `kSpacingSlideMax`.

### 5.2 `tf_test_botspacing <stage> [args]` (server, test build; `TFBOTSPACINGTEST stage=<s> ... ok|FAIL`)

- `pair <bot1#> <bot2#> <enemy#>`: places two hard bots 60 u apart in the open, a paused enemy in view 800 u away; ok when within 4 s their distance is at least
  140 u, both fired at the enemy, and neither reported a stuck link.
- `walk <bot1#> <bot2#>`: both on the same route with an enemy noted near (a `Team` note); ok when the time-averaged gap over 10 s is at least 130 u and both
  reach the goal (no wait longer than 1.5 s on one mate).
- `narrow <bot1#> <bot2#> <node>`: the route through a doorway (the test names a node in a door of de_dust2_cz); ok when `spacing-narrow` is logged and both
  pass the door within 10 s.
- `calm <bot1#> <bot2#>`: no enemy known; ok when no `spacing-move` line for 10 s.
- `easy <bot1#> <bot2#> <enemy#>`: as `pair` with normal bots; ok when no `spacing-move` line (their movement unchanged).

### 5.3 Existing tests that must change

None.

### 5.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture, MP)

1. Self-tests green.
2. de_dust2_cz in its own bomb-defuse mode (a team mode; `tf_mode classic` has no teams), `+maxplayers 10`: the five stages ok; screenshots from above of two
   hard bots in a fight standing apart (before / after the slide).
3. A 5-round de_dust2_cz match, 8 hard / expert bots: from a 2 Hz test-build sampler (`tf_dev_bot_spacingstats 1`: per sample, the smallest gap between
   two living teammates of which at least one is a spacer with spacing on), the median and 10th percentile of the gap during fights, compared with the same
   match on `tf-base` before the change (baseline run in the evidence). Expected: the median at least 140 u and clearly above the baseline.
4. The same match: the count of `TFBOT stuck` lines no higher than the baseline (within 20 %), every round still ends by the mission (plants, defuses happen).
5. as_oilrig 3 rounds with bots: escorts space from each other, the bot VIP is not slowed (`spacing-move ... mode=wait` never on the VIP).
6. Real-build smoke: MP de_dust2_cz 2 rounds, no `Host_Error`; SP fy_dust_c11 loads.

## 6. Risks

- Slides during a fight cost accuracy recovery: limited by D5 (between shots, once per 2 s).
- Maps with many narrow corridors (cs_ maps) relax the rule most of the time; that is the human's "relaxed in narrow passages".
- The free-width traces cost 2 traces per spacer per tick while the rule is on; they come out of the shared trace budget.

## 7. Done when

5.1 self-tests pass; the 5.2 stages are ok in the 5.4 runs with the gap statistics and screenshots in the evidence folder; x64 test and real builds succeed;
the real-build smoke run is clean; the fork PR is merged and tagged; the hl PR bumps the gitlink and adds the plan and evidence.
