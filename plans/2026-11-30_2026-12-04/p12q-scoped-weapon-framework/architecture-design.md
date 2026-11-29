# P12q — Scoped-weapon framework (every scope behaves like the AWP; weapon classes and the crosshair rule): architecture design

- **Task:** P12q (`plans/2026-11-30_2026-12-04/p12q-scoped-weapon-framework/`). Split out by the architect from the human's
  2026-11-29 AUG A2 / AR-10 request: the general rules "every scoped weapon behaves like the AWP when zoomed (blur, etc.)"
  and "among guns only sniper rifles have no dynamic crosshair", plus a per-weapon reticle sprite.
- **Feature ID:** none assigned (no product-owner pass). Suggested F12.15 "Scoped-weapon framework". Touches F11.15 (P11o
  AWP), P12g (AWP kick/Settle), F10.2 (P10b crosshair).
- **Depends on (as merged):** P11o (`tf_scope`, `CHudSniperScope`, `scope_math`, view-model hide), P12g, P12i (zoom resume
  rule `awp::DecideZoomResume`), P12o-B (FAMAS `iuser3`), **P12p (`tf-base-40`)**.
- **Status:** **ready** (no existing test changes; OQ-Q1..Q3 resolved by the human 2026-11-29 at the recommended defaults).
- **Author:** architect agent, 2026-11-29. No production code written. Read (read only) at `tf-base-39`:
  `game_shared/weapons/{tf_scope,awp,famas_g2,m3,tf_weapon_registry,tf_weapon_assets,tf_accuracy}.{h,cpp}`,
  `game_shared/weapon_context.h`, `client/hud_sniper_scope.{h,cpp}`, `client/hud_crosshair.cpp:125-160`,
  `client/weapon_predicting_context.cpp:224-282, 395-482`, `client/events/{awp_zoom_event,game_event_manager}.cpp`,
  `client/render/gl_studio_draw.cpp:2656`, `server/client.cpp:1760-1800`, `server/player.cpp:2355-2380`,
  `client/{scope,tf_trigger,tf_weapons,hud_panels}_selftest.cpp`.

## 1. Goal

Move everything the AWP does while zoomed into one shared, data-driven scoped-weapon layer (a `tf_scope` row per weapon with
its own reticle and zoom sound, a `CScopedWeaponContext` base class, a per-weapon reticle cache in the overlay, and a
virtual per-weapon network hook instead of id chains), and give every weapon a class so "only sniper rifles hide the
crosshair" is a checked rule; the AWP must behave exactly as before.

## 2. Findings

1. **The scope code assumes the only scoped weapon is the AWP.** Three places cast any scoped weapon to the AWP:
   `server/client.cpp:1791` and `client/weapon_predicting_context.cpp:250, 279` do
   `if (tf_scope::GetScope(id)) ctx->As<CAWPWeaponContext>()…`. `As<T>()` calls `std::terminate()` when the id differs, so
   a second `tf_scope` row would crash both DLLs on the first networked frame.
2. **The reticle is hard-coded** (`hud_sniper_scope.cpp:41`, `kReticleSprite` = the AWP's `scope_awp.spr`), and the
   overlay bakes one reticle texture set (`hCross[kBlurLevels]`), rebuilt only when the blur tap changes.
3. **The zoom click is AWP-only:** `events/awpzoom.sc` → `CAWPZoomEvent` plays `TF_WEAPON_SOUND( AWP_CODE, "zoom" )`.
4. **The zoom logic lives in `CAWPWeaponContext`:** toggle (`SecondaryAttack`), drop on holster/reload, drop-and-resume
   after a scoped shot (`ItemPostFrameBegin` + `awp::DecideZoomResume`), `IsZoomed`, `ReloadPending`, `ScopeLog`.
5. **Accuracy tier by zoom** (`tf_scope::AccuracyMode`: scoped row → zoomed Primary, else Secondary) is right for snipers
   (AWP, AR-10: CS adds a penalty unscoped) but wrong for the AUG, whose CS spread ignores the zoom and whose tier follows
   the firing mode (P12o-B `ModeForTrigger`). It must become a row property.
6. **Crosshair rule today:** `CHudCrosshair::UpdateStock` hides the hip crosshair when the weapon's scope row says
   `hideHipCrosshair`; both crosshairs are hidden while the overlay is active (`VisState::scopeActive`). There is no notion
   of a weapon class, so "only sniper rifles" cannot be checked.
7. **Per-weapon `weapon_data_t` extras use id chains** in two places (server `GetWeaponData`, client
   `Read/WriteWeaponSpecificData`): AWP `iuser3`/`fuser2`/`fuser3`, M3 `iuser3`, FAMAS `iuser3`. Each new weapon would
   add two more branches; a virtual hook removes them (the project's "data/strategy, not `if` chains" rule).
8. `TF_ScopeHidesViewModel` (renderer) and `TF_ScopeOverlayActive` (crosshair) already read the row generically.

## 3. Database / API / environment

- **Database changes:** none. Save/restore: unchanged (the resume flag is not saved today and stays unsaved).
- **API changes:** none (no HTTP API). Game protocol: event `events/awpzoom.sc` is **replaced** by `events/scopezoom.sc`
  (`iparam1` = weapon id); `weapon_data_t` fields and `delta.lst` unchanged (the AWP keeps `iuser3`/`fuser2`/`fuser3`).
- **Environment variables / cvars:** none.

## 4. Design

### 4.1 `tf_scope` rows (`game_shared/weapons/tf_scope.{h,cpp}`, changed)

```cpp
struct ScopeDef
{
	int weaponId; int zoomFov; bool hideHipCrosshair; bool hideViewModelZoomed; bool resumeAfterShot; float blurTapPx;	// P11o, unchanged
	// P12q, appended (the AWP initializer and the existing self-test stay valid)
	bool zoomSelectsTier;		// AccuracyMode: zoomed -> Primary, else Secondary (snipers); false = the weapon chooses its tier (AUG: by firing mode)
	const char *reticleSprite;	// "sprites/weapons/<code>/scope_<code>.spr" (TF_WEAPON_SPRITE + ".spr"), decoded by the overlay
	const char *zoomSound;		// TF_WEAPON_SOUND( code, "zoom" ), played by events/scopezoom.sc
};
// P12i A12 rule, moved here from awp.h (unchanged logic); awp.h keeps `using tf_scope::ZoomResume; using tf_scope::DecideZoomResume;`
enum class ZoomResume { Wait, Resume, Drop };
constexpr ZoomResume DecideZoomResume( bool pending, bool cycleOver, bool inReload, bool reloadPending );
int Count( void );				// rows (self-test)
const ScopeDef &At( int index );
bool IsValidRow( const ScopeDef &s );		// 0 < zoomFov < 90, blurTapPx > 0, hideViewModelZoomed, reticleSprite and zoomSound non-empty
```

- AWP row: `{ WEAPON_AWP, 40, true, true, true, 1.5f, true, "sprites/" TF_WEAPON_SPRITE( AWP_CODE, "scope" ) ".spr",
  TF_WEAPON_SOUND( AWP_CODE, "zoom" ) }` (identical behaviour).
- `AccuracyMode( id, secondaryHeld, zoomed )`: `scope && scope->zoomSelectsTier` → the zoom rule; otherwise today's
  non-scoped rule. AWP unchanged.
- **The shared "AWP behaviour when zoomed" (requirement, fixed for every row):** CS-layout overlay, the row's reticle, the
  overlay-only movement blur (`blurTapPx`, `kSteadySpeed` 10 u/s, `kBlurFadeTime`), view model hidden, stock and dynamic
  crosshairs hidden, the zoom click, one zoom level (`ToggleFov`), zoom dropped by a reload start, holster, death,
  `kToggleDelay` 0.3 s between toggles. **Per weapon (row or weapon code):** `zoomFov`, `resumeAfterShot`, `zoomSelectsTier`,
  the move-speed penalty, the shot cycle while zoomed. `IsValidRow` enforces `hideViewModelZoomed == true` for every row.

### 4.2 Weapon classes (`game_shared/weapons/tf_weapon_registry.{h,cpp}`, changed)

```cpp
enum class WeaponClass : uint8_t { Pistol = 0, Shotgun, Rifle, MarksmanRifle, SniperRifle };
struct WeaponEntry { /* P11j/P12i fields unchanged */ WeaponClass weaponClass; };	// P12q, appended
constexpr bool HidesHipCrosshair( WeaponClass c ) { return c == WeaponClass::SniperRifle; }	// "only sniper rifles have no dynamic crosshair"
const char *WeaponClassName( WeaponClass c );	// "pistol","shotgun","rifle","marksman-rifle","sniper-rifle"; "" out of range
```

Rows: USP and Colt `Pistol`, M3 `Shotgun`, FAMAS `Rifle`, AWP `SniperRifle` (P12r: AUG `MarksmanRifle`, P12s: AR-10
`SniperRifle`). The crosshair keeps reading `ScopeDef::hideHipCrosshair` at run time (no AWP change); the self-test
(§7.1) proves for every registry row that `hidden-unscoped == HidesHipCrosshair( class )` and that every `SniperRifle` has a
scope row. A developer note in `TACTICAL_FORCE.md` states the rule.

### 4.3 `CScopedWeaponContext` (new: `game_shared/weapons/tf_scoped_weapon.{h,cpp}`)

```cpp
class CScopedWeaponContext : public CBaseWeaponContext
{
public:
	CScopedWeaponContext( std::unique_ptr<IWeaponLayer> &&layer, bool canChamberRound, bool ejectsShells, tf_trigger::ModeDef modes );
	const tf_scope::ScopeDef *Scope() const;	// GetScope( m_iId ); a scoped weapon without a row logs once and behaves unscoped
	bool IsZoomed() const;				// tf_scope::IsZoomedFov( player FOV )
	void Holster() override;			// zoom 0 (logged when zoomed), resume 0, then CBaseWeaponContext::Holster()
	void SecondaryAttack() override;		// ToggleFov( row.zoomFov ), resume 0, scopezoom event (iparam1 = m_iId, bparam1 = zoomed), next secondary +kToggleDelay
	void ItemPostFrameBegin() override;		// tf_scope::DecideZoomResume( resume, CanAttack( next primary ), m_fInReload, ReloadPending() )
	void WriteNetExtra( WeaponNetExtra &out ) const override;	// iuser3 = m_fResumeZoom
	void ReadNetExtra( const WeaponNetExtra &in ) override;
	int m_fResumeZoom;				// moved from CAWPWeaponContext (same meaning, same iuser3)
protected:
	void ScopedDeploy();				// after DefaultDeploy: resume 0 (the FOV was reset by Holster)
	bool ScopedShot();				// after ConsumeShotSpread, before the bullet: zoomed && row.resumeAfterShot -> FOV 0, resume 1; returns "was zoomed"
	void ScopedReload();				// once a reload is certain to start: FOV 0 (logged), resume 0
	bool ReloadPending();				// moved from the AWP (P12i A12)
	static void ScopeLog( bool runs, const char *what, float fov );	// the existing TFSCOPE line, moved from awp.cpp
	uint16_t m_usScopeZoom;				// events/scopezoom.sc
};
```

`CAWPWeaponContext` derives from it: keeps `PrimaryAttack` (calls `ScopedShot`), `Deploy` (`ScopedDeploy`), `Reload`
(`ScopedReload`), `ItemPostFrameBegin` (= `UpdateKick()` then the base), `Holster` (kick reset, then the base),
`WriteNetExtra`/`ReadNetExtra` (base, then `fuser2`/`fuser3` = kick), `GetSpeedPenalty`. `m_usZoomAWP` and the AWP's
`SecondaryAttack` are removed (the base does it). All log lines keep their text.

### 4.4 Per-weapon network hook (`game_shared/weapon_context.h`, changed)

```cpp
struct WeaponNetExtra { int iuser3 = 0; float fuser2 = 0.0f; float fuser3 = 0.0f; };	// the weapon-owned part of weapon_data_t
virtual void WriteNetExtra( WeaponNetExtra &out ) const {}	// CBaseWeaponContext, default: nothing
virtual void ReadNetExtra( const WeaponNetExtra &in ) {}
```

- Server `GetWeaponData`: `WeaponNetExtra x; ctx->WriteNetExtra( x ); data->iuser3 = x.iuser3; data->fuser2 = x.fuser2;
  data->fuser3 = x.fuser3;` replaces the three-branch chain. Client `Write/ReadWeaponSpecificData` likewise.
- Overrides with today's values: AWP (§4.3), M3 `iuser3 = m_fReloadInterrupt`, FAMAS `iuser3 = m_iKickDirection`.
  Values, encodings and biases are identical (the AWP kick is already whole 1/128 degrees; no bias added).

### 4.5 Zoom click (`client/events/scope_zoom_event.{h,cpp}` new; `awp_zoom_event.*` removed)

`CScopeZoomEvent::Execute()`: `row = tf_scope::GetScope( iparam1 )`; no row → log `TFSOUND scopezoom unknown id=<n>` and
return; else `EV_PlaySound( entindex, origin, CHAN_ITEM, row->zoomSound, 0.2f, 2.4f, 0, PITCH_NORM )` (the P11o values,
[RGD] `wpn_awp.cpp` / `wpn_sg550.cpp:92`) and log `TFSOUND <path> ent=<n>`. Registered in `game_event_manager.cpp` as
`scopezoom`; the `awpzoom` hook is removed. `content/tactical-force/events/scopezoom.sc` added, `awpzoom.sc` deleted (hl).
Each weapon server class precaches `Scope()->zoomSound`.

### 4.6 Overlay (`client/hud_sniper_scope.cpp`, changed)

- The circle mask stays one shared texture set (baked per tap as today).
- Reticles: a small cache `ReticleSet { int weaponId; float tap; TextureHandle h[kBlurLevels]; }` with
  `kMaxReticles = 4` slots, keyed by weapon id; a slot is baked lazily (first zoom with that weapon) from
  `row->reticleSprite`, rebaked when the tap changes, all freed in `VidInit`. A full cache evicts the least recently used
  slot. A missing or undecodable sprite keeps today's behaviour (no reticle, one `TFSCOPE reticle sprite <path> is
  missing` line per path).
- The `TFSCOPE baked` log line gains `w=<code>`. Nothing else in the overlay, blur or `hud_draw` handling changes.
- Pure helper for the cache choice (testable): `int scope_math::PickReticleSlot( const int *ids, const unsigned *lastUse,
  int n, int weaponId )` → the slot holding `weaponId`, else an empty slot (`id 0`), else the smallest `lastUse`.

### 4.7 Other call sites

`server/client.cpp:1791` and `client/weapon_predicting_context.cpp:250, 279` use §4.4. `hud_crosshair.cpp`,
`gl_studio_draw.cpp`, `player.cpp:2374` are unchanged (they already read the row generically). `hud_spread_debug.cpp:67`
keeps using `AccuracyMode` (now row-driven).

## 5. Contract summary

| Unit | Contract |
|---|---|
| `tf_scope` | `ScopeDef` + `zoomSelectsTier`, `reticleSprite`, `zoomSound`; `ZoomResume`, `DecideZoomResume` (moved), `Count`, `At`, `IsValidRow`; `AccuracyMode` row-driven |
| `tf_weapon_registry` | `WeaponClass`, `WeaponEntry::weaponClass`, `HidesHipCrosshair`, `WeaponClassName` |
| `CBaseWeaponContext` | `WeaponNetExtra`, virtual `WriteNetExtra` / `ReadNetExtra` |
| `CScopedWeaponContext` | as §4.3 |
| Client | `CScopeZoomEvent`; reticle cache; `scope_math::PickReticleSlot` |
| Content | `events/scopezoom.sc` (new), `events/awpzoom.sc` (removed) |
| Invariants | every `tf_scope` row is valid; a weapon hides its crosshair unscoped exactly when it is a sniper rifle; a scoped weapon's zoom never survives a holster, a reload start or death; the AWP's observable behaviour is unchanged |

## 6. Files to create / change

Fork, branch `tf/p12q-scoped-weapon-framework` from `tf-base-40`, tag **`tf-base-41`**:

| Path | Change |
|---|---|
| `game_shared/weapons/tf_scope.{h,cpp}` | §4.1 |
| `game_shared/weapons/tf_scoped_weapon.{h,cpp}` | new (§4.3) — `game_shared/weapons/` is compiled into both DLLs; the developer checks both `CMakeLists.txt` glob it (add explicitly if not) |
| `game_shared/weapons/awp.{h,cpp}` | derive from `CScopedWeaponContext`; aliases for `ZoomResume`/`DecideZoomResume` |
| `game_shared/weapons/m3.{h,cpp}`, `famas_g2.{h,cpp}` | `WriteNetExtra`/`ReadNetExtra` overrides |
| `game_shared/weapon_context.h` | §4.4 |
| `game_shared/weapons/tf_weapon_registry.{h,cpp}` | §4.2 |
| `server/client.cpp`, `client/weapon_predicting_context.cpp` | §4.4 call sites |
| `server/weapons/weapon_awp.cpp` | precache `Scope()->zoomSound` (same path) |
| `client/hud_sniper_scope.cpp`, `client/scope_math.{h,cpp}` | §4.6 |
| `client/events/scope_zoom_event.{h,cpp}` (new), `awp_zoom_event.{h,cpp}` (deleted), `game_event_manager.{h,cpp}` | §4.5 |
| `client/scope_selftest.cpp`, `client/tf_weapons_selftest.cpp` | new cases (§7.1) |
| `TACTICAL_FORCE.md` | "Scoped weapons" section: the shared behaviour, the row fields, the class rule |

`hl`, `features/p12q-scoped-weapon-framework`: gitlink → `tf-base-41`; `content/tactical-force/events/scopezoom.sc` (new,
same content style as `awp.sc`), `content/tactical-force/events/awpzoom.sc` (deleted); this folder's evidence.

## 7. Tests to define

### 7.1 New self-test cases (`TF_DEV_TESTS`)

**`client/scope_selftest.cpp`:**

| Function | Cases |
|---|---|
| `TestScopeRows` | `Count() >= 1`; every `At( i )` `IsValidRow`; ids unique; `GetScope( At( i ).weaponId ) == &At( i )`; AWP row new fields: `zoomSelectsTier` true, reticle `"sprites/weapons/awp/scope_awp.spr"`, sound `"weapons/awp/zoom_awp.wav"`; `IsValidRow` false for FOV 0, 90, tap 0, `hideViewModelZoomed` false, null reticle, null sound |
| `TestDecideZoomResumeMoved` | the 16-combination truth table of `tf_scope::DecideZoomResume` equals `awp::DecideZoomResume` (alias) |
| `TestAccuracyModeRowDriven` | a dev row with `zoomSelectsTier` false behaves as an unscoped weapon (via `DevSetScopeOverride`, see below); the AWP unchanged |
| `TestReticleSlot` | `PickReticleSlot`: hit returns its slot; empty slot preferred; full cache evicts the smallest `lastUse`; n = 0 → −1 |
| `TestScopedContext` (live) | an AWP context: `WriteNetExtra` → `ReadNetExtra` round trip of resume 1 and kick (pitch −8, yaw 1.5 quantised) on a second context; `Holster` with FOV 40 → FOV 0 and resume 0; `SecondaryAttack` toggles 0 → 40 → 0 and sets next secondary +0.3 |

To test a non-AWP row without a second weapon, `tf_scope` gains `#ifdef TF_DEV_TESTS void DevSetScopeOverride( int
weaponId, const ScopeDef *row )` (the `tf_accuracy::DevSetProfileOverride` precedent), cleared at the end of the test.

**`client/tf_weapons_selftest.cpp`:**

| Function | Cases |
|---|---|
| `TestWeaponClasses` | every registry row: `WeaponClassName( class )` non-empty; `( GetScope( id ) && GetScope( id )->hideHipCrosshair ) == HidesHipCrosshair( class )`; every `SniperRifle` has a scope row; USP/Colt Pistol, M3 Shotgun, FAMAS Rifle, AWP SniperRifle; `WeaponClassName( (WeaponClass)99 ) == ""` |
| `TestNetExtraRoundTrip` | M3 `m_fReloadInterrupt` 1 and FAMAS `m_iKickDirection` 1 survive `WriteNetExtra` → `ReadNetExtra`; a USP writes zeros |

### 7.2 Existing tests that must change

**None.** Checked: `scope_selftest.cpp:41-45` (AWP row fields, unchanged values; appended fields are not compared),
`tf_trigger_selftest.cpp:214` (`CAWPWeaponContext` constructor signature unchanged) and `:540-549` (`awp::DecideZoomResume`
and `awp::ZoomResume` keep compiling through the aliases), `tf_weapons_selftest.cpp:548` (`TF_WEAPON_SOUND( "awp", "zoom" )`
unchanged), `hud_panels_selftest.cpp:710-722` (hudName rows unchanged). If the developer finds any other needed change,
the work stops and goes back to the human.

### 7.3 Smoke evidence (AWP only; the AUG and AR-10 arrive in P12r/P12s)

| ID | Run | Pass condition |
|---|---|---|
| E1 | clean x64 release and dev builds; every suite | 0 failed |
| E2 | SP `fy_dust_c11`, AWP: zoom, shoot (resume), move (blur), reload, switch weapon, die | the same `TFSCOPE`, `TFSOUND weapons/awp/zoom_awp.wav`, `TFKICK`, `TFSPEED` sequence as P11o/P12g evidence; screenshot of the scoped view equals P11o's E7 look (reticle, blur, no view model, no crosshair) |
| E3 | listen server, client B `cl_lw 1` and `cl_lw 0` with the AWP: zoom, shot, resume | zero `TFANIMSYNC`; resume/zoom lines agree `side=client`/`side=server`; host hears B's zoom click |
| E4 | M3 shell-reload interrupt and FAMAS full-auto kick on client B (`cl_lw 1`) | identical `TFRELOADQ`/`TFKICK` client/server pairs (the network hook carries the same values) |
| E5 | release `scripts\smoke-map.bat fy_dust_c11 60` | no `Host_Error` |

## 8. Done when

Clean x64 builds; all self-tests pass with no existing test changed; E1-E5 logged; no `Host_Error`; fork PR merged and
tagged `tf-base-41`; `hl` PR (gitlink, event files) merged; nothing third-party committed. Conventions: the fork's style,
pure `tf_*` data/rules in `game_shared/weapons/`, virtual strategy instead of id chains, `TF<TAG>` logs.

## 9. Risks

- **R-Q1 — AWP regression:** a pure refactor of a merged weapon. Mitigation: the AWP log sequence of E2/E3 is compared
  line by line with the P11o/P12g/P12i evidence.
- **R-Q2 — Reticle memory:** up to 4 × 6 RGBA reticles (556² ≈ 1.2 MB each) ≈ 30 MB of textures worst case; one bake
  (≈ tens of ms) on the first zoom of each weapon. Acceptable on the x64 target; logged by `TFSCOPE baked`.
- **R-Q3 — Event rename:** an old client with `awpzoom` and a new server would miss the click; server and client ship
  together (same install).

## 10. Open questions (all resolved by the human 2026-11-29 at the recommended defaults)

- **OQ-Q1 — What "behaves like the AWP when zoomed" includes:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended the shared list of §4.1 (look, reticle, blur,
  view model hidden, crosshairs hidden, click, one level, zoom dropped on reload/holster/death). Per weapon (not forced):
  drop-and-resume after a shot, the zoomed move-speed penalty, and whether the zoom changes the accuracy tier. P12r/P12s
  state their values; the human may instead force any of them on every scoped weapon.
- **OQ-Q2 — Reticle colour:** **RESOLVED (human, 2026-11-29): the recommended default.** the AUG reticle has red/blue pixels; the overlay draws every reticle black from its alpha
  (as the AWP). Recommended: keep black (identical look). Alternative: draw the sprite's own colours.
- **OQ-Q3 — Weapon class of the AUG:** **RESOLVED (human, 2026-11-29): the recommended default.** "marksman rifle" (the human's word) is a class of its own that behaves like
  "rifle" for the crosshair. Recommended: keep the five classes. Alternative: AUG = Rifle.
