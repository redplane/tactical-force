# P15ce.1: A second player who joins too late restarts the round: architecture design

- **Task:** P15ce.1 (`plans/2026-12-21_2026-12-25/p15ce1-round-restart-on-join/`). No `description.txt` (no product-owner pass); the requirement
  is the human's words (2026-12-22, relayed by the coordinator), quoted below.
- **Depends on:** none. No file overlap with the other P15ce tasks.
- **Branches:** fork `tf/p15ce1-round-restart-on-join` from the latest `tf-base-N` (tf-base-318 at writing); hl `features/p15ce1-round-restart-on-join`.
- **Status: APPROVED** by the human 2026-12-22 (Q1.1 and Q1.2 as designed). No existing test changes. Build order: 7th (.2, .3, .5, .8, .4, .7, .1, .6, .9).
- **Author:** architect agent, 2026-12-22. Code read at fork `e7d6e1b6` (tf-base-318). No production code.

## Requirement (the human's words)

> For default gameplay (Assassination, Bomb defuse, ...), for now, if the host joins the game and second player join the game and he cannot respawn
> (due to time expiry), the round is not restarted. I want the round to restart.

## Goal

When the second human joins a Default (team-round) game after the 20 s late-spawn window, the running round is called off and a new round starts at
once, so he plays instead of waiting up to 2:30.

## Findings (code)

- Every Default game play (bomb defuse `CBombDefuseMode`, team rounds `CEliminationMode` in `server/gamerules/tf_mode.cpp:204/313`, VIP
  `CVipMode` in `server/gamerules/tf_vip_mode.cpp:180`) derives from `CTeamRoundModeBase` (`server/gamerules/tf_team_round_mode.h:15`), so one change
  covers all three.
- A round starts as soon as one player is on a team (`RoundThink`, `tf_team_round_mode.cpp:109-112`) and every mode passes
  `roundsWithOneTeam = true` (`tf_mode.cpp:207`, `:315`), so the host alone plays a real round with the clock running (2:30 by default, the
  only way it ends with nobody on the other team is the clock: `Why::TimeUp` / `TargetSaved`).
- A player put on a team is flagged in `m_joined` (`server/gamerules/tf_team_mode.cpp:87`, `:150`). In the Live phase `HandleJoiners`
  (`tf_team_round_mode.cpp:174-203`) lets him in only during the first 20 s (`tf_round_rules::CanLateSpawn`, `game_shared/tf_round_rules.cpp:99`,
  `kLateSpawnWindow` 20 s); later he is marked out of the round and killed to wait (`:191-201`), and `FPlayerCanRespawn` refuses every respawn outside
  Idle (`:49-52`). Nothing ever looks at **who** is already playing, so the second human waits for the clock: this is the reported behaviour.
- Counter-Strike solves the same case with "Game Commencing" (ReGameDLL `CheckWinConditions`: when the server goes from no opponents to opponents the
  round is restarted). TF has no equivalent.

## Decisions

| # | Decision |
|---|---|
| D1.1 | New pure rule `tf_round_rules::RestartForJoiner( const JoinFacts & )` (in `game_shared/tf_round_rules.{h,cpp}`, both DLLs): **true** when the joiner is a human, he cannot late-spawn (`!CanLateSpawn( into )`), the phase is Live, and the round in progress has **at most one human taking part** (`humansInRound <= 1`: the host alone, with or without bots). Default of Q1.1. |
| D1.2 | `HandleJoiners` evaluates the rule for every waiting joiner **before** killing him; on true it calls a new private `CTeamRoundModeBase::VoidRound( int joiner )` and stops looking at the other joiners (the restart takes them all in). Bots never trigger it (`FL_FAKECLIENT`). |
| D1.3 | `VoidRound`: the round is called off, not decided: no winner, no score, no mission image, no kill cam, no `tf_bot_team::OnRoundEnd`; `m_round` is decremented so the next `StartRound` reuses the same round number (the match target counts only played rounds); center print "Game commencing" to everyone; phase `Ended` with `m_phaseEnd = now + kVoidRestartDelay` (3 s, CS "Game will restart in 3 seconds"); `SendRound( nullptr )`. The existing `Ended` branch of `RoundThink` then calls `StartRound`, which respawns everybody on a team, the joiner included (`m_inRound` true for all). Default of Q1.2. |
| D1.4 | During the 3 s the joiner is dead and waiting exactly as today (he is killed by the existing code path only when the rule says no; with the rule true he is **not** killed: he stays as he is, dead or not yet spawned, and spawns with the others at `StartRound`). |
| D1.5 | Log: `TFROUND void why=joiner player=<i> humans=<n> into=<s> round=<r>`; the existing `TFROUND start round=<r>` follows 3 s later. |
| D1.6 | SP / MP: team rounds exist only in multiplayer (`CHalfLifeRules` has no round modes); nothing to mirror in single-player. Stated, not a gap. |

## Contract

```cpp
// game_shared/tf_round_rules.h (P15ce.1)
struct JoinFacts { bool human; float secondsIntoLive; bool live; int humansInRound; };	// humansInRound: humans with m_inRound true, the joiner excluded
bool RestartForJoiner( const JoinFacts &f );	// human && live && !CanLateSpawn( secondsIntoLive ) && humansInRound <= 1
constexpr float kVoidRestartDelay = 3.0f;	// seconds between the void and the new round

// server/gamerules/tf_team_round_mode.h (private)
int HumansInRound( int exceptIndex ) const;	// m_inRound && !FL_FAKECLIENT
void VoidRound( int joiner );
```

## Tests to define

- `client/tf_bomb_selftest.cpp` new `TestRestartForJoiner()` (beside `TestLateJoin`, wired in the same runner): bot joiner -> false; human at 19.9 s ->
  false (he spawns); human at 20.0 s with 0 or 1 human in the round -> true; with 2 humans -> false; not live (Freeze, Ended, Idle) -> false;
  negative time -> false (CanLateSpawn true).
- Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900): listen server `de_dust2` (bomb defuse) and an `as_`
  map (VIP) with `tf_bot_quota 0`; host joins; a second client joins after 25 s: `TFROUND void why=joiner ...`, then `TFROUND start` 3 s later with
  players=2, and screenshots of both clients alive. Repeat with `tf_bot_quota_mode fill` (bots on both teams): the second human still restarts the
  round (Q1.1 default). A third human joining late: no void, he waits (log `spawn=0`). Real-build smoke run (quiet `engine.log`, no Host_Error).

## Existing tests that must change

None.

## Files to create / change (fork)

- `game_shared/tf_round_rules.h`, `game_shared/tf_round_rules.cpp`: `JoinFacts`, `RestartForJoiner`, `kVoidRestartDelay`.
- `server/gamerules/tf_team_round_mode.h`, `.cpp`: `HumansInRound`, `VoidRound`, the call in `HandleJoiners`.
- `client/tf_bomb_selftest.cpp`: `TestRestartForJoiner`.
- `TACTICAL_FORCE.md`: the round section gains the void-round rule.
- hl: `CLAUDE.md` and the three agent wiring blocks are not changed (no new convention).

## Decisions of the human (2026-12-22, relayed by the coordinator)

- **Q1.1** Approved as designed: a late human restarts the round while at most one human takes part in it, bots or not.
- **Q1.2** Approved as designed: the round is void (not counted, no winner or score, same round number), "Game commencing", the new round after 3 s.

## Done when

Self-test passes; the evidence shows the void and the restart with and without bots, and the third human waiting; clean x64 test and real builds;
conventions met.
