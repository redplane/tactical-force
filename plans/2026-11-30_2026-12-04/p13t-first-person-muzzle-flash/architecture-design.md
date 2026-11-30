# P13t — First-person muzzle flash: architecture design

- **Task:** P13t (`plans/2026-11-30_2026-12-04/p13t-first-person-muzzle-flash/`). Given directly by the human (relayed by the
  coordinator, 2026-11-30): "I don't see the muzzle flash. My own gun, first person." No product-owner pass; `description.txt` is a DRAFT.
- **Feature ID:** none yet (suggested F13.14).
- **Depends on:** the 10 weapons (P11c to P13d), P11e (attachment 0 is the muzzle; the view-relative muzzle helper), P11g (the view
  model is mirrored). **Related:** P13q 4.8.4 (a hidden shooter's flash goes through the same `HUD_MuzzleFlash`), P13s (backlog: the
  third-person sprite; it builds on this task).
- **Proposed order:** P13p (in progress, `tf-base-66`) -> P13q (`tf-base-67`, "prevent the wallhack first") -> **P13t** (`tf-base-68`)
  -> P13r (`tf-base-69`) -> P13s. P13t jumps ahead of P13r: it is a visible defect in every shot, small, client-only, and P13r is a
  removal with no urgency. Fork branch `tf/p13t-first-person-muzzle-flash`; hl branch `features/p13t-first-person-muzzle-flash`.
- **Status:** **READY.** APPROVED by the human on 2026-11-30 with three answers that change the draft (recorded in section 0):
  the Counter-Strike sprites from `C:\Games\Counter-Strike Half-Life Edition\cstrike\sprites` (imported, never committed), every flash
  in one code path, and a size per weapon class ("Muzzle flash of pistol is smaller than rifle and sniper"). Q4 to Q6 approved at the
  defaults. It changes no existing test (it adds checks).
- **Author:** architect agent, 2026-11-30. No production code. Sources: fork `game/primext` at `tf-base-64`, engine `engine/xash3d-fwgs`
  (read only), the 10 `v_` models and `terror.mdl` in `dist\x64\tactical-force\models` (headers read with a scratch script),
  `dist\x64\engine.log`, the P1 and P11e evidence; after approval, the CS sprites and the CS `hw.dll` / client libraries (strings).

## 0. Decisions (APPROVED by the human, 2026-11-30)

| # | Question | Answer |
|---|---|---|
| Q1 | Which flash sprites? | **The Counter-Strike set** in `C:\Games\Counter-Strike Half-Life Edition\cstrike\sprites` ("Do not use the Half-Life ones"), imported by new rows in `scripts\import-dev-assets.bat` to `sprites/weapons/muzzleflash1.spr` .. `muzzleflash3.spr` (shared by every weapon: the CLAUDE.md shared-asset form, like `sound/weapons/<role>.wav`), never committed. **CS mapping (checked):** the CS client calls the engine's `R_MuzzleFlash` for event 5001 (its `client.so` / `client.dll` hold no sprite path of their own), and the CS engine `hw.dll` loads only `sprites/muzzleflash1..3.spr`; the sprite is `( option % 10 ) % 3` (FWGS `cl_tent.c:839`, the engine TF runs on). `muzzleflash4.spr` (48 × 48, 1 frame, a different file from `muzzleflash1.spr` of the same size) is **not loaded by the CS engine** and is not imported. The CS files differ from the Half-Life ones (other hashes): 1 is 48 × 48 (1 frame), 2 is 64 × 64 (3 frames), 3 is 72 × 72 (3 frames). |
| Q2 | Every caller or only the view model? | **Every flash, first and third person, one code path** (`HUD_MuzzleFlash`; P13q's hidden shooters too). P13s then only refines the third-person position. |
| Q3 | Size. | **Per weapon class** (the registry's `WeaponClass`), with a per-weapon override for screenshot tuning: pistols (USP, Colt) small; SMGs, the shotgun, rifles and snipers larger. The model's option still picks the sprite; the size no longer comes from the option (the CS options would make the Colt bigger than the MP7, the FAMAS and the M3). Starting values in 4.1, tuned on screenshots. |
| Q4 | Light and smoke. | Kept unchanged (approved). |
| Q5 | `models/m_flash1.mdl` precache. | Dropped (approved). |
| Q6 | Order. | P13p -> P13q -> **P13t** -> P13r -> P13s (approved). |

## 1. Goal

Every shot shows a muzzle-flash sprite at the drawn barrel tip in first person (and, through the same path, at the shooter's model in
third person), using the imported Counter-Strike sprites, the sprite chosen by the weapon's studio-event option and the size by its
weapon class.

## 2. Findings (fork `tf-base-64`)

### 2.1 The v_ models carry the event

Every `v_` model fires event **5001** (muzzle flash at attachment 0) at **frame 0** of each shoot sequence; no model uses 5011 / 5021 /
5031. Options (Counter-Strike encoding "XY": sprite X % 10, size Y × 0.1):

| Weapon | Sequences with 5001 | Option | Engine rule: sprite, scale |
|---|---|---|---|
| HK USP | shoot1..3, shoot_empty | 24 | muzzleflash2, 0.2 |
| Colt Python | shoot1, shoot2, shoot_empty | 33 | muzzleflash1, 0.3 |
| M3 | shoot1, shoot2 | 15 | muzzleflash3, 0.1 |
| MP7 | shoot, shoot2, shoot3 | 11 | muzzleflash2, 0.1 |
| P90 | shoot1..3 | 22 | muzzleflash3, 0.2 |
| FAMAS | fire1, fire2 (x2) | 11 | muzzleflash2, 0.1 |
| AUG | shoot1..3 | 51 | muzzleflash2, 0.5 |
| AR-10 | shoot1, shoot2 | 22 | muzzleflash3, 0.2 |
| AWP | awm_fire1..3 | 51 | muzzleflash2, 0.5 |
| Dragunov | ak47_fire1, ak47_fire2 | 22 | muzzleflash3, 0.2 |

(The table's "sprite" column is `( option % 10 ) % 3` -> file index + 1, `MAX_MUZZLEFLASH` 3, as `R_MuzzleFlash` in
`engine/client/cl_tent.c:835`.) `terror.mdl` fires 5001 in its `ref_/crouch_shoot_*` sequences (options 10 to 50; 5011 for dual pistols).

### 2.2 PrimeXT replaced the engine's flash with a model that is not installed

- `CStudioModelRenderer::StudioClientEvents` (`client/render/gl_studio_draw.cpp:1872`) runs client events (>= 5000) of the drawn
  entity, including the view model, and calls `HUD_StudioEvent` (`client/entity.cpp:366`).
- `case 5001`: `HUD_MuzzleFlash( entity, attachment 0 pos/dir, option, mul )` (mul 8 for the view model, 2 otherwise), then
  `DlightFlash` (light) and `GunSmoke` (particles).
- `HUD_MuzzleFlash` (`client/entity.cpp:302`) builds a **studio model** temp entity from `models/m_flash1.mdl` (body = option % 5,
  scale = option / 5 × 0.2 × mul, `kRenderGlow`, `EF_NODEPTHTEST|EF_NOREFLECT` for the view model) and **returns at once when the model
  index is 0**.
- `models/m_flash1.mdl` belongs to PrimeXT's separate content pack (upstream commit `b7924dc` added the server precache,
  `server/weapons.cpp:402`); it is in neither `game/primext/game_dir`, `content/tactical-force`, the dist install nor `D:\Games\valve`.
  `dist\x64\engine.log` lines 407, 566: `Error: Could not load model models/m_flash1.mdl from disk`. **So no flash sprite is ever drawn**,
  in first or third person. Only `DlightFlash` (a 0.06 s light, no shadows) and `GunSmoke` remain.
- The engine's `R_MuzzleFlash` and its sprites `sprites/muzzleflash1..3.spr` (the files the human found in `D:\Games\valve\sprites`)
  are never called by PrimeXT. The PrimeXT option rule (% 5, / 5 × 0.2) also does not match the Counter-Strike encoding of the models.
- The TF fire events call `GameEventUtils::SpawnMuzzleflash()` (`client/events/game_event_utils.cpp:152`), which only sets
  `EF_MUZZLEFLASH` on the view model; nothing in PrimeXT's renderer reads that flag (the engine reads it only for alias models,
  `cl_tent.c:2745`). It is dead and harmless.

### 2.3 What does not suppress or misplace it

- **Mirror (P11g):** the right vector of the view model's root matrix is negated before the bones (`gl_studio_draw.cpp:498`), so
  `StudioCalcAttachments` gives the mirrored, correct barrel position; P11e's tracer evidence (`TFTRACER viewmodel ... muzzle=`) shows
  attachment 0 at the drawn barrel, about 16.5 u from the eye, never behind the camera.
- **Shells (P11h), tracer (P11e), fire events, firing modes:** do not touch event 5001. **Scope (P12q):** while zoomed with
  `hideViewModelZoomed` the view model is not drawn, so its events do not run (no flash, like CS). **Dev cvars:** none affects events.
- **View-model FOV:** the view model is drawn with its own projection (`ComputeCustomFov`, `cl_viewmodel_fov`, default 90, and the
  dist config has 90). A temp entity at the world-space attachment is drawn with the world projection; with the defaults both match. With
  another `cl_viewmodel_fov` a world-space flash would drift off the barrel (P11e saw "a small shift with FOV" for the tracer). The fix
  handles it (4.3).
- **Frame-0 events:** `StudioClientEvents` fires an event when `start < frame <= end`; an event exactly at frame 0 relies on the first
  drawn frame after the sequence restart having `start < 0`. Not proven to fail; the debug line (4.4) records it, and 4.5 is the fix if a
  shot shows no `TFMUZZLE` line.

### 2.4 Did it ever work?

No. The sprite has failed to load since the first PrimeXT run (P1 spike `results.md:50` lists `Could not load model models/m_flash1.mdl`
as "log noise"). Feature texts of P11c / P11e / P11i say "the muzzle flash ... unchanged", which only ever meant the light and smoke; P11e's
evidence mentions "the smoke and flash hide its first frames" (the light and smoke). No screenshot shows a flash sprite.

### 2.5 P13p, P13q

No change to first person: P13p touches floor items only; P13q culls entities sent to other clients (never the local view model) and its
4.8.4 calls `HUD_MuzzleFlash` for hidden shooters, which this task makes work for them too.

## 3. Database / API / environment

None. No user message, no `delta.lst` change, no new network field. One client cvar (4.4).

## 4. Design

### 4.1 Pure module `game_shared/weapons/tf_muzzle_flash.{h,cpp}` (new; both DLLs through the glob; tested by the client self-test)

```cpp
namespace tf_muzzle_flash {
constexpr int kSpriteCount = 3;					// = the CS engine's set (MAX_MUZZLEFLASH)
constexpr const char *kSprites[kSpriteCount] = { "sprites/weapons/muzzleflash1.spr", "sprites/weapons/muzzleflash2.spr",
	"sprites/weapons/muzzleflash3.spr" };			// imported from the CS install (Q1)
constexpr float kLifeSeconds = 0.015f;				// "die at next frame", as today
constexpr float kUnknownWeaponScale = 0.3f;			// a flash whose weapon is unknown
struct ClassScale { tf_weapon_registry::WeaponClass weaponClass; float scale; };
// starting values (sprite scale; the sprites are 48 to 72 px), tuned on screenshots (Q3)
constexpr ClassScale kClassScales[] = {
	{ Pistol, 0.20f }, { SubmachineGun, 0.30f }, { Shotgun, 0.40f },
	{ Rifle, 0.40f }, { MarksmanRifle, 0.45f }, { SniperRifle, 0.50f } };
struct WeaponScale { int weaponId; float scale; };		// per-weapon override; empty until a screenshot asks for one
extern const WeaponScale kWeaponScales[];			// { 0, 0.0f } sentinel
constexpr float kThirdPersonFactor = 1.0f;			// third person vs first person; P13s tunes it

int SpriteIndex( int option );					// ( option % 10 ) % kSpriteCount; negative -> 0
float ScaleForWeapon( int weaponId );				// override, else its class row, else kUnknownWeaponScale
float Scale( int weaponId, bool viewModel );			// ScaleForWeapon, times kThirdPersonFactor when !viewModel
Vector ViewModelToWorldProjection( const Vector &muzzle, const Vector &eye, const Vector &forward, const Vector &right, const Vector &up,
	float worldFovX, float viewModelFovX );			// equal FOVs -> muzzle unchanged; depth along forward kept
}
```

The class of each weapon comes from `tf_weapon_registry` (`WeaponEntry::weaponClass`, P12q): USP and Colt `Pistol`, MP7 and P90
`SubmachineGun`, M3 `Shotgun`, FAMAS and AUG `Rifle`, AR-10 / Dragunov / AWP as their registry rows say (`MarksmanRifle` /
`SniperRifle`). A new weapon gets its size from its class with no extra row.

### 4.2 Client: `HUD_MuzzleFlash` draws a sprite (`client/entity.cpp`)

- New parameter: `HUD_MuzzleFlash( const cl_entity_t *e, const Vector &pos, const Vector &fwd, int type, int weaponId )` (the old `mul`
  goes: the size is the weapon's). The sprite is `kSprites[ SpriteIndex( type ) ]` (index from `EV_FindModelIndex`; the server precaches
  the 3 sprites, 4.6). A missing sprite logs one `TFMUZZLE missing <path>` line per map and returns (never a crash).
- Temp entity as today (`CL_TempEntAllocHigh`, `CL_CreateVisibleEntity`), but: `rendermode kRenderTransAdd`, `renderamt 255`, random
  start frame and roll (as `R_MuzzleFlash`; roll 0..20 for sprite 1 as CS), `scale = Scale( weaponId, isViewModel )`, `EF_FULLBRIGHT`,
  and for the view model `EF_NOREFLECT|EF_NODEPTHTEST` (drawn over the gun, never hidden by it), `die = now + kLifeSeconds`.
- **Which weapon** (`HUD_StudioEvent`, case 5001 family): the view model -> the local player's current weapon id (the one the HUD and
  the crosshair already use); a player model -> his `curstate.weaponmodel` (the server's p_ model index, P13m) mapped to the registry
  row whose `playerModel` has that model's name (cached per index); anything else -> 0 (`kUnknownWeaponScale`). P13q's hidden-shooter
  call passes the event's weapon directly.
- For the view model the position passed is `ViewModelToWorldProjection( attachment, eye, axes, RI->view.fov_x, m_flViewmodelFov )`
  (4.3). `DlightFlash` and `GunSmoke` unchanged.

### 4.3 Placement with any `cl_viewmodel_fov`

The view model's projection uses `m_flViewmodelFov` (`ComputeCustomFov`). The sprite is drawn in the world pass. `ViewModelToWorldProjection`
keeps the muzzle's depth `d` along `forward` and scales its sideways and vertical offsets by `tan( worldFov / 2 ) / tan( vmFov / 2 )`, so
the sprite lands on the drawn barrel tip at any value (exact at the default 90 / 90). A renderer accessor
`float R_StudioViewModelFov( void )` exposes `m_flViewmodelFov` to `entity.cpp`.

### 4.4 Debug: `tf_muzzle_debug` (client cvar, default 0, not archived)

1 prints one line per drawn flash: `TFMUZZLE ent=<i> vm=<0|1> seq=<n> option=<o> sprite=<path> scale=<s> pos=(x y z) eye=(x y z)`.
It is the evidence that each shot produced a flash and where.

### 4.5 Frame-0 event guard (only if 4.4 shows a missing flash)

If a shot plays its shoot sequence but logs no `TFMUZZLE` line, `StudioClientEvents` fires frame-0 events once per sequence start:
when `start <= 0 && end >= 0` for an event at frame 0 and the entity's `animtime` changed since the last call (kept in the model instance).
The developer records in the plan whether the guard was needed.

### 4.6 Server precache (`server/weapons.cpp:402`)

Replace `PRECACHE_MODEL( "models/m_flash1.mdl" )` with the 3 `kSprites` (the same table, from the pure header).

### 4.7 Assets: `scripts\import-dev-assets.bat` (hl), 3 new rows

```
call :row "%CS%\sprites\muzzleflash1.spr" "sprites\weapons\muzzleflash1.spr" 401813604b4888956b880658e22466be9837697b19d635ed0d150e9e0ffb0371
call :row "%CS%\sprites\muzzleflash2.spr" "sprites\weapons\muzzleflash2.spr" 8d5de8592cd691bd4d228f2922208acfe33d20870406a48863dbb1a3c1bc9693
call :row "%CS%\sprites\muzzleflash3.spr" "sprites\weapons\muzzleflash3.spr" 1240366a4701811cd63eaaa6f4cfadf6619408a9d77995c382f5ae8ae0bd7be5
```

`%CS%` is the existing `CS_ROOT\cstrike` (default `C:\Games\Counter-Strike Half-Life Edition`), the SHA-256 hashes are of the human's files
(read 2026-11-30). The file count in the script's summary and in `TACTICAL_FORCE.md` goes up by 3. Never committed.

## 5. Contract

`tf_muzzle_flash` as 4.1; `void HUD_MuzzleFlash( const cl_entity_t *e, const Vector &pos, const Vector &fwd, int type, int weaponId )`
(the `mul` parameter is replaced; P13q's call passes the event's weapon id); `int TF_WeaponIdForPlayerModel( int modelIndex )` (client,
cached); `float R_StudioViewModelFov( void )`.

## 6. Files to create / change

Fork: `game_shared/weapons/tf_muzzle_flash.h`, `.cpp` (new); `client/entity.cpp` (`HUD_MuzzleFlash`, case 5001 family, debug cvar);
`client/render/gl_studio_draw.cpp` / `gl_studio.h` (`R_StudioViewModelFov`; the 4.5 guard only if needed); `server/weapons.cpp`
(precache); `client/tf_weapons_selftest.cpp` (new `TestMuzzleFlash`, 7.1); `TACTICAL_FORCE.md` (a "Muzzle flash (P13t)" section: the
sprites, the CS rule, the view-model factor, `tf_muzzle_debug`, P13s pending).
hl: `scripts\import-dev-assets.bat` (3 rows, 4.7), gitlink, `plans/.../p13t-first-person-muzzle-flash/` (implementation plan,
evidence). No committed asset.

## 7. Tests

### 7.1 Self-test (`client/tf_weapons_selftest.cpp`, new function `TestMuzzleFlash`, called from the existing command)

- `SpriteIndex`: 24 -> 1, 33 -> 0, 15 -> 2, 11 -> 1, 22 -> 2, 51 -> 1, 10 -> 0, -5 -> 0.
- `ScaleForWeapon`: every registered weapon resolves to its class row; both pistols are smaller than every SMG, shotgun, rifle and
  sniper; an override row wins over the class; an unknown id -> `kUnknownWeaponScale`; `Scale( id, false )` applies the third-person
  factor.
- Every `WeaponClass` value has exactly one `kClassScales` row; every `kSprites` path starts with `sprites/weapons/`.
- `ViewModelToWorldProjection`: equal FOVs -> the same point; vm 70 / world 90 -> sideways offset scaled by tan 45 / tan 35, depth kept;
  a point straight ahead -> unchanged.
- The 10 weapons: a table with each weapon's expected option (2.1) and the resulting sprite, so a model swap that changes the option is
  noticed in review.

### 7.2 In-game (logged, `-dev 2`, `tf_muzzle_debug 1`)

1. Clean x64 build; `scripts\import-dev-assets.bat` copies the 3 sprites with matching hashes; existing self-tests pass;
   `tf_weapons_selftest` passes with `TestMuzzleFlash`.
2. Single-player, each of the 10 weapons, first person: a screenshot with the flash on the barrel tip (`host_framerate 0.002` slow motion
   or a screenshot bound to the fire key), standing and crouched, one at `cl_viewmodel_fov 70`; the pistols' flash visibly smaller than the rifles' and snipers' (the human
   approves the sizes on these screenshots; a per-weapon override row only if one asks for it). Every shot logs one `TFMUZZLE vm=1` line
   (FAMAS burst: 3 lines; M3: 1 per pull); no flash and no line on a dry fire; none while scoped with the view model hidden.
3. Listen server with a second client: the host sees the second client's third-person flash (`TFMUZZLE vm=0`), screenshot (position
   refined by P13s).
4. `engine.log` has no `Could not load model models/m_flash1.mdl`; no `Host_Error`.

### 7.3 Existing tests that must change

None (a new function in an existing self-test file).

## 8. Risks

| Risk | Mitigation |
|---|---|
| The class sizes look wrong on some TF v_ models (they come from different packs) | per-class values tuned on screenshots; a per-weapon override row when one weapon needs it |
| The sprite hides the barrel or blinds the player at 0.5 scale (AWP, AUG) | judged on the screenshots; the factor |
| Frame-0 events missed on some frames | the debug line proves each shot; the 4.5 guard |
| Overlap with P13s / P13q | P13t owns `HUD_MuzzleFlash`; P13q only calls it; P13s refines third-person position and size |
| A dev install without the CS sprites (import not run, CS install missing) | the import script warns; the client logs `TFMUZZLE missing` once and draws no sprite (light and smoke stay) |

## 9. Done when

Self-tests pass, clean x64 build, the per-weapon first-person screenshots and `TFMUZZLE` logs are in the evidence and approved by the
human, no `m_flash1` error, `TACTICAL_FORCE.md` updated; fork PR merged and tagged, hl PR bumps the gitlink.
