# P12o-A implementation plan: fire-mode framework (Burst, `switch_fire_mode`, switch sound, idle rule, HUD indicator)

Status: **IMPLEMENTED** (plan approved by the human 2026-11-29; P12n merged as tf-base-37). See section 10 for the human-approved HUD amendments.
Spec: `architecture-design.md` in this folder (the design; sections cited as "D§"). The human approved the design,
every recommended default of OQ-2 to OQ-12 and the self-test changes of D§8.1 (rows 1-3 are the P12o-A rows; rows 4-9 belong to P12o-B).
No `description.txt` exists by the human's choice (as P12m). P12o-B (FAMAS G2) is a separate later plan and is not planned here.

## 1. Branch / PR plan

| Repo | Branch | Base | PR target | After merge |
|---|---|---|---|---|
| `redplane/PrimeXT` (`game/primext`) | `tf/p12o-a-fire-mode-framework` | the latest `tf-base-N` tag after P12n merges (expected `tf-base-37`; if another tag exists, branch from the newest) | `master` | tag latest + 1 (expected **`tf-base-38`**); P12o-B then tags `tf-base-39` |
| `redplane/tactical-force` (`hl`) | `features/p12o-a-fire-mode-framework` | `main` (with P12n's `hl` PR merged, so the gitlink moves forward cleanly) | `main` | none |

Order: wait for P12n (fork PR merged, tag pushed, `hl` PR merged) -> branch -> implement, self-tests, smoke runs -> fork PR ->
merge -> tag -> `hl` PR bumping the `game/primext` gitlink. Not stacked (P12n is merged first). Merge commits; I may merge my own
PRs once tests pass (memory: merge authorization); no branch deletion without confirmation. No `Backport-of` trailers (not an
upstream backport). Commit and PR attribution lines per the session reminder. Nothing is touched in the fork or in `hl` git
state until P12n is merged (this plan phase only writes this file).

## 2. Conflict check against P12n (read-only inspection of the fork working tree)

P12n (working tree, uncommitted) modifies: `client/crosshair_math.{h,cpp}`, `client/hud_crosshair.cpp`,
`client/crosshair_selftest.cpp`, `client/tf_accuracy_selftest.cpp`, `game_shared/weapons/m3.h`,
`game_shared/weapons/tf_accuracy.{h,cpp}` (adds `CrosshairGap` and a `crosshair` member in `Profile`).

| P12n file | P12o-A touches it? | Verdict |
|---|---|---|
| `tf_accuracy.{h,cpp}` | **No** (A adds no profile kind; `ProfileKind::Rifle`, `RifleParams`, `ModeForTrigger` are P12o-B) | no conflict for A. **For P12o-B:** D§5.4 says `rifle` is "appended as the last `Profile` member"; P12n also appends `crosshair`. B must append `rifle` after P12n's `crosshair` and keep every existing initializer valid; flagged for B's plan |
| `crosshair_math.{h,cpp}`, `hud_crosshair.cpp` | **No** (A leaves `LocalAccuracySample::triggerMode` and the crosshair path to B, D§5.4) | no conflict. B must re-read them at the P12n tag |
| `crosshair_selftest.cpp`, `tf_accuracy_selftest.cpp` | **No** (A edits `tf_trigger_selftest.cpp` and `hud_panels_selftest.cpp` only) | no conflict |
| `m3.h` | No | no conflict |

Indirect interactions to re-verify after P12n merges (no textual overlap expected):
- Both touch `client/hud_crosshair.cpp`'s neighbourhood only through the HUD; A's `hud_panels*` and `ammo.cpp` / `ammohistory.cpp`
  changes are in different files. Re-run the whole crosshair self-test suite at the end (E-A1) to prove A did not disturb P12n.
- `client/CMakeLists.txt` explicit file list: P12n adds no files (to my reading); A adds `hud_firemode.cpp`. Re-check at the tag.
- `weapon_predicting_context.cpp` is untouched by P12n; A edits it.
- Design §10 already records the tag shift (A -> `tf-base-38`).

## 3. Changes (all paths relative to `game/primext/` unless noted; the design's section is in brackets)

Implementation order (each step compiles on its own where possible):

1. **`game_shared/weapons/tf_trigger_mode.h`** [D§4.1]: `kBurst = 1u<<2`, `kKnownModes = 7`, `BurstDef`, `ModeDef::burst` (appended,
   defaults zero so all existing initialisers stay valid), `IsValidBurst`, `IsValidDef` extension, `ModeName( 4 ) = "burst"`,
   `BulletCount`, `LatchAfterAttack( kBurst ) = 1`, `NextSupported`, `SwitchBlock` + `SwitchBlockName`, `IdleIn`, `IdleBlock`,
   `SwitchOut` + `DecideSwitch`, `BurstStep` + `NextBurstStep`, `PackNetState` / `UnpackNetState`. Header comment about the
   2-bit field replaced by the packing description. Everything `constexpr`, header-only, pure.
2. **`game_shared/weapons/tf_weapon_assets.h`**: `TF_SHARED_WEAPON_SOUND( role )` = `"weapons/<role>.wav"`.
3. **`game_shared/weapon_context.{h,cpp}`** [D§4.2-4.5]: members `m_iBurstLeft`, `m_flBurstNext`, `m_flBurstSpread`,
   `m_fSwitchLatched`, `m_usTriggerSwitch`, private `m_flPendingBurstSpread`; `BurstRunning`, `StartBurst`, virtual
   `FireBurstRound`, `BurstRoundSpread`, `EndBurst`, `TriggerSwitchFrame`, `GetIdleIn`; `ConsumeShotSpread` stores the pending
   spread; `ItemPostFrame` step 1b (burst progress); reload-gate `animOver` becomes `ShootAnimOver() && !BurstRunning()` (both the
   `Decide` and `AutoReloadDue` inputs); `Holster()` -> `EndBurst( "holster" )`; `DefaultDeploy()` -> `EndBurst( "deploy" )` and clear the latch;
   constructor initialisers and `PrecacheEvent( TF_WEAPON_EVENT( "firemode" ))`; switch event played only under `ShouldRunFuncs()`;
   `TFTRIGGER` / `TFBURST` developer-2 logs.
4. **`server/player.{h,cpp}`** [D§4.4, 4.7]: `TriggerSwitchFrame` call in `ItemPostFrame` after `ImpulseCommands()` and before the
   `m_flNextAttack` gate (only for a `CBasePlayerWeapon` with a context, HUD weapons not hidden); `UpdateWeaponTimers` counts
   `m_flBurstNext` down with the `-0.001` clamp; new member `m_iClientTriggerState` (reset to -1 with `m_fInitHUD`) and the
   `TFTrigger` send in `UpdateClientData`.
5. **`server/client.cpp`** `GetWeaponData` [D§4.7]: pack `m_iWeaponState` with `PackNetState`; write `m_flPumpTime` = burst timer
   (`std::max( v, -0.001f )`) and `m_fNextAimBonus` = burst spread (+0.0004 bias as `fuser1`).
6. **`server/user_messages.{h,cpp}`**: `gmsgTFTrigger`, `REG_USER_MSG( "TFTrigger", 3 )`.
7. **`server/weapons.cpp`** `W_Precache`: `PRECACHE_SOUND( TF_SHARED_WEAPON_SOUND( "select-fire-mode" ))`.
8. **`client/weapon_predicting_context.{h,cpp}`** [D§4.4, 4.7]: unpack/pack `m_iWeaponState`, read/write the burst timer and spread,
   count the burst timer down in `UpdateWeaponTimers`, call `TriggerSwitchFrame` on `currWeapon` before the `nextAttack` gate; HUD
   state update when `ShouldRunFuncs()`.
9. **`game_dir/delta.lst:279`**: `m_iWeaponState` 2 -> 6 bits.
10. **`client/input.cpp`**: `IN_SwitchFireMode` (`in_alt1.state |= IMPULSE_DOWN`), `ADD_COMMAND( "switch_fire_mode", ... )`. The
    server never sees the command string; `+alt1` keeps working (once per hold through the latch).
11. **`client/hud.cpp`**: archived cvar `tf_binds_version` (default 0), the one-time migration in the first `CHud::VidInit`
    (`bind t switch_fire_mode`, spray moved to J only if T was the spray, `tf_binds_version 1`, `TFBINDS migrated ...` log);
    `HUD_FireModeInit()` from `CHud::Init`.
12. **`client/hud_firemode.{h,cpp}`** (new, **added to the explicit list in `client/CMakeLists.txt`**): `HUD_FireModeInit/Set/For`,
    `TFTrigger` message hook; `HUD_FireModeFor` order: predicting context (cl_lw 1), last message value, registry default, 0.
13. **`client/hud_glyph_bake.{h,cpp}`**: `BulletCoverage` and `BakeBullet` (code-drawn cartridge, 6x6 supersampling).
14. **`client/hud_panels.{h,cpp}`**: `FireModeLayout`, `LayoutFireMode`, `ReservedAboveAmmo` (pure; `ReservedAmmoTop` unchanged).
15. **`client/hud_panels_draw.cpp`**: `HUD_DrawFireModeIndicator` called at the end of `HUD_DrawAmmoPanel`; ends in `kRenderNormal`;
    dev-build `JitterGuard` key gains mode and cells; `TFHUD firemode` dev-2 line on change.
16. **`client/ammohistory.cpp:30`, `client/ammo.cpp:~870`**: use `ReservedAboveAmmo` so history and secondary-ammo row clear the strip.
17. **`client/events/firemode_event.{h,cpp}`** (new) + `client/events/game_event_manager.{h,cpp}` registration: `CFireModeEvent`
    plays `weapons/select-fire-mode.wav` on `CHAN_ITEM`, `VOL_NORM`, `ATTN_IDLE` (OQ-12), logs `TFSOUND firemode mode=<m>`.
18. **`game_dir/gfx/shell/kb_def.lst`**: `"t" "switch_fire_mode"`, add `"j" "impulse 201"`; **`kb_act.lst`**: `"switch_fire_mode" "Switch fire mode"`
    after `"+reload"`.
19. **Self-tests** (section 5): `client/tf_trigger_selftest.cpp`, `client/hud_panels_selftest.cpp`.
20. **`TACTICAL_FORCE.md`** (fork): "Firing modes" section (Burst, `switch_fire_mode`/T, idle rule, switch sound, indicator, binds migration, delta.lst widening).

`hl` repo (`features/p12o-a-fire-mode-framework`): gitlink bump; `content/tactical-force/events/firemode.sc` (content file modelled on
`events/m3.sc`); `scripts/import-dev-assets.bat` (switch-sound row with the `:repair` subroutine, new env var `TF_FIREMODE_SOUND_DIR`,
file total 67 -> 68; the 82 total of D§7.3 is reached only after P12o-B); `README.md` (controls: T = switch fire mode, J = spray; the
bullet indicator; Environment Variables table gains `TF_FIREMODE_SOUND_DIR`, and `tf_binds_version` in the cvar notes);
`CLAUDE.md` one line "a sound shared by every weapon: `sound/weapons/<role>.wav`" (OQ-10 approved); this plan; `evidence/`.

Not touched: `tf_accuracy.*`, `crosshair_math.*`, `hud_crosshair.cpp`, any weapon class (no weapon uses Burst until P12o-B),
`ProfileKind`, the registry rows, the engine, `primext.fgd`.

Entities / DTOs / endpoints / migrations: none. New game protocol items: client command `switch_fire_mode`, usercmd use of
`IN_ALT1`, user message `TFTrigger`, event `events/firemode.sc`, widened `m_iWeaponState`, reuse of `m_flPumpTime` and
`m_fNextAimBonus` (D§3a).

## 4. Database impact, environment variables

- Database / DB diagram: none (no database).
- Save/restore: no new saved field (burst progress, latch and spread are not saved; the P12i mode field already carries Burst).
- New variables (documented in the README Environment Variables table; no secrets):

| Name | Kind | Purpose | Required | Default | Example |
|---|---|---|---|---|---|
| `tf_binds_version` | archived client cvar | one-time bind migration done | no | `0` | `1` |
| `TF_FIREMODE_SOUND_DIR` | import-script env | folder with `Hecate_boltup.wav` | no | `%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\sound` | same |

(`TF_FAMAS_ADDON_DIR` is P12o-B.) The import script reads the third-party WAV read-only, hash-checks source and repaired output,
passes paths to PowerShell through environment variables, and runs nothing from the source folder.

## 5. Existing tests touched (approved by the human with the design, D§8.1 rows 1-3)

All in `client/tf_trigger_selftest.cpp` (line numbers at `tf-base-36`; re-locate at the new tag):

| # | Where | Change |
|---|---|---|
| 1 | ~143 `TestModeFlags` | add `kBurst == 4`, disjoint from the others; `kKnownModes == 7` (was 3) |
| 2 | ~144-145, 150-152 | `IsSingleKnownMode( 4 )` true, `( 8 )` false; `unknownBit = { 8, kSemi }`, `mixedUnknown = { 9, kSemi }` stay invalid; `{ 4, kSemi }` is invalid with "default outside the mask" |
| 3 | ~146-147 | add `ModeName( 4 ) == "burst"`, `ModeName( 8 ) == "invalid"` |

Rows 4-9 (`Count() == 5`, FAMAS profile/ammo/armoury exceptions) are P12o-B and stay untouched here. If I find any other existing
assertion that must change, I stop and ask. Nothing is deleted; no test is edited to make code pass.

## 6. Test cases

There is no automated suite beyond the `TF_DEV_TESTS` self-test commands plus logged smoke runs. New functions only (besides section 5).

### 6.1 `client/tf_trigger_selftest.cpp` (test context `CTriggerTestContext` gains a variant with `{ 7, kFullAuto, { 3, 0.05f, 0.10f, 0.55f } }`; its `FireBurstRound` override counts rounds and decrements the clip)

| Function | Cases |
|---|---|
| `TestBurstDef` | `IsValidBurst`: {3,.05,.10,.55} true; rounds 0, 1, 4 false; gap 0 and negative false; cycle 0.1 < 0.15 false; `IsValidDef( {7, kFullAuto, burst} )` true; `{7, kFullAuto, {}}` false (burst in mask without a def); `{3, kSemi, {}}` true; `BulletCount` 0,1,2,4,3,8 -> 0,1,2,3,0,0; `LatchAfterAttack( kBurst, 0 ) == 1` (also kSemi 1, kFullAuto passes latch through) |
| `TestCycleOrder` | `NextSupported`: mask 7 Semi->FA->Burst->Semi; mask 5 Semi->Burst->Semi; mask 6 FA->Burst->FA; masks 1, 2, 4 return current; unsupported `current` -> lowest supported; three-press walk from FA: Burst, Semi, FA |
| `TestPackState` | round trip for every mode 0-7 x latch 0-1 x left 0-3; packed < 64; `Unpack( 0 )` -> mode 0; out-of-range inputs are masked, never fail |
| `TestIdleRule` | all-ready -> None; each condition alone -> exactly its reason (Reload via `inReload`, Reload via `inSpecialReload`, Burst, Deploy, FireHeld via attack, FireHeld via attack2, Cycle via primary, Cycle via secondary, Animation); two failing -> first in order; `SwitchBlockName` for every value and "" for 99 |
| `TestDecideSwitch` | idle + press -> switched, next mode, latch 1; held next command -> no press; release -> latch 0; press with each block -> mode unchanged, `press` true, `switched` false, block = reason; single-mode mask + press -> `SingleMode`; no bit -> nothing |
| `TestNextBurstStep` | left 0 -> Wait; not due -> Wait; due + clip 0 -> EndEmpty; due + clip > 0 -> Fire |
| `TestBurstSimulation` | 100 fps loop (step 1b, `ShouldFire`, timers) on the burst test context, clip 25: pull -> rounds at t = 0, 0.05, 0.15 (+-1 frame) then nothing while Fire held 2 s; release, pull at 0.30 -> nothing (0.55 cycle), pull at 0.56 -> next burst; clip 2 -> 2 rounds then `EndEmpty` and no dry click; clip 1 -> 1 round; `Holster` at 0.07 -> round 3 never fires, also after `DefaultDeploy`; R held at 0.02 -> no reload decision before the last round's animation end; 20 fps and 300 fps -> 3 rounds, never 2 in one frame; replay of the same command sequence from a packed/unpacked state copy gives the same rounds (prediction) |
| `TestSwitchOnContexts` | USP context idle press -> `SingleMode`, mode Semi; 3-mode test context: each blocked state set up for real (reload, `m_fInSpecialReload = 1`, burst running, player next attack 0.5 s, Fire held, primary timer 0.05, secondary timer 0.2, shoot animation 0.4 s left) -> refused with the matching reason, mode unchanged; all clear -> FA->Burst, Burst->Semi, Semi->FA (every transition); `m_fSwitchLatched` cleared by `DefaultDeploy` |

### 6.2 `client/hud_panels_selftest.cpp`

`TestFireModeLayout`: 1280x720, 1920x1080, 2560x1440 x hudScale 1/2: `bullets` 1/2/3 for Semi/FA/Burst and 0 for modes 0 and 3; strip
right edge identical for all modes (no jitter); cells inside the strip, no overlap, bottom = `box.y - RowPad`; `bulletH >= kMinDigit`;
`ReservedAboveAmmo < ReservedAmmoTop`; `PickupHistoryBase` fed with `ReservedAboveAmmo` is above the strip top; the three existing
`ReservedAmmoTop` checks still pass unchanged. `BulletCoverage`: ink at the case centre, zero in the neck-gap row, left/right
symmetric; `BakeBullet` alpha 255 everywhere. Live check in a map: ammo draw leaves `kRenderNormal` with the indicator drawn.

### 6.3 Branch coverage

Every branch of the new pure functions is covered by the cases above (each `SwitchBlock` reason, each `NextBurstStep` outcome, single-
mode, unsupported current, out-of-range pack/unpack). Not unit-testable (covered by smoke runs only): the `TFTrigger` message send, the bind
migration, the real WAV repair, drawing of the glyphs (pixels), the server `GetWeaponData` packing, cl_lw 0 behaviour.
No coverage tool exists in this repo; coverage is reasoned per branch, not measured (stated honestly in the report).

## 7. Verification and evidence (D§8.3, P12o-A rows; logs into `evidence/`, full screenshots in the git-ignored `.tools/p12o/`, committed crops <= 150 KB, every screenshot looked at and described, otherwise "NOT verified")

| ID | Run | Pass condition |
|---|---|---|
| E-A1 | clean x64 release and dev builds; every suite (`tf_trigger`, `tf_weapons`, `tf_accuracy`, `tf_scope`, `tf_crosshair`, `tf_hud`, `tf_minimap`) | 0 failed; summaries in `E-A1-selftests.txt`; proves P12n's crosshair suites still pass |
| E-A2 | copy of `config.cfg` with `bind "t" "impulse 201"`; start, load map, quit; restart | `TFBINDS migrated t=switch_fire_mode spray=j`; cfg has the new binds and `tf_binds_version "1"`; second start no `TFBINDS`; user rebind of T survives |
| E-A3 | Options -> Controls -> "Use defaults" | T = "Switch fire mode", J = spray |
| E-A4 | USP idle, press T | `TFTRIGGER switch-refused w=hk-usp reason=single-mode`, no sound, indicator 1 bullet |
| E-A5 | USP: T during draw / reload / Fire held / 0.1 s after a shot | `reason=deploy` / `reload` / `fire-held` / `cycle` or `animation`; silent |
| E-A6 | indicator screenshots at 1280x720, 1920x1080, 2560x1440: USP, AWP, M3, Colt; a pick-up during the run | one bullet above the ammo panel's right end, same colour and fade, red when empty, pick-up history above it, no `TFHUD` jitter |
| E-A7 | `play weapons/select-fire-mode.wav` after the import | audible ~0.3 s click, no `truncated` line; import log shows repair and both hashes (output hash pinned in the evidence and the script) |
| E-A8 | `scripts\smoke-map.bat fy_dust_c11 60 --no-world-lights`; listen server (`+maxplayers 4`) with a second client | no `Host_Error`; client B joins and plays (widened delta accepted) |

Real in-game burst and mode-cycle runs need the FAMAS (P12o-B); in A they run through `TestBurstSimulation` and `TestSwitchOnContexts`.

## 8. Risks and notes for the human

- The repaired WAV changes 4 bytes of a third-party file at import (OQ-9 approved); a differently-hashed download is skipped.
- Widening `delta.lst` requires server and client built together (they are, `build-game.bat` copies it).
- The spray moves from T to J (OQ-6 approved); the migration is one time only.

## 9. Questions for the human

1. Confirm that P12o-A waits for P12n to be merged and tagged, then branches from that tag (not from `tf-base-36`); A tags latest + 1 (expected `tf-base-38`).
2. `scripts/import-dev-assets.bat` file total: A adds 1 file (67 -> 68). The design's 82 is the post-B total. OK?
3. P12o-B note (no action now): P12n appends `Profile::crosshair`; B must append `Profile::rifle` after it.

## 10. Human-approved amendments (during implementation) and implementation notes

Amendments to the HUD indicator, approved by the human in the coordinator messages of 2026-11-29 (they replace design 4.8 where they differ):
1. **Size:** each bullet icon is 50 % of the ammo panel height. The length is derived from the actual drawn ammo box height (`kBulletOfPanel` x `AmmoLayout::box.h`, real pixels), not from a constant, so it follows the screen size and HUD scale at every resolution (the box is 10 % x 10 % of the screen, P12k).
2. **Orientation:** each bullet lies horizontally, tip pointing left (toward the screen centre; the ammo panel is bottom right). The 50 % rule applies to the bullet length (long axis); the thickness is 0.34 x the length.
3. **Arrangement:** 1 / 2 / 3 bullets (Semi / Full-Auto / Burst) side by side in one horizontal row with even gaps (0.20 x length), right-aligned to the ammo box (box right minus its corner radius), above the box (RowPad). The strip is the fixed 3-cell row, filled from the right, so it does not move with the mode. `ReservedAboveAmmo` is recomputed for the single row height, so the pick-up history and the secondary-ammo row still clear it. `TestFireModeLayout` checks length = 0.5 x panel height (+-0.5 px), horizontal orientation, one row with even gaps, no overlap, on screen and inside the box width, at 960x540, 1280x720, 1920x1080, 2560x1440, 3840x2160 and HUD scale 1 and 2. (An intermediate vertical-stack variant was requested and then corrected to side by side; only the final one is implemented.)

Implementation notes (differences from the plan above):
- The idle rule's "player next attack elapsed" compares the countdown with 0 (the same test as the `ItemPostFrame` gates on both sides). The design said "the test the reload completion uses", but that test compares the countdown with the absolute time base and is always true; using it would never block a press during deploy (found in E-A5).
- The bind migration runs on the first `CHud::Redraw`, not in the first `VidInit` (config.cfg is executed after the first VidInit).
- `client/ammo_secondary.cpp` also uses `ReservedAboveAmmo` (it places the secondary-ammo icon, same neighbour rule as `ammo.cpp`).
- Dev builds only: cvar `tf_dev_firemode` (1 / 2 / 4) forces the indicator mode for screenshots.
- `TFTrigger` is sent from `UpdateClientData`; `TFBINDS`, `TFBURST`, `TFTRIGGER`, `TFSOUND firemode` log lines at developer 2.
- `architecture-design.md` (covers A and B) is committed with this PR; B is not implemented here.
