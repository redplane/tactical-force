# P15cl.3 - Special Force bots fire probing shots, guess after a hit, and focus only on a running ghost they see - architecture design

**Status: AWAITING HUMAN CONFIRMATION** (questions L3.1 - L3.7). Nothing is implemented. No existing self-test check changes; two existing live-test
scenarios need the probe switched off in their setup (section 6), which the human confirms with this design.

- **Task:** `p15cl3-sf-ghost-probe-fire` (P15cl.3, item 5 second part of the human's 2026-12-25 Ghost feedback; feature F15cl.3).
- **Depends on:** P15cf.9 (notice, cues, Listen -> Check -> Attack), P15cl.2 (`AimShot` with the distance and the 30 % cut), P15cf.7, P15cb (nav graph).
- **Goal:** Special Force bots take the initiative against ghosts: probing fire with no cue, guess fire after a hit, focused fire only at a running ghost in sight.
- **Single-player / multiplayer:** keyed on `tf_ghost_server::MatchOn()` and a Special Force bot; bots and Ghost are multiplayer only.

---

## 0. QUESTIONS for the human

| # | Question | Architect's default |
|---|----------|---------------------|
| L3.1 | How often does a bot probe with no sign of a ghost? | Every 4 - 8 s (random per probe); every 2 - 4 s for 20 s after ghost evidence within 15 m (a cue, a hit, a teammate knifed). Easy bots x1.5 the gap. |
| L3.2 | Where does it probe? | A place it can see 3 - 15 m away, preferring (a) behind or beside it (outside its view), (b) near the last ghost evidence, (c) narrow spots (doorways, corridors), (d) places not probed in the last 10 s; never near a teammate. |
| L3.3 | How many shots per probe? | 1 or 2 single shots (a shotgun 1), in the semi-auto mode when the weapon has one, else a one-round tap. |
| L3.4 | "they start attacking": only the bot that hit, or also its Special Force bot teammates nearby? | Also the Special Force bots within 20 m with a clear line to the point (they get a cue there and check it; the hitter attacks). |
| L3.5 | "they only focus fire when a ghost is running and they can see it": does a **walking** ghost that a bot sees within 10 m stop being a lock-on target (today it is one)? And a ghost that brushes past within 3 m unseen? | Yes to both: only a running ghost (above the 75 u/s run threshold: his footsteps are heard) in sight within 10 m, or one that hit the bot in the last 1.5 s, is focused. A walking ghost in sight, or one within 3 m, becomes a guess (a cue at his position with the usual +-10 % of the distance error). |
| L3.6 | Ammo: may probing empty the magazine? | No: no probe below a third of the magazine; the bot reloads first when it is safe (no target). Probing never takes reserve ammo below one magazine. |
| L3.7 | Should a bot walking along its route stop to probe, or probe while moving? | It stops for the shots (as the P15cf.9 checks: about 1 s), then goes on; a defuser, a VIP and a bot in a fight never probe. |

---

## 1. What exists (fork `tf-base-379`)

- `server/bot/tf_bot_ghost_run.cpp` `CTfBot::GhostCheckStep` (Listen -> Check -> Attack, cues from footsteps and hits only), `GhostAttackFire` (the 3 s
  attack aims at the exact last hit point with the normal fire logic), `OnGhostDamaged` (a hit on an unnoticed ghost starts Attack),
  `server/bot/tf_bot_perception.cpp:342-360` (a ghost becomes a Seen target when `NoticesGhost` returns Hit, Touch or Sight).
- `game_shared/bot/tf_bot_ghost.{h,cpp}`: `NoticesGhost`, `CheckShots`, `CheckModeFor`, `PickCue`, `CheckState`, `OnCue`, `OnShotFired`, `OnHitGhost`, `Tick`.
- `tf_ghost_server::IsStill`, `StepsHeard` (footsteps of a ghost now), the horizontal speed computation (`server/tf_ghost_server.cpp:109`).
- `tf_bot_team::OnPlayerKilled( team, where )` (a death position per team).
- `tf_nav::Graph::NearestCandidates`, `Node::linkCount` (`game_shared/nav/tf_nav_graph.h`).

## 2. Design

### D1 - the focus rule (perception)
- New pure `tf_bot::GhostFocus FocusFor( NoticeWhy why, bool running )`: Hit -> Focus; Sight and running -> Focus; Touch and running -> Focus (a running
  ghost within 3 m is heard); Sight or Touch and not running -> Glimpse; None -> None.
- `tf_bot_perception.cpp`: `NoticesGhost` is still called as today (its test is unchanged); then `FocusFor`. Focus: the ghost becomes a Seen target as
  today. Glimpse: **no Seen entry**; instead `CTfBot::NoteGhostCue` with a new cue kind `glimpse` at his position +-10 % of the distance (as the footstep
  cue), at most one per ghost every `kCueGap` 0.5 s. During an Attack a glimpse also moves the attack point (D4).
- "running" = `tf_ghost_server::IsRunning( pl )`: horizontal speed relative to the ground entity above `tf_speed::kRunThreshold` 75 u/s, on the ground
  or on a ladder (the same test as `StepsHeard`, exposed as a function).

### D2 - the probe (pure rules)
- `ProbeGap( Difficulty, bool evidenceNear, float roll )`: 4 + 4 x roll s; x0.5 when evidence is near; x1.5 for Easy.
- Evidence near = any of: a cue or a ghost notice of this bot in the last 20 s; a hit on a ghost by this bot; a Special Force player killed by a ghost
  within 15 m of the bot in the last 20 s (from `tf_bot_team::OnPlayerKilled`, Special Force victim, recorded with the time by the Ghost bot frame).
- `ScoreProbePoint( const ProbePointIn & )` (all inputs facts the bot has): distance 3 - 15 m (outside -> -1, not a candidate); clear line from the eye
  (else -1); within 2 m of a living teammate or within 15 degrees of a teammate's line (else -1); probed within 2.5 m in the last 10 s (else -1);
  score = 1 + 1.5 x behind (more than 60 degrees off the bot's view) + 2 x near evidence (within 6 m of the latest evidence point, under 20 s old)
  + 0.5 x narrow (`linkCount <= 2`) + 0.5 x in charge range (5 - 10 m).
- `PickProbePoint( const float *score, int n, float roll )`: a weighted draw among the 3 best scores > 0; -1 none.
- `ProbeShots( WeaponKind, float roll )`: a shotgun 1; else 1 (roll < 0.5) or 2.
- `ProbeAllowed( int clip, int magazine )`: clip >= ceil( magazine / 3 ) and clip >= 1.

### D3 - the probe (server)
- A fourth phase in `tf_bot::CheckPhase`: `Probe` (appended after Attack, so existing names and values stay). `GhostCheckStep` in Listen with no cue and
  not busy (the same busy test as today, plus `Role::Defuse`, the VIP, a frozen round, blind) and `now >= nextProbeAt`: gathers up to 24 nav nodes
  within 15 m (`NearestCandidates`), scores them (D2, eye traces `ignore_monsters` against the world), picks one; none -> try again in 1 s.
  Probe = turn to the point (chest height, +28 u) and fire like the Check phase (same `kCheckShotGap` 0.35 s, the same semi / tap / shotgun modes, the
  same friend-in-line refusal, the same give-up after `kCheckGiveUp` 4 s). Then Listen; `nextProbeAt = now + ProbeGap(...)`; the point goes into a
  ring of the last 4 probe points (10 s).
- A cue that arrives during a probe ends the probe and starts a Check at once (a cue is better information).
- A clip below `ProbeAllowed` with no target: the bot reloads (the normal reload press) instead of probing.
- Counters `m_gsProbes`, `m_gsProbeShots` (separate from the P15cf.9 check counters, so the `check nocheck` / `check shots` lines keep their meaning).
- Log (both builds): `TFBOT ghost-probe slot=<n> dist=<m> score=<s> behind=<0|1> evidence=<0|1> narrow=<0|1> shots=<k>`.

### D4 - guess fire in the Attack
- `GhostAttackFire` no longer aims at the exact hit point. Each burst draws a guess point: `GuessPoint( lastKnown, age, rollA, rollB )` = a uniform
  point in a horizontal disc of radius `min( kGuessMaxU 120, kGuessBaseU 16 + tf_speed::kMinMaxSpeed x age )` around the last known position (age =
  seconds since that position: a hit, a glimpse, a cue); the burst length `GuessBurst( WeaponKind, roll )`: rifle / SMG 2 - 3 rounds, pistol 1 - 2,
  shotgun / sniper / marksman 1; between bursts `kGuessGap` 0.25 s. The fire mode and zoom stay the P15cf.4 choice; `AimShot` (with P15cl.2's cut) adds
  its error on top.
- A new hit on the ghost restarts the 3 s window and resets the age (today's rule); a glimpse moves the point and resets the age; a Focus notice ends the
  attack and the normal fight takes over (today's rule).
- Log: `TFBOT ghost-guess slot=<n> ghost=<g> age=<s> radius=<u> rounds=<k>` (at most 2 per second).

### D5 - the team learns
- When a bot's shot hurts an unnoticed ghost (`OnGhostDamaged` starts or restarts an Attack), every other living Special Force bot within 20 m of the
  hit point with a clear line from its eye gets a cue at the point +-10 % of its distance (`kind=team`); its own Check / Attack rules decide the rest.
- Log: `TFBOT ghost-cue slot=<n> ghost=<g> kind=team dist=<m> from=<slot>`.

## 3. Database changes
None.

## 4. API changes
None (no user message; everything is server side).

## 5. Environment variables
None. Test build only: server cvar `tf_dev_ghost_probe` (default 1; 0 = no probing, for the live tests of P15cf.9 that count checking shots).

## 6. Tests to define

- `client/tf_bot_selftest.cpp`: `TestGhostFocus` (every NoticeWhy x running), `TestProbeGap` (difficulty, evidence, roll 0 / 1), `TestScoreProbePoint`
  (each refusal: < 3 m, > 15 m, no line, near a teammate, in a teammate's line, probed recently; each bonus alone; NaN distance -> -1),
  `TestPickProbePoint` (empty, all -1, ties, the 3-best limit, roll 0 and 0.999), `TestProbeShots`, `TestProbeAllowed` (magazine 30: clip 10 ok, 9 not;
  magazine 1: clip 1 ok), `TestGuessPoint` (radius growth, cap 120, age 0 = 16, NaN age -> the cap), `TestGuessBurst`, `TestCheckPhaseNames` (probe).
- `server/bot/tf_bot_ghost_test.cpp` (`tf_test_ghostsf`): new checks `check probe <min>` (probes fired), `check probepoint` (every probe point 3 - 15 m,
  visible, not near a teammate), `check teamcue <slot>`, `check guess` (in Attack the aim points differ burst to burst, inside the radius),
  `check focus <yes|no>` (a seen target or not), and the setup modes `walk` / `run` already exist. Setup gets an optional `probe` word (probing on);
  without it the setup sets `tf_dev_ghost_probe 0`.
- **Existing tests that must change:** none of the self-test checks. The **existing live scenarios** of P15cf.9 that expect `check nocheck` or an exact
  `check shots` count would see probe shots; they keep passing only because the setup switches probing off (above). Any P15cf.9 scenario with a **walking** ghost in
  sight (`setup ... walk`, `check notice sight`) keeps its notice line (`NoticesGhost` is unchanged), but the bot then guesses instead of locking on (L3.5);
  if one of those scenarios also expects a focused fight, its expected result changes only after the human answers L3.5 yes (the developer lists them).

## 7. Files to create / change

- `game/primext/game_shared/bot/tf_bot_ghost.{h,cpp}` (D1, D2, D4 pure rules, `CheckPhase::Probe`).
- `game/primext/server/bot/tf_bot_ghost_run.cpp` (D3, D4, D5), `tf_bot.h` (state: probe ring, `nextProbeAt`, evidence time / point, counters),
  `tf_bot_perception.cpp` (D1), `tf_bot_team.cpp` (the Special Force death fed to the evidence), `server/tf_ghost_server.{h,cpp}` (`IsRunning`).
- `game/primext/server/bot/tf_bot_ghost_test.cpp`, `game/primext/client/tf_bot_selftest.cpp`, `game/primext/TACTICAL_FORCE.md` (the P15cf.9 bullet).

## 8. Contract

```cpp
namespace tf_bot {
enum class GhostFocus : unsigned char { None = 0, Glimpse, Focus };
GhostFocus FocusFor( NoticeWhy why, bool running );
const char *GhostFocusName( GhostFocus f );				// "none" "glimpse" "focus"
constexpr float kProbeGapMin = 4.0f, kProbeGapSpan = 4.0f, kProbeEvidenceFactor = 0.5f, kProbeEasyFactor = 1.5f, kEvidenceFresh = 20.0f, kEvidenceNearM = 15.0f;
constexpr float kProbeMinM = 3.0f, kProbeMaxM = 15.0f, kProbeTeammateM = 2.0f, kProbeTeammateLineDeg = 15.0f, kProbeRepeatM = 2.5f, kProbeRepeatS = 10.0f;
float ProbeGap( Difficulty d, bool evidenceNear, float roll );
struct ProbePointIn { float distU; bool clearLine, nearTeammate, inTeammateLine, probedRecently, behind, nearEvidence, narrow; };
float ScoreProbePoint( const ProbePointIn &in );			// -1 = not a candidate
int PickProbePoint( const float *score, int n, float roll );		// index or -1
int ProbeShots( WeaponKind k, float roll );
bool ProbeAllowed( int clip, int magazine );
constexpr float kGuessBaseU = 16.0f, kGuessMaxU = 120.0f, kGuessGap = 0.25f;
float GuessRadius( float ageSeconds );
Vec3 GuessPoint( const Vec3 &lastKnown, float ageSeconds, float rollA, float rollB );
int GuessBurst( WeaponKind k, float roll );
enum class CheckPhase : unsigned char { Listen = 0, Check, Attack, Probe };	// Probe appended
}
namespace tf_ghost_server { bool IsRunning( const CBasePlayer *pl ); }	// a living ghost above tf_speed::kRunThreshold, on the ground or a ladder
```

## 9. Evidence (test build, `tf_mode ghost`, bots, host Rebel with `tf_dev_ghost_reveal 1` only for screenshots)

1. `tf_test_ghostsf` lines for every new check (probe, team cue, guess, focus yes/no with a walking and a running ghost).
2. A natural match on cs_italy_cz and on de_dust2 (5 rounds each): the counts of `ghost-probe`, `ghost-cue kind=team|glimpse`, `ghost-guess`, and of
   focused fights (`TFBOT aim ... source=fight ghost=1`) only on running ghosts.
3. Screenshots: a Special Force bot turned toward a probe point behind it, the tracer / impact; a bot guessing around a ghost (reveal on).
4. Real-build smoke run.

## 10. Done when
Self-tests and the live checks pass; the natural matches show probing in every round with Special Force bots alive; build clean;
TACTICAL_FORCE.md updated; L3.1 - L3.7 answered.
