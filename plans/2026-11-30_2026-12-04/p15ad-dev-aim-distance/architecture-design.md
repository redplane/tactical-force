# P15ad: dev-mode aim distance tool: architecture design

- **Task:** P15ad (`plans/2026-11-30_2026-12-04/p15ad-dev-aim-distance/`). Feature ID: none yet. `description.txt` was written by the architect from the
  human's request and is flagged for the product-owner.
- **Depends on:** nothing open. Uses P11e (view-model muzzle capture), P10b (crosshair), P14e (test build), the debug visualizer of PrimeXT.
- **Branches:** fork `redplane/PrimeXT` `tf/p15ad-dev-aim-distance` from the **latest `tf-base-N` tag at the moment the work starts**. Today the main
  checkout is at `tf-base-156`; a developer is working on P15ac (M61 blast-radius debug circle) in `D:\big-projects\hl-p15ac` and `tf-base-157` is pending,
  so take 157 (or later) if it exists by then. Work in a separate worktree, never in `D:\big-projects\hl-p15ac` and never in the user's `dist\x64`.
  hl `features/p15ad-dev-aim-distance` bumps the gitlink. No engine change.
- **Status: READY (2026-12-05)** with the defaults of section 0; the questions there are confirmations, not blockers.
- **Author:** architect agent, 2026-12-05. No production code.

## 0. Defaults chosen (the human may override; none blocks the work)

| # | Point | Default |
|---|---|---|
| **A1** | **Which distance is shown.** | **Eye -> hit point** (the crosshair point: the same distance the player judges by eye, the one a scope / range estimate means). The line is still drawn from the barrel. `tf_dev_aimdist 2` shows **barrel -> hit point** instead; the console print (A5) always gives both. |
| **A2** | **Number format.** | `"%d Unit - %.2f meter"`: whole units (rounded), metres with 2 decimals (1 cm), e.g. `1969 Unit - 50.00 meter`, `48 Unit - 1.22 meter`. Metres = units x 0.0254 (`INCH2METER`, `mathlib.h`: exactly 1 u = 1 in). |
| **A3** | **Nothing hit** (sky, or nothing within the 16384 u trace). | Text `--- Unit - --- meter` in grey; the line is drawn grey to the trace end. A hit draws the line green with a small marker (a 1.5 u sphere) at the hit point, text white. |
| **A4** | **Toggle.** | Client cvar **`tf_dev_aimdist`** (0 off = default, 1 on with the eye distance, 2 on with the barrel distance) and the bindable command **`tf_dev_aimdist_toggle`** (0 <-> 1; from 2 it goes to 0). Not archived: every game starts with it off. |
| **A5** | **Evidence aid.** | Command **`tf_dev_aimdist_print`**: one console line `TFAIMDIST eye=<u> u (<m> m) barrel=<u> u (<m> m) src=<muzzle|hand> hit=<world|sky|none|<classname>> w=<code|->`. |
| **A6** | **Weapons without a barrel.** | Decided by the registry class, not by the model: `Grenade` and `Equipment` (C4), and any future melee class, use the **hand point** = the eye + 16 u forward + 6 u right - 6 u up (view frame). Also the hand point when nothing is in hand or the muzzle capture is stale (> 2 frames, e.g. the view model is hidden). Reason: the M61's v_ attachment 0 is its `target_view` camera bone, not a barrel. |

## 1. Goal

In the test build only, a toggle draws a line every frame from the player's gun barrel (or hand) to the point under the crosshair and writes the
distance right under the crosshair as `<units> Unit - <metres> meter`, the same in SP and MP, entirely on the client.

## 2. Findings (fork `tf-base-156`)

- **Barrel point.** `CStudioModelRenderer` stores the view model's attachment 0 relative to the rendered view each frame (`m_vmMuzzleRel`,
  `gl_studio_draw.cpp:1584-1590`); `R_StudioGetViewModelMuzzleRel( rel, age )` returns it with its age in frames, and `entity.cpp` (`TF_MuzzleDebug_Frame`)
  already rebuilds the world point as `vieworg + fwd*rel.x + right*rel.y + up*rel.z` (the P11e tracer does the same). The point is on the drawn barrel
  (the view model's own FOV is taken into account by that capture, as for the tracer).
- **World line drawing.** `CDebugVisualizer::GetInstance().DrawVector( pos, dir, color, lifespan, depthTest, lineWidth )` draws a plain segment
  `pos -> pos + dir`; `lifespan = std::nullopt` lives one frame (`RunFrame` evicts it next tick), so calling it every frame gives a live line.
  `DrawSphere` gives the hit marker. Client only.
- **Client trace.** `gEngfuncs.pEventAPI->EV_SetUpPlayerPrediction` / `EV_PushPMStates` / `EV_SetSolidPlayers` / `EV_SetTraceHull( 2 )` /
  `EV_PlayerTrace( start, end, PM_STUDIO_BOX, -1, &tr )` / `EV_PopPMStates` is the pattern the fire events use: it ignores the local player and hits
  world, brush entities and studio hitboxes (players, NPCs). Sky: `EV_TraceTexture` (or the surface of the hit) names the sky texture.
- **Text.** `gHUD.DrawHudString` / `DrawHudStringReverse`; `hud_spread_debug.cpp` is the dev overlay pattern (`CVAR_REGISTER` under `TF_DEV_TESTS`).
  The crosshair is drawn by `CHudCrosshair` (`hud_crosshair.cpp`), centred on the screen; its arms grow with the spread.
- **Units.** `mathlib.h` `INCH2METER( x )` (0.0254), the project scale.

## 3. Design

| # | Decision |
|---|---|
| **D1** | **All client side, test build only.** A new HUD element `CHudAimDistance` (`client/hud_aim_distance.{h,cpp}`), the whole file body under `#ifdef TF_DEV_TESTS` (registered in `CHud::Init` the same way as the other test-build elements). Nothing on the server, no network, no delta change. In the real game the cvar and commands do not exist. |
| **D2** | **Every frame** (the element's `Draw`, after the view is set up for the frame): when `tf_dev_aimdist` != 0 and the local player is alive, in first person and not an observer: eye = `GetVieworg()`, dir = `GetVForward()`; trace eye -> eye + dir x 16384 (D-trace below); start point = the barrel (`R_StudioGetViewModelMuzzleRel`, age <= 2) or the hand point (A6); `DrawVector( start, end - start, colour, std::nullopt, false /*no depth test: always visible*/, 2.0f )`; on a hit, `DrawSphere( end, 1.5f, ... )`; text under the crosshair. |
| **D3** | **Trace.** `tf_aim_trace` helper in the same file: the event-trace pattern of section 2 with `PM_STUDIO_BOX` (players and NPCs are measured on their hitboxes, the same surface a bullet hits), ignoring the local player. Hit = fraction < 1 and not sky (`EV_TraceTexture` name begins `sky`, case-insensitive). |
| **D4** | **Placement.** Centred horizontally on the screen; its top at the screen centre + `max( 24 px, crosshair outer extent + 8 px )`, so it stays right under the crosshair and below its arms when they spread. `CHudCrosshair` gets a read-only accessor `int LastOuterExtentPx() const` (the half-size of what it drew last frame, 0 when hidden); a scoped weapon (crosshair hidden) uses the 24 px. Font: the HUD string font (`DrawHudString`), centred by measuring the string width. |
| **D5** | **Pure part** `game_shared/weapons/tf_aim_distance.{h,cpp}` (compiled in both DLLs, no engine calls; only the test build calls it): unit conversion, formatting, the muzzle/hand decision and the hand point. It is what the self-test covers. |
| **D6** | **Logs:** `TFAIMDIST on mode=<1|2>` / `TFAIMDIST off` on each change (`Con_DPrintf`), the A5 print line. No per-frame log. |
| **D7** | **SP / MP.** Client-only and independent of the rules class; in MP other players are measured at their client-side positions (what the player sees). Works for a listen-server host and a remote client alike. |

## 4. Contract (signatures only)

```cpp
// game_shared/weapons/tf_aim_distance.h (new, pure)
namespace tf_aim_distance
{
constexpr float kTraceLength = 16384.0f;		// u
constexpr int kMaxMuzzleAgeFrames = 2;
constexpr float kHandForward = 16.0f, kHandRight = 6.0f, kHandUp = -6.0f;	// view frame, u
enum class Mode { Off = 0, Eye = 1, Barrel = 2 };
Mode ModeFromCvar( float value );			// <= 0 or NaN -> Off; 2 -> Barrel; any other value > 0 -> Eye
enum class Source { Muzzle, Hand };
Source SourceFor( int weaponClass, bool hasWeapon, bool hasMuzzleCapture, int muzzleAgeFrames );	// Grenade / Equipment / no weapon / no or stale capture -> Hand
float UnitsToMeters( float units );			// INCH2METER
int FormatReadout( char *out, int outSize, bool hit, float units );	// hit: "%d Unit - %.2f meter" (units rounded, metres from the unrounded units); else "--- Unit - --- meter"; returns the length
int TextTopOffset( int crosshairExtentPx );		// max( 24, extent + 8 )
}

// client/hud_aim_distance.h (new, test build only)
class CHudAimDistance : public CHudBase
{
public:
	int Init( void ) override; int VidInit( void ) override; int Draw( float flTime ) override;
private:
	cvar_t *m_pMode = nullptr;
	tf_aim_distance::Mode m_lastMode = tf_aim_distance::Mode::Off;	// for the on / off log
};
// commands: tf_dev_aimdist_toggle, tf_dev_aimdist_print; cvar: tf_dev_aimdist (FCVAR_CLIENTDLL, "0")

// client/hud_crosshair.h (changed): int LastOuterExtentPx() const;
```

## 5. Tests to define

- **Self-test** (test build), `TestAimDistance` added to the client suite `tf_weapons_selftest` (or a new `tf_aimdist_selftest` if the developer prefers; either way it runs in the self-test pass):
  - `UnitsToMeters`: 39.37 -> 1.0 (+-0.001), 1968.5 -> 50.0 (+-0.01), 0 -> 0.
  - `FormatReadout`: hit 1968.5 -> `"1969 Unit - 50.00 meter"`; hit 48 -> `"48 Unit - 1.22 meter"`; hit 0.4 -> `"0 Unit - 0.01 meter"`; no hit -> `"--- Unit - --- meter"`; a small buffer is truncated, never overrun.
  - `ModeFromCvar`: 0, -1, NaN -> Off; 1, 0.5 -> Eye; 2 -> Barrel.
  - `SourceFor`: a rifle with a fresh capture -> Muzzle; age 3 -> Hand; no capture -> Hand; Grenade (M61) and Equipment (C4) with a capture -> Hand; no weapon -> Hand.
  - `TextTopOffset`: 0 -> 24, 10 -> 24, 40 -> 48.
- **Existing tests that must change:** none.
- **Evidence runs** (test build `TF_EXPECT_KIND=test`, own worktree dist, `run.bat` 1600x900, no mouse capture):
  1. SP `scripts\run.bat x64 +developer 2 +map tf_grenadetest` (its floor stripes every 5 m give known distances; any map works): `tf_dev_aimdist 1`. Screenshots: AK-47 aiming at the 10 m and 50 m stripes (the text reads about 394 Unit - 10.00 meter / 1969 Unit - 50.00 meter, give or take where the stripe is hit), the green line leaving the barrel tip; the sky (`--- Unit - --- meter`, grey line); the M61 in hand (the line starts at the hand); a scoped AWP; `tf_dev_aimdist 2` shows the barrel distance; `tf_dev_aimdist_print` lines; the toggle on and off.
  2. MP listen server `+maxplayers 4` and a second client: the same on the client, aiming at the host player (hit = player).
  3. Real build smoke (`scripts\build-game.bat x64`): `tf_dev_aimdist`, `tf_dev_aimdist_toggle`, `tf_dev_aimdist_print` are unknown commands; no `Host_Error`.

## 6. Files to create / change

Fork (`game/primext`):

| File | Change |
|---|---|
| `game_shared/weapons/tf_aim_distance.{h,cpp}` | **new**, pure (D5) |
| `client/hud_aim_distance.{h,cpp}` | **new**, test build only (D1-D4, D6) |
| `client/hud.h`, `client/hud.cpp` | declare / init / vidinit the element (test build only) |
| `client/hud_crosshair.{h,cpp}` | `LastOuterExtentPx()` accessor (both builds; the value is written where the crosshair is drawn) |
| the self-test file of section 5 | `TestAimDistance` |
| build lists | the new files in the client DLL (and `tf_aim_distance.cpp` wherever the other shared `tf_*.cpp` are listed) |
| `TACTICAL_FORCE.md` | a short section "Aim distance tool (P15ad, test build)": cvar, commands, format, sources |

hl: `plans/2026-11-30_2026-12-04/p15ad-dev-aim-distance/{implementation-plan.md, evidence/}`, the gitlink bump. No FGD, data file, asset or convention change.

## 7. Database, API, environment variables

- Database changes: none. API / network changes: none. Environment variables: none (`tf_dev_aimdist` is a test-build console variable).

## 8. Done when

- Test and real x64 builds are clean; the self-tests report 0 failed; the section 5 evidence (screenshots, print lines) is under `evidence/` for SP and MP;
  the real-build smoke shows the tool is absent; `TACTICAL_FORCE.md` updated; fork PR merged and tagged, hl PR bumps the gitlink.
