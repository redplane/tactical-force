# 69. P15cx.1 Hostages run to a rescue zone they see - implementation plan

Status: PLAN ONLY, waiting for approval. Design: `architecture-design.md` (H144-H147). Decisions: `../hostage-rescue-p15cx/proposal.md`.

## Branch / PR plan
- Fork `redplane/PrimeXT`: branch `tf/p15cx1-zone-run-sight` from tag `tf-base-473`; PR into `master`; merge; tag `tf-base-474`.
- `hl`: worktree `.tools/wt-p15cx1` (own dist, never `dist\x64`), branch `features/p15cx1-zone-run-sight` from `main`; PR bumps the `game/primext` gitlink to `tf-base-474`
  and adds `evidence.md` + `evidence/` in this task folder. Not stacked (no dependency). Task 70 touches bot files only; this task stays in the hostage zone-run files.
- Do not touch `plans/.../architecture.md`, `features.md` (other agent's uncommitted edits) or folders 65-68.

## Changes (all under `game/primext/`)
1. `game_shared/tf_hostage_lost.h/.cpp`: remove `kRunReach*`, `RunReach`, `kWaitForSf`, `kRoundStartHold`, `kZoneRebelRadius`, `SafetyIn::zoneHeld`, `RunIn::sfSeenNear/liveFor`.
   Add `kSeeReach` (50 m), `kRouteCap` (75 m), `kRejoinRadius` (10 m), `ZoneInReach`, `RouteWithinCap`, new `SafetyIn` (+`routeWatched`), `Safe`, `UnsafeWhy`,
   new `RunIn`, `HoldWhy`, `HoldWhyFor`, `MayRun`, `HoldWhyName`, `AfterRunAhead`, `AfterRunAheadFor`, `RunAheadFragTo`. Kept: `QuietWindow`, `kQuietRadius`, `kRebelHeard`,
   `kRouteRebelRadius`, `kRunRebelSeen`, `ZoneRunReactionFor`, scatter constants, `LostPlan*`.
2. `game_shared/tf_hostage_control.h/.cpp`: `Event::RunAhead` (before `Count`), `Transition( LedBySf, RunAhead ) = EscapingAlone`, `ControlState::runAheadLeader`
   (set by RunAhead, cleared on RoundStart / Rescued / Killed / SfFollow), `ZoneRunEnd` with `beforeRun == LedBySf` -> Lost.
3. `server/tf_hostage_server.h/.cpp`: `SeenZone`, `ZonesSeenFrom` (<= 7 traces per zone, nearest box point, rescue point + 36 u, centre, 4 upper corners, pulled 8 u in);
   `ZoneSeenFrom` becomes a wrapper; per-round hold-reason counters for the summary line.
4. `server/npc/npc_hostage.h/.cpp`: `PlanZoneRoute` gains `zoneMask`; `TryStartZoneRun` rewritten (sight -> distance -> quiet/Rebel facts -> route search -> route cap -> route watch -> start),
   holds `round-start` and `sf-near` removed; the follow branch of the think also calls it; `m_hRunAheadLeader`; `StopFollowing( "run-ahead" )` quietly then `RaiseControl( RunAhead )`;
   `EndZoneRun` applies `AfterRunAheadFor` (Rejoin = `SetLeader` + `SfFollow`, no roll; else Lost); the line-2479 use of `RunReach` replaced by `kRouteCap`;
   `Rescue()` gives the left leader +1 frag via `RunAheadFragTo`; `no-route` hold logged once per round per hostage.
5. Logs (both builds): `zone-run ... hold why=`, `start (from ...) sees-zone=1 dist= leader=`, `end why= after=rejoin|lost`, `rescue ... run-ahead=1`; round summary line gains `ahead=` and `holds=<why>:<n>,...`.
6. Nothing in `TACTICAL_FORCE.md` (task 73), no network message, cvar, DB or env var change. `tf_dev_hostage_zonerun` kept.

## Test cases
Client self-test `client/tf_hostage_selftest.cpp` (rewrite, same registration; each branch covered):
- `TestSeeReach` (replaces `TestRunReach`): `ZoneInReach` true at 0 and 50 m with sight; false at 50.01 m, without sight, negative, NaN. `RouteWithinCap` true at 0 and 75 m; false 75.01, -1, NaN.
  `QuietWindow` 3/5/8 s and out-of-range 5 s; constants (50, 75, 10, 15, 8, 10 m; 15 m on-the-way).
- `TestSafe`: per trait calm safe; fight inside window -> `fight`; Rebel seen in window -> `rebel-seen`; Rebel at 8 m -> `rebel-near`, at 8.01 m safe; watched route -> `route`;
  window exactly met safe; all bad -> `fight` first; `UnsafeWhy` nullptr when safe.
- `TestMayRun`: Held, Lost, LedBySf with sight/50 m/75 m/safe may run for all three traits (same 50 m, H145); EscapingAlone, Rescued, Dead, coward walking to cover -> `control`;
  blinded -> `blinded`; no sight -> `not-seen`; 50.01 m -> `far`; route -1 -> `no-route`; 75.01 -> `route-long`; unsafe -> passed reason; AC7: no SF-near / round-start input exists;
  `HoldWhyName` for every value and "" out of range; enum-order priority.
- `TestAfterRunAhead` (new): Rejoin at 10 m seen; Lost at 10.01 m, unseen, leader dead, leader not on SF; `RunAheadFragTo` true only connected + on SF.
- Control table test: add `RunAhead` column (LedBySf -> EscapingAlone, all others unchanged); `Apply` cases: leader kept, `ZoneRunEnd` after run-ahead -> Lost, cleared by SfFollow / Rescued / Killed / RoundStart.

Test-build stages `server/tf_hostage_test.cpp` (`tf_test_hostage`), rewritten:
- `saferun-<coward|neutral|brave>`: (a) zone in sight > 50 m -> `hold why=far`; (b) within 50 m behind a wall -> `not-seen`; (c) in sight, route > 75 m -> `route-long` (`--` if the map has none, stated);
  (d) in sight, route <= 75 m -> run starts (`sees-zone=1`), rescued alone.
- `saferun-unsafe [trait]`: `fight`, `rebel-seen`, `rebel-near` (6 m), `route`; then SF bot in sight within 15 m and first 10 s of Live no longer hold (AC7).
- `saferun-follow` (new): SF bot leads a neutral hostage with a zone in sight 30-45 m away; hostage leaves, rescued alone, leader +1 frag, HP bar removed, RESCUED +1; variant with a Rebel on the route -> `after=rejoin` / `after=lost`.
- `saferun-cower`: coward in hiding runs when safe, zone in sight within 50 m. `zonerun-<trait> [fight]`: out-of-range step at 55 m in sight; H108 reactions as before.

Existing tests touched (approved by the human 2027-01-01): `TestRunReach`, `TestSafe`, `TestMayRun`, stages `saferun-*`, `zonerun-*`; each replaced as above, none deleted bare. Other self-tests unchanged.

## Evidence (short, per human)
Worktree dist, test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture / no focus steal. AC1 "before" on unchanged `tf-base-473` and AC11 "after":
cs_office and cs_italy, Default, 5 v 5 bots, ~3 rounds each, one run per map per tree, summary lines + hold counts reported as observations (H52). Stages on cs_office and cs_italy.
Build checks: x64 test build and real build succeed; self-tests 0 failed. The one real-build smoke run is in task 73.

## Open points
- None blocking. The stage placements for (c) route-long depend on each map having such a hostage/zone pair; if not, stated as `--`.
