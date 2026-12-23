# P15cf.10: Rebel bots play as ghosts: stalk, strike, flee a lost fight: architecture design

- **Task:** P15cf.10 (`plans/2026-12-21_2026-12-25/p15cf10-ghost-rebel-bots/`), feature F15cf.10. Bots and Ghost are multiplayer only.
- **Depends on:** P15cf.1 (fetch, carrier), P15cf.6 (knife + 1 flashbang), P15cf.7 (still = hidden), P15cf.8 (the ghost run), P15cf.9 (what the
  Special Force bots notice, `SfAwareOf`). Last in the human's order.
- **Branches:** fork `tf/p15cf10-ghost-rebel-bots` from the latest `tf-base-N` (after P15cf.9); hl `features/p15cf10-ghost-rebel-bots`.
- **Status: ready.** No existing self-test changes. The numbers the description left to the architect are named in D10.3, D10.6, D10.8 and D10.9.
- **Author:** architect agent, 2026-12-23. Code read at fork `0ba6877b` (tf-base-327). No production code.

## Goal

In a Ghost match a Rebel bot walks (silent, 5 %) unless it is safe to run, stands still to ambush or hide, charges a Special Force player with the
knife only when the attack is safe (from behind or the side, or a busy target), may flash him first, flees a lost fight to a spot out of sight more
than 15 m away and resumes after 10 s of quiet, and still plays the map's mission (carry, fetch and plant the bomb; hunt the VIP; eliminate).

## Findings (code)

- Every bot movement ends in `CTfBot::Send( pl, forward, side, up, buttons, dt )` (`server/bot/tf_bot.cpp:96`) with `forward` / `side` scaled to
  `pev->maxspeed` by the callers (`WalkTo`, the mission steps, the retreat), so one cap there turns every run into a walk.
- The knife fight is `MeleeFightStep` (P15as.4: approach into reach, slash only); target choice `tf_bot::PickTarget` already doubles the score of the
  VIP and the C4 carrier (`TargetInfo::isVip`).
- The Retreat task (`BeginRetreat` / `PickRetreat`, `server/bot/tf_bot_retreat.cpp:174-320`) walks the graph to the nearest node out of one threat's
  line of fire within `kRetreatRadius`, the first legs leading away from him, no ladder: the base of the flee spot search.
- The grenade planner has opportunity kinds (`tf_bot::Opportunity`, `game_shared/bot/tf_bot_grenade.h`) and the flash landing search; P15cf.5's
  `ThrowChance` applies to whatever a bot carries.
- The mission decision for the Rebels (`tf_bot::Decide`) gives the carrier Carry / Rush (Rush below `kRushLeft` 40 s), the fetcher Fetch, the others
  Escort (P15cf.1: with the bomb dropped, escort to it); on as_ the Rebel bots hunt or guard zones (`DecideVip`); on cs_ they roam / hunt.
- A bot's knowledge of the Special Force is its memory (Seen, LastSeen, Heard, Hit; the Server source also lists every enemy, Q-B12).

## Decisions

| # | Decision |
|---|---|
| D10.1 | **Scope:** applies to Rebel bots while `tf_ghost_server::IsGhost( pl )`. Rebel bots in other game plays are unchanged. |
| D10.2 | **What the bot may use** (the description's ALWAYS line): its judgements use only Special Force players in its memory from its own senses: Seen / LastSeen younger than `kSfFresh` 3 s, Heard and Hit younger than 3 s. The Server source (Q-B12) is not used for these judgements (it may still guide the mission walk as today). For a Special Force player it knows, "his view" uses that player's real eye and aim angles (a human in the ghost's place sees where a visible enemy looks). |
| D10.3 | **Safe to run** (decision 26): no known Special Force player within `kSafeRunM` 20 m (787 u) and the bot not in any known Special Force player's view. "In his view" = within `kSfViewHalfDeg` 50 degrees of his aim direction and a clear trace from his eye to the bot's chest (a 100-degree cone: a 90-degree screen plus the edge of the eye). Not safe -> the bot walks: `Send` caps the horizontal command at `tf_speed::kMinMaxSpeed` 68.75 u/s (silent, 5 %); safe -> full run (162.25 u/s, 10 %, heard). Evaluated at 10 Hz with a `kRunHold` 1.0 s hold before it starts running again (no walk / run flicker at 20 m). |
| D10.4 | **Ambush and hiding:** when the bot waits (an aware, facing target D10.6; the flee spot D10.8; the mission's Camp / Guard / zone-guard orders; the freeze), it sends no movement at all, so it is still and not sent to the Special Force (P15cf.7). |
| D10.5 | **Targets:** as `PickTarget` today (the VIP and the carrier already score double); on as_ the VIP is attacked first whenever the attack on him is safe (D10.6), on cs_ the bots hunt the Special Force (`Hunt` role, walking), on de_ the mission comes first (D10.9). |
| D10.6 | **Attack safe** (`tf_bot::GhostAttackSafe`): the target is within `kChargeM` 10 m (394 u: 2.4 s at the ghost run), and **unaware**: the bot is outside his view (D10.3 cone), or he is busy: reloading, planting / defusing, blinded by a flash, or aiming more than `kBusyOffDeg` 30 degrees off the bot while firing at someone else; and no other known Special Force player has the bot in view. Safe -> the bot runs straight at him and knifes (`MeleeFightStep`, slash). Not safe and he is aware and facing the bot -> it waits still (D10.4) or circles: walks sideways to his flank for `kCircleSeconds` 2 s, then re-tests. Not safe because he is farther than 10 m -> it stalks: walks toward his back (the point `kStalkBackU` 128 u behind him) along the graph. |
| D10.7 | **Flash before the charge:** when a charge is about to start against a target that is aware or within 20 m of another Special Force player, and the bot carries a flashbang, it plans a flash with a new grenade opportunity `Opportunity::GhostCharge` (appended): the existing flash landing search and safety, the P15cf.5 chance and cooldown; the charge starts when the flash goes off or after `kFlashWaitMax` 2 s. |
| D10.8 | **Flee** (decision 25, `tf_bot::ShouldFlee`): health < `kFleeHealth` 40 and at least one Special Force player has seen it (a Special Force bot noticing it, P15cf.9 `SfAwareOf` >= 1, or a known human Special Force who had it in view while it moved or hit it in the last 3 s), or 2 or more Special Force players aware of it (the same two sources summed). The flee spot: the Retreat search with all aware players as threats: a node with no clear trace from any aware player's eye, more than `kFleeMinPathM` 15 m (591 u) along the graph, the nearest such by path within `kFleeSearchU` 2400 u; at the spot it stands still. It resumes the mission after `kResumeQuiet` 10 s without seeing or hearing a Special Force player (Seen / Heard / Hit notes). A flee does not start again within `kFleeCooldown` 12 s of the last resume; in the cooldown, and when no flee spot exists, it fights back with the knife when attacked (no freeze, no suicidal charge: it never charges an aware target, D10.6). The carrier keeps the bomb while fleeing (no drop). Reasons: 15 m and 10 s are the human's; 12 s is longer than the 10 s quiet wait, so a bot cannot flee, resume and flee again inside one engagement; 2400 u keeps the search to the bot's neighbourhood (the graph search budget). |
| D10.9 | **Mission:** de_: the carrier walks and hides (avoids fights: a safe attack only when the target blocks the path to the site), the fetcher fetches (P15cf.1), the others escort walking. **Risky plant:** the carrier runs (ignores D10.3) when the round time left is below `max( kGhostRushLeft 45 s, pathToSite / kMinMaxSpeed + kPlantSlack 10 s )`: at the walk speed he would not reach the site and plant in time otherwise. as_: hunt the VIP (D10.5). cs_: hunt (walking unless safe). Only one Rebel left: the same rules. |
| D10.10 | **Logs** (both builds, on change, `at_console`): `TFBOT ghost-move slot= mode=walk|run|still why=sf-near|in-view|safe|ambush|hide|rush-plant`, `TFBOT ghost-attack slot= target= why=behind|side|busy|vip dist=`, `TFBOT ghost-flee slot= health= aware= spot=<node> path=<m>`, `TFBOT ghost-resume slot= quiet=10.0`, `TFBOT ghost-flash slot= target=`. |

## Database changes / API changes / Environment variables

None. Test build only: `tf_test_ghostrebel`.

## Contract

```cpp
// game_shared/bot/tf_bot_ghost.h (P15cf.9 file)
constexpr float kSfFresh = 3.0f, kSafeRunM = 20.0f, kSfViewHalfDeg = 50.0f, kRunHold = 1.0f;
constexpr float kChargeM = 10.0f, kBusyOffDeg = 30.0f, kCircleSeconds = 2.0f, kStalkBackU = 128.0f, kFlashWaitMax = 2.0f;
constexpr float kFleeHealth = 40.0f, kFleeMinPathM = 15.0f, kFleeSearchU = 2400.0f, kResumeQuiet = 10.0f, kFleeCooldown = 12.0f;
constexpr float kGhostRushLeft = 45.0f, kPlantSlack = 10.0f;
bool InSfView( float angleOffAimDeg, bool clearTrace );				// angle <= kSfViewHalfDeg && trace
bool SafeToRun( float nearestKnownSfU, bool inAnyKnownSfView );			// D10.3 (no known SF: nearest = +inf)
struct AttackIn { float distU; bool inHisView, reloading, plantingOrDefusing, blinded, firingElsewhere; float aimOffDeg; bool otherSfSeesMe; };
bool GhostAttackSafe( const AttackIn &in );					// D10.6
bool ShouldFlee( float health, int sfSeenMe, int sfAware, float sinceLastResume );	// D10.8
bool FleeSpotOk( float pathU, bool visibleFromAnyAware );			// pathU > kFleeMinPathM in units && !visible
bool ShouldResume( float quietSeconds );					// >= kResumeQuiet
bool CarrierMustRush( float roundLeft, float pathToSiteU );			// D10.9
// game_shared/bot/tf_bot_grenade.h: Opportunity gains GhostCharge (appended), OpportunityName "ghost-charge"

// CTfBot (server/bot/tf_bot.h; members in server/bot/tf_bot_ghost_run.cpp)
float m_moveCap = 0.0f;			// > 0: Send caps the horizontal command (D10.3)
void GhostRebelStep( CBasePlayer *pl, float now );	// 10 Hz: run / walk / still, attack test, flee state
bool PickFleeSpot( CBasePlayer *pl );			// D10.8, on the PickRetreat machinery with several threats
// server/bot/tf_bot_ghost_server.h (P15cf.9 file)
int SfSeenBy( int ghostIndex, float now );		// humans + bots that saw him (D10.8 "seen")
int SfAware( int ghostIndex, float now );		// SfAwareOf + the humans' part
```

## Files to change (fork)

- `game_shared/bot/tf_bot_ghost.{h,cpp}`, `game_shared/bot/tf_bot_grenade.{h,cpp}` (the opportunity).
- `server/bot/tf_bot_ghost_run.cpp`, `server/bot/tf_bot_ghost_server.h`, `server/bot/tf_bot.{h,cpp}` (`m_moveCap` in `Send`),
  `server/bot/tf_bot_brain.cpp` (`GhostRebelStep` before the fight / mission steps), `server/bot/tf_bot_retreat.cpp` (a multi-threat variant of
  `PickRetreat` with the minimum path length), `server/bot/tf_bot_mission_run.cpp` (the risky plant), `server/bot/tf_bot_grenade_run.cpp`
  (`GhostCharge`).
- New `server/bot/tf_bot_ghost_rebel_test.cpp`: `tf_test_ghostrebel` (test build).
- `client/tf_bot_selftest.cpp`: tests below; `TACTICAL_FORCE.md`; hl: gitlink bump, plan, evidence.

## Tests to define

Client self-test `tf_bot_selftest` (pure):
- `TestSafeToRun`: nearest known SF 19.9 m -> walk; 20.1 m and not in view -> run; 50 m but in view -> walk; none known -> run.
- `TestInSfView`: 49 degrees and clear -> in; 51 -> out; 10 degrees blocked -> out.
- `TestGhostAttackSafe`: 9 m, behind (not in view), nobody else -> safe; 11 m -> not; in his view, not busy -> not; in view but reloading / planting /
  blinded -> safe; in view, firing elsewhere 31 degrees off -> safe, 29 -> not; another SF sees the bot -> not.
- `TestShouldFlee`: health 39 seen by 1 -> flee; 40 seen -> no; 100 aware 2 -> flee; 100 aware 1 -> no; health 10 seen 0 aware 0 -> no; a flee
  condition 11.9 s after a resume -> no, 12 s -> yes.
- `TestFleeSpot`: path 590 u -> no; 592 u not visible -> yes; visible -> no. `ShouldResume` 9.9 / 10.0.
- `TestCarrierMustRush`: 44 s left, short path -> rush; 60 s left, path 1650 u (24 s walk + 10) -> no; 30 s left -> rush; path 3000 u at 50 s (43.6 +
  10 = 53.6 > 50) -> rush.

Server in-game test `tf_test_ghostrebel` (test build, `tf_mode ghost`, a de_ map with a `.pwf`, one Rebel bot and dummy / bot Special Force;
`TFGHOSTREBELTEST ok|FAIL`): the Rebel bot walks (speed <= 70 u/s) with a Special Force 15 m away and runs (about 162) with none within 20 m; it
charges a dummy facing away at 8 m and slashes; it does not charge a dummy facing it, and stands still (`IsGhost` still true after 0.3 s); at health
30 after a hit it flees to a node more than 15 m away out of the dummy's sight, stands still and resumes 10 s after the last sighting; the carrier
with 30 s left runs to the site.

Existing tests that must change: none. `TestNavSourcePriority` keeps passing.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch)

A Ghost round on a de_ map and an as_ map (both with a `.pwf`) with Rebel bots: log lines and screenshots of a Rebel bot walking near the Special Force,
running when safe, charging a Special Force player from behind, fleeing at low health to a spot out of sight, resuming after 10 s, and planting the
bomb; on as_ a VIP attack; the self-test and `tf_test_ghostrebel` PASS lines; real-build and single-player smoke runs.

## Done when

The self-tests and `tf_test_ghostrebel` pass, the evidence shows each behaviour and the mission kept, both builds and the smoke runs are clean,
`TACTICAL_FORCE.md` documents the Rebel bot rules in Ghost.
