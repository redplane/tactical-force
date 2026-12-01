# P14l — XM1014 semi-automatic shotgun (weapon_xm1014, CS armoury item 12): architecture design

- **Task:** P14l (`plans/2026-11-30_2026-12-04/p14l-xm1014/`). Feature ID: none (suggested F14.12). `description.txt` is an architect DRAFT
  (approved as a process by the human on 2026-12-01).
- **Depends on:** P14i (`lastShotAnim` registry field), P14k (same import-script and self-test files), P12d (M3: pellets, `tf_pellets`,
  `tf_shotgun_reload`, the 12-gauge ammo, the M3 punch code), P12n (shotgun crosshair rule), P13l / P13p (data file:
  `backWeapon` and `ground` rows), P13t (muzzle flash size by class), P12u. Fork branch `tf/p14l-xm1014` from `tf-base-83`, tag
  `tf-base-84`. hl branch `features/p14l-xm1014`.
- **Status:** **APPROVED by the human on 2026-12-01, READY for the developer** (after P14i and P14k). Every question is answered (Q6
  overridden by the human); the existing-test changes of section 8.2 are confirmed.
- **Author:** architect agent, 2026-12-01. No production code. References: **[RGD]** ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839`
  (`wpn_shared/wpn_xm1014.cpp`, `weapons.h:1763-1775`, `weapontype.h`), fetched 2026-12-01; fork `tf-base-79` (`m3.{h,cpp}`,
  `tf_weapon_registry.cpp`, `tf_armoury.cpp`, `tf_ballistics.cpp`, `tf_accuracy.cpp`, `tf_carry.cpp`); the download, read only.

## 0. Questions

| # | Question | Answer / default |
|---|---|---|
| Q1 | Code, class, HUD name | **[human 2026-12-01]** `xm1014`, `weapon_xm1014`, HUD `XM1014`. |
| Q2 | Sustained-fire accuracy | **[human] Defaults** (drop 1 %, min 70 %, stable 1.5 s): no `SustainedFor` row. A pull of 6 pellets is one shot. |
| Q3 | Gameplay | **[human] CS values**: 7 rounds, 6 pellets, cone 0.0725, 0.25 s cycle, semi-automatic, shell-by-shell reload; Primary slot (back-weapon and ground rows). |
| Q4 | Sounds | **[human]** Fire: the pack's `xm1014-1.wav` only. Draw: `de_deploy.wav` from the CS install. |
| Q5 | NPCs | **[human] No** (no `tf_npc_weapon` row). |
| Q6 | Pellet damage over distance. | **[human 2026-12-01, overrides the architect's default] The XM1014 fires faster, so each pellet does less than the M3: floor(0.8 x the TF M3 pellet damage).** The M3 is 15 in code (`m3.h:34` `M3_PELLET_DAMAGE`, `tf_ballistics.cpp:42`), so **12**, on the M3's falloff curve: 12 to 15 m (590 u), linear to 1 HP at 50 m (1969 u), 1 HP to 3000 u, nothing beyond (`M3_DISTANCE`; the CS 3048 u trace is not used). |
| Q7 | Reserve a new XM1014 brings, and a chambered round? | **[human 2026-12-01, default] 32 reserve shells** (the M3's `DEFAULT_CARRY`, = CS `MAX_AMMO_BUCKSHOT`), **no chambered round** (as the M3). |

## 1. Goal

Add the XM1014 as a semi-automatic 12-gauge shotgun in the Primary slot, on CS armoury item 12, with CS rate, cone, magazine and reload,
the default sustained-fire accuracy, its p_ model on the back and on the floor, identical on the predicting client and the server.

## 2. Findings

### 2.1 The download `xm1014_iiopn_xaxaxaxa` (read only, nothing run; no credits or licence file: personal use, dev install only)

| File | Size | SHA-256 | Notes |
|---|---|---|---|
| `models\v_xm1014.mdl` | 1 002 380 | `624b5b53e041e5d52decb591e9426a248b55ec3c87bff9f103f8872b0884c144` | 45 bones; 7 sequences in the CS M3 order: idle (14 f, fps 0), shoot1 (14 f @ 30), shoot2, insert (17 f @ 35, sound `weapons/xm1014_insertshell.wav` at frame 4), after_reload (37 f @ 30, `weapons/xm_cock.wav` at 6), start_reload (21 f @ 30), draw (46 f @ 30, `weapons/de_deploy.wav` at 0); shoot events 5001 (muzzle). **Att 0 (0, 15, -1) on `Base` = muzzle, att 1 (0, -4, -1) = shell** (plausible). No last-shot sequence. |
| `models\p_xm1014.mdl` | 609 896 | `3315470bc5af815adf05d7baab9357649a1c006e60800047cae496047be90ded` | 13 bones, 1 sequence, att 0 on `flash`. |
| `models\w_xm1014.mdl` | — | `5503d727…` | **not imported** (no w_ models). |
| `sound\weapons\xm1014-1.wav` | | `ca2f11e22f89108ae79b3f4b13081662132f3d48b7e2a49ff9cec76a53f79d35` | fire, 22 kHz 16-bit mono |
| `sound\weapons\xm1014-2.wav` | | `3917ad2c…` | not used (Q4) |
| `sound\weapons\xm1014_insertshell.wav` | | `590e719162eaa306bbfad5862ef7b31d38da098e9626ccc44266f5494f0e7c7d` | baked; same bytes as the CS `m3_insertshell.wav` |
| `sound\weapons\xm_cock.wav` | | `60e367b2407c7649a1b0b4ac2e54f5c469e97800c92857f78b9a5c783c4e7951` | baked |

From the CS install (`CS_ROOT\cstrike`): `sound\weapons\de_deploy.wav` `ee25642d00d071694c0ef8a89e75eb524ec90a79df8908df76911435571b6884`,
`sound\weapons\dryfire_rifle.wav` (pinned in the M3 block), `sprites\640hud12.spr` `0439f6755839efd2dd2048f1a747a2da38bf805e167de198fc76b7332e5bf2a5`
and `sprites\640hud13.spr` `185f6b23b6a69bf744498bacff8752a2b0726fcc6ed3af4e7ecc13a893637d6a` (CS `weapon_xm1014.txt`: weapon 640hud12 and
weapon_s 640hud13 at 0 135 170 45).

### 2.2 CS 1.6 XM1014 values ([RGD])

Clip 7 (`weapontype.h:193`), default give 7 (`:161`), weight 20 (`:222`), max speed 240 (`weapons.h:1763`), damage 20 per pellet
(`weapons.h:1764`), cone 0.0725 (`wpn_xm1014.cpp:3`), 6 pellets over 3048 u (`:130-132`), cycle 0.25 s (`:161`), idle 0.75 s after a shot
(`:167`), punch on the ground 3..5 and in the air 7..10 (`:173-180`), shotgun reload: insert 0.3 s, start 0.55 s (`:186`), idle 1.5 s after
the reload ends (as the M3). Armoury item 12 (`weapons.h:93`, `ARMOURY_XM1014`).

### 2.3 TF fit

- Weapon id **25** (the lowest free id in [16, 32); 27, 28, 29 then remain, 31 avoided). After P14m only 28 and 29 are left (see the
  architecture.md note on widening `m_iId`).
- HUD slot 1 (Primary), **position 9**: the last free of 10 (0 dev primary, 1 AWP, 2 M3, 3 FAMAS, 4 AUG, 5 AR-10, 6 MP7, 7 P90, 8 Dragunov).
  A further Primary weapon needs a HUD change.
- `iItemSlot()` 1 (server item list = HUD slot + 1, as the M3).
- Ammo `12gauge` (existing, id 19, max carry 64, box 8); shell model `models/ammo/12gauge/shell_12gauge.mdl` and HUD icon from the M3 block.
- Class `WeaponClass::Shotgun`: P13t flash size 0.40, the P12n crosshair rule, no NPC use.

## 3. Design decisions

| # | Decision |
|---|---|
| D1 | `CXM1014WeaponContext : CBaseWeaponContext`, modelled on `CM3WeaponContext`: the same `tf_shotgun_reload` state machine with `kReloadTiming = { 0.55, 0.3, after_reload length 1.2 s (37 f @ 30), 1.5 }`; fire interrupts the reload; `tf_pellets` for the 6 pellets with the shared seed. |
| D2 | Semi-automatic (`tf_trigger::kSemiOnly`): one shot per pull, next shot after 0.25 s. |
| D3 | New bullet type `BULLET_PLAYER_12GAUGE_XM1014` (appended to `Bullet`) with a `tf_ballistics` row per Q6. |
| D4 | Accuracy profile `ProfileKind::Fixed` with the cone 0.0725 in every tier (as `kM3`), plus the default sustained-fire rule. |
| D5 | Crosshair: the M3's P12n rule with the XM1014 cone (rest = spread at 10 m, a shot opens it to the spread at 60 m). |
| D6 | Shells: `EjectsShells` true, ejected at once (semi-auto, no pump delay; the M3's 0.45 s delay is not used). |
| D7 | Last shot (P14i): `XM1014_LAST_SHOT_ANIM -1`; the last round plays shoot1/shoot2. |
| D8 | Weight 4.1 kg (Benelli M4 / XM1014 3.82 kg + 7 shells, the M3's method) for `tf_speed`. |
| D9 | Data file `content/tactical-force/data/weapons/weapon_xm1014.json`: `backWeapon` slot 0 row (from `tf_dev_backweapon_start xm1014`, hand-tuned, `tf_dev_backweapon_print save`) and `ground` row (`tf_dev_groundweapon_start xm1014 save`, hand-tuned); screenshots for the human: back from the right side and behind-right, standing; floor standing view and close side view. |

## 4. Database / API / environment

- Database, API: none.
- Environment variable (import script only, optional): `TF_XM1014_ADDON_DIR` = the download folder holding `models` and `sound`. Default
  `%USERPROFILE%\Downloads\xm1014_iiopn_xaxaxaxa`. Read by `scripts\import-dev-assets.bat`; documented in its header and the README env table.

## 5. Files to create / change

Fork (`tf/p14l-xm1014` from `tf-base-83`):
- New `game_shared/weapons/xm1014.{h,cpp}`, `server/weapons/weapon_xm1014.{h,cpp}`, `client/events/xm1014_fire_event.{h,cpp}`.
- Change `game_shared/item_info.h` (bullet type), `tf_ballistics.cpp`, `tf_accuracy.cpp` (profile row; no sustained row),
  `tf_carry.cpp`, `tf_weapon_registry.cpp` (row with `lastShotAnim -1`), `tf_armoury.cpp` (append `{ 12, "weapon_xm1014", "XM1014" }`), the
  crosshair profile table (P12n), the prediction registration, the event registration (`client/events/game_event_manager.cpp`), CMake
  lists, `TACTICAL_FORCE.md` (an "XM1014 (P14l)" section; the P12u table gets an XM1014 column).

hl (`features/p14l-xm1014`):
- `content/tactical-force/tactical-force-cs.fgd`: line `12: "weapon_xm1014"` becomes `12: "weapon_xm1014 (CS XM1014) [TF]"`; the header
  comment (lines 3-5) lists item 12 XM1014 among the kept items. CRLF kept.
- New `content/tactical-force/sprites/weapon_xm1014.txt` (the M3 file with `xm1014` paths), `content/tactical-force/events/xm1014.sc`,
  `content/tactical-force/data/weapons/weapon_xm1014.json` (backWeapon slot 0 + ground).
- `scripts/import-dev-assets.bat` (section 9), `README.md` (env row), gitlink `tf-base-84`, plan, evidence.

## 6. Contract (signatures only)

```cpp
#define WEAPON_XM1014              25      // lowest free id in [16, 32); m_iId is 5 bits in delta.lst
#define XM1014_CODE                "xm1014"
#define XM1014_P_MODEL             TF_WEAPON_MODEL( XM1014_CODE, "p" )   // Precache, Deploy, PlayerWeaponModel, registry, ground
#define XM1014_MAX_CLIP            7       // [RGD] weapontype.h:193
#define XM1014_DEFAULT_GIVE        7       // [RGD] weapontype.h:161
#define XM1014_DEFAULT_CARRY       32      // Q7
#define XM1014_AMMO                "12gauge"
#define XM1014_WEIGHT              20      // [RGD] weapontype.h:222
#define XM1014_WEIGHT_KG           4.1f    // D8
#define XM1014_PELLETS             6       // [RGD] wpn_xm1014.cpp:130
#define XM1014_CONE                0.0725f // [RGD] wpn_xm1014.cpp:3
#define XM1014_DISTANCE            M3_DISTANCE              // 3000 u, the M3's curve (Q6); CS traces 3048 u
#define XM1014_PELLET_DAMAGE       ( M3_PELLET_DAMAGE * 4 / 5 )   // [human] Q6: floor( 0.8 x 15 ) = 12 (integer arithmetic floors); static_assert == 12
#define XM1014_MIN_PELLET_DAMAGE   M3_MIN_PELLET_DAMAGE     // 1, the M3's curve
#define XM1014_FULL_DAMAGE_DISTANCE M3_FULL_DAMAGE_DISTANCE // 590 u (15 m)
#define XM1014_MIN_DAMAGE_DISTANCE M3_MIN_DAMAGE_DISTANCE   // 1969 u (50 m)
#define XM1014_CYCLE_TIME          0.25f   // [RGD] wpn_xm1014.cpp:161
#define XM1014_IDLE_AFTER_SHOT     0.75f   // [RGD] wpn_xm1014.cpp:167
#define XM1014_START_RELOAD_TIME   0.55f   // [RGD] wpn_xm1014.cpp:186
#define XM1014_INSERT_TIME         0.3f    // [RGD] wpn_xm1014.cpp:186
#define XM1014_AFTER_RELOAD_TIME   tf_shoot_anim::FrameLength( 37, 30.0f )
#define XM1014_IDLE_AFTER_RELOAD   1.5f
#define XM1014_DEPLOY_DELAY        0.75f   // CS DefaultDeploy
#define XM1014_DRY_DELAY           0.2f
#define XM1014_PUNCH_MIN 3 / _MAX 5 / _AIR_MIN 7 / _AIR_MAX 10    // [RGD] wpn_xm1014.cpp:173-180
#define XM1014_CHAMBER             false   // Q7
#define XM1014_EJECTS_SHELLS       true    // D6, no delay
#define XM1014_TRIGGER_MODES       tf_trigger::kSemiOnly
#define XM1014_SHOOT_ANIM_TIME     tf_shoot_anim::FrameLength( 14, 30.0f )
#define XM1014_LAST_SHOT_ANIM      -1      // P14i: the model has none
enum xm1014_e { XM1014_IDLE = 0, XM1014_SHOOT1, XM1014_SHOOT2, XM1014_INSERT, XM1014_AFTER_RELOAD, XM1014_START_RELOAD, XM1014_DRAW };

class CXM1014WeaponContext : public CBaseWeaponContext {   // the CM3WeaponContext interface
public:
    explicit CXM1014WeaponContext( std::unique_ptr<IWeaponLayer> &&layer );
    int iItemSlot() override { return 1; }
    int GetItemInfo( ItemInfo *p ) const override;   // iSlot 0, iPosition 9, ammo 12gauge, max clip 7
    bool Deploy() override;
    const char *PlayerWeaponModel() const override { return XM1014_P_MODEL; }
    void Holster() override; void PrimaryAttack() override; void Reload() override; void WeaponIdle() override;
    void ItemPostFrameBegin() override;
    float FallbackShootAnimLength( int iAnim ) const override;
    const char *EmptySound() const override;
};
```

## 7. Accuracy and sustained fire

Default sustained values (no row in `tf_accuracy::SustainedFor`; the constructor does not call `SetSustainedAccuracy`). The XM1014 is not a
sniper or marksman weapon, so explicit values are not required.

## 8. Tests

### 8.1 New self-tests (test build)

| File | Function | Covers |
|---|---|---|
| `client/tf_weapons_selftest.cpp` | `TestXM1014` | registry row (id 25, Shotgun, Semi only, p_ model, weight, `lastShotAnim -1`); asset macros (v_, p_, fire, dryfire, sprites); ammo `12gauge`; `DefaultCarry 32 <= 64`; a new weapon gives 7 + 32; ballistics row: 12 at 0 and 590 u, linear to 1 at 1969 u, 1 at 3000 u, 0 beyond, and the pellet damage is below the M3's (15); armoury `Find( 12 )` -> `weapon_xm1014`; 6 pellets per pull; one sustained drop per pull. |
| `client/tf_accuracy_selftest.cpp` | `TestXM1014Profile` | Fixed profile 0.0725 in every tier; `SustainedFor( WEAPON_XM1014 )` equals the defaults. |
| `client/tf_trigger_selftest.cpp` | `TestXM1014Context`, `TestXM1014ModelLength` | Semi only; 0.25 s cycle; shell-by-shell reload start / insert / after timings, fire interrupts the reload; shoot anim length from the installed model within 1 ms of the fallback (SKIP when not installed). |
| `client/crosshair_selftest.cpp` | `TestXM1014Crosshair` | the P12n rule with the XM1014 cone. |
| existing loops | `TestBackWeapon`, `TestBackPenetration`, `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, P14i `TestLastShotInstalledModels` | pass with the new data file and registry row (no change to these tests). |

### 8.2 Existing tests that must change (confirmed by the human on 2026-12-01)

| # | Test | Change |
|---|---|---|
| 1 | `client/tf_trigger_selftest.cpp:213` | registry `Count() == 10` becomes `== 11` (message "11 rows") |
| 2 | `client/tf_weapons_selftest.cpp:828` | armoury `Count() == 10` becomes `== 11` |
| 3 | `client/tf_weapons_selftest.cpp:1952` | `i != 12` added to the "unmapped items" loop |
| 4 | `client/tf_weapons_selftest.cpp:1956` | armoury `Count() == 10` becomes `== 11`; the `At( index )` order checks keep their indices (the XM1014 is appended) |

Line numbers at `tf-base-79`. If the developer finds another count or list check that a new registry or armoury row breaks, it is added to
this table and the developer stops for confirmation (the rule for every existing-test change).

### 8.3 In-game checks (test build, own worktree dist)

SP `fy_dust_c11`: `give xm1014`, `tf_dev_armoury 12`; rapid semi fire logs `TFSHOT` 6 pellets, `sust=` dropping 1 per pull to 70 and
recovering in 1.5 s standing still; the reload (start, inserts, after) and an interrupting shot; the last round plays a normal shoot seq; the
weapon on the back and on the floor (screenshots, D9) for the human to approve. Listen server with a second client (third-person model,
flash, sounds). Real-build smoke run. No `Host_Error`.

## 9. Import script block (XM1014, all-or-nothing, 9 files)

| Source | Destination | SHA-256 |
|---|---|---|
| `%TF_XM1014_ADDON_DIR%\models\v_xm1014.mdl` | `models\weapons\xm1014\v_xm1014.mdl` | `624b5b53…c144` |
| `...\models\p_xm1014.mdl` | `models\weapons\xm1014\p_xm1014.mdl` | `3315470b…0ded` |
| `...\sound\weapons\xm1014-1.wav` | `sound\weapons\xm1014\xm1014.wav` | `ca2f11e2…9d35` |
| `...\sound\weapons\xm1014_insertshell.wav` | `sound\weapons\xm1014_insertshell.wav` (baked path) | `590e7197…7c7d` |
| `...\sound\weapons\xm_cock.wav` | `sound\weapons\xm_cock.wav` (baked path) | `60e367b2…7951` |
| `%CS%\sound\weapons\de_deploy.wav` | `sound\weapons\de_deploy.wav` (baked path) | `ee25642d…6884` |
| `%CS%\sound\weapons\dryfire_rifle.wav` | `sound\weapons\xm1014\dryfire_xm1014.wav` | as the M3 row (`c80e1ae2…`) |
| `%CS%\sprites\640hud12.spr` | `sprites\weapons\xm1014\select_xm1014.spr` | `0439f675…f2a5` |
| `%CS%\sprites\640hud13.spr` | `sprites\weapons\xm1014\select-active_xm1014.spr` | `185f6b23…7d6a` |

Full hashes are in section 2.1. The 12-gauge HUD icon, shell and pick-up model come from the M3 block (no duplicate destination); the
XM1014 block notes that it needs the M3 block installed. The new total is printed by the script (developer records it).

## 10. Risks

- HUD Primary slot is full after this weapon (10 positions).
- The model's idle has fps 0 (as the M3): idle is a still pose; no issue.
- Balance (Q6): 12 per pellet (72 per pull at close range) at 4 pulls per second, against the M3's 90 per pull at about one per second; tuning is a later human call.

## 11. Done when

Self-tests pass; clean x64 builds of both kinds; the in-game checks logged and the back and
floor screenshots approved by the human; no `Host_Error`; fork PR merged and tagged `tf-base-84`; the hl PR (gitlink, FGD, sprites txt,
event script, data file, import block, README) merged.
