# P14v — AK-47 assault rifle (weapon_ak47, CS armoury item 4) and the 7.62x39mm ammo type: architecture design

- **Task:** P14v (`plans/2026-11-30_2026-12-04/p14v-ak47/`). Feature ID: **F14.19**.
- **Depends on:** P14m (the last weapon task: same registry, armoury, ammo, self-test and import files), P14l, P14k (no w_ model), P14i (last-shot
  rule), P13l / P13p (data file `backWeapon` and `ground` rows), P13t (muzzle flash by class), P12u (sustained fire), P12m (DefaultCarry /
  MaxCarry, replaces P12c), P12i (firing modes), P12z (CS player model hold sets), P11d (slot rule), P11f (chambered round).
  Fork branch `tf/p14v-ak47` from **`tf-base-105`** (the latest tag on 2026-12-02), tag `tf-base-106`. hl branch `features/p14v-ak47`.
- **Status:** **BLOCKED — awaiting human confirmation** of the existing-test changes in section 8.2 (the rule for every existing-test change) and of
  the architect defaults in section 0 (Q-V1 to Q-V4). Everything else is ready for the developer.
- **Author:** architect agent, 2026-12-02. No production code. References: **[RGD]** ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839`
  (`wpn_shared/wpn_ak47.cpp`, `weapons.h:701-719`, `weapontype.h`, `weapons.cpp:1638-1656`), fetched 2026-12-02; fork `tf-base-105`
  (`mp7.{h,cpp}`, `p90.{h,cpp}`, `famas_g2.h`, `tf_weapon_registry.cpp`, `tf_armoury.cpp`, `tf_ammo.cpp`, `tf_ballistics.cpp`, `tf_accuracy.cpp`,
  `tf_carry.cpp`, `tf_occlusion.cpp`, `tf_player_anim.cpp`, `client/ammohistory.h`); the download and the CS install, read as data only (headers
  parsed by a scratch script run with `python -I`, nothing in the download executed).

## 0. Questions

Q1 to Q13 of goal.md are answered (human, 2026-12-02). The rows below are the ones the design needs on top; each has an architect default
the developer uses unless the human says otherwise.

| # | Question | Answer / default |
|---|---|---|
| Q1 | Code, class, HUD name | **[human]** `ak47`, `weapon_ak47`, HUD `AK-47` (the HUD font covers `-`, as `AR-10`). |
| Q5 | Values, modes, chamber | **[human]** the CS AK-47 values (section 2.2), Full-Auto only, chambered round (30 + 1). |
| Q6 | Ammo, reserve | **[human]** new `762x39` (7.62x39mm), max carry 180, box 30, `ammo_762x39`; reserve per the P12m rule (P12c's successor): **90** (3 magazines of 30, as the FAMAS / AUG / AR-10). |
| Q8 | Sustained fire | **[human]** drop **2 %** per shot (named override), min 70 %, stable 1.5 s (1.2 s crouched). |
| Q9 | Third-person hold | **[human]** CS `"ak47"` with the Rifle set (a `WeaponClass::Rifle` row already maps to `{ ak47, rifle, reload }`; the AK has no scope, so it is always `ak47`). |
| Q-V1 | Loaded weight for `tf_speed` (not asked in goal.md) | **[architect default] 4.3 kg** (AK-47 3.47 kg + a loaded 30-round steel magazine about 0.8 kg), the P14c method. Top speed 225 - 4.3 x 5.714 = 200.4 u/s (the AUG 4.0 kg gives 202). |
| Q-V2 | The HUD weapon table holds positions 0..9 only (`client/ammohistory.h` `MAX_WEAPON_POSITIONS 10`); the AK-47 is position 10, the MAC-10 position 11. | **[architect default]** raise `MAX_WEAPON_POSITIONS` to **16** in this task (room for the MAC-10 and four more; the server sends the position in one byte, `rgSlots` is sized `+ 1`). No other HUD change: the selection menu is gone since P14p. |
| Q-V3 | `TestBackPenetration`'s `kPrimaryCodes` (`client/tf_player_anim_selftest.cpp:566`) never got `xm1014` in P14l, so the XM1014's back placement is not checked for penetration. | **[architect default]** add `"ak47"` here; adding `"xm1014"` too is a one-word fix the human may approve in the same table change (8.2 row 9). If the XM1014 then fails, the developer stops and reports (no re-tune in this task). |
| Q-V4 | CLAUDE.md and the three agent wiring blocks list the FAMAS (2 %) and AR-10 (5 %) overrides by name. | **[architect default]** no change to CLAUDE.md / agent files in this task (they say "every new weapon uses the defaults or a named override", which still holds); `TACTICAL_FORCE.md` gets the AK-47 row. The human may ask for the line to be extended. |

## 1. Goal

Add the AK-47 as a Full-Auto 7.62x39mm assault rifle in the Primary slot (position 10), on CS armoury item 4, with the CS AK-47 damage, spread,
recoil, cycle and reload, a chambered round, a 2 % sustained-fire drop, the CS `ak47` third-person hold, its p_ model on the back and on the
floor, identical on the predicting client and the server.

## 2. Findings

### 2.1 The download `avto_kalash_47\Avto_Kalash_47` (read only)

`readme.txt`: "Avtomat Kalashnikova 1947 / skin: wannabe / redistributed by: Zhadow!". No licence: personal use, dev install only, never
committed. Pictures, `Thumbs.db` and `w_ak47.mdl` are not used. **The pack has no sounds** (goal.md).

| File | Size | SHA-256 | Notes |
|---|---|---|---|
| `models\v_ak47.mdl` | 1 103 184 | `69d49b44e2a634e0e985f062a89650779748c95d4947539f4e82c6cb927fb478` | A reskin of the CS v_ak47: same 42-bone skeleton, same attachments and sequences as the CS install's `v_ak47.mdl` (`ff7c9489…`), new textures (QS_AK1-5, hands). 6 sequences in the CS `ak47_e` order: **idle1** (0, 17 f @ 30), **reload** (1, 91 f @ 37 = 2.432 s; `weapons/ak47_clipout.wav` f13, `weapons/ak47_clipin.wav` f57), **draw** (2, 31 f @ 30 = 1.0 s; `weapons/ak47_boltpull.wav` f11), **shoot1-3** (3-5, 17 f @ 20 = 0.8 s; event 5001 "22" = muzzle flash). **Att 0 (2.75, -22.5, 2.9) on `Bone 04` = muzzle, att 1 (0, -3, 0) on `Bone52` = shell** (identical to CS). No last-shot sequence. 3 body parts (as CS). |
| `models\p_ak47.mdl` | 944 604 | `8354eff2bf0f54c6baaa5ae24c66aec71a84d7bb2a170bb277410a1b0957e508` | 13 bones (`Bip01` ... `R Hand`, `flash`, `Line02`), 1 sequence, att 0 on `flash`. 5 textures (about 0.9 MB: large for a p_ model, harmless). |
| `models\w_ak47.mdl` | 942 720 | — | **not imported** (no w_ models, P14k). |

Sounds the v_ model plays from baked paths: `weapons/ak47_clipout.wav`, `weapons/ak47_clipin.wav`, `weapons/ak47_boltpull.wav`. No existing import
row writes any of them (checked: the flat `sound\weapons\*.wav` destinations of `import-dev-assets.bat` hold no `ak47_*`).

From the CS install (`CS_ROOT\cstrike`, all 22 kHz mono, valid RIFF headers):

| File | SHA-256 | Use |
|---|---|---|
| `sound\weapons\ak47-1.wav` | `76f1f571d72c1a0c30a682b7767db1d32a8282fd555498740cdadd1b7385c61e` | fire (8-bit); `ak47-2.wav` is byte-identical and not used |
| `sound\weapons\ak47_clipout.wav` | `59870ffa5e0c1b1df7e8a5c6ab40c61dfbabe385b06877db74ae46924b55cbe1` | baked |
| `sound\weapons\ak47_clipin.wav` | `1869420d5f9ca659f4c94e965c231e9c718ea800c2ffbf3dfe5f5f2df05ce847` | baked |
| `sound\weapons\ak47_boltpull.wav` | `51b6133babf6ebb5b1fba00272f05e6a54fd3cc3572874558492d2d9edfdeda4` | baked (draw) |
| `sound\weapons\dryfire_rifle.wav` | `c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6` | dry click (CS `PlayEmptySound`: every non-pistol, [RGD] weapons.cpp:1638-1656) |
| `sprites\640hud10.spr` | `65c570f7c51618557569f4f11624744ae83cd9230fb7c80d229da2f81c55b843` | select icon (CS `weapon_ak47.txt`: weapon 640hud10 0 0 170 45) |
| `sprites\640hud11.spr` | `c37897eea6139c7ee0ae98fe064fb689d34c0eb2a9c42baf8aeb6d5710f2ebc7` | select-active icon (weapon_s 640hud11 0 0 170 45) |
| `sprites\640hud7.spr` | `41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916` | 7.62 ammo icon (CS: 640hud7 at 72 72 24 24, the Dragunov's crop) |
| `models\rshell.mdl` | `6775dfe6c227b66d7f3f171b1066c6c0dbd7d6f64878021d7d68da2b62ed2e61` | rifle shell (CS AK: `rshell.mdl`, [RGD] wpn_ak47.cpp:38) |
| `valve\models\w_9mmarclip.mdl` / `w_9mmarclipt.mdl` (`%CSV%`) | `85fb3214…7d2` / `9781029e…016` (pinned in the FAMAS rows) | the 7.62x39 pick-up pair (the 5.56 / 7.62 NATO pattern) |

### 2.2 CS 1.6 AK-47 values ([RGD])

Clip 30 (`weapontype.h:212`), default give 30 (`:183`), weight 25 (`:244`), max speed 221 (`weapons.h:701`; TF uses the weight rule), damage 36
(`:702`), range modifier 0.98 (`:703`), reload 2.45 s (`:704`), accuracy divisor 200 (`:705-709`; TF uses the `REGAMEDLL_FIXES` float, as every TF
Rifle profile). Fire ([RGD] wpn_ak47.cpp): in the air `0.04 + 0.4 x acc`, moving (> 140 u/s) `0.04 + 0.07 x acc`, else `0.0275 x acc` (`:75-86`); cycle
0.0955 s (`:77-85`); `acc = shots^3 / 200 + 0.35`, max 1.25 (`:97-100`); 0.2 at deploy and after a reload (`:61`, `:180`); distance 8192,
penetration 2 (`:132`, not modelled in TF); dry click delay 0.2 s (`:107`); idle 1.9 s after a shot (`:154`), 20 s idle cycle (`:193`); kick
(`:156-171`, **moving is tested first**, then air, ducking, standing): moving `KickBack( 1.5, 0.45, 0.225, 0.05, 6.5, 2.5, 7 )`, air
`( 2.0, 1.0, 0.5, 0.35, 9.0, 6.0, 5 )`, ducking `( 0.9, 0.35, 0.15, 0.025, 5.5, 1.5, 9 )`, standing `( 1.0, 0.375, 0.175, 0.0375, 5.75, 1.75, 8 )`.
Third person: `DefaultDeploy( ..., "ak47" )` (`:65`). Armoury item 4 (`weapons.h:85` `ARMOURY_AK47` in `ArmouryItemPack`, 0-based after MP5NAVY,
TMP, P90, MAC10). Ammo `762Nato` max 90, buy 30 (`weapontype.h:255`, `:313`; TF: own type, Q6).

Resulting TF damage (`DamageAtDistance`, truncated): 36 / 35 / 35 / 34 / 33 / 31 / 30 at 0 / 250 / 500 / 1000 / 2000 / 3000 / 4096 u.
Spread standing: 0.0055 at rest, 0.0098 on the first shot, 0.0344 from the 6th shot on (acc 1.25), before the sustained-fire term.

### 2.3 TF fit (fork `tf-base-105`)

- **Weapon id 28**: ids 16-27 and 30 are used, 31 is avoided (HL `WEAPON_SUIT`), so **28 and 29 are the last free ids** of the 5-bit `m_iId`
  (`game_dir/delta.lst:24,282`). The MAC-10 (P14w) takes 29. A weapon after these two needs the `delta.lst` widening (risk R1).
- HUD slot 1 (Primary), **position 10** (0 dev primary, 1 AWP, 2 M3, 3 FAMAS, 4 AUG, 5 AR-10, 6 MP7, 7 P90, 8 Dragunov, 9 XM1014). Needs Q-V2.
- `iItemSlot()` 1 (server item list = HUD slot + 1).
- **Ammo id 25** (the lowest free after 9mm 24; `MAX_AMMO_SLOTS` 32): name `762x39`, display `7.62x39mm`, entity `ammo_762x39`, CS ammo name `""`
  (the CS AK shares `762Nato` with the G3SG1; TF's `762Nato` row is the Dragunov's, so the AK row names none, as the MP7's 4.6x30).
- New bullet type `BULLET_PLAYER_762X39_AK47` appended to `Bullet` (`game_shared/item_info.h`, after `BULLET_PLAYER_9MM_GLOCK17`).
- Class `WeaponClass::Rifle`: P13t flash size 0.40 (by class, no change), hold `ak47` (by class), not an NPC weapon (no `tf_npc_weapon` row).
- `tf_occlusion::MuzzleFlashType` is a per-id switch (P13q): id 28 joins the `return 30` row (assault-rifle flash, as the FAMAS / AUG).
- Third-person reload pose: `ref_/crouch_reload_ak47` (91 f @ 30 = 3.0 s) scaled to 2.45 s (rate 1.224, inside [0.1, 10]).

## 3. Design decisions

| # | Decision |
|---|---|
| D1 | `CAK47WeaponContext : CBaseWeaponContext`, modelled on `CMP7WeaponContext` (Full-Auto, random shoot1-3 seeded by the clip count, `DefaultReload` with the chamber flag, kick direction in `iuser3`), without the MP7's suppression (normal volume, bright flash, tracer). |
| D2 | Full-Auto only: a new named mode table `tf_trigger::kFullAutoOnly = { kFullAuto, kFullAuto }` next to `kSemiOnly` (`tf_trigger_mode.h`; same value as `kLegacyAuto`, which keeps its "context states nothing" meaning). `switch_fire_mode` does nothing (single-mode rule of P12i); the armoury gives Full-Auto (`ArmouryMode`). |
| D3 | Accuracy: `ProfileKind::Rifle` profile `kAK47` = the CS formula (2.2): scale `{ 0.4, 0.07, 0.0275, 0.0275 }`, offsets `{ 0.04, 0.04, 0, 0 }` for **both** FireModes (Full-Auto maps to Secondary in the Rifle kind; CS has no full-auto term, so both offsets are equal, as the AUG), `accRest 0.2`, `accBase 0.35`, `accDivisor 200`, `accMax 1.25`, exponent 3, decay 0.4 / 0.0225 / cap 15 (the P10a decay of every Rifle profile). TF keeps the linear speed blend (R-B3) and one rested value after a reload (R-B2). `accMax` above 1 is the CS value (the Rifle code does not clamp to 1). |
| D4 | Sustained fire: `SetSustainedAccuracy( AK47_MIN_ACCURACY 70, AK47_ACCURACY_DROP 2, AK47_ACCURACY_STABLE_TIME 1.5 )` in the constructor **and** a `tf_accuracy::kSustainedRegistry` row `{ WEAPON_AK47, { 70, 2, 1.5, kSustainedMaxSpread, 2 } }` (burst drop = drop: no Burst mode). Every round is one drop. |
| D5 | Kick: `ak47::KickFor( onGround, ducking, speed2D )` with the CS order (speed2D > 0 first, then not on the ground, then ducking, else standing) and the four `tf_recoil::CsKickParams` of 2.2, through `tf_recoil::CsKickBack` with `m_accuracy.shots` (as the MP7). |
| D6 | Damage: `tf_ballistics` row `{ BULLET_PLAYER_762X39_AK47, 36, 0.98f, 8192.0f, "AK-47 7.62x39" }` (CsPower falloff). |
| D7 | Chamber (P11f): `AK47_CHAMBER true`: a reload with rounds left gives 31, from empty 30. Drop and pick-up keep `m_iClip` (existing weaponbox path). |
| D8 | Last shot (P14i): `AK47_LAST_SHOT_ANIM -1`: the last round plays shoot1-3; `WeaponIdle` keeps the `HoldsLastShotPose()` early return (harmless at -1). |
| D9 | Shell: `AK47_EJECTS_SHELLS true`, `TF_AMMO_SHELL( "762x39" )` (= CS `rshell`), ejected at once with the rifle offsets of the P90 / FAMAS event (up -8, forward 4, right 6). |
| D10 | Third person: `DefaultDeploy( ..., "ak47" )`; `tf_player_anim::ForClass( Rifle )` already resolves `ak47` (no `tf_player_anim` change). `tf_npc_player::ExtensionFor` gives `ak47` by its default branch (no change; the literal list of `TestNpcPlayerAnim` gets the row, 8.2). |
| D11 | Weight: `AK47_WEIGHT 25` (ItemInfo, CS), `AK47_WEIGHT_KG 4.3f` (Q-V1). |
| D12 | Data file `content/tactical-force/data/weapons/weapon_ak47.json`: `backWeapon` slot 0 row (start with `tf_dev_backweapon_start ak47`, hand-tune with `tf_dev_backweapon_id` / `_ofs` / `_ang`, `tf_dev_backweapon_fit ak47 save` or `tf_dev_backweapon_print save`) judged from screenshots right side and behind-right, standing; `ground` row (`tf_dev_groundweapon_start ak47 save`, hand-tune, `tf_dev_groundweapon_print save`) judged from a standing view and a close side view. The human approves both by screenshot. |
| D13 | HUD table: `MAX_WEAPON_POSITIONS` 10 -> 16 (Q-V2). |
| D14 | No NPC use: no `tf_npc_weapon` row (so `NpcCanUse` is false). |

## 4. Database / API / environment

- Database, API: none.
- Environment variable (import script only, optional): **`TF_AK47_ADDON_DIR`** = the download folder holding `models`. Default
  `%USERPROFILE%\Downloads\avto_kalash_47\Avto_Kalash_47`, example `D:\assets\avto_kalash_47\Avto_Kalash_47`. Read by
  `scripts\import-dev-assets.bat` (header comment + `if "%TF_AK47_ADDON_DIR%"==""` default line); documented in its header and the README env table.
  Not secret. The CS sounds and sprites come from the existing `CS_ROOT` / `%CS%` / `%CSV%`.

## 5. Files to create / change

Fork (`tf/p14v-ak47` from `tf-base-105`):
- New `game_shared/weapons/ak47.{h,cpp}` (context, constants, `ak47::KickFor`), `server/weapons/weapon_ak47.{h,cpp}` (entity: Spawn sets
  `AK47_P_MODEL`, Precache: v_, p_, `TF_AMMO_SHELL( "762x39" )`, fire sound, `dryfire`, the three baked sounds), `server/entities/ammo_762x39.{h,cpp}`
  (as `ammo_9mm`), `client/events/ak47_fire_event.{h,cpp}` (as the P90 event, tracer on).
- Change `game_shared/item_info.h` (bullet type), `game_shared/weapons/tf_trigger_mode.h` (`kFullAutoOnly` + static_assert),
  `tf_ammo.cpp` (row 25), `tf_ballistics.cpp` (row), `tf_accuracy.cpp` (`kAK47`, registry row, sustained row), `tf_carry.cpp` (row),
  `tf_weapon_registry.cpp` (row), `tf_armoury.cpp` (append `{ 4, "weapon_ak47", "AK-47" }`, comment "appended so At( 0..11 ) keep their indices"),
  `tf_occlusion.cpp` (`case 28` in the `return 30` row), `client/ammohistory.h` (`MAX_WEAPON_POSITIONS 16`, comment P14v),
  `client/weapon_predicting_context.cpp` (include + `case WEAPON_AK47`), `client/events/game_event_manager.{h,cpp}` (`RegisterAK47Events`, hook
  `TF_WEAPON_EVENT( "ak47" )`), `server/weapons.cpp` `W_Precache` (`weapon_ak47`, `ammo_762x39`), `server/entities/armoury_entity.cpp` (header
  comment `4 -> weapon_ak47`), the self-test files of section 8, `TACTICAL_FORCE.md` (an "AK-47 (P14v, tf-base-106)" section; the 7.62x39 ammo
  row; the P12u paragraph names the AK-47's 2 % override). CMake lists only if the fork does not glob (P14m added no CMake line: the
  developer checks).

hl (`features/p14v-ak47`):
- `content/tactical-force/tactical-force-cs.fgd` (CRLF kept): line `4: "weapon_ak47"` becomes `4: "weapon_ak47 (CS AK-47) [TF]"`; the header comment
  (lines 3-6) lists `4 AK-47` among the kept items (in item order: "Items 0 HK MP7, 2 FN P90, 4 AK-47, 7 AUG A2, ...").
- New `content/tactical-force/sprites/weapon_ak47.txt` (10 lines, the P90 file's layout: weapon `weapons/ak47/select_ak47` 0 0 170 45, weapon_s
  `weapons/ak47/select-active_ak47` 0 0 170 45, ammo `ammo/762x39/hud_762x39` 72 72 24 24, crosshair / autoaim as every file, at 320 and 640).
- New `content/tactical-force/events/ak47.sc` (the one-line comment file of the other events).
- New `content/tactical-force/data/weapons/weapon_ak47.json` (`version` 1, `class` `weapon_ak47`, `backWeapon` slot 0, `ground`), tuned on screenshots
  (D12). **Listed in the plan and the PR** (CLAUDE.md rule).
- `scripts/import-dev-assets.bat` (section 9; header env line; exit-code comment total 208 -> 221 and "the AK-47 files (13)" in the
  all-or-nothing list), `README.md` (an AK-47 paragraph like the XM1014's, an env table row), gitlink `tf-base-106`, plan, evidence.

## 6. Contract (signatures only)

```cpp
// game_shared/weapons/ak47.h
#define WEAPON_AK47              28      // lowest free id in [16, 32) after the Glock 17 (27); with the MAC-10 (29) the 5-bit m_iId is full
#define AK47_CODE                "ak47"
#define AK47_P_MODEL             TF_WEAPON_MODEL( AK47_CODE, "p" )   // Precache, Spawn, Deploy, PlayerWeaponModel, registry, ground
#define AK47_CLASSNAME           weapon_ak47
#define AK47_MAX_CLIP            30      // [RGD] weapontype.h:212
#define AK47_DEFAULT_GIVE        30      // [RGD] weapontype.h:183
#define AK47_DEFAULT_CARRY       90      // [human] Q6: P12m pattern, 3 magazines (MaxCarry 180)
#define AK47_AMMO                "762x39"
#define AK47_WEIGHT              25      // [RGD] weapontype.h:244
#define AK47_WEIGHT_KG           4.3f    // Q-V1
#define AK47_CYCLE_TIME          0.0955f // [RGD] wpn_ak47.cpp:77-85
#define AK47_RELOAD_TIME         2.45f   // [RGD] weapons.h:704 (the model's reload is 2.432 s)
#define AK47_DEPLOY_DELAY        0.75f   // CS DefaultDeploy
#define AK47_DRY_DELAY           0.2f    // [RGD] wpn_ak47.cpp:107
#define AK47_DAMAGE              36      // [RGD] weapons.h:702
#define AK47_RANGE_MODIFIER      0.98f   // [RGD] weapons.h:703
#define AK47_DISTANCE            8192.0f // [RGD] wpn_ak47.cpp:132 (penetration 2 not modelled)
#define AK47_IDLE_AFTER_SHOT     1.9f    // [RGD] wpn_ak47.cpp:154
#define AK47_IDLE_TIME           20.0f   // [RGD] wpn_ak47.cpp:193
#define AK47_CHAMBER             true    // [human] Q5
#define AK47_EJECTS_SHELLS       true
#define AK47_TRACER              true
#define AK47_TRIGGER_MODES       tf_trigger::kFullAutoOnly                 // [human] Q5
#define AK47_MIN_ACCURACY        70.0f   // [human] Q8: the default
#define AK47_ACCURACY_DROP       2.0f    // [human] Q8: 2 percentage points per shot (the default is 1)
#define AK47_ACCURACY_STABLE_TIME 1.5f   // [human] Q8: the default (1.2 s crouched)
#define AK47_SHOOT_ANIM_TIME     tf_shoot_anim::FrameLength( 17, 20.0f )  // shoot1-3 = 0.8 s, only when the model cannot be read
enum ak47_e { AK47_IDLE1 = 0, AK47_RELOAD, AK47_DRAW, AK47_SHOOT1, AK47_SHOOT2, AK47_SHOOT3 };   // [RGD] weapons.h:711-719 = the model
#define AK47_LAST_SHOT_ANIM      -1      // P14i: the model has none
namespace ak47 {
constexpr tf_recoil::CsKickParams kKickMove  = { 1.5f, 0.45f, 0.225f, 0.05f, 6.5f, 2.5f, 7 };      // [RGD] wpn_ak47.cpp:156-158
constexpr tf_recoil::CsKickParams kKickAir   = { 2.0f, 1.0f, 0.5f, 0.35f, 9.0f, 6.0f, 5 };         // :160-162
constexpr tf_recoil::CsKickParams kKickDuck  = { 0.9f, 0.35f, 0.15f, 0.025f, 5.5f, 1.5f, 9 };      // :164-166
constexpr tf_recoil::CsKickParams kKickStand = { 1.0f, 0.375f, 0.175f, 0.0375f, 5.75f, 1.75f, 8 }; // :168-170
const tf_recoil::CsKickParams &KickFor( bool onGround, bool ducking, float speed2D );   // speed2D > 0 first (CS order), then air, ducking, standing
}
class CAK47WeaponContext : public CBaseWeaponContext {   // the CMP7WeaponContext interface
public:
    explicit CAK47WeaponContext( std::unique_ptr<IWeaponLayer> &&layer );   // SetSustainedAccuracy( 70, 2, 1.5 ); precaches events/ak47.sc
    int iItemSlot() override { return 1; }
    int GetItemInfo( ItemInfo *p ) const override;   // iSlot 0, iPosition 10, ammo 762x39 (iMaxAmmo1 = its maxCarry), max clip 30, ITEM_FLAG_SELECTONEMPTY, weight 25
    bool Deploy() override;                          // DefaultDeploy( v_, AK47_P_MODEL, AK47_DRAW, "ak47" ), next attack +0.75 s, idle +1.5 s
    const char *PlayerWeaponModel() const override { return AK47_P_MODEL; }
    void PrimaryAttack() override; void SecondaryAttack() override {} void Reload() override; void WeaponIdle() override;
    float FallbackShootAnimLength( int iAnim ) const override;   // AK47_SHOOT_ANIM_TIME for shoot1-3, else 0
    const char *EmptySound() const override;                     // TF_WEAPON_SOUND( "ak47", "dryfire" )
    float WeightKg() const override { return AK47_WEIGHT_KG; }
    void WriteNetExtra( WeaponNetExtra &out ) const override;    // iuser3 = m_iKickDirection
    void ReadNetExtra( const WeaponNetExtra &in ) override;
    int m_iKickDirection; uint16_t m_usFireAK47;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CAK47WeaponContext> { static constexpr int32_t value = WEAPON_AK47; };

// game_shared/weapons/tf_trigger_mode.h
constexpr ModeDef kFullAutoOnly = { kFullAuto, kFullAuto };   // P14v: the AK-47 and the MAC-10 (Full-Auto only, no switch)
// tf_weapon_registry row
{ AK47_CODE, "weapon_ak47", WEAPON_AK47, "AK-47", AK47_TRIGGER_MODES, WeaponClass::Rifle, AK47_P_MODEL, AK47_WEIGHT_KG, AK47_LAST_SHOT_ANIM },
// tf_ammo row (id 25)
{ 25, "762x39", "7.62x39mm", 180, "ammo_762x39", 30, TF_AMMO_MODEL( "762x39" ), "items/9mmclip1.wav", TF_AMMO_SPRITE( "762x39" ), "" },
// tf_accuracy
constexpr Profile kAK47 = { ProfileKind::Rifle, { 0.4f, 0.07f, 0.0275f, 0.0275f }, { 0.4f, 0.07f, 0.0275f, 0.0275f }, 0,0,0,0, 0,0,0, 0.4f, 0.0225f, 15,
    "AK-47", {}, {}, { { 0.04f, 0.04f, 0.0f, 0.0f }, { 0.04f, 0.04f, 0.0f, 0.0f }, 0.2f, 0.35f, 200.0f, 1.25f, 3 } };
// server: class CAK47 : public CBasePlayerWeapon (as CMP7); class CAmmo762x39 : public CBasePlayerAmmo (as CAmmo9mm)
```

`PrimaryAttack` follows `CMP7WeaponContext::PrimaryAttack` line for line with: `m_iWeaponVolume = NORMAL_GUN_VOLUME`, `m_iWeaponFlash = BRIGHT_GUN_FLASH`,
bullet `BULLET_PLAYER_762X39_AK47`, distance `AK47_DISTANCE`, idle `AK47_IDLE_AFTER_SHOT`, cycle `AK47_CYCLE_TIME`, `ak47::KickFor`. The `TFSHOT` log
lines stay.

## 7. Accuracy and sustained fire

The AK-47 is a rifle, not a sniper or marksman weapon; it sets the human's named override (2 %) with min and stable time at the defaults (D4).
At the 0.0955 s cycle, 15 rounds take sustained from 100 to 70 (2 x 15) in 1.4 s; standing still it recovers in 1.5 s (1.2 s crouched), paused
while moving.

## 8. Tests

### 8.1 New self-tests (test build)

| File | Function | Covers |
|---|---|---|
| `client/tf_weapons_selftest.cpp` | `TestAK47` | registry row (id 28, `Rifle`, mask == `kFullAuto` only and default Full-Auto, p_ model, 4.3 kg, `lastShotAnim -1`, HUD `AK-47`, `Resolve( "ak47" )` and `Resolve( "weapon_ak47" )`, `FindById( 28 )`); asset macros (v_, p_, fire `weapons/ak47/ak47.wav`, `dryfire`, sprites); ItemInfo slot 0 / position 10 / clip 30 / ammo `762x39`; ammo row 25 (`762x39`, `7.62x39mm`, 180, `ammo_762x39`, box 30, pick-up model, sprite, empty CS name) and no other registry weapon uses `762x39`; `DefaultCarryFor( 28 ) == 90 <= 180`; `ForNewWeapon` gives 30 + 90 (and + 0 at the 180 cap); chamber: reload with rounds left gives 31, from empty 30; ballistics row 36 / 35 / 35 / 34 / 33 / 30 at 0 / 250 / 500 / 1000 / 2000 / 4096 u; armoury `Find( 4 )` -> `weapon_ak47`, its p_ model, CS name `AK-47`; `tf_npc_weapon::SpecFor( 28 ) == nullptr`; `tf_occlusion::MuzzleFlashType( 28 ) == 30`. |
| `client/tf_accuracy_selftest.cpp` | `TestAK47Profile`, `TestAK47Sustained` | Rifle kind, csName `AK-47`; acc 0.2 at rest, 0.355 / 0.39 / 0.485 / 0.67 / 0.975 for 1-5 counted shots, 1.25 from the 6th; spread standing 0.0275 x acc, moving 0.04 + 0.07 x acc, air 0.04 + 0.4 x acc; Full-Auto (Secondary) equals Primary; `SustainedFor( WEAPON_AK47 )` == { 70, 2, 1.5, 0.10, 2 } and equals the constructor's values; 15 shots from 100 reach 70 and stay; recovery 1.5 s still, 1.2 s crouched, none while moving. |
| `client/tf_trigger_selftest.cpp` | `TestAK47Context`, `TestAK47ModelLength` | Full-Auto only (`switch_fire_mode` keeps Full-Auto); a held trigger fires every 0.0955 s; one dry click per press at clip 0 with a 0.2 s delay; the last round plays shoot1-3 (no last-shot pose); `ak47::KickFor` order (moving beats air); kick direction round-trips through `WriteNetExtra` / `ReadNetExtra`; shoot length from the installed model within 1 ms of the fallback (SKIP when not installed). |
| `client/tf_trigger_selftest.cpp` | `TestTriggerFullAutoOnly` | `kFullAutoOnly` is valid, single-mode, `ArmouryMode` gives Full-Auto, `NextSupported` stays Full-Auto. |
| `client/crosshair_selftest.cpp` | `TestAK47Crosshair` | Spread gap (default) from the AK profile: grows with the counted shots, rest smaller than the 6th shot. |
| `client/hud_panels_selftest.cpp` | `TestWeaponSlotTableAK47` | with `MAX_WEAPON_POSITIONS` 16: pistol + AK-47 (slot 0, position 10): `GetFirstPos( 0 )` finds it; `GetNextActivePos( 0, 9 )` after the XM1014 is the AK-47. |
| existing loops (no change) | `TestBackWeapon`, `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, P14i `TestLastShotInstalledModels`, `TestWeaponNames`, `TestWeaponSlotTable` | pass with the new registry row, data file and installed model. |

### 8.2 Existing tests that must change (**BLOCKED — awaiting human confirmation**; line numbers at `tf-base-105`)

| # | Test | Change | Why |
|---|---|---|---|
| 1 | `client/tf_trigger_selftest.cpp:208-217` | a branch `else if( e.weaponId == WEAPON_AK47 ) autoRows++;` (checked in `TestAK47Context`); `Count() == 12` -> `13` ("13 rows"); the second Check adds `&& autoRows == 1` | every other row must be Semi only, the AK is Full-Auto only |
| 2 | `client/tf_trigger_selftest.cpp:2178-2192` (`TestLastShotRegistry`) | row `{ WEAPON_AK47, -1, "AK-47" }`; `Count() == 12` -> `13`; message "the other ten -1" | new registry row |
| 3 | `client/tf_weapons_selftest.cpp:523` | `tf_ammo::ById( 25 ) == NULL` -> `ById( 26 ) == NULL` (id 25 is now `762x39`), message updated | new ammo id |
| 4 | `client/tf_weapons_selftest.cpp:524` | `tf_ammo::Count() == 9` -> `10` ("ten rows") | new ammo row |
| 5 | `client/tf_weapons_selftest.cpp:832` | armoury `Count() == 12` -> `13` | appended armoury row |
| 6 | `client/tf_weapons_selftest.cpp:2046` | `i != 4` added to the "unmapped items" loop | item 4 is mapped |
| 7 | `client/tf_weapons_selftest.cpp:2050` | armoury `Count() == 12` -> `13` (message "Count 13", the `At( 0..9 )` order checks unchanged: the AK is appended) | appended armoury row |
| 8 | `client/tf_npc_selftest.cpp:977-978` (`TestNpcPlayerAnim`) | literal list row `{ "ak47", "ak47" }` | every registry row needs a literal hold row |
| 9 | `client/tf_player_anim_selftest.cpp:566` (`kPrimaryCodes`) | add `"ak47"` (and `"xm1014"` if the human approves Q-V3) | penetration check of the new back placement |
| 10 | `client/tf_player_anim_selftest.cpp:305-307` (`TestReloadRateLive` list) | row `{ "AK-47", "ak47", AK47_RELOAD_TIME }` | the reload pose of the new weapon |
| 11 | `client/tf_weapons_selftest.cpp:134` / `:660` / `:684` (entity filter counts) | only if adding `ammo_762x39` changes the filtered entity table (P14m's `ammo_9mm` did not): counts +1, the developer records which apply | conditional |

If the developer finds another count or list check that the new registry, armoury or ammo row breaks, it is added here and the developer stops
for confirmation.

### 8.3 In-game checks (test build, own worktree dist; P14f section 8 developer rules)

SP `fy_dust_c11` (`scripts\run.bat x64 +map fy_dust_c11`): `give ak47`, `give weapon_ak47`, `tf_dev_armoury 4`, `give ammo_762x39`; held fire logs
`TFSHOT fire` every 0.0955 s and `sust=` falling 2 per round to 70, recovering in 1.5 s standing still (paused while walking); reload with rounds
left gives 31, from empty 30; `switch_fire_mode` stays Full-Auto; pick-up while holding another primary is refused (P11d); a 7.62x39 box without
an AK and at 180; drop and pick-up keep the clip and chamber. Third person (`tf_dev_cam_yaw`): the `ak47` hold standing and crouched, idle,
firing and reloading (`TFPANIM ext=ak47`). Back and floor screenshots (D12) for the human. Listen server `+maxplayers 4` with a second client:
third-person model, muzzle flash, tracer, sounds (fire, clip out / in, bolt pull on draw). Real-build smoke run. No `Host_Error`.

## 9. Import script block (AK-47, all-or-nothing, 13 files)

Placed after the Glock 17 block, `set G=%TF_AK47_ADDON_DIR%`, `set M3OK=1`, 13 `:check` then 13 `:row`, `goto ak47_done` / `:ak47_skipped` echo
"AK-47 skipped: a source is missing or differs; no AK-47 file installed". Block comment: pack name and readme credit (skin wannabe,
redistributed by Zhadow!), no sounds in the pack, the baked paths, `w_ak47.mdl` not used.

| Source | Destination | SHA-256 |
|---|---|---|
| `%TF_AK47_ADDON_DIR%\models\v_ak47.mdl` | `models\weapons\ak47\v_ak47.mdl` | `69d49b44…b478` |
| `%TF_AK47_ADDON_DIR%\models\p_ak47.mdl` | `models\weapons\ak47\p_ak47.mdl` | `8354eff2…e508` |
| `%CS%\sound\weapons\ak47-1.wav` | `sound\weapons\ak47\ak47.wav` | `76f1f571…c61e` |
| `%CS%\sound\weapons\ak47_clipout.wav` | `sound\weapons\ak47_clipout.wav` (baked) | `59870ffa…cbe1` |
| `%CS%\sound\weapons\ak47_clipin.wav` | `sound\weapons\ak47_clipin.wav` (baked) | `1869420d…e847` |
| `%CS%\sound\weapons\ak47_boltpull.wav` | `sound\weapons\ak47_boltpull.wav` (baked) | `51b6133b…eda4` |
| `%CS%\sound\weapons\dryfire_rifle.wav` | `sound\weapons\ak47\dryfire_ak47.wav` | `c80e1ae2…0ed6` |
| `%CS%\sprites\640hud10.spr` | `sprites\weapons\ak47\select_ak47.spr` | `65c570f7…b843` |
| `%CS%\sprites\640hud11.spr` | `sprites\weapons\ak47\select-active_ak47.spr` | `c37897ee…ebc7` |
| `%CS%\sprites\640hud7.spr` | `sprites\ammo\762x39\hud_762x39.spr` | `41236e63…8916` |
| `%CS%\models\rshell.mdl` | `models\ammo\762x39\shell_762x39.mdl` | `6775dfe6…2e61` |
| `%CSV%\w_9mmarclip.mdl` | `models\ammo\762x39\w_762x39.mdl` (ammo pick-up, kept by P14k) | `85fb3214…f7d2` |
| `%CSV%\w_9mmarclipt.mdl` | `models\ammo\762x39\w_762x39T.mdl` | `9781029e…4016` |

Full hashes are in section 2.1 and the existing FAMAS rows. No destination is shared with another block. New total 221 (the developer records the
printed number).

## 10. Risks

- **R1 — weapon ids exhausted.** After P14v (28) and P14w (29) the 5-bit `m_iId` has no free id (31 avoided). The next weapon needs the fork
  `delta.lst` widening of `m_iId` (both lines 24 and 282, 5 -> 6 bits; `tf_back_weapon::kMaxId` and its self-test "an id above 31 is refused" move
  with it) — no engine change. Not part of this task.
- R2 — `accMax` 1.25 (CS) makes the 6th+ round spread 0.034 standing before the sustained term; with the 2 % drop the AK is clearly the least
  accurate rifle under sustained fire, as the human asked. Balance is a later human call.
- R3 — the p_ model is about 0.9 MB (5 textures) for a third-person and floor model; harmless on PC.
- R4 — the CS fire sound is 8-bit (as every CS 1.6 sound); accepted by Q2.

## 11. Done when

Section 8 self-tests pass; clean x64 builds of both kinds; the in-game checks logged; back and floor screenshots approved by the human; real-build
smoke run; no `Host_Error`; fork PR merged and tagged `tf-base-106`; the hl PR (gitlink, FGD, sprites txt, event script, data file, import block,
README) merged.
