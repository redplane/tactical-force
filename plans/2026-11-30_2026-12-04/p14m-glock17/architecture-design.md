# P14m — Glock 17 pistol (weapon_glock17, CS armoury item 24) and the 9 mm ammo type: architecture design

- **Task:** P14m (`plans/2026-11-30_2026-12-04/p14m-glock17/`). Feature ID: none (suggested F14.13). `description.txt` is an architect DRAFT
  (approved as a process by the human on 2026-12-01).
- **Depends on:** P14i (`lastShotAnim`: the Glock plays `Fire_Empty`), P14k and **P14l** (the same registry, armoury, self-test, FGD and
  import files; lands after P14l), P11c (the USP: the pistol pattern, Pistol accuracy profile), P13p (ground row), P13t, P12u. Fork branch
  `tf/p14m-glock17` from `tf-base-84`, tag `tf-base-85`. hl branch `features/p14m-glock17`.
- **Status:** **APPROVED by the human on 2026-12-01, READY for the developer** (after P14l). Every question is answered (Q9: 28);
  the existing-test changes of section 8.2 are confirmed.
- **Author:** architect agent, 2026-12-01. No production code. References: **[RGD]** ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839`
  (`wpn_shared/wpn_glock18.cpp`, `weapons.h:1060-1093`, `weapontype.h`), fetched 2026-12-01; fork `tf-base-79` (`hk_usp.{h,cpp}`,
  `tf_ammo.cpp`, `tf_ballistics.{h,cpp}`, `tf_accuracy.cpp`); the download, read only.

## 0. Questions

| # | Question | Answer / default |
|---|---|---|
| Q1 | Code, class, HUD name | **[human 2026-12-01]** `glock17`, `weapon_glock17`, HUD `GLOCK 17`. |
| Q2 | Sustained-fire accuracy | **[human] Defaults**: no `SustainedFor` row. |
| Q3 | Magazine, damage, modes, slot | **[human]** 17 rounds; damage = CS Glock 18 25 + 10 % = 27.5, **set to 28** (Q9); semi only, no burst; Secondary slot. |
| Q4 | Animation set, texture | **[human, default]** The pack's default `models\v_glock18.mdl` (no Alternate Animations), the embedded texture (no Alternate Textures). |
| Q5 | Fire sound | **[human]** The pack's `glock18-1.wav`. |
| Q6 | 9 mm ammo | **[human]** New type `9mm`: max carry 120, box 30. |
| Q7 | NPCs | **[human] No.** |
| Q8 | Last shot | **[human, P14i]** `Fire_Empty`; the slide stays back until reload or switch. |
| Q9 | **Damage 27.5 is not a whole number.** TF's bullet table holds an integer base damage (`tf_ballistics::BulletDef::baseDamage` is `int`) and every hit is truncated to a whole number (the CS rule, `DamageAtDistance`). Options: **(a)** make the base damage a `float` for every row (a shared struct change; existing rows keep their values): the Glock then does 27.5 x 0.75^(d/500) truncated, i.e. **27 at point blank**, 23 at 250 u, 20 at 500 u; **(b)** 27; **(c)** 28. | **[human 2026-12-01] (c) 28.** Base damage stays an `int` for every weapon (no struct change). Note: the hit is truncated to a whole number *before* the head / limb multiplier (`server/tf_bullets.cpp:61`, then `player.cpp:278`), so (a) and (b) give the same damage at 0, 250, 500, 1000 and 1500 u (27, 23, 20, 15, 11) and differ by at most 1 HP at a few distances; (c) gives 28, 24, 21, 15, 11. |
| Q10 | Chambered round? The USP has one (12 + 1, human 2026-11-28). | **[human, default] Yes, 17 + 1** (a reload with a round in the chamber gives 18). |
| Q11 | Reserve a new Glock brings? | **[human, default] 51** (3 magazines of 17; max carry 120). |

## 1. Goal

Add the Glock 17 as a semi-automatic 9 mm pistol in the Secondary slot, on CS armoury item 24, with the CS Glock 18 semi-automatic
handling, 17 rounds, +10 % damage, a new 9 mm ammo type, its last-shot animation and its p_ model on the floor, identical on the predicting
client and the server.

## 2. Findings

### 2.1 The download `115_glock17\Glock 17` (read only, nothing run)

Credits.txt: models, skins and UV maps Kimono; animations Gooseman (ported by Valve), Strykerwolf (ported by Edisleado / Miesteron), Hav0c
(ported by Fisher); sounds Vunsunta; compile Anti-Death. No licence: personal use, dev install only, never committed.

| File | SHA-256 | Notes |
|---|---|---|
| `models\v_glock18.mdl` (622 088 B) | `e31b379c4e5a57fb15d5cc07c4a4ca6b25d8318899e8b3e59f4172427ae7ae16` | 41 bones; 13 sequences: Idle (2 f @ 16), Idle2, Idle3, Fire_Burst (21 f @ 40), Fire_Burst2, **Fire1 (5, 31 f @ 40)**, **Fire_Empty (6, 21 f @ 35)**, Reload (7, 76 f @ 35: `weapons/Glock17/Magout.wav` f16, `Magin.wav` f48, `Sliderelease.wav` f62), Draw (8, 50 f @ 45: `Slidepull.wav` f17), Idle4, Idle5, Draw2, Reload2. **Att 0 and att 1 are the same point** (0, -6.5, 0) on `USP_Slide-handle`: the shell starts at the muzzle attachment's point. Textures `handfinal512`, `Glock` (no flags). |
| `models\p_glock18.mdl` (286 320 B) | `31880b73ef3c131ed1c87022900af194decc17bc1129d2723d199f2697470c29` | 13 bones, att 0 `flash`. |
| `models\w_glock18.mdl` | `27c83b78…` | **not imported** |
| `sound\weapons\glock18-1.wav` | `51c053ad6bfe9d38de98ed63905be2c1956bd3963e3a78ceb3e12cb351ccff03` | fire (22 kHz 16-bit mono) |
| `sound\weapons\glock18-2.wav` | `5b1b06f7…` | not used |
| `sound\weapons\Glock17\Magout.wav` | `4927c97880388cdf4782f422fcfcdf978d0a7c2033b16c18a78e594bdc07ff1a` | baked |
| `sound\weapons\Glock17\Magin.wav` | `e1bbbde0930eb217e3b7c8410b076566f51c2e324dbad87b151baf482f9f5197` | baked |
| `sound\weapons\Glock17\Slidepull.wav` | `352f1c87cee3fa0746ce73399c9ea2710ff9c98df52ef30d4aa9e4aef60a571b` | baked |
| `sound\weapons\Glock17\Sliderelease.wav` | `cfbb1a164ef671ef9c7fddd7c78faac87a5ec53e07dbcd0e95ef4f3da47692a7` | baked |

Not used (Q4): `Alternate Animations\Hav0c\v_glock18.mdl` (`88a9fe8f…`), `Alternate Animations\Strykerwolf\v_glock18.mdl` (`dfb74618…`), the six
`Alternate Textures\...\Glock.bmp`, `Pictures\`, the `Thumbs.db` files.

From the CS install: `sound\weapons\dryfire_pistol.wav` (pinned in the USP rows), `sprites\640hud1.spr` / `640hud4.spr` (pinned; CS
`weapon_glock18.txt`: weapon 640hud1 and weapon_s 640hud4 at 0 45 170 45, ammo 640hud7 at 48 72 24 24), `sprites\640hud7.spr` (pinned),
`models\pshell.mdl` `5cff2c288600c5861e1fd84b64b7c9964327a4aa796ed1a578bf965d0f7691cc`. The 9 mm pick-up pair: the Half-Life `w_9mmclip.mdl`
/ `w_9mmclipt.mdl` (pinned in the USP rows, as CS does).

### 2.2 CS 1.6 Glock 18 values, semi-automatic ([RGD])

Clip 20 (`weapontype.h:191`; TF 17, Q3), default give 20 (`:158`), weight 5 (`:219`), max speed 250 (`weapons.h:1060`), damage 25
(`:1061`; TF 28, Q3 / Q9), range modifier 0.75 (`:1062`), reload 2.2 s (`:1063`), distance 8192, penetration 1 (`wpn_glock18.cpp`
`FireBullets3`). Semi fire: spread air 1.0, moving 0.165, ducking 0.075, standing 0.1, each x (1 - accuracy); cycle 0.2 - 0.05 = 0.15 s;
accuracy 0.9 at rest, `-= ( 0.325 - dt ) * 0.275`, clamped [0.6, 0.9]; accuracy reset to 0.9 on reload. No punch (`KickBack` dummy call).
Ammo `MAX_AMMO_9MM` 120, `AMMO_9MM_BUY` 30. Armoury item 24 (`weapons.h:105`, `ARMOURY_GLOCK18`).

### 2.3 TF fit

- Weapon id **27** (the lowest free after the XM1014's 25; 28 and 29 then remain, 31 avoided).
- HUD slot 2 (Secondary) **position 2** (USP 0, Colt 1). `iItemSlot()` 2 (as the USP and Colt).
- Ammo id **24** (the lowest free; `MAX_AMMO_SLOTS` 32), name `9mm`, display `9x19mm`, entity `ammo_9mm`, CS ammo name `9mm`.
- New bullet type appended: `BULLET_PLAYER_9MM_GLOCK17` (the legacy HL `BULLET_PLAYER_9MM` keeps its legacy path; not reused).
- Class `WeaponClass::Pistol`: P13t flash size 0.20, crosshair pistol rule, no NPC use.

## 3. Design decisions

| # | Decision |
|---|---|
| D1 | `CGlock17WeaponContext : CBaseWeaponContext`, modelled on `CHKUSPWeaponContext` (semi latch, dry click per press, `DefaultReload`, chamber flag). |
| D2 | Normal shot plays `Fire1` (the model's only single-shot sequence); the last round plays `Fire_Empty` (P14i); `WeaponIdle` plays `Idle` and returns early while `HoldsLastShotPose()`. `Fire_Burst*`, `Idle2-5`, `Draw2`, `Reload2` are never played. |
| D3 | Accuracy: `ProfileKind::Pistol` with the CS Glock semi values (2.2); default sustained-fire rule on top. |
| D4 | No view punch (CS). The P13o shot push and the P11h shell (`pshell` as `models/ammo/9mm/shell_9mm.mdl`) apply as for every weapon. The shell starts at attachment 1 = the muzzle point (2.1): accepted; if the screenshots show it wrong, an offset is a follow-up. |
| D5 | Base damage 28 (Q9, integer), range modifier 0.75, distance 8192: 28 at point blank, 24 at 250 u, 21 at 500 u, 15 at 1000 u, 11 at 1500 u (truncated, then the hitgroup multiplier). |
| D6 | Weight 0.9 kg (Glock 17 loaded, about 0.905 kg) for `tf_speed` (same as the USP). |
| D7 | Data file `content/tactical-force/data/weapons/weapon_glock17.json` with a `ground` row only (`tf_dev_groundweapon_start glock17 save`, hand-tuned, screenshots: standing view and close side view, approved by the human). No `backWeapon` row (not a Primary-slot weapon). |

## 4. Database / API / environment

- Database, API: none.
- Environment variable (import script only, optional): `TF_GLOCK17_ADDON_DIR` = the download's `Glock 17` folder (holds `models` and
  `sound`). Default `%USERPROFILE%\Downloads\115_glock17\Glock 17`. Read by `scripts\import-dev-assets.bat`; documented in its header and the
  README env table.

## 5. Files to create / change

Fork (`tf/p14m-glock17` from `tf-base-84`):
- New `game_shared/weapons/glock17.{h,cpp}`, `server/weapons/weapon_glock17.{h,cpp}`, `client/events/glock17_fire_event.{h,cpp}`.
- Change `game_shared/item_info.h` (bullet type), `tf_ballistics.cpp` (row; `BulletDef` unchanged), `tf_ammo.cpp`
  (row 24), the `ammo_9mm` pick-up entity (as `ammo_46x30`), `tf_accuracy.cpp` (profile; no sustained row), `tf_carry.cpp`,
  `tf_weapon_registry.cpp` (row with `lastShotAnim GLOCK17_FIRE_EMPTY`), `tf_armoury.cpp` (append `{ 24, "weapon_glock17", "Glock 18" }`), the
  crosshair profile table, the prediction and event registrations, CMake lists, `TACTICAL_FORCE.md` (a "Glock 17 (P14m)" section with the
  credits; the 9 mm ammo row; the P12u table column).

hl (`features/p14m-glock17`):
- FGD: add `24: "weapon_glock17 (CS Glock 18) [TF]"` between items 21 and 25; the header comment lists item 24 Glock 17 among the kept items
  and item 24 among the added ReGameDLL items. CRLF kept.
- New `content/tactical-force/sprites/weapon_glock17.txt` (weapon `weapons/glock17/select_glock17` 0 45 170 45, weapon_s
  `select-active_glock17`, ammo `ammo/9mm/hud_9mm` 48 72 24 24 at 320 and 640), `content/tactical-force/events/glock17.sc`,
  `content/tactical-force/data/weapons/weapon_glock17.json` (ground).
- `scripts/import-dev-assets.bat` (section 9), `README.md` (env row), gitlink `tf-base-85`, plan, evidence.

## 6. Contract (signatures only)

```cpp
#define WEAPON_GLOCK17             27      // lowest free id after the XM1014 (25); m_iId is 5 bits
#define GLOCK17_CODE               "glock17"
#define GLOCK17_P_MODEL            TF_WEAPON_MODEL( GLOCK17_CODE, "p" )
#define GLOCK17_MAX_CLIP           17      // [human] 2026-12-01 (CS Glock 18: 20)
#define GLOCK17_DEFAULT_GIVE       17
#define GLOCK17_DEFAULT_CARRY      51      // Q11
#define GLOCK17_CHAMBER            true    // Q10
#define GLOCK17_AMMO               "9mm"
#define GLOCK17_WEIGHT             5       // [RGD] weapontype.h:219
#define GLOCK17_WEIGHT_KG          0.9f    // D6
#define GLOCK17_DAMAGE             28      // [human] Q9 (c): CS 25 + 10 % = 27.5, set to the whole number 28
#define GLOCK17_RANGE_MODIFIER     0.75f   // [RGD] weapons.h:1062
#define GLOCK17_DISTANCE           8192.0f
#define GLOCK17_CYCLE_TIME         0.15f   // [RGD] wpn_glock18.cpp: 0.2 - 0.05 (semi)
#define GLOCK17_RELOAD_TIME        2.2f    // [RGD] weapons.h:1063
#define GLOCK17_DEPLOY_DELAY       0.75f
#define GLOCK17_TRIGGER_MODES      tf_trigger::kSemiOnly
#define GLOCK17_SHOOT_ANIM_TIME    tf_shoot_anim::FrameLength( 31, 40.0f )   // Fire1
#define GLOCK17_SHOOT_EMPTY_ANIM_TIME tf_shoot_anim::FrameLength( 21, 35.0f ) // Fire_Empty
enum glock17_e { GLOCK17_IDLE = 0, GLOCK17_IDLE2, GLOCK17_IDLE3, GLOCK17_FIRE_BURST, GLOCK17_FIRE_BURST2, GLOCK17_FIRE1,
                 GLOCK17_FIRE_EMPTY, GLOCK17_RELOAD, GLOCK17_DRAW, GLOCK17_IDLE4, GLOCK17_IDLE5, GLOCK17_DRAW2, GLOCK17_RELOAD2 };
#define GLOCK17_LAST_SHOT_ANIM     GLOCK17_FIRE_EMPTY   // P14i

class CGlock17WeaponContext : public CBaseWeaponContext {   // the CHKUSPWeaponContext interface
public:
    explicit CGlock17WeaponContext( std::unique_ptr<IWeaponLayer> &&layer );
    int iItemSlot() override { return 2; }
    int GetItemInfo( ItemInfo *p ) const override;   // iSlot 1, iPosition 2, ammo 9mm, max clip 17
    bool Deploy() override;
    const char *PlayerWeaponModel() const override { return GLOCK17_P_MODEL; }
    float WeightKg() const override { return GLOCK17_WEIGHT_KG; }
    void PrimaryAttack() override; void Reload() override; void WeaponIdle() override;
    float FallbackShootAnimLength( int iAnim ) const override;
    const char *EmptySound() const override;
};

// tf_ammo row: { 24, "9mm", "9x19mm", 120, "ammo_9mm", 30, TF_AMMO_MODEL( "9mm" ), "items/9mmclip1.wav", TF_AMMO_SPRITE( "9mm" ), "9mm" }
// tf_accuracy: constexpr Profile kGlock17 = { ProfileKind::Pistol, { 1.0f, 0.165f, 0.075f, 0.1f }, { same }, 0.6f, 0.9f, 0.325f, 0.275f, ..., "Glock 17" };
```

## 7. Accuracy and sustained fire

Default sustained values (no `SustainedFor` row, no `SetSustainedAccuracy` call). A pistol is not a sniper or marksman weapon.

## 8. Tests

### 8.1 New self-tests (test build)

| File | Function | Covers |
|---|---|---|
| `client/tf_weapons_selftest.cpp` | `TestGlock17` | registry row (id 27, Pistol, Semi only, p_ model, weight, `lastShotAnim 6`); asset macros; ammo row 24 (`9mm`, 120, box 30, `ammo_9mm`, pick-up model, CS name); `DefaultCarry 51 <= 120`; a new weapon gives 17 + 51; chamber: reload with rounds left gives 18, from empty 17; ballistics row 28 / 24 / 21 / 15 at 0 / 250 / 500 / 1000 u; armoury `Find( 24 )`. |
| `client/tf_accuracy_selftest.cpp` | `TestGlock17Profile` | the four tiers x (1 - accuracy) at accuracy 0.9 and 0.6; the decay and clamp; reset on reload; `SustainedFor( WEAPON_GLOCK17 )` equals the defaults. |
| `client/tf_trigger_selftest.cpp` | `TestGlock17Context`, `TestGlock17ModelLength` | Semi only (no burst mode in the mask); 0.15 s cycle; dry click once per press; last round -> `GLOCK17_FIRE_EMPTY` and no idle while empty; Fire1 and Fire_Empty lengths from the installed model within 1 ms of the fallbacks (SKIP when not installed). |
| `client/crosshair_selftest.cpp` | `TestGlock17Crosshair` | pistol rule. |
| existing loops | `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestWeaponDataFiles`, P14i `TestLastShotInstalledModels` | pass with the new data file and row (no change). |

### 8.2 Existing tests that must change (confirmed by the human on 2026-12-01; line numbers at `tf-base-79`, after P14l's changes)

| # | Test | Change |
|---|---|---|
| 1 | `client/tf_trigger_selftest.cpp:213` | registry `Count() == 11` (after P14l) becomes `== 12` |
| 2 | `client/tf_weapons_selftest.cpp:519` | `tf_ammo::ById( 24 ) == NULL` becomes `ById( 25 ) == NULL` (id 24 is now `9mm`) |
| 3 | `client/tf_weapons_selftest.cpp:520` | `tf_ammo::Count() == 8` becomes `== 9` |
| 4 | `client/tf_weapons_selftest.cpp:828` | armoury `Count() == 11` becomes `== 12` |
| 5 | `client/tf_weapons_selftest.cpp:1952` | `i != 24` added to the "unmapped items" loop |
| 6 | `client/tf_weapons_selftest.cpp:1956` | armoury `Count() == 11` becomes `== 12` |
| 7 | `client/tf_weapons_selftest.cpp:130` / `:656` / `:680` (entity filter counts) | only if adding `ammo_9mm` changes the filtered entity table: the counts +1 (confirmed in advance by the human; the developer records which apply) |

### 8.3 In-game checks (test build, own worktree dist)

SP `fy_dust_c11`: `give glock17`, `tf_dev_armoury 24`, `give ammo_9mm`; semi fire at the cycle limit; `TFSHOT hit` damage 28 near range
(Q9); `sust=` down 1 per shot to 70 and back in 1.5 s still; empty the magazine: screenshot right after the last round and 3 s later (slide
back held), `TFANIM shoot seq=6` on client and server; reload with a round in the chamber gives 18; the Glock on the floor (D7 screenshots).
Listen server with a second client. Real-build smoke run. No `Host_Error`.

## 9. Import script block (Glock 17, all-or-nothing, 14 files)

| Source | Destination | SHA-256 |
|---|---|---|
| `%TF_GLOCK17_ADDON_DIR%\models\v_glock18.mdl` | `models\weapons\glock17\v_glock17.mdl` | `e31b379c…ae16` |
| `...\models\p_glock18.mdl` | `models\weapons\glock17\p_glock17.mdl` | `31880b73…0c29` |
| `...\sound\weapons\glock18-1.wav` | `sound\weapons\glock17\glock17.wav` | `51c053ad…ff03` |
| `...\sound\weapons\Glock17\Magout.wav` | `sound\weapons\Glock17\Magout.wav` (baked path) | `4927c978…ff1a` |
| `...\sound\weapons\Glock17\Magin.wav` | `sound\weapons\Glock17\Magin.wav` (baked) | `e1bbbde0…f197` |
| `...\sound\weapons\Glock17\Slidepull.wav` | `sound\weapons\Glock17\Slidepull.wav` (baked) | `352f1c87…571b` |
| `...\sound\weapons\Glock17\Sliderelease.wav` | `sound\weapons\Glock17\Sliderelease.wav` (baked) | `cfbb1a16…92a7` |
| `%CS%\sound\weapons\dryfire_pistol.wav` | `sound\weapons\glock17\dryfire_glock17.wav` | as the USP row (`343e1461…`) |
| `%CS%\sprites\640hud1.spr` | `sprites\weapons\glock17\select_glock17.spr` | as the USP row |
| `%CS%\sprites\640hud4.spr` | `sprites\weapons\glock17\select-active_glock17.spr` | as the USP row |
| `%CS%\sprites\640hud7.spr` | `sprites\ammo\9mm\hud_9mm.spr` | as the USP row |
| `%CS%\models\pshell.mdl` | `models\ammo\9mm\shell_9mm.mdl` | `5cff2c28…91cc` |
| `%AMMO%\w_9mmclip.mdl` | `models\ammo\9mm\w_9mm.mdl` (ammo pick-up, kept by the P14k rule) | as the USP row (`2afde7ef…`) |
| `%AMMO%\w_9mmclipt.mdl` | `models\ammo\9mm\w_9mmT.mdl` | as the USP row (`18ce87d7…`) |

Full hashes in section 2.1 and in the existing rows. The `Glock17` baked folder keeps its capital G (the model asks for it; Windows paths
are case-insensitive). The block comment records the Credits.txt names.

## 10. Risks

- Shell ejection from the muzzle point (D4).

## 11. Done when

Self-tests pass; clean x64 builds of both kinds; the in-game checks logged and the floor
screenshots approved by the human; no `Host_Error`; fork PR merged and tagged `tf-base-85`; the hl PR (gitlink, FGD, sprites txt, event
script, data file, import block, README) merged.
