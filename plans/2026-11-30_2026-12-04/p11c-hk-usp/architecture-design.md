# P11c — HK USP (CS 1.6 behaviour) and the .45 ACP ammo type: architecture design

- **Task:** P11c (`plans/2026-11-30_2026-12-04/p11c-hk-usp/`). The requirement is in `description.txt` (an
  architect DRAFT; the product-owner owns it).
- **Feature ID:** proposed F11.3.
- **Depends on:** P11b → P11a. Reuses P10a and P10b unchanged. **Blocks:** P11d.
- **Status:** **ready.** No existing test is modified (new cases only).
- **Revision 2 (2026-11-28, human answers relayed by the coordinator):**
  - OQ-P1, P3 and P4: the defaults are approved.
  - OQ-P2: the fire sound is CS stock `usp_unsil-1.wav`, renamed to `sound/weapons/hk-usp/hk-usp.wav`
    (§4.1, §6.1).
  - New: a data-driven `.45 ACP` ammo type with a fixed ID and an `ammo_45acp` pickup (§4.8).
  - OQ-P5: resolved, personal/home use (§12).
- **Author:** architect agent, 2026-11-28. No production code was written. Sources: `game/primext` at `tf-base-9`,
  the addon folder (read-only), the CS and HL installs (read-only), and [RGD] / [CSC] (pins in
  `../architecture.md`).

## 1. Goal

Add `weapon_hkusp`: a semi-automatic secondary pistol whose fire, reload, draw, damage, recoil and spread
follow the CS 1.6 unsilenced USP. It fires the new data-driven `.45 ACP` ammo type (`45acp`), which also has
an `ammo_45acp` pickup. It uses the addon's model, renamed into `models/weapons/hk-usp/` by a hash-checked
dev-install step.

**Why the ammo type is part of P11c and not a separate task:**
- the USP cannot be built or tested without its ammo: `ItemInfo::pszAmmo1`, the spawn reserve, the HUD ammo
  counter and reloads;
- a separate task would either block P11c or force a temporary ammo type that is then migrated;
- the ammo work is small and pure data: one table, the fixed-ID registry, one pickup entity and two asset rows.

Its acceptance criteria are kept separate in `description.txt` (criteria 13-17), so it can be reviewed on its
own.

## 2. Asset findings (inspected read-only on 2026-11-28)

### 2.1 What the addon is

- `01_usp_compact\czero_addon\` holds `Models\{v,p,w}_p228.mdl`, `Sound\Weapons\p228-1.wav`, `"p228-2 .wav"`
  (sic, with a space), `Sound\Weapons\CustomOffensive\usp_compact\{clipin,clipout,draw,slideback,sliderelease}.wav`,
  `Sound\Weapons\CustomOffensive\movement{1,3}.wav` and `GFX\VGUI\p228.tga`.
- A `Silencer [Optional]\` copy exists. **It is not used** (the requirement is no silencer).
- **No licence file.** `readme.jpg` (an image) says "USP Compact", "Replace P228", gives drag-and-drop install
  steps for CS/CZ, and lists credits: Bullet_head (model), Millenia (textures), **Hidden Path Entertainment
  (animations)**, **Ritual Entertainment (arm model)**, Yamantaka, ViperL33T, FunnkyHD and Tenryuu. Released
  08/12/20. `render.jpg` adds "CS:GO animations", "Czero hand model". There is no grant of redistribution, and
  the content derives from Valve-owned assets. **Dev installs only; never committed** (OQ-P5: resolved as
  personal/home use).

### 2.2 Which animation set: **P228**, not USP

Sequences were read from the MDL headers (studio v10) with a read-only inspector:

| # | addon `v_p228.mdl` | CS `v_p228.mdl` | CS `v_usp.mdl` (first 8 of 16) |
|---|---|---|---|
| 0 | idle (1 frame) | idle1 | idle |
| 1 | shoot1 (0.40 s, muzzle 5001 "24") | shoot1 | shoot1 |
| 2 | shoot2 | shoot2 | shoot2 |
| 3 | shoot3 | shoot3 | shoot3 |
| 4 | shoot_empty | shoot_empty | shootlast |
| 5 | reload (2.71 s; clipout f11, clipin f24, slideback f43, sliderelease f49) | reload (2.74 s) | reload |
| 6 | draw (1.00 s; draw f0, slideback f7, sliderelease f13) | draw (1.03 s) | draw |
| 7 | **inspect** (6.43 s, extra) | — | add_silencer |
| 8-15 | — | — | idle_unsil ... detach_silencer |

**Result: the addon follows the CS P228 set and order (0-6), plus an extra `inspect` at 7.**
- CS's own USP has 16 sequences: a silenced set 0-7 (with `add_silencer`) and an `_unsil` set 8-15 (with
  `detach_silencer`). The P228 set has no silencer sequences, which fits "no silencer".
- Indices 0-6 match the CS USP's *unsilenced* roles one for one: idle, shoot1-3, last shot, reload, draw.
- Bodyparts: `Hands`, `Weapon` (one model each, body 0). Two attachments; the muzzle flash uses attachment 0.
- `p_p228.mdl`: 13 bones, one `idle` sequence. `w_p228.mdl`: 1 bone, one `idle` sequence.

### 2.3 Renaming is safe

- Textures are **embedded**: v 6, p 5, w 5, all with texture data in the file. There is no `T.mdl`.
- There is one sequence group, `default`, with an empty file name, so there is no `01.mdl`.
- The only file names stored inside are:
  - the header label (`v_p228.mdl` etc.), which the engine does not use for loading;
  - the texture names (`1.bmp`...`5.bmp`, `handfinal256.bmp`, embedded);
  - the event sound paths (§2.4).

  Renaming the files breaks nothing.
- PrimeXT material keys become `v_hk-usp/<texture>`, unique per weapon.

### 2.4 Sounds baked into the model (conflict C1)

- The `v_` events play `weapons/CustomOffensive/usp_compact/{clipout,clipin,slideback,sliderelease,draw}.wav`
  through client event 5004 (`client/entity.cpp:417`). These five files are copied to that baked path.
- `inspect` plays `weapons/CustomOffensive/movement{1,3}.wav`. It is unused, so those files are not imported.
- **No clash with the fire sound:**
  - `weapons/hk-usp/hk-usp.wav` lives in another folder;
  - it is played by the fire event code, not by the model;
  - the model has no event that refers to `hk-usp`.

### 2.5 Ammo pickup model: CS has no dedicated `.45` model

- The CS install has no `w_45acp`-style model; its ammo models are `w_9mmclip.mdl`, `w_9mmarclip.mdl` and
  `w_crossbow_clip.mdl`, from the Half-Life base. In CS, the `ammo_45acp` entity uses the Half-Life
  `models/w_9mmclip.mdl` ([RGD] `ammo.cpp`; the developer confirms the line).
- `w_9mmclip.mdl` has **0 embedded textures**. Its textures are in the companion `w_9mmclipt.mdl`.
- FWGS finds the companion from the **loaded path**: strip `.mdl` and append `T.mdl`
  (`engine/common/mod_studio.c:947-956`). Nothing inside the file refers to the companion by name.
- So the pair is renamed **together**, to `models/ammo/45acp/w_45acp.mdl` + `w_45acpT.mdl`. Use an upper-case
  `T`, exactly as the engine appends it, so the name also matches on case-sensitive file systems.
- The files are byte-identical in the HL install (`D:\Games\valve`) and the CS install's `valve` folder. The
  import reads them from `%HL_ROOT%\valve\models\`.

## 3. CS 1.6 USP and .45 ACP reference values (unsilenced) and their source

From [RGD] `wpn_usp.cpp`, `weapons.h`, `player.cpp` and `ammo.cpp`, and [CSC] `ev_cs16.cpp`. **The developer
re-checks every number against the pinned files and cites `[RGD] file:line` in code. If a number differs,
[RGD] wins and this table is corrected in the PR.**

| Quantity | CS value | TF use |
|---|---|---|
| Damage | `USP_DAMAGE` 34 (silenced 30: unused) | `tf_ballistics` base damage |
| Range modifier | `USP_RANGE_MODIFER` 0.79; `damage = int(34 · 0.79^(d/500))` per hit (FireBullets3) | `tf_ballistics` |
| Distance / penetration | 4096 / 1 (penetration 1 = stops at the first surface) | `tf_ballistics`; no penetration code needed |
| Spread (unsilenced) | air `1.2·(1−acc)`, moving `0.225·(1−acc)`, ducking `0.08·(1−acc)`, standing `0.1·(1−acc)` | P10a `Tier` |
| Accuracy | deploy and reload `acc = 0.92`; per shot `acc −= (0.3 − Δt)·0.275`, clamped to [0.6, 0.92] | P10a Pistol: accMin 0.6, accMax 0.92, window 0.3, rate 0.275 |
| Fire cycle | `flCycleTime 0.225 − 0.075` = **0.15 s**; semi-auto (`++m_iShotsFired > 1 → return`) | `m_fTriggerLatched` (§5.2) |
| Recoil | `punchangle.x −= 2` per shot; decays in pmove `PM_DropPunchAngle` | `AddPlayerPunchangle( -2, 0, 0 )`. HL's `PM_DropPunchAngle` uses the same formula |
| Magazine | `USP_MAX_CLIP` 12 | `ItemInfo::iMaxClip` |
| Ammo type | `.45ACP`, `MAX_AMMO_45ACP` 100, `AMMO_45ACP_BUY` 12 per box, ammo entity `ammo_45acp` | `tf_ammo` row (§4.8) |
| Reload | `USP_RELOAD_TIME` 2.7 s; sets `acc = 0.92` | `DefaultReload( 12, HKUSP_RELOAD, 2.7 )`; P10a resets accuracy on reload |
| Deploy | `DefaultDeploy(..., "onehanded")`; CS base: next attack +0.75 s, idle +1.5 s | override the HL 0.5 s with 0.75 s |
| Idle | after a shot +2.0 s; then `USP_UNSIL_IDLE` every 60 s | `WeaponIdle` |
| Empty | `PlayEmptySound()` (CS `weapons/dryfire_pistol.wav`), +0.2 s | per-weapon empty sound |
| Fire sound | [CSC] `EV_FireUSP`: `weapons/usp_unsil-1.wav`; volume, attenuation and pitch as in [CSC] | the same file, imported as `sound/weapons/hk-usp/hk-usp.wav` (OQ-P2) |
| Shoot animation | clip > 0 after the shot: random of shoot1..3; last round: last-shot sequence | §5.1 |
| Player hitgroups | [RGD] `player.cpp` `TraceAttack`: head ×4, chest ×1, stomach ×1.25, arms ×1, legs ×0.75 | `tf_ballistics::PlayerHitgroupMultiplier` (OQ-P3, approved) |
| Autoaim | none in CS | `fUseAutoAim = false` |
| Max speed | `USP_MAX_SPEED` 250 | out of scope (HL speed kept); P10a's `kRunRef` is already 250 |

### 3.1 Mapping onto the P10a accuracy model

The USP is a **Pistol** archetype profile with one bullet mode (secondary tier = primary):

```
constexpr Profile kUSP = { ProfileKind::Pistol,
    { 1.2f, 0.225f, 0.08f, 0.1f },   // primary: air, move, duck, stand   [RGD] wpn_usp.cpp PrimaryAttack (unsilenced)
    { 1.2f, 0.225f, 0.08f, 0.1f },   // secondary = primary (no secondary fire)
    0.6f, 0.92f, 0.3f, 0.275f,       // accMin accMax window rate         [RGD] wpn_usp.cpp USPFire
    0,0,0,0,0,0, "USP" };
// kRegistry: { WEAPON_HKUSP, &kUSP }
```

- The model computes `spread = tier · (1 − accNext)`, with `accNext = clamp(acc + 0.275·age, 0.6, 0.92)`.
- After a shot it stores `accNext − 0.3·0.275`. That equals CS's `acc −= (0.3 − Δt)·0.275` with the clamp.
- The tier follows P10a's rules (air > moving > ducking > standing; walking blended up to 250 u/s).
- Deviations D1-D4 apply unchanged.

| State | Resting (acc 0.92) | Maximum (acc 0.60) |
|---|---|---|
| standing | **0.0080** (0.46°) | 0.0400 |
| ducking | 0.0064 | 0.0320 |
| moving (full) | 0.0180 | 0.0900 |
| air | 0.0960 | 0.4800 |

Sustained fire at the fastest CS rate (one press every 0.15 s), standing:
- spreads per shot: 0.0080, 0.0121, 0.0162, 0.0203, 0.0244, 0.0285, 0.0326, 0.0367, then **0.0400 from the
  9th shot**;
- full recovery from the minimum takes **1.464 s** after the last shot (CS: 0.3 + 0.32/0.275).

## 4. Module design

### 4.1 Asset path convention: `game_shared/weapons/tf_weapon_assets.h` (new)

```cpp
#define TF_WEAPON_MODEL( code, prefix )  "models/weapons/" code "/" prefix "_" code ".mdl"
#define TF_WEAPON_FIRE_SOUND( code )     "weapons/" code "/" code ".wav"            // main fire sound: sound/weapons/<code>/<code>.wav
#define TF_WEAPON_SOUND( code, role )    "weapons/" code "/" role "_" code ".wav"   // every other weapon sound
#define TF_WEAPON_SPRITE( code, role )   "weapons/" code "/" role "_" code          // as written in sprites/weapon_*.txt
#define TF_WEAPON_EVENT( classcode )     "events/" classcode ".sc"
#define TF_AMMO_MODEL( ammo )            "models/ammo/" ammo "/w_" ammo ".mdl"
#define TF_AMMO_SPRITE( ammo )           "ammo/" ammo "/hud_" ammo                  // as written in sprites/weapon_*.txt
```

- These are string literals with static storage.
- Sound macros omit the `sound/` prefix, because the engine adds `DEFAULT_SOUNDPATH "sound/"`. The human wrote
  "sounds/weapons/hk-usp"; the folder is `sound/` (singular), because that is the only one the engine reads.

### 4.2 Weapon context: `game_shared/weapons/hk_usp.{h,cpp}` (new)

```cpp
#define WEAPON_HKUSP          16          // CS 1.6 WEAPON_USP id; HL ids 1-15 are not reused (P11a)
#define HKUSP_CODE            "hk-usp"
#define HKUSP_CLASSNAME       weapon_hkusp
#define HKUSP_MAX_CLIP        12
#define HKUSP_DEFAULT_GIVE    12
#define HKUSP_AMMO            "45acp"      // a tf_ammo name; max carry comes from the ammo table, not the weapon
#define HKUSP_WEIGHT          5            // CS USP_WEIGHT
#define HKUSP_CYCLE_TIME      0.15f        // CS 0.225 - 0.075
#define HKUSP_RELOAD_TIME     2.7f
#define HKUSP_DEPLOY_DELAY    0.75f

enum hkusp_e {                 // order = the addon v_ model (CS P228 set), checked in §2.2
    HKUSP_IDLE = 0,
    HKUSP_SHOOT1, HKUSP_SHOOT2, HKUSP_SHOOT3,
    HKUSP_SHOOT_EMPTY,         // last round (CS USP "shootlast_unsil")
    HKUSP_RELOAD,
    HKUSP_DRAW,
    HKUSP_INSPECT              // present in the model, never played (OQ-P4, approved)
};

class CHKUSPWeaponContext : public CBaseWeaponContext {
public:
    CHKUSPWeaponContext( std::unique_ptr<IWeaponLayer> &&layer );
    int  iItemSlot() override { return 2; }          // server item-list index (as Glock); the HUD slot is ItemInfo::iSlot = 1 (key 2)
    int  GetItemInfo( ItemInfo *p ) const override;  // slot 1, position 0, pszAmmo1 "45acp", iMaxAmmo1 = tf_ammo::ByName("45acp")->maxCarry, clip 12, weight 5, flags 0
    bool Deploy() override;          // DefaultDeploy(v, p, HKUSP_DRAW, "onehanded"); then next attack +0.75
    void PrimaryAttack() override;   // §5.1
    void SecondaryAttack() override {}  // no silencer, no secondary fire
    void Reload() override;          // DefaultReload(12, HKUSP_RELOAD, 2.7)
    void WeaponIdle() override;      // §5.3
    bool IsSemiAuto() const override { return true; }
    const char *EmptySound() const override;   // TF_WEAPON_SOUND("hk-usp", "dryfire")
    uint16_t m_usFireHKUSP;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CHKUSPWeaponContext> { static constexpr int32_t value = WEAPON_HKUSP; };
```

There is no `Holster` override: the base holster is instant (criterion 3d).

### 4.3 Base context additions: `game_shared/weapon_context.{h,cpp}`

```cpp
virtual bool IsSemiAuto() const { return false; }
virtual const char *EmptySound() const { return "weapons/357_cock1.wav"; }  // today's default
int m_fTriggerLatched;   // semi-auto: 1 after a shot (or a dry click) until IN_ATTACK is released
```

- `ItemPostFrame`: when `!CheckPlayerButtonFlag( IN_ATTACK )`, set `m_fTriggerLatched = 0`, next to the
  existing `m_flLastFireTime` reset (`weapon_context.cpp:88-91`). In the primary-attack branch, if
  `IsSemiAuto() && m_fTriggerLatched`, do not call `PrimaryAttack`.
- `PlayEmptySound` uses `EmptySound()` on both sides (`weapon_context.cpp:309-320`).
- **Networking:** `m_fTriggerLatched` → `weapon_data_t.iuser2` for `IsSemiAuto()` weapons, in `GetWeaponData`
  (`server/client.cpp`) and in `Read/WriteWeaponSpecificData` (client). `iuser2` is already in `delta.lst`.

### 4.4 Ballistics: `game_shared/weapons/tf_ballistics.{h,cpp}` (new)

```cpp
namespace tf_ballistics {
struct BulletDef { int bulletType; int baseDamage; float rangeModifier; float maxDistance; const char *csName; };
const BulletDef *GetBulletDef( int bulletType );        // nullptr -> legacy HL damage path (NPC/other bullets)
int   DamageAtDistance( const BulletDef &d, float distance ); // int( base * pow( rangeModifier, distance / 500 ) ), CS truncation; distance < 0 -> 0
float PlayerHitgroupMultiplier( int hitgroup );          // CS: HEAD 4, CHEST 1, STOMACH 1.25, L/R ARM 1, L/R LEG 0.75, GENERIC/other 1
}
```

- `item_info.h`: add `BULLET_PLAYER_45ACP`, appended to the `Bullet` enum.
- Table row: `{ BULLET_PLAYER_45ACP, 34, 0.79f, 4096.0f, "USP .45 ACP" }`. The bullet stays separate from the
  ammo type: CS gives each weapon its own damage and range for a shared ammo type, so a future .45 weapon gets
  its own `BulletDef`.
- `CServerWeaponLayerImpl::FireBullets` (`server_weapon_layer_impl.cpp:134-205`): when `GetBulletDef` is not
  null, damage = `DamageAtDistance( def, tr.flFraction * distance )`, type `DMG_BULLET | DMG_NEVERGIB`.
- `CBasePlayer::TraceAttack` (`player.cpp:280-315`): the hitgroup factors come from
  `PlayerHitgroupMultiplier` for every bullet hitting a player (OQ-P3, approved). NPC hitgroups are unchanged.

### 4.5 Loadout: `game_shared/weapons/tf_loadout.{h,cpp}` (new; P11d extends it)

```cpp
namespace tf_loadout {
struct LoadoutItem { const char *classname; const char *ammoName; int reserveAmmo; };
const LoadoutItem *DefaultLoadout( int &count );   // { "weapon_hkusp", "45acp", 24 }   (OQ-P1, approved)
}
```

- `TF_GiveDefaultLoadout( CBasePlayer * )` (`server/player.cpp`) gives each item, then
  `GiveAmmo( reserveAmmo, ammoName, tf_ammo::ByName( ammoName )->maxCarry )`.
- It is called from `CHalfLifeRules::PlayerSpawn` (after `game_player_equip`) and
  `CHalfLifeMultiplay::PlayerSpawn`. In MP it is always called, even when a `game_player_equip` exists.
- SP: `PlayerSpawn` runs on a new game, not on changelevel or restore, so the loadout is not given twice.
- Impulse 101: `weapon_hkusp`, then `45acp` up to its maximum, plus one `ammo_45acp`.

### 4.6 Server entity: `server/weapons/weapon_hkusp.{h,cpp}` (new)

- `CHKUSP : CBasePlayerWeapon` follows the pattern of `weapon_glock.cpp`:
  `LINK_ENTITY_TO_CLASS( weapon_hkusp, CHKUSP )`.
- `Spawn`: `SET_MODEL( TF_WEAPON_MODEL( HKUSP_CODE, "w" ) )`, then `FallInit`.
- `Precache`:
  - the three models;
  - `models/shell.mdl` (Half-Life base);
  - `TF_WEAPON_FIRE_SOUND( "hk-usp" )` and `TF_WEAPON_SOUND( "hk-usp", "dryfire" )`;
  - the five baked `weapons/CustomOffensive/usp_compact/*.wav`.
- `W_Precache`: `UTIL_PrecacheOtherWeapon( "weapon_hkusp" )`, after `tf_ammo` registration (§4.8).
- `GetWeaponContext` (client): a `WEAPON_HKUSP` case.

### 4.7 Client event: `client/events/hkusp_fire_event.{h,cpp}` (new), hooked as `events/hkusp.sc`

- Local player: `SpawnMuzzleflash()` and `EV_WeaponAnimation( iparam1, 2 )`. The animation is chosen by the
  context (§5.1) and passed in `iparam1`, so the server and the client agree.
- Shell: `models/shell.mdl` (HL), with the Glock event's ejection offsets.
- `FireBullet( ..., BULLET_PLAYER_45ACP )` for decals.
- `EV_PlaySound( CHAN_WEAPON, TF_WEAPON_FIRE_SOUND( "hk-usp" ), <volume>, ATTN_NORM, 0, <pitch> )`, with the
  volume and pitch copied from [CSC] `EV_FireUSP`, unsilenced branch.

### 4.8 Ammo types as data: `game_shared/weapons/tf_ammo.{h,cpp}` (new) and `ammo_45acp`

```cpp
namespace tf_ammo {
constexpr int kFirstTFAmmoId = 16;   // HL's dynamic ammo IDs 1-12 are never reused (same rule as weapon IDs)
struct AmmoType {
    int         id;            // fixed index into AmmoInfoArray / m_rgAmmo (< MAX_AMMO_SLOTS = 32)
    const char *name;          // "45acp": the key used by ItemInfo::pszAmmo1, GiveAmmo, weaponbox packing
    const char *displayName;   // ".45 ACP": console and log messages (HL's HUD shows icons, not names)
    int         maxCarry;      // 100
    const char *pickupClass;   // "ammo_45acp"
    int         pickupAmount;  // 12 (CS AMMO_45ACP_BUY)
    const char *pickupModel;   // TF_AMMO_MODEL("45acp")
    const char *pickupSound;   // "items/9mmclip1.wav" (Half-Life base, read in place)
    const char *hudIcon;       // TF_AMMO_SPRITE("45acp"), the 24x24 icon at 0,0 of hud_45acp.spr
    const char *csName;        // "45ACP"
};
const AmmoType *ByName( const char *name );   // case-insensitive; nullptr if unknown
const AmmoType *ById( int id );               // nullptr if not a TF ammo ID
int  Count();
const AmmoType &At( int index );
}
// row: { 16, "45acp", ".45 ACP", 100, "ammo_45acp", 12, TF_AMMO_MODEL("45acp"), "items/9mmclip1.wav", TF_AMMO_SPRITE("45acp"), "45ACP" }
```

- **Fixed-ID registry (server):**
  - `W_Precache` first calls a new `RegisterTFAmmoTypes()`. It fills
    `CBaseWeaponContext::AmmoInfoArray[ row.id ] = { row.name, row.id }` for every row.
  - `AddAmmoNameToAmmoRegistry` (`weapons.cpp:236-256`, today's dynamic `giAmmoIndex++`) becomes a check
    only. If a weapon's `pszAmmo1/2` is not in `tf_ammo`, it logs
    `ALERT( at_error, "weapon %s uses unknown ammo %s\n" )` and the weapon gets ammo index -1. It never assigns
    an ID.
  - `CBasePlayer::GetAmmoIndex` and `MaxAmmoCarry( name )` read the table (`ByName`), not the weapon list, so
    weapons that share an ammo type agree on one maximum.
- **The client needs no table for IDs.** It receives the index from the server: `WeaponList` writes
  `GetAmmoIndex( pszAmmo1 )` (`player.cpp:4582`), and prediction reads `vuser4.x`
  (`weapon_predicting_context.cpp:197`). The client includes `tf_ammo` only for the self-test.
- **HUD:**
  - the ammo counter and the pickup-history icon come from the weapon's HUD list. The `ammo` row of
    `sprites/weapon_hkusp.txt` points at `ammo/45acp/hud_45acp` (24x24 at 0,0);
  - the `displayName` ".45 ACP" appears in the impulse-101 and `ammo_45acp` pickup console messages
    (`developer 1`), and is there for a future buy menu;
  - HL's HUD itself shows icons, not ammo names.
- **Pickup entity:** `server/entities/ammo_45acp.{h,cpp}` (new). `CAmmo45ACP : CBasePlayerAmmo` follows the
  existing `CBasePlayerAmmo` pattern of the deleted HL ammo classes. `LINK_ENTITY_TO_CLASS( ammo_45acp, ... )`.
  - `Spawn`: `SET_MODEL( pickupModel )`.
  - `Precache`: the model and `pickupSound`.
  - `AddAmmo`: `GiveAmmo( pickupAmount, name, maxCarry )`. If anything was given, play the sound and return
    TRUE; at max carry it returns FALSE and the box stays.
  - A future ammo type adds one table row and one 15-line entity, or a generic `CTFAmmo` keyed by classname.
    That is a refactor for when the second type arrives; it is not built now.
- **Not on the P11a filter list** (the self-test asserts this).
- **Dropped-weapon ammo (P11d):** `CWeaponBox::PackAmmo( MAKE_STRING( "45acp" ), n )` and `Touch` →
  `GiveAmmo( n, "45acp", MaxAmmoCarry( "45acp" ) )` already work by name. With the table they resolve to ID 16
  and max 100. P11d §3 describes how much ammo is packed.
- **Assets:** the pickup model pair comes from `%HL_ROOT%\valve\models\w_9mmclip{,t}.mdl`, renamed (§2.5,
  §6.1). The HUD icon is CS `640hud7.spr` (the `.45` icon is at 96,72) → `sprites/ammo/45acp/hud_45acp.spr`.
  The `.txt` row keeps the CS coordinates `96 72 24 24`; the file is copied whole, not cropped.

## 5. Behaviour (shared context)

### 5.1 `PrimaryAttack`

1. If `m_iClip <= 0`: when `m_fFireOnEmpty`, call `PlayEmptySound()`, set the next attack to +0.2 and set
   `m_fTriggerLatched = 1` (one click per press, as in CS). Return. Accuracy is unchanged (P10a D3).
2. Set `m_fTriggerLatched = 1` and do `m_iClip--`.
3. `anim = m_iClip > 0 ? HKUSP_SHOOT1 + GetRandomInt( seed, 0, 2 ) : HKUSP_SHOOT_EMPTY`, then
   `SendWeaponAnim( anim )`.
4. Server only: `SetAnimation( PLAYER_ATTACK1 )`, the muzzle-flash effect, and weapon volume and flash as in
   [RGD].
5. `spread = ConsumeShotSpread( FireMode::Primary )`. Then
   `dir = FireBullets( 1, src, aim, 4096, spread, BULLET_PLAYER_45ACP, seed )` with no autoaim, then
   `NoteShotResult( dir )`.
6. `m_flNextPrimaryAttack = GetNextPrimaryAttackDelay( 0.15 )`; `m_flNextSecondaryAttack` gets the same value.
7. Play back the event: fparam1/2 = dir, iparam1 = anim, bparam1 = (clip == 0).
8. `AddPlayerPunchangle( -2, 0, 0 )`, and the next idle at +2.0 s.

### 5.2 Semi-auto

See §4.3. Holding the trigger fires once. Firing again needs a new press, even after the 0.15 s cycle.

### 5.3 Idle, reload, draw

- `WeaponIdle`: `ResetEmptySound()`. If the idle time has passed and `m_iClip != 0`, play `HKUSP_IDLE` and set
  the next idle to +60 s (CS).
- `Reload`: when the magazine is not full and reserve `45acp` exists, `DefaultReload( 12, HKUSP_RELOAD, 2.7 )`.
  Base `ItemPostFrame` auto-reloads on empty, as in CS.
- `Deploy`: the draw animation (with the model's draw sounds); the first shot is possible after 0.75 s.

## 6. Dev assets: how the files reach a dev install without being committed

### 6.1 New script `scripts\import-dev-assets.bat [x64]` (in `hl`)

- **Reads** (read-only) from three folders given by env vars (§7). **Writes only** under
  `dist\<arch>\tactical-force\`. It never writes to, renames in or deletes from the source folders.
- Each row is copied **and renamed** only if its SHA-256 (`certutil -hashfile <file> SHA256`) matches the pinned
  value.
- Exit codes: 0 when everything is copied; 6 if any file had a hash mismatch (that file is skipped with a
  message); 7 if a source is missing; 1 on a usage error.
- It runs no file from the source folders and passes paths as arguments only.

| Source | Destination under `dist\x64\tactical-force\` | SHA-256 |
|---|---|---|
| `%TF_USP_ADDON_DIR%\Models\v_p228.mdl` | `models\weapons\hk-usp\v_hk-usp.mdl` | `e6733ec53ed5e5ff1c7d926ffabaab783e867295c72a7782d1149a00895b8f68` |
| `%TF_USP_ADDON_DIR%\Models\p_p228.mdl` | `models\weapons\hk-usp\p_hk-usp.mdl` | `17860df959a08b88d23ab5f7453214a8b0e5ec9c35b4b9c69e6b51f781186a13` |
| `%TF_USP_ADDON_DIR%\Models\w_p228.mdl` | `models\weapons\hk-usp\w_hk-usp.mdl` | `a91164faf458d2b57ae787b0b6a8e8ad82ff4b8eaa47cb61cb77826f7de5d476` |
| `%TF_USP_ADDON_DIR%\Sound\Weapons\CustomOffensive\usp_compact\clipin.wav` | `sound\weapons\CustomOffensive\usp_compact\clipin.wav` (baked path, C1) | `1ac308714470746ccaee9010701c4f9dddfc3466d34498c3b5779dc83e48b732` |
| `...\usp_compact\clipout.wav` | same folder | `867bca580935fe1f66e785a70c7ae94471dbfef07b79db20148234f7585eca67` |
| `...\usp_compact\draw.wav` | same folder | `1c275ebae5b11433df78cbbaedf5c4b274bb0a66be4261395317b2ec67c6ab0a` |
| `...\usp_compact\slideback.wav` | same folder | `138a1df61ea10625ec0657c8d620a0294c61172fa939cd19ecaa306fd4f9e3fa` |
| `...\usp_compact\sliderelease.wav` | same folder | `664ba8a12e2994f13ff0c00fef0208feb87811338195e83f013b0c0c7f7de01d` |
| `%CS_ROOT%\cstrike\sound\weapons\usp_unsil-1.wav` (OQ-P2) | `sound\weapons\hk-usp\hk-usp.wav` | `c749fc16506ab7ccc14440a684950d294bd8b5600b177c0e38d045bf9359b1a8` |
| `%CS_ROOT%\cstrike\sound\weapons\dryfire_pistol.wav` | `sound\weapons\hk-usp\dryfire_hk-usp.wav` | `343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d` |
| `%CS_ROOT%\cstrike\sprites\640hud1.spr` (USP select icon at 0,90 170x45) | `sprites\weapons\hk-usp\select_hk-usp.spr` | `1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed` |
| `%CS_ROOT%\cstrike\sprites\640hud4.spr` (highlighted icon) | `sprites\weapons\hk-usp\select-active_hk-usp.spr` | `17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d` |
| `%CS_ROOT%\cstrike\sprites\640hud7.spr` (.45 ammo icon at 96,72 24x24) | `sprites\ammo\45acp\hud_45acp.spr` | `41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916` |
| `%HL_ROOT%\valve\models\w_9mmclip.mdl` | `models\ammo\45acp\w_45acp.mdl` | `2afde7ef1e3d987d203f517715dedc482768cc666c964a617990326734ee00e1` |
| `%HL_ROOT%\valve\models\w_9mmclipt.mdl` | `models\ammo\45acp\w_45acpT.mdl` (renamed with its model, §2.5) | `18ce87d7f1e23f69f479a99a2e5c49ee5ea95e2712ade3b4c6496fbc172bae3d` |

Fifteen files in total. The addon's `p228-1.wav` is **not** imported (OQ-P2 chose the CS stock sound). There
was no reason against `usp_unsil-1.wav`: it is the exact CS 1.6 unsilenced USP sound, and it needs no model
change.

### 6.2 Hooks and committed files

- `scripts\build-game.bat`: at the end, `call "%~dp0import-dev-assets.bat" %ARCH%`. A non-zero exit prints
  `WARNING: dev assets not imported (see scripts\import-dev-assets.bat)` and **does not fail** the build.
- `scripts\run.bat`: if `models\weapons\hk-usp\v_hk-usp.mdl` is missing, print the same warning, then start.
- Committed (our own text, not Valve content):
  - `content/tactical-force/sprites/weapon_hkusp.txt`, a 10-line HUD list:
    - `weapon` → `weapons/hk-usp/select_hk-usp 0 90 170 45`;
    - `weapon_s` → `weapons/hk-usp/select-active_hk-usp 0 90 170 45`;
    - `ammo` → `ammo/45acp/hud_45acp 96 72 24 24`;
    - the 320 rows reuse the 640 sprites; `crosshair` and `autoaim` use HL's `crosshairs`.
  - `content/tactical-force/events/hkusp.sc`: a one-line comment placeholder. MP clients validate event
    resources (`engine/server/sv_init.c:228`).
- `.gitignore` (in `hl`) gets a guard block:
  ```
  # Third-party / Valve-derived assets: dev installs only, via scripts\import-dev-assets.bat. Never commit.
  /content/tactical-force/models/weapons/
  /content/tactical-force/models/ammo/
  /content/tactical-force/sound/weapons/
  /content/tactical-force/sprites/weapons/
  /content/tactical-force/sprites/ammo/
  ```
  `dist\` is already ignored.

### 6.3 Without the assets (criterion 11)

- FWGS loads a missing model without crashing the server (`sv_game.c:1268-1292`) but marks it
  `RES_FATALIFMISSING`. E11 checks what a listen-server client does.
- If it `Host_Error`s, the developer prefixes the USP and ammo model precaches with `!`. That is FWGS's
  optional precache (`sv_game.c:1280-1284`).

## 7. Environment variables (read only by `scripts\import-dev-assets.bat`)

| Name | Purpose | Required | Default | Example | Bound / validated |
|---|---|---|---|---|---|
| `TF_USP_ADDON_DIR` (new) | the addon's `czero_addon` folder (the unsilenced version) | optional | `%USERPROFILE%\Downloads\01_usp_compact\czero_addon` | `D:\assets\01_usp_compact\czero_addon` | `if not exist` → exit 7 with a message; per-file SHA-256 check |
| `CS_ROOT` (new) | a Counter-Strike install; its `cstrike` folder is read | optional | `C:\Games\Counter-Strike Half-Life Edition` | `D:\Games\CS16` | same |
| `HL_ROOT` (existing, `run.bat`) | the Half-Life install; its `valve\models` is read for the ammo model | optional | `D:\Games` | `D:\Games` | same |

None is a secret. The two new ones go in the README "Environment Variables" table; `HL_ROOT`'s row gains "also
read by `import-dev-assets.bat`".

## 8. Contract summary (signatures only)

- The types in §4.1-§4.8. `IWeaponLayer` is unchanged.
- `weapon_data_t`: `fuser1`, `iuser1`, `fuser4` (P10a); `iuser2` = the trigger latch.
- The `tf_accuracy` registry gets `{ WEAPON_HKUSP, &kUSP }`.
- `AmmoInfoArray[16] = { "45acp", 16 }`. `AddAmmoNameToAmmoRegistry` becomes a check only.

## 9. Files to create / change

Fork (`tf/p11c-hk-usp` from `tf-base-11`):

| Path | Change |
|---|---|
| `game_shared/weapons/tf_weapon_assets.h` | new |
| `game_shared/weapons/tf_ammo.{h,cpp}` | **new** (ammo table) |
| `game_shared/weapons/hk_usp.{h,cpp}` | new |
| `game_shared/weapons/tf_ballistics.{h,cpp}` | new |
| `game_shared/weapons/tf_loadout.{h,cpp}` | new (loadout part) |
| `game_shared/weapons/tf_accuracy.cpp` | `kUSP` + registry row |
| `game_shared/weapon_context.{h,cpp}` | `IsSemiAuto`, `EmptySound`, `m_fTriggerLatched` |
| `game_shared/item_info.h` | `BULLET_PLAYER_45ACP` |
| `server/weapons/weapon_hkusp.{h,cpp}` | new |
| `server/entities/ammo_45acp.{h,cpp}` | **new** |
| `server/weapons.cpp` | `RegisterTFAmmoTypes`, the `AddAmmoNameToAmmoRegistry` check, `MaxAmmoCarry` from the table, precache |
| `server/player.cpp` | `GetAmmoIndex` from the table, `TraceAttack` multipliers, `TF_GiveDefaultLoadout`, impulse 101 |
| `server/server_weapon_layer_impl.cpp` | ballistics path |
| `server/gamerules/singleplay_gamerules.cpp`, `multiplay_gamerules.cpp` | loadout on spawn |
| `server/client.cpp` | the `iuser2` latch in `GetWeaponData` |
| `client/weapon_predicting_context.cpp` | `WEAPON_HKUSP` case; `iuser2` read and write |
| `client/events/hkusp_fire_event.{h,cpp}`, `game_event_manager.{h,cpp}`, `client/CMakeLists.txt` | new event |
| `client/tf_accuracy_selftest.cpp` | new cases only (§10.1) |
| `client/tf_weapons_selftest.cpp` | new cases (§10.2); the file was created in P11a |
| `TACTICAL_FORCE.md` | the USP, the ammo table, the asset convention |

`hl` (`features/p11c-hk-usp`):
- `scripts/import-dev-assets.bat` (new), `scripts/build-game.bat`, `scripts/run.bat`;
- `content/tactical-force/sprites/weapon_hkusp.txt` (new), `content/tactical-force/events/hkusp.sc` (new);
- `.gitignore`;
- the README: the USP and ammo, the asset import, env vars, the accuracy profile list;
- the gitlink bump to `tf-base-12`, and `evidence/`.

## 10. Tests to define

**Existing tests that must change: none.** P11a's approved change to `tf_accuracy_selftest` is a
prerequisite. P11c only adds cases.

### 10.1 `tf_accuracy_selftest` (added cases)

- `GetProfile( WEAPON_HKUSP )` is a non-null Pistol named "USP"; IDs 0-15 and 17-31 → nullptr.
- The §3.1 resting and maximum cells for all four tiers (±1e-4).
- The 10-shot sequence at 0.15 s: 0.0080 ... 0.0400 from shot 9.
- Recovery: after a 9-shot burst, `NextSpread` at age 0.732 s is partial (between 0.008 and 0.040), and at
  1.464 s it is 0.0080 (±0.0001).
- Frame-rate independence with `AdvanceAge` steps of 1/30, 1/60, 1/144 and 1/1000 s (±0.001).

### 10.2 `tf_weapons_selftest` (added cases)

| Function | Cases |
|---|---|
| `tf_ammo::ByName` | `"45acp"` and `"45ACP"` → id 16, max 100, pickup 12, `ammo_45acp`, display ".45 ACP"; `"9mm"`, `"buckshot"`, `""`, `nullptr` → nullptr |
| `tf_ammo::ById` | 16 → `45acp`; 0, 1..12 (old HL range), 15, 17, 32, -1 → nullptr |
| table integrity | every `id` is in [16, 32); IDs and names are unique; every `pickupClass` starts with `ammo_` and is **not** on the P11a filter list; every `maxCarry` > 0 |
| `GetBulletDef` | 45ACP non-null with 34 / 0.79 / 4096; `BULLET_PLAYER_9MM`, `BULLET_NONE`, -1, 999 → nullptr |
| `DamageAtDistance` | 0 → 34; 250 → 30; 500 → 26; 1000 → 21; 2000 → 13; 4096 → 4; a negative distance is treated as 0 (34) |
| `PlayerHitgroupMultiplier` | GENERIC 1, HEAD 4, CHEST 1, STOMACH 1.25, LEFTARM / RIGHTARM 1, LEFTLEG / RIGHTLEG 0.75, unknown 10 → 1 |
| `DefaultLoadout` | count 1; `weapon_hkusp`, `45acp`, 24; its ammo name resolves with `ByName` |
| path macros | `TF_WEAPON_MODEL("hk-usp","v")` → `models/weapons/hk-usp/v_hk-usp.mdl`; `TF_WEAPON_FIRE_SOUND("hk-usp")` → `weapons/hk-usp/hk-usp.wav`; `TF_AMMO_MODEL("45acp")` → `models/ammo/45acp/w_45acp.mdl`; `sizeof` < 64 (`MAX_QPATH`) for every USP and ammo path, including the `T.mdl` name |
| `hkusp_e` | `HKUSP_DRAW == 6`, `HKUSP_INSPECT == 7` (guards the order of §2.2) |
| filter | `tf_map_filter::Find( "weapon_hkusp" )` and `( "ammo_45acp" )` → nullptr |

### 10.3 Smoke evidence (logs in `evidence/`; screenshots in `.tools\p11c\`, not committed)

The method is as in P10a: `sv_cheats 1`, `sv_aim 0`, `tf_spread_log 1`, `tf_spread_debug 1`, 256 units from a
wall on de_crossfire.

| ID | Run | Pass condition (criterion) |
|---|---|---|
| E1 | build + `TF_DEV_TESTS` | clean x64 build |
| E2 | `tf_accuracy_selftest`, `tf_weapons_selftest` | all PASS |
| E3 | `scripts\import-dev-assets.bat x64` twice; then with one file changed in a scratch copy (`TF_USP_ADDON_DIR` pointed at it) | exit 0 and 15 files in place; then exit 6 and the changed file skipped; the source folders are unchanged (dir listing and hashes before and after) (2, 11) |
| E4 | SP `+map de_crossfire` | spawn with the USP: 12 / 24; key 2 selects it; draw animation and sounds; `+attack` held fires once; 13 presses empty the magazine, then one dry click per press; auto-reload 2.7 s; right mouse does nothing; inspect never plays; the fire sound is the imported `hk-usp.wav` (`s_show 1`) (1, 3, 4, 5, 9) |
| E5 | clicks scripted at 0.15 s and at 0.1 s | the shot interval is never below 0.15 s (3a) |
| E6 | P10a's E3/E4 runs for the USP: first shots standing, ducking, walking, running, airborne; a 12-shot burst at 0.15 s; recovery pauses of 0.73 s and 1.5 s | logged spreads equal §3.1 (±0.001); recovery is partial, then resting (8) |
| E7 | a second client stands at 100, 500, 1000 and 2000 units; body, head and leg hits; `TakeDamage` amounts logged with `developer 2` | body 34/26/21/13; head ×4; legs ×0.75; stomach ×1.25 (6) |
| E8 | `punchangle.x` logged per shot | −2 per shot, decaying as before (7) |
| E9 | listen server + second client, the second client firing with `cl_lw 1`, then `cl_lw 0` | predicted and server `TFSPREAD` lines match (±0.001); no double shots in the client log (10, 12) |
| E10 | `thirdperson`; `give weapon_hkusp` on the floor | `p_hk-usp` in hand ("onehanded" animations); `w_hk-usp` on the floor (2) |
| E11 | rename `dist\...\models\weapons\hk-usp` and `models\ammo\45acp` away; start SP and the listen server | no `Host_Error` (or the `!` fallback of §6.3 is applied and noted); `run.bat` prints its warning (11) |
| E12 | after E4 | `cache\weapons\hk-usp\v_hk-usp.tbn` exists, or its absence is logged as harmless |
| E13 | `give ammo_45acp` at 24 reserve; again at 100; HUD check | 24 → 36 with the pickup sound; at 100 nothing is taken and the box stays; the HUD ammo counter shows the `.45` icon from `hud_45acp.spr`; the pickup history shows the icon (14, 15, 16) |
| E14 | `+map` with an `ammo_45acp` placed via `ent_create ammo_45acp`, viewed in the world | the `w_45acp` model is textured (the T-file was found after the rename) (15) |
| E15 | `developer 2` at map start | `AmmoInfoArray` dump line (added for the log): `45acp` at index 16; no `unknown ammo` error (13, 17) |

## 11. Risks

- **R1 — Third-person model:** `p_hk-usp` was made for CS player models. Bone merge by name with HL's
  `player.mdl` (`gl_studio_draw.cpp:2395-2410`) may misplace it. E10 checks. A fix would be a follow-up.
- **R2 — Muzzle flash look:** event 5001 option `24` maps to PrimeXT `m_flash1.mdl` body 4, scale 0.8. This is
  cosmetic.
- **R3 — CS number drift:** the values in §3 are from the pinned [RGD]; the developer re-checks them.
- **R4 — Ammo index 16 on old clients or saves:** none exist publicly. HL saves from before P11a are already
  unsupported.
- **R5 — Licensing:** the assets are not redistributable. That is accepted: personal/home use (OQ-P5). The
  `.gitignore` guard and the import-only path keep them out of git.

## 12. Open questions (all answered, 2026-11-28, relayed by the coordinator)

- **OQ-P1 — Spawn loadout:** approved default. Every spawn in SP and MP gives the USP with 12 + 24.
- **OQ-P2 — Fire sound:** CS stock `usp_unsil-1.wav`, imported as `sound/weapons/hk-usp/hk-usp.wav`.
- **OQ-P3 — Hitgroup multipliers:** approved default. CS player multipliers apply to every bullet hitting a
  player; NPC hitgroups are unchanged.
- **OQ-P4 — Inspect animation:** approved default: unused.
- **OQ-P5 — Release assets:** resolved. Personal/home use; Valve-derived and addon assets stay dev-install
  only. No task for redistributable assets. The never-commit rule and the import script are unchanged.
- **New, no answer needed (architect decision):** `.45 ACP` is part of P11c, not a separate task (see §1).

## 13. Open items for the P11c developer (added by the P11a developer, 2026-11-28, from the human's new requirement; not a redesign)

- **No secondary attack, strictly semi-automatic.** The design already covers it: `SecondaryAttack() {}` (§4.2) and
  the `m_fTriggerLatched` release-to-refire logic (§4.3, §5.1, §5.2). What is missing is a **test**. P11c must add:
  - a smoke case (§10.3): hold IN_ATTACK for more than 1 s with a loaded magazine; exactly one bullet is fired
    (clip 12 → 11), even though the 0.15 s cycle has passed many times. Release, press again: one more shot;
  - a dry-fire case: holding IN_ATTACK on an empty clip clicks once, not repeatedly;
  - a right-click case: IN_ATTACK2 does nothing (no shot, no animation, no ammo change);
  - a pure-function case in `tf_weapons_selftest` for the latch update (a small helper such as
    `NextTriggerLatch( latch, attackHeld, firedThisFrame )`: fire sets 1, release clears 0, held keeps 1), so the
    logic is checked without a running game. The latch must also survive client prediction (`iuser2`, §4.3), so check
    it with `cl_lw 1` and `cl_lw 0`.
