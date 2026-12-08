# P15ap: Steyr Scout bolt-action sniper rifle (weapon_scout, CS armoury item 8) on the human's models and the named 11-animation set: architecture design

- **Task:** P15ap (`plans/2026-12-07_2026-12-11/p15ap-scout-named-anims/`). Feature ID: none yet. The product-owner adds the P15ap entry to
  `features.md`; see "Gate" below.
- **Depends on:** P15ao (M4A1: the last new Primary weapon and the template for the files, tests and import block; weapon id 36, HUD position 14),
  P15aa (AWP on the named set: the bolt-action and scope template), P12q (`CScopedWeaponContext`, `tf_scope` rows), P11o / P12g (AWP scope and curve
  kick), P13d (Dragunov: owner of the `762nato` ammo row, its shell and HUD icon), P15an (MAC-10: owner of the flat `weapons/holster-1.wav` and
  `weapons/dryfire_pistol.wav`), P15u / P15p (named 11-animation set, `TestMigratedModelsComplete`), P15r (`target_view` tilt), P15v (chamber
  default), P14c / 2026-12-05 (real-unit speed, `tf_speed`), P13l / P13p (`backWeapon` and `ground` rows, p_ model as world model), P12u (sustained-fire
  accuracy), P12e (armoury), P11f (chambered round), P14z (SP / MP parity of drop and next weapon).
  Fork branch `tf/p15ap-scout` from **`tf-base-171`** (the latest tag on 2026-12-09), tag `tf-base-172`. hl branch `features/p15ap-scout`.
- **Status:** **BLOCKED: awaiting human confirmation.** The existing tests in section 8.2 must change, and the human must answer Q-S1 to Q-S12 (each has an
  architect default).
- **Author:** architect agent, 2026-12-09. No production code. References:
  - **[RGD]** ReGameDLL_CS `6433fac24380dde2b363daa3a0f168d11ff477be` (`wpn_shared/wpn_scout.cpp`, `weapons.h:81-110, 1615-1619`,
    `weapontype.h:36, 159, 192, 220`), fetched 2026-12-09 into the scratchpad as data.
  - The fork at `tf-base-171`: `awp.{h,cpp}`, `tf_scoped_weapon.h`, `tf_scope.{h,cpp}`, `dragunov.{h,cpp}`, `tf_accuracy.cpp`, `tf_speed.h`,
    `tf_ammo.cpp`, `tf_armoury.cpp`, `tf_weapon_registry.cpp`, `tf_occlusion.cpp`, `tf_bot_loadout.cpp`, `client/ammohistory.h`,
    `client/events/awp_fire_event.cpp`, `server/weapons/weapon_awp.cpp`, and the self-test files of section 8.
  - The human's model folder `D:\big-projects\tactical-force\skins\build_scout`, read as data only: QC, `v_sequences.json`, compile logs, and the two
    compiled `.mdl` headers parsed by a scratchpad reader. No script in that folder was run.
  - The sound folder `C:\Users\Techbank Software\Downloads\scoutnew11\V_models\czero_addon\sound\weapons` and its `INFO.txt`, hashed and read as data
    only.

## Gate

The human asked for this weapon directly (2026-12-09, relayed by the main session). The sprint has **no `p15ap-*/description.txt` and no P15ap entry in
`features.md`**. Both are owned by the product-owner, so the architect did not write them. Before the developer starts, either the product-owner adds
them (the requirement below is the source), or the human waives them as for P15ak, P15an and P15ao ("done directly").

Requirement (the human's words, relayed):
- "I have Steyr Scout in `D:\big-projects\tactical-force\skins\build_scout`. Bring it to the game, like AWP, it is similar to what Counter-Strike has."
- "It has only 1 zoom level."
- "Weapon sound can be found at: `C:\Users\Techbank Software\Downloads\scoutnew11\V_models\czero_addon\sound\weapons`"

**A wrong premise in the brief:** the brief says the AWP has two zoom levels. **It does not.** In TF the AWP already has **one** zoom level (FOV 40;
P11o dropped CS's 40 / 15 pair, `awp.h:4`, `tf_scope.h:20`). Every TF scope is one level by construction: `tf_scope::ToggleFov( fov, zoomFov )` goes
0 <-> `zoomFov` and has no second step. So a one-level Scout needs **no new zoom code**: it gets one `tf_scope` row and derives from
`CScopedWeaponContext`, as the AWP, AR-10, Dragunov and AUG do (D3).

## 0. Questions (each has an architect default the developer uses unless the human says otherwise)

| # | Question | Architect default (and why) |
|---|---|---|
| Q-S1 | **Asset code** | **`scout`.** The skins folder is `build_scout` and its files are `v_scout.mdl` / `p_scout.mdl`, so the import line is `call :skin scout` with no second argument (as `m4a1`, `awp`, `mp7`). The CS class is `weapon_scout`, and CS, the human and the sound pack all call the gun "Scout". The hyphen rule (`ak-47`, `m-3`) splits letters from digits, and this name has no digits. Folders: `models/weapons/scout/{v,p}_scout.mdl`, `sound/weapons/scout/scout.wav`, `sprites/weapons/scout/...`. Alternative: `steyr-scout`, which needs `call :skin steyr-scout scout`. |
| Q-S2 | **Gameplay values** (the human named none; "similar to what Counter-Strike has") | **The CS 1.6 Scout** ([RGD], section 2.2): clip 10, damage **75**, range modifier **0.98**, distance 8192, cycle **1.25 s** (48 RPM, one shot per press), dry delay 0.2 s, ItemInfo weight 30, shell 0.56 s after the shot. No rate-of-fire range (Q-S11). |
| Q-S3 | **Zoom FOV** (one level) | **40**: CS's first Scout level, and the AWP / AR-10 / Dragunov single level. CS's second level, 15, is dropped, as for the AWP. A scoped shot drops the zoom, which comes back when the bolt cycle is over (CS `m_bResumeZoom`, the AWP's `resumeAfterShot true`). |
| Q-S4 | **Spread model** | **The CS Scout cone, a fixed cone per stance** ([RGD] `wpn_scout.cpp:94-130`), in the AWP's `Settle` archetype with settled tier = worst tier, so there is **no settle effect**: CS has none. Scoped: air 0.2, moving 0.075, ducking 0.0, standing 0.007. Unscoped: each + 0.025. The movement blend is the snipers' fixed 10 -> 80 u/s. Under sustained fire the weapon still loses accuracy through the sustained term (Q-S5). Alternative ("like AWP" read as the AWP's feel): the AWP's P12g settle, worst tier at 0 right after a shot, recovering over 1.0 s after the bolt. |
| Q-S5 | **Sustained-fire accuracy** (sniper rule: all three explicit; the human named no value) | **The defaults, written explicitly:** drop **1 %** per shot, min **70 %**, stable time **1.5 s** (1.2 s crouched). Set by `SetSustainedAccuracy( SCOUT_MIN_ACCURACY, SCOUT_ACCURACY_DROP, SCOUT_ACCURACY_STABLE_TIME )` and one `kSustainedRegistry` row. These are the AWP's effective values. Alternative: the AR-10 / Dragunov tuning (drop 5 %, min 70 % or 65 %, 1.5 s). Note: with a 1.25 s bolt and full recovery in 1.5 s, a still shooter recovers almost fully between shots under either choice. The drop matters only while moving (recovery is paused). |
| Q-S6 | **Loaded weight for `tf_speed`** | **3.6 kg**: Steyr Scout about 3.0 kg without optics, plus about 0.3 kg of scope and rings, plus about 0.3 kg for a loaded 10-round magazine (the P14c method). Penalty 3.6 x `kPenaltyPerKg` (3.746) = 13.5 u/s, so **134.0 u/s (3.40 m/s)** in hand. That is 12.7 u/s faster than the AWP (121.3) and the fastest TF sniper; the MP7 and P90 are lighter. CS's "Scout is faster than the knife" (260 > 250) cannot carry over: TF caps every weapon at `kBaseMaxSpeed`, and speed comes from weight, never from a CS speed number. |
| Q-S7 | **Zoomed speed** | **The shared `tf_speed::kScopeZoomExtraPenalty`** (39.3 u/s, as the AWP, AR-10 and Dragunov): **94.7 u/s** zoomed, above `kRunThreshold` 75. Alternative: a Scout-only extra of `40 x kRealScale` = 26.2 u/s (CS 260 -> 220 is 40, the AWP's 210 -> 150 is 60), giving 107.8 u/s zoomed. That needs one new constant in `scout.h`. |
| Q-S8 | **Kick** | **The AWP's P12g curve kick** (`tf_recoil::KickDef`, human-tuned for the AWP: pitch -8 degrees, sideways up to 1.5, peak at 0.03 s), ending at **1.20 s** so it is over before the 1.25 s bolt (`static_assert`, as the AWP's A9). CS gives both rifles the same retail punch (-2), so the Scout copies the AWP's TF values. Alternative: a lighter pitch (for example -6) for the .308. |
| Q-S9 | **Shell on the last round** | **No shell when the round empties the magazine.** The human's `shoot_empty` has no bolt cycle (17 frames, `v_sequences.json`: "shoot_empty v2: no bolt cycle"), so the spent case stays in the chamber. `reload_empty` cycles the bolt, but no shell is spawned there (not modelled). Every other shot queues the 7.62 shell 0.56 s after the shot (CS), like the AWP's delayed shell. Done in the client event from `bparam1` (last round). No change to the shared shell flag. |
| Q-S10 | **Sounds** | **The human's pack** (section 2.3, hash-pinned): the pack's `scout_fire-1.wav` is the main fire sound, and the model's six baked `scout_*` sounds are installed **at the baked paths**, keeping their names (D15). The dry click is CS `dryfire_rifle.wav` and the zoom click CS `zoom.wav` (as the AWP). The pack's `scout_bolt.wav` is **not used**: no event plays it. |
| Q-S11 | **Rate-of-fire range** | **None** (0 / 0). No range was named, so the weapon keeps its 1.25 s cycle and no `tf_rate_of_fire::RangeFor` row is added. |
| Q-S12 | **NPC use** | **None** (no `tf_npc_weapon` row, as the AK-47, SG 552 and M4A1). The AWP and Dragunov are NPC sniper weapons. Adding the Scout there is a later task if wanted. |

Not asked because TF does not have it: price (no buy menu).

## 1. Goal

Add the Steyr Scout as a bolt-action 7.62 NATO sniper rifle in the Primary slot: class `weapon_scout` on CS armoury item 8, on the human's
right-handed v_ and p_ models with the named 11-animation set, one zoom level (FOV 40) through the shared scope path, a chambered round (10 + 1), explicit
sustained-fire accuracy, the CS Scout handling, its p_ model on the back and on the floor. It behaves the same on the predicting client and the server,
in single-player and multiplayer.

## 2. Findings

### 2.1 The human's model folder `skins\build_scout` (read only, never committed)

| File | SHA-256 (2026-12-09) | Notes |
|---|---|---|
| `v_scout.mdl` | `87fb3a237e5318b7b245001cce40bd8ccd2ceb6ce4609db87a418e55f210ca4f` | IDST v10, 49 bones, right-handed ("right-handed rebuild", `v_sequences.json`), 1 body part. **Exactly the 11 named sequences** (table below; no gap). Attachments: 0 `fireflash` (muzzle), 1 `bolt` (shell ejection), 2 `silencer_mount`, 3-5 `target_view` (so the P15r draw / reload / holster tilt applies with no code). 760 KB. |
| `p_scout.mdl` | `30e6d8dac7117868f70e58475632ecbe1c5fa81d0ca81fb5eca8f0e722811e88` | On the **CS player `Bip01` skeleton** (16 bones, gun under `Bip01 R Hand`, "held like the CS p_sg552"). The engine can merge it onto the player's hand, so it is visible in hand in third person, as the M4A1. Sequences **`idle` and `idle_empty`** (one frame each, identical: "bolt-action: no locked-back state"). 2 body parts (both drawn). Attachments 0 `flash`, 1 `bolt`, 2 `silencer_mount`, 3-5 `target_view`. 429 KB. |

Sequences of the compiled v_ model (read from the `.mdl`; the game uses length `( frames - 1 ) / fps`, `tf_shoot_anim::FrameLength`):

| # | Sequence | Frames @ fps | Length | Baked sound events (5004) and others |
|---|---|---|---|---|
| 0 / 1 | idle / idle_empty | 1 @ 16, loop | 0 s (a still pose) | none |
| 2 / 4 | draw / draw_empty | 31 @ 25 | 1.200 s | `weapons/holster-1.wav` f1, `weapons/dryfire_pistol.wav` f19 |
| 3 | draw_initial | 41 @ 30 | 1.333 s | `holster-1` f1, `scout_boltopen` f12, `scout_boltpull` f16, `scout_boltpush` f24, `scout_boltclose` f27 |
| 5 | shoot | 49 @ 36 | 1.333 s | 5001 muzzle flash f0, `scout_boltopen` f15, `scout_boltpull` f19, `scout_boltpush` f29, `scout_boltclose` f33 (bolt closed at 0.92 s, before the 1.25 s cycle) |
| 6 | shoot_empty | 17 @ 36 | 0.444 s | 5001 f0 (no bolt cycle) |
| 7 | reload | 39 @ 33 | 1.152 s | `scout_clipout` f6, `scout_clipin` f21 (no bolt cycle: the chambered round stays, matching 10 + 1) |
| 8 | reload_empty | 67 @ 33 | 2.000 s | clipout f6, clipin f21, boltopen f34, boltpull f40, boltpush f44, boltclose f50 (chambers the first round) |
| 9 / 10 | holster / holster_empty | 14 @ 30 | 0.433 s | none |

Observations for the human. They are not gaps against the rules and need no change:
- The idles are one-frame still poses: the gun does not breathe.
- `draw` and `draw_empty` play `dryfire_pistol.wav` at frame 19 as a handling click.
- The model's reload lengths, 1.15 s with a round left and 2.0 s from empty, replace CS's single 2.0 s.

### 2.2 CS 1.6 Scout values ([RGD] `6433fac2`)

- Clip 10, default give 10 (`weapontype.h:192, :159`). Weight 30 (`:220`). Ammo `762Nato`, max carry 90 (`wpn_scout.cpp:43-44`).
- Max speed 260, or 220 zoomed (`weapons.h:1615-1616`). TF uses the weight rule instead.
- Damage 75, range modifier 0.98, reload 2.0 s (`:1617-1619`).
- Zoom 90 -> 40 -> 15 -> 90 (`wpn_scout.cpp:70-92`), with the zoom click `weapons/zoom.wav` and a 0.3 s toggle delay.
- Fire (`:94-112`): in the air 0.2, moving (> 170) 0.075, ducking 0.0, else 0.007. Unscoped adds 0.025 (`:119-130`). A scoped shot sets
  `m_bResumeZoom` (`:119-126`). Cycle 1.25 s in every case.
- Dry click with a 0.2 s delay (`:132-146`). Shell `m_flEjectBrass` + 0.56 s (`:153`). `BIG_EXPLOSION_VOLUME`, `NORMAL_GUN_FLASH` (`:154-155`).
  Distance 8192, penetration 3 (`:165`; penetration is not modelled in TF). Retail kick `punchangle.x -= 2.0` (`:187`).
- A reload with the zoom on drops it (`:195-199`). Deploy in CS: 1.25 s before the first shot (`:61`); the named set uses the draw length instead.
- Third person `"rifle"` (`:59`). TF holds every rifle-class weapon with `"ak47"`.
- Armoury item **8** (`weapons.h:89` `ARMOURY_SCOUT`, 0-based after MP5NAVY, TMP, P90, MAC10, AK47, SG552, M4A1, AUG).

Resulting TF damage (`DamageAtDistance`, CsPower falloff, truncated): **75 / 74 / 73 / 72 / 69 / 66 / 63** at 0 / 250 / 500 / 1000 / 2000 / 3000 /
4096 u. The developer confirms these with the float implementation.

### 2.3 The sound folder (read only, never committed)

`scoutnew11\INFO.txt`: "By: Ritual Ent., Ja_To_On_098/Ja_Exe/Gaben_WT", the same authors as the MAC-10's `m10new2` pack. There is no licence, so these
are for personal use on a dev install only.

| File | SHA-256 | Played by |
|---|---|---|
| `scout_fire-1.wav` | `37e584955664f8615ead13acc4075a4a684258d09ef6e0c6a36b2af876511e7a` | the fire event (code); installed as `sound/weapons/scout/scout.wav` |
| `scout_boltopen.wav` | `34bb2010be1067368e580a8819a2f3a79380aaf183574fb8f2a5c2b4b1eddd59` | model, baked `weapons/scout_boltopen.wav` |
| `scout_boltpull.wav` | `69ab560d3df7de9ad4eb6cfd96c1f872351369185dbdcce117177b5b8ae100ca` | model, baked |
| `scout_boltpush.wav` | `8391633bb3d15df958cc49c295bc0e7fc4b653f8f3bed41d6d1db9e898619e07` | model, baked |
| `scout_boltclose.wav` | `02e4e20e840d4bd52e2712d2a0f313e7ae27ae8ad357d4d04a5f5febcb67e21d` | model, baked |
| `scout_clipout.wav` | `dcada755fd6518d91925273016d9aadd32945b694ca0483267f96b281d440329` | model, baked |
| `scout_clipin.wav` | `e5058c49dd0d2967d94b68c5bf6f502d0d273488634d66b6abaf51cd79905d13` | model, baked |
| `holster-1.wav` | `87cdde62dc5222308bde6a653f72ce6c2755be15baeb334c9276ee759a86e98e` | model, baked `weapons/holster-1.wav`. **Byte-identical** to the MAC-10 block's source (`import-dev-assets.bat:579, :593`), already installed at that path |
| `dryfire_pistol.wav` | `4654d350ab73509d5cb61c0065cdab18aa6095aba9a6369fe88c6f51e342d827` | model, baked `weapons/dryfire_pistol.wav`. **Byte-identical** to the MAC-10 block's source (`:580, :594`), already installed |
| `scout_bolt.wav` | `30d8bfde887e8ec0d8253a29f92f86587ba4232f7a0d0dc1c063ac8051cded41` | nothing: not installed |

`gameinfo.txt` has `basedir "valve"` and no `cstrike` fallback, so a missing flat `weapons/scout_*.wav` is not silently filled from a CS install.

### 2.4 TF fit (fork `tf-base-171`)

- **Weapon id 37**, the lowest free id. The 5-bit range is full; in the 6-bit range 32 C4, 33 SG 552, 34 M61, 35 Flashbang and 36 M4A1 are used, and
  60-63 are the dev weapons. `delta.lst` `m_iId` is 6 bits, `MAX_WEAPONS` 64, `tf_back_weapon::kMaxId` / `tf_ground_weapon::kMaxId` 63: no change.
- **HUD slot 1 (Primary), position 15**, the **last free Primary position** (`MAX_WEAPON_POSITIONS` 16, `client/ammohistory.h:24`). Taken: 0 dev primary,
  1 AWP, 2 M3, 3 FAMAS, 4 AUG, 5 AR-10, 6 MP7, 7 P90, 8 Dragunov, 9 XM1014, 10 AK-47, 11 MAC-10, 12 SG 552, 13 METER (test build), 14 M4A1.
  `client/ammo.cpp:188` rejects `>= MAX_WEAPON_POSITIONS`, and 15 passes. **After this task the Primary slot is full**: the next Primary weapon must
  first raise `MAX_WEAPON_POSITIONS` (as P14v did 10 -> 16) (R1).
- `iItemSlot()` 1. Ammo is the existing **`762nato`** row (id 23, "7.62 NATO", max carry 90, box 10, CS name `762Nato`, owned by the Dragunov).
  There is no new ammo type: the Scout and the Dragunov share it, as in CS (the Scout and the G3SG1 share 762Nato).
- New bullet type `BULLET_PLAYER_762NATO_SCOUT`, appended to `Bullet` (`game_shared/item_info.h`, after `BULLET_PLAYER_556_M4A1`).
- Class `WeaponClass::SniperRifle`: the hip crosshair is hidden (`HidesHipCrosshair`), the pose is `Sniper`, and the hold is `"ak47"`.
  `tf_occlusion::MuzzleFlashType`: 37 joins the `return 40` row (AR-10, AWP, Dragunov).
- Bots (MP only): **Sniper** (`tf_bot_loadout.cpp:37`). Bots that look for "a scoped weapon" read `tf_scope::GetScope`, so the new row covers them.
- Armoury: neither `fy_dust_c11` nor `de_dust2_cz` holds an item 8 (counted 2026-12-09). Evidence uses `tf_dev_armoury 8`. A CS map's
  `game_player_equip weapon_scout` now gives the TF Scout; before, it gave nothing.
- `server/CMakeLists.txt` globs the weapon folders: no CMake change.
- The AWP has **no explicit sustained row** (it runs on the defaults), although CLAUDE.md says every sniper sets all three. This is outside this task
  and listed as R5; this task does not change the AWP.

## 3. Design decisions

| # | Decision |
|---|---|
| D1 | `CScoutWeaponContext : CScopedWeaponContext`, a copy of `CAWPWeaponContext` (`game_shared/weapons/awp.{h,cpp}`) with the Scout constants. The flow is the AWP's: dry click or one round. Before the bullet, `ConsumeShotSpread( tf_scope::AccuracyMode( WEAPON_SCOUT, false, zoomed ))` (the mode is taken **before** the unzoom), then `ScopedShot()`, `m_iClip--`, `SendNamedShootAnim( m_iClip == 0 )`, `FireBullets( 1, ..., SCOUT_DISTANCE, spread, BULLET_PLAYER_762NATO_SCOUT, seed )`, `NoteShotResult`, `PlaybackFireEvent` (`bparam1` = last round), then the cycle on both next-attack times, then the kick (D6). `BIG_EXPLOSION_VOLUME`, `NORMAL_GUN_FLASH`, `EF_MUZZLEFLASH`. The `TFSHOT` and `TFKICK` log lines stay (both builds). |
| D2 | **Named 11-animation set**: no sequence-index enum. `Deploy` = `DefaultDeploy( TF_WEAPON_MODEL( SCOUT_CODE, "v" ), SCOUT_P_MODEL, tf_weapon_anim::kFromSet, SCOUT_HOLD_EXT )`, then `ScopedDeploy()` and the kick reset. `Reload` = `tf_reload::CanReload` guard, `ScopedReload()`, kick reset, `DefaultReload( SCOUT_MAX_CLIP, tf_weapon_anim::kFromSet, SCOUT_RELOAD_TIME )`. `WeaponIdle` = `ResetEmptySound(); NamedWeaponIdle();`. `FallbackAnimLength` returns per-role constants (section 6). Registry: `SCOUT_NAMED_ANIMS true`, `SCOUT_LAST_SHOT_ANIM -1`. The holster before a switch comes from the base. The P15r tilt comes from the model's `target_view` (no code). |
| D3 | **One zoom level without new zoom code.** One `tf_scope::kScopes` row: `{ WEAPON_SCOUT, SCOUT_ZOOM_FOV, true, true, true, 1.5f, true, "sprites/" TF_WEAPON_SPRITE( SCOUT_CODE, "scope" ) ".spr", TF_WEAPON_SOUND( SCOUT_CODE, "zoom" ) }`. This is the AWP's row with the Scout's id, FOV, reticle and click: the hip crosshair is hidden, the view model hidden while zoomed, a shot drops the zoom and it resumes after the bolt, the 1.5 px blur tap, and the zoom picks the accuracy tier. The overlay, blur, hidden view model, hidden crosshair, the zoom toggle (`ToggleFov`, one step), the 0.3 s toggle delay, the zoom drop on holster and reload and the resume rule (`DecideZoomResume`) are all in `CScopedWeaponContext` / `tf_scope` and the client HUD, keyed only by the row. The AWP's code is not copied for the zoom, and not touched. |
| D4 | Accuracy (Q-S4): a `ProfileKind::Settle` profile `kScout` in `tf_accuracy.cpp`. Primary (scoped, settled) = `kScoutCone` `{ 0.2, 0.075, 0.0, 0.007 }` (air, moving, ducking, standing). Secondary (unscoped) = `AddTier( kScoutCone, SCOUT_UNSCOPED_ADD 0.025 )`. Settle params: worst primary = `kScoutCone`, worst secondary = the unscoped tier (worst = best, so no settle effect), hold `SCOUT_CYCLE_TIME`, settle time `SCOUT_SETTLE_TIME 1.0` (must be > 0 because `Settle()` divides by it; it has no effect while worst = best), still 10 / move 80 (`SCOUT_STILL_SPEED`, `SCOUT_MOVE_SPEED`, the fixed sniper blend, not scaled). csName `"Scout"`. Registry row `{ WEAPON_SCOUT, &kScout }`. If the human picks the Q-S4 alternative, only the two worst tiers and `SCOUT_SETTLE_TIME` change (the AWP's `SpreadForAccuracy` pattern). |
| D5 | Sustained fire (Q-S5): `SCOUT_MIN_ACCURACY 70.0f`, `SCOUT_ACCURACY_DROP 1.0f`, `SCOUT_ACCURACY_STABLE_TIME 1.5f`. The constructor calls `SetSustainedAccuracy( ... )` and `kSustainedRegistry` gets `{ WEAPON_SCOUT, { SCOUT_MIN_ACCURACY, SCOUT_ACCURACY_DROP, SCOUT_ACCURACY_STABLE_TIME, kSustainedMaxSpread, SCOUT_ACCURACY_DROP } }`. One drop per shot; recovery is paused while moving, 1.2 s crouched. |
| D6 | Kick (Q-S8): `scout::kKick = tf_recoil::KickDef{ SCOUT_KICK_PITCH -8, SCOUT_KICK_YAW_MAX 1.5, SCOUT_KICK_RISE 0.03, SCOUT_KICK_TIME 1.20 }` with `static_assert( SCOUT_KICK_TIME < SCOUT_CYCLE_TIME )`. The curve math is already shared and pure (`tf_recoil::Start`, `Active`, `Offset`, `KickSeed`). The Scout context has its own `m_kick` and a private `UpdateKick()` driver, the same 20 lines as the AWP's: it sets the punch from the curve, clears it at `SCOUT_KICK_TIME`, and logs `TFKICK`. It is called first in `ItemPostFrameBegin`, then `CScopedWeaponContext::ItemPostFrameBegin()`. `m_kick` is reset on deploy, holster and reload, and networked as the AWP's (`fuser2` yaw, `fuser3` pitch, after the scoped base writes `iuser3`). **The AWP is not changed.** Moving the driver into a shared helper used by both would touch the AWP, so it is out of scope unless the human asks. |
| D7 | Damage: `tf_ballistics` row `{ BULLET_PLAYER_762NATO_SCOUT, SCOUT_DAMAGE 75, SCOUT_RANGE_MODIFIER 0.98f, SCOUT_DISTANCE 8192.0f, "Scout 7.62 NATO" }`. |
| D8 | Chamber (P11f, CLAUDE.md): `SCOUT_CHAMBER true`, passed to the `CScopedWeaponContext` constructor. A reload with at least 1 round loaded fills to **11** (`reload`, no bolt cycle); from empty it fills to **10** (`reload_empty`, bolt cycle). A reload that adds nothing (11 loaded, or no reserve) does nothing and the zoom stays (the AWP's guard). Drop and pick-up keep `m_iClip`. |
| D9 | Third person: `SCOUT_HOLD_EXT "ak47"` (every TF rifle-class weapon, the AWP included; the p_ model is on `Bip01`). No `tf_player_anim` change. |
| D10 | Speed (Q-S6, Q-S7): `SCOUT_WEIGHT 30` (ItemInfo, CS), `SCOUT_WEIGHT_KG 3.6f` -> `WeightKg()`, and `ExtraSpeedPenalty()` = `IsZoomed() ? tf_speed::kScopeZoomExtraPenalty : 0`. `scout::SpeedPenaltyFor( bool zoomed )` follows the AWP / Dragunov pattern. Everything derives from `tf_speed` (no CS 260 / 220). |
| D11 | Shell (Q-S9): `SCOUT_EJECTS_SHELLS true`, shell model `TF_AMMO_SHELL( SCOUT_AMMO )` (`762nato`, installed by the Dragunov block), `SCOUT_SHELL_DELAY 0.56f`. `CScoutFireEvent` queues it through `tf_delayed_shells::Queue( ..., SCOUT_SHELL_DELAY, ... )` **only when `bparam1 == 0`** (not the last round). A `TFSHELL skip-last` log line covers the other case. The shell leaves from attachment 1 (`bolt`). |
| D12 | World and back model: the p_ model only (`SCOUT_P_MODEL`), used by Precache, Spawn, Deploy, `PlayerWeaponModel()`, the registry row, the armoury and the ground row. No `w_` model, no `PRECACHE_MODEL` of a `w_`. |
| D13 | Data file `content/tactical-force/data/weapons/weapon_scout.json` (`version` 1, `class` `weapon_scout`). **`backWeapon` slot 0 row**: start with `tf_dev_backweapon_start scout` or `tf_dev_backweapon_fit scout save` (P15an: check the scope and bolt handle are not against the spine, and turn the row 180 degrees about the barrel if they are). Hand-tune with `tf_dev_backweapon_id` / `_ofs` / `_ang` and `tf_dev_backweapon_print save`. Judge from screenshots from the right side and behind-right, standing, side by side with the AWP row as the reference. **`ground` row**: start with `tf_dev_groundweapon_start scout save`, hand-tune with `tf_dev_groundweapon_id` / `_ofs` / `_ang` and `tf_dev_groundweapon_print save`, and judge from a standing view and a close side view. The human approves both by screenshot. Listed in the plan and the PR. |
| D14 | Bots: a `tf_bot_loadout` kTable row `{ WEAPON_SCOUT, BotClass::Sniper }`. Bots are MP only (the documented exception to SP / MP parity). No NPC row (Q-S12). |
| D15 | **Sound paths: the import places the files at the model's baked paths; the QC is not changed.** The brief asked to pick one, and this is the choice, for three reasons. (1) `build_scout` is the human's folder and read-only for agents. `call :skin` copies whatever the human compiles, with no hash pin, so re-targeting the events means asking the human to edit `v_scout.qc` and recompile, which adds a dependency. (2) Every earlier third-party v_ model keeps its baked names: the MAC-10 (`weapons/mac10_clipout.wav`, `holster-1.wav`, `dryfire_pistol.wav`), the Dragunov (`weapons/g3sg1_*.wav`), the XM1014, the M3, the USP and the M4A1 (Q-M8). (3) Everything the **code** names still follows the rule: the main fire sound `sound/weapons/scout/scout.wav` (`TF_WEAPON_FIRE_SOUND`), the dry click `sound/weapons/scout/dryfire_scout.wav` and the zoom click `sound/weapons/scout/zoom_scout.wav` (`TF_WEAPON_SOUND`). The six `scout_*` files go flat into `sound/weapons/`, and no other block writes those paths. `holster-1.wav` and `dryfire_pistol.wav` are already installed by the MAC-10 block from byte-identical files, so the Scout block does **not** row them again: no two rows share a destination (the import script's rule). `weapon_scout` precaches both, as `weapon_mac10` does. The server entity precaches the fire sound, the dry click, the zoom click (through the row) and the eight baked paths. |
| D16 | SP / MP parity: every rule lives in the shared context (`game_shared`) and the shared registry, scope, armoury, carry and accuracy tables. Nothing goes in `CHalfLifeRules` or `CHalfLifeMultiplay`. Drop and next-weapon use the P14z shared path. The zoom FOV and resume are the scoped base's, already the same in SP and MP. |

## 4. Database / API / environment

- Database: none. API: none.
- **Environment variables: one new, optional:**

| Name | Purpose | Required | Default | Example | Read by | Binding / validation |
|---|---|---|---|---|---|---|
| `TF_SCOUT_SOUND_DIR` | The Scout sound pack's `sound\weapons` folder (holds `scout_fire-1.wav` and `scout_*.wav`; the pack the human named; read as data only) | optional | `%USERPROFILE%\Downloads\scoutnew11\V_models\czero_addon\sound\weapons` | `D:\assets\scoutnew11\V_models\czero_addon\sound\weapons` | `scripts\import-dev-assets.bat` | `if "%TF_SCOUT_SOUND_DIR%"=="" set ...` (the `TF_M4A1_SOUND_DIR` pattern). Every source is checked by SHA-256; any missing or different source skips the whole Scout block with one console line. Not secret. |

The block also reads the existing `CS_ROOT` (`%CS%`), `TF_SCOPE_ADDON_DIR` and `TF_SKINS_DIR`. None of them is secret.

## 5. Files to create / change

Fork (`tf/p15ap-scout` from `tf-base-171`):
- **New** `game_shared/weapons/scout.{h,cpp}`: the constants, `scout::kKick`, `scout::SpeedPenaltyFor`, and `CScoutWeaponContext`. Template:
  `awp.{h,cpp}`.
- **New** `server/weapons/weapon_scout.{h,cpp}`:
  - `CScout : CBasePlayerWeapon` and `LINK_ENTITY_TO_CLASS( weapon_scout, CScout )`.
  - Spawn: `SCOUT_P_MODEL` and `FallInit`.
  - Precache: v_, p_, `TF_AMMO_SHELL( SCOUT_AMMO )`, the fire sound, the zoom sound from the row, the dry click, and `weapons/scout_boltopen.wav`,
    `_boltpull`, `_boltpush`, `_boltclose`, `_clipout`, `_clipin`, `weapons/holster-1.wav`, `weapons/dryfire_pistol.wav`.
  - Template: `weapon_awp.*`.
- **New** `client/events/scout_fire_event.{h,cpp}`: `CScoutFireEvent`. Template: `awp_fire_event.*`, with the last-round shell rule of D11.
- Change `game_shared/item_info.h`: append `BULLET_PLAYER_762NATO_SCOUT, // Scout (P15ap): CS Scout damage 75, range modifier 0.98`.
- Change `game_shared/weapons/tf_weapon_registry.cpp`: include, plus this row after the M4A1:
  `{ SCOUT_CODE, "weapon_scout", WEAPON_SCOUT, "SCOUT", SCOUT_TRIGGER_MODES, WeaponClass::SniperRifle, SCOUT_P_MODEL, SCOUT_WEIGHT_KG, SCOUT_LAST_SHOT_ANIM, SCOUT_HOLD_EXT, SCOUT_NAMED_ANIMS },	// P15ap`.
- Change `game_shared/weapons/tf_armoury.cpp`: include, plus an appended row
  `{ 8, "weapon_scout", "Scout" },	// P15ap: [RGD] weapons.h:89 ARMOURY_SCOUT = 8 (a retail CS 1.6 item); appended so At( 0..17 ) keep their indices`.
- Change `game_shared/weapons/tf_scope.cpp`: include, plus the D3 row after the Dragunov, with a comment: "Scout (P15ap): the AWP's row, FOV 40 (CS 40 / 15
  reduced to one level, as the AWP), the drop and resume of a bolt action".
- Change `game_shared/weapons/tf_accuracy.cpp`: include, `kScoutCone`, `kScout`, the profile row, and the sustained row (D4, D5).
- Change `game_shared/weapons/tf_ballistics.cpp` (include + row), `tf_carry.cpp` (include + `{ WEAPON_SCOUT, SCOUT_DEFAULT_CARRY }`) and
  `tf_occlusion.cpp` (`case 37:` in the `return 40` row, comment "Scout (P15ap)").
- Change `game_shared/bot/tf_bot_loadout.cpp`: include + the Sniper row.
- Change `client/weapon_predicting_context.cpp`: include + `case WEAPON_SCOUT:`.
- Change `client/events/game_event_manager.{h,cpp}`: include + `RegisterScoutEvents()` hooking `TF_WEAPON_EVENT( "scout" )` to `CScoutFireEvent`.
- Change `server/weapons.cpp` `W_Precache`: `UTIL_PrecacheOtherWeapon( "weapon_scout" )`.
- Change `server/entities/armoury_entity.cpp`: header comment `8 -> weapon_scout`.
- The self-test files of section 8.
- `TACTICAL_FORCE.md`: a "Scout (P15ap, tf-base-172)" section covering:
  - class, code, id 37, position 15 (the last Primary position);
  - the values with their [RGD] lines;
  - the one-level scope row;
  - the chamber;
  - the explicit sustained values;
  - the curve kick;
  - the last-round shell rule;
  - the baked sound paths and the MAC-10 dependency;
  - armoury item 8.

  The 7.62 NATO ammo row also lists the Scout.

hl (`features/p15ap-scout`):
- `content/tactical-force/tactical-force-cs.fgd` (**keep CRLF**):
  - line 1027 `8: "weapon_scout"` -> `8: "weapon_scout (CS Scout) [TF]"`;
  - the header comment, line 4, lists `8 Scout` in item order ("... 6 M4A1, 7 AUG A1, 8 Scout, 9 Dragunov, ...").
- **New** `content/tactical-force/sprites/weapon_scout.txt`: 10 lines in the Dragunov file's layout.
  - `weapon` / `weapon_s`: `weapons/scout/select_scout` / `select-active_scout` `0 45 170 45`, the CS `weapon_scout.txt` 640 crop of
    `640hud12` / `640hud13`.
  - `ammo`: `ammo/762nato/hud_762nato 72 72 24 24`.
  - crosshair and autoaim as in every file, at 320 and 640.
- **New** `content/tactical-force/events/scout.sc`: the one-line comment file of the other events.
- **New** `content/tactical-force/data/weapons/weapon_scout.json` (D13). **Listed in the plan and the PR.**
- `scripts/import-dev-assets.bat` (section 9).
- `scripts/run.bat`: one warning line when `models\weapons\scout\v_scout.mdl` is missing, as for the M4A1 (line 36).
- `README.md`:
  - a "Scout sniper rifle (P15ap)" entry like the M4A1's;
  - item 8 in the armoury paragraph;
  - `TF_SCOUT_SOUND_DIR` in the env table;
  - the import file count.
- The gitlink `game/primext` -> `tf-base-172`, this task's `implementation-plan.md` (developer) and `evidence/`.
- No change to `CLAUDE.md` or the agent wiring blocks.

## 6. Contract (signatures and constants only)

```cpp
// game_shared/weapons/scout.h  (includes as awp.h)
#define WEAPON_SCOUT			37	// the 6-bit m_iId range (C4 32, SG 552 33, M61 34, Flashbang 35, M4A1 36); 60-63 are the test-build dev weapons
#define SCOUT_CODE			"scout"	// Q-S1: models/weapons/scout/{v,p}_scout.mdl (skins folder build_scout)
#define SCOUT_P_MODEL			TF_WEAPON_MODEL( SCOUT_CODE, "p" )	// the one source of the p_ model (Precache, Spawn, Deploy, PlayerWeaponModel, registry, armoury, ground)
#define SCOUT_HOLD_EXT			"ak47"	// D9
#define SCOUT_CLASSNAME			weapon_scout
#define SCOUT_MAX_CLIP			10	// [RGD] weapontype.h:192
#define SCOUT_DEFAULT_GIVE		10	// [RGD] weapontype.h:159
#define SCOUT_DEFAULT_CARRY		30	// the P12m pattern (AWP, Dragunov): 3 magazines of 10 (7.62 NATO carry limit 90)
#define SCOUT_AMMO			"762nato"	// the existing tf_ammo row (Dragunov); [RGD] wpn_scout.cpp:43 762Nato
#define SCOUT_WEIGHT			30	// [RGD] weapontype.h:220
#define SCOUT_WEIGHT_KG			3.6f	// Q-S6: Steyr Scout ~3.0 kg + scope and rings ~0.3 kg + a loaded 10-round magazine ~0.3 kg (penalty = weight x tf_speed::kPenaltyPerKg)
#define SCOUT_CYCLE_TIME		1.25f	// [RGD] wpn_scout.cpp:98-110 (48 RPM); Q-S11: no rate-of-fire range
#define SCOUT_RELOAD_TIME		2.0f	// [RGD] weapons.h:1619 (fallback only; the named set reads reload 1.152 s / reload_empty 2.0 s from the model)
#define SCOUT_DRY_DELAY			0.2f	// [RGD] wpn_scout.cpp:137
#define SCOUT_DAMAGE			75	// [RGD] weapons.h:1617
#define SCOUT_RANGE_MODIFIER		0.98f	// [RGD] weapons.h:1618
#define SCOUT_DISTANCE			8192.0f	// [RGD] wpn_scout.cpp:165 (penetration 3 is not modelled)
#define SCOUT_ZOOM_FOV			40	// Q-S3: the single level ([RGD] wpn_scout.cpp:74; CS's second level 15 is dropped, as for the AWP)
#define SCOUT_UNSCOPED_ADD		0.025f	// [RGD] wpn_scout.cpp:129
#define SCOUT_STILL_SPEED		10.0f	// the sniper blend (AWP / AR-10 / Dragunov), fixed, not scaled
#define SCOUT_MOVE_SPEED		80.0f
#define SCOUT_SETTLE_TIME		1.0f	// D4: > 0 (Settle divides by it); no effect while the worst tier equals the settled tier
#define SCOUT_MIN_ACCURACY		70.0f	// Q-S5 (sniper rule: explicit)
#define SCOUT_ACCURACY_DROP		1.0f
#define SCOUT_ACCURACY_STABLE_TIME	1.5f
#define SCOUT_KICK_PITCH		-8.0f	// Q-S8: the AWP's P12g values (CS gives both -2)
#define SCOUT_KICK_YAW_MAX		1.5f
#define SCOUT_KICK_RISE			0.03f
#define SCOUT_KICK_TIME			1.20f	// before the 1.25 s bolt end
#define SCOUT_SHELL_DELAY		0.56f	// [RGD] wpn_scout.cpp:153
#define SCOUT_CHAMBER			true	// CLAUDE.md (2026-12-04): 10 + 1 after a reload with a round loaded, 10 from empty (P11f)
#define SCOUT_EJECTS_SHELLS		true	// P11h; delayed, and none on the last round (D11)
#define SCOUT_TRIGGER_MODES		tf_trigger::kSemiOnly	// a bolt action is a Semi weapon (the AWP)
static_assert( tf_trigger::IsValidDef( SCOUT_TRIGGER_MODES ), "P15ap: the Scout mode table is valid" );
// fallbacks, used only when the model cannot be read (frames @ fps of the human's v_scout.mdl, 2026-12-09)
#define SCOUT_DRAW_ANIM_TIME		tf_shoot_anim::FrameLength( 31, 25.0f )	// draw, draw_empty 1.2 s
#define SCOUT_DRAW_INITIAL_ANIM_TIME	tf_shoot_anim::FrameLength( 41, 30.0f )	// 1.333 s
#define SCOUT_SHOOT_ANIM_TIME		tf_shoot_anim::FrameLength( 49, 36.0f )	// 1.333 s (bolt cycle inside)
#define SCOUT_SHOOT_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 17, 36.0f )	// 0.444 s (no bolt)
#define SCOUT_RELOAD_ANIM_TIME		tf_shoot_anim::FrameLength( 39, 33.0f )	// 1.152 s
#define SCOUT_RELOAD_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 67, 33.0f )	// 2.0 s
#define SCOUT_NAMED_ANIMS		true
#define SCOUT_LAST_SHOT_ANIM		-1	// P14i: the named set owns the last shot (shoot_empty)

namespace scout
{
inline float SpeedPenaltyFor( bool zoomed ) { return tf_speed::PenaltyFromWeight( SCOUT_WEIGHT_KG ) + ( zoomed ? tf_speed::kScopeZoomExtraPenalty : 0.0f ); }
constexpr tf_recoil::KickDef kKick = { SCOUT_KICK_PITCH, SCOUT_KICK_YAW_MAX, SCOUT_KICK_RISE, SCOUT_KICK_TIME };
static_assert( SCOUT_KICK_TIME < SCOUT_CYCLE_TIME, "P15ap: the kick is over before the next shot is possible" );
}

class CScoutWeaponContext : public CScopedWeaponContext
{
public:
	CScoutWeaponContext() = delete;
	CScoutWeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// base( layer, SCOUT_CHAMBER, SCOUT_EJECTS_SHELLS, SCOUT_TRIGGER_MODES ); m_iDefaultAmmo 10; m_iId 37;
										// SetSustainedAccuracy( SCOUT_MIN_ACCURACY, SCOUT_ACCURACY_DROP, SCOUT_ACCURACY_STABLE_TIME ); precaches events/scout.sc
	~CScoutWeaponContext() = default;
	int iItemSlot() override { return 1; }
	int GetItemInfo( ItemInfo *p ) const override;	// iSlot 0, iPosition 15, ammo 762nato (iMaxAmmo1 = its maxCarry 90), clip 10, ITEM_FLAG_SELECTONEMPTY, weight 30, iId 37
	bool Deploy() override;				// D2
	const char *PlayerWeaponModel() const override { return SCOUT_P_MODEL; }
	void Holster() override;			// kick reset, then CScopedWeaponContext::Holster() (zoom drop, resume 0)
	void PrimaryAttack() override;			// D1
	// SecondaryAttack: inherited (CScopedWeaponContext: the one-level zoom toggle, D3)
	void Reload() override;				// D2 / D8
	void WeaponIdle() override;			// ResetEmptySound(); NamedWeaponIdle();
	void ItemPostFrameBegin() override;		// UpdateKick(), then CScopedWeaponContext::ItemPostFrameBegin() (the zoom resume)
	void WriteNetExtra( WeaponNetExtra &out ) const override;	// scoped base (iuser3 resume) + fuser2 = m_kick.yaw, fuser3 = m_kick.pitch
	void ReadNetExtra( const WeaponNetExtra &in ) override;
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;	// the constants above per role; idle and holster 0 (as the AWP)
	const char *EmptySound() const override;	// TF_WEAPON_SOUND( SCOUT_CODE, "dryfire" )
	float WeightKg() const override { return SCOUT_WEIGHT_KG; }
	float ExtraSpeedPenalty() const override;	// IsZoomed() ? tf_speed::kScopeZoomExtraPenalty : 0
	uint16_t m_usFireScout;
	tf_recoil::Kick m_kick;
private:
	void UpdateKick();				// D6
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CScoutWeaponContext> { static constexpr int32_t value = WEAPON_SCOUT; };

// game_shared/weapons/tf_accuracy.cpp
constexpr Tier kScoutCone = { 0.2f, 0.075f, 0.0f, 0.007f };	// [RGD] wpn_scout.cpp:96-111 (scoped: air, moving, ducking, standing)
constexpr Profile kScout = { ProfileKind::Settle, kScoutCone, AddTier( kScoutCone, SCOUT_UNSCOPED_ADD ), 0,0,0,0, 0,0,0,0,0,0, "Scout",
	{ kScoutCone, AddTier( kScoutCone, SCOUT_UNSCOPED_ADD ), SCOUT_CYCLE_TIME, SCOUT_SETTLE_TIME, SCOUT_STILL_SPEED, SCOUT_MOVE_SPEED } };

// server/weapons/weapon_scout.h
class CScout : public CBasePlayerWeapon { DECLARE_CLASS( CScout, CBasePlayerWeapon ); public: CScout(); void Spawn( void ); void Precache( void ); };
// client/events/scout_fire_event.h
class CScoutFireEvent : public CBaseGameEvent { public: CScoutFireEvent( event_args_t *args ); void Execute(); private: Vector GetShootDirection( const matrix3x3 &camera ) const; };
```

## 7. Rules checklist (CLAUDE.md, a new Primary-slot sniper weapon)

| Rule | How this design meets it |
|---|---|
| Named 11-animation set | D2; registry `SCOUT_NAMED_ANIMS true`; the model has exactly the 11 sequences (2.1). `TestMigratedModelsComplete` covers it through the registry loop. |
| v_ right-handed, drawn as is; `target_view` | The model is right-handed, and attachments 3-5 are `target_view`: the P15r tilt during draw, reload and holster, with no code. |
| p_ idle / idle_empty; `call :skin` | 2.1; `call :skin scout` (section 9). |
| Round in the chamber | D8 (`SCOUT_CHAMBER true`; not one of the exceptions). |
| Sustained-fire accuracy (sniper: all three explicit) | D5 (`SetSustainedAccuracy` + `SustainedFor` row; the values are Q-S5). |
| Rate of fire range | Q-S11 (none). |
| Real-life movement speed | D10 (3.6 kg x `kPenaltyPerKg`: 134.0 u/s; zoomed 94.7 u/s; all from `tf_speed`). |
| No `w_` model, ground row | D12, D13. |
| Back-weapon data file | D13 (`weapon_scout.json` `backWeapon` slot 0). |
| FGD | Section 5 (item 8 label + header comment, CRLF). |
| Weapon assets / never committed | Section 9: the models only through `call :skin scout`; the sounds, sprites and reticle through hash-pinned rows; nothing from `skins\build_scout`, the pack or the CS install enters git. |
| One zoom level, AWP path reused | D3 (one `tf_scope` row; `CScopedWeaponContext`; no new zoom code, AWP untouched). |
| SP / MP parity | D16; section 8.3 runs every check in both. |
| Test build vs real game | The new self-tests go in the existing test-build-only files (`#ifdef TF_DEV_TESTS`). The weapon, its `TFSHOT` / `TFKICK` lines and the data file are in both builds. Real-build smoke run. |

## 8. Tests

### 8.1 New self-tests (test build)

| File | Function | Covers |
|---|---|---|
| `client/tf_weapons_selftest.cpp` | `TestScout` | **Constants:** id 37, clip 10, give 10, carry 30, weight 30 / 3.6 kg, damage 75, range 0.98, distance 8192, cycle 1.25, reload 2.0, zoom FOV 40, chamber, shells, shell delay 0.56, ammo `762nato`. **Asset macros:** v_, p_, fire `weapons/scout/scout.wav`, `dryfire_scout.wav`, `zoom_scout.wav`, the `select` / `select-active` / `scope` sprites. **Registry row:** `FindByCode( "scout" )`, `Resolve( "weapon_scout" )`, `FindById( 37 )`, HUD `SCOUT`, `SniperRifle`, Semi only (default Semi), p_ model, 3.6 kg, `lastShotAnim -1`, `namedAnims`, hold `ak47`. **Ids and ammo:** within `kMaxId`, and `BackIdOf( PackPlayerClass( 37, 3 )) == 37`; the existing `762nato` row, `DefaultCarryFor( 37 ) == 30 <= 90`, `tf_ammo::Count()` unchanged. **Chamber:** `ReloadTarget( 10, true, 5 ) == 11`, `( 10, true, 0 ) == 10`. **Ballistics:** 75 / 74 / 73 / 72 / 69 / 66 / 63 at 0 / 250 / 500 / 1000 / 2000 / 3000 / 4096 u. **Armoury:** `Find( 8 )` -> `weapon_scout`, `ModelFor` = `SCOUT_P_MODEL`, csName `Scout`, `At( 18 ).item == 8`. **Other tables:** `GetProfile( 37 )` kind Settle; `MuzzleFlashType( 37 ) == MuzzleFlashType( WEAPON_AWP )`; `tf_npc_weapon::SpecFor( 37 ) == nullptr`; `HidesHipCrosshair( SniperRifle )`. **Context:** ItemInfo slot 0 / position 15 (`< MAX_WEAPON_POSITIONS`) / clip 10 / id 37, `iItemSlot() == 1`, `UsesNamedAnims()`, `PlayerWeaponModel()`, `EmptySound()`, `m_iDefaultAmmo == 10`. **Speed:** `GetSpeedPenalty()` = 3.6 x `kPenaltyPerKg` (13.49 within 0.01) unzoomed and + `kScopeZoomExtraPenalty` zoomed, so 134.0 and 94.7 u/s. **Rate of fire:** `RangeFor( 37 )` is `kNone`. |
| `client/scope_selftest.cpp` | `TestScoutScopeRow` | `GetScope( WEAPON_SCOUT )` is valid (`IsValidRow`): FOV 40, `hideHipCrosshair`, `hideViewModelZoomed`, `resumeAfterShot`, `zoomSelectsTier`, reticle `sprites/weapons/scout/scope_scout.spr`, sound `weapons/scout/zoom_scout.wav`. **One level:** `ToggleFov( 0, 40 ) == 40`, `ToggleFov( 40, 40 ) == 0`, and a third toggle gives 40 again (no 15). `AccuracyMode( 37, held, true ) == Primary` and `( 37, held, false ) == Secondary` for both `held`. |
| `client/tf_accuracy_selftest.cpp` | `TestScoutProfile`, `TestScoutSustained` | **Profile:** Settle kind, csName `Scout`. Settled spread scoped: standing 0.007, ducking 0.0, air 0.2, moving at 80+ u/s 0.075, and at 45 u/s the 0.5 blend (0.041). Unscoped is each + 0.025. Right after a shot it equals settled (no settle effect: D4), at age 0, 1.25 and 2.25 s. **Sustained:** `SustainedFor( 37 )` = { 70, 1, 1.5 } and equals the context's values. A still shooter at 70 recovers to 100 in 1.5 s (1.2 s crouched), with no recovery while moving. 30 shots in a row with no recovery reach 70 and stay. |
| `client/tf_trigger_selftest.cpp` | `TestScoutContext` | **Modes:** Semi only, `switch_fire_mode` refused. **Firing:** one round per press; a held trigger fires once; the next press is accepted at 1.25 s, not before. One dry click per press at clip 0 (0.2 s). **Animations:** the round that empties the magazine plays `shoot_empty`, the others `shoot` (by name). **Zoom:** a scoped shot drops the FOV to 0 and sets the resume; the zoom comes back at 1.25 s, not when the reload is pending (`DecideZoomResume`). **Reload:** with rounds left it gives 11 (`reload`), from empty 10 (`reload_empty`), and a full or no-reserve reload does nothing and keeps the zoom. **Kick:** starts at the shot, peaks within 0.05 s, is 0 at 1.20 s, and round-trips through `WriteNetExtra` / `ReadNetExtra` together with the resume flag (`iuser3`). Holster and deploy clear it. |
| `client/tf_weapon_anim_selftest.cpp` | `TestScoutNamedSet` | The context `UsesNamedAnims()`. `FallbackAnimLength` per role: draw 1.2, draw_initial 1.333, shoot 1.333, shoot_empty 0.444, reload 1.152, reload_empty 2.0, idle / holster 0. With the installed model (SKIP when not installed): the same lengths from the model within 1 ms, and the 11 names found. |
| `client/hud_panels_selftest.cpp` | `TestWeaponSlotTableScout` | With a pistol, the M4A1 (14), the Scout (15) and, in the test build, the METER (13): `GetFirstPos( 0 )` and next / previous reach all of them, and no two share a cell. Position 15 is the last cell (`MAX_WEAPON_POSITIONS - 1`). |
| (event logic) `client/scope_selftest.cpp` | `TestScoutShellRule` | The pure helper `scout::QueuesShell( bool lastRound )` (declared in `scout.h`, used by `CScoutFireEvent`) returns true for a normal round and false for the last round (D11). |
| existing loops (no change) | `TestMigratedModelsComplete`, `TestBackWeapon`, `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestWeaponNames`, `TestLastShotInstalledModels`, the `tf_scope` rows loop (`scope_selftest.cpp:78-89`) | They pass with the new registry row, scope row, data file and installed model (they iterate the tables). |

Contract addition for the shell rule: `namespace scout { constexpr bool QueuesShell( bool lastRound ) { return !lastRound; } }`.

### 8.2 Existing tests that must change (**BLOCKED: awaiting human confirmation**; line numbers at `tf-base-171`)

| # | Test | Change | Why |
|---|---|---|---|
| 1 | `client/tf_trigger_selftest.cpp:224` (`TestModeTable`) | `Count() == 23` -> `24`; message names the Scout as the eighteenth row. The Scout falls into the Semi-only branch (no list change); the `:225` message adds "Scout" to the Semi list. | new registry row |
| 2 | `client/tf_trigger_selftest.cpp:708` (ArmouryMode message) | message adds the Scout to "give Semi" (the logic at `:704` already gives it Semi) | wording only |
| 3 | `client/tf_trigger_selftest.cpp:2376` (`TestLastShotRegistry`) | row `{ WEAPON_SCOUT, -1, "Scout" }`; `Count() == 23` -> `24` | new registry row |
| 4 | `client/tf_weapons_selftest.cpp:889` | armoury `Count() == 18` -> `19` | appended armoury row |
| 5 | `client/tf_weapons_selftest.cpp:2438-2442` | `i != 8` added to the "every other item" loop; `Count() == 18` -> `19` (message updated); the `At( 0..9 )` checks unchanged | item 8 is mapped |
| 6 | `client/tf_weapon_anim_selftest.cpp:496` (`TestNonMigratedUnchanged`) | `WEAPON_SCOUT` joins the named-set id list; the comment adds P15ap | new named-set row |
| 7 | `client/tf_npc_selftest.cpp:952` (`TestNpcPlayerAnim`) | literal row `{ "scout", "ak47" }` | every registry row needs a literal hold row |
| 8 | `client/tf_player_anim_selftest.cpp:968-977` (hold list) | `CScoutWeaponContext sc( L() );` and `{ &sc, SCOUT_HOLD_EXT }` | the deploy hold of the new weapon |
| 9 | `client/tf_player_anim_selftest.cpp:318` (`TestReloadRateLive` list) | row `{ "Scout", "ak47", SCOUT_RELOAD_TIME }` | the third-person reload pose |
| 10 | `client/tf_bot_selftest.cpp:977` and `:991` | `pool.count == 13` -> `14`; the Sniper check adds `InCat( Sniper, pool, IdOf( "weapon_scout" ))` and the message "Sniper = AWP, Dragunov, AR-10, Scout" | every primary needs a bot class |
| 11 | `client/tf_player_anim_selftest.cpp:580` (`kPrimaryCodes`) | add `"scout"` | penetration check of the new back placement |
| 12 | `client/tf_view_tilt_selftest.cpp:118-125` (`TestInstalledModels`) | row `{ TF_WEAPON_MODEL( SCOUT_CODE, "v" ), "Scout" }` (recommended) | the model carries `target_view` |
| 13 | `client/tf_weapons_selftest.cpp:146` / `:716` / `:740` (tombstone / filter counts) | **only if** a count moves. It should not: `weapon_scout` is in neither list. The developer records it. | conditional |

If the developer finds another count or list check that the new registry, armoury, scope, bot or sustained row breaks, it is added here and the
developer stops for confirmation.

### 8.3 In-game checks (test build, the developer's own worktree install, never the human's `dist\x64`)

Run both **SP** (`scripts\run.bat x64 +map fy_dust_c11`) and **MP** (`scripts\run.bat x64 +map fy_dust_c11 +maxplayers 4` with a second client). The
list is the same in each, logged to `evidence/log-play-sp.txt` / `log-play-mp.txt`:
1. `give weapon_scout` (and `give scout`), `tf_dev_armoury 8` (no item-8 display on the test maps).
2. The first draw plays `draw_initial`, later draws play `draw`, and an empty gun plays `draw_empty` (sequence indices in the log). Holster before a
   switch to the pistol; `holster_empty` when empty.
3. Fire: `TFSHOT fire` once per press, never closer than 1.25 s. `sust=` falls 1 per shot and recovers in 1.5 s standing still (1.2 s crouched),
   paused while walking. `T` is refused (Semi only).
4. **One zoom level:** right-click goes to FOV 40, right-click again to 90 (normal), and a third right-click to 40 again; never 15 (the `TFSCOPE` lines).
   A scoped shot drops the zoom and it returns at 1.25 s (the bolt sounds play in between). The reticle overlay, the hidden view model and the hidden
   hip crosshair appear as for the AWP.
5. The last round plays `shoot_empty` then `idle_empty`, with **no shell** (`TFSHELL skip-last`); other rounds queue the 7.62 shell 0.56 s after the
   shot. Dry click once per press, 0.2 s apart.
6. Reload with rounds left: `reload`, 11 rounds, 1.15 s. From empty: `reload_empty`, 10 rounds, 2.0 s. A reload while zoomed drops the zoom.
7. **Drop with the pistol carried** selects the pistol (P14z, the non-trivial case). Re-pick keeps the clip and chamber. A second primary is refused
   while the Scout is held. An `ammo_762nato` box fills toward 90.
8. Speed (the `TFSPEED` line): 134.0 u/s in hand, 94.7 u/s zoomed, walk 68.75.
9. Third person (`tf_dev_cam_yaw`, MP second client): the Scout visible in hand with the `ak47` hold, standing and crouched, idle, firing and
   reloading (`TFPANIM ext=ak47`). Muzzle flash, tracer, fire sound, the bolt and clip sounds from the baked paths, the draw's `holster-1` and click
   sounds; no "missing sound" line.
10. Back and ground rows (D13): screenshots from the right side and behind-right, standing (back), and a standing view and close side view (ground),
    with the AWP as the side-by-side reference. A first-person screenshot (view tilt during reload, the scope overlay).
11. Every self-test suite passes (`evidence/log-selftests.txt`).

**Real-build smoke run** (SP and MP): give, zoom in and out, fire a magazine, both reloads, drop and re-pick, no `Host_Error`
(`evidence/real-build-{sp,mp}-smoke.txt`). Agent runs use the `run.bat` switch that stops the game capturing the mouse or taking focus.

## 9. Import script block (Scout, all-or-nothing, 12 files; then the skin line)

Placed after the M4A1 block: `set SCOUTOK=1`, 12 `:check`, then 12 `:row`, then `goto scout_done`. The skip label `:scout_skipped` echoes "Scout skipped: a
source is missing or differs; no Scout sound, icon or reticle installed". The block comment says:
- the models are the human's own (`call :skin scout`);
- the sounds come from the pack the human named (`TF_SCOUT_SOUND_DIR`, "By: Ritual Ent., Ja_To_On_098/Ja_Exe/Gaben_WT", no licence, personal dev
  install only);
- the six `scout_*` sounds are installed at the v_ model's baked flat paths, keeping their names (D15);
- `weapons\holster-1.wav` and `weapons\dryfire_pistol.wav`, which the model also plays, come from the MAC-10 block (byte-identical files; install the
  MAC-10 files too);
- the 7.62 NATO shell, pick-up pair and HUD icon come from the Dragunov block;
- `scout_bolt.wav` is not used.

| Source | Destination | SHA-256 |
|---|---|---|
| `%TF_SCOUT_SOUND_DIR%\scout_fire-1.wav` | `sound\weapons\scout\scout.wav` | `37e584955664f8615ead13acc4075a4a684258d09ef6e0c6a36b2af876511e7a` |
| `%TF_SCOUT_SOUND_DIR%\scout_boltopen.wav` | `sound\weapons\scout_boltopen.wav` (baked) | `34bb2010be1067368e580a8819a2f3a79380aaf183574fb8f2a5c2b4b1eddd59` |
| `%TF_SCOUT_SOUND_DIR%\scout_boltpull.wav` | `sound\weapons\scout_boltpull.wav` (baked) | `69ab560d3df7de9ad4eb6cfd96c1f872351369185dbdcce117177b5b8ae100ca` |
| `%TF_SCOUT_SOUND_DIR%\scout_boltpush.wav` | `sound\weapons\scout_boltpush.wav` (baked) | `8391633bb3d15df958cc49c295bc0e7fc4b653f8f3bed41d6d1db9e898619e07` |
| `%TF_SCOUT_SOUND_DIR%\scout_boltclose.wav` | `sound\weapons\scout_boltclose.wav` (baked) | `02e4e20e840d4bd52e2712d2a0f313e7ae27ae8ad357d4d04a5f5febcb67e21d` |
| `%TF_SCOUT_SOUND_DIR%\scout_clipout.wav` | `sound\weapons\scout_clipout.wav` (baked) | `dcada755fd6518d91925273016d9aadd32945b694ca0483267f96b281d440329` |
| `%TF_SCOUT_SOUND_DIR%\scout_clipin.wav` | `sound\weapons\scout_clipin.wav` (baked) | `e5058c49dd0d2967d94b68c5bf6f502d0d273488634d66b6abaf51cd79905d13` |
| `%CS%\sound\weapons\dryfire_rifle.wav` | `sound\weapons\scout\dryfire_scout.wav` | `c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6` |
| `%CS%\sound\weapons\zoom.wav` | `sound\weapons\scout\zoom_scout.wav` | `15bc0611f8e78fb5cfa360cf1b821973cf025ea2d32db90171420804be3fd9ef` |
| `%CS%\sprites\640hud12.spr` | `sprites\weapons\scout\select_scout.spr` | `0439f6755839efd2dd2048f1a747a2da38bf805e167de198fc76b7332e5bf2a5` |
| `%CS%\sprites\640hud13.spr` | `sprites\weapons\scout\select-active_scout.spr` | `185f6b23b6a69bf744498bacff8752a2b0726fcc6ed3af4e7ecc13a893637d6a` |
| `%TF_SCOPE_ADDON_DIR%\scope_scout.spr` | `sprites\weapons\scout\scope_scout.spr` | `7b5754a888497ad8900fb25fb3aba79a79349fd08534a4fdd9efb9d31614032e` |

At the end, with the other skin lines: `call :skin scout`. There are no `:skinsound` lines: every sound is a pinned row above.

The header gets the `TF_SCOUT_SOUND_DIR` rem line and default, the weapon list in line 2 adds "Scout", and the developer updates the file-count
comment and records the printed total. No destination is shared with another block. The P90 and XM1014 rows read the same `640hud12` / `640hud13`
sources into their own folders.

## 10. Risks

- **R1: the Primary slot is full after this task.** Position 15 is the last below `MAX_WEAPON_POSITIONS` 16. The next Primary weapon must raise it
  first (`client/ammohistory.h`, `hud_panels_selftest.cpp:753-798`), as P14v did. This is not done here, to keep the task small.
- **R2: the draw sounds depend on the MAC-10 block.** If the MAC-10 pack is missing, that block is skipped and the Scout's draw has no `holster-1` or
  click (console "missing sound" only; the game runs). Alternative, if the human prefers: the Scout block also rows those two files from its own pack.
  The bytes are identical, but that breaks the "no shared destination" rule.
- R3: the Scout's 1.25 s cycle is shorter than its 1.333 s `shoot` animation. The bolt closes at 0.92 s, so the next shot never looks wrong. The
  reload and fire-mode waits follow the animation (named-set rule), so R after a shot waits 1.333 s.
- R4: Q-S4 default (flat CS cone) versus the AWP's settle. With the default, a Scout's second shot is as accurate as its first (only the 1 %
  sustained drop applies). An AWP's second shot is at the worst tier until its settle completes. This is balance, and the human's call.
- **R5: the AWP has no explicit sustained row**, although CLAUDE.md says every sniper sets all three values. That is an existing gap, not fixed here.
  If the human wants it fixed, it is a one-line follow-up (an AWP `SetSustainedAccuracy` + row with the same default values) in a separate task.
- R6: the pack has no licence ("Ritual Ent., Ja_To_On_098/Ja_Exe/Gaben_WT"): personal dev install only, never committed (as the MAC-10 pack).

## 11. Done when

- The section 8.1 self-tests pass, and the 8.2 changes are in once the human confirms them.
- Clean x64 builds of both kinds (`scripts\build-game.bat x64` and `scripts\build-game.bat x64 test`).
- The section 8.3 checks are logged in SP and MP, and the human approves the back and floor screenshots.
- Real-build smoke runs pass with no `Host_Error`.
- The fork PR is merged and tagged `tf-base-172`.
- The hl PR is merged: gitlink, FGD, sprites txt, event script, data file `weapon_scout.json`, import block, run.bat warning, README, plan, evidence.
- Nothing from `skins\build_scout`, the sound pack or the CS install is committed.
