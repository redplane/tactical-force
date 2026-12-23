# P15cf.9: Special Force bots hunt ghosts by "shooting to check": architecture design

- **Task:** P15cf.9 (`plans/2026-12-21_2026-12-25/p15cf9-ghost-special-force-bots/`), feature F15cf.9. Bots and Ghost are multiplayer only.
- **Depends on:** P15cf.4 (bands, weapon kinds, `WantTriggerMode`), P15cf.7 (still tracking, `IsGhost`, the radar exclusion), P15cf.8 (the ghost run).
  P15cf.10 reads its "aware" answer.
- **Branches:** fork `tf/p15cf9-ghost-special-force-bots` from the latest `tf-base-N` (after P15cf.8); hl `features/p15cf9-ghost-special-force-bots`.
- **Status: ready.** No existing self-test changes. The aim factor is proposed in D9.4 (delegated by the human).
- **Author:** architect agent, 2026-12-23. Code read at fork `0ba6877b` (tf-base-327). No production code.

## Goal

In a Ghost match a Special Force bot knows a ghost only through what a player could sense (sight within 10 m of a moving ghost, 3 m, a hit, his
running footsteps), aims worse at him, answers an unseen ghost's noise or hit with 2-3 single checking shots, and attacks around the last hit point
for 3 s (extended by every new hit) once a checking shot draws blood; its mission roles stay.

## Findings (code)

- A bot's knowledge comes only from `tf_bot_perception::Update` (`server/bot/tf_bot_perception.cpp`): Seen (`Sees`: the view cone `tf_bot_fov` and
  a clear trace), the radar (unused since Q-B12), Heard (`CSoundEnt` combat and player sounds; a footstep within 400 u x the difficulty's hearing;
  ent -1, the position +-10 %), Hit (`tf_bot_manager::OnDamaged` -> `NoteHit` / `OnHit`, the attacker's eye), and **Server**: the nearest 8 hostile
  players' positions every tick plus the pre-aim toward them (lines 419-450, Q-B12). Firing needs a fresh Seen entry (`Memory::CanAimAt`).
- The aim error is `AimShot` -> `tf_bot::BotAimDirection( axis, accuracyPct, crouched, rolls )` with `BotAimAccuracy( d, weaponId, timeOnTarget )`
  (`game_shared/bot/tf_bot_aim.h`).
- Damage dealt by a bot is not reported to the bot today (only damage taken, `OnDamaged`).
- The fight (`FightStep`) needs an entity target; `LastSeenStep` already fires at a point for a moment after a target is lost (6.9.2); `FriendInLine`
  stops any shot with a teammate in the line; the flash state (`SightNow`) blinds the bot.

## Decisions

| # | Decision |
|---|---|
| D9.1 | **Scope:** everything below applies only when `tf_ghost_server::MatchOn()`, to Special Force bots, about living ghosts. Other game plays and Rebel bots are unchanged. |
| D9.2 | **No cheating knowledge:** no Server note and no pre-aim for a ghost (the Q-B12 loop skips `IsGhost` targets); the radar never spots him (P15cf.7). A still ghost is never noted from sight or proximity. |
| D9.3 | **Notice rule** (`tf_bot::NoticesGhost`, decision 20): hit by him in the last `kHitNoticeSeconds` 1.5 s -> noticed (even when still); else still -> no; else within `kGhostTouchM` 3 m (118 u, any direction, no trace) -> noticed; else `Sees` (cone and trace) and within `kGhostSightM` 10 m (394 u) -> noticed; else no. A noticed ghost is noted as Seen (fire allowed after the reaction time); when the rule fails the entry ages to LastSeen (the last spot it knew) as for any lost enemy. |
| D9.4 | **Worse aim** against a ghost: the accuracy passed to `BotAimDirection` is multiplied by `kGhostAimFactor` 0.5 (expert 64-68 % -> 32-34 % at the 20 m reference). Reason: a 5-10 % shimmer is far harder to hold the sight on than a full body; the factor halves the hit share at 20 m, while at knife range (under 3 m) the cone still lands most rays, so the bot stays a fair fighter, not a helpless one. Shown in the evidence (`TFBOT aim ... ghost=1 accuracy=`). |
| D9.5 | **Hearing his run:** each server frame, for each ghost whose footsteps are heard (`tf_speed::FootstepHeard`: on the ground above 75 u/s, i.e. running; a walking ghost is silent), each living, not deaf, not blind Special Force bot within `kFootstepReachU` 400 u x the difficulty's `hearing` gets a **cue**: the ghost's position +-10 % of the distance, the time and the ghost's index (at most one cue per ghost and bot every `kCueGap` 0.5 s). Only ghosts make cues, so a teammate's steps never start a check (edge case 1). The generic Heard note from `CSoundEnt` is unchanged. |
| D9.6 | **Hit cue:** a Special Force bot hit by a ghost it does not notice after `kHitNoticeSeconds` (he slipped away) gets a cue at the hit direction (the attacker's position at the hit +-10 %). |
| D9.7 | **Shoot to check** (decision 24), a per-bot state `Listen -> Check -> Attack -> Listen`: in Listen, the freshest cue younger than `kCueMaxAge` 1.5 s (ties: the nearest) starts a Check, unless the bot fights a Seen target, is blind (`SightNow` not Clear), or checked less than `kCheckRearm` 1.0 s ago. Check: turn to the cue point, then fire `CheckShots` = 1 for a shotgun, else 2 or 3 (rolled 50 / 50), one shot every `kCheckShotGap` 0.35 s, each in Semi (`WantTriggerMode` Semi when the weapon has it, P15cf.4) or as a one-command tap when it has no Semi; no shot with a teammate in the line (`FriendInLine`); the magazine and reloads as today. No hit after the last shot -> Listen (no spray). |
| D9.8 | **Damaging him:** `tf_bot_manager::OnDamageDealt( attacker, victim, damage )` (new, called from `CBasePlayer::TakeDamage` for every victim) tells a Special Force bot that its bullet hurt a ghost (blood shows there): Attack phase until `now + kAttackWindow` 3 s with the attack point = the ghost's origin at the hit; each further hit moves the point and restarts the 3 s. In Attack the bot fights with its P15cf.4 behaviour at the point (band, fire mode, zoom from the distance to the point; the aim error with D9.4) through the last-seen fire path, and the notice rule may turn him into a Seen target at any moment. The window running out -> Listen. |
| D9.9 | **Mission:** the check and attack are an overlay on the current role (Defend, Hunt, DropGuard P15cf.1, Defuse, the VIP escort): a bot keeps its task and position; Defuse and the VIP never check (they keep their action), a Camp / Defend / DropGuard bot checks from its spot. |
| D9.10 | **Awareness for P15cf.10:** `tf_ghost_bot::SfAwareOf( ghostIndex )` = the number of Special Force bots that currently notice him (D9.3) or are in Attack on him; P15cf.10 adds the humans' part. |
| D9.11 | **Logs** (both builds, `at_console`): `TFBOT ghost-notice slot= ghost= why=hit|touch|sight dist=`, `TFBOT ghost-cue slot= ghost= kind=step|hit dist=`, `TFBOT ghost-check slot= ghost= shots=<n> mode=semi|tap|shotgun`, `TFBOT ghost-hit slot= ghost= until=+3.0`, `TFBOT ghost-attack-end slot= ghost= why=window|noticed|dead|round`. |

## Database changes / API changes / Environment variables

None. Test build only: `tf_test_ghostsf`.

## Contract

```cpp
// game_shared/bot/tf_bot_ghost.h (new, pure, both DLLs)
namespace tf_bot
{
constexpr float kGhostSightM = 10.0f, kGhostTouchM = 3.0f, kHitNoticeSeconds = 1.5f, kGhostAimFactor = 0.5f;
constexpr float kFootstepReachU = 400.0f, kCueGap = 0.5f, kCueMaxAge = 1.5f, kCheckRearm = 1.0f, kCheckShotGap = 0.35f, kAttackWindow = 3.0f;
enum class NoticeWhy : unsigned char { None = 0, Hit, Touch, Sight };
NoticeWhy NoticesGhost( bool still, float distU, bool sees, float sinceHitByHim );	// D9.3
float GhostAimAccuracy( float accuracyPct );					// x kGhostAimFactor, clamped 0..100
int CheckShots( WeaponKind k, float roll );					// shotgun 1; else 2 (roll < 0.5) or 3
struct Cue { int ghost; Vec3 pos; float time; float dist; };
int PickCue( const Cue *c, int n, float now );				// the freshest under kCueMaxAge, ties the nearest; -1 none
enum class CheckPhase : unsigned char { Listen = 0, Check, Attack };
struct CheckState { CheckPhase phase = CheckPhase::Listen; int ghost = 0; Vec3 point = {}; int shotsLeft = 0; float nextShotAt = 0, attackUntil = 0, lastCheckEnd = -100; };
void OnCue( CheckState &s, const Cue &c, int shots, float now, bool fighting, bool blind );	// Listen -> Check (rules of D9.7)
void OnShotFired( CheckState &s, float now );					// shotsLeft - 1, next shot time; 0 left -> Listen (lastCheckEnd = now)
void OnHitGhost( CheckState &s, int ghost, const Vec3 &at, float now );	// -> Attack, attackUntil = now + kAttackWindow (restart)
void Tick( CheckState &s, float now );						// Attack past attackUntil -> Listen
const char *CheckPhaseName( CheckPhase p );
}

// server/bot/tf_bot_manager.h
void OnDamageDealt( CBasePlayer *attacker, CBasePlayer *victim, float damage );	// D9.8 (any victim; only a bot attacker in a Ghost match acts)
// server/bot/tf_bot_ghost_server.h (new, server; not tf_bot_ghost.h: "bot/tf_bot_ghost.h" already names the pure header)
namespace tf_ghost_bot
{
void Frame( void );					// D9.5: the footstep cues
int SfAwareOf( int ghostIndex );			// D9.10
}
// CTfBot (server/bot/tf_bot.h, members in server/bot/tf_bot_ghost_run.cpp): tf_bot::CheckState m_ghostCheck; bool GhostCheckStep( CBasePlayer *pl, float dt );
```

## Files to create / change (fork)

- New: `game_shared/bot/tf_bot_ghost.{h,cpp}`, `server/bot/tf_bot_ghost_server.h`, `server/bot/tf_bot_ghost_run.cpp` (all globbed).
- `server/bot/tf_bot_perception.cpp` (D9.2, D9.3), `server/bot/tf_bot_brain.cpp` (`GhostCheckStep` before the fight; the aim factor in `AimShot`),
  `server/bot/tf_bot_manager.{h,cpp}` (`OnDamageDealt`, `tf_ghost_bot::Frame` in `Frame`), `server/player.cpp` (`TakeDamage` calls `OnDamageDealt`).
- New `server/bot/tf_bot_ghost_test.cpp`: `tf_test_ghostsf` (test build).
- `client/tf_bot_selftest.cpp`: tests below; `TACTICAL_FORCE.md`; hl: gitlink bump, plan, evidence.

## Tests to define

Client self-test `tf_bot_selftest` (pure):
- `TestNoticesGhost`: still at 1 m, seen -> None; still, hit 1.0 s ago -> Hit; moving at 2.9 m unseen -> Touch; moving at 3.1 m unseen -> None;
  moving, seen at 9.9 m -> Sight; seen at 10.1 m -> None; hit 1.6 s ago and still -> None; NaN distance -> None.
- `TestGhostAim`: 64 -> 32, 68 -> 34, 0 -> 0, 150 -> 75 (clamped input), NaN -> 0.
- `TestCheckShots`: shotgun 1 for any roll; rifle 2 (roll 0.2), 3 (roll 0.8); SMG and sniper the same as rifle.
- `TestPickCue`: the freshest wins; equal time -> the nearest; a cue older than 1.5 s ignored; none -> -1.
- `TestCheckState`: Listen + cue -> Check with the shots; a fight or blindness blocks it; a check less than 1.0 s after the last one is blocked;
  shots counted down to Listen; a hit during Check -> Attack until +3; a second hit at +2 -> until +5; Tick at +5.01 -> Listen; a hit in Listen ->
  Attack.

Server in-game test `tf_test_ghostsf` (test build, `tf_mode ghost`, Special Force bots and a bot or dummy ghost; `TFGHOSTSFTEST ok|FAIL`): a still ghost
at 2 m in front of a bot is never in its memory; a ghost walking at 8 m in view is noticed, at 12 m not; a running ghost behind the bot at 6 m
produces a cue and 2-3 checking shots; a checking shot that hits starts Attack and it ends 3 s after the last hit; a Special Force teammate running
behind the bot never produces a cue; a flashed bot does not check until the flash ends.

Existing tests that must change: none. `TestNavSourcePriority` keeps passing.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, a de_ map with a `.pwf`)

A Ghost round with a human or bot ghost and Special Force bots: log lines of a bot hearing a running ghost and firing 2-3 single shots; a hit (blood
screenshot) turning into an attack that ends 3 s after the last hit; a still ghost next to a bot not being noticed; a ghost hitting a bot being
noticed; `TFBOT aim ... ghost=1` lines with the halved accuracy; the self-test and `tf_test_ghostsf` PASS lines; real-build and single-player smoke
runs.

## Done when

The self-tests and `tf_test_ghostsf` pass, the evidence shows the senses, the checks, the attack window and the aim factor, both builds and the smoke
runs are clean, `TACTICAL_FORCE.md` documents the Special Force bot rules in Ghost.
