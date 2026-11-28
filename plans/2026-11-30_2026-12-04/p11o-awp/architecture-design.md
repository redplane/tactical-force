# P11o — AWP sniper rifle, one-level scope with a CS overlay and a movement blur: architecture design

- **Task:** P11o (`plans/2026-11-30_2026-12-04/p11o-awp/`). **There is no `description.txt` yet.** The architect does
  not write it. The product-owner (or the human) creates it from the draft in §12.
- **Feature ID:** proposed F11.15 (P11n uses F11.14).
- **Depends on:** P11n (the test map `fy_dust_c11`, `hl` only), and as merged: P10a/P10b (accuracy model, crosshair),
  P11c/P11d/P11f/P11h (weapon pattern, ammo table, slot rule, chamber and shell flags), P11i/P11m (latest weapon
  precedent), P11j (`give <code>`) and **P11p** (base speed 250, the per-weapon `GetSpeedPenalty()` hook and the walking floor; a separate
  task confirmed by the human on 2026-11-29, `../p11p-cs-move-speed/`). Fork branch `tf/p11o-awp` from **`tf-base-22`** (P11p), tagged
  **`tf-base-23`**; then the `hl` PR `features/p11o-awp` bumps the gitlink. **Blocks:** nothing.
- **Status:** **final, ready** (revision 5, 2026-11-29). Every open question is resolved (§13): OQ-W1..W4, W6, W7,
  W9..W14 at their defaults (including the four self-test changes of §10.1); OQ-W5, W8, W15 and W17 changed by the human;
  OQ-W16 and W18 at their defaults. The hidden view model while zoomed is an explicit human requirement (§4.7, E19).
  Revision 5 applies the human's speed model (2026-11-29): the AWP declares a speed penalty (40, zoomed 100) on
  P11p's base speed 250 instead of an absolute speed (§4.3.4). Implement after P11n and P11p.
- **Requirement (the human, relayed by the coordinator, 2026-11-29):**
  - new weapon `weapon_awp`; assets from `C:\Users\Techbank Software\Downloads\cso2_awp_on_unkn0wn_animation`
    (untrusted: inspected, nothing executed);
  - secondary attack = scope/zoom like CS's AWP, **one zoom level only** (toggle in/out);
  - the scope overlay looks like CS's sniper scope (black surround, crosshair lines);
  - **difference from CS:** while the player is moving (not standing still and not crouching) the scope view is a bit
    blurred; standing still or crouched = sharp;
  - primary weapon, **HUD slot 1** (key `1`);
  - **while zoomed the `v_` model is hidden** (explicit human requirement, 2026-11-29; §4.7, test E19);
  - CS movement speeds: AWP 210 / 150 zoomed, on a CS base speed for every weapon (2026-11-29, OQ-W5/W15, P11p);
  - the scope is always drawn, not affected by `hud_draw` (2026-11-29, OQ-W17);
  - the CLAUDE.md weapon-asset layout; third-party assets only via `scripts\import-dev-assets.bat`.
- **Author:** architect agent, 2026-11-29. No production code was written. Sources: `game/primext` at `tf-base-21`;
  the download and the CS install, read only, with a header reader run from the session scratch folder; [RGD]
  `wpn_awp.cpp`, `weapons.h`, `weapontype.h` and [CSC] `cl_dll/hud/sniperscope.cpp`, `cl_dll/events/event_awp.cpp`,
  `cl_dll/ammo.cpp` at the pins in `../architecture.md`.

## 1. Goal

Add `weapon_awp`: a bolt-action sniper rifle in the Primary slot with CS 1.6 AWP handling, a new `.338 Lapua Magnum`
ammo type, a single-level scope drawn as a CS-style overlay, a mandatory gaussian blur of the scoped view while the
player moves (no player setting can disable it), and CS's move-speed penalty (210, 150 zoomed) through a new per-weapon
max-speed rule. All of it is game code in the fork (PrimeXT's client renderer included); the engine is not touched.

## 2. Asset findings (inspected read-only on 2026-11-29)

### 2.1 The download

| File | Size | SHA-256 |
|---|---|---|
| `models\v_awp.mdl` | 1 742 356 | `aaf25ce44c9d4af02c5cc0341a12f6312e15623397ba8869b0f32429c21ff6d2` |
| `models\p_awp.mdl` | 366 052 | `66a2080a38c1325a0acf70c0d8f7056672ec0ad50db48c6b012dc2f05a52d754` |
| `models\w_awp.mdl` | 366 076 | `ecd62ba9f2afc4731adb60883785a3ef6f7321272976c15ce630a540104eec63` |
| `sound\weapons\awp1.wav` | 130 362 | `2aad2f733c842847e1c723734e72d77e285178304000620507267897d9eae2f1` (differs from CS's `awp1.wav`) |
| `sound\weapons\awp\boltback.wav` | 11 076 | `2ad002146da67fca4b407c571caa27f11be938644f111d3dfd0a0887a516e16b` |
| `sound\weapons\awp\boltforward.wav` | 10 520 | `5a3b0d1a2a2acdfd152c75d7de6dc2b9d51cde54294e43be8720d90362d34280` |
| `sound\weapons\awp\draw.wav` | 42 590 | `c2ad179461ee39a23847c6f779c0c0efd1d9e3b1c180132729d5aa8bc86a7de6` |
| `sound\weapons\awp\magin.wav` | 25 984 | `0cafe63e3418f530a551ebaf703fdb712180bd8571776879c6df94de4a9deb06` |
| `sound\weapons\awp\magout.wav` | 25 104 | `cb7e27f0bc1e9d1e6163260d51f9370774ed431c0a22d8f2c9309730bfd226e1` |

- No licence, readme or credits file. The folder name says "CSO2 AWP on unkn0wn animation" (a Counter-Strike Online 2
  model). Personal use, dev install only (OQ-P5).
- Every WAV is PCM, mono, 22 050 Hz, 16-bit.

### 2.2 Models (studio v10)

| | `v_awp.mdl` | `p_awp.mdl` | `w_awp.mdl` |
|---|---|---|---|
| Bones / sequences | 57 / 6 | 13 / 1 (`idle`) | 13 / 1 (`idle`) |
| Textures | 7, embedded (`handfinal256.bmp`, `AWP_HD_1..5.bmp`, `v_common_scope.bmp`) | 1, embedded (`w_cso2_awp.bmp`) | 1, embedded |
| Sequence groups | 1 (`default`, no `01.mdl`) | 1 | 1 |
| Body parts | 3 (`hands`, `a1`, `a2`) | 1 | 1 |
| Attachments | **0:** bone `Body`, local (0.4, 60, −58); **1:** bone `Body`, local (0, 60, 10) | 0: bone `flash` | 0: bone `flash` |

`v_` sequences (the CS AWP order: idle, shoot ×3, reload, draw; matches [RGD] `weapons.h:815-820`):

| # | Name | Frames @ fps | Duration | Events |
|---|---|---|---|---|
| 0 | awm_idle | 3 @ 30 | 0.07 s | — |
| 1 | awm_fire1 | 68 @ 35 | 1.91 s | f0 5001 "51" (muzzle flash); f26 5004 `weapons/awp/boltback.wav`; f34 5004 `weapons/awp/boltforward.wav` |
| 2 | awm_fire2 | 68 @ 35 | 1.91 s | the same |
| 3 | awm_fire3 | 68 @ 35 | 1.91 s | the same |
| 4 | awm_reload | 143 @ 48 | 2.96 s | f17 `magout`, f54 `magin`, f99 `boltback`, f111 `boltforward` (all 5004 under `weapons/awp/`) |
| 5 | awm_draw | 32 @ 30 | 1.03 s | f0 5004 `weapons/awp/draw.wav` |

- **Attachments** (bone chain evaluated at frame 0 of `awm_fire1`, view-model space, x forward, y left, z up; the
  reader is approximate, so E6 confirms it in game):
  - attachment 0 at (95.3, 7.0, −5.6): the most forward point, on the barrel line → **the muzzle**. The model's own
    muzzle flash (5001) uses it;
  - attachment 1 at (27.3, 7.4, −5.6): 68 units behind the muzzle on the same line, at the receiver → **the ejection
    port**. Both agree with the CLAUDE.md rule (0 = muzzle, 1 = shell ejection).
  - the `p_` model has only attachment 0 (bone `flash`); the tracer (P11e) uses it for other players.
- **The fire sound is not in the model** (as in CS: [CSC] `event_awp.cpp` plays it), so renaming `awp1.wav` is safe.
- **Baked sounds** are already in the weapon's own folder `sound/weapons/awp/`, but with their own names
  (`boltback.wav`, ...), not `<role>_awp.wav`. They stay exactly where the model has them (conflict C1 in
  `../architecture.md`, as P11c/P11i did; renaming would need a binary patch of the model, which the human rejected in
  P11i). OQ-W12.
- Renaming the models is safe: textures are embedded, there is no `T.mdl` and no `01.mdl`, the internal header name is
  not used for loading, and PrimeXT keys materials by base file name (`v_awp`); the CS `v_awp.mdl` is not in the
  search path. Longest path `models/weapons/awp/v_awp.mdl` = 27 characters (< `MAX_QPATH` 64).

### 2.3 CS install assets used (dev only, hash-pinned)

| Use | CS source | SHA-256 |
|---|---|---|
| zoom click | `cstrike\sound\weapons\zoom.wav` | `15bc0611f8e78fb5cfa360cf1b821973cf025ea2d32db90171420804be3fd9ef` |
| dry fire | `cstrike\sound\weapons\dryfire_rifle.wav` | `c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6` |
| HUD select | `cstrike\sprites\640hud2.spr` (`0 135 170 45`, CS `weapon_awp.txt`) | `465187f66fa38d4fcc93a2026968af85baff09887255843126e428c02aca61d4` |
| HUD select (active) | `cstrike\sprites\640hud5.spr` | `80d03d13bedf261bbe20753e26540746dc4c59addd2cce1273bf14b0d15a321c` |
| `.338` ammo icon | `cstrike\sprites\640hud7.spr` (`24 96 24 24`) | `41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916` |
| big rifle shell | `cstrike\models\rshell_big.mdl` (1 embedded texture) | `280daa1089d1a2740cc7f250da7b0628bafd2710a14ae060956fd43406a99510` |
| ammo pick-up model | `valve\models\w_9mmarclip.mdl` (CS's own `valve` folder) | `85fb3214e606d12781f88847c116e59e9a3fe291ad33d744126cee97cbddf7d2` |
| its texture model | `valve\models\w_9mmarclipt.mdl` | `9781029e78629e80ebdde1b61a34813fcdf551a337d158bd583d5513aef44016` |

- CS has no dedicated `.338` box model (CS ammo uses generic boxes). The HL rifle magazine `w_9mmARclip` is the closest;
  `D:\Games\valve` no longer has it (P11l quarantine), so it is read from the CS install's `valve` folder.
- The CS scope textures `cstrike\sprites\scope_arc*.tga` exist (256×256, 32-bit) but are **not needed**: the overlay is
  generated in code (§4.7, OQ-W9).

## 3. Reference values (CS 1.6 AWP, [RGD] `wpn_awp.cpp`, `weapons.h:807-811`, `weapontype.h`)

The developer re-checks every value against the pinned files and cites `[RGD] file:line` in the code. If one differs,
[RGD] wins and this table is corrected in the PR.

| Quantity | CS value | TF value |
|---|---|---|
| Weapon ID | `WEAPON_AWP` 18 | **18** (TF reuses the CS ID, as the USP 16 and the Colt 26) |
| Damage / range modifier / distance | 115 / 0.99 / 8192 (`wpn_awp.cpp:173`) | the same (`tf_ballistics`) |
| Penetration | 3 | **not modelled** (TF bullets stop at the first surface, P11c); a recorded deviation |
| Spread, scoped | air 0.85; > 140 u/s 0.25; > 10 u/s 0.1; ducking 0.0; standing 0.001 (`wpn_awp.cpp:97-116`) | `Fixed` profile tiers `{ air 0.85, move 0.25, duck 0.0, stand 0.001 }`; TF blends stand/duck → move by `SpeedBlend` (1..250 u/s) instead of CS's steps (deviation, as for every P10a weapon). At 125 u/s: 0.125 |
| Spread, unscoped | the same **+ 0.08** (`wpn_awp.cpp:133-137`) | secondary tiers `{ 0.93, 0.33, 0.08, 0.081 }`, chosen when not zoomed (§4.3) — OQ-W3 |
| Accuracy state | none (no recovery term) | none (`Fixed`) |
| Cycle | 1.45 s (`AWPFire( ..., 1.45 )`), primary and secondary | the same |
| Recoil | `punchangle.x −= 2` (`wpn_awp.cpp:195`) | the same |
| Magazine / default give | 10 / 10 | the same — OQ-W10 |
| Reload | 2.5 s (`AWP_RELOAD_TIME`) | **2.9 s**: the reload animation is 2.96 s and the bolt closes at 2.31 s (as P11i used the animation length) — OQ-W10 |
| Deploy | next attack +1.45 s, next secondary +1.0 s | the same (the draw animation is 1.03 s) |
| Weight | 30 | the same |
| Zoom | 90 → 40 → 10 → 90, +0.3 s per toggle, `zoom.wav` CHAN_ITEM vol 0.2 attn 2.4 | **one level: 0 (default FOV) ↔ 40** (OQ-W1), +0.3 s, the same sound values |
| Fire while zoomed | FOV reset to default, `m_bResumeZoom`; re-zoom when the next attack is allowed | the same — OQ-W2 |
| Reload while zoomed | unzoom | the same |
| Move speed | 210, zoomed 150 ([RGD] `weapons.h:807-808`, `wpn_awp.cpp:232-239` `GetMaxSpeed`) | **the same, 210 / 150** (human, 2026-11-29, OQ-W5), as a **speed penalty** of 40 / 100 taken from P11p's base speed 250 (human speed model, 2026-11-29; §4.3.4). Never below P11p's walking floor 120 |
| Crosshair | none unless zoomed ([CSC] `ammo.cpp:1611-1615`; zoomed: the scope) | the same — OQ-W4 |
| Shell | `rshell_big`, ejected 0.55 s after the shot (`m_flEjectBrass`, `wpn_awp.cpp:161`) | the same delay, from the client fire event — OQ-W11 |
| Fire sound | `awp1.wav` ([CSC] `event_awp.cpp`, `PLAY_EVENT_SOUND`) | `awp.wav` with the same volume/attenuation/pitch as [CSC]'s macro (the developer cites its line) |
| Empty | `dryfire_rifle.wav` | imported as `dryfire_awp.wav` |
| Ammo `338Magnum` | max 30, box 10 | `.338 Lapua Magnum` (`338mag`): max **30**, box **10** |
| Slot / position | iSlot 0, iPosition 2 | **iSlot 0 (key 1)**, iPosition **1** (position 0 is the dev-only `weapon_tf_devprimary`) |

Derived damage (`DamageAtDistance`, truncation): 0 → 115, 250 → 114, 500 → 113, 1000 → 112, 2000 → 110, 4096 → 105,
8192 → 97. With TF's hitgroup multipliers (head ×4, stomach ×1.25, legs ×0.75), a chest or stomach hit kills a 100 HP
player; a leg hit (86 at 0 units) does not.

## 4. Module design

### 4.1 Identifiers

| Item | Value | Why |
|---|---|---|
| Weapon code | `awp` | lower case, 3 characters |
| Classname | `weapon_awp` | `weapon_` + code; the same as CS, not on the P11a filter list |
| Weapon ID | `WEAPON_AWP 18` | CS's ID; free, < `MAX_WEAPONS` 32 |
| Ammo code / ID / pick-up | `338mag` / **18** / `ammo_338mag` | next fixed TF ammo ID; `.338` is not a safe identifier (as `357mag`) |
| Display name | `.338 Lapua Magnum` | console and pick-up messages |
| Bullet type | `BULLET_PLAYER_338MAG` | appended after `BULLET_PLAYER_357MAG` |
| Player animation extension | `bow` | HL `player.mdl` has no `rifle` set; `bow` (the HL crossbow) is the two-handed long-gun set |

### 4.2 Scope data: `game_shared/weapons/tf_scope.{h,cpp}` (new, pure, both DLLs)

Future scoped weapons (a Scout, for example) add one row; no `if` chain on weapon IDs anywhere.

```cpp
namespace tf_scope
{
struct ScopeDef
{
	int weaponId;
	int zoomFov;			// the single zoom level, degrees (AWP 40, OQ-W1)
	bool hideHipCrosshair;		// no dynamic crosshair while not zoomed (CS 1.6 snipers, OQ-W4)
	bool hideViewModelZoomed;	// the v_ model is not drawn while zoomed (CS)
	bool resumeAfterShot;		// fire unzooms; re-zoom when the next shot is allowed (CS m_bResumeZoom, OQ-W2)
	float blurTapPx;		// moving blur: pixels per gaussian tap at 1080 lines (OQ-W7)
};

constexpr float kSteadySpeed = 10.0f;	// u/s; [RGD] wpn_awp.cpp:105 (the "> 10" moving tier). OQ-W6
constexpr float kBlurFadeTime = 0.15f;	// s, blur fades in and out over this time
constexpr float kToggleDelay = 0.3f;	// [RGD] wpn_awp.cpp:92

const ScopeDef *GetScope( int weaponId );		// nullptr = the weapon has no scope
bool IsZoomedFov( float fov );				// true when 0 < fov < 90 (0 = default FOV)
float ToggleFov( float currentFov, int zoomFov );	// zoomed -> 0; otherwise -> zoomFov (one level, no second step)
tf_accuracy::FireMode AccuracyMode( int weaponId, bool secondaryHeld, bool zoomed );
	// scoped weapon: zoomed -> Primary (scoped tiers), else Secondary (unscoped tiers);
	// any other weapon: secondaryHeld ? Secondary : Primary (today's rule, unchanged)
bool IsSteady( const tf_accuracy::Movement &mv );	// onGround && ( ducking || speed2D <= kSteadySpeed )
}
```

Row: `{ WEAPON_AWP, 40, true, true, true, 1.5f }`.

### 4.3 Weapon context: `game_shared/weapons/awp.{h,cpp}` (new)

```cpp
#define WEAPON_AWP		18	// [RGD] weapontype.h WEAPON_AWP
#define AWP_CODE		"awp"
#define AWP_MAX_CLIP		10	// [RGD] AWP_MAX_CLIP
#define AWP_DEFAULT_GIVE	10
#define AWP_AMMO		"338mag"
#define AWP_WEIGHT		30
#define AWP_CYCLE_TIME		1.45f	// [RGD] wpn_awp.cpp AWPFire( ..., 1.45 )
#define AWP_RELOAD_TIME		2.9f	// animation 2.96 s (CS 2.5 s), OQ-W10
#define AWP_DEPLOY_DELAY	1.45f
#define AWP_DEPLOY_SECONDARY	1.0f
#define AWP_PUNCH_X		-2.0f
#define AWP_DISTANCE		8192.0f
#define AWP_SHELL_DELAY		0.55f	// [RGD] m_flEjectBrass = time + 0.55, OQ-W11
#define AWP_SPEED_PENALTY	40.0f	// 250 - [RGD] weapons.h AWP_MAX_SPEED 210 (human 2026-11-29: base speed minus a weapon penalty)
#define AWP_SPEED_PENALTY_ZOOM	100.0f	// 250 - [RGD] weapons.h AWP_MAX_SPEED_ZOOM 150

namespace awp { float SpeedPenaltyFor( bool zoomed ); }	// pure: zoomed ? 100 : 40
#define AWP_CHAMBER		false	// TF: the AWP reloads to 10, never 10 + 1 (P11f flag; CS has no chamber) — OQ-W10
#define AWP_EJECTS_SHELLS	true	// P11h flag; the shell is delayed (§4.5)

enum awp_e { AWP_IDLE = 0, AWP_SHOOT1, AWP_SHOOT2, AWP_SHOOT3, AWP_RELOAD, AWP_DRAW };	// = the v_ model order

class CAWPWeaponContext : public CBaseWeaponContext
{
public:
	CAWPWeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// base( layer, AWP_CHAMBER, AWP_EJECTS_SHELLS )
	int  iItemSlot() override { return 1; }		// server item-list index = HUD slot + 1 (the HL rule the USP/Colt follow with 2); the dev primary uses 0, the lists are chains so neither clashes
	int  GetItemInfo( ItemInfo *p ) const override;	// iSlot 0, iPosition 1, "338mag", max from tf_ammo, clip 10, weight 30
	bool Deploy() override;				// DefaultDeploy( v, p, AWP_DRAW, "bow" ); primary +1.45, secondary +1.0; FOV untouched (it is 0)
	void Holster() override;			// SetPlayerFOV( 0 ), m_fResumeZoom = 0, then the base Holster
	void PrimaryAttack() override;			// §4.3.1
	void SecondaryAttack() override;		// SetPlayerFOV( ToggleFov(...) ); zoom event; next secondary +0.3
	void Reload() override;				// if zoomed: SetPlayerFOV( 0 ), m_fResumeZoom = 0; DefaultReload( 10, AWP_RELOAD, 2.9 )
	void WeaponIdle() override;			// as the USP; idle anim only with ammo in the clip
	void ItemPostFrameBegin() override;		// resume zoom: if m_fResumeZoom && next primary <= now -> SetPlayerFOV( 40 ), clear
	bool IsSemiAuto() const override { return true; }	// bolt action: one shot per press
	const char *EmptySound() const override;	// TF_WEAPON_SOUND( "awp", "dryfire" )
	bool IsZoomed() const;				// tf_scope::IsZoomedFov( layer FOV )
	float GetSpeedPenalty() const override;	// awp::SpeedPenaltyFor( IsZoomed() ): 100 zoomed, 40 otherwise -> 150 / 210 (§4.3.4)
	int m_fResumeZoom;				// networked in weapon_data_t.iuser3 (free; delta.lst has it at 10 bits)
	uint16_t m_usFireAWP, m_usZoomAWP;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CAWPWeaponContext> { static constexpr int32_t value = WEAPON_AWP; };
```

#### 4.3.1 `PrimaryAttack`

1. Empty clip → dry fire (empty sound, next primary +0.2) and return. **Dry fire does not unzoom** (CS unzooms even
   on an empty click, then re-zooms 0.2 s later; that flicker is dropped — a recorded deviation).
2. `mode = tf_scope::AccuracyMode( WEAPON_AWP, false, IsZoomed() )`, then `spread = ConsumeShotSpread( mode )` (P10a).
   The mode is taken **before** the unzoom, so a scoped shot uses the scoped tiers.
3. If zoomed and the scope's `resumeAfterShot`: `SetPlayerFOV( 0 )`, `m_fResumeZoom = 1`.
4. Fire one bullet (`FireBullets( 1, ..., AWP_DISTANCE, spread, BULLET_PLAYER_338MAG, seed )`), clip −1, punch −2,
   `NoteShotResult`, `PlaybackFireEvent` with `iparam1` = a seeded random of `AWP_SHOOT1..3` (both sides agree).
5. Next primary and secondary = +1.45 s; idle +2.0 s.

#### 4.3.2 Base-class hook (`game_shared/weapon_context.{h,cpp}`, changed)

`ItemPostFrame()` is not virtual. Add `virtual void ItemPostFrameBegin() {}` and call it as the first statement of
`ItemPostFrame()`. The default does nothing, so the USP, the Colt and the dev primary are unchanged.

#### 4.3.3 Networking and prediction

- `m_fResumeZoom` ↔ `weapon_data_t.iuser3`, written and read only for weapons that have a `tf_scope` row, in
  `client/weapon_predicting_context.cpp` (`Read/WriteWeaponSpecificData`) and `server/client.cpp` `GetWeaponData`
  (the comment at `weapon_predicting_context.cpp:201` names this pairing). `iuser3` is already in `delta.lst`.
- The FOV itself already flows through the existing paths: server `SetPlayerFOV` → `pev->fov`/`m_iFOV` →
  `SetFOV` message (`player.cpp:3960-3963`) → `CHud::MsgFunc_SetFOV` (sets `m_iFOV`, `m_zoomMode`, the zoom
  sensitivity); client prediction keeps `m_playerState.fov` (`client_weapon_layer_impl.cpp:144-152`). The rendered FOV
  and the overlay follow `gHUD.m_iFOV`, so in multiplayer the zoom appears one round trip after the click, as in CS 1.6
  (R3).

#### 4.3.4 Move speed (revision 5: a penalty on P11p's base speed; human 2026-11-29, OQ-W5, OQ-W15 and the speed model)

- **P11p** (`../p11p-cs-move-speed/architecture-design.md`) adds `virtual float CBaseWeaponContext::GetSpeedPenalty() const`
  (default 0), `tf_speed::EffectiveMaxSpeed` = clamp( 250 − penalty, 120, 250 ) and the per-frame application on the server (`CBasePlayer::PostThink`,
  `pfnSetClientMaxspeed`) and in client prediction (`m_playerState.maxSpeed`), using the existing `clientmaxspeed`
  clamp in `playermove.cpp:2588-2591`. The HK USP, the Colt and no weapon have no penalty (250).
- **This task only declares the AWP's penalty:** `CAWPWeaponContext::GetSpeedPenalty()` returns
  `awp::SpeedPenaltyFor( IsZoomed() )` = 100 zoomed (→ 150), 40 otherwise (→ 210). The AWP never sets an absolute speed
  (human, 2026-11-29); both results are above the walking floor 120, so the floor does not change them. Because the value is derived every frame from the (predicted) FOV, no extra state exists.

| Event | Speed from the next command |
|---|---|
| Deploy the AWP (also during the 1.03 s draw) | 210 |
| Zoom in (right click) / zoom resumed after the bolt cycle | 150 |
| Zoom out, a scoped shot (the zoom drops), a reload while zoomed | 210 |
| Switch to another weapon (the AWP's `Holster` runs, the active item changes) | that weapon's value: 250 for the USP and the Colt |
| Drop the AWP (G) with no other weapon | 250 (P11p base speed) |
| Die / observe | 0 = no clamp (dead players do not move; spectators use `sv_spectatormaxspeed`); after respawn 250 with the spawn USP |
| Dry fire while zoomed (keeps the zoom, OQ-W13) | stays 150 |

  At 150 an upright run is far above `kSteadySpeed` (10 u/s), so walking scoped still blurs (OQ-W6); the scoped
  spread at 150 u/s is 0.150 and the unscoped spread at 210 u/s is 0.290 (`SpeedBlend` with `kRunRef` 250, which now
  equals the base run speed).
- **Logs:** P11p's `TFSPEED max=<v> penalty=<p> weapon=<id>` line; this task adds `zoomed=<0|1>` to it for scoped weapons.
- **Existing self-tests:** no change (neither here nor in P11p, §10.1).

### 4.4 Data rows (`game_shared/weapons/`)

- `tf_ammo.cpp`: `{ 18, "338mag", ".338 Lapua Magnum", 30, "ammo_338mag", 10, TF_AMMO_MODEL( "338mag" ),
  "items/9mmclip1.wav", TF_AMMO_SPRITE( "338mag" ), "338Magnum" }`.
- `tf_ballistics.cpp`: `{ BULLET_PLAYER_338MAG, 115, 0.99f, 8192.0f, "AWP .338" }`.
- `tf_accuracy.cpp`: `kAWP` = `{ ProfileKind::Fixed, { 0.85f, 0.25f, 0.0f, 0.001f }, { 0.93f, 0.33f, 0.08f, 0.081f },
  0,0,0,0, 0,0,0,0,0, 0, "AWP" }` and the registry row `{ WEAPON_AWP, &kAWP }`. No new profile kind: the scoped/unscoped
  choice is the existing `FireMode` (Primary/Secondary) picked by `tf_scope::AccuracyMode`.
- `tf_weapon_registry.cpp`: `{ AWP_CODE, "weapon_awp", WEAPON_AWP }` (so `give awp` works, P11j).
- `tf_weapon_assets.h`: new macro `TF_AMMO_SHELL( ammo )` → `"models/ammo/" ammo "/shell_" ammo ".mdl"` (a shell belongs
  to its ammo type, like the pick-up model).
- `item_info.h`: `BULLET_PLAYER_338MAG` appended.
- `tf_loadout`: **unchanged** (spawn loadout stays the HK USP; the Primary slot rule — one item — already applies).

### 4.5 Server entities and client events

- `server/weapons/weapon_awp.{h,cpp}` (new): `CAWP : CBasePlayerWeapon`, the `CColtPython` pattern,
  `LINK_ENTITY_TO_CLASS( weapon_awp, CAWP )`. `Precache`: the three models; `TF_WEAPON_FIRE_SOUND( "awp" )`,
  `TF_WEAPON_SOUND( "awp", "zoom" )`, `TF_WEAPON_SOUND( "awp", "dryfire" )`; the five baked sounds
  `weapons/awp/{boltback,boltforward,draw,magin,magout}.wav`; `TF_AMMO_SHELL( "338mag" )`; the events `events/awp.sc`
  and `events/awpzoom.sc`.
- `server/entities/ammo_338mag.{h,cpp}` (new): `CAmmo338Mag`, a copy of `ammo_357mag` driven by the `338mag` row.
- `server/weapons.cpp` `W_Precache`: `UTIL_PrecacheOtherWeapon( "weapon_awp" )`, `UTIL_PrecacheOther( "ammo_338mag" )`.
- `client/weapon_predicting_context.cpp`: a `WEAPON_AWP` case.
- `client/events/awp_fire_event.{h,cpp}` (new, `events/awp.sc`):
  - local: `EV_WeaponAnimation( iparam1, 2 )`;
  - `FireBullet( ..., tracerFreq 1 )` (P11e: the tracer starts at attachment 0, the muzzle);
  - sound `TF_WEAPON_FIRE_SOUND( "awp" )` on `CHAN_WEAPON` with [CSC]'s values;
  - **shell:** if `ShouldEjectShell()` (P11h flag in `bparam2`), queue a delayed shell for this entity (below). With
    the flag false nothing is queued.
- `client/events/awp_zoom_event.{h,cpp}` (new, `events/awpzoom.sc`): plays `TF_WEAPON_SOUND( "awp", "zoom" )` on
  `CHAN_ITEM`, volume 0.2, attenuation 2.4. Sent by `SecondaryAttack` through `PlaybackWeaponEvent` with the same
  flags as the fire event (predicted for the shooter, sent to the others). It is not a fire event, so it does not use
  `PlaybackFireEvent` and does not carry the shell flag.
- **Delayed shells** — `client/tf_delayed_shells.{h,cpp}` (new):
  ```cpp
  namespace tf_delayed_shells
  {
  constexpr int kCapacity = 16;	// oldest entry dropped when full
  struct Pending { int entindex; double due; const char *model; int soundType; };
  void Queue( int entindex, double now, float delay, const char *model, int soundType );
  int  TakeDue( double now, Pending *out, int maxOut );	// pure part, self-tested: due entries in order, removed from the queue
  void Clear();						// on map change / VidInit
  void Process( double now );				// per client frame: for each due entry spawn the shell (TE_BOUNCE_SHELL)
  }
  ```
  `Process` computes the shell origin and velocity **at the due time** from the entity's current eye position and
  angles, with the same true-right offsets as the USP/Colt events (P11g), so a running shooter does not leave the shell
  behind. It skips an entity that no longer exists or is dead. It is called from the client's existing per-frame
  entity hook (the developer names it; `HUD_CreateEntities` or the frame where tempents are updated).

### 4.6 The movement blur — mandatory, independent of every player setting (revision 2; human 2026-11-29, OQ-W8)

**The human's answer:** the blur is required and must not be possible to turn off; it must work with
`gl_posteffects 0` or any other player setting; fork code only. **It is possible without an engine change**, because
the blur runs entirely in PrimeXT's client renderer, which is fork code. Findings:

- **Why revision 1 could be switched off:** `RenderBlur()` (`client/render/gl_postprocess.cpp:656-676`) calls
  `CBasePostEffects::Begin()`, and `Begin()` returns false when `gl_posteffects` is 0 (`gl_postprocess.cpp:440-452`;
  the cvar is registered `FCVAR_ARCHIVE` at line 463). That is the only player-setting gate on this path.
- **What does not depend on the cvar:** the blur shaders are compiled unconditionally (`InitPostEffects` →
  `InitializeShaders`, lines 36-42 and 461-471); the screen-copy texture `tr.screen_color` and its framebuffer are
  created unconditionally (`InitializeTextures` → `InitScreencopyFramebuffer`, line 81); `RequestScreenColor()` handles
  both `gl_hdr` 0 and 1 (lines 113-127); `V_RenderPostEffect()` only needs a valid program (line 540). `r_postfx_enable`
  only affects the colour-grading pass, and `gl_dof`, `gl_sunshafts`, `r_bloom` are separate passes.

**Design:**
- `gl_postprocess.cpp` gets its own scope pass that **does not call `Begin()` / `RenderBlur()`**:
  ```cpp
  // TF P11o: mandatory scope movement blur. Deliberately NOT gated by gl_posteffects (CBasePostEffects::Begin) or by any
  // other cvar: only the normal pass (no cubemap / subview pass) and a valid shader are required.
  void RenderScopeBlur( void );
  bool TF_ScopeBlurShaderReady( void );	// post.blurShader[0] > 0 && post.blurShader[1] > 0 && tr.screen_color is valid
  ```
  `RenderScopeBlur` returns unless `RP_NORMALPASS()` and `TF_GetScopeBlur( bx, by )`; then `GL_Setup2D()`, sets
  `post.blurFactor`, runs `RequestScreenColor()` + `V_RenderPostEffect( blurShader[0] )` and again for `blurShader[1]`,
  then `post.End()`. It is declared in `gl_local.h` and called in `gl_backend.cpp` right after `RenderNerveGasBlur()`,
  before the HDR bloom/tonemap, so it works in the HDR and the LDR pipeline. The post-effects run after the world and
  the view model and **before** the HUD (`gl_backend.cpp:481-498`), so the scope overlay stays sharp.
- **The blur's own condition never reads a display setting:** `TF_GetScopeBlur` depends only on the scope state
  (§4.7: alive, zoomed with a scoped weapon) and the movement sample. It does not read `hud_draw`, `crosshair`,
  `gl_posteffects`, `r_postfx_enable`, `gl_hdr`, `cl_lw` (both prediction paths give a sample) or any `tf_` cvar.
- **Fallback (only if the shader cannot run):** if `TF_ScopeBlurShaderReady()` is false (a missing or broken
  `glsl/postfx/gaussblur_*.glsl`), or the PrimeXT renderer did not initialise (`g_fRenderInitialized` false: hardware
  without the GL features, or the engine forced to another renderer such as `-ref soft`), the scope overlay draws a
  **frosted veil** over the scoped view instead: a translucent grey quad inside the scope circle, its alpha scaled by the
  same blur amount (`kVeilAlpha` 0.45 at full amount). It is not a real blur, but the penalty is still applied and it
  cannot be turned off. A `developer 1` warning `TFSCOPE blur fallback=veil reason=<shader|renderer>` is printed once per
  map. OQ-W16.
- **State machine (pure, `client/scope_math.{h,cpp}`):**
  ```cpp
  namespace scope_math
  {
  // amount in [0,1]: 0 = sharp, 1 = full blur. Not zoomed -> 0 at once. Otherwise moves towards target (1 when not steady,
  // 0 when steady) at 1 / fadeTime per second; dt <= 0 or non-finite leaves it unchanged.
  float StepBlurAmount( float amount, bool zoomed, bool steady, float dt, float fadeTime );
  // pixels per tap at this screen size = amount * tapPx1080 * screenH / 1080; output in shader units (the shader's
  // tap is 0.01953 of the screen), so the blur is round (the same in pixels on x and y) at any aspect ratio
  void BlurFactors( float amount, float tapPx1080, int screenW, int screenH, float &blurX, float &blurY );
  enum class BlurPath { None, Shader, Veil };
  // amount <= 0 -> None; shaderReady -> Shader; otherwise Veil (never None while amount > 0)
  BlurPath ChooseBlurPath( float amount, bool shaderReady );
  float VeilAlpha( float amount );	// clamp( amount, 0, 1 ) * kVeilAlpha
  }
  ```
- **Inputs:** `zoomed` = the scope state of §4.7 (not whether the overlay was drawn); `steady` =
  `tf_scope::IsSteady( sample.movement )` from `GetLocalAccuracySample` (predicted with `cl_lw 1`, the message fallback
  with `cl_lw 0`). If no valid sample exists, `steady` is true (no blur). Updated once per frame in
  `CHudSniperScope::Think()` (`CHud::Think` runs from `UpdateClientData` for every active element, whatever
  `hud_draw` says, before the frame is rendered), so the render reads this frame's value.
- **Strength:** `blurTapPx` 1.5 at 1080 lines: a gaussian of about 5 px sigma, visibly soft, the scene stays
  readable (OQ-W7, approved).
- **Dev tuning:** `TF_DEV_TESTS` builds only: client cvar `tf_dev_scope_blur` (default −1 = use the table value;
  otherwise px per tap clamped to **[0.25, 6]**, so even a dev build cannot reach 0). Release builds register no cvar.

### 4.7 The scope overlay: `client/hud_sniper_scope.{h,cpp}` (new HUD element)

- `class CHudSniperScope : public CHudBase` with `Init`, `VidInit`, `Think`, `Draw`; registered in `hud.cpp` with the
  other TF elements, drawn after the world and before the crosshair/ammo HUD.
- **Scope state ("active"):** the local player is alive, not observing, not in intermission; `gHUD.m_zoomMode` is set;
  and the HUD's current weapon has a `tf_scope` row. It is computed in `Think()` and never reads a display cvar.
  Exported for the renderer:
  ```cpp
  bool TF_ScopeOverlayActive( void );		// the scope state above
  bool TF_ScopeHidesViewModel( void );		// active && ScopeDef::hideViewModelZoomed
  bool TF_GetScopeBlur( float &blurX, float &blurY );	// false = no shader blur this frame (amount 0, or the Veil path)
  ```
- **Always drawn, not affected by `hud_draw`** (human, 2026-11-29, OQ-W17): `CHud::Redraw` draws the HUD elements only inside
  `if( m_pCvarDraw->value )` (`client/hud_redraw.cpp:87`). The scope overlay (and the fallback veil) is drawn from
  `CHud::Redraw` **before** that check, so hiding the HUD cannot give a clear, unmasked or unblurred scoped view. The rest
  of the HUD still obeys `hud_draw`.
- **Fallback veil (§4.6):** drawn with untextured engine TriAPI quads (`kRenderTransColor`), which work with any
  renderer; if the mask texture could not be created either, the circle mask is replaced by the square plus the bars.
- **Look (the [CSC] `sniperscope.cpp` layout, drawn procedurally — no scope files, OQ-W9):**
  - a centred square of side = screen height; inside it, black outside a circle of radius height/2. The mask is an
    RGBA texture built once in `VidInit` with a feathered edge (the `hud_minimap.cpp` anti-aliased mask technique,
    `MASK_FILL`/feather), drawn black with TriAPI;
  - two black bars fill the screen left and right of the square;
  - a black horizontal line across the square at the centre and a black vertical line over the full height; thickness
    `max( 1, round( screenH / 1080 ) )` px (CS: 1 px).
  - Pure geometry in `scope_math`: `struct Layout { float left, right, cx, cy, radius, line; }; Layout ComputeLayout(
    int w, int h );` and `float MaskAlpha( float x, float y, float featherUnits );` (unit space; 255 outside, 0 inside).
- **View model hidden while zoomed — explicit human requirement (2026-11-29):** `CStudioModelRenderer::DrawViewModel`
  (`client/render/gl_studio_draw.cpp:2639`) returns early when `TF_ScopeHidesViewModel()`. Because this follows the same
  scope state as the overlay (`gHUD.m_zoomMode`, i.e. the FOV actually shown), the view model is never visible inside
  the scope and never missing outside it:
  - zoom in → hidden from the frame the zoomed FOV is shown;
  - a scoped shot → the zoom drops, so the view model reappears and plays the bolt animation; when the zoom resumes
    after 1.45 s it is hidden again;
  - unzoom, reload (which unzooms), switching weapon (`Holster` resets the FOV) → visible again (the new weapon's
    model after a switch);
  - death → not drawn (already: `CL_IsDead()`, line 2647), and the FOV is reset, so after respawn it is visible.
  The view model's own muzzle flash (event 5001) is therefore not seen while zoomed; the scoped shot drops the zoom in
  the same command, so in SP the flash and bolt animation are visible, and in MP they appear after one round trip (R3).
- **Crosshair (P10b):** `crosshair_math::VisState` gets a trailing `bool hipHidden`; `ComputeVisibility` returns
  `Hidden` when `!zoomed && hipHidden` (after the existing checks). `hud_crosshair.cpp` sets it from
  `tf_scope::GetScope( weapon->iId )->hideHipCrosshair`. Zoomed is already `Hidden` because `weapon_awp.txt` has no
  `zoom` row (`ComputeVisibility`: zoomed without a zoom sprite → Hidden). The existing `VisState` initialisers have
  nine values, so the new trailing field is false there and the existing checks keep their meaning.
- **Logs (`developer 2`):** `TFSCOPE zoom=<0|1> fov=<n>` on every toggle (server and predicted client),
  `TFSCOPE resume fov=40` on re-zoom, `TFSCOPE blur steady=<0|1> amount=<a>` only when `steady` or the target changes.

### 4.8 Committed content (`hl`)

- `content/tactical-force/sprites/weapon_awp.txt` (10 rows): `weapon`/`weapon_s` → `weapons/awp/select_awp` and
  `weapons/awp/select-active_awp` at `0 135 170 45`; `ammo` → `ammo/338mag/hud_338mag 24 96 24 24`; `crosshair`
  `crosshairs 24 0 24 24`; `autoaim` `crosshairs 0 72 24 24`; the 320 rows reuse the 640 sheets (as the USP). **No
  `zoom` rows** (the overlay replaces CS's `sniper_scope` sprite).
- `content/tactical-force/events/awp.sc` and `awpzoom.sc`: one-line comment placeholders.
- `.gitignore`: already covers every destination below.

## 5. Dev assets: `scripts\import-dev-assets.bat` (extended after P11n)

New env var `TF_AWP_ADDON_DIR` (§7) and a variable `CSV=%CS_ROOT%\valve\models` (named so the P11k scanner, which
reads only `%HL_ROOT%`/`%HLV%`/`%AMMO%` rows, ignores it: these files are not in `D:\Games\valve`). 17 rows; the total
goes from 36 (after P11n) to **53**.

| Source | Destination under `dist\x64\tactical-force\` | SHA-256 |
|---|---|---|
| `%W%\models\v_awp.mdl` | `models\weapons\awp\v_awp.mdl` | `aaf25ce4…c21ff6d2` (full values in §2.1) |
| `%W%\models\p_awp.mdl` | `models\weapons\awp\p_awp.mdl` | `66a2080a…52a754` |
| `%W%\models\w_awp.mdl` | `models\weapons\awp\w_awp.mdl` | `ecd62ba9…eec63` |
| `%W%\sound\weapons\awp1.wav` | `sound\weapons\awp\awp.wav` (main fire) | `2aad2f73…eae2f1` |
| `%W%\sound\weapons\awp\boltback.wav` | `sound\weapons\awp\boltback.wav` (as is; baked) | `2ad00214…16b` |
| `%W%\sound\weapons\awp\boltforward.wav` | `sound\weapons\awp\boltforward.wav` (as is) | `5a3b0d1a…34280` |
| `%W%\sound\weapons\awp\draw.wav` | `sound\weapons\awp\draw.wav` (as is) | `c2ad1794…de6` |
| `%W%\sound\weapons\awp\magin.wav` | `sound\weapons\awp\magin.wav` (as is) | `0cafe63e…b06` |
| `%W%\sound\weapons\awp\magout.wav` | `sound\weapons\awp\magout.wav` (as is) | `cb7e27f0…e1` |
| `%CS%\sound\weapons\zoom.wav` | `sound\weapons\awp\zoom_awp.wav` | §2.3 |
| `%CS%\sound\weapons\dryfire_rifle.wav` | `sound\weapons\awp\dryfire_awp.wav` | §2.3 |
| `%CS%\sprites\640hud2.spr` | `sprites\weapons\awp\select_awp.spr` | §2.3 |
| `%CS%\sprites\640hud5.spr` | `sprites\weapons\awp\select-active_awp.spr` | §2.3 |
| `%CS%\sprites\640hud7.spr` | `sprites\ammo\338mag\hud_338mag.spr` | §2.3 (same source as the `45acp` row, a different destination) |
| `%CS%\models\rshell_big.mdl` | `models\ammo\338mag\shell_338mag.mdl` | §2.3 |
| `%CSV%\w_9mmarclip.mdl` | `models\ammo\338mag\w_338mag.mdl` | §2.3 |
| `%CSV%\w_9mmarclipt.mdl` | `models\ammo\338mag\w_338magT.mdl` (renamed with its model) | §2.3 |

The developer writes the **full** 64-digit hashes from §2.1/§2.3 into the script (shortened here for width only).
`scripts\run.bat`: the dev-asset warning also checks `models\weapons\awp\v_awp.mdl`.

## 6. Database / API changes

- **Database changes:** none.
- **API changes:** no HTTP API. Network: weapon ID 18 and ammo ID 18 on the existing mechanisms; two new events;
  `weapon_data_t.iuser3` used for the AWP (already in `delta.lst`); no delta change, no new user message.

## 7. Environment variables (read only by `scripts\import-dev-assets.bat`)

| Name | Purpose | Required | Default | Example | Bound / validated |
|---|---|---|---|---|---|
| `TF_AWP_ADDON_DIR` (new) | the AWP download folder (holds `models\`, `sound\`) | optional | `%USERPROFILE%\Downloads\cso2_awp_on_unkn0wn_animation` | `D:\assets\awp` | missing file → row skipped, exit 7; per-file SHA-256 |
| `CS_ROOT` (existing) | `cstrike\...` and now also `valve\models\` of the CS install | optional | unchanged | — | unchanged |

No secrets. Game-side configuration: only the dev-only `tf_dev_scope_blur` cvar (§4.6); release builds add no cvar.

## 8. Contract summary

- §4.2 `tf_scope`, §4.3 `CAWPWeaponContext`, `ItemPostFrameBegin` and the `GetSpeedPenalty` override (the hook is P11p's), §4.5
  `tf_delayed_shells`, §4.6/§4.7 `scope_math`, `RenderScopeBlur`, `TF_ScopeBlurShaderReady` and the three `TF_Scope*`
  functions, the rows in §4.4.
- `weapon_awp` and `ammo_338mag` are exported and not on the P11a filter list. `EjectsShells() == true`,
  `CanChamberRound() == false` for the AWP.
- Invariants:
  - the FOV is 0 after holster, drop, death, reload and map change; at most one zoom level is ever used;
  - with the AWP active, the player's max speed is 250 − 40 = 210, or 250 − 100 = 150 while zoomed (P11p's rule, on
    the server and in prediction, never below 120);
  - while the zoomed FOV is shown, the `v_` model is not drawn, and outside the zoom it is (human requirement);
  - while scoped, not steady and the blur amount > 0, **a blur is always applied** — the shader blur, or the veil when
    the shader cannot run; no cvar or player setting changes this;
  - the overlay, the view-model hiding and the blur are local-client only and never affect the server.

## 9. Files to create / change

Fork (`tf/p11o-awp` from `tf-base-22`, after P11p):

| Path | Change |
|---|---|
| `game_shared/weapons/awp.{h,cpp}`, `tf_scope.{h,cpp}` | new |
| `game_shared/weapons/tf_ammo.cpp`, `tf_ballistics.cpp`, `tf_accuracy.cpp`, `tf_weapon_registry.cpp`, `tf_weapon_assets.h` | rows / macro |
| `game_shared/item_info.h` | `BULLET_PLAYER_338MAG` |
| `game_shared/weapon_context.{h,cpp}` | `ItemPostFrameBegin()` hook (`GetSpeedPenalty()` comes from P11p) |
| `server/weapons/weapon_awp.{h,cpp}`, `server/entities/ammo_338mag.{h,cpp}` | new |
| `server/weapons.cpp`, `server/client.cpp` | precache; `iuser3` for scoped weapons |
| `client/weapon_predicting_context.cpp` | `WEAPON_AWP` case; `iuser3` |
| `client/events/awp_fire_event.*`, `awp_zoom_event.*`, `game_event_manager.{h,cpp}` | new events |
| `client/tf_delayed_shells.{h,cpp}` | new, plus the per-frame call |
| `client/hud_sniper_scope.{h,cpp}`, `client/scope_math.{h,cpp}`, `client/hud.{h,cpp}`, `client/hud_redraw.cpp` | new element, registered; the overlay drawn before the `hud_draw` check |
| `client/crosshair_math.{h,cpp}`, `client/hud_crosshair.cpp` | `hipHidden` |
| `client/render/gl_postprocess.cpp`, `gl_local.h`, `gl_backend.cpp`, `gl_studio_draw.cpp` | the ungated `RenderScopeBlur`, `TF_ScopeBlurShaderReady`; view-model gate |
| `client/scope_selftest.cpp` (new), `client/tf_weapons_selftest.cpp`, `client/tf_accuracy_selftest.cpp`, `client/crosshair_selftest.cpp` | §10 |
| `client/CMakeLists.txt`, `server/CMakeLists.txt` | the new files (if the lists are explicit) |
| `TACTICAL_FORCE.md` | the AWP, `338mag`, the scope, the mandatory blur and its fallback, the AWP speeds, the hidden view model, the deviations (penetration, 2.9 s reload, blended tiers, dry fire keeps the zoom) |

`hl` (`features/p11o-awp`): `scripts/import-dev-assets.bat`, `scripts/run.bat`,
`content/tactical-force/sprites/weapon_awp.txt`, `content/tactical-force/events/{awp,awpzoom}.sc`, `README.md` (the weapon,
its ammo, the env var), the gitlink bump to `tf-base-23`, `evidence/`.

## 10. Tests to define

### 10.1 Existing tests that must change — **confirmed by the human, 2026-11-29 (OQ-W14)**

| File:line | Today | Change | Why |
|---|---|---|---|
| `client/tf_weapons_selftest.cpp:151-155` | `ById` of `{ 0, 1..12, 15, 18, 32, -1 }` → nullptr | replace `18` with `19` (list and message) | ammo ID 18 becomes `338mag`; a new positive case covers it |
| `client/tf_weapons_selftest.cpp:487-488` | `... && tf_ammo::ById( 18 ) == NULL` | `ById( 19 ) == NULL` (and the message) | same reason |
| `client/tf_weapons_selftest.cpp:489` | `tf_ammo::Count() == 2` | `== 3` (message "three rows") | the third ammo row |
| `client/tf_accuracy_selftest.cpp:116-120` | ids 0..31 → nullptr except 16 and 26 | also except `WEAPON_AWP` (18) | 18 now has a profile; a new positive case covers it |

These are the same "no other ID" guards that P11i widened (OQ-I6). No assertion about the USP or the Colt changes, and
no `crosshair_selftest` assertion changes (the new `VisState` field is trailing and false in the existing cases).
**The AWP speed override, the blur redesign and the always-drawn overlay change no existing assertion** (P11p's base-speed change changes none either, P11p §8.1) (no self-test reads player speed,
`pev->maxspeed` or the post-effects path; searched `client/*selftest*.cpp`). Any other existing test that turns out to
need a change stops the work and goes back to the human.

### 10.2 Self-test cases (added; `TF_DEV_TESTS`)

| Command / function | Cases |
|---|---|
| `tf_weapons_selftest`: `tf_ammo` | `ByName( "338mag" )`, `"338MAG"` → id 18, max 30, pick-up 10, `ammo_338mag`, ".338 Lapua Magnum"; `"338"`, `".338"` → nullptr; `ById( 18 )` → `338mag`, 17 still `357mag` |
| `GetBulletDef` / `DamageAtDistance` | `BULLET_PLAYER_338MAG` → 115 / 0.99 / 8192; 0 → 115, 250 → 114, 500 → 113, 1000 → 112, 2000 → 110, 4096 → 105, 8192 → 97, −1 → 115 |
| macros | `TF_WEAPON_MODEL( "awp", "v" )` = `models/weapons/awp/v_awp.mdl`; `TF_WEAPON_SOUND( "awp", "zoom" )` = `weapons/awp/zoom_awp.wav`; `TF_AMMO_SHELL( "338mag" )` = `models/ammo/338mag/shell_338mag.mdl`; every AWP/`338mag` path, including `w_338magT.mdl`, < 64 characters |
| registry | `FindByCode( "awp" )`, `FindByCode( "AWP" )`, `Resolve( "weapon_awp" )` → the AWP row (id 18); integrity loop over three rows |
| constants | `AWP_MAX_CLIP == 10`, `AWP_CHAMBER == false`, `AWP_EJECTS_SHELLS == true`, `AWP_SHOOT1 == 1`, `AWP_RELOAD == 4`, `AWP_DRAW == 5`, `AWP_SPEED_PENALTY == 40`, `AWP_SPEED_PENALTY_ZOOM == 100`; reload math (P11f, flag false): clip 0 / 4 / 10, reserve 30 → load 10 / 6 / 0 |
| speed (`awp`) | `awp::SpeedPenaltyFor( false )` → 40, `( true )` → 100; through P11p's rule `tf_speed::SpeedFromPenalty( 40 )` → 210 and `( 100 )` → 150 (above the floor 120) |
| filter | `Find( "weapon_awp" )`, `Find( "ammo_338mag" )` → nullptr |
| `tf_accuracy_selftest`: AWP profile | `GetProfile( 18 )` → Fixed, "AWP"; `NextSpread` Primary: stand 0.001, duck 0.0, run (≥ 250) 0.25, air 0.85, walk 125 u/s 0.1250, scoped max 150 u/s 0.1500; Secondary: 0.081, 0.08, 0.33, 0.93, walk 0.2050, unscoped max 210 u/s 0.2900 (±1e-4); unchanged after 5 consumed shots (no burst term) |
| `tf_scope_selftest` (new): `tf_scope` | `GetScope( 18 )` row values; `GetScope( 16 / 26 / 0 / −1 / 99 )` → nullptr; `IsZoomedFov`: 0, 90, 120, −5, NaN → false; 40, 10, 89.9 → true; `ToggleFov`: 0 → 40, 90 → 40, 40 → 0, 10 → 0 (never a second level); `AccuracyMode`: AWP zoomed → Primary, AWP not zoomed → Secondary (also with secondaryHeld), USP secondaryHeld → Secondary, USP not → Primary; `IsSteady`: still standing, still ducking, ducking at 200 u/s, standing at 10.0 → true; standing at 10.1, standing at 150 (scoped max), standing at 250, airborne still, airborne ducking → false |
| `scope_math` | `StepBlurAmount`: not zoomed from 1 → 0; zoomed steady from 1 by 0.075 s → 0.5, by 1 s → 0 (floor); zoomed moving from 0 by 0.075 → 0.5, by 1 s → 1 (cap); dt 0, −1, NaN → unchanged; fade time 0 → jump to target; frame-rate independence (1 × 0.1 s = 10 × 0.01 s within 1e-5); `BlurFactors`: amount 0 → 0/0; 1920×1080 amount 1 tap 1.5 → `blurX * 0.01953 * 1920 == 1.5` and `blurY * 0.01953 * 1080 == 1.5` (±1e-4); 1280×720 scales to 1.0 px; w or h ≤ 0 → 0/0; `ChooseBlurPath`: amount 0 → None (either readiness); amount 0.3 + ready → Shader; amount 0.3 + not ready → **Veil** (never None while amount > 0); `VeilAlpha`: 0 → 0, 1 → 0.45, 2 → 0.45, −1 → 0; `ComputeLayout( 1920, 1080 )` → left 420, right 1500, cx 960, cy 540, radius 540, line 1; `( 3840, 2160 )` → line 2; `( 1080, 1080 )` → left 0 (no bars); `MaskAlpha`: centre 0, far corner 255, on the radius about half (feather) |
| `crosshair_selftest` (added cases) | `hipHidden` and not zoomed → Hidden; `hipHidden` and zoomed without a zoom sprite → Hidden; `hipHidden` false → today's results |
| `tf_delayed_shells` | queue 3 entries at t 0 (0.55), 0.1 (0.55), 0.2 (0.55): `TakeDue( 0.6 )` → 1 (the first), `TakeDue( 0.76 )` → 2, `TakeDue( 9 )` → 0; capacity: 17 queued → 16 kept, the oldest dropped; `Clear()` → empty; negative delay → due at once |

### 10.3 Smoke evidence (logs in `evidence/`; screenshots in `.tools\p11o\`), on `fy_dust_c11` (P11n)

| ID | Run | Pass condition |
|---|---|---|
| E1 | build + `TF_DEV_TESTS`; `tf_weapons_selftest`, `tf_accuracy_selftest`, `tf_crosshair_selftest`, `tf_scope_selftest` | clean x64 build; all PASS |
| E2 | `import-dev-assets.bat x64` twice; a changed copy of one AWP file | 53 files, exit 0; then exit 6 with that file skipped; the download unchanged (listing + hashes before/after) |
| E3 | SP `fy_dust_c11`, `sv_cheats 1`, `give awp`, `give ammo_338mag` ×3 | key **1** selects the AWP; draw animation with `draw.wav`; HUD 10 / 30 with the icon; no dynamic crosshair while not zoomed |
| E4 | right-click, right-click, hold right-click 1 s | in (FOV 40) / out / toggles every 0.3 s; never a second level (`TFSCOPE ... fov=40` and `fov=0` only); `zoom_awp.wav` on each toggle |
| E5 | zoomed: screenshot | CS-style overlay (round view, black bars, thin cross lines), no view model, no dynamic crosshair; sensitivity lower while zoomed |
| E6 | fire zoomed, then wait | the zoom drops at the shot, the bolt animation plays with `boltback`/`boltforward`, the zoom returns after 1.45 s (`TFSCOPE resume`); the muzzle flash and the tracer start at the barrel end; one shell leaves the ejection side about 0.55 s after the shot (`developer 2` shows the delayed shell) |
| E7 | blur: zoomed, stand still → walk → stop → crouch → crouch-walk → jump | sharp / blurred within 0.15 s / sharp within 0.15 s / sharp / sharp / blurred in the air; `TFSCOPE blur` lines match; screenshots of sharp and blurred at the same spot; overlay lines sharp in both |
| E8 | P10a spread runs, `tf_spread_log 1`: scoped stand, duck, run, air; the same unscoped | logged spreads = §10.2 cells (±0.001); unscoped = scoped + 0.08 |
| E9 | reload at 4 and at 0 while zoomed; reload at 10 | zoom drops; 4 → 10 and 0 → 10 (never 11) with `magout`/`magin`/bolt sounds; at 10 nothing happens |
| E10 | holster while zoomed (key 2), `drop` (G) while zoomed, die while zoomed (MP) | FOV back to default each time; no overlay; dropped/death box holds `w_awp` and all `338mag` reserve |
| E11 | 11 trigger presses with 10 loaded | 10 shots, one per press; the 11th dry-clicks (`dryfire_awp.wav`) and keeps the zoom |
| E12 | listen server `+maxplayers 4 +map fy_dust_c11`, second client B with the AWP, `cl_lw 1` then 0 | A hears B's shot and zoom click; A sees B's tracer and shell; predicted and server `TFSPREAD` lines match; B's overlay/blur follow B's own movement only; body hit at ~500 units = 113, head kills |
| E13 | holding the dev primary or another AWP, walk over a `weapon_awp` | refused (P11d one per slot); after G-drop it is picked up |
| E14 | **mandatory blur** (revision 2): zoomed and walking, repeated with each of `gl_posteffects 0`, `r_postfx_enable 0`, `gl_hdr 0` and `1` (restart where the cvar needs it), `hud_draw 0`, `crosshair 0`, `cl_lw 0` | the scoped view is blurred in every run (screenshots at the same spot); `hud_draw 0` still shows the overlay; no `Host_Error` |
| E15 | blur fallback: rename `glsl\postfx\gaussblur_fp.glsl` away (restore afterwards), zoomed and walking | the veil appears instead of the blur; one `TFSCOPE blur fallback=veil reason=shader` line; no `Host_Error` |
| E16 | **move speed** (revision 5: base 250 − penalty), `developer 2`, `cl_showpos 1` (or `TFSPEED` lines): run with the USP; deploy the AWP; zoom; unzoom; fire zoomed and wait for the resume; reload zoomed; switch to the USP; drop the USP too (no weapon); die and respawn (MP) | 250 / 210 (also during the draw) / 150 / 210 / 210 then 150 / 210 / 250 / 250 / 250 after respawn; `TFSPEED` lines match each change; with `cl_lw 1` in MP no prediction jitter on the toggles (no visible snap; `cl_showerror 1` shows no prediction errors) |
| E17 | rename `models\weapons\awp` away; start SP and MP | no `Host_Error`; `run.bat` warns |
| E19 | **view model hidden while zoomed** (human requirement, 2026-11-29), SP and then MP as client B (`cl_lw 1`), `developer 2`, a screenshot or short capture at each step: (a) zoom in; (b) scoped shot, then wait for the resume; (c) unzoom; (d) zoom, then reload; (e) zoom, then switch to the USP (key 2); (f) zoom, then die (MP, `kill`), then respawn | (a) no `v_` model inside the scope; (b) at the shot the zoom drops and the `v_awp` bolt animation is visible, after 1.45 s the zoom returns and the model is hidden again; (c) the model is visible; (d) visible, with the reload animation; (e) the USP's view model is drawn, never the AWP's; (f) no view model while dead, a normal one after respawn. At no step is a view model drawn while the zoomed FOV and overlay are shown, nor missing while unzoomed (except while dead) |
| E18 | `thirdperson` | `p_awp` in hand (cosmetic fit: R1); `w_awp` on the floor; `w_338mag` textured (T file found) |

## 11. Risks

- **R1:** the `p_`/`w_` models (CSO2) sit on a CS skeleton; on HL `player.mdl` with the `bow` set they may look off.
  Cosmetic.
- **R2 (revision 2):** the blur no longer depends on `gl_posteffects` or any other setting. The only remaining ways to
  lose the *shader* blur are a missing/broken shader file or a renderer that cannot run PrimeXT's pipeline; both fall
  back to the veil (OQ-W16). A player who edits the game's own files (for example deletes the shader **and** changes the
  client DLL) is outside what game code can prevent; this is a home mod with no anti-cheat.
- **R3:** zoom latency in MP = one round trip (the FOV comes from the server's `SetFOV`, as in CS 1.6 and HL's
  crossbow). The overlay and FOV always agree because both read `gHUD.m_iFOV`. The speed follows the predicted FOV on the
  shooter's client, so the slow-down is felt at once even before the zoom is shown.
- **R4:** `armoury_entity` AWPs on `fy_dust_c11` do not spawn (P11n OQ-N2); the tests use `give`.
- **R5:** the bone-chain reader is approximate; if attachment 0/1 turn out wrong in game (E6), the tracer/shell
  offsets are adjusted in code, never by editing the model.
- **R6:** an extra full-screen blur pass while scoped and moving costs two screen copies and two shader passes per
  frame (the same cost as the underwater blur). Only while scoped and moving.

## 12. Proposed `description.txt` (for the product-owner / human to create)

Title: P11o — AWP sniper rifle with a one-level scope, a mandatory movement blur and a speed penalty.
User story: as a player, I can carry an AWP as my primary weapon, scope in with the right mouse button, and must stand
still or crouch to get a sharp scope picture; carrying it, and even more scoping it, slows me down.
Acceptance criteria:
1. `weapon_awp` (code `awp`) exists in SP and MP, in the Primary slot: key 1 selects it; one primary at a time (P11d).
2. Handling follows the CS 1.6 AWP: damage 115 with range falloff, 1.45 s bolt cycle, recoil, 10 rounds, reload to 10
   (never 11), scoped spread by stance and movement, unscoped spread +0.08; no wall penetration; reload 2.9 s.
3. It fires the new `.338 Lapua Magnum` ammo (`338mag`, carry 30); `ammo_338mag` gives 10 and has a world model and a
   HUD icon.
4. The right mouse button toggles ONE zoom level (40) in and out, with a click sound; firing drops the zoom and it
   comes back after the bolt cycle; reloading, switching, dropping or dying ends the zoom.
5. While zoomed the screen shows a CS-style sniper scope (round view, black surround, thin cross lines), always, whatever
   `hud_draw` says; the view model (`v_` model) and the crosshair are hidden while zoomed and come back when the zoom
   ends (unzoom, a scoped shot until the zoom resumes, reload, weapon switch). Not zoomed, there is no crosshair (as CS).
6. While zoomed and moving (walking or running upright, or in the air), the scoped view is slightly blurred; standing
   still or crouched (still or moving) it is sharp. The change fades over about 0.15 s; the scope lines stay sharp.
   **The blur cannot be turned off**: it works with `gl_posteffects 0` and with any other player setting; if the blur
   shader cannot run, a frosted veil is shown instead.
7. Holding the AWP slows the player from the base speed 250 by a penalty: to 210, and to 150 while zoomed (CS values);
   never below the walking floor (P11p). Switching, dropping, dying or respawning applies the other weapon's (or no
   weapon's) speed.
8. Assets follow the weapon-asset layout and reach a dev install only through `scripts\import-dev-assets.bat`
   (hash-checked); nothing third-party is committed. Without them the game still starts.
9. The spawn loadout is unchanged (HK USP).
10. Tested on `fy_dust_c11` (P11n) in SP and on a listen server with a second client, with no `Host_Error`.

## 13. Open questions

### 13.1 Resolved by the human, 2026-11-29 (relayed by the coordinator)

- **OQ-W1 — Zoom level:** **resolved, default accepted:** 40.
- **OQ-W2 — Fire while zoomed:** **resolved, default accepted:** the shot drops the zoom; it returns after the 1.45 s
  bolt cycle (CS).
- **OQ-W3 — Unscoped accuracy:** **resolved, default accepted:** +0.08 (CS).
- **OQ-W4 — Crosshair when not zoomed:** **resolved, default accepted:** none (CS 1.6).
- **OQ-W5 — Move-speed penalty:** **resolved, CHANGED by the human:** the penalty is **in this task**, with the CS
  numbers **210 unscoped / 150 zoomed**. Revision 3 (after OQ-W15): the generic per-weapon mechanism moves to the
  proposed task P11p; this task keeps the AWP's value (§4.3.4), since revision 5 a penalty (40 / 100) rather than a
  speed. No existing self-test assertion changes (§10.1).
- **OQ-W6 — "Moving":** **resolved, default accepted:** in the air, or upright above 10 u/s; crouched is always sharp,
  even crouch-walking.
- **OQ-W7 — Blur strength and timing:** **resolved, default accepted:** 1.5 px per tap at 1080p (about 5 px sigma),
  fixed amount, 0.15 s fade.
- **OQ-W8 — Blur rendering:** **resolved, CHANGED by the human:** the blur is **required and cannot be turned off**,
  also with `gl_posteffects 0` or any other player setting; fork code only. Redesigned in §4.6: an own scope blur pass
  that bypasses the `gl_posteffects` gate (the shaders and screen-copy targets exist regardless of the cvar), a
  condition that reads no display setting, and a veil fallback when the shader cannot run. No engine change is needed.
- **OQ-W9 — Scope picture:** **resolved, default accepted:** drawn in code.
- **OQ-W10 — Numbers:** **resolved, default accepted:** CS values, 2.9 s reload, no chambered round.
- **OQ-W11 — Shell ejection:** **resolved, default accepted:** one big rifle shell 0.55 s after the shot.
- **OQ-W12 — Baked sound names:** **resolved, default accepted:** kept as the model plays them.
- **OQ-W13 — Dry fire while zoomed:** **resolved, default accepted:** the zoom stays.
- **OQ-W14 — Existing self-test assertions:** **resolved: the human confirmed the four changes of §10.1.**

### 13.2 Revision 2 and 3 questions

- **OQ-W15 — Speed reference:** **resolved, CHANGED by the human (2026-11-29):** "I want to change the speed of Half life
  to Counter strike, apply to other weapons as well." The base run speed becomes CS's 250 (not HL's 320) and every
  weapon gets its CS-style speed: AWP 210 / 150 (this task), HK USP 250, Colt Python 250 (a pistol), no weapon 250 (the
  base speed). Final answers (2026-11-29): a **separate task P11p** before P11o, no weapon 250, Colt 250, top speed only
  (`../p11p-cs-move-speed/architecture-design.md` §10). **Superseded in part by the human's speed model
  (2026-11-29):** "dont set specific speed when user holds a weapon, treat 250 as base speed, then decrease the speed by
  the holding weapon. Make sure to set the minimum speed (play walks) instead of stopping player from moving". Weapons
  declare a penalty, not "a CS-style max speed": AWP 40 / 100, USP and Colt 0; floor 120 (P11p §1.2-§1.3). Nothing
  else in TF depends on 320 and no existing self-test changes (P11p §2.1, §8.1).
- **OQ-W16 — Blur fallback:** **resolved (2026-11-29): no answer given, so the default applies:** the frosted veil at
  0.45 opacity.
- **OQ-W17 — Scope overlay and `hud_draw`:** **resolved (2026-11-29):** the human: "The hud must always be drawn, and will
  not affected by hud_draw." The scope overlay (and the veil) is always drawn while zoomed, before the `hud_draw` check
  (§4.7). The wider reading was OQ-W18 (resolved below).
- **View model while zoomed:** **recorded as an explicit human requirement (2026-11-29):** hidden while zoomed
  (§4.7, E19). Already the design; no question.

### 13.3 Final answer (2026-11-29)

- **OQ-W18 — Does the whole TF HUD ignore `hud_draw`?** **Resolved, default (a) accepted:** only the scope overlay (and
  the fallback veil) ignores `hud_draw`; the rest of the HUD still follows it. No P11q task; F10.4 and
  `client/crosshair_selftest.cpp:153` are unchanged.
