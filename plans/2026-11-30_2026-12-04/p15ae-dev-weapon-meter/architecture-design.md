# P15ae: dev weapon `weapon_meter` (replaces `tf_dev_aimdist`): architecture design

- **Task:** P15ae (`plans/2026-11-30_2026-12-04/p15ae-dev-weapon-meter/`). Feature ID: none yet. `description.txt` was written by the architect from the
  relayed request and is flagged for the product-owner.
- **Depends on:** P15ad (merged: fork `tf-base-157`, hl PR #183), P15ab (AR-10 on the named 11-animation set), P15ac (test-build dev weapons in the registry).
- **Branches:** fork `redplane/PrimeXT` `tf/p15ae-dev-weapon-meter` from the **latest `tf-base-N` tag when the work starts (157 today)**; own worktree (never the
  user's `dist\x64`, never another agent's worktree). hl `features/p15ae-dev-weapon-meter` bumps the gitlink and carries the data file. No engine change.
- **Status: READY (2026-12-06)** with the defaults of section 0 (none blocks the work). The removal of the P15ad tool and the change of its self-test are
  the human's own instruction ("This weapon replaces tf_dev_aimdist").
- **Author:** architect agent, 2026-12-06. No production code.

**Human override 2 (2026-12-06, recorded by the developer at the coordinator's relay):** the readout placement changes. With no dot or dot A only nothing changes (the readout stays under the crosshair: barrel to aim, then A to aim). **After dot B** (the A-B line exists) the readout under the crosshair is **hidden**; the A-B length is shown **only as a label drawn on the line**, at its midpoint, in the same `<xxx> Unit - <yyyy> meter` format, readable while zoomed; if the midpoint is off screen the label is drawn at the nearest visible point of the segment. **After the third click (clear)** the readout under the crosshair comes back. This supersedes the M3 sentence "the same text is also drawn at the segment's midpoint on screen": the label now replaces the text under the crosshair once B is placed.

## 0. Defaults chosen (the human may override)

**Human override (2026-12-06):** `weapon_meter` **zooms exactly like the AR-10**: Fire2 toggles the AR-10's scope (its single level, FOV `AR10_ZOOM_FOV` 40,
the AR-10 reticle overlay, blur and zoom sound), and the live line, dots and readout keep working and stay readable while zoomed. This replaces the
"Fire2 does nothing" part of M6; the details are M9 and D10.

| # | Point | Default |
|---|---|---|
| **M1** | **HUD slot.** | **Primary (key 1)**, position 13 (the next free primary position). A dev tool held like the AR-10; taking it with `give meter` drops the carried primary like any `give` (P11j), and picking that back up later swaps again. Alternative: another slot (the Equipment slot holds one item and is the C4's). |
| **M2** | **Identity.** | Class `weapon_meter`, code `meter` (`give meter` / `give weapon_meter`), HUD name `METER`, id **60** (the dev range at the top: the dev grenades are 61-63), new registry class **`WeaponClass::Tool`** (name `tool`): crosshair shown, no muzzle flash, no accuracy profile, never chosen by bots or NPCs, third-person hold of the AR-10 (`AR10_HOLD_EXT`, the rifle anim set). Weight **0 kg** (measuring never slows the player). |
| **M3** | **Readout under the crosshair** (format unchanged: `"%d Unit - %.2f meter"`, `--- Unit - --- meter` when nothing is hit). | **No dot:** barrel tip -> aim point. **Dot A placed:** A -> the current aim point (a thin preview line A -> aim is drawn). **A and B placed:** A -> B; the same text is also drawn at the segment's midpoint on screen (hidden when the midpoint is behind the camera). The live barrel line is always drawn. |
| **M4** | **Colours and sizes.** | Everything green (the P15ad live-line colour): live line width 2, A-B segment width 2, preview A -> aim width 1, dots spheres of radius 2 u. A live line that hits nothing (sky / out of range) is grey with the `---` text; the dots stay green. Always visible (no depth test). |
| **M5** | **A click that hits nothing** (sky, beyond 16384 u). | Ignored: no dot, the click count does not advance; log `TFMETER click ignored reason=no-hit`. |
| **M6** | **Fire feel.** | Fire is semi (one action per click), 0.2 s minimum between clicks; no shoot animation, no sound, no flash, no shell, no recoil, no spread change, no bullet, no item push. Fire2 = the AR-10 zoom (human override, M9). Reload does nothing. |
| **M9** | **Zoom (human override 2026-12-06).** | The AR-10's scope row is copied for the meter: FOV 40, one level, Fire2 toggles it (0.3 s toggle delay), the AR-10 reticle sprite, blur and zoom sound, the view model hidden while zoomed, unzoomed by a holster or a drop. One difference: **`hideHipCrosshair false`** (the AR-10 hides its crosshair unscoped; the meter keeps it, because the readout sits "right under the crosshair"). **No scope speed penalty:** the AR-10 itself has none (only the AWP adds `kScopeZoomExtraPenalty`), and the meter's weight is 0 kg, so the player keeps the full 118 u/s zoomed or not. While zoomed the view model is hidden, so the line starts at the **last captured barrel-tip position relative to the view** (kept, not aged out, while zoomed), and the readout keeps measuring barrel -> aim; it is drawn after (on top of) the scope overlay, inside the clear circle (24 px under the centre). |
| **M7** | **Dot lifetime.** | The dots belong to the local player's client and are drawn only while the meter is in hand; they are kept when switching away and back, and cleared by the third click, a map change (`VidInit`), or `tf_dev_meter_clear`. |
| **M8** | **Evidence aid.** | Each dot logs (console, both clicks): `TFMETER dot=A pos=(x y z) barrel=<u> u (<m> m)` / `TFMETER dot=B pos=(x y z) ab=<u> u (<m> m)` and `TFMETER clear`; `tf_dev_meter_print` (replaces `tf_dev_aimdist_print`) prints `TFMETER live=<u> u (<m> m) src=<tip|muzzle|hand> hit=<world|sky|entity|player|none> dots=<0|1|2> [ab=<u> u (<m> m)]`. |

## 1. Goal

In the test build only, `weapon_meter` (the AR-10's models) draws a line from its barrel tip to the aim point with the distance under the crosshair, and
measures between two points placed by Fire (click 1 = A, click 2 = B and the A-B line, click 3 = clear), firing nothing and using no ammo; the
`tf_dev_aimdist` cvar and commands are removed.

## 2. Findings (fork `tf-base-157`)

- **P15ad tool** (`client/hud_aim_distance.cpp`, whole body under `TF_DEV_TESTS`): `TF_AimDistance_Frame()` (called from `HUD_CreateEntities`, `entity.cpp:300`)
  does the event-pattern trace (`PM_STUDIO_BOX`, the local player ignored), the barrel / hand start (`R_StudioGetViewModelTipRel`, then the attachment 0
  muzzle), `CDebugVisualizer` one-frame line + sphere, and `CHudAimDistance::Draw` writes the readout at `TextTopOffset( LastOuterExtentPx())`. Cvar
  `tf_dev_aimdist`, commands `tf_dev_aimdist_toggle` / `_print`. Pure part `game_shared/weapons/tf_aim_distance.{h,cpp}`; self-test `client/tf_aimdist_selftest.cpp`.
  None of it is mentioned in `CLAUDE.md` or the agent wiring blocks; `TACTICAL_FORCE.md` has the section "Aim distance tool (P15ad, test build)".
- **Barrel tip.** The drawn tip (P13t, farthest vertex along the view forward) is only computed while `g_StudioRenderer.m_trackTip` is on, and `entity.cpp`
  switches that flag on and off for the first-person muzzle flash (`:365`, `:371`, `:466`); otherwise P15ad fell back to attachment 0. The meter needs the tip
  every frame, without fighting the flash code (D4).
- **Dev weapons.** The dev grenades (P15ac) are registry rows compiled only in the test build, ids 61-63, each with a committed
  `content/tactical-force/data/weapons/weapon_devgrenade<n>.json` (ground row), and the registry-count self-test lists include their contexts.
  `tf_weapon_data::Targets` gives every registry row that is not a Pistol / Equipment / Grenade a back row check, and `GroundTargets` every row a ground check.
- **Prediction.** Weapon prediction is always on (`UsePredicting()`); a predicted command may be run several times, and `m_pLayer->ShouldRunFuncs()` is true
  only on its first run: the right gate for a once-per-click client action.
- **Bots.** `tf_bot_loadout_run.cpp:36` picks round primaries by class (Shotgun, Rifle, Marksman, Sniper, SMG): a `Tool` class is never picked.
- **AR-10** (`ar10.h`): `AR10_V_MODEL` / `AR10_P_MODEL`, the named 11-animation set (P15ab), `AR10_DRAW_ANIM_TIME`, hold extension `ak47`; its data row
  (`weapon_ar10.json`) has the back and ground rows for the same p_ model.

## 3. Design

| # | Decision |
|---|---|
| **D1** | **Weapon, test build only.** `game_shared/weapons/tf_dev_meter.{h,cpp}` (`CMeterWeaponContext : CScopedWeaponContext` (P12q, the AR-10's base), whole files under `#ifdef TF_DEV_TESTS`), `server/weapons/weapon_meter.{h,cpp}` (`CMeter : CBasePlayerWeapon`, `LINK_ENTITY_TO_CLASS( weapon_meter )`, under `TF_DEV_TESTS`), the registry row and the client prediction factory line under `TF_DEV_TESTS`. The real game has no class, no row, no `give meter`. |
| **D2** | **Item info and context.** `iSlot 0`, `iPosition 13`, `iMaxClip WEAPON_NOCLIP`, no ammo (`pszAmmo1 NULL`, `iMaxAmmo1 -1`), flags `SELECTONEMPTY | NOAUTORELOAD | NOAUTOSWITCHEMPTY`; `IsUseable()` true (as the C4); trigger `kSemiOnly`; shells false; chamber left at the default (no magazine, so it never applies; `TestChamberRule` needs no new exception); no `SetSustainedAccuracy`, no RPM range, no accuracy profile. Models `AR10_V_MODEL` / `AR10_P_MODEL` (Precache, Deploy, `PlayerWeaponModel()`, the registry row: one source); `<W>_NAMED_ANIMS true`: `Deploy` = `DefaultDeploy( ..., tf_weapon_anim::kFromSet, ... )` (draw / draw_initial), `WeaponIdle` = `NamedWeaponIdle()`, the P15p holster switch works as for the AR-10; `FallbackAnimLength` returns the AR-10 constants. `PrimaryAttack`: `m_flNextPrimaryAttack = 0.2 s`, no animation, no event, no bullet; on the client, when `m_pLayer->ShouldRunFuncs()`, it calls `TF_Meter_Click()` (D5); on the server it only logs `TFMETER click side=server p=<n> n=<count>`. `SecondaryAttack`: the inherited `CScopedWeaponContext::SecondaryAttack` (the zoom toggle, D10). `Reload`: nothing. `Deploy` calls `ScopedDeploy()` after `DefaultDeploy`; `Holster` is the scoped one (unzooms). |
| **D3** | **Data rows.** `content/tactical-force/data/weapons/weapon_meter.json` with the AR-10's `backWeapon` slot 0 and `ground` rows copied as they are (the same p_ model, so the same fit; no hand tuning). `TestBackWeapon`, `TestWeaponDataFiles` and `TestGroundDataFiles` stay green through their registry loops. No FGD entry, no armoury item, no `import-dev-assets.bat` line (the AR-10 models are already installed). |
| **D4** | **Barrel tip every frame.** `CStudioModelRenderer` gets a second flag `m_trackTipTool` (setter `R_StudioTrackViewModelTipTool( bool )`), and the tip is computed when `m_trackTip || m_trackTipTool || tf_muzzle_debug >= 2`. The meter frame sets it while the meter is in hand and clears it otherwise; the flash code keeps owning `m_trackTip`. Start point: the tip (age <= 2 frames), else the attachment 0 muzzle, else the hand point (`tf_aim_distance::SourceFor`, kept). **While zoomed** (the view model is hidden, so no fresh capture) the tool keeps using the last fresh view-relative tip (`rel`), whatever its age, as long as the meter stays in hand (D10). |
| **D5** | **Client tool** (`client/hud_meter.{h,cpp}`, replaces `hud_aim_distance.cpp`; body under `TF_DEV_TESTS`). `TF_Meter_Frame()` (the old `TF_AimDistance_Frame` slot in `entity.cpp`) runs every frame when the local player is alive, in first person, not observing, with `WEAPON_TF_METER` in hand: the P15ad trace and start point, the live line, the dots / segment / preview (M3, M4) and the readout state. `TF_Meter_Click()` only increments a pending-click counter; the next `TF_Meter_Frame` consumes it with that frame's trace, so one click = one action, using exactly the point under the crosshair that frame. `CHudMeter::Draw` writes the readout under the crosshair (`TextTopOffset( LastOuterExtentPx())`, unchanged) and, with two dots, the midpoint label (`gEngfuncs.pTriAPI->WorldToScreen`). Commands: `tf_dev_meter_print`, `tf_dev_meter_clear`. |
| **D6** | **Pure rules** in `game_shared/weapons/tf_aim_distance.{h,cpp}` (kept, extended): keep `UnitsToMeters`, `FormatReadout`, `TextTopOffset`, `SourceFor`, `HandPoint`, the constants; **remove** `Mode` / `ModeFromCvar` (the cvar is gone); add the meter state: `struct MeterPoints { int count; V3 a, b; }`, `MeterClick OnClick( MeterPoints&, bool hit, const V3 &aim )` (0 -> A; 1 -> B; 2 -> clear; a miss -> ignored, unchanged), `MeterReadout ReadoutFor( const MeterPoints&, bool liveHit, const V3 &liveAim, const V3 &start )` (M3: which pair is measured, the units, hit / no hit), `float Distance( const V3&, const V3& )`, `V3 Midpoint( ... )`. |
| **D7** | **Removal of P15ad.** Delete `client/hud_aim_distance.cpp`, the cvar `tf_dev_aimdist` and the commands `tf_dev_aimdist_toggle` / `tf_dev_aimdist_print`, the `CHudAimDistance` element (`hud.h` / `hud.cpp`), and its CMake lines; rename `client/tf_aimdist_selftest.cpp` -> `client/tf_meter_selftest.cpp` (console `tf_meter_selftest`), dropping the `ModeFromCvar` checks. `CHudCrosshair::LastOuterExtentPx()` stays (the meter uses it). `TACTICAL_FORCE.md`: the P15ad section is replaced by "Dev weapon weapon_meter (P15ae, test build; replaces P15ad tf_dev_aimdist)". `CLAUDE.md` and the agent wiring do not mention `tf_dev_aimdist`: no change there. |
| **D8** | **Registry class `Tool`.** `WeaponClass::Tool` (`WeaponClassName` "tool"), present in both builds (only the test-build row uses it): `tf_player_anim` maps it to the rifle set; `HidesCrosshair( Tool )` false, `HidesHipCrosshair` false; `tf_muzzle_flash` has no row (no flash); the bot rating (`RateWeapon`) returns 0 for it and the round loadout never lists it; NPC loadouts already exclude it; `tf_weapon_data::Targets` keeps it (a Primary-slot weapon gets a back row). |
| **D9** | **SP / MP.** Client-side state and drawing, no network change; the server only gates the click rate. A listen-server host and a remote client behave the same (the remote client's prediction calls `TF_Meter_Click` once per click through `ShouldRunFuncs`). Other players do not see someone else's dots (by design: a personal measuring tool). |
| **D10** | **Zoom (human override, M9).** A test-build `tf_scope` row for `WEAPON_TF_METER` (under `#ifdef TF_DEV_TESTS` in `kScopes`): the AR-10 row's values (`AR10_ZOOM_FOV`, `hideViewModelZoomed true`, `resumeAfterShot false`, `blurTapPx 1.5`, `zoomSelectsTier true`, the AR-10 reticle sprite and zoom sound) except **`hideHipCrosshair false`**. Everything the AR-10 gets from the row (overlay, blur, hidden view model, the `scopezoom` event, holster / drop unzoom, the `iuser3` resume flag in `WeaponNetExtra`) comes for free through `CScopedWeaponContext` and the client overlay; no new network field. **No speed penalty:** the meter does not override `ExtraSpeedPenalty()` (as the AR-10; only the AWP adds the scope penalty) and weighs 0 kg. **Readable while zoomed:** `CHudMeter` is drawn after the sniper-scope overlay (registered after it, so its `Draw` runs later and the text is on top), at `TextTopOffset( 0 )` = 24 px under the centre while zoomed (the crosshair is the scope's), inside the clear circle; the world lines and dots are drawn in the 3D pass and show through the circle; the midpoint label uses `WorldToScreen` with the zoomed projection and is skipped when it falls outside the screen. Log: the existing `TFSCOPE` lines; `tf_dev_meter_print` adds `zoom=<0|1>`. |

## 4. Contract (signatures only)

```cpp
// game_shared/weapons/tf_dev_meter.h (new, TF_DEV_TESTS only)
#define WEAPON_TF_METER		60
#define METER_CODE		"meter"
#define METER_CLASSNAME		weapon_meter
#define METER_V_MODEL		AR10_V_MODEL
#define METER_P_MODEL		AR10_P_MODEL
#define METER_HOLD_EXT		AR10_HOLD_EXT
#define METER_WEIGHT_KG		0.0f
#define METER_NAMED_ANIMS	true
#define METER_TRIGGER_MODES	tf_trigger::kSemiOnly
#define METER_CLICK_INTERVAL	0.2f
class CMeterWeaponContext : public CScopedWeaponContext	// the zoom (D10); SecondaryAttack, Holster, ItemPostFrameBegin and the net extra are inherited
{
public:
	CMeterWeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// CScopedWeaponContext( layer, chamber default, no shells, METER_TRIGGER_MODES )
	int GetItemInfo( ItemInfo *p ) const override;
	bool Deploy() override; void PrimaryAttack() override; void Reload() override {}
	void WeaponIdle() override;			// NamedWeaponIdle
	bool IsUseable() override { return true; }
	const char *PlayerWeaponModel() const override { return METER_P_MODEL; }
	float WeightKg() const override { return METER_WEIGHT_KG; }
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;	// the AR-10 constants
};
// + AssignedWeaponID<CMeterWeaponContext> = WEAPON_TF_METER
// game_shared/weapons/tf_scope.cpp (changed, TF_DEV_TESTS only): { WEAPON_TF_METER, AR10_ZOOM_FOV, false /*hip crosshair kept*/, true, false, 1.5f, true, <the AR-10 reticle>, <the AR-10 zoom sound> }

// game_shared/weapons/tf_aim_distance.h (changed): Mode / ModeFromCvar removed; added
struct MeterPoints { int count = 0; V3 a{}, b{}; };
enum class MeterClick { PlacedA, PlacedB, Cleared, Ignored };
MeterClick OnClick( MeterPoints &p, bool hit, const V3 &aim );
struct MeterReadout { bool hit; float units; enum class Pair { StartToAim, AToAim, AToB } pair; };
MeterReadout ReadoutFor( const MeterPoints &p, bool liveHit, const V3 &liveAim, const V3 &start );	// count 2 -> AToB (always a hit); 1 -> AToAim (hit = liveHit); 0 -> StartToAim
float Distance( const V3 &a, const V3 &b ); V3 Midpoint( const V3 &a, const V3 &b );
const char *MeterClickName( MeterClick c );	// "A", "B", "clear", "ignored"

// client/hud_meter.h (new, TF_DEV_TESTS): class CHudMeter : public CHudBase { Init, VidInit (clears the dots), Draw };
void TF_Meter_Frame( void ); void TF_Meter_Click( void );
// client/render/gl_studio.h (changed): bool m_trackTipTool = false;  inline void R_StudioTrackViewModelTipTool( bool on );
// tf_weapon_registry.h (changed): WeaponClass::Tool; test-build row { METER_CODE, "weapon_meter", WEAPON_TF_METER, "METER", METER_TRIGGER_MODES, WeaponClass::Tool, METER_P_MODEL, METER_WEIGHT_KG, -1, METER_HOLD_EXT, METER_NAMED_ANIMS }
```

## 5. Tests to define

- **`client/tf_meter_selftest.cpp`** (renamed from `tf_aimdist_selftest.cpp`, console `tf_meter_selftest`; the P15ad checks of `UnitsToMeters`, `FormatReadout`,
  `SourceFor`, `HandPoint`, `TextTopOffset` stay; the `ModeFromCvar` checks go with the cvar), plus:
  - `OnClick`: 0 + hit -> PlacedA (count 1, a = aim); 1 + hit -> PlacedB (count 2); 2 + hit -> Cleared (count 0); 2 + miss -> Cleared (clearing needs no hit); 0 / 1 + miss -> Ignored, unchanged; four clicks -> A, B, clear, A.
  - `ReadoutFor`: 0 dots -> StartToAim = |aim - start|, hit = liveHit; 1 dot -> AToAim = |aim - a|, a live miss -> hit false; 2 dots -> AToB = |b - a| (hit true, whatever the live trace).
  - `Distance` / `Midpoint`: (0 0 0)-(39.37 0 0) -> 39.37 u = 1.00 m; midpoint exact.
  - The meter context (`CMeterWeaponContext` on a client layer): item info slot 0, position 13, no ammo, `WEAPON_NOCLIP`, `SELECTONEMPTY`; `IsUseable`; `UsesNamedAnims`; weight 0; no accuracy profile; models = the AR-10's; Fire held 1 s at 0.01 s frames -> exactly 1 action (semi), clicks every 0.05 s -> no two closer than 0.2 s; no ammo change, no shoot animation sent; a re-run (non-first) prediction pass of the same command does not call the click hook (`ShouldRunFuncs` false).
  - Zoom (D10): `tf_scope::GetScope( WEAPON_TF_METER )` exists with the AR-10 row's FOV, reticle, sound, `hideViewModelZoomed`, `resumeAfterShot`, `zoomSelectsTier` and `hideHipCrosshair false`; Fire2 zooms to `AR10_ZOOM_FOV`, Fire2 again (after 0.3 s) unzooms; `Holster()` unzooms; Fire while zoomed places a dot and keeps the zoom; `GetSpeedPenalty()` = 0 zoomed and unzoomed; `tf_speed::EffectiveMaxSpeed` with the meter zoomed = 118.
  - The zoomed start point: with a stale tip capture (age 50 frames) and zoom on, the tool's start rule keeps the last tip (Muzzle source); unzoomed with the same age it falls back as before (attachment 0, then hand).
  - Registry: the `meter` row (test build) has class `Tool`, id 60, the AR-10 p_ model, `namedAnims`; `WeaponClassName( Tool )` = "tool"; `RateWeapon( Tool, ... )` = 0; `tf_player_anim::ForClass( Tool )` = the rifle set.
- **Existing tests that change** (the human's instruction to replace the tool covers them):
  - `client/tf_aimdist_selftest.cpp`: renamed and its `ModeFromCvar` checks removed (above).
  - The registry-count lists (`tf_weapons_selftest.cpp` P13m source, chamber, P15x RPM table, P14p empty; `tf_player_anim_selftest.cpp` hold ext): add the meter context in the test build (additive, as for the dev grenades). The P13m source check's expected p_ path gets the meter exception (it shares the AR-10's model, as the dev grenades share the M61's).
  - Scope-table tests (`TestScope*` / the P12q scope checks): if one pins the number of `kScopes` rows or that every `hideHipCrosshair` row is a sniper, the meter row (test build only, class `Tool`) is added as an exception (additive).
  - Anything else that breaks: the developer stops and asks.
- **Server** `tf_test_meter <client#>` (test build, SP and MP; `TFMETERTEST ... PASS/FAIL`): `give meter` (the carried primary is dropped, the meter is in hand, slot 0); no ammo anywhere; 5 scripted clicks at 0.25 s: 5 server `TFMETER click` lines, no `TFSHOT`, no damage to a dummy NPC in front, no pushed item; Fire2 zooms (player FOV 40) and again unzooms, a switch away unzooms, the player's max speed stays 118 zoomed; the AR-10 still works afterwards (give it back).
- **Evidence** (test build `TF_EXPECT_KIND=test`, own worktree dist, `run.bat` 1600x900, no mouse capture): SP `+map tf_grenadetest` (5 m floor stripes): screenshots of the live line from the AR-10 barrel tip with the readout; dot A on the 0 m stripe and B on the 10 m stripe -> `394 Unit - 10.00 meter` (give or take the exact spots) with the midpoint label; the third click clears; the sky -> grey line and `---`; **zoomed** (Fire2): the AR-10 reticle overlay, the readout readable on top of it, the live line, dots A / B and the A-B segment visible through the scope, a dot placed while zoomed lands on the reticle centre; `tf_dev_meter_print` lines; `tf_dev_aimdist` is now an unknown command. MP listen server + a second client: the same on the client (dots placed once per click, the `TFMETER dot=` lines match the clicks). Real build smoke: `give meter` does nothing, `tf_dev_meter_*` unknown, no `Host_Error`. Every self-test suite: 0 failed.

## 6. Files to create / change

Fork (`game/primext`):

| File | Change |
|---|---|
| `game_shared/weapons/tf_dev_meter.{h,cpp}` | **new** (D1, D2), test build |
| `server/weapons/weapon_meter.{h,cpp}` | **new**, test build |
| `game_shared/weapons/tf_aim_distance.{h,cpp}` | D6 (meter rules added, `Mode` removed) |
| `game_shared/weapons/tf_scope.cpp` | the test-build meter scope row (D10) |
| `game_shared/weapons/tf_weapon_registry.{h,cpp}` | `WeaponClass::Tool`, the test-build row |
| `game_shared/weapons/tf_player_anim.cpp`, `game_shared/bot/tf_bot_combat.cpp` | `Tool` -> rifle set; `RateWeapon( Tool )` = 0 |
| `client/hud_meter.{h,cpp}` | **new** (D5); `client/hud_aim_distance.cpp` **deleted** |
| `client/hud.h`, `client/hud.cpp`, `client/entity.cpp` | `CHudMeter` replaces `CHudAimDistance`; `TF_Meter_Frame` replaces `TF_AimDistance_Frame` |
| `client/render/gl_studio.h`, `client/render/gl_studio_draw.cpp` | `m_trackTipTool` (D4) |
| `client/weapon_predicting_context.cpp` | the meter context factory line (test build) |
| `client/tf_meter_selftest.cpp` (renamed from `tf_aimdist_selftest.cpp`), `client/tf_weapons_selftest.cpp`, `client/tf_player_anim_selftest.cpp` | section 5 |
| `server/game.cpp` | `tf_test_meter` (test build) |
| `client/CMakeLists.txt`, the server / shared source lists | new and removed files |
| `TACTICAL_FORCE.md` | the P15ad section replaced by the meter section (D7) |

hl: `content/tactical-force/data/weapons/weapon_meter.json` (**new**, D3), `plans/.../p15ae-dev-weapon-meter/{implementation-plan.md, evidence/}`, the gitlink bump.
No FGD, armoury, asset-import, `CLAUDE.md` or agent-wiring change (none mentions `tf_dev_aimdist`; dev weapons are not in the FGD).

## 7. Database, API, environment variables

None. No network or delta change. `tf_dev_aimdist` (a test-build console variable) is removed; no new cvar.

## 8. Done when

Test and real x64 builds clean; every self-test suite 0 failed; `tf_test_meter` PASS in SP and MP; the evidence of section 5 under `evidence/`;
`tf_dev_aimdist*` gone; `TACTICAL_FORCE.md` updated; fork PR merged and tagged; hl PR bumps the gitlink with `weapon_meter.json`.
