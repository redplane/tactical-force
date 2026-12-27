# P15cm.3 Calling and following: implementation plan

Status: approved in advance by the human (2026-12-26: "Do it, I only care about the final result"; the design H1 to H40 is approved). Implemented straight after this plan.
Design: `architecture-design.md` (same folder), decisions `../proposal.md` section 8.

## Branch / PR plan

- **Fork (`redplane/PrimeXT`):** `tf/p15cm3-hostage-call-follow` from `tf-base-394` (re-checked: the latest tag). PR into the fork `master`, merge, tag `tf-base-395`.
- **hl:** `features/p15cm3-hostage-call-follow` from `main` (`5bec06e`), PR into `main`: the gitlink bump, this plan, `evidence.md` and the evidence files.
- Own worktree; the fork and the engine are standalone clones inside it (the main checkout's `game/primext` `core.worktree` is never touched; checked at the end). Own `dist\x64`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`.

## Changes (fork, under `game/primext/`)

- `game_shared/tf_hostage_rules.{h,cpp}`: `ObeyChance`, `CallFacts`, `CallResult`, `DecideCall`, `CallResultName`, the gunfight log (`FightLog`, `AddFight`, `GunfightNear`), `ReactToFight`, `PickCover`, `FollowStep` (with a `last` move for the hysteresis),
  `FollowMoveName`, `BlocksLeader` and the constants (`kCallRange` 15 m, `kCloseRange` 2 m, `kCallLock` 5 s, `kGunfightRadius` 10 m, `kGunfightWindow` 3 s, `kCoverMaxDist` 15 m, `kFollowNear` 1.5 m, `kFollowFar` 3 m, `kRunBeyond` 5 m, `kLeaderLost` 25 m ...).
- `server/npc/npc_hostage.{h,cpp}`: `Use` (the short search), `Call`, `UnderCrosshair` (the 15 m trace), `StopFollowing`, the gunfight service (`StartFlee` with the cover candidates, `StepCoverPick`, the pause and the resume), the follow service (`FollowStep`, the route schedules,
  the doorway step-aside), the rescue frag, the voice cues, `TF_OcclusionClass` (Following: `CullClass::Npc`), `MoveExecute` (tf_speed), the route link filter (`PathLinkCost`: no `kNodeNoHostage` node, no breakable link).
- `server/npc/npc_base.h`, `npc_base_nav.cpp`: one new protected virtual hook `PathLinkCost` (default null = as before), passed to the clear search of `PlanPath`. **Deviation 1:** the design said the edge filter is "in the NPC route search"; the hook is the smallest way to give one NPC type its own link view without touching the others.
- `server/tf_hostage_server.{h,cpp}`: the gunfight log (`NoteShot`, `NoteImpact`, `NoteExplosion`, `FightNear`, cleared at every round start), `ZoneDistance`, `CallFromCrosshair`; test build `SetForcedRoll`.
- `server/player.cpp` (`PlayerUse`): the 15 m crosshair call before the 64 u search.
- `server/tf_bullets.cpp` (one shot per pull and one impact per pellet), `server/tf_player_grenade.cpp` (frag and flash blast), `server/entities/tf_planted_c4.cpp` (the C4 blast): one `tf_hostage_server::Note*` call each. **Deviation 2:** the design names `server/tf_bomb.cpp` for the C4 blast; the blast code is in `server/entities/tf_planted_c4.cpp`.
- `game_shared/weapons/tf_occlusion.{h,cpp}`, `server/cbase.h`, `server/tf_occlusion.{h,cpp}`: `CullClass::Npc = 3`, `TF_OCCLUSION_NPC`, the player visibility test without the shadow points; test build: `TF_Occlusion_LastDecision`, the `class=npc` label of `tf_test_vis`.
- `server/gamerules/tf_hostage_mode.{h,cpp}`: `tf_dev_hostage_follow` is removed (the real call replaces it); the `lead` stage also waits for the round end.
- `server/tf_hostage_test.cpp`: the stages `call-coward`, `call-neutral`, `call-brave`, `stop`, `takeover`, `rebel-use`, `lock`, `gunfight-coward`, `gunfight-neutral`, `leader-dead`, `lead`, `cull`; the commands `tf_dev_hostage_gunfight <x y z>` and `tf_dev_hostage_roll <0..1|off>`.
- `client/tf_hostage_selftest.cpp`: the new tests; `client/tf_occlusion_selftest.cpp`: `TestNpcClass`.
- `TACTICAL_FORCE.md`: the call, gunfight, follow and rescue rules.

Not changed: the FGD (no weapon), `import-dev-assets.bat` (no new asset), any existing test.

## Test cases (`tf_hostage_selftest`, `tf_occlusion_selftest`, test build)

- `TestDecideCall`: every row in first-match order (Rebel, leader, out of reach at 590.6 u and with no line of sight, refused, 2 m at 78.7 / 78.8 u, cowering, coward, locked, gunfight neutral / brave, the rolls 0.49 / 0.50 and 0.79 / 0.80), the order, `CallResultName`.
- `TestObeyChance` (0 / 50 / 80, out of range), `TestGunfightLog` (empty, 393.6 / 393.8 u, 2.99 / 3.01 s, the future, the nearest of two, the ring overwrite, the radius and window arguments), `TestReactToFight` (every trait and following state),
  `TestPickCover` (none, the 15 m limit, the shortest, ties, n), `TestFollowStep` (each band edge, the hysteresis, Wait only without a path, `BlocksLeader`).
- `TestNpcClass` (occlusion): the class values and the recheck of `Npc`.
- Server stages (one `TFHOSTAGETEST` line each, on `cs_office`, bots): see the architecture design; every stage listed above.
- `tf_navmesh_selftest` (`TestNavSourcePriority`) and the other self-tests of P15cm.2 must keep passing.

## Existing tests touched

None edited.

## Database / wire / env

No database, no wire change (the following hostage uses the anti-wallhack's per-client send decision), no environment variable.

## Deviations from the design (repeated in the PR)

1. The `PathLinkCost` hook in `CNpcBase` (above).
2. The C4 blast hook is in `tf_planted_c4.cpp`.
3. `FollowStep` has a third argument (the last move) so the hysteresis stays a pure rule; the design's two-argument form still works (default Stand).
4. The 2 m rule uses the eye-to-body-centre distance as designed; a standing player's eye is 33 u above a hostage's centre, so he stands at about 1.7 m horizontally (the stages place him there).
5. **Replan rate (found by the evidence run):** the design says "re-planned every 0.5 s or when he moved 1 m". Replanning that often made a following hostage walk back and forth in a corridor (every new route starts from the nearest waypoint, which flips between two near-equal ways) and loaded the search budget. A route is now planned when the call starts, when the leader's goal moved more than 5 m (`kReplanMove`), when a route ends, and at most every 10 s otherwise (`kReplanGap`); the follower keeps walking the same route in between.
6. **Goal node filter (found by the evidence run):** `PathLinkCost` closes the links into a `kNodeNoHostage` node, but the base `BuildRoute` takes the waypoint nearest to the leader as the goal, even when it is such a node (every search then ended in NoPath). `CNpcHostage::BuildRoute` takes the nearest waypoint a hostage may use instead.
7. The cover spot is reached at 24 u (`kCoverArrive`), not the 40 u first tried, so the hostage stands where the hidden check was made.
8. Test-build helpers beyond the design: `tf_dev_hostage_route` (the route of every hostage to the zone with its own ability and a player's), `tf_dev_hostage_cam <n|off> [dist yaw height]` (the host as a chase camera for screenshots), the stages `doorway` (the leader walks into the hostage: the step-aside) and `real-shot` (three bullets of the real `TF_FireBullets`: the gunfight log and the coward's flight). The `lead` stage moves the leader along the route the hostage's own search finds (a teleport walk at 147.5 u/s, node by node), because a bot's own route may use jumps and drops a hostage cannot follow and a roaming bot leaves the zone.
