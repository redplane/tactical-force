# P15cm.3b The hostage navigates on waypoints and on the navigation mesh, with crouch, drop and small jump links: implementation plan

Status: approved in advance by the human (2026-12-26: "Do it, I only care about the final result"; design H1 to H44 approved). Implemented straight after this plan.
Design: `architecture-design.md` (same folder), decisions `../proposal.md` section 8 (H41 to H44), `../features.md` (F15cm.3b).

## Branch / PR plan

- **Fork (`redplane/PrimeXT`):** `tf/p15cm3b-hostage-nav-sources` from `tf-base-396` (the latest tag, re-checked). PR into the fork `master`, merge, tag `tf-base-397`.
- **hl:** `features/p15cm3b-hostage-nav-sources` from `main`: the gitlink bump, this plan, `evidence.md` and the evidence files. PR into `main`.
- Own worktree; the fork and the engine are standalone clones inside it (the main checkout's `game/primext` `core.worktree` is never touched; checked at the end). Own `dist\x64` (copied from a finished agent worktree, then rebuilt),
  `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`.

## Changes (fork, under `game/primext/`)

| File | Change |
|---|---|
| `game_shared/tf_hostage_rules.{h,cpp}` | `kAbilityHostage`, `LinkFacts`, `HostageMayTake` (+ `kMaxJumpRise` 46, `kMaxJumpGap` 96, `kMaxDrop` 210), `BlockedAction`, `OnBlocked`, `BlockedActionName` (+ `kBlockedReplan` 1.5, `kBlockedAvoid` 5, `kBlockedDetour` 2), `FollowStep`: no path -> `Wait` at any distance beyond `kFollowNear`; `Seq::Jump`, `Seq::Fall` and their names |
| `server/npc/tf_npc_move.{h,cpp}` (new) | the link-style execution moved out of `CBaseNpcPlayer`: `ExecuteStyle`, `WalkToward`, `WalkTowardMoved`, `Launch`, `AirSteer` as free functions over a small `Agent`; `CNpcBase` befriends the three entry points (it needs the protected follower, `FillRouteFromFollower` and `HandleStuck`) |
| `server/npc/npc_player.{h,cpp}` | `ExecuteStyle`, `WalkToward`, `Launch` and `AirSteer` become thin calls into `tf_npc_move` (swim allowed); every number, log line and branch unchanged |
| `server/npc/npc_base.{h}`, `npc_base_nav.cpp` | the `OnBodyInTheWay( body, steer )` hook (default: nothing), called by `HandleStuck` where it logs `TFNPC crowd`; the friend declarations |
| `server/npc/npc_hostage.{h,cpp}` | `DefaultAbilities` = `kAbilityHostage` (and `Spawn` now really applies it: `m_ability` was left at the base default), `ExecuteStyle` (no swim), `Move` (the route window refilled from the follower, as `CBaseNpcPlayer::Move`), `SetDucked` (hull 36 u high, standing only when the standing hull fits), `WantedSpeed` while ducked, the framerate rule of `MoveExecute` shared with `ExecuteStyle`, `PathLinkCost` + `HostageMayTake`, `OnBodyInTheWay` = H43, `ApplyPose` (crouch link -> `CrouchIdle`, in the air -> `Fall`, a jump -> `Jump`), logs `TFHOSTAGE link`, `blocked`, `wait`; the no-path memory 4 s -> 1 s |
| `server/tf_hostage_server.{h,cpp}` | `HostageLinkCost()` (the object `CNpcHostage::PathLinkCost` returns; P15cm.6 uses it, H44) |
| `server/tf_hostage_test.cpp` | stages `nav-source`, `link-crouch`, `link-drop`, `link-jump`, `link-refused`, `blocked`; `tf_dev_hostage_links` |
| `server/npc/tf_npc_spawner` or the zombie evidence stages | untouched (the zombie regression stages already exist: `tf_test_npc` ...) |
| `client/tf_hostage_selftest.cpp` | `TestHostageLinks`, `TestHostageBlocked`, `TestFollowStep` (changed, below), `TestHostageSequences` (the two roles), `TestHostageModelComplete` (`Jump` and `Fall` found by name or the role falls back, see deviations) |
| `TACTICAL_FORCE.md` | the hostage navigation paragraph |

Not changed: the FGD (no weapon), `import-dev-assets.bat` (no asset), the engine, the menu.

## Test cases

`tf_hostage_selftest` (test build, pure):
- `TestHostageLinks`: walk and crouch links true; `kLinkDouble` false; `kLinkJump | kLinkCrouchJump` false; jump rise 46.0 / 46.1, gap 96.0 / 96.1 (each with the other inside); a drop of 210.0 / 210.1 u; a jump down (negative rise) bounded by the gap and not by the rise; `kAbilityHostage` has walk, run, crouch, jump, drop and not ladder or swim.
- `TestHostageBlocked`: every `OnBlocked` row in order (leader -> SideStep; slid -> Slide; 1.49 s -> Slide; 1.50 s with a reroute at 2.0x -> Reroute, 2.01x -> Wait; none -> Wait), `BlockedActionName` for all and out of range.
- `TestFollowStep` (**changed, the one existing test the design lists**): the no-path line `FollowStep( 984.2f, false ) == Run` becomes Wait, plus the near cases (no path at 2 m and 30 m -> Wait; within 1.5 m -> Stand).
- `TestHostageSequences` (the `Jump` and `Fall` roles have names), `TestHostageModelComplete` (the installed model has a name for each role or the fallback role exists).
- Live (test build, `tf_test_hostage <stage>`, cs_office and cs_militia, bots paused): `nav-source`, `link-crouch`, `link-drop`, `link-jump`, `link-refused`, `blocked`.
- Kept passing, unchanged: `tf_navmesh_selftest` (`TestNavSourcePriority`), `tf_nav_selftest`, `tf_npc_selftest`, `tf_zombie_selftest`, `tf_occlusion_selftest`, `tf_mode_selftest`, `tf_ghost_selftest`, `tf_bomb_selftest`, `tf_create_server_selftest`.
- Zombie regression (the moved code): the P14r / P15cb.6 NPC jump, crouch-jump, drop and swim checks re-run on the test build (`tf_test_npc` stages).

## Existing tests touched

`TestFollowStep` (P15cm.3), one assertion line, as listed in the design. Nothing else.

## Database / wire / env

No database, no wire change, no environment variable. Test-build console: `tf_dev_hostage_links`.

## Deviations from the design

Recorded here while the work proceeds and repeated in the PR and `evidence.md`.
