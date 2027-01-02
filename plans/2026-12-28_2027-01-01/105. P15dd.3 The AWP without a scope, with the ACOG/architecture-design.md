# Architecture design - 105. P15dd.3 The AWP without a scope, with the ACOG

- **Task:** 105, P15dd.3, feature **F86**. Decisions D1-D9, Q1 (75 % / 85 % on the AWP scale, the tier table of the goal), readings R1-R3 of
  `awp-acog-crosshair-p15dd/goal.md` (approved 2027-01-02).
- **Depends on:** 103 (the crosshair rule: the Default AWP shows it with no further code), 104 (the zoomed speed rule: the ACOG AWP is slowed
  to 0.85 x by `CBasePlayerGun::SlowsAsZoomed`).
- **Code read (PrimeXT `origin/master` `b434efd5`):** `game_shared/weapons/awp.{h,cpp}` (`CAWPWeaponContext : CScopedWeaponContext`; the shot
  picks `tf_scope::AccuracyMode( WEAPON_AWP, false, zoomed )`, `ScopedShot` unzooms and arms the resume, `ScopedReload`, `ScopedDeploy`,
  `ItemPostFrameBegin` resume; kick in `fuser2` / `fuser3`, resume in `iuser3`), `game_shared/weapons/tf_scope.{h,cpp}` (`kScopes` AWP row;
  `ScopeFor` returns the weapon's own row first; `AccuracyMode` / `AccuracyModeFor`), `game_shared/weapons/tf_gun_weapon.{h,cpp}`
  (`MountedScope()` is nullptr while the weapon has its own row; `MountedScopeSecondary`, `DropMountZoom` in `DefaultReload`, holster and holster
  start; `PrecacheMountZoom`), `game_shared/weapons/m4a1.{h,cpp}` (the pattern of an ACOG gun), `game_shared/weapons/tf_weapon_attach.cpp`
  (`kSupport`: six classes), `game_shared/weapons/tf_accuracy.cpp` (`kAWPBest` / `kAWPWorst` **also used by the Scout**, `AWP_UNSCOPED_ADD`,
  `kAWP` Settle profile), `client/weapon_predicting_context.cpp` `LocalNextSpread` (the crosshair's mode = `tf_scope::AccuracyMode( id, false,
  zoomed )`), `server/npc/npc_human.cpp` (NPCs use `tf_accuracy::GetProfile( id )` with `ModeForTrigger( profile, 0 )` = Primary, i.e. the AWP's
  scoped tiers), `server/weapons/weapon_awp.cpp` (precaches the AWP row's zoom sound), `server/tf_attach_server.cpp` and
  `tf_variant_pool_server` (pool and precache built from `ScopeItemWeaponIds`, so a new support row joins by itself), the bot zoom sites
  (`server/bot/tf_bot_brain.cpp:933-987`, `server/bot/tf_bot_ghost_run.cpp:258-273`: `in.scoped = sniper || marksman || mountScope`;
  `tf_bot_brain.cpp:1075` holds fire `HoldWhy::Zoom` until zoomed; `server/bot/tf_bot_attack_run.cpp:266-283` long-hall hold presses the right
  button for any sniper or marksman rifle; `game_shared/bot/tf_bot_combat.cpp:64` `wantZoom` from `in.scoped`), `content/tactical-force/data/weapons/weapon_awp.json`
  (back and ground rows only), the designer's build `D:\big-projects\tactical-force\skins\build_awp\` (`v_awp.qc`: named 11-animation set, scope
  removed, attachment 6 `scope_mount` on Body, 0-5 unchanged; `p_awp.qc`: new Bip01 model x0.3587, no scope, `idle` / `idle_empty`, attachment 6
  `scope_mount`), `scripts/import-dev-assets.bat` (`call :skin awp` copies both models over the CSO2 rows).
- **Repos:** PrimeXT (`tf/p15dd3-awp-acog`, after 103 and 104 are merged and tagged) and hl (`features/p15dd3-awp-acog`: the weapon data file
  and the gitlink bump). No mainui change (the Variants page lists the classes of the attach table).

## Goal

The AWP is a plain bolt-action rifle (no zoom, 6.5 kg, 75 % standing settled) on its new models, and the seventh ACOG gun: an ACOG variant zooms
exactly like the AUG A3, is 85 % standing settled zoomed, weighs 6.95 kg, and is drawn, networked, dropped, saved, drawn by bots and Gun game
like the six P15db ACOG guns.

## Design

### 1. The AWP loses its scope row and becomes an ordinary gun that can mount the ACOG

- `tf_scope.cpp`: the AWP row is removed from `kScopes` (so `GetScope( WEAPON_AWP )` is nullptr, and `MountedScope()` / `ScopeFor( AWP, Acog )`
  return the AUG A3 row: D3, R2 by construction).
- `CAWPWeaponContext` derives from **`CBasePlayerGun`** (the M4A1 pattern) instead of `CScopedWeaponContext`:
  - constructor: `CBasePlayerGun( std::move( layer ), AWP_CHAMBER, AWP_EJECTS_SHELLS, AWP_TRIGGER_MODES )`, `PrecacheMountZoom()`;
  - `SecondaryAttack() override { MountedScopeSecondary(); }` (Default AWP: nothing, AC3; ACOG: the AUG toggle, AC7);
  - `Deploy`: `DefaultDeploy( ..., tf_weapon_anim::kFromSet, ... )` without `ScopedDeploy`; `Holster` / `OnHolsterStart`: the `CBasePlayerGun` ones
    (they drop the mount zoom); `Reload`: `DefaultReload` (drops the mount zoom at the reload start) without `ScopedReload`;
  - `PrimaryAttack`: no `ScopedShot` (the zoom stays after a shot, R2; the bolt cycle `AWP_CYCLE_TIME` and the shoot animation are unchanged); the
    mode is `tf_scope::AccuracyModeFor( WEAPON_AWP, ScopeItem(), false, IsMountZoomed())` (see 3);
  - `ItemPostFrameBegin`: `UpdateKick()` then `CBasePlayerGun::ItemPostFrameBegin()` (no resume rule);
  - `WriteNetExtra` / `ReadNetExtra`: the kick only (`fuser2` yaw, `fuser3` pitch); `iuser3` is no longer written (it was the resume flag);
  - the `ExtraSpeedPenalty` override is already gone by 104; `IsAimingScoped` is the base's `IsMountZoomed()` (the shouldered pose while zoomed);
  - `awp.h` drops `#include "weapons/tf_scoped_weapon.h"` and the `awp::ZoomResume` / `DecideZoomResume` aliases (their users are the P12q / P15k
    AWP tests, rewritten below); the header comment describes the new AWP.
- `server/weapons/weapon_awp.cpp` `Precache`: the `GetScope( WEAPON_AWP )` zoom-sound block goes (the ACOG's click is precached by
  `tf_attach_server` from the AUG row). `sprites/weapons/awp/scope_awp.spr` is no longer used by code; its import row stays (harmless asset,
  removing it is not asked).
- `client/events/awp_fire_event.cpp`: comment only ("not seen while zoomed": now the ACOG zoom hides the view model as the AUG row says).

### 2. The AWP in the attachment table, its models and its data file

- `tf_weapon_attach.cpp` `kSupport` gains `{ "weapon_awp", ItemId::Acog }` (7 rows). Everything keyed on the table follows: the Variants page
  and Create (`TakesAny`, `SlotsFor`, `ItemsFor`), the loadout wire v6 check (`SupportsById`), `tf_attach_server::Mount` and its refusals, drop /
  pick-up / SP save (the instance's `m_attach`, AC6), the per-map pool (`ScopeItemWeaponIds` -> an "ACOG" AWP variant, AC11), Gun game's
  `DrawAndMount` and `RollText` ("New weapon: AWP (ACOG)"), the bot give (`tf_bot_loadout_run.cpp:156`), the kill cam and the drawing
  (`tf_attach_draw` by `scope_mount`). Cost 0 (D6) and weight 0.45 kg come from the item row, unchanged.
- **Models (AC1):** installed by the existing `call :skin awp` line from `build_awp` (nothing committed; the developer re-runs the import). The
  models carry `scope_mount` as attachment 6 on both; `TestAttachModelsInstalled` and `TestMigratedModelsComplete` check them once the AWP is in
  the table.
- **`content/tactical-force/data/weapons/weapon_awp.json` (AC2), in hl:**
  - `backWeapon` slot 0 and `ground` **re-fitted** for the new p_ model (the old rows were fitted to the CSO2 p_: a different rig and scale):
    `tf_dev_backweapon_start awp` / `_fit awp save` / `_print save`, judged on screenshots right side and behind-right standing;
    `tf_dev_groundweapon_start awp save`, standing view and close side view;
  - new `mounts.scope` with `view` and `player` rows (origin and angles in the `scope_mount` frame), tuned with `tf_dev_attach_id 18`,
    `tf_dev_attach_row`, `_ofs`, `_ang`, `tf_dev_attach_print save`, judged on screenshots (the ACOG seated on the rail at true size, first
    person, third person, back, floor). A start of all zeros is expected to be near right, since the designer put the bone where a scope sits.

### 3. Accuracy (Q1, AC4, AC8) and the NPCs (D8)

- `tf_accuracy.cpp`:
  - today's `kAWPBest` / `kAWPWorst` are renamed **`kSniperScopeBest` / `kSniperScopeWorst`** and keep their values: the Scout uses them
    (D1: the Scout is unchanged) and so does the NPC AWP profile below;
  - the AWP gets new tiers from named constants in `awp.h` (accuracies on the P12g scale, `SpreadForAccuracy`):
    zoomed settled `AWP_ZOOM_STAND_ACC` 0.85, `AWP_ZOOM_DUCK_ACC` 0.85, `AWP_ZOOM_MOVE_ACC` 0.72; zoomed right after a shot
    `AWP_ZOOM_WORST_STAND_ACC` 0.79, `_DUCK_ACC` 0.82, `_MOVE_ACC` 0.57; air 0.85 (unchanged);
    `AWP_UNSCOPED_ADD` becomes **0.025** (10 points on the scale: not zoomed 75 / 75 / 62 settled, 69 / 72 / 47 right after a shot, air 0.875);
  - `kAWP` = Settle profile: primary = the zoomed settled tier, secondary = `AddTier( primary, AWP_UNSCOPED_ADD )`, worst the same way; hold,
    settle time, still and move speeds unchanged.
- **Which tier a shot uses (one rule, shared by the shot and the crosshair):** the AWP has no scope row, but its profile still has a zoomed and an
  unzoomed tier. `tf_scope` gets a small table of weapons whose **mounted** scope selects the tier, today `{ WEAPON_AWP }`, and one function:
  - `bool TierFollowsZoom( int weaponId, ItemId item )`: the weapon's own row -> `row.zoomSelectsTier`; else the weapon is in the table -> true;
    else the item's row (the AUG's) -> its `zoomSelectsTier` (false); else false;
  - `AccuracyMode( id, secondaryHeld, zoomed )` and `AccuracyModeFor( id, item, secondaryHeld, zoomed )` both use it: tier follows zoom ->
    zoomed ? Primary : Secondary; else the old `secondaryHeld` rule. So the Default AWP (never zoomed) always fires and shows the crosshair with
    the 75 % tiers, and the ACOG AWP zoomed with the 85 % tiers; the client crosshair (`LocalNextSpread`, `hud_spread_debug`) needs no change.
  - The six other ACOG guns are not in the table (their accuracy does not follow the zoom, as today).
- The sustained-fire row of the AWP (`tf_accuracy::SustainedFor`) is unchanged (R1).
- **NPCs (D8):** `tf_accuracy::NpcProfile( int weaponId )` returns `kAWPNpc` for the AWP (exactly today's `kAWP`: `kSniperScopeBest`, +0.08,
  today's settle) and `GetProfile( id )` for every other id; the four `GetProfile( m_iTfWeaponId )` calls of `server/npc/npc_human.cpp`
  (lines about 201, 426, 706, 816) call `NpcProfile`. The NPC spread is then byte-identical to today.

### 4. Weight (D5, AC5)

`AWP_WEIGHT_KG` 6.5 (registry row, speed, bots follow). `tf_speed::kAwpCalibrationWeightKg` stays 7.0: it is the calibration of the per-kg
penalty (the AWP of P14c with its scope), not the AWP's weight any more; only its comment changes. Default AWP 123.2 u/s; ACOG AWP 121.5 u/s
unzoomed, 103.2 zoomed (104 rule).

### 5. Bots (AC12) and Gun game (AC11)

- New `bool CBasePlayerGun::CanZoomNow() const` = `tf_scope::GetScope( m_iId ) != nullptr || MountedScope() != nullptr`.
- `tf_bot_brain.cpp` and `tf_bot_ghost_run.cpp`: `in.scoped = gunCtx && gunCtx->CanZoomNow()` (replaces the class test; the AUG A3 and the
  Scout, AR-10, Dragunov have rows, the ACOG guns a mount, the Default AWP neither). So a Default AWP bot never waits with `HoldWhy::Zoom` and
  `tf_bot_combat` never asks it to zoom; `in.zoomWant` keeps `ZoomWant( mountScope ? Marksman : kind, band )` (the ACOG AWP zooms by the AUG band).
- `tf_bot_attack_run.cpp` long-hall hold (H154): the right button is pressed only when the held gun `CanZoomNow()`; a Default AWP holds the hall
  unzoomed. Logs: the existing `TFBOTH hall` line gains `zoom=0|1`.
- The sniper kind (range bands, `IsBoltAction`, careful personality, the bot give of the long rifle) keeps keying on the class: R1.
- D7: the 50 / 50 Default / ACOG draw is the existing `DrawAndMount`; nothing AWP-specific.

### 6. Unchanged (R1, R3, AC10, AC13, AC14)

Class `SniperRifle` (as_ ban, Ghost Special Force ban, hostage Rebel ban, magazine kind, armour ratio 1.95, ballistics row, loadout cost); a rule
that clears the AWP clears its mount (the existing P15db path). A saved AWP loadout has no attachment: it loads as a Default AWP (no migration).
`tf_version.h` unchanged.

## Database changes

None.

## API changes

None new. Wire v6 and `tf_loadout_names` already carry an ACOG on any supported class; `weapon_data_t.iuser3` of the AWP stops carrying a
resume flag (client and server change together in one PrimeXT build).

## Environment variables

None (evidence uses `TF_LOADOUT_DIR`, `TF_SKINS_DIR` as today).

## Tests to define

- `client/tf_weapon_attach_selftest.cpp`: `TestAttachTable` -> 7 rows, `Supports( "weapon_awp", Acog )`; pool test -> seven "ACOG" variants, one
  AWP; `TestAttachModelsInstalled` / `TestAttachMountRows` cover the AWP through the table (AC15).
- `client/scope_selftest.cpp`, new `TestAwpMountedScope()` with the client-layer harness: Default AWP right button leaves FOV 0 and logs nothing;
  with `m_attach` = ACOG the right button gives FOV 55 and `ScopeFor` == the AUG row (pointer); a shot keeps FOV 55; a reload start, a holster start
  and a holster drop it; `WriteNetExtra` carries the kick only.
- `client/tf_accuracy_selftest.cpp` `TestAWP` rewritten to the Q1 table (every tier, zoomed and not, settled and right after a shot, air) and a new
  check that the Scout profile still equals the old `kSniperScopeBest` / `Worst` values and that `NpcProfile( WEAPON_AWP )` equals the old AWP
  profile (D8).
- `client/scope_selftest.cpp` mode tests: `AccuracyMode( AWP, *, false )` = Secondary, `AccuracyMode( AWP, *, true )` = Primary,
  `AccuracyModeFor( AWP, Acog, false, true )` = Primary, `AccuracyModeFor( M4A1, Acog, false, true )` = Primary (unchanged rule),
  `AccuracyModeFor( M4A1, Acog, true, false )` = Secondary.
- `client/tf_weapons_selftest.cpp`: AWP constants (6.5 kg, 123.2 u/s; ACOG 121.5 / 103.2), "every sniper rifle has a scope row **or takes a Scope
  item**", registry row unchanged otherwise.
- Server test build: `tf_test_attach` gets an AWP stage (give an ACOG AWP, zoom, shoot, drop, pick up by another player, SP save / load) printing
  `TFATTACH` / `TFSCOPE` lines; `tf_test_gungame botguns` already iterates the pool (it must report both AWP variants firing, `zoomed=0` for
  Default); a bot test stage (in `server/bot/tf_bot_loadout_run.cpp`'s test set) gives a bot a Default AWP at a target beyond `kZoomDist` and
  expects a shot with no `HoldWhy::Zoom` (`TFBOTREACT`).

### Existing tests that must change (BLOCKED - awaiting human confirmation)

| File | Line (origin/master) | Change | Why |
|---|---|---|---|
| `client/scope_selftest.cpp` | 51-64, 93-98, 150 (the AWP row and `AccuracyMode( AWP, ... )`) | rewritten: no AWP row; the modes above | D1 / Q1 |
| `client/scope_selftest.cpp` | 174-184 (AWP `WriteNetExtra` resume + kick) | kick only | R2 |
| `client/scope_selftest.cpp` | 201-336 (P15k zoom after the last round, P15v chamber reload with the zoom) | the chamber checks kept without FOV; the resume checks moved to the Scout (which keeps the bolt-action resume) or deleted | the AWP has no resume any more |
| `client/tf_accuracy_selftest.cpp` | 646-664 `TestAWP` (scoped 0.005, unscoped 0.085 ...) | the Q1 table | Q1 |
| `client/tf_weapons_selftest.cpp` | 735 (AWP 7.0 kg, 26.222), 748-750, 1919-1921 (AWP speeds, after 104's update) | 6.5 kg, new speeds | D5 |
| `client/tf_weapon_attach_selftest.cpp` | 97, 677, 683 ("six") | seven | D-scope |
| `client/tf_trigger_selftest.cpp`, `client/tf_killcam_selftest.cpp`, `client/tf_bot_selftest.cpp`, `server/tf_ghost_test.cpp`, `server/tf_zombie_test.cpp` | every check that zooms the AWP or reads `CAWPWeaponContext::Scope()` / `m_fResumeZoom` (the developer greps `WEAPON_AWP` with zoom / scope / fov) | a Default AWP does not zoom; the zoom case uses the Scout or an ACOG AWP | D1 |

## Files to create/change

PrimeXT:
- `game_shared/weapons/awp.h`, `awp.cpp` (base class, constants, accuracy constants, mode).
- `game_shared/weapons/tf_scope.h`, `tf_scope.cpp` (AWP row removed, `TierFollowsZoom`, both mode functions).
- `game_shared/weapons/tf_accuracy.h`, `tf_accuracy.cpp` (renamed Scout tiers, new AWP profile, `kAWPNpc`, `NpcProfile`).
- `game_shared/weapons/tf_weapon_attach.cpp` (support row; header comment "exactly ... seven").
- `game_shared/weapons/tf_gun_weapon.h`, `tf_gun_weapon.cpp` (`CanZoomNow`).
- `game_shared/weapons/tf_speed.h` (calibration comment only).
- `server/weapons/weapon_awp.cpp` (precache), `server/npc/npc_human.cpp` (`NpcProfile`), `server/bot/tf_bot_brain.cpp`,
  `server/bot/tf_bot_ghost_run.cpp`, `server/bot/tf_bot_attack_run.cpp`, `client/events/awp_fire_event.cpp` (comment).
- Tests listed above, `server/tf_attach_test.cpp` (AWP stage).
hl:
- `content/tactical-force/data/weapons/weapon_awp.json` (back, ground, mounts).
- The `game/primext` gitlink.

## Contract

```cpp
// awp.h
#define AWP_WEIGHT_KG		6.5f	// D5 (human 2027-01-02): without a scope; the ACOG adds its 0.45 kg
#define AWP_ZOOM_STAND_ACC	0.85f	// Q1: zoomed with the ACOG, settled (spread 0.0375)
#define AWP_ZOOM_DUCK_ACC	0.85f
#define AWP_ZOOM_MOVE_ACC	0.72f
#define AWP_ZOOM_WORST_STAND_ACC	0.79f	// right after a shot
#define AWP_ZOOM_WORST_DUCK_ACC	0.82f
#define AWP_ZOOM_WORST_MOVE_ACC	0.57f
#define AWP_UNSCOPED_ADD	0.025f	// Q1: not zoomed = zoomed - 10 points (75 % standing settled)
class CAWPWeaponContext : public CBasePlayerGun { /* SecondaryAttack -> MountedScopeSecondary; no resume */ };
// tf_scope.h
bool TierFollowsZoom( int weaponId, tf_weapon_attach::ItemId item );
// tf_accuracy.h
const Profile *NpcProfile( int weaponId );		// D8: the AWP keeps today's sniper profile for NPCs
// tf_gun_weapon.h
bool CBasePlayerGun::CanZoomNow() const;		// own scope row or a mounted scope
// tf_weapon_attach.cpp kSupport: + { "weapon_awp", ItemId::Acog }
```

## Done when

Self-tests pass in the test build, x64 real and test builds are clean, the fit rows are judged on screenshots (back, floor, ACOG in first and
third person), and the stage runs of `tf_test_attach` (AWP) and the bot / Gun game checks pass in SP and MP; the full evidence set is task 106.
