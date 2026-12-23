# P15cf.7: The ghost is invisible when still, faint when moving, and casts no shadow: implementation plan

Approved in advance by the human (2026-12-23, "Approve. I only care about the final result"; the P15cf approval gates are delegated to the main session). The plan follows `description.txt` and `architecture-design.md`; the two deviations in mechanism (not in behaviour) are listed at the end.

## Changes (fork `redplane/PrimeXT`, branch `tf/p15cf7-ghost-visibility` from `tf-base-333`; tag `tf-base-334`)

- `game_shared/weapons/tf_speed.h`: `kGhostSpeedFactor` 1.1, `kGhostRunSpeed` 162.25 (P15cf.8 is not in yet; it reuses them).
- `game_shared/tf_ghost_rules.{h,cpp}`: `View`, `ViewOf`, `StillTrack`, `UpdateStill`, `GhostLook`, `EnemyOpacity`, `RenderAmt`, `RenderAmtFor` and the constants (D7.1 - D7.3).
- `server/tf_ghost_server.{h,cpp}`: `Frame` (still tracking, `TFGHOST still` log), `OnStrike`, `Decide` (`TFGHOST view` log), `NoShadow`, `KillcamAmt`, `IsGhostEdict`; test build: `tf_dev_ghost_reveal`, `tf_dev_ghost_drive`, `tf_dev_ghost_strike`, `tf_dev_ghost_light`, `DevSetState`.
- `server/client.cpp`: `AddToFullPack` calls `Decide` after the P13q decision (NotSent and a shadow-only send of a ghost return 0; Faded sets `kRenderTransTexture`, renderamt; every living ghost gets `EF_NOSHADOW`); `StartFrame` calls `tf_ghost_server::Frame`.
- `server/tf_player_melee.cpp`: `OnStrike` from `Slash` and `StabSwing`.
- `server/tf_radar.cpp` (`SpottedBy`: a ghost is never spotted by a non-Rebel), `server/tf_name_tags_server.cpp` (a ghost is never a tag subject for a non-Rebel viewer) (D7.9, D7.10).
- Kill cam: `game_shared/tf_killcam.{h,cpp}` (`Sample::renderAmt`, `PackRenderAmt` / `UnpackRenderAmt`, the wire bits, `SampleAt` hole rule), `server/tf_killcam_server.cpp` (record, `EncodeTracks` per team view, `Build::chunksTeam`, the viewer's view), `client/tf_killcam_client.cpp` (the faded puppet, no shadow) (D7.8).
- Client drawing: `client/tf_back_weapon_draw.cpp` (the back weapon copies `EF_NOSHADOW`), `client/render/gl_studio_draw.cpp` (a studio model in `kRenderTransTexture` blends by its renderamt: PrimeXT ignored it, so no fade was ever drawn).
- `game_dir/delta.lst`: `entity_state_player_t` `effects` 8 -> 32 bits (an 8 bit field clamped EF_NOSHADOW to 255 and sent EF_NODRAW: the ghost vanished).
- Tests: `client/tf_ghost_selftest.cpp` (`TestStill`, `TestEnemyOpacity`, `TestRenderAmt`, `TestViewOf`, speed constant; test command `tf_ghost_clientdump`), `client/tf_killcam_selftest.cpp` (`TestGhostWire`), `server/tf_ghost_test.cpp` (`tf_test_ghost view`).
- `TACTICAL_FORCE.md`: "Ghost visibility" bullet in the Ghost section.
- `hl`: gitlink bump to `tf-base-334`, this plan, the architect's design, `description.txt`, `evidence/`.
- FGD, loadout catalogue, back-weapon / ground data, ballistics, VIP ban list: not touched (no new weapon).

## Test cases

- `tf_ghost_selftest` (pure): `TestStill` (4.9 u/s 0.29 s no, after 0.3 s yes; 5.0 not at once; the hold restarts; air; strike 0.5 s ago; NaN; lift), `TestEnemyOpacity` (still, 0 / 30 / 68.75 = 5 %, half way 7.5 %, 162.25 / 300 = 10 %, crouch 5 %, air 5 %, strike window 10 % still or crouched, window over, NaN), `TestRenderAmt` (13 / 26 / 102, clamp, teammate 102 still / running / slashing, enemy -1 / 13 / 26 / 26), `TestViewOf`, `kGhostRunSpeed` 162.25.
- `tf_killcam_selftest`: `TestGhostWire` (renderAmt 0, 13, 20, 26, 102, 255 survive encode / decode with the other flags, sample stays 46 bytes, pack / unpack codes, a 0.5 s hole between ghost samples is not drawn, neighbours and normal players unchanged).
- `tf_test_ghost view` (server, test build, Ghost match with a ghost and a Special Force player): still ghost not sent to Special Force and the kill cam records 255; a Rebel teammate gets 102; own client untouched; no shadow; walking 13, running 26, half way 19, crouch-moving 13, in the air 13, slash 26 for 1 s then not sent again, OnStrike 26; Rebel teammate running 102; radar never spots a ghost for Special Force (17 checks).
- Existing self-tests (`tf_killcam_selftest`, `tf_occlusion_selftest`, ...) re-run unchanged.

## Existing tests touched

None changed.

## Database impact / environment variables

None. Test build only: `tf_dev_ghost_reveal`, `tf_dev_ghost_drive`, `tf_dev_ghost_strike`, `tf_dev_ghost_light`, `tf_test_ghost view`, `tf_ghost_clientdump`.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`; own dist, 1600x900)

`evidence/`: `run-a.log` (self-tests 45 + 305 and `tf_test_ghost view` 17 / 17), `run-b.log` + `shots/sf-view-ghost-states.jpg` (Special Force human: still ghost absent, walking 5 %, running 9 %, crouch-moving 5 %, just slashed 10 %; `TFGHOST view` / `still` lines show the still ghost is not sent), `run-c.log` + `shots/rebel-view-teammates-40pct.jpg` (Rebel human: teammates at 40 %, shield and C4 on the back follow the body, `tf_ghost_clientdump`), `run-d.log` + `shots/light-shadow.jpg` (a PrimeXT dynamic light; `tf_ghost_clientdump`: the ghosts carry the no-shadow flag, the Special Force bot does not), `run-e.log` + `shots/killcam-ghost-kill.jpg` (a ghost kills the Special Force human; `TFGHOST killcam view=enemy slot=3 kept=65 cut=85`: the still part of another ghost is not in the replay, the moving part is), `smoke-real-build.txt` (real build: MP Ghost with bots and single-player load, quiet engine.log, no Host_Error), the `cf7_*.cfg` scripts.

## Deviations from the design (mechanism only, behaviour as decided)

1. **Kill-cam wire:** the design adds one byte to the 46 byte sample. The amount rides in the free bits 3 - 7 of the existing flags byte instead (0 none, 1 - 29 amount, 30 = 102, 31 = 255), so the sample stays 46 bytes and the existing `WireZoom` / `bodypose` size checks stay valid ("existing tests that must change: none" holds).
2. **Two engine-side fixes the design did not know:** `delta.lst` player `effects` was 8 bits and the studio renderer never blended `kRenderTransTexture`; without both a ghost is either not drawn or drawn solid. Both are in the fork (game_dir, client renderer), not the engine.
