# P11i — Colt Python revolver and the .357 Magnum ammo type: architecture design

- **Task:** P11i (`plans/2026-11-30_2026-12-04/p11i-colt-python/`). **There is no `description.txt` yet.** The
  architect does not write it. The product-owner (or the human) creates it; the proposed content is in §12.
- **Feature ID:** proposed F11.9.
- **Depends on:** P11h (`tf-base-17`: the shell property), and on P11c/P11d/P11f as merged (ammo table, slot rule,
  chamber flag). Fork branch `tf/p11i-colt-python` from `tf-base-17`, tagged `tf-base-18`. **Blocks:** P11j (needs
  two secondaries to test the slot swap) and P11k (the clean-up must know the Colt's import sources).
- **Status:** **ready** (design accepted by the human, 2026-11-28). The two existing self-test assertions in §10 may
  change (OQ-I6 confirmed), so the task is no longer blocked. OQ-I1..I6 are resolved at their defaults (§13). It waits
  only for the `description.txt` (product-owner, from §12).
- **Requirement (the human, relayed by the coordinator, 2026-11-28):** new weapon `colt-python`, ammo type `.357`, no
  shell ejection, no bullet in the chamber, the same slot as the HK USP; source assets from a downloaded cstrike
  Desert Eagle reskin.
  - **Second correction (the human, 2026-11-28; replaces the first one):**
    - `deagle-1.wav` and `deagle-2.wav` are both fire sounds and are both renamed:
      - `deagle-1.wav` → `sound/weapons/colt-python/colt-python.wav` (main fire);
      - `deagle-2.wav` → `sound/weapons/colt-python/fire2_colt-python.wav` (the architect's name, following the
        convention: role `fire2`).
    - The fire event picks one of the two at random for each shot (§4.5).
    - `bull_draw.wav` and `bull_reload.wav` stay exactly as they are, because the model's animation events refer to
      them.
- **Author:** architect agent, 2026-11-28. No production code was written. Sources: `game/primext` at `tf-base-16`, the
  download folder (read only, inspected with a header reader run from the scratch folder), the CS and HL installs (read
  only), and [RGD]/[CSC] at the pins in `../architecture.md`.

## 1. Goal

Add `weapon_coltpython`: a semi-automatic, six-round revolver in the Secondary slot, with CS 1.6 Desert Eagle handling
(its CS 1.6 counterpart, as in P10a OQ1). It fires a new data-driven `.357 Magnum` ammo type (`357mag`) with an
`ammo_357mag` pick-up. It ejects no shells (P11h: false) and has no chambered round (P11f: false).

## 2. Asset findings (inspected read-only on 2026-11-28)

### 2.1 The download

- Folder: `C:\Users\Techbank Software\Downloads\colt_python_-_updated_2\Colt Python .357\cstrike\`.
- Contents: `models\{v,p,w}_deagle.mdl`, `sound\weapons\{deagle-1,deagle-2,bull_draw,bull_reload}.wav` and
  `gfx\vgui\deserteagle.tga`. Next to `cstrike\` there are four preview JPGs and `Credits.txt`.
- **No licence.** `Credits.txt` names Agressive Napkin (model, normal maps), Teh Snake (textures, compile), Jennifer
  (animations), Vunsunta & Darkelfa (sounds) and X-HaN (compile, render, buy picture).
- It is for dev installs only and is never committed (personal use, OQ-P5).
- `deagle-1.wav` and `deagle-2.wav` are **byte-identical** (same SHA-256). They are 16-bit, 22 050 Hz, mono.
  `bull_*.wav` are 8-bit, 22 050 Hz, mono.

### 2.2 Models (studio v10 headers)

| | `v_deagle.mdl` | `p_deagle.mdl` | `w_deagle.mdl` |
|---|---|---|---|
| Bones / sequences | 56 / 6 | 13 / 1 (`idle`) | 1 / 1 (`idle`) |
| Textures | 3, embedded (`handfinal256.bmp`, `TS_python_skin.bmp`, `bullet.bmp`) | 1, embedded | 1, embedded |
| Sequence groups | 1 (`default`, empty file name: no `01.mdl`) | 1 | 1 |
| Attachments | 0: bone `Body`, local (0, 1.8, −13); **1: bone `Body`, local (−100, −100, −100)** | 0: bone `flash` | none |

`v_` sequences: the CS 1.6 Desert Eagle set and order.

| # | Name | Duration | Events |
|---|---|---|---|
| 0 | idle1 | 1 frame | — |
| 1 | shoot1 | 0.74 s | f0 5001 "33" (muzzle flash, attachment 0) |
| 2 | shoot2 | 0.74 s | f0 5001 "33" |
| 3 | shoot_empty | 0.65 s | f0 5001 "33" |
| 4 | reload | 2.74 s (94 frames at 34 fps) | f0 **5004 `weapons/bull_reload.wav`** |
| 5 | draw | 1.25 s | f0 **5004 `weapons/bull_draw.wav`** |

- **Attachment 0 is the muzzle.** The bone chain was evaluated at frame 0 of `shoot1`, in view-model space (x
  forward, y left, z up).
  - Attachment 0 lies at (24.0, 5.5, −2.9).
  - The gun-body bone `Body` is at (11.0, 5.5, −4.7), and the cylinder bones `chamberrr` and `swiveller` are at
    x ≈ 14.5.
  - Attachment 0 is therefore 13 units straight ahead of the frame, on the barrel line. It is the most forward point
    of the weapon, which places it at the muzzle. The model's own muzzle flash (event 5001) uses it too.
  - For comparison, the USP's muzzle (`v_weapon.flash`) is at x = 15.6.
- **Attachment 1 is deliberately parked** about 170 units away. The author disabled shell ejection: a revolver ejects
  nothing. This agrees with the requirement and with P11h's reason to skip every shell path, whatever its origin.
- **The fire sound is not in the model.** Only the reload and draw sounds are baked in (5004). In CS, `deagle-1/2`
  are played by the client event code, so renaming the fire sound needs no change to the model.
- **Renaming the files is safe**, for the same reasons as in P11c §2.3:
  - textures are embedded, there is no `T.mdl` and no `01.mdl`;
  - the header's internal name is not used for loading;
  - PrimeXT's material keys become `v_colt-python/<texture>`. The USP model also has a `handfinal256.bmp`, under the
    unique key `v_hk-usp/...`.
- Path length: `models/weapons/colt-python/v_colt-python.mdl` = 45 characters, below `MAX_QPATH` 64.

### 2.3 Baked sounds: handled by importing them as they are (human correction)

- `weapons/bull_reload.wav` and `weapons/bull_draw.wav` are copied to `sound\weapons\bull_reload.wav` and
  `sound\weapons\bull_draw.wav`, exactly where the model looks for them. Event 5004 plays them on the client
  (`client/entity.cpp:417`), and the server precaches them (§4.5), as P11c does for its baked sounds (conflict C1 in
  `../architecture.md`).
- **The two fire sounds** are not referenced by the model (§2.2), so renaming them is safe:
  - `deagle-1.wav` → `sound\weapons\colt-python\colt-python.wav` (main fire, `TF_WEAPON_FIRE_SOUND`);
  - `deagle-2.wav` → `sound\weapons\colt-python\fire2_colt-python.wav` (`TF_WEAPON_SOUND( "colt-python", "fire2" )`).
  - The role name `fire2` keeps the CS meaning ("the second fire sound") and fits the `<role>_<code>.wav` rule. A
    future third variant would be `fire3_colt-python.wav`.
  - **Note:** in this download the two files are byte-identical (same SHA-256), so the random choice cannot be heard
    until one of them is replaced. The design still plays both, as asked, so a different second sound only needs a
    new hash in the import row. See OQ-I5.
- **No clash.** HL's `valve\sound\weapons` has no `bull_*` file. The CS `deagle-*` files are not in the search path
  (the game directory is `tactical-force` on top of `valve`).
- The alternatives for the baked sounds were remapping in code or binary-patching the model's event strings. Both
  are **rejected** by the human's correction. A patch is also unnecessary, because the baked paths stay valid.

### 2.4 HUD and ammo assets

- **HUD select icons:** CS `weapon_deagle.txt` uses `640hud10` / `640hud11` at `0 90 170 45`. The sheets are copied
  whole and renamed, as for the USP.
- **`.357` ammo icon:** Half-Life's own `.357` icon, `valve\sprites\640hud7.spr` at `24 72 24 24` (HL
  `weapon_357.txt`). The copy is renamed to `sprites\ammo\357mag\hud_357mag.spr`.
- **Pick-up model:** HL `valve\models\w_357ammobox.mdl` and its companion `w_357ammoboxt.mdl`, renamed together to
  `models\ammo\357mag\w_357mag.mdl` + `w_357magT.mdl` (the engine appends `T.mdl`, P11c §2.5).
- `gfx\vgui\deserteagle.tga` is a CS buy-menu picture. TF has no buy menu, so it is **not imported**.

## 3. Reference values (CS 1.6 Desert Eagle, [RGD] `wpn_deagle.cpp`, `weapontype.h`; [CSC] `event_deagle.cpp`)

The developer re-checks every number against the pinned files and cites `[RGD] file:line` in the code. If a number
differs, [RGD] wins and this table is corrected in the PR.

| Quantity | CS value | TF value |
|---|---|---|
| Damage / range modifier / distance | 54 / 0.81 / 4096 | the same (`tf_ballistics`) |
| Penetration | 2 | **not modelled**: TF bullets stop at the first surface (P11c). Recorded as a deviation |
| Spread | air 1.5, moving 0.25, ducking 0.115, standing 0.13, each × (1 − acc) | **CHANGED 2026-11-28 (human): Half-Life weapon_357**: a fixed cone 0.00873 (`VECTOR_CONE_1DEGREES`) in every tier, as a P10a `ProfileKind::Fixed` profile (no movement, jump or burst penalty, no recovery). Source: fork commit `a56747f^` `game_shared/weapons/python.cpp:29-30,135` and `game_shared/item_info.h:28` |
| Accuracy | start 0.9; per shot −(0.4 − Δt)·0.35; clamped to [0.55, 0.9] | **CHANGED:** none; the Fixed profile has no accuracy state. The P10b crosshair reads the same `NextSpread`, so it shows a constant cone |
| Cycle | 0.3 − 0.075 = **0.225 s**; semi-automatic | **CHANGED: 0.75 s** (HL `python.cpp` `GetNextPrimaryAttackDelay( 0.75f )`); `IsSemiAuto() = true` |
| Recoil | `punchangle.x −= 2` | **CHANGED: `punchangle.x −= 10`** (HL `python.cpp`; the client half `V_PunchAxis( 0, -10 )` of `EV_FirePython` is the same punch, which the shared context applies on both sides via `AddPlayerPunchangle`) |
| Magazine | 7 | **6** (a six-round cylinder) — OQ-I2 |
| Reload | 2.2 s | **2.7 s**: the model's reload animation is 2.74 s, so 2.2 s would cut it — OQ-I3 |
| Deploy | next attack +0.75 s | the same (the draw animation is 1.25 s, as the USP's 1.0 s animation is also cut at 0.75 s) |
| Weight | 7 | the same |
| Fire sound | `deagle-1` or `deagle-2` at random, volume 1.0, ATTN_NORM, pitch 94 + rand(0..15) | `colt-python.wav` or `fire2_colt-python.wav` at random (50/50), same volume, attenuation and pitch |
| Empty | `dryfire_pistol.wav` | CS file imported as `weapons/colt-python/dryfire_colt-python.wav` |
| Ammo `.50AE` | max 35, box 7 | `.357 Magnum`: max **36**, box **6** (HL `_357_MAX_CARRY` 36 / `AMMO_357BOX_GIVE` 6; six full cylinders) — OQ-I2 |

Derived cells (for the self-test):
- damage at 0 / 250 / 500 / 1000 / 2000 / 4096 units = 54 / 48 / 43 / 35 / 23 / 9;
- spread at rest (acc 0.9) and at maximum (acc 0.55):

| | standing | ducking | moving | air |
|---|---|---|---|---|
| Rest | 0.0130 | 0.0115 | 0.0250 | 0.1500 |
| Maximum | 0.0585 | 0.05175 | 0.1125 | 0.6750 |

Full recovery from the minimum takes 0.4 + 0.35 / 0.35 = **1.4 s**.

**Human requirement, 2026-11-28 (overrides the Desert Eagle choice for these three values only): the Colt's recoil, spread and fire interval equal Half-Life's weapon_357.** The derived spread and recovery cells below are superseded: the spread is 0.00873 in every tier, at rest and after a burst. The self-test checks it (`tf_accuracy_selftest` `TestColtPython`) and `developer 2` with `tf_spread_debug 1` logs `spread=0.0087` per shot; `TFSHOT punch pitch=-10` logs the punch.

## 4. Module design

### 4.1 Identifiers (the convention in `../architecture.md`)

| Item | Value | Why |
|---|---|---|
| Weapon code | `colt-python` | lower case with a hyphen, like `hk-usp`; 11 characters (≤ 20) |
| Classname | `weapon_coltpython` | the rule "`weapon_` + the code without hyphens" (OQ-I1, resolved: `weapon_colt-python` is not a valid C++ identifier, so it cannot be a `LINK_ENTITY_TO_CLASS` name) |
| Weapon ID | `WEAPON_COLTPYTHON 26` | CS's `WEAPON_DEAGLE` ID (TF reuses the CS ID of the counterpart, as the USP uses 16); free, and < `MAX_WEAPONS` 32 |
| Ammo code | `357mag` | `.357` is not a safe identifier: a leading dot in folders and file names, and `ammo_.357` is not a valid classname. `ammo_357` is the removed HL classname on the P11a filter list, so it cannot be reused |
| Ammo ID / pick-up | `17` / `ammo_357mag` | the next fixed TF ammo ID |
| Display name | `.357 Magnum` | console and pick-up messages |
| HUD slot / position | `iSlot 1` (key 2, Secondary) / `iPosition 1` | the same slot as the USP (position 0), so the P11d rule allows one of them |
| Bullet type | `BULLET_PLAYER_357MAG` | appended to the `Bullet` enum after `BULLET_PLAYER_45ACP` |

### 4.2 Weapon context: `game_shared/weapons/colt_python.{h,cpp}` (new)

```cpp
#define WEAPON_COLTPYTHON           26
#define COLTPYTHON_CODE             "colt-python"
#define COLTPYTHON_CLASSNAME        weapon_coltpython
#define COLTPYTHON_MAX_CLIP         6       // six-round cylinder (CS Deagle: 7) — OQ-I2
#define COLTPYTHON_DEFAULT_GIVE     6
#define COLTPYTHON_AMMO             "357mag"
#define COLTPYTHON_WEIGHT           7       // [RGD] DEAGLE_WEIGHT
#define COLTPYTHON_CYCLE_TIME       0.225f  // [RGD] wpn_deagle.cpp: 0.3 - 0.075
#define COLTPYTHON_RELOAD_TIME      2.7f    // the model's reload animation (2.74 s); CS 2.2 — OQ-I3
#define COLTPYTHON_DEPLOY_DELAY     0.75f
#define COLTPYTHON_CHAMBER          false   // revolver: no round in a chamber (P11f)
#define COLTPYTHON_EJECTS_SHELLS    false   // revolver: no shell ejection (P11h)

enum coltpython_e {   // order = the v_ model (the CS Deagle set), §2.2
	COLTPYTHON_IDLE1 = 0, COLTPYTHON_SHOOT1, COLTPYTHON_SHOOT2, COLTPYTHON_SHOOT_EMPTY, COLTPYTHON_RELOAD, COLTPYTHON_DRAW
};

class CColtPythonWeaponContext : public CBaseWeaponContext {
public:
	CColtPythonWeaponContext( std::unique_ptr<IWeaponLayer> &&layer );   // base( layer, COLTPYTHON_CHAMBER, COLTPYTHON_EJECTS_SHELLS )
	int  iItemSlot() override { return 2; }          // server item-list index, as the USP
	int  GetItemInfo( ItemInfo *p ) const override;  // slot 1, position 1, "357mag", max from tf_ammo, clip 6, weight 7, flags 0
	bool Deploy() override;                          // DefaultDeploy( v, p, COLTPYTHON_DRAW, "onehanded" ); next attack +0.75
	void PrimaryAttack() override;                   // as P11c §5.1, with the values above; random SHOOT1/SHOOT2, SHOOT_EMPTY on the last round; PlaybackFireEvent (P11h)
	void SecondaryAttack() override {}
	void Reload() override;                          // DefaultReload( 6, COLTPYTHON_RELOAD, 2.7 ): fills to 6, never 7
	void WeaponIdle() override;                      // as the USP
	bool IsSemiAuto() const override { return true; }
	const char *EmptySound() const override;         // TF_WEAPON_SOUND( "colt-python", "dryfire" )
	uint16_t m_usFireColtPython;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CColtPythonWeaponContext> { static constexpr int32_t value = WEAPON_COLTPYTHON; };
```

The structure follows `hk_usp.{h,cpp}` one to one. Shared code is not refactored into a common pistol base now: there
are only two weapons, and a base class would change the merged USP. It is noted as a later refactor in §9.

### 4.3 Data rows

- `tf_ammo.cpp`: `{ 17, "357mag", ".357 Magnum", 36, "ammo_357mag", 6, TF_AMMO_MODEL("357mag"), "items/9mmclip1.wav",
  TF_AMMO_SPRITE("357mag"), "" /* no CS ammo */ }`. Nothing reads `csName` today (searched); `""` keeps any later reader
  safe.
- `tf_ballistics.cpp`: `{ BULLET_PLAYER_357MAG, 54, 0.81f, 4096.0f, "Colt Python .357" }`.
- `tf_accuracy.cpp`: `kColtPython`, the Pistol profile of §3, plus the registry row `{ WEAPON_COLTPYTHON, &kColtPython }`.
- `tf_loadout`: **unchanged.** The spawn loadout stays the USP (OQ-I4). The slot table already covers slot 1.

### 4.4 Server entities

- `server/weapons/weapon_coltpython.{h,cpp}` (new): `CColtPython : CBasePlayerWeapon`, a copy of the `CHKUSP` pattern,
  with `LINK_ENTITY_TO_CLASS( weapon_coltpython, CColtPython )`. `Spawn` sets the `w_` model.
- `Precache` covers:
  - the three models;
  - `TF_WEAPON_FIRE_SOUND("colt-python")`, `TF_WEAPON_SOUND("colt-python","fire2")` and
    `TF_WEAPON_SOUND("colt-python","dryfire")`;
  - the two baked sounds `weapons/bull_reload.wav` and `weapons/bull_draw.wav`;
  - the event `events/coltpython.sc`.

  There is **no** `models/shell.mdl` precache (no shells).
- `server/entities/ammo_357mag.{h,cpp}` (new): `CAmmo357Mag : CBasePlayerAmmo`, a copy of `ammo_45acp`, driven by the
  `357mag` row.
- `W_Precache`: `UTIL_PrecacheOtherWeapon( "weapon_coltpython" )` and `UTIL_PrecacheOther( "ammo_357mag" )`, after
  `RegisterTFAmmoTypes()`.
- Impulse 101: **unchanged** (USP and `45acp`). With the slot rule, a Colt given there would be refused while the USP
  is held. `give colt-python` (P11j) is the cheat path.

### 4.5 Client

- `client/weapon_predicting_context.cpp`: a `WEAPON_COLTPYTHON` case.
- `client/events/coltpython_fire_event.{h,cpp}` (new), registered as `events/coltpython.sc` in
  `game_event_manager`:
  - local player: `EV_WeaponAnimation( iparam1, 2 )`;
  - the shell goes through `EjectShell(...)` like every TF fire event; it **skips**, because `bparam2` = 0 (P11h);
  - `FireBullet( ..., tracerFreq 1 )`: the P11e tracer starts at attachment 0, the muzzle (§2.2);
  - **Fire sound choice:** `EV_PlaySound( CHAN_WEAPON, coltpython::FireSoundForRoll( gEngfuncs.pfnRandomLong( 0, 1 ) ),
    VOL_NORM, ATTN_NORM, 0, 94 + rand(0..15) )`.
    - This matches [CSC] `EV_FireDeagle`, which picks `deagle-1` or `deagle-2` with the client's random number for
      each shot.
    - Each client chooses on its own, so two players may hear different variants of the same shot. That is cosmetic
      and the same as in CS; the server is not involved.
    - The pure helper is declared in `game_shared/weapons/colt_python.h` so that the self-test can check it:
      ```cpp
      namespace coltpython {
      constexpr int kFireSoundCount = 2;
      // 0 -> TF_WEAPON_FIRE_SOUND("colt-python"); 1 -> TF_WEAPON_SOUND("colt-python","fire2"); any other value -> the main sound
      const char *FireSoundForRoll( int roll );
      }
      ```
- The muzzle flash comes from the model's own event 5001 "33" (as for the USP).

### 4.6 Committed content (`hl`)

- `content/tactical-force/sprites/weapon_coltpython.txt` (10 rows, our own text):
  - `weapon` and `weapon_s` → `weapons/colt-python/select_colt-python` and `select-active_colt-python`, `0 90 170 45`;
  - `ammo` → `ammo/357mag/hud_357mag 24 72 24 24`;
  - `crosshair` `crosshairs 24 0 24 24` and `autoaim` `crosshairs 0 72 24 24` (CS `weapon_deagle.txt`);
  - the 320 rows reuse the 640 sheets, as the USP's do.
- `content/tactical-force/events/coltpython.sc`: a one-line comment placeholder.
- `.gitignore`: already covers `models|sound|sprites/{weapons,ammo}`. The two flat baked files
  `sound/weapons/bull_*.wav` and the `colt-python/` folder fall under `/content/tactical-force/sound/weapons/`. Nothing to add.

## 5. Dev assets: `scripts\import-dev-assets.bat` (extended)

New env var `TF_COLT_ADDON_DIR` (§7). The script gains 13 rows, which brings it to **28 files**. The summary line,
the usage text and the comment header are updated. Exit codes and the hash-checked `:row` routine are unchanged.

| Source | Destination under `dist\x64\tactical-force\` | SHA-256 |
|---|---|---|
| `%TF_COLT_ADDON_DIR%\models\v_deagle.mdl` | `models\weapons\colt-python\v_colt-python.mdl` | `c8d3bc1583b99d2012a0c57d3de763e3218c050c2fc7389b254f6cc4169732b1` |
| `%TF_COLT_ADDON_DIR%\models\p_deagle.mdl` | `models\weapons\colt-python\p_colt-python.mdl` | `b41bae4f3ed616f13b6eccc829a4defb6ba7c960809b970592a596542f859d00` |
| `%TF_COLT_ADDON_DIR%\models\w_deagle.mdl` | `models\weapons\colt-python\w_colt-python.mdl` | `de63c437c3c68d1cfa609904feb7a3759c73f4e51371d274c080532a13777e98` |
| `%TF_COLT_ADDON_DIR%\sound\weapons\deagle-1.wav` | `sound\weapons\colt-python\colt-python.wav` (main fire) | `43f6c57f694fd332c4e83da11d40f9201ab0cdaf794b8a74ace3e4ac9bead1f7` |
| `%TF_COLT_ADDON_DIR%\sound\weapons\deagle-2.wav` | `sound\weapons\colt-python\fire2_colt-python.wav` (second fire sound) | `43f6c57f694fd332c4e83da11d40f9201ab0cdaf794b8a74ace3e4ac9bead1f7` |
| `%TF_COLT_ADDON_DIR%\sound\weapons\bull_draw.wav` | `sound\weapons\bull_draw.wav` (as is; baked in `v_`) | `d282b1667abd7918278e6aa4668a3060541786d7072f1efc5985e47e8a2c36e0` |
| `%TF_COLT_ADDON_DIR%\sound\weapons\bull_reload.wav` | `sound\weapons\bull_reload.wav` (as is; baked in `v_`) | `6456657f98eca2ac32add6e3f38ce4671de46d78ed0b706355ac981d3e263635` |
| `%CS_ROOT%\cstrike\sound\weapons\dryfire_pistol.wav` | `sound\weapons\colt-python\dryfire_colt-python.wav` | `343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d` |
| `%CS_ROOT%\cstrike\sprites\640hud10.spr` | `sprites\weapons\colt-python\select_colt-python.spr` | `65c570f7c51618557569f4f11624744ae83cd9230fb7c80d229da2f81c55b843` |
| `%CS_ROOT%\cstrike\sprites\640hud11.spr` | `sprites\weapons\colt-python\select-active_colt-python.spr` | `c37897eea6139c7ee0ae98fe064fb689d34c0eb2a9c42baf8aeb6d5710f2ebc7` |
| `%HL_ROOT%\valve\sprites\640hud7.spr` (HL `.357` icon at 24,72) | `sprites\ammo\357mag\hud_357mag.spr` | `eb71320c50499a45566d24e36c322183b1888c557cb363d03371b2f9e6448d18` |
| `%HL_ROOT%\valve\models\w_357ammobox.mdl` | `models\ammo\357mag\w_357mag.mdl` | `6e6d8fa5e868d9bdf740d6aa39d58c495661ecedabc519522e60d2abcc58de63` |
| `%HL_ROOT%\valve\models\w_357ammoboxt.mdl` | `models\ammo\357mag\w_357magT.mdl` (renamed with its model) | `f8a950e28d16fa920fd0071374f7ba5322a0d6a4ddb2f7f358ed5e8c652426c3` |

- The download's directory names contain spaces and a dot (`Colt Python .357`). Every path stays quoted, as in the
  existing rows.
- The HL rows read `%HL_ROOT%\valve`. **P11k (the clean-up) must keep these two models and `640hud7.spr`.** Its
  scanner reads this script's `%HL_ROOT%` rows for that reason (P11k §3.3).
- `scripts\run.bat`: the "dev assets not imported" check also tests
  `models\weapons\colt-python\v_colt-python.mdl`, and the warning names both weapons.

## 6. Database / API changes

- **Database changes:** none.
- **API changes:** no HTTP API. Network: a new weapon ID and event, both on the existing mechanisms; the fixed ammo
  ID 17. No delta change.

## 7. Environment variables (read only by `scripts\import-dev-assets.bat`)

| Name | Purpose | Required | Default | Example | Bound / validated |
|---|---|---|---|---|---|
| `TF_COLT_ADDON_DIR` (new) | the download's `cstrike` folder | optional | `%USERPROFILE%\Downloads\colt_python_-_updated_2\Colt Python .357\cstrike` | `D:\assets\colt-python\cstrike` | missing file → that row is skipped and the script exits 7; per-file SHA-256 |
| `CS_ROOT`, `HL_ROOT` (existing) | as in P11c | optional | unchanged | — | unchanged |

None is a secret. The README "Environment Variables" table gets the new row.

## 8. Contract summary

- The types in §4.2 and the rows in §4.3; `BULLET_PLAYER_357MAG`; `AmmoInfoArray[17] = { "357mag", 17 }`.
- `weapon_coltpython` and `ammo_357mag` are exported and **not** on the P11a filter list.
- `EjectsShells() == false` and `CanChamberRound() == false` for the Colt.

## 9. Files to create / change

Fork (`tf/p11i-colt-python` from `tf-base-17`):

| Path | Change |
|---|---|
| `game_shared/weapons/colt_python.{h,cpp}` | new |
| `game_shared/weapons/tf_ammo.cpp`, `tf_ballistics.cpp`, `tf_accuracy.cpp` | new rows / profile |
| `game_shared/item_info.h` | `BULLET_PLAYER_357MAG` (appended) |
| `server/weapons/weapon_coltpython.{h,cpp}`, `server/entities/ammo_357mag.{h,cpp}` | new |
| `server/weapons.cpp` | precache |
| `server/server_weapon_layer_impl.cpp` | only if the ballistics path switches on bullet type (it uses `GetBulletDef`, so probably no change) |
| `client/weapon_predicting_context.cpp` | `WEAPON_COLTPYTHON` case |
| `client/events/coltpython_fire_event.{h,cpp}`, `game_event_manager.{h,cpp}`, `client/CMakeLists.txt` | new event |
| `client/tf_accuracy_selftest.cpp`, `client/tf_weapons_selftest.cpp` | **new cases** (§10.1) |
| `TACTICAL_FORCE.md` | the Colt, `357mag`, the deviations (penetration, 6 rounds, 2.7 s) |

`hl` (`features/p11i-colt-python`):
- `scripts/import-dev-assets.bat` and `scripts/run.bat`;
- `content/tactical-force/sprites/weapon_coltpython.txt` and `content/tactical-force/events/coltpython.sc`;
- the README (the weapon, its ammo and the env var);
- the gitlink bump to `tf-base-18`, and `evidence/`.

Later refactor (not in this task): a shared single-shot pistol base for the USP and the Colt.

## 10. Tests to define

**Existing tests that must change (two assertions). The human confirmed on 2026-11-28 that both may change (OQ-I6).**

| File:line | Today | Change | Why |
|---|---|---|---|
| `client/tf_weapons_selftest.cpp:148-152` | `tf_ammo::ById` of `{ 0, 1..12, 15, 17, 32, -1 }` → nullptr | remove `17` from the list and from the message; add `18` | ID 17 becomes `357mag`. A new positive case covers 17 |
| `client/tf_accuracy_selftest.cpp:116-117` | every ID 0..31 except `WEAPON_HKUSP` → `GetProfile` nullptr | also exclude `WEAPON_COLTPYTHON` (26) | 26 now has a profile. A new positive case covers it |

Both are the "no other ID" guards of P11c, and they widen by one row each. No assertion about the USP changes.

### 10.1 Self-test cases (added)

| Function | Cases |
|---|---|
| `tf_ammo::ByName` | `"357mag"`, `"357MAG"` → id 17, max 36, pick-up 6, `ammo_357mag`, ".357 Magnum"; `"357"`, `".357"` → nullptr |
| `tf_ammo::ById` | 17 → `357mag`; 16 still → `45acp`; 18 → nullptr |
| table integrity | the existing loop now covers two rows (IDs unique, in [16, 32), names unique, pick-ups not on the filter list) |
| `GetBulletDef` | `BULLET_PLAYER_357MAG` → 54 / 0.81 / 4096 |
| `DamageAtDistance` | 0 → 54, 250 → 48, 500 → 43, 1000 → 35, 2000 → 23, 4096 → 9, −1 → 54 |
| `GetProfile( WEAPON_COLTPYTHON )` | Pistol, the §3 rest and maximum cells (±1e-4); recovery to rest at 1.4 s after a burst; frame-rate independence (as P11c §10.1) |
| macros | `TF_WEAPON_MODEL("colt-python","v")` = `models/weapons/colt-python/v_colt-python.mdl`; `TF_AMMO_MODEL("357mag")` = `models/ammo/357mag/w_357mag.mdl`; `TF_WEAPON_SOUND("colt-python","fire2")` = `weapons/colt-python/fire2_colt-python.wav`; every Colt and `357mag` path, including the `T.mdl` name, is < 64 characters |
| `coltpython::FireSoundForRoll` | 0 → `weapons/colt-python/colt-python.wav`; 1 → `weapons/colt-python/fire2_colt-python.wav`; −1, 2, 99 → the main sound; `kFireSoundCount == 2` |
| constants | `COLTPYTHON_CHAMBER == false`, `COLTPYTHON_EJECTS_SHELLS == false`, `COLTPYTHON_MAX_CLIP == 6`, `COLTPYTHON_DRAW == 5`, `COLTPYTHON_RELOAD == 4` |
| reload math (P11f helper, flag false) | clip 0 / 3 / 6, reserve 36 → load 6 / 3 / 0; it never reaches 7 |
| filter | `Find("weapon_coltpython")`, `Find("ammo_357mag")` → nullptr; `Find("ammo_357")` still → HLAmmo |

### 10.2 Smoke evidence (logs in `evidence/`; screenshots in `.tools\p11i\`)

| ID | Run | Pass condition |
|---|---|---|
| E1 | build + `TF_DEV_TESTS`; both self-tests | clean x64 build; all PASS |
| E2 | `import-dev-assets.bat x64` twice; then a changed copy of one Colt file | 28 files, exit 0; then exit 6 with that file skipped; the download folder is unchanged (listing and hashes before and after) |
| E3 | SP de_crossfire, `sv_cheats 1`, drop the USP (G), `give weapon_coltpython`, `give ammo_357mag` ×6 | key 2 selects the Colt; the draw animation plays with `bull_draw.wav` (`s_show 1`); HUD 6 / 36 with the `.357` icon |
| E4 | fire: hold, then 7 presses | one shot per press; 6 shots, the 6th plays `shoot_empty`; the 7th press dry-clicks once; with `s_show 1` / `developer 2`, the fire sound is `colt-python.wav` or `fire2_colt-python.wav`, and both names appear over 20 shots (a missing variant = a failed precache or import) |
| E5 | reload at 3 and at 0; reload at 6 | 3 → 6 and 0 → 6 with `bull_reload.wav`, reserve −3 / −6; at 6 nothing happens (no 7) |
| E6 | fire 6 shots, `developer 2` | **no shells** on screen; 6 `TFSHELL skip` lines; the tracer starts at the muzzle; the muzzle flash is at the barrel end (screenshot) |
| E7 | P10a spread runs (standing, ducking, moving, air; a 6-shot burst at 0.225 s) | logged spreads equal §3 (±0.001) |
| E8 | second client at 0 / 500 / 1000 / 2000 units, body hits | 54 / 43 / 35 / 23; head ×4 |
| E9 | listen server + second client B with the Colt, `cl_lw 1` then 0 | predicted and server `TFSPREAD` lines match; B and A see no shells from B; A hears one of the two fire sounds per shot |
| E10 | holding the USP, walk over a `weapon_coltpython` (`ent_create`) | refused, the box stays (P11d); after G-dropping the USP it is picked up |
| E11 | MP death holding the Colt | one secondary box with `w_colt-python` and all `357mag` reserve |
| E12 | `thirdperson` | `p_colt-python` in hand; `w_colt-python` on the floor; `w_357mag` textured (T file found) |
| E13 | rename `models\weapons\colt-python` away, start SP and MP | no `Host_Error`; `run.bat` warns |

## 11. Risks

- **R1:** the `p_` model was made for CS player models. It may sit badly on HL's `player.mdl` (as P11c R1). Cosmetic.
- **R2:** muzzle-flash option "33" may look different in PrimeXT. Cosmetic.
- **R3:** the 8-bit `bull_*.wav` sound noisier than the 16-bit fire sound. Cosmetic, and as the author shipped them.
- **R4:** the flat `sound/weapons/bull_*.wav` could collide with a future addon that uses the same baked names. That
  is accepted by the human's correction.
  - Today the `:row` routine checks only the **source** hash and then runs `copy /y`, so a later row with the same
    destination would silently overwrite the file.
  - Mitigation in this task: a script-level check. No two rows may have the same destination. A comment rule
    enforces it, and E2 lists every destination once.
  - A run-time guard is not added: the routine is idempotent by design, because a second run must overwrite its own
    identical copies.

## 12. Proposed `description.txt` (for the product-owner / human to create)

Title: P11i — Colt Python revolver (.357 Magnum).
User story: as a player, I can carry a Colt Python revolver as my secondary weapon instead of the HK USP.
Acceptance criteria:
1. `weapon_coltpython` (code `colt-python`) exists in SP and MP; it uses key 2 (Secondary), the same slot as the HK USP,
   and the one-weapon-per-slot rule applies (P11d).
2. It is semi-automatic, holds 6 rounds, and reloads to 6 (never 7: no chambered round).
3. It never ejects shells.
4. Handling follows the CS 1.6 Desert Eagle (damage 54 with range falloff, spread, accuracy recovery, 0.225 s cycle,
   recoil), except: 6 rounds, a 2.7 s reload, and no wall penetration.
5. It fires the new `.357 Magnum` ammo (`357mag`, carry 36); `ammo_357mag` gives 6 and has a world model and a HUD
   icon.
6. Two fire sounds, one picked at random for each shot: `sound/weapons/colt-python/colt-python.wav` (from
   `deagle-1.wav`) and `sound/weapons/colt-python/fire2_colt-python.wav` (from `deagle-2.wav`). `bull_draw.wav` and
   `bull_reload.wav` keep their names and play from the model during draw and reload.
7. Models are `models/weapons/colt-python/{v,p,w}_colt-python.mdl`. The muzzle flash and tracer start at the
   barrel's end.
8. The assets reach a dev install only through `scripts\import-dev-assets.bat` (hash-checked); nothing third-party is
   committed. Without them the game still starts.
9. The spawn loadout is unchanged (HK USP).

## 13. Open questions (all resolved 2026-11-28: the human accepted every default)

- **OQ-I1 — Classname:** **Resolved (2026-11-28): default accepted.** `weapon_coltpython`; the weapon code stays
  `colt-python`. Reason: `LINK_ENTITY_TO_CLASS( name, cls )` defines an exported C function named after the
  classname, and the engine finds an entity's spawn function by looking up that name in the game DLL's exports.
  `weapon_colt-python` is not a valid C++ identifier, so the literal classname cannot compile without a linker alias or
  a custom spawn table, and neither is worth adding for a name. That is the basis of the rule "`weapon_` + the code
  without hyphens".
- **OQ-I2 — Cylinder and ammo numbers:** **Resolved (2026-11-28): default accepted.** Default 6 rounds, carry 36, box 6. The alternative is CS parity: 7 rounds,
  carry 35, box 7.
- **OQ-I3 — Reload time:** **Resolved (2026-11-28): default accepted.** Default 2.7 s (the animation length). The alternative is CS's 2.2 s, which cuts the last
  half-second of the animation.
- **OQ-I4 — Spawn loadout:** **Resolved (2026-11-28): default accepted.** Default unchanged (USP). The alternative is a Colt spawn instead.
- **OQ-I5 — Second fire sound:** **Resolved (2026-11-28): default accepted** (name `fire2_colt-python.wav`; a separate
  random pick on each client).
  - default name `fire2_colt-python.wav`; the event picks one of the two sounds 50/50 on each client (as CS).
  - In this download, `deagle-1.wav` and `deagle-2.wav` are byte-identical, so the variation is silent until one of
    them is replaced.
  - Alternatives: another role name (for example `shot2`), or a choice that every client shares (sent in the event),
    which adds a network field for a cosmetic effect. Not recommended.
- **OQ-I6 — Existing test assertions:** **Resolved (2026-11-28): the human confirmed both may change.** Two P11c
  guards widen (§10):
  - `tf_ammo::ById( 17 )` is no longer nullptr;
  - `GetProfile( 26 )` is no longer nullptr.

  No other existing test changes.
