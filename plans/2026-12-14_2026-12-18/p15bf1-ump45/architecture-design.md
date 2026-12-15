# P15bf.1: the UMP-45 (CS UMP45 handling; Semi and Full-Auto; .45 ACP; chambered round), loadout, bots, armoury item 23: architecture design

- **Task:** P15bf.1 (`plans/2026-12-14_2026-12-18/p15bf1-ump45/`). Feature ID: **F15bf.1** (`features.md`, P15bf). Goal: `../p15bf-ump45/goal.md` (approved 2026-12-15, 12 of 12 questions resolved).
- **Depends on:** none open. Builds on done work: **P15aw** (the TMP: the Semi / Full-Auto SMG template, `SemiModeChecks`), **P15ay.2 / P15ay.4** (the Galil: the latest new-weapon template, model-baked sound names, the all-or-nothing sound block with its own download env var), **P15az.5** (the ballistic shield: id 43, HUD position 19, armoury table 24 rows, registry 31 rows), **P15ba.8** (`tf_ballistics::BulletForWeapon`), P15au.1 (`CBasePlayerGun`), P14w / P15an (the MAC-10: the other .45 ACP SMG, its own bullet row, `DIM_GUN_FLASH`), P13c (the P90: the Rifle profile with exponent 2, the `carbine` hold), P11f / P15v (chamber), P12e / P12p (armoury), P13l / P13p (data files, p_ as world model), P15aq.1 (loadout catalogue), P15as.3 / .5 (knife, fy_ / aim_), P14b (bot classes), P15ac `:convert` (stereo -> 16-bit mono).
- **Branches:** fork `redplane/PrimeXT` **`tf/p15bf1-ump45`** from the **next `tf-base-N` tag at implementation time** (`tf-base-235` today; P15be.1, the client intermission crash, may take `tf-base-236` first: branch from whatever tag is latest when the work starts, rebase onto a newer one before the PR), PR into `master`, merge, tag `tf-base-N+1`; hl **`features/p15bf1-ump45`** from `main` bumps the `game/primext` gitlink and carries the content (FGD, data file, sprite txt, event script), the `scripts/import-dev-assets.bat` change, README, this plan and its evidence. No engine change, no mainui change. Work in a git worktree with its own `dist` (never the human's `dist\x64`).
- **Status: READY.** The main session approved the goal on the human's authorization (2026-12-15). Every CS value of the goal was verified against ReGameDLL_CS `1f16a7f2` (section 1); no number differs, four behaviours the goal did not state are taken from the source (D5). The existing self-test changes of section 8.2 are routine consequences of adding a weapon and armoury item 23 (the same kind the Galil and the TMP made); the developer re-lists them in the implementation plan. Section 10 lists three points the human may revisit; none blocks.
- **Author:** architect agent, 2026-12-15. No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Identity | Class **`weapon_ump45`** (the CS class name: a CS map's `weapon_ump45` and the `game_player_equip` key give the TF UMP-45, no alias), asset code **`ump-45`** (class = `weapon_` + code without hyphens), wire token `ump45`, fire event `ump45` (`events/ump45.sc`), display name **"UMP-45"**, registry HUD name `"UMP-45"`; skins folder `build_ump45`, so the import line is `call :skin ump-45 ump45`. Data file `weapon_ump45.json`. Files: `game_shared/weapons/ump45.{h,cpp}` (the `mp5.h` / `mac10.h` / `p90.h` naming: code without hyphens), `server/weapons/weapon_ump45.{h,cpp}`, `client/events/ump45_fire_event.{h,cpp}`; classes `CUMP45WeaponContext`, `CUMP45`, `CUMP45FireEvent`; macro prefix `UMP45_` (no existing `UMP45_` macro in the fork, checked). | goal Q1 |
| D2 | Weapon id | `WEAPON_UMP45 44`: the next free id after the ballistic shield's 43 (6-bit `m_iId`; 59-63 are test-build dev weapons). | goal Q1 |
| D3 | Slot / HUD | **Primary** (`iSlot 0`, key 1, `iItemSlot() 1`), **position 20** (0-19 taken: ... 18 Galil, 19 shield), `ITEM_FLAG_SELECTONEMPTY` (every TF primary; CS has `iFlags 0`), `iWeight 25` ([RGD] `weapontype.h:229`). | goal Q1 |
| D4 | Fire modes | `ModeDef{ kSemi \| kFullAuto, kFullAuto, BurstDef{} }` (the TMP / MAC-10 table): born in **Full-Auto**, T toggles Semi <-> Full-Auto, `ArmouryMode` gives Full-Auto; never Burst. | goal Q3 |
| D5 | Handling numbers | All CS UMP45 ([RGD] section 1). Taken from the source where the goal is silent: (a) the muzzle flash is **`DIM_GUN_FLASH`** ([RGD] `wpn_ump45.cpp:139`, as the MAC-10), report `NORMAL_GUN_VOLUME`; (b) the accuracy rests at **0** after Spawn, Deploy **and Reload** (`:13`, `:64`, `:179-180`), so `accRest 0` (the first round of a burst has no accuracy spread, as in CS); (c) the CS integer division of retail builds is not copied: ReGameDLL with `REGAMEDLL_FIXES` divides by `210.0f` (`weapons.h:1934-1938`), the float path the MAC-10 / TMP / Galil took; (d) the KickBack moving test is `speed2D > 0` and the order is air, moving, ducking, standing (`:150-165`). | CS reference |
| D6 | Ammo | The existing **`45acp`** type (`tf_ammo.cpp:24`, id 16, MaxCarry 100, shared with the HK USP and the MAC-10). Give 25, a new UMP-45 brings **75** reserve (3 magazines). A new bullet row **`BULLET_PLAYER_45ACP_UMP45`** (30 / 0.82 / 8192), **appended** to `Bullet` after `BULLET_PLAYER_556_GALIL` (value 31); `BULLET_PLAYER_45ACP` (the USP, 34 / 0.79 / 4096) and `BULLET_PLAYER_45ACP_MAC10` (29 / 0.82 / 8192) are not reused. Shell `TF_AMMO_SHELL( "45acp" )` (installed by the HK USP block; the MAC-10 ejects it). | goal Q4 |
| D7 | Chamber, accuracy, RPM | `UMP45_CHAMBER true` (25 + 1; CLAUDE.md chamber rule, not a named exception); sustained accuracy: the **defaults** (no `SetSustainedAccuracy`, no `SustainedFor` row); rate of fire: none (0 / 0, the 0.1 s cycle, 600 RPM). | goal Q6, CLAUDE.md |
| D8 | Hold, class | `UMP45_HOLD_EXT "carbine"` ([RGD] `wpn_ump45.cpp:68`; terror.mdl has the carbine set, used by the P90 and the AUG A1), `WeaponClass::SubmachineGun`. | goal Q1 |
| D9 | Weight | `UMP45_WEIGHT_KG 3.0f` (about 2.3 kg empty + a loaded 25-round magazine about 0.7 kg); `tf_speed::PenaltyFromWeight( 3.0 )` = 3 x 3.746 = 11.2 u/s, so **136.3 u/s** in hand (MP5 3.4 kg: 134.8; MAC-10 3.5 kg: 134.4). | goal Q5 |
| D10 | Armoury | CS item **23** (`ARMOURY_UMP45`, [RGD] `weapons.h:104`: the enum starts at `ARMOURY_MP5NAVY` = 0 on `:81`, so `:104` is 23): new row `{ 23, "weapon_ump45", "UMP45" }` **appended** (index 24, after the shield, so `At( 0..23 )` keep their indices). Item 23 was never used as an "unmapped" probe (the probes use 16), so only the "others" loop and the counts change (section 8.2). | goal Q7 |
| D11 | Sounds | New env var **`TF_UMP45_SOUND_DIR`** (default `%USERPROFILE%\Downloads\acogump\sound\weapons\ump45`) and an **all-or-nothing UMP-45 block** (section 4.3): fire `ump45-1.wav` -> `sound\weapons\ump-45\ump-45.wav` (**converted** to 16-bit mono); the model's baked flat paths: `ump45_clipout.wav` and `ump45_clipin.wav` -> `sound\weapons\ump45_clipout.wav` / `ump45_clipin.wav` (**converted**), `ump45_boltpull.wav` / `ump45_boltslap.wav` -> `sound\weapons\ump45_boltpull.wav` / `ump45_boltslap.wav` (already mono: plain rows); dry click CS `dryfire_rifle.wav` -> `sound\weapons\ump-45\dryfire_ump-45.wav`. Not installed: `ump45_boltback.wav`, `boltpull.wav`, `boltrelease.wav`. No existing row writes to a `ump45` / `ump-45` path (checked 2026-12-15). | goal Q8 |
| D12 | HUD icons | The CS UMP45 has **one** HUD cell for both states: CS `sprites\weapon_ump45.txt` uses `640hud16 0 0 170 45` for `weapon` **and** `weapon_s` (checked on the installed CS; `640hud17` / `640hud18`, the Galil's pair, hold no UMP). So `640hud16.spr` is installed twice: `sprites\weapons\ump-45\select_ump-45.spr` and `select-active_ump-45.spr` (two rows, one source, two destinations; the select-active icon looks like the select one, as in CS). Ammo icon `ammo/45acp/hud_45acp 96 80 24 15` (the MAC-10 row). | goal Q9; CS source |
| D13 | Back / ground rows | `content/tactical-force/data/weapons/weapon_ump45.json`: `backWeapon` slot 0 (the `Bomb` frame; start with `tf_dev_backweapon_start ump-45` or `tf_dev_backweapon_fit ump-45 save`, then `tf_dev_backweapon_id` / `_ofs` / `_ang`, `tf_dev_backweapon_print save`) and `ground` (`tf_dev_groundweapon_start ump-45 save`, then `_id` / `_ofs` / `_ang`, `tf_dev_groundweapon_print save`), judged by eye on screenshots placed **side by side with the MP5's** (`weapon_mp5navy.json`, same camera, same pose). | goal Q11, CLAUDE.md |
| D14 | Bots | `{ WEAPON_UMP45, BotClass::SubMachineGunner }` (with the MP7, MP5, P90, MAC-10, TMP); a bot's default spawn loadout stays the HK USP and the knife. MP only. | goal Q10 |
| D15 | Models | The human's `build_ump45\v_ump45.mdl` and `p_ump45.mdl` are used as they are (no recompile: their baked sound paths are what D11 installs). `p_ump45_prev.mdl` and everything else in the folder is never read. | goal |

## 1. The CS 1.6 UMP45, verified (ReGameDLL_CS `1f16a7f2`, read only)

Sources: `regamedll/dlls/wpn_shared/wpn_ump45.cpp`, `regamedll/dlls/weapons.h`, `regamedll/dlls/weapontype.h`, fetched read-only from `github.com/s1lentq/ReGameDLL_CS` at `1f16a7f2` on 2026-12-15 (`wpn_ump45.cpp` is not on this machine; `weapons.h` matches the local copy `.tools\p10a\weapons.h` at the lines used), and `regamedll/dlls/weapons.cpp` from the local `.tools\p10a\weapons.cpp` (the copy every TF weapon cites).

| Value | Source | Goal | TF |
|---|---|---|---|
| Damage 30 | `weapons.h:1931` `UMP45_DAMAGE 30.0f`; used `wpn_ump45.cpp:124-127` | 30 | `UMP45_DAMAGE 30` |
| Range modifier 0.82 | `weapons.h:1932` `UMP45_RANGE_MODIFER 0.82f`; `wpn_ump45.cpp:127` | 0.82 | `UMP45_RANGE_MODIFIER 0.82f` |
| Distance 8192, penetration 1, bullet `BULLET_PLAYER_45ACP` | `wpn_ump45.cpp:126` `FireBullets3( ..., flSpread, 8192, 1, BULLET_PLAYER_45ACP, ... )` | 8192, pen. 1 | `UMP45_DISTANCE 8192`; penetration not modelled; own TF bullet row (D6) |
| Spread in the air `0.24 x acc` | `wpn_ump45.cpp:73-76` | 0.24 | profile air tier 0.24 |
| Spread on the ground `0.04 x acc` (no moving, no ducking term) | `wpn_ump45.cpp:77-80` | 0.04 | move = duck = stand 0.04 |
| Cycle 0.1 s (both branches) | `wpn_ump45.cpp:75`, `:79`, applied `:141` | 0.1 | `UMP45_CYCLE_TIME 0.1f` (Semi and Full-Auto) |
| Accuracy `shots^2 / 210 + 0.5`, max 1.0 | `wpn_ump45.cpp:91-94`; divisor `weapons.h:1934-1938` (`210.0f` with `REGAMEDLL_FIXES`, int `210` without) | same | Rifle profile base 0.5, divisor 210 (float, D5c), max 1.0, exponent 2 |
| Accuracy 0 at rest | `wpn_ump45.cpp:13` (Spawn), `:64` (Deploy), `:179-180` (Reload: accuracy and shots 0) | "starts at 0" | `accRest 0` (deploy and reload, D5b) |
| Shots-fired decay | `weapons.cpp:1129` (0.4 s), `:1145-1148` (one per 0.0225 s) | - | decayDelay 0.4, decayStep 0.0225, cap 15 (every TF Rifle profile) |
| KickBack air | `wpn_ump45.cpp:150-153` `0.125, 0.65, 0.55, 0.0475, 5.5, 4.0, 10` | same | `ump45::kKickAir` |
| KickBack moving (`velocity.Length2D() > 0`) | `wpn_ump45.cpp:154-157` `0.55, 0.3, 0.225, 0.03, 3.5, 2.5, 10` | same | `kKickMove` |
| KickBack ducking | `wpn_ump45.cpp:158-161` `0.25, 0.175, 0.125, 0.02, 2.25, 1.25, 10` | same | `kKickDuck` |
| KickBack standing | `wpn_ump45.cpp:162-165` `0.275, 0.2, 0.15, 0.0225, 2.5, 1.5, 10` | same | `kKickStand` |
| Magazine 25, give 25 | `weapontype.h:198` `UMP45_MAX_CLIP 25`, `:168` `UMP45_DEFAULT_GIVE 25`; `wpn_ump45.cpp:12`, `:52` | 25 | `UMP45_MAX_CLIP 25`, give 25 (+1 chambered after a reload with a round left) |
| .45 ACP carry 100 | `weapontype.h:256` `MAX_AMMO_45ACP 100`; `wpn_ump45.cpp:45-49` (`"45acp"`) | 100 | existing `45acp` row |
| Reload 3.5 s | `weapons.h:1933` `UMP45_RELOAD_TIME 3.5f`; `wpn_ump45.cpp:175` | 3.5 | `UMP45_RELOAD_TIME 3.5f`: NPC / third-person fallback only; the model's `reload` 2.5625 s and `reload_empty` 3.4063 s are used |
| Deploy 0.75 s | `weapons.cpp:1509` (CS `DefaultDeploy`, every weapon) | "CS deploy time" | fallback only: the model's `draw` 1.0333 s, `draw_initial` 1.5 s |
| Dry fire 0.2 s | `wpn_ump45.cpp:96-101` | 0.2 | `UMP45_DRY_DELAY 0.2f`, one click per press (the TF gun base) |
| Max speed 250, weight 25 | `weapons.h:1930`; `weapontype.h:229` | 250 / 25 | speed from 3.0 kg (D9); `iWeight 25` |
| Hold `carbine` | `wpn_ump45.cpp:68` | carbine | `UMP45_HOLD_EXT "carbine"` |
| Volume / flash | `wpn_ump45.cpp:138-139` `NORMAL_GUN_VOLUME`, `DIM_GUN_FLASH` | (not stated) | same (D5a) |
| Armoury item 23 | `weapons.h:81-104` (`ARMOURY_MP5NAVY` 0 ... `ARMOURY_UMP45` 23) | 23 | D10 |
| CS id / slot / position | `weapontype.h:45` `WEAPON_UMP45` (CS 12); `wpn_ump45.cpp:53-54` slot 0, position 15 | - | TF id 44, position 20 (D2, D3) |

**Differences from the goal: none in the numbers.** Recorded for the PR: (1) the flash is dim (the goal did not say); (2) the rest accuracy is also 0 after a reload, not only at the start; (3) the divisor is the float 210.0 of ReGameDLL with `REGAMEDLL_FIXES`; retail CS divides integers, so there the accuracy stays 0.5 for shots 1 to 14 and jumps to 1.0 at shot 15, while the float formula climbs smoothly and reaches 1.0 at shot 11 (the MAC-10 / TMP / Galil precedent); (4) CS computes the spread from the accuracy left by the **previous** shot (`:73-80` before `:91`), which is what the TF Rifle kind does (`RifleAccuracy( k )` with k the shots counted before this one). Things CS does that TF replaces by its own rules: the CS 250 speed (real weight), no chamber (25 + 1), Full-Auto only (Semi added), `iFlags 0` (SELECTONEMPTY), the 20 s idle timer (`NamedWeaponIdle`).

## 2. Behaviour (per value, with its source)

| Property | Value | Source |
|---|---|---|
| Slot / HUD | Primary, key 1, `iSlot 0`, `iPosition 20`, `iItemSlot() 1`, `ITEM_FLAG_SELECTONEMPTY`, `iWeight 25` | D3 |
| Magazine | 25 (+1 chambered after a reload with a round loaded; 25 from empty) | section 1; D7 |
| Give / reserve | 25 / 75, ammo `45acp` (MaxCarry 100 shared with the USP and the MAC-10) | D6 |
| Cycle | 0.1 s (600 RPM), Semi and Full-Auto; born in Full-Auto | section 1; D4 |
| Damage | 30, range modifier 0.82, distance 8192, one hit per round | section 1 |
| Spread | profile `kUMP45`, Rifle kind: scale air 0.24 / move 0.04 / duck 0.04 / stand 0.04 (both modes equal), offsets 0, acc rest 0, base 0.5, divisor 210, max 1.0, exponent 2, decay 0.4 / 0.0225, cap 15 | section 1 |
| Recoil | `ump45::KickFor` (air, moving `speed2D > 0`, ducking, standing in that priority), `tf_recoil::CsKickBack`, kick direction in `iuser3` | section 1 |
| Sustained accuracy | defaults: drop 1 % per round, min 70 %, stable 1.5 s (1.2 s crouched), paused while moving | D7 |
| Dry fire | one click per press, 0.2 s, `weapons/ump-45/dryfire_ump-45.wav`; a Full-Auto burst that empties the magazine ends with `shoot_empty`, the next press clicks once | the TMP pattern |
| Animations | named 11-set (`kFromSet`, `SendNamedShootAnim`, `NamedWeaponIdle`), fallbacks only when the model cannot be read; `target_view` tilt automatic (draw up to 3.6 deg, reload 4.0, holster 2.6) | P15p / P15u / P15r |
| Model lengths (s) | draw / draw_empty 1.0333, draw_initial 1.5, shoot / shoot_empty 0.7, reload 2.5625, reload_empty 3.4063, holster / holster_empty 0.4333, idle / idle_empty loop (2.5833) | section 3 |
| Third person | hold `"carbine"`, `WeaponClass::SubmachineGun`; the human's p_ model; on the back while not in hand (D13) | D8 |
| Report / flash | `NORMAL_GUN_VOLUME`, `DIM_GUN_FLASH`, `EF_MUZZLEFLASH`, tracer on; v_ event 5001 option 11 (sprite 1); occlusion flash radius 30 (the SMG row) | D5; the model |
| Shells | ejected (v_ attachment 1), `TF_AMMO_SHELL( "45acp" )`; first-person offsets `UMP45_SHELL_UP / _FORWARD / _RIGHT` start at the MP5's (-8, 10, 6) (a full-length SMG on the AK-47 placement), tuned by eye on a shot screenshot | P11h |
| Speed | `tf_speed::PenaltyFromWeight( 3.0 kg )`: 136.3 u/s in hand | D9 |
| Sounds | fire `weapons/ump-45/ump-45.wav`; model-played `weapons/ump45_boltpull.wav`, `ump45_boltslap.wav`, `ump45_clipout.wav`, `ump45_clipin.wav`; a missing file only prints the engine's `S_LoadSound` warning | D11 |

SP / MP: shared weapon-context and table code; the loadout, armoury, drop, pick-up and back-weapon paths are already shared (P14z, P15aq.1). Bots are MP only. Not on the as_ ban list (not a sniper rifle or shield: no `tf_vip_rules` change). On fy_ / aim_ maps it is not given at spawn (melee only, P15as.5) but can be picked up.

## 3. The human's models (read from `D:\big-projects\tactical-force\skins\build_ump45`, read only)

`v_ump45.mdl` (IDST v10, SHA-256 `06162a26...`, read from the compiled file 2026-12-15):

| index | name | frames | fps | length (s) | loop | events |
|---|---|---|---|---|---|---|
| 0 | idle | 32 | 12 | 2.5833 | yes | |
| 1 | idle_empty | 32 | 12 | 2.5833 | yes | |
| 2 | draw | 32 | 30 | 1.0333 | | |
| 3 | draw_initial | 46 | 30 | 1.5 | | 5004 @21 `weapons/ump45_boltpull.wav`, @28 `weapons/ump45_boltslap.wav` |
| 4 | draw_empty | 32 | 30 | 1.0333 | | |
| 5 | shoot | 22 | 30 | 0.7 | | 5001 @0 option 11 |
| 6 | shoot_empty | 22 | 30 | 0.7 | | 5001 @0 option 11 |
| 7 | reload | 83 | 32 | 2.5625 | | 5004 @12 `weapons/ump45_clipout.wav`, @62 `weapons/ump45_clipin.wav` |
| 8 | reload_empty | 110 | 32 | 3.4063 | | as reload, plus @84 `weapons/ump45_boltslap.wav` |
| 9 | holster | 14 | 30 | 0.4333 | | |
| 10 | holster_empty | 14 | 30 | 0.4333 | | |

Attachments: 0 muzzle and 1 shell ejection (both on the `smdimport` gun bone), 2 `silencer_mount`, 3 `scope_mount`, 4-6 `target_view`. Bodies: `studio` (gun, `ump`), `hands`.
`p_ump45.mdl` (SHA-256 `abb0dcbc...`): `idle` and `idle_empty` (1 frame each, loop), attachments 0 `flash`, 1 `eject`, 2-6 as the v_. The hashes are recorded for the evidence only; they are not pinned (the human rebuilds these files; `:skin` copies whatever is there).

## 4. Contract

### 4.1 `game_shared/weapons/ump45.h` (new; template `tmp.h` for the Semi / Full-Auto shape, `mac10.h` for the .45 ACP and dim flash)

```cpp
#define WEAPON_UMP45		44	// the next free id of the 6-bit m_iId range after the ballistic shield's 43 (59-63 are test-build dev weapons)
#define UMP45_CODE		"ump-45"	// class weapon_ump45 = weapon_ + code without hyphens; models/weapons/ump-45/{v,p}_ump-45.mdl; skins folder build_ump45
#define UMP45_P_MODEL		TF_WEAPON_MODEL( UMP45_CODE, "p" )	// the one source of the p_ model (Precache, Spawn, Deploy, PlayerWeaponModel, registry, ground, armoury, back)
#define UMP45_HOLD_EXT		"carbine"	// [RGD] wpn_ump45.cpp:68
#define UMP45_CLASSNAME		weapon_ump45
#define UMP45_MAX_CLIP		25	// [RGD] weapontype.h:198
#define UMP45_DEFAULT_GIVE	25	// [RGD] weapontype.h:168
#define UMP45_DEFAULT_CARRY	75	// 3 magazines (the .45 ACP carry limit is 100, shared with the HK USP and the MAC-10)
#define UMP45_AMMO		"45acp"
#define UMP45_WEIGHT		25	// [RGD] weapontype.h:229
#define UMP45_WEIGHT_KG		3.0f	// D9: about 2.3 kg empty + a loaded 25-round magazine about 0.7 kg
#define UMP45_CYCLE_TIME	0.1f	// [RGD] wpn_ump45.cpp:75,79
#define UMP45_RELOAD_TIME	3.5f	// [RGD] weapons.h:1933 (NPC / third-person fallback; the named set reads the model)
#define UMP45_DRY_DELAY		0.2f	// [RGD] wpn_ump45.cpp:101
#define UMP45_DAMAGE		30	// [RGD] weapons.h:1931
#define UMP45_RANGE_MODIFIER	0.82f	// [RGD] weapons.h:1932 UMP45_RANGE_MODIFER
#define UMP45_DISTANCE		8192.0f	// [RGD] wpn_ump45.cpp:126 (penetration 1 is not modelled)
#define UMP45_CHAMBER		true	// CLAUDE.md chamber rule: 25 + 1 after a reload with a round left, 25 from empty
#define UMP45_EJECTS_SHELLS	true
#define UMP45_TRACER		true
#define UMP45_TRIGGER_MODES	tf_trigger::ModeDef{ tf_trigger::kSemi | tf_trigger::kFullAuto, tf_trigger::kFullAuto, tf_trigger::BurstDef{} }	// goal Q3: Semi and Full-Auto, born in Full-Auto
static_assert( tf_trigger::IsValidDef( UMP45_TRIGGER_MODES ), "P15bf.1: the UMP-45 mode table is valid" );
// sustained-fire accuracy: the defaults (no override named, so no SustainedFor row)
// used only when the model cannot be read; frame counts and fps of the human's v_ump45.qc
#define UMP45_SHOOT_ANIM_TIME		tf_shoot_anim::FrameLength( 22, 30.0f )	// shoot, shoot_empty: 0.7 s
#define UMP45_DRAW_ANIM_TIME		tf_shoot_anim::FrameLength( 32, 30.0f )	// draw, draw_empty: 1.0333 s
#define UMP45_DRAW_INITIAL_ANIM_TIME	tf_shoot_anim::FrameLength( 46, 30.0f )	// draw_initial (charging handle): 1.5 s
#define UMP45_RELOAD_ANIM_TIME		tf_shoot_anim::FrameLength( 83, 32.0f )	// reload: 2.5625 s
#define UMP45_RELOAD_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 110, 32.0f )	// reload_empty: 3.4063 s
#define UMP45_HOLSTER_ANIM_TIME		tf_shoot_anim::FrameLength( 14, 30.0f )	// holster, holster_empty: 0.4333 s
#define UMP45_NAMED_ANIMS	true	// the model plays weapons/ump45_boltpull, ump45_boltslap, ump45_clipout, ump45_clipin from baked flat paths
#define UMP45_LAST_SHOT_ANIM	-1
#define UMP45_SHELL_UP		-8.0f	// start values (the MP5's); tuned by eye on a first-person shot screenshot
#define UMP45_SHELL_FORWARD	10.0f
#define UMP45_SHELL_RIGHT	6.0f

namespace ump45
{
// [RGD] wpn_ump45.cpp:150-165 KickBack( up_base, lat_base, up_mod, lat_mod, up_max, lat_max, dir_change )
constexpr tf_recoil::CsKickParams kKickAir = { 0.125f, 0.65f, 0.55f, 0.0475f, 5.5f, 4.0f, 10 };
constexpr tf_recoil::CsKickParams kKickMove = { 0.55f, 0.3f, 0.225f, 0.03f, 3.5f, 2.5f, 10 };	// speed2D > 0
constexpr tf_recoil::CsKickParams kKickDuck = { 0.25f, 0.175f, 0.125f, 0.02f, 2.25f, 1.25f, 10 };
constexpr tf_recoil::CsKickParams kKickStand = { 0.275f, 0.2f, 0.15f, 0.0225f, 2.5f, 1.5f, 10 };
const tf_recoil::CsKickParams &KickFor( bool onGround, bool ducking, float speed2D );	// air, then moving (speed2D > 0), then ducking, else standing (the TMP order)
}

class CUMP45WeaponContext : public CBasePlayerGun
{
public:
	CUMP45WeaponContext() = delete;
	CUMP45WeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// CBasePlayerGun( layer, UMP45_CHAMBER, UMP45_EJECTS_SHELLS, UMP45_TRIGGER_MODES ); m_iDefaultAmmo, m_iId, the "ump45" event
	int iItemSlot() override { return 1; }
	int GetItemInfo( ItemInfo *p ) const override;		// slot 0, position 20, 45acp, MaxClip 25, weight 25, SELECTONEMPTY
	bool Deploy() override;					// DefaultDeploy( v_ump-45, UMP45_P_MODEL, tf_weapon_anim::kFromSet, UMP45_HOLD_EXT )
	const char *PlayerWeaponModel() const override { return UMP45_P_MODEL; }
	void PrimaryAttack() override;				// the TMP body with the UMP-45 constants: dry click, else ConsumeShotSpread( ModeForTrigger ), FireBullets( 1, ..., UMP45_DISTANCE, spread, BULLET_PLAYER_45ACP_UMP45, seed ), SendNamedShootAnim( m_iClip == 0 ), CsKickBack( ump45::KickFor(...) ), event, GetNextPrimaryAttackDelay( UMP45_CYCLE_TIME ); NORMAL_GUN_VOLUME, DIM_GUN_FLASH; the TFSHOT log lines
	void SecondaryAttack() override {}			// the mode is switched with T
	void Reload() override;					// DefaultReload( UMP45_MAX_CLIP, tf_weapon_anim::kFromSet, UMP45_RELOAD_TIME )
	void WeaponIdle() override;				// ResetEmptySound(); NamedWeaponIdle()
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;	// the TMP switch with the UMP45 constants; idle -> 0
	const char *EmptySound() const override;		// TF_WEAPON_SOUND( UMP45_CODE, "dryfire" )
	float WeightKg() const override { return UMP45_WEIGHT_KG; }
	void WriteNetExtra( WeaponNetExtra &out ) const override { out.iuser3 = m_iKickDirection; }
	void ReadNetExtra( const WeaponNetExtra &in ) override { m_iKickDirection = in.iuser3; }
	int m_iKickDirection;	// CS m_iDirection, networked in weapon_data_t.iuser3
	uint16_t m_usFireUMP45;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CUMP45WeaponContext> { static constexpr int32_t value = WEAPON_UMP45; };
```

`ump45.cpp` follows `tmp.cpp` line for line (constructor, `KickFor`, `GetItemInfo`, `Deploy`, `PrimaryAttack`, `Reload`, `WeaponIdle`, `FallbackAnimLength`, `EmptySound`), with the UMP-45 constants and `DIM_GUN_FLASH`, each value commented `[RGD] file:line` as in section 1.

### 4.2 Server, client, tables (fork)

| Where | Contract |
|---|---|
| `server/weapons/weapon_ump45.{h,cpp}` (new) | `class CUMP45 : public CBasePlayerWeapon` (`Spawn`, `Precache`), `LINK_ENTITY_TO_CLASS( weapon_ump45, CUMP45 )`; precaches `TF_WEAPON_MODEL( UMP45_CODE, "v" )`, `UMP45_P_MODEL`, `TF_AMMO_SHELL( UMP45_AMMO )`, `TF_WEAPON_FIRE_SOUND( UMP45_CODE )`, the dry click, `weapons/ump45_clipout.wav`, `ump45_clipin.wav`, `ump45_boltpull.wav`, `ump45_boltslap.wav`, the event; **no `w_` model** (Spawn sets `UMP45_P_MODEL`) |
| `server/weapons.cpp` | `UTIL_PrecacheOtherWeapon( "weapon_ump45" )` after the TMP (comment: P15bf.1, shares the .45 ACP ammo) |
| `client/weapon_predicting_context.cpp` | `case WEAPON_UMP45:` creates `CUMP45WeaponContext` |
| `client/events/ump45_fire_event.{h,cpp}` (new), `client/events/game_event_manager.{h,cpp}` | `CUMP45FireEvent` (template `CTMPFireEvent` / `CMac10FireEvent`): `EV_WeaponAnimation( iparam1 )`, muzzle light, tracer, shell from `UMP45_SHELL_*` with `TF_AMMO_SHELL( UMP45_AMMO )`, sound `TF_WEAPON_FIRE_SOUND( UMP45_CODE )`; `RegisterUMP45Events()` hooks `TF_WEAPON_EVENT( "ump45" )` |
| `game_shared/item_info.h` | `BULLET_PLAYER_45ACP_UMP45, // UMP-45 (P15bf.1): CS UMP45 damage 30, range modifier 0.82 (BULLET_PLAYER_45ACP is the USP's row, _MAC10 the MAC-10's)` **appended** after `BULLET_PLAYER_556_GALIL` |
| `game_shared/weapons/tf_ballistics.cpp` | `#include "weapons/ump45.h"`; def row `{ BULLET_PLAYER_45ACP_UMP45, UMP45_DAMAGE, UMP45_RANGE_MODIFIER, UMP45_DISTANCE, "UMP-45 .45 ACP" }` with the [RGD] comment; **`BulletForWeapon` row `{ WEAPON_UMP45, BULLET_PLAYER_45ACP_UMP45, 1 }`** (P15ba.8 rule) |
| `game_shared/weapons/tf_accuracy.cpp` | `constexpr Profile kUMP45 = { ProfileKind::Rifle, { 0.24f, 0.04f, 0.04f, 0.04f }, { same }, 0,0,0,0, 0,0,0, 0.4f, 0.0225f, 15, "UMP-45", {}, {}, { { 0,0,0,0 }, { 0,0,0,0 }, 0.0f, 0.5f, 210.0f, 1.0f, 2 } }` with the comment of the `kP90` / `kTMP` style citing section 1 (no moving / ducking term in CS; float division; rest 0 after deploy and reload); registry row `{ WEAPON_UMP45, &kUMP45 },	// P15bf.1`; no `SustainedFor` row |
| `game_shared/weapons/tf_carry.cpp` | `{ WEAPON_UMP45, UMP45_DEFAULT_CARRY },	// P15bf.1` |
| `game_shared/weapons/tf_weapon_registry.cpp` | `#include "weapons/ump45.h"`; row appended after the ballistic shield (before `#ifdef TF_DEV_TESTS`): `{ UMP45_CODE, "weapon_ump45", WEAPON_UMP45, "UMP-45", UMP45_TRIGGER_MODES, WeaponClass::SubmachineGun, UMP45_P_MODEL, UMP45_WEIGHT_KG, UMP45_LAST_SHOT_ANIM, UMP45_HOLD_EXT, UMP45_NAMED_ANIMS },	// P15bf.1: the CS UMP45, Semi and Full-Auto, the "carbine" hold` |
| `game_shared/tf_loadout_choice.cpp` | `{ "weapon_ump45", "ump45", Slot::Primary, "UMP-45" },	// P15bf.1` (alphabetical: after `weapon_tmp`, before `weapon_xm1014`) |
| `game_shared/weapons/tf_armoury.{h,cpp}` | `#include "weapons/ump45.h"`; last row `{ 23, "weapon_ump45", "UMP45" },	// P15bf.1: [RGD] weapons.h:104 ARMOURY_UMP45 = 23 (a ReGameDLL item, like the FAMAS 20, SG550 21, Galil 22); appended so At( 0..23 ) keep their indices`; the header's numbering comment (23 -> UMP-45) |
| `server/entities/armoury_entity.cpp` | header comment: `23 -> weapon_ump45` |
| `game_shared/bot/tf_bot_loadout.cpp` | `{ WEAPON_UMP45, BotClass::SubMachineGunner }` on the SMG line |
| `game_shared/weapons/tf_occlusion.cpp` | `case 44:` in the SMG / assault-rifle flash row (30), comment gains "UMP-45 (P15bf.1)" |
| `game_shared/weapons/tf_speed.*` | **no change** (the penalty comes from `WeightKg()`) |
| `game_shared/tf_vip_rules.cpp` | **no change** (not a sniper rifle or shield) |
| `game_shared/npc/tf_npc_weapon.cpp` | **no row** (NPCs out of scope) |
| `TACTICAL_FORCE.md` | a UMP-45 section (values with sources from section 1, modes, the sound mapping D11, the HUD note D12); the armoury section gains **23 UMP-45** (`weapon_ump45`); the weapon id list gains 44 |

### 4.3 Content and assets (hl repo; third-party files never committed)

| File | Change |
|---|---|
| `content/tactical-force/data/weapons/weapon_ump45.json` (new, committed) | `{ "version": 1, "class": "weapon_ump45", "backWeapon": { "slots": [ { "slot": 0, "origin": [...], "angles": [...] } ] }, "ground": { "origin": [...], "angles": [...] } }`, tuned per D13 |
| `content/tactical-force/sprites/weapon_ump45.txt` (new, committed) | the `weapon_mac10.txt` layout, 10 rows: `weapon` / `weapon_s` `weapons/ump-45/select_ump-45` / `weapons/ump-45/select-active_ump-45` cell `0 0 170 45`, ammo `ammo/45acp/hud_45acp 96 80 24 15`, the two crosshair rows (320 and 640) |
| `content/tactical-force/events/ump45.sc` (new, committed) | the one-line comment script: `// UMP-45 fire event (P15bf.1). The handler is in the client DLL (CUMP45FireEvent); this file only has to exist so multiplayer clients can validate the event resource.` |
| `content/tactical-force/tactical-force-cs.fgd` | line 3: "items 19, 20, 21, 22, **23**, 24, 25 and 29 were added"; the kept list (lines 4-5): "22 Galil, **23 UMP-45**, 24 Glock 17"; armoury `item(choices)`: new `23: "weapon_ump45 (CS UMP45) [TF]"` between 22 and 24 (line 1043-1044); `game_player_equip` (line 1537): the `weapon_ump45` key label `"Give UMP-45 [TF]"` (was "Give UMP 45 (45acp Calibre)"). **Keep CRLF** (the working tree is CRLF; edit with a CRLF-preserving tool and check `file` reports CRLF after) |
| `scripts/import-dev-assets.bat` | see below |
| `README.md` | the weapon list (UMP-45 paragraph: CS UMP45 handling, Semi / Full-Auto, 25 + 1, .45 ACP shared, 3.0 kg); the armoury paragraph: "23 the UMP-45" |

**`scripts/import-dev-assets.bat`:**

- Env: `if "%TF_UMP45_SOUND_DIR%"=="" set "TF_UMP45_SOUND_DIR=%USERPROFILE%\Downloads\acogump\sound\weapons\ump45"` next to the Galil line, and its header line (`rem   TF_UMP45_SOUND_DIR the UMP-45 sound download's sound\weapons\ump45 folder (holds ump45-1.wav, ump45_clipout.wav, ump45_clipin.wav, ump45_boltpull.wav, ump45_boltslap.wav; P15bf.1; read as data only). Default: ...`).
- A new **all-or-nothing UMP-45 block** after the Galil block, comment in the Galil style (the models come from `call :skin ump-45 ump45`; the model's baked flat paths; the three stereo files become 16-bit mono; the three unused files; the CS single HUD cell; the .45 ACP HUD icon and shell come from the HK USP block). First `:check` every source (existence + SHA-256), `set D=%TF_UMP45_SOUND_DIR%`, then, only if all pass, the rows. SHA-256 read on this machine 2026-12-15; the converted hashes were produced by `scripts\convert-wav-pcm16.ps1` into a scratch folder twice (identical, deterministic):

| Source | Destination | Helper | Source SHA-256 | Output SHA-256 |
|---|---|---|---|---|
| `%D%\ump45-1.wav` (16-bit 44.1 kHz stereo) | `sound\weapons\ump-45\ump-45.wav` | `:convert` | `bca742bb3200b545b56c3dadb1e608234f1a11b806c3da80c0faae9274be5c92` | `ec384256d130ec27fb643683d9bf9cbb3d49a18538357100b714e2fe12f755b8` |
| `%D%\ump45_clipout.wav` (stereo) | `sound\weapons\ump45_clipout.wav` | `:convert` | `356ce285f83ceb1216d95856d5985c163594c03de802a05c54dd8c342f15ac73` | `d75208097e5529dab42ca8099841fa296abfd26c15243011bd3ef6ad54c84b00` |
| `%D%\ump45_clipin.wav` (stereo) | `sound\weapons\ump45_clipin.wav` | `:convert` | `9327ceff96c4bb95108c3864940d4715446caef27f38af5312a76004d20c23ba` | `f3808702ef352d7e787e9af5c0be540c1683157675d4aba1d993565779183006` |
| `%D%\ump45_boltpull.wav` (16-bit 44.1 kHz mono) | `sound\weapons\ump45_boltpull.wav` | `:row` | `c069fa18e203b972387e24638e9ba3d49f0de45096c7f3c408ebad6347b37b9c` | (copy) |
| `%D%\ump45_boltslap.wav` (8-bit 22 kHz mono) | `sound\weapons\ump45_boltslap.wav` | `:row` | `095bfa8202f4cf8a968ff390d7ef9e8031d2fa6f04083900bf38e9e58700f279` | (copy) |
| `%CS%\sound\weapons\dryfire_rifle.wav` | `sound\weapons\ump-45\dryfire_ump-45.wav` | `:row` | `c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6` | (copy) |
| `%CS%\sprites\640hud16.spr` | `sprites\weapons\ump-45\select_ump-45.spr` | `:row` | `13589fd915af580aba377f2a364de9829a39f2ea059f739967a8a5703937e549` | (copy) |
| `%CS%\sprites\640hud16.spr` | `sprites\weapons\ump-45\select-active_ump-45.spr` | `:row` | same | (copy) |

  8 files. The block checks the 7 distinct sources (`640hud16.spr` once), then runs the 3 `:convert` and 5 `:row` lines. `:convert` re-checks the source hash, converts through the environment (never the command line), and deletes its output if the output hash differs (it already counts `COPIED` and sets `MISMATCH`). Not installed: `ump45_boltback.wav` (`d466c934...`), `boltpull.wav` (`f958973d...`), `boltrelease.wav` (`f030472c...`). A missing or different file skips the whole block with one line: `UMP-45 skipped: a source is missing or differs; no UMP-45 file installed`.
- Models: one line `call :skin ump-45 ump45` after `call :skin ballistic-shield`. The existing `:skin` helper (P15p / P15q second argument) reads exactly `%TF_SKINS_DIR%\build_ump45\v_ump45.mdl` and `p_ump45.mdl` (default `TF_SKINS_DIR` = `D:\big-projects\tactical-force\skins`) and copies them to `models\weapons\ump-45\v_ump-45.mdl` / `p_ump-45.mdl`, printing the first 16 hex of each hash; no hash pin (the human rebuilds them), a missing file prints `SKIP skin ump-45` and nothing else breaks. `p_ump45_prev.mdl` and the rest of the folder are never read (the helper names only those two files).
- Header: line 2's weapon list gains "UMP-45"; the exit-code line gains "the UMP-45 files (8, P15bf.1)"; the totals `344` -> `352` (the exit-code text and the final `echo ... of 344 files`).

## 5. Environment variables

| Name | Purpose | Required | Default | Example | Read by | Binding |
|---|---|---|---|---|---|---|
| `TF_UMP45_SOUND_DIR` | the UMP-45 sound download folder (holds `ump45-1.wav`, `ump45_clipout.wav`, `ump45_clipin.wav`, `ump45_boltpull.wav`, `ump45_boltslap.wav`) | optional | `%USERPROFILE%\Downloads\acogump\sound\weapons\ump45` | `D:\downloads\acogump\sound\weapons\ump45` | `scripts\import-dev-assets.bat` | `if "%TF_UMP45_SOUND_DIR%"=="" set ...`; every file SHA-256 pinned (and every converted output), a missing or different file skips the whole block with one line; read as data only, nothing in it is run |

Existing, unchanged: `CS_ROOT` (dry click, HUD cells), `TF_SKINS_DIR` (models). Evidence runs keep `TF_LOADOUT_DIR` (scratch), `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`. None is a secret.

## 6. Database / API

- **Database changes:** none. **API changes:** none (no new network message; the existing `weapon_data_t` fields: `iuser3` kick direction, `m_iWeaponState` mode / latch, the accuracy fields).

## 7. Files to create / change (summary)

Fork (`game/primext`), **6 new**: `game_shared/weapons/ump45.{h,cpp}`, `server/weapons/weapon_ump45.{h,cpp}`, `client/events/ump45_fire_event.{h,cpp}`.
Fork, **16 changed (code and docs)**: `client/events/game_event_manager.h`, `client/events/game_event_manager.cpp`, `client/weapon_predicting_context.cpp`, `game_shared/item_info.h`, `game_shared/weapons/tf_ballistics.cpp`, `game_shared/weapons/tf_accuracy.cpp`, `game_shared/weapons/tf_carry.cpp`, `game_shared/weapons/tf_weapon_registry.cpp`, `game_shared/weapons/tf_armoury.h`, `game_shared/weapons/tf_armoury.cpp`, `game_shared/weapons/tf_occlusion.cpp`, `game_shared/tf_loadout_choice.cpp`, `game_shared/bot/tf_bot_loadout.cpp`, `server/weapons.cpp`, `server/entities/armoury_entity.cpp`, `TACTICAL_FORCE.md`.
Fork, **8 changed self-test files**: `client/tf_weapons_selftest.cpp`, `client/tf_trigger_selftest.cpp`, `client/tf_weapon_anim_selftest.cpp`, `client/tf_accuracy_selftest.cpp`, `client/tf_loadout_selftest.cpp`, `client/tf_bot_selftest.cpp`, `client/tf_player_anim_selftest.cpp`, `client/tf_npc_selftest.cpp`.
CMake: the GLOBs of these folders pick up the new `.cpp` files (as for the Galil); no CMake edit.
hl, **3 new**: `content/tactical-force/data/weapons/weapon_ump45.json`, `content/tactical-force/sprites/weapon_ump45.txt`, `content/tactical-force/events/ump45.sc`; **4 changed**: `content/tactical-force/tactical-force-cs.fgd`, `scripts/import-dev-assets.bat`, `README.md`, the `game/primext` gitlink. Plus this plan's `implementation-plan.md` and `evidence/`.
**Total: 37 files** (30 in the fork, 7 in hl counting the gitlink), plus the plan files. Never committed: anything from `build_ump45`, the `acogump` download or the CS install.

## 8. Tests

### 8.1 New self-tests (test build)

| Test (file) | Covers |
|---|---|
| `TestUMP45` (`client/tf_weapons_selftest.cpp`, the `TestGalil` / `TestTMP` pattern, registered after `TestGalil`) | constants (25, 25, 75, 30, 0.82, 8192, 0.1, 3.5, 0.2, `45acp`, chamber, ejects, tracer, weight 25 / 3.0 kg); registry row (`ump-45` / `weapon_ump45` / id 44 / "UMP-45" / SubmachineGun / modes `kSemi\|kFullAuto` / default Full-Auto / `BurstRoundsOf == 0` / named anims / p_ model / hold `carbine`); `Resolve( "ump-45" )`, `Resolve( "weapon_ump45" )`, `FindById( 44 )`; bullet row `BULLET_PLAYER_45ACP_UMP45` 30 / 0.82 / 8192, appended after `BULLET_PLAYER_556_GALIL`, and the USP row (34 / 0.79 / 4096) and MAC-10 row (29 / 0.82 / 8192) unchanged; `BulletForWeapon( 44 )` -> that bullet, 1 pellet; carry 75 (<= MaxCarry 100); `GetItemInfo` slot 0 / position 20 / MaxClip 25 / weight 25 / `45acp` max 100 / SELECTONEMPTY / `iPosition < MAX_WEAPON_POSITIONS`; armoury `Find( 23 )` -> `weapon_ump45`, csName "UMP45", `At( 24 )`, `ModelFor == UMP45_P_MODEL`, `Count() == 25`, `At( 23 ).item == 19` (the shield keeps its index); `ArmouryMode( UMP45_TRIGGER_MODES ) == kFullAuto`; bot `ClassForPrimary( WEAPON_UMP45 )` = SubMachineGunner; catalogue `ump45` in `Slot::Primary`, display "UMP-45"; not in `tf_vip_rules::kBannedPrimaries`; asset path macros (`models/weapons/ump-45/v_ump-45.mdl`, `weapons/ump-45/ump-45.wav`, `weapons/ump-45/dryfire_ump-45.wav`) shorter than 64; `PenaltyFromWeight( 3.0 )` within 0.01 of 11.24 |
| `TestUMP45Context` (`client/tf_trigger_selftest.cpp`, the `TestTMPContext` / `TestGalilContext` sim pattern, `UMP45Sim`) | default sustained values (70, 1, 1.5); `NextSupported` Full-Auto -> Semi -> Full-Auto (never Burst); Full-Auto held fires every 0.1 s; a held trigger that empties the magazine plays `shoot_empty` on the last round and then exactly one dry click (0.2 s), not one per frame; reload: 10 -> 26, 25 -> 26, 26 refused, 0 -> 25, 10 with 1 reserve -> 11, no reserve refused (every chamber branch); the reserve drawn from `45acp` (shared); first deploy next attack = `UMP45_DRAW_INITIAL_ANIM_TIME`, second = `UMP45_DRAW_ANIM_TIME`, deploy with an empty clip = draw_empty; after a shot `m_flShootAnimEnd` = `UMP45_SHOOT_ANIM_TIME`; `ump45::KickFor` returns air / move / duck / stand in that priority (air even when moving and ducking; move when ducking and moving; every branch) |
| `TestUMP45SemiMode` (`client/tf_trigger_selftest.cpp`) | `SemiModeChecks<UMP45Sim>( WEAPON_UMP45, UMP45_CYCLE_TIME, 26, "UMP-45" )`: one round per pull at the 0.1 s cycle, T toggles |
| `TestUMP45Profile` (`client/tf_accuracy_selftest.cpp`, the `TestGalilProfile` pattern) | `GetProfile( 44 )`: Rifle kind, csName "UMP-45", rest 0, base 0.5, divisor 210, max 1.0, exponent 2, decay 0.4 / 0.0225, cap 15; resting spread 0 standing, ducking, moving and in the air (acc 0); after 1 counted shot standing `0.04 x ( 0.5 + 1 / 210 )`, air `0.24 x` the same; at k = 10 `0.04 x 0.97619`; at k = 11 and 15 the cap `0.04 x 1.0` / air 0.24 (the max branch); moving equals standing (no CS moving term); Secondary equals Primary; `SustainedFor( 44 )` = the defaults |
| `TestUMP45NamedSet` (`client/tf_weapon_anim_selftest.cpp`, the `TestGalilNamedSet` pattern) | `UsesNamedAnims()`; `FallbackAnimLength` every role (Draw / DrawEmpty 31/30, DrawInitial 45/30, Shoot / ShootEmpty 21/30, Reload 82/32, ReloadEmpty 109/32, Holster / HolsterEmpty 13/30, Idle 0); the installed model's ten lengths by label within 1 ms (SKIP when not installed) |
| `TestMigratedModelsComplete` | the installed `v_ump-45.mdl` has the 11 named sequences (automatic from the registry row) |
| `TestBulletForWeaponCoversGuns`, `TestLoadoutCatalogueCoversRegistry`, `TestWeaponDataFiles`, `TestBackWeapon`, `TestBackPenetration`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestVipBanAgreement` | pass with the UMP-45 rows (no change to their code; they read the registry) |
| `TestMuzzleFlash` (`client/tf_weapons_selftest.cpp:4222`) | the row `{ WEAPON_UMP45, 11, 1 }` (option 11 of the human's model) |
| `TestGunBase` | the UMP-45 is a gun with `BurstRounds() == 0` (one added line) |

### 8.2 Existing tests that must change (routine consequences of a new weapon and armoury item 23; the developer re-lists them in the implementation plan)

Lines at `tf-base-235`; a few more of the same kind may surface at the first run (grep `WEAPON_GALIL`, `CGalilWeaponContext`, `Count() ==`). Any failure that is not a count or a list membership: stop and report.

| File:line | Today | After |
|---|---|---|
| `client/tf_weapons_selftest.cpp:975, 2255, 2309, 2362, 2417, 2852` | `tf_armoury::Count() == 24` | `== 25` (messages too) |
| `client/tf_weapons_selftest.cpp:2848` (`TestArmoury` "others" loop) | 23 not in the mapped list | `i != 23` joins the mapped list (item 23 is the UMP-45) |
| `client/tf_trigger_selftest.cpp:235`, `:2561` | `tf_weapon_registry::Count() == 31` | `== 32` |
| `client/tf_trigger_selftest.cpp:229` (registry mode rows) | the Semi + Full-Auto list (MP7 ... TMP) | `WEAPON_UMP45` joins it |
| `client/tf_trigger_selftest.cpp:716` (`ArmouryMode` Full-Auto list) | ... TMP, Galil | `WEAPON_UMP45` joins it |
| `client/tf_loadout_selftest.cpp:79`, `:80`, `:294` | catalogue 25 rows, 18 primary; filter All 25, Primary 18 | 26 rows, 19 primary; All 26, Primary 19 |
| `client/tf_bot_selftest.cpp:1211`, `:1226` | pool 17 primaries; "Sub-machine gunner = MP7, P90, MAC-10, TMP" | 18; the UMP-45 joins the SMG check and message |
| `client/tf_weapons_selftest.cpp` `TestBackModelSingleSource` (`:3043`), `TestChamberRule` (`:3112`), `TestGunBase` (`:3168`), `TestGunProperties` (`:3267`), `TestRateOfFireTable` (`:3442`), `TestSelectOnEmptyFlag` (`:4341`) | one context per registry weapon | `CUMP45WeaponContext` joins each; `noChamber` unchanged (M3, XM1014, Colt Python, C4); guns +1 |
| `client/tf_weapon_anim_selftest.cpp:714` (`TestNonMigratedUnchanged`) | migrated list ends with the Galil, meter | `WEAPON_UMP45` joins it ("P15bf.1: the UMP-45") |
| `client/tf_player_anim_selftest.cpp:326` (per-weapon hold rows), `:973` (`TestHoldExtRegistry`) | ... | `{ "UMP-45", "carbine", UMP45_RELOAD_TIME }`; `CUMP45WeaponContext ump( L() );` |
| `client/tf_npc_selftest.cpp:951` (code -> hold list) | ... | `{ "ump-45", "carbine" }` |
| `client/tf_accuracy_selftest.cpp` `TestGetProfile` (`:131`) | loops ids 0..31 | **unchanged** (44 is outside the loop); `TestUMP45Profile` covers id 44 |
| `client/hud_panels_selftest.cpp` | `>=` checks | unchanged; `TestUMP45` pins position 20 |

### 8.3 Model and sound checks (before the code)

- `v_ump45.mdl` / `p_ump45.mdl` in `build_ump45` still match section 3 (11 sequences with those frames and fps and events; p_ `idle`, `idle_empty`); if the human rebuilt them, re-read the lengths and update the fallback constants before coding.
- The 7 source hashes and 3 converted hashes of section 4.3 are re-read; the converted files are 16-bit PCM **mono** at 44.1 kHz (`ump-45.wav` data 52916 bytes, `ump45_clipout.wav` 34940, `ump45_clipin.wav` 52584).

### 8.4 Evidence (the run rules)

Rules for every run: the developer works in a **git worktree with its own `dist`** (never the human's `dist\x64`, never kills the human's game); runs the game only with `scripts\run.bat` (1600x900) and **`TF_NO_MOUSE=1`** (no mouse grab, no focus steal); sets **`TF_LOADOUT_DIR=<worktree>\.tools\loadout`** (a scratch profile, never `%APPDATA%\TacticalForce`); test build with `TF_EXPECT_KIND=test`; `tf_mode classic` only where deathmatch respawns are needed; logs and screenshots go to `p15bf1-ump45/evidence/` (screenshots small: JPEG or cropped PNG, no large files).

1. **Import:** `scripts\import-dev-assets.bat` into the worktree dist: the UMP-45 block copies / converts its 8 files (3 `converted ... 16-bit PCM mono` lines), `skin ump-45: v_ump-45.mdl copied` and `p_ump-45.mdl copied` with the hash prefixes `06162a26...` / `abb0dcbc...`; the total line reads `352`; the MAC-10 and USP files (`sound\weapons\mac10_*`, `usp_*`) and the Galil files are unchanged (hashes before / after).
2. **Self-tests** green in the test build (the totals; `TestUMP45`, `TestUMP45Context`, `TestUMP45SemiMode`, `TestUMP45Profile`, `TestUMP45NamedSet`, `TestMigratedModelsComplete` not skipped, `TestBulletForWeaponCoversGuns`, `TestLoadoutCatalogueCoversRegistry`, `TestChamberRule`, the back and ground tests).
3. **SP** `de_dust2_cz` with a scratch profile Primary `ump45`, Secondary `hkusp`: spawn holding the UMP-45 (`draw_initial` with the bolt pull and slap heard, no `S_LoadSound` warning for `weapons/ump45_*`); screenshots: first-person idle, a tilted draw and reload frame, a shot frame with the shell leaving the port (shell offsets tuned here), third person standing and crouched (the `carbine` hold: both hands on the gun). Full-Auto held: `TFSHOT` every 0.1 s; T -> Semi (`TFTRIGGER`), three pulls = 3 rounds; T -> Full-Auto. Empty the magazine on Full-Auto: `shoot_empty`, then one click on the next press. Reload with rounds left -> 26 (clip-out / clip-in heard), from empty -> 25 (`reload_empty`, bolt slap). The shared reserve: fire the UMP-45, switch to the USP, the .45 reserve shown is the same lowered number. Holster (switch to the USP: `holster` / `holster_empty`). Drop (G) with the USP and the knife carried: the USP is selected; pick the UMP-45 up again (mode kept); with another primary held (`give weapon_mp5navy` first) touching a dropped UMP-45 is refused and it stays.
4. **MP** `+maxplayers 4` listen host with a second client and bots: the same sequence on the host; the second client sees the third-person `carbine` hold, the back weapon (UMP-45 holstered, USP in hand) and the dropped UMP-45 lying with its p_ model; a sub-machine-gunner bot carries and fires a UMP-45 at least once (`tf_bot` log line, or `tf_test_give` to a bot).
5. **Armoury (SP and MP):** `tf_dev_armoury 23` gives the UMP-45 in Full-Auto; with another primary held it refuses and stays; the `TFARMOURY` summary counts item 23 as kept; `tf_dev_armoury 16` is still removed.
6. **fy_ / as_ edges:** `fy_dust_c11` (MP): spawn with the knife only, the UMP-45 from `tf_dev_armoury 23` or the floor can be picked up; `as_oilrig` (MP, non-VIP): the UMP-45 is kept at spawn from the profile (not banned).
7. **Back and ground fit (screenshots for the human):** tune `weapon_ump45.json` with the `tf_dev_backweapon_*` / `tf_dev_groundweapon_*` commands (D13); take the back screenshots (right side and behind-right, standing) and the ground screenshots (standing view and close side view), then the **same four views of the MP5** (`weapon_mp5navy`) from the same spots; judge by eye on side-by-side composites (UMP-45 left, MP5 right) that the UMP-45 sits on the back and lies on the floor like the MP5 (no clipping into the body or the floor, no floating); report the composites, then save the rows.
8. **Real-build smoke run:** `scripts\build-game.bat x64` (real game) in the worktree, SP and MP (`+maxplayers 4` with a second client) map load, spawn with the UMP-45 from the scratch profile, fire both modes, reload, drop / pick up; `tf_dev_*` and `tf_test_*` absent; no `Host_Error`, no crash dialog.

## 9. Done when

- The UMP-45 is chosen from the loadout, given at spawn, carried by sub-machine-gunner bots, found in item-23 armouries and as `weapon_ump45`, dropped / picked / carried on the back, and fires Semi and Full-Auto with the CS UMP45 numbers of section 1 in SP and MP, chambered 25 + 1, from the shared .45 ACP reserve.
- Every self-test passes; x64 test and real builds succeed; the evidence of 8.4 is in `p15bf1-ump45/evidence/`; no `Host_Error`.
- FGD (CRLF kept), data file, sprite txt, event script and import lines are in the hl PR; no third-party file is committed.
- Fork PR merged and tagged (next `tf-base`), hl gitlink bumped; `TACTICAL_FORCE.md` / README updated; every CLAUDE.md new-weapon rule met (named set, chamber true, sustained defaults, catalogue row, `BulletForWeapon` row, FGD, back and ground rows, `call :skin ump-45 ump45`, no `w_` model, real-unit speed, SP/MP parity; not on the as_ ban list by rule).

## 10. Points the human may revisit (defaults applied; none blocks)

- **R1 (D5a)** the dim muzzle flash comes from the CS source (the goal did not state it). It affects the `m_iWeaponFlash` value only (what AI and bots read as a visible flash), not the first-person flash sprite. Recommendation: keep the source value (the MAC-10 is dim too).
- **R2 (D12)** CS has one UMP45 HUD cell, so the selected and unselected icons look the same (the Galil and the TMP have a brighter selected icon). Recommendation: keep the CS cell; a brighter one would need a new sprite, out of scope.
- **R3 (D8)** the `carbine` hold (approved in Q1) is checked on the third-person screenshots of 8.4 step 3; the human's p_ was built "held like the CS p_sg552". If the left hand misses the handguard, the developer reports it with screenshots and the `mp5` hold as the alternative (a change to Q1, so the main session decides); the evidence does not block on it unless the hands are clearly off the gun.
