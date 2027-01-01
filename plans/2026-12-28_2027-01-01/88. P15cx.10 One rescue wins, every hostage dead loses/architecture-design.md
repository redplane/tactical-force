# 88. P15cx.10 One rescue wins, every hostage dead loses - architecture design

- **Task:** folder 88, P15cx.10 (feature number to be given by the product owner; proposed F69). Decisions **H184** (the human's win rule),
  **H187** (a zone run counts), **H188** (HUD and texts), **H189** (Rebel bots keep the zones) in `hostage-rescue-p15cx/proposal.md` section 5b.
  Replaces task 87 together with task 89 (87 is cancelled by the human 2027-01-01).
- **`description.txt`:** to be written by the product owner from this design and the proposal (the human's words are quoted there).
- **Depends on:** 86 (merged, PrimeXT `tf-base-486`). **Needed by:** 89 (its evidence is measured under this rule), 73.
- **Status:** ready ("Do it, I care about the final result"). **To confirm with the human (not blocking):** H187 (a hostage that reaches a
  zone alone also wins the round) and H189 (one Rebel keeper per zone).
- **Code read:** `tf-base-486`: `game_shared/tf_round_rules.{h,cpp}` (`HostageCounts`, `HostageTarget`, `DecideHostage`),
  `server/tf_hostage_server.cpp` (`g_target`, `Counts`, `SendCountsTo`, `target-reached`), `game_shared/tf_hostage_rules.{h,cpp}`
  (`EncodeCounts` 5 bytes, `DecodeHostageMsg`, `RoundEndText`), `client/hud_panels.cpp`, `client/hud_panels_draw.cpp` (the "/ n" suffix),
  `server/bot/tf_bot_team.cpp` and `tf_bot_route_ambush_server.cpp` (the Rebel ambush of task 71).
- **Conventions followed:** `CLAUDE.md` (fork workflow, test build for evidence, `TF...` logs in both builds, pure rules checked by the client
  self-tests), the P15cv.3 layout of the round rule.

## Goal

A hostage round is won by Special Force at the **first** rescued hostage or when every Rebel is dead; the Rebels win only when **every
hostage** is dead, when every Special Force player is dead, or when the clock runs out with no rescue. The HUD, the round-end texts and the
Rebel bots follow.

## The rule (H184, human 2027-01-01; replaces P15cv.3's ceil( N / 2 ) targets, C2, H124's targets)

With **N** hostages at round start (N = 0: the elimination rows, as today):

| First event | Result | Why (`tf_round_rules::Why`) |
|---|---|---|
| a hostage is rescued (led into a zone, a run-ahead, or a zone run alone: H187) | Special Force | `HostagesRescued` ("hostages-rescued") |
| every Rebel dead | Special Force | `RebelsEliminated` |
| every hostage dead (any death counts, as H124) | Rebels | `HostagesKilled` ("hostages-killed") |
| every Special Force player dead | Rebels | `SfEliminated` |
| the clock out, no rescue (at least one hostage alive, both teams alive) | Rebels | `HostagesNotRescued` (human answer 1) |

Both teams eliminated in one frame: the elimination tie rule (draw), unchanged. The first target event is latched in the hostage's own think
as today (`target-reached`, `target-late`). Default and Ghost on cs_ maps and `tf_mode hostage` on any map alike; multiplayer only (H3).

## Database changes

None.

## API changes

No message format change. `TFHostage` kind 0 keeps its 5 bytes (kind, alive, rescued, dead, target); the target byte now carries the
**rescue target (1)**; the client draws DEAD's target as **alive + rescued + dead** (= N). Who receives it is unchanged (Special Force and
team-less spectators, H129).

## Environment variables

None.

## Design

### 1. Pure rule (`game_shared/tf_round_rules.{h,cpp}`)

```cpp
namespace tf_round_rules
{
int HostageRescueTarget( int startCount );	// 1 for n > 0, else 0 (H184)
int HostageKillTarget( int startCount );	// n for n > 0, else 0 (every hostage)
struct HostageCounts { int total, alive, rescued, dead; int rescueTarget = 0; int killTarget = 0; HostageFirst first = HostageFirst::None; };
// first match wins: nobody on a team -> none; the one-team rule off and a team empty -> none; total == 0 -> DecideElimination;
// first == Rescued (rescued >= rescueTarget) -> Special Force / HostagesRescued; first == Killed (dead >= killTarget) -> Rebel / HostagesKilled;
// every Rebel dead -> Special Force / RebelsEliminated; every Special Force dead -> Rebel / SfEliminated (both in one frame: the tie rule);
// the clock out -> Rebel / HostagesNotRescued
Decision DecideHostage( const Counts &c, const HostageCounts &h, bool clockExpired, bool roundsWithOneTeam );
}
```

`HostageTarget` (ceil( N / 2 )) is removed; its callers move to the two functions. `Why` is unchanged (no new reason).

### 2. Server (`server/tf_hostage_server.{h,cpp}`)

- `g_target` becomes `g_rescueTarget` / `g_killTarget`, taken at round start from the created count; `Counts()` fills both; the latch of the
  first event: `Rescued` at the first rescue (`rescued >= 1`), `Killed` when `dead >= N`; log
  `TFHOSTAGE target-reached kind=rescued|killed count=%d target=%d` as today (target = the matching one), `TFHOSTAGE target round=%d hostages=%d rescue=1 kill=%d`.
- `SendCountsTo`: the target byte = `g_rescueTarget`. `TargetOf()` returns the rescue target; a new `KillTargetOf()`.
- The zone run alone (task 69) and the run-ahead already raise `Rescued`: they win the round (H187); nothing else to change.

### 3. HUD and texts

- `game_shared/tf_hostage_rules.cpp` `RoundEndText`: `HostagesRescued` -> **"Special Force rescued a hostage"**, `HostagesKilled` ->
  **"The Rebels killed every hostage"**, `HostagesNotRescued` unchanged ("Special Force failed to rescue the hostages") (H188).
- `client/hud_panels_draw.cpp`: RESCUED shows "/ 1" (the target byte), DEAD shows "/ N" with N = alive + rescued + dead (a new pure helper
  `tf_hostage_rules::DeadTarget( const HudCounts & )`); `client/hud_panels.cpp` layout unchanged (the suffix width holds two digits).

### 4. Rebel bots (H189; `server/bot/tf_bot_team.cpp`, `server/bot/tf_bot_route_ambush_server.cpp`, `game_shared/bot/tf_bot_route_ambush.{h,cpp}`)

One rescue now loses the round, and the Rebels can win by hostages only by killing every one:
- **Zone keepers:** at the first live tick, **one Rebel bot per rescue-zone cluster** (`tf_bot_escort_routes::ZoneClusters`), at most 2 and at
  most half of the living Rebel bots (rounded down; at least 1 when there are 2 or more Rebel bots), takes a **keeper post**: a spot within
  12 m of the zone's entrances with the H155 sight limits (short sight first, 40 m refused), outside the zone; it holds there, fights what
  comes into its weapon's useful range, shoots a hostage in sight (H127) and never leaves on an alarm (the alarm's answerers are the others).
  Ghost bots: a ghost keeper uses the ghost spot score (`AmbushScore` around the entrances) and H157 (a near hostage first) still applies.
  Pure: `int tf_bot_route_ambush::KeeperCount( int rebelBots, int zoneClusters )`.
- **The others** ambush the routes as task 71 / 72 (H141, H155, H142, H157) and answer the zone alarm (H143).
- Logs: `TFBOTH split ambushers=%d keepers=%d ...` and `TFBOTH keeper slot=%d zone=%d spot=%d sight=%.1f`.
- Special Force bots: no change here (task 89 changes the escort).

## Tests to define

**Client self-tests:**
- `client/tf_hostage_selftest.cpp` (changed, H184; listed in the evidence): the `HostageTarget` checks become `HostageRescueTarget` (0 -> 0,
  1..16 -> 1) and `HostageKillTarget` (n); the `DecideHostage` table: first rescue -> SF `hostages-rescued` (N = 1, 4, 7); dead 3 of 4 with 1
  alive -> no decision; dead 4 of 4 -> Rebels `hostages-killed`; 3 dead and 1 rescued -> SF (the rescue came first) / Rebels if the 4th death
  came first (the latch); every Rebel dead -> SF; every SF dead -> Rebels; both -> draw; clock with no rescue -> Rebels `hostages-not-rescued`;
  N = 0 -> elimination; the `RoundEndText` strings of H188; `DeadTarget`.
- `client/tf_bot_selftest.cpp`: `TestKeeperCount` (0, 1 bot -> 0 or 1 by the rule, 2-3 bots -> 1, 5 bots 2 clusters -> 2, never over half).

**Server test-build stages** (`tf_test_hostage`, `server/tf_hostage_test.cpp`):
- `win-first-rescue` (new; Default and `tf_mode ghost` on cs_italy): a scripted lead of one hostage into the zone ends the round at once,
  `TFHOSTAGE end why=hostages-rescued`, the centre text; a zone run alone (H187) the same.
- `win-all-dead` (new): killing N - 1 hostages does not end the round; the N-th does (`hostages-killed`).
- `win-clock` (new, short `mp_roundtime`): no rescue, hostages alive -> `hostages-not-rescued`.
- `hud-targets` (new): the `TFHostage` send to a Special Force client carries target 1; the client log of the HUD draw shows `RESCUED 0 / 1`
  and `DEAD 0 / 4`; a Rebel gets no message (H129 kept).
- The P15cv.3 stages that pinned ceil( N / 2 ) (`target-*`): rewritten for the new rule (changed tests, H184).

**Bot stage** (`tf_test_bot_hostage`): `keepers` (new): 5 Rebel bots on cs_italy (1 zone) -> 1 keeper at a post within 12 m of the zone,
4 ambushers; on cs_office (2 clusters) -> 2 keepers.

**Existing tests that must change:** the `HostageTarget` / `DecideHostage` / `RoundEndText` checks of `client/tf_hostage_selftest.cpp` and the
P15cv.3 target stages: they pin the rule the human replaced (H184). Listed in the evidence with the decision.

## Files to create / change (fork `redplane/PrimeXT`, branch `tf/p15cx10-one-rescue-wins`)

- `game_shared/tf_round_rules.h`, `game_shared/tf_round_rules.cpp`
- `game_shared/tf_hostage_rules.h`, `game_shared/tf_hostage_rules.cpp` (`RoundEndText`, `DeadTarget`)
- `server/tf_hostage_server.h`, `server/tf_hostage_server.cpp`
- `client/hud_panels_draw.cpp`
- `game_shared/bot/tf_bot_route_ambush.h`, `game_shared/bot/tf_bot_route_ambush.cpp`, `server/bot/tf_bot_route_ambush_server.cpp`,
  `server/bot/tf_bot_team.cpp`, `server/bot/tf_bot_hostage_run.cpp` (the keeper role), `server/bot/tf_bot_ghost_ambush.cpp` (ghost keeper spot)
- `client/tf_hostage_selftest.cpp`, `client/tf_bot_selftest.cpp`, `server/tf_hostage_test.cpp`, `server/bot/tf_bot_hostage_test.cpp`
- hl repo: evidence folder, gitlink PR. Documents in task 73.

## Evidence

Test build, own worktree and dist, `TF_LOADOUT_DIR` scratch, 1600x900, no mouse capture. The stages above on cs_italy and cs_office (Default
and Ghost for `win-first-rescue`). About 3 natural rounds on cs_italy (5:00, real 5 v 5, host a team-less spectator) to show rounds ending at
the first rescue and the keepers at work (results and `keeper` lines; observations). The full before / after is task 89's. The real-build
smoke of the batch is task 73's.

## Done when

The self-tests pass (changed checks listed), the stages pass, the natural rounds show the rule, the x64 test and real builds succeed, the
PrimeXT PR is merged and tagged, the hl PR is merged.
