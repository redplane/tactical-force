# P14w — MAC-10 sub-machine gun (weapon_mac10, CS armoury item 3): architecture design

- **Task:** P14w (`plans/2026-11-30_2026-12-04/p14w-mac10/`). Feature ID: **F14.20**.
- **Depends on:** **P14v** (same registry, armoury, self-test, FGD and import files; `tf_trigger::kFullAutoOnly`; `MAX_WEAPON_POSITIONS` 16; lands
  after P14v). Through it: P14k, P14i, P13l / P13p, P13t, P12u, P12m, P12z, P11d; P11c (HK USP: the .45 ACP ammo type). Fork branch
  `tf/p14w-mac10` from **`tf-base-106`** (P14v's tag), tag `tf-base-107`. hl branch `features/p14w-mac10`.
- **Status:** **BLOCKED — awaiting human decisions and confirmation:** Q-W1 (a sound-path collision with the AUG A2, section 2.1), Q-W2 (where the
  hold extension lives), and the existing-test changes of section 8.2. The architect defaults let the developer start as soon as the human
  confirms them.
- **Author:** architect agent, 2026-12-02. No production code. References: **[RGD]** ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839`
  (`wpn_shared/wpn_mac10.cpp`, `wpn_shared/wpn_tmp.cpp`, `weapons.h:1446-1464`, `weapontype.h`, `weapons.cpp:1638-1656`), fetched 2026-12-02; fork
  `tf-base-105` (`mp7.{h,cpp}`, `hk_usp.h`, `tf_player_anim.cpp`, `game_shared/npc/tf_npc_player.cpp`, `tf_weapon_registry.{h,cpp}`); the download, the
  CS install and the installed `terror.mdl` source, read as data only (headers parsed by a scratch script run with `python -I`).

## 0. Questions

| # | Question | Answer / default |
|---|---|---|
| Q1 | Code, class, HUD name | **[human]** `mac10`, `weapon_mac10`, HUD `MAC-10`. |
| Q3 | Sounds | **[human]** fire: the pack's `mac10-1.wav` at `sound/weapons/mac10/mac10.wav`; the pack's other sounds at the paths the model asks for. See Q-W1 for the one path that is already taken. |
| Q4 | Slot | **[human]** Primary, position 11; `backWeapon` slot 0 and `ground` rows, tuned on screenshots, approved by the human. |
| Q7 | Values, ammo | **[human]** CS MAC-10 values (2.2), Full-Auto only, **no chambered round** (open bolt), the existing `.45 ACP` shared with the USP, reserve per the P12m rule: **90** (3 magazines of 30; MaxCarry 100). |
| Q8 | Sustained fire | **[human]** the defaults (drop 1, min 70, stable 1.5 s / 1.2 s crouched), no `SustainedFor` row. |
| Q9 | Third-person hold | **[human]** the CS one-handed TMP / MAC-10 hold. **Checked: `terror.mdl` has it** (section 2.3). The MP7 does not change. |
| **Q-W1** | **Sound-path collision.** The MAC-10 v_ model plays `weapons/mac10_boltpull.wav` (reload f17, draw f14). That destination is already written by the **AUG A2 block** (P12r: the AUG's own v_ model plays the same file name), with the Counter Strike RED file `0494e2a4…`; the pack's file is `4cdbf5e1…` (and the CS install's `e8850cb5…`). The import script's rule is "no two rows share a destination". Options: **(A)** the MAC-10 block does not install it; the MAC-10 plays the AUG block's file (the AUG is unchanged; the MAC-10 block notes it needs the AUG block, as the XM1014 needs the M3 block); **(B)** the pack's file replaces the AUG's (the AUG's bolt pull changes sound; the AUG row's hash changes); **(C)** the import script patches the MAC-10 v_ model's two event strings to `weapons/mac10/boltpull_mac10.wav` (a new `:patchmdl` helper pinned by input and output hash, like the existing `:repair` of WAV headers) and installs the pack's file there: both weapons keep their own sound, at the cost of editing a third-party binary in the dev install. | **[architect default] (A)**: no binary edit, AUG untouched, the MAC-10 still has a MAC-10 bolt-pull sound (from CS RED). **(C)** if the human wants the pack's own bolt pull. |
| **Q-W2** | **Where the hold lives.** Today a weapon's third-person extension is the literal in its `DefaultDeploy` call, and `tf_npc_player::ExtensionFor` repeats it with a hard-coded switch (`SubmachineGun` -> `"carbine"` for the P90 else `"mp5"`), so a MAC-10 held by the test-build devplayer NPC would show the MP5 hold and `TestNpcPlayerAnim` fails. The human says the MP7 will move to the same one-handed hold later. | **[architect default]** one source per weapon: a `<W>_HOLD_EXT` constant in each weapon header, used by its `Deploy` **and** by a new trailing registry field `WeaponEntry::holdExt`; `ExtensionFor` reads `e->holdExt` (the switch goes). Behaviour of the 13 existing weapons is unchanged (the constants equal today's literals; the `TestNpcPlayerAnim` literal list stays the independent check). The MP7 change later is then one constant (section 7). Minimal alternative: keep the literals and add a `mac10` arm to the switch. |
| Q-W3 | Dry-fire click of the trigger (not a model sound) | **[architect default]** the CS `dryfire_rifle.wav` at `sound/weapons/mac10/dryfire_mac10.wav`: CS plays `dryfire_rifle` for every non-pistol, the MAC-10 included ([RGD] weapons.cpp:1638-1656). The pack's `dryfire_pistol.wav` is still installed at the path its draw animation asks for (Q3). |
| Q-W4 | Loaded weight for `tf_speed` | **[architect default] 3.5 kg** (Ingram M10 .45 2.84 kg + a loaded 30-round magazine), top speed 225 - 3.5 x 5.714 = 205 u/s. |

## 1. Goal

Add the MAC-10 as a Full-Auto .45 ACP sub-machine gun in the Primary slot (position 11), on CS armoury item 3, with the CS MAC-10 damage, spread,
recoil, cycle and reload, no chambered round, the default sustained-fire accuracy, the CS one-handed third-person hold, its p_ model on the back
and on the floor, identical on the predicting client and the server; the MP7 keeps the MP5 hold.

## 2. Findings

### 2.1 The download `m10new2\normal-sling` (read only)

`INFO.txt`: by Ritual Ent., Valve Soft., Ja_To_On_098 / Ja_Exe / Gaben_WT. `V_models\README.txt`: put the SOUNDS files in, then the models of one
texture folder; `1_CSCZ` = the Condition Zero texture (the human's choice). No licence: personal use, dev install only, never committed. Not used:
the other texture folders (`0_CSCZDS`, `2_CS16` ... `7_CSGO`), `addon_P_and_W_models` (its `p_mac10.mdl` is byte-identical to the 1_CSCZ one),
`w_mac10.mdl`, the whole `suppresor-stock` tree.

| File (under `normal-sling\V_models\`) | Size | SHA-256 | Notes |
|---|---|---|---|
| `1_CSCZ\czero_addon\models\v_mac10.mdl` | 491 636 | `a17e2b75de9be121b9b4ae72a5cb0d5a797bc2dc9f274adc5274e01c79b9537b` | Internal name `v_mac10_0.mdl`, 53 bones (own skeleton, not the CS one), 1 body part, 3 textures. **12 sequences: the normal-sling set 0-5 and the suppressor-stock set 6-11 in the same model**: **idle** (0, 1 f, still), **reload** (1, 97 f @ 31 = 3.097 s; `weapons/mac10_boltpull.wav` f17, `weapons/mac10_clipout.wav` f41, `weapons/mac10_clipin.wav` f60), **draw** (2, 37 f @ 33 = 1.091 s; `weapons/holster-1.wav` f1, `weapons/mac10_boltpull.wav` f14, `weapons/dryfire_pistol.wav` f27), **shoot** x3 (3-5, all labelled `shoot`, 23 f @ 27 = 0.815 s, event 5001 "31"), then `idle-supp-stock`, `reload-supp-stock`, `draw-supp-stock`, `shoot-supp-stock` x3 (6-11, the suppressor variant: never played, out of scope). **Att 0 (8, -14, -2) on `m10` = muzzle; att 1 (0, 0, 0) on `bolt` = shell ejection**; att 2 (8, -25, -2) on `m10` = the suppressor muzzle (unused). No last-shot sequence (no `shoot_empty` / `fire_empty` / ... name). |
| `1_CSCZ\czero_addon\models\p_mac10.mdl` | 70 208 | `f75b49c43fa93d9d5f688ee709882fbb06c57bf35b211f712948728b4bd580c0` | 13 bones (`Bip01` ... `R Hand`, `flash`, `MAC-10`), 1 sequence, att 0 on `flash`, 1 texture. |
| `1_CSCZ\czero_addon\models\w_mac10.mdl` | — | — | **not imported** |
| `SOUNDS\czero_addon\sound\weapons\mac10-1.wav` | 67 676 | `d88d12d396385668937544afed913c55a80596753613e3b18f0b1dd193a10781` | fire, 22 kHz 16-bit mono (plus LIST / id3 chunks after the data) |
| `...\mac10_clipout.wav` | 10 238 | `b9610f261cc26c9d68c26d62c153e28a5ae24dbcade42639287678b70135ddcc` | baked, 16-bit |
| `...\mac10_clipin.wav` | 40 658 | `c9b471955b103458f7b49c05fd922edcf6378c34dcf53a2d75b34f3c3b8b9cdf` | baked, 16-bit |
| `...\mac10_boltpull.wav` | 19 574 | `4cdbf5e1e8869f2b3d4d255145c66f1ffae4cfd0cb341a1271dc886bb4dc54dd` | baked; **destination taken by the AUG block (Q-W1)** |
| `...\holster-1.wav` | 13 927 | `87cdde62dc5222308bde6a653f72ce6c2755be15baeb334c9276ee759a86e98e` | baked, 8-bit. **Its data chunk is valid, but a malformed chunk header (`ISTR`, size 1.2 GB) follows the data** (risk R2). |
| `...\dryfire_pistol.wav` | 16 320 | `4654d350ab73509d5cb61c0065cdab18aa6095aba9a6369fe88c6f51e342d827` | baked (draw f27), 16-bit; differs from the CS `dryfire_pistol.wav` (`343e1461…`), which TF installs only as `hk-usp` / `glock17` dry clicks, never at this flat path |

Flat `sound\weapons\*.wav` destinations already written by the import script (28 files, checked): only `mac10_boltpull.wav` collides; `holster-1.wav`,
`dryfire_pistol.wav`, `mac10_clipout.wav`, `mac10_clipin.wav` are free.

From the CS install: `sound\weapons\dryfire_rifle.wav` (`c80e1ae2…`, pinned), `sprites\640hud14.spr` (`553e8bbc844f30b0452336a939f122c83396cae24d194ae11c2e2c12f898a41d`)
and `640hud15.spr` (`50844dc10cb16960ddf734515b5357fd410cb10b79bc803987702b14c9ad8d66`), both pinned in the AUG rows (CS `weapon_mac10.txt`: weapon
640hud14 and weapon_s 640hud15 at 0 0 170 45), `models\pshell.mdl` (`5cff2c288600c5861e1fd84b64b7c9964327a4aa796ed1a578bf965d0f7691cc`, pinned in the
Glock rows; the CS MAC-10's shell, [RGD] wpn_mac10.cpp:37). The .45 ACP HUD icon and pick-up pair exist (USP block).

### 2.2 CS 1.6 MAC-10 values ([RGD])

Clip 30 (`weapontype.h:194`), default give 30 (`:163`), weight 25 (`:224`), max speed 250 (`weapons.h:1446`; TF uses the weight rule), damage 29
(`:1447`), range modifier 0.82 (`:1448`), reload 3.15 s (`:1449`), accuracy divisor 200 (`:1450-1454`, float as every TF Rifle profile). Fire
([RGD] wpn_mac10.cpp): in the air `0.375 x acc`, else `0.03 x acc` (**no moving or ducking term**, `:67-77`); cycle 0.07 s; `acc = shots^3 / 200 + 0.6`,
max 1.65 (`:87-90`); 0.15 at deploy (`:60`), 0 after a reload (`:175`; TF keeps one rested value, 0.15, R-B2); distance 8192, penetration 1
(`:125`); `NORMAL_GUN_VOLUME`, `DIM_GUN_FLASH` (`:114-115`); dry click delay 0.2 s (`:97`); idle 2.0 s after a shot (`:144`), 20 s idle cycle
(`:190`); kick (`:146-161`, **air first**, then moving, ducking, standing): air `KickBack( 1.3, 0.55, 0.4, 0.05, 4.75, 3.75, 5 )`, moving
`( 0.9, 0.45, 0.25, 0.035, 3.5, 2.75, 7 )`, ducking `( 0.75, 0.4, 0.175, 0.03, 2.75, 2.5, 10 )`, standing `( 0.775, 0.425, 0.2, 0.03, 3.0, 2.75, 9 )`.
Third person: `DefaultDeploy( ..., "onehanded" )` (`:64`), the same extension as the TMP (`wpn_tmp.cpp:64`) and the CS pistols. Armoury item 3
(`weapons.h:84` `ARMOURY_MAC10`). Ammo `45acp` (shared with the USP in CS too).

TF damage (truncated): 29 / 26 / 23 / 19 / 15 / 13 / 8 at 0 / 250 / 500 / 1000 / 1500 / 2000 / 3000 u. Spread standing: 0.0045 at rest, 0.018 on the first
shot, 0.0495 from the 6th shot on (acc 1.65), before the sustained term; moving is the same as standing (CS).

### 2.3 The one-handed hold on `terror.mdl` (the human's note 2) — **nothing missing**

The installed CS player model (`models/player/terror/terror.mdl`, source `TF_PLAYER_MODEL_DIR`, SHA-256 `77429810…5fa0` = the pinned import row, 111
sequences) has the whole one-handed set an SMG needs:

| Sequence | Index | Frames @ fps | Length |
|---|---|---|---|
| `ref_aim_onehanded` / `crouch_aim_onehanded` | 19 / 16 | 2 @ 30 | still pose (9-blend aim) |
| `ref_shoot_onehanded` / `crouch_shoot_onehanded` | 20 / 17 | 7 @ 15 | 0.400 s |
| `ref_reload_onehanded` / `crouch_reload_onehanded` | 21 / 18 | 61 @ 30 | 2.000 s, equal frame counts (the P13h stance swap works) |

This is the set the USP, Colt and Glock already use: in CS the TMP and the MAC-10 are held exactly like a pistol (right hand, arm extended),
so the MAC-10 will look like that. The reload pose (2.0 s) is scaled to 3.15 s (rate 0.635, inside [0.1, 10]). Gait, Bomb bone and back weapon
are independent of the hold. The `carbine`, `mp5`, `ak47` and `rifle` sets are present too (used by section 7 and P14x).

### 2.4 TF fit

- **Weapon id 29** (the last free id of the 5-bit `m_iId` after the AK-47's 28; 31 avoided). After this task no id is free (P14v risk R1).
- HUD slot 1 (Primary), **position 11** (P14v raised the table to 16 positions). `iItemSlot()` 1.
- Ammo `45acp` (id 16, max carry 100, box 12, `ammo_45acp`) — no new type. Shell: the ammo-type rule (P11o) gives `TF_AMMO_SHELL( "45acp" )` =
  `models/ammo/45acp/shell_45acp.mdl`, **which does not exist yet** (the USP ejects the HL `models/shell.mdl`): this block installs the CS `pshell.mdl`
  there; the USP is not changed.
- New bullet type `BULLET_PLAYER_45ACP_MAC10` (29, 0.82, 8192): `BULLET_PLAYER_45ACP` is the USP's row (34, 0.79, 4096).
- Class `WeaponClass::SubmachineGun`: P13t flash size 0.30 (by class), the `SubmachineGun` AnimSet keeps the deploy extension (`hip == nullptr`), so
  `"onehanded"` resolves with **no `tf_player_anim` change**; `HasReloadPose` true. `tf_occlusion::MuzzleFlashType`: id 29 joins `return 30` (SMG).
- No NPC use: `NpcCanUse` needs a `tf_npc_weapon` row; none is added (the Black Ops SMG pick stays MP7 / P90).

## 3. Design decisions

| # | Decision |
|---|---|
| D1 | `CMac10WeaponContext : CBaseWeaponContext`, modelled on `CMP7WeaponContext` (Full-Auto, random shoot 3-5 seeded by the clip count, kick direction in `iuser3`), with normal volume and dim flash (CS), tracer on, **no chamber** (`MAC10_CHAMBER false`: 30 after every reload). |
| D2 | Full-Auto only: `MAC10_TRIGGER_MODES tf_trigger::kFullAutoOnly` (added by P14v). |
| D3 | Accuracy: `ProfileKind::Rifle` profile `kMac10` with zero offsets (the P90 pattern): scale `{ 0.375, 0.03, 0.03, 0.03 }` for both FireModes, offsets all 0, `accRest 0.15`, `accBase 0.6`, `accDivisor 200`, `accMax 1.65`, exponent 3, decay 0.4 / 0.0225 / 15. CS has no moving term: walking or running fire is as accurate as standing (only the sustained term, which pauses its recovery while moving, and the air tier differ). |
| D4 | Sustained fire: the defaults; the constructor does not call `SetSustainedAccuracy`; no `SustainedFor` row. |
| D5 | Kick: `mac10::KickFor( onGround, ducking, speed2D )` in the CS order (air, moving, ducking, standing) = the MP7's order, the four params of 2.2, `tf_recoil::CsKickBack`. |
| D6 | Damage: `tf_ballistics` row `{ BULLET_PLAYER_45ACP_MAC10, 29, 0.82f, 8192.0f, "MAC-10 .45 ACP" }`. |
| D7 | Shared .45 ACP: the reserve is the player's `m_rgAmmo[16]`, shared with the USP; each weapon keeps its own `m_iClip`, so reloading one never touches the other's magazine (existing behaviour of every TF weapon). A new MAC-10 brings 30 loaded + up to 90 reserve, capped at 100 (a spawned player already holds 100 for the USP, so usually +0: risk R3). |
| D8 | Last shot (P14i): `MAC10_LAST_SHOT_ANIM -1`; the last round plays a `shoot` sequence. |
| D9 | Shell: `MAC10_EJECTS_SHELLS true`, `TF_AMMO_SHELL( "45acp" )` (new file, 2.4), the P90 event offsets. |
| D10 | **Hold (Q-W2 default):** `MAC10_HOLD_EXT "onehanded"`. New trailing `WeaponEntry::holdExt` (`const char *`, never null) set on **every** registry row from a new `<W>_HOLD_EXT` constant in each weapon header (values: HK USP, Colt Python, Glock 17, MAC-10 `onehanded`; M3, XM1014 `shotgun`; MP7 `mp5`; P90 `carbine`; AWP, FAMAS G2, AUG A2, AR-10, Dragunov, AK-47 `ak47` — exactly today's `DefaultDeploy` literals). Each weapon's `Deploy` passes its `<W>_HOLD_EXT` instead of the literal. `tf_npc_player::ExtensionFor( e )` = `tf_player_anim::Resolve( ForClass( e->weaponClass ), false, e->holdExt )` (the switch and the `p90` string compare are removed). No change to `tf_player_anim::ForClass` or to `CBaseWeaponContext::PlayerAnimExtension`. |
| D11 | Weight: `MAC10_WEIGHT 25` (ItemInfo, CS), `MAC10_WEIGHT_KG 3.5f` (Q-W4). |
| D12 | Data file `content/tactical-force/data/weapons/weapon_mac10.json`: `backWeapon` slot 0 (`tf_dev_backweapon_start mac10`, hand-tune, `tf_dev_backweapon_fit mac10 save` or `tf_dev_backweapon_print save`; screenshots right side and behind-right, standing) and `ground` (`tf_dev_groundweapon_start mac10 save`, hand-tune, `tf_dev_groundweapon_print save`; screenshots standing view and close side view). The p_ model is small (a compact SMG): the back row is judged by eye, not by a fit criterion. |
| D13 | Never played: sequences 6-11 (suppressor-stock) and attachment 2. `enum mac10_e` lists all 12 so the indices are explicit. |

## 4. Database / API / environment

- Database, API: none.
- Environment variable (import script only, optional): **`TF_MAC10_ADDON_DIR`** = the download's `normal-sling\V_models` folder (holds
  `1_CSCZ\czero_addon\models` and `SOUNDS\czero_addon\sound\weapons`). Default `%USERPROFILE%\Downloads\m10new2\normal-sling\V_models`, example
  `D:\assets\m10new2\normal-sling\V_models`. Read by `scripts\import-dev-assets.bat` (header + default line); documented in its header and the README
  env table. Not secret.

## 5. Files to create / change

Fork (`tf/p14w-mac10` from `tf-base-106`):
- New `game_shared/weapons/mac10.{h,cpp}`, `server/weapons/weapon_mac10.{h,cpp}` (Spawn sets `MAC10_P_MODEL`; Precache: v_, p_, `TF_AMMO_SHELL( "45acp" )`,
  fire, `dryfire`, and the model's baked sounds `weapons/mac10_clipout.wav`, `mac10_clipin.wav`, `mac10_boltpull.wav`, `holster-1.wav`,
  `dryfire_pistol.wav`), `client/events/mac10_fire_event.{h,cpp}`.
- Change `game_shared/item_info.h` (bullet type, appended after P14v's), `tf_ballistics.cpp`, `tf_accuracy.cpp` (`kMac10` + registry row; no sustained
  row), `tf_carry.cpp`, `tf_weapon_registry.{h,cpp}` (`holdExt` member + every row + the MAC-10 row), `tf_armoury.cpp` (append
  `{ 3, "weapon_mac10", "MAC-10" }`, "appended so At( 0..12 ) keep their indices"), `tf_occlusion.cpp` (`case 29` in `return 30`),
  `game_shared/npc/tf_npc_player.cpp` (`ExtensionFor`, D10), the 13 existing weapon headers (`<W>_HOLD_EXT`) and their `Deploy` lines
  (`hk_usp`, `colt_python`, `glock17`, `awp`, `m3`, `xm1014`, `famas_g2`, `aug_a2`, `ar10`, `mp7`, `p90`, `dragunov`, `ak47` `.cpp`; the outdated
  "HL's player.mdl lacks carbine" comments in `famas_g2.cpp` / `aug_a2.cpp` are left to P14x), `client/weapon_predicting_context.cpp`,
  `client/events/game_event_manager.{h,cpp}`, `server/weapons.cpp` `W_Precache`, `server/entities/armoury_entity.cpp` (comment `3 -> weapon_mac10`),
  the self-test files of section 8, `TACTICAL_FORCE.md` (a "MAC-10 (P14w, tf-base-107)" section; the "third-person hold" text of P12z / P13b
  names `holdExt`; the P12u paragraph lists the MAC-10 among the defaults).

hl (`features/p14w-mac10`):
- FGD (CRLF kept): `3: "weapon_mac10"` -> `3: "weapon_mac10 (CS MAC-10) [TF]"`; the header comment lists `3 MAC-10` among the kept items.
- New `content/tactical-force/sprites/weapon_mac10.txt` (weapon `weapons/mac10/select_mac10` 0 0 170 45, weapon_s `weapons/mac10/select-active_mac10`
  0 0 170 45, ammo = the USP file's line `ammo/45acp/hud_45acp 96 80 24 15`, crosshair / autoaim as every file, at 320 and 640).
- New `content/tactical-force/events/mac10.sc`, new `content/tactical-force/data/weapons/weapon_mac10.json` (**listed in the plan and the PR**).
- `scripts/import-dev-assets.bat` (section 9; header env line; total and the all-or-nothing list), `README.md` (paragraph + env row), gitlink
  `tf-base-107`, plan, evidence.

## 6. Contract (signatures only)

```cpp
// game_shared/weapons/mac10.h
#define WEAPON_MAC10             29      // the last free id of the 5-bit m_iId (after the AK-47's 28; 31 avoided)
#define MAC10_CODE               "mac10"
#define MAC10_P_MODEL            TF_WEAPON_MODEL( MAC10_CODE, "p" )
#define MAC10_CLASSNAME          weapon_mac10
#define MAC10_HOLD_EXT           "onehanded"   // [human] note 2: the CS TMP / MAC-10 one-handed hold ([RGD] wpn_mac10.cpp:64); terror.mdl has the six sequences
#define MAC10_MAX_CLIP           30      // [RGD] weapontype.h:194
#define MAC10_DEFAULT_GIVE       30      // [RGD] weapontype.h:163
#define MAC10_DEFAULT_CARRY      90      // [human] Q7: P12m pattern, 3 magazines (the .45 ACP MaxCarry is 100, shared with the USP)
#define MAC10_AMMO               "45acp"
#define MAC10_WEIGHT             25      // [RGD] weapontype.h:224
#define MAC10_WEIGHT_KG          3.5f    // Q-W4
#define MAC10_CYCLE_TIME         0.07f   // [RGD] wpn_mac10.cpp:71,75
#define MAC10_RELOAD_TIME        3.15f   // [RGD] weapons.h:1449 (the model's reload is 3.097 s)
#define MAC10_DEPLOY_DELAY       0.75f
#define MAC10_DRY_DELAY          0.2f    // [RGD] wpn_mac10.cpp:97
#define MAC10_DAMAGE             29      // [RGD] weapons.h:1447
#define MAC10_RANGE_MODIFIER     0.82f   // [RGD] weapons.h:1448
#define MAC10_DISTANCE           8192.0f // [RGD] wpn_mac10.cpp:125 (penetration 1 not modelled)
#define MAC10_IDLE_AFTER_SHOT    2.0f    // [RGD] wpn_mac10.cpp:144
#define MAC10_IDLE_TIME          20.0f   // [RGD] wpn_mac10.cpp:190
#define MAC10_CHAMBER            false   // [human] Q7: open bolt, 30 after every reload
#define MAC10_EJECTS_SHELLS      true
#define MAC10_TRACER             true
#define MAC10_TRIGGER_MODES      tf_trigger::kFullAutoOnly
#define MAC10_SHOOT_ANIM_TIME    tf_shoot_anim::FrameLength( 23, 27.0f )   // shoot x3 = 0.815 s, only when the model cannot be read
enum mac10_e { MAC10_IDLE = 0, MAC10_RELOAD, MAC10_DRAW, MAC10_SHOOT1, MAC10_SHOOT2, MAC10_SHOOT3,
               MAC10_IDLE_SUPP_STOCK, MAC10_RELOAD_SUPP_STOCK, MAC10_DRAW_SUPP_STOCK,
               MAC10_SHOOT1_SUPP_STOCK, MAC10_SHOOT2_SUPP_STOCK, MAC10_SHOOT3_SUPP_STOCK };   // the model's order; 6-11 never played
#define MAC10_LAST_SHOT_ANIM     -1
namespace mac10 {
constexpr tf_recoil::CsKickParams kKickAir   = { 1.3f, 0.55f, 0.4f, 0.05f, 4.75f, 3.75f, 5 };    // [RGD] wpn_mac10.cpp:146-149
constexpr tf_recoil::CsKickParams kKickMove  = { 0.9f, 0.45f, 0.25f, 0.035f, 3.5f, 2.75f, 7 };   // :150-153
constexpr tf_recoil::CsKickParams kKickDuck  = { 0.75f, 0.4f, 0.175f, 0.03f, 2.75f, 2.5f, 10 };  // :154-157
constexpr tf_recoil::CsKickParams kKickStand = { 0.775f, 0.425f, 0.2f, 0.03f, 3.0f, 2.75f, 9 };  // :158-161
const tf_recoil::CsKickParams &KickFor( bool onGround, bool ducking, float speed2D );          // air, moving, ducking, standing
}
class CMac10WeaponContext : public CBaseWeaponContext {   // the CMP7WeaponContext interface
public:
    explicit CMac10WeaponContext( std::unique_ptr<IWeaponLayer> &&layer );   // no SetSustainedAccuracy (defaults); precaches events/mac10.sc
    int iItemSlot() override { return 1; }
    int GetItemInfo( ItemInfo *p ) const override;   // iSlot 0, iPosition 11, ammo 45acp, max clip 30, ITEM_FLAG_SELECTONEMPTY, weight 25
    bool Deploy() override;                          // DefaultDeploy( v_, MAC10_P_MODEL, MAC10_DRAW, MAC10_HOLD_EXT ), +0.75 s / idle +1.5 s
    const char *PlayerWeaponModel() const override { return MAC10_P_MODEL; }
    void PrimaryAttack() override; void SecondaryAttack() override {} void Reload() override; void WeaponIdle() override;
    float FallbackShootAnimLength( int iAnim ) const override;   // MAC10_SHOOT_ANIM_TIME for 3..5, else 0
    const char *EmptySound() const override;                     // TF_WEAPON_SOUND( "mac10", "dryfire" )
    float WeightKg() const override { return MAC10_WEIGHT_KG; }
    void WriteNetExtra( WeaponNetExtra &out ) const override; void ReadNetExtra( const WeaponNetExtra &in ) override;
    int m_iKickDirection; uint16_t m_usFireMac10;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CMac10WeaponContext> { static constexpr int32_t value = WEAPON_MAC10; };

// tf_weapon_registry.h: trailing member (Q-W2)
struct WeaponEntry { /* ... existing members ... */ int lastShotAnim; const char *holdExt; };   // holdExt: <W>_HOLD_EXT, the third-person extension its Deploy passes
// rows: { MAC10_CODE, "weapon_mac10", WEAPON_MAC10, "MAC-10", MAC10_TRIGGER_MODES, WeaponClass::SubmachineGun, MAC10_P_MODEL, MAC10_WEIGHT_KG, MAC10_LAST_SHOT_ANIM, MAC10_HOLD_EXT }
// every existing row appends its <W>_HOLD_EXT (HKUSP_HOLD_EXT "onehanded", ..., MP7_HOLD_EXT "mp5", P90_HOLD_EXT "carbine", AK47_HOLD_EXT "ak47")

// tf_accuracy
constexpr Profile kMac10 = { ProfileKind::Rifle, { 0.375f, 0.03f, 0.03f, 0.03f }, { 0.375f, 0.03f, 0.03f, 0.03f }, 0,0,0,0, 0,0,0, 0.4f, 0.0225f, 15,
    "MAC-10", {}, {}, { { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, 0.15f, 0.6f, 200.0f, 1.65f, 3 } };
// server: class CMac10 : public CBasePlayerWeapon (as CMP7)
```

## 7. Design note: moving the MP7 to the same hold later (no MP7 change in this task)

The human: "the mp7 will be held like tmp in Counter strike ... for now, mp7 is held like MP5". With D10 in place, that later task is:

1. `mp7.h`: `MP7_HOLD_EXT "mp5"` -> `"onehanded"` (the one source: `Deploy`, the registry row and the devplayer follow; the `SubmachineGun`
   AnimSet keeps the deploy extension, so no `tf_player_anim` change).
2. Existing tests that then change (human confirmation): the `TestNpcPlayerAnim` literal row `{ "mp7", "mp5" }` -> `"onehanded"`; the
   `TestReloadRateLive` row `{ "MP7", "mp5", ... }` -> `"onehanded"` (2.0 s pose at rate 0.76 for 2.63 s, inside the clamps).
3. Evidence: third-person screenshots (standing / crouched, idle / firing / reloading) of the MP7 next to the MAC-10; the MP7's p_ model is
   bone-merged on the right hand, so it follows the one-handed arm; the left hand leaves the gun (that is the CS TMP look). If the p_ model
   sits wrong in the one-handed grip it is a p_ model issue, not a code one.
4. Unaffected: the back placement (`Bomb` bone), the ground row, the Black Ops NPC (its own model and `WeaponPose::Smg` in `tf_npc_weapon`),
   the MP7's stats.

Without D10 (the minimal Q-W2 alternative), the same change needs the `mp7.cpp` literal and a second arm in `ExtensionFor`'s switch.

## 8. Tests

### 8.1 New self-tests (test build)

| File | Function | Covers |
|---|---|---|
| `client/tf_weapons_selftest.cpp` | `TestMac10` | registry row (id 29, `SubmachineGun`, Full-Auto only, p_ model, 3.5 kg, `lastShotAnim -1`, HUD `MAC-10`, `holdExt "onehanded"`, `Resolve( "mac10" )`, `FindById( 29 )`); asset macros (fire `weapons/mac10/mac10.wav`, dryfire, sprites, `TF_AMMO_SHELL( "45acp" )`); ItemInfo slot 0 / position 11 / clip 30 / ammo `45acp`; **the USP and the MAC-10 name the same ammo row** (id 16); `DefaultCarryFor( 29 ) == 90`; `ForNewWeapon` 30 + 90 capped at 100 (reserve 0 -> +90, reserve 100 -> +0); **no chamber**: reload with 10 left gives 30 (never 31), from empty 30; ballistics row 29 / 26 / 23 / 19 / 15 at 0 / 250 / 500 / 1000 / 1500 u; armoury `Find( 3 )` -> `weapon_mac10`, its p_ model; `tf_npc_weapon::SpecFor( 29 ) == nullptr` and `NpcCanUse` false; `MuzzleFlashType( 29 ) == 30`. |
| `client/tf_weapons_selftest.cpp` | `TestHoldExtRegistry` | every registry row's `holdExt` is non-null, non-empty, and equals the extension its context's `Deploy` sets (deploy each context on the client layer and compare the stored extension; if the client layer does not keep it, compare with the `<W>_HOLD_EXT` constants); `ExtensionFor( e ) == Resolve( ForClass( class ), false, e.holdExt )` for every row. |
| `client/tf_player_anim_selftest.cpp` | `TestHoldSetsInstalled` | when `terror.mdl` is installed: for every distinct `holdExt` of the registry, `{ref,crouch}_{aim,shoot,reload}_<ext>` all exist (SKIP otherwise); the MAC-10's `onehanded` reload pair has equal frame counts. |
| `client/tf_accuracy_selftest.cpp` | `TestMac10Profile` | Rifle kind, csName `MAC-10`; acc 0.15 at rest, 0.605 / 0.64 / 0.735 / 0.92 / 1.225 for 1-5 shots, 1.65 from the 6th; standing = ducking = moving = 0.03 x acc; air 0.375 x acc; Full-Auto equals Primary; `SustainedFor( WEAPON_MAC10 )` == the defaults. |
| `client/tf_trigger_selftest.cpp` | `TestMac10Context`, `TestMac10ModelLength` | Full-Auto only; held trigger every 0.07 s; one dry click per press (0.2 s); the last round plays a `shoot` sequence 3-5 and never 6-11; the kick order (air beats moving); kick direction networked; shoot length from the installed model within 1 ms (SKIP when not installed). |
| `client/crosshair_selftest.cpp` | `TestMac10Crosshair` | Spread gap from the MAC-10 profile; walking does not open it beyond standing (CS has no moving term), the air tier does. |
| `client/hud_panels_selftest.cpp` | `TestWeaponSlotTableMac10` | AK-47 (10) and MAC-10 (11) both registered; `GetNextActivePos( 0, 10 )` is the MAC-10. |
| existing loops (no change) | `TestBackWeapon` (every non-pistol row has a placement), `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestLastShotInstalledModels`, `TestWeaponNames`, `TestModelSequences` | pass with the new row, data file and installed model. |

### 8.2 Existing tests that must change (**BLOCKED — awaiting human confirmation**; line numbers at `tf-base-105`, after P14v's changes)

| # | Test | Change | Why |
|---|---|---|---|
| 1 | `client/tf_trigger_selftest.cpp:208-217` | the P14v `WEAPON_AK47` branch also counts `WEAPON_MAC10` (`autoRows == 2`); `Count() == 13` -> `14` | new Full-Auto-only row |
| 2 | `client/tf_trigger_selftest.cpp:2178-2192` | row `{ WEAPON_MAC10, -1, "MAC-10" }`; `Count() == 13` -> `14`; message "the other eleven -1" | new registry row |
| 3 | `client/tf_weapons_selftest.cpp:832` | armoury `Count() == 13` -> `14` | appended row |
| 4 | `client/tf_weapons_selftest.cpp:2046` | `i != 3` added | item 3 is mapped |
| 5 | `client/tf_weapons_selftest.cpp:2050` | armoury `Count() == 13` -> `14` (message) | appended row |
| 6 | `client/tf_npc_selftest.cpp:977-978` | literal row `{ "mac10", "onehanded" }` (the other 13 rows unchanged: D10 keeps every hold) | new registry row |
| 7 | `client/tf_player_anim_selftest.cpp:566` | `kPrimaryCodes` adds `"mac10"` | penetration check of the new back placement |
| 8 | `client/tf_player_anim_selftest.cpp:305-307` | row `{ "MAC-10", "onehanded", MAC10_RELOAD_TIME }` | reload pose of the new weapon |
| 9 | every existing test that aggregate-initialises a `tf_weapon_registry::WeaponEntry` (if any; the developer greps for `WeaponEntry{` / `WeaponEntry e =` in `client/*selftest*.cpp`) | add the `holdExt` member | the struct gains a trailing member |

The tf_ammo counts do not change (no new ammo type). Any further count or list check found by the developer is added here, and the
developer stops for confirmation.

### 8.3 In-game checks (test build, own worktree dist; P14f section 8 developer rules)

SP `fy_dust_c11`: `give mac10`, `give weapon_mac10`, `tf_dev_armoury 3`; held fire `TFSHOT fire` every 0.07 s, `sust=` down 1 per round to 70 and
back in 1.5 s still; reload from 10 and from 0 both give 30; carry a USP and a MAC-10: one `.45 ACP` reserve, reloading the MAC-10 leaves the USP's
magazine alone (and the reverse); pick-up while holding another primary refused (P11d); `switch_fire_mode` stays Full-Auto. Third person
(`tf_dev_cam_yaw 90` and behind): `TFPANIM ext=onehanded` and screenshots standing / crouched, idle / firing / reloading, next to a USP for
comparison and to the MP7 (still `mp5`). Test-build devplayer: `tf_npc_spawn type=devplayer mac10`, `tf_dev_npcplayer fire`, `tf_npc_camside`:
the NPC shows the same one-handed hold. First-person: the muzzle flash at att 0, the shell from att 1, the draw sounds (holster, bolt pull,
click). Back and floor screenshots (D12) for the human. Listen server with a second client. Real-build smoke run. No `Host_Error`.

## 9. Import script block (MAC-10, all-or-nothing, 11 files with Q-W1 (A))

`set G=%TF_MAC10_ADDON_DIR%`; block comment: the pack credits (INFO.txt), the 1_CSCZ texture choice, the unused folders and the suppressor
variant, the baked paths, and **"the v_ model also plays weapons\mac10_boltpull.wav, installed by the AUG A2 block (install it too)"** (Q-W1 A).

| Source | Destination | SHA-256 |
|---|---|---|
| `%G%\1_CSCZ\czero_addon\models\v_mac10.mdl` | `models\weapons\mac10\v_mac10.mdl` | `a17e2b75…537b` |
| `%G%\1_CSCZ\czero_addon\models\p_mac10.mdl` | `models\weapons\mac10\p_mac10.mdl` | `f75b49c4…80c0` |
| `%G%\SOUNDS\czero_addon\sound\weapons\mac10-1.wav` | `sound\weapons\mac10\mac10.wav` | `d88d12d3…0781` |
| `%G%\SOUNDS\czero_addon\sound\weapons\mac10_clipout.wav` | `sound\weapons\mac10_clipout.wav` (baked) | `b9610f26…ddcc` |
| `%G%\SOUNDS\czero_addon\sound\weapons\mac10_clipin.wav` | `sound\weapons\mac10_clipin.wav` (baked) | `c9b47195…9cdf` |
| `%G%\SOUNDS\czero_addon\sound\weapons\holster-1.wav` | `sound\weapons\holster-1.wav` (baked) | `87cdde62…e98e` |
| `%G%\SOUNDS\czero_addon\sound\weapons\dryfire_pistol.wav` | `sound\weapons\dryfire_pistol.wav` (baked) | `4654d350…d827` |
| `%CS%\sound\weapons\dryfire_rifle.wav` | `sound\weapons\mac10\dryfire_mac10.wav` | `c80e1ae2…0ed6` |
| `%CS%\sprites\640hud14.spr` | `sprites\weapons\mac10\select_mac10.spr` | `553e8bbc…a41d` |
| `%CS%\sprites\640hud15.spr` | `sprites\weapons\mac10\select-active_mac10.spr` | `50844dc1…6d66` |
| `%CS%\models\pshell.mdl` | `models\ammo\45acp\shell_45acp.mdl` | `5cff2c28…91cc` |

With Q-W1 (C) add: the pack's `mac10_boltpull.wav` (`4cdbf5e1…`) to `sound\weapons\mac10\boltpull_mac10.wav`, and the v_ row becomes a `:patchmdl`
row (source hash `a17e2b75…`, output hash recorded by the developer, the two event option strings rewritten, nothing else). With (B): one more row
to `sound\weapons\mac10_boltpull.wav` and the AUG row removed (the destination rule). New total 221 + 11 = 232 with (A).

## 10. Risks

- **R1 — Q-W1** (above): with (A) the MAC-10 bolt pull is the CS RED file, not the pack's.
- **R2 — `holster-1.wav`'s trailing chunk** claims 1.2 GB. The data chunk is first and valid, so the FWGS WAV loader (which looks for `fmt ` and
  `data`) should play it; if the evidence run logs a WAV warning or the sound is silent, the developer adds a `:repair`-style trim (output hash
  pinned) and reports it — no silent workaround.
- **R3 — shared .45 ACP cap.** MaxCarry 100 is shared with the USP that every player spawns with (100 reserve), so a new MAC-10 usually adds only its
  30 loaded rounds (3.3 magazines in total). This follows the approved answers (shared ammo, max 100); raising the .45 cap is a human call.
- R4 — weapon ids exhausted after this task (P14v R1).
- R5 — Q-W2 touches the 13 existing weapons' `Deploy` lines (one token each); every hold stays identical, checked by the literal list test and
  the evidence (`TFPANIM ext=` unchanged for the USP, MP7, P90, M3 and AWP in the smoke run).
- R6 — the v_ model's own skeleton (not the CS one): the att 0 / att 1 roles are inferred (att 2 is the same bone, further along the barrel, so it is
  the suppressor muzzle); the first-person flash and shell screenshots confirm them.

## 11. Done when

Section 8 self-tests pass; clean x64 builds of both kinds; the in-game checks logged; hold, back and floor screenshots approved by the human; real-build
smoke run; no `Host_Error`; fork PR merged and tagged `tf-base-107`; the hl PR (gitlink, FGD, sprites txt, event script, data file, import block, README)
merged.
