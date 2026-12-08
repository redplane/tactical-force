# P15ao — M4A1 assault rifle (weapon_m4a1, CS armoury item 6) on the human's models and the named 11-animation set: architecture design

- **Task:** P15ao (`plans/2026-12-07_2026-12-11/p15ao-m4a1-named-anims/`). Feature ID: none yet (the product-owner adds the P15ao entry to
  `features.md`; see "Gate" below).
- **Depends on:** P15q (SG 552: the last new Primary rifle, the template; 6-bit weapon id, `call :skin <code> <name>`), P15an / P15am / P15u
  (named 11-animation set on the human's models), P15p (`tf_weapon_anim`, `TestMigratedModelsComplete`), P15r (`target_view` camera tilt), P15x
  (rate-of-fire range, unused here), P15v (chamber default), P14c / 2026-12-05 (real-unit speed, `tf_speed`), P13l / P13p (data file `backWeapon` and
  `ground` rows, p_ model as world model), P12u (sustained-fire accuracy), P12i (firing modes), P12e (armoury), P11f (chambered round),
  P14z (SP / MP parity of drop and next weapon). Fork branch `tf/p15ao-m4a1` from **`tf-base-170`** (the latest tag on 2026-12-08), tag
  `tf-base-171`. hl branch `features/p15ao-m4a1`.
- **Status:** **CONFIRMED by the human 2026-12-08**: the existing-test changes of section 8.2, the defaults Q-M2 to Q-M7 and Q-M9, and the resolutions of Q-M1 (`m4a1`) and Q-M8 (sound pack). The missing `description.txt` / `features.md` entry is waived (as for P15ak / P15an).
- **Author:** architect agent, 2026-12-08. No production code. References: **[RGD]** ReGameDLL_CS `6433fac24380dde2b363daa3a0f168d11ff477be`
  (`wpn_shared/wpn_m4a1.cpp`, `weapons.h:79-110, 1379-1438`, `weapontype.h:55, 124, 147, 177, 207, 238`), fetched 2026-12-08; fork `tf-base-170`
  (`sg552.{h,cpp}`, `mac10.h`, `ak47.h`, `tf_weapon_registry.cpp`, `tf_armoury.cpp`, `tf_accuracy.cpp`, `tf_occlusion.cpp`, `tf_bot_loadout.cpp`,
  `tf_dev_meter.h`, the self-test files of section 8); the human's model folder `D:\big-projects\tactical-force\skins\build_m4a1` read as data only
  (QC, logs, `v_sequences.json`, SMD frame counts; no script in it was run).

## Gate

The human asked for this weapon directly (2026-12-08, relayed by the main session). The sprint has **no `p15ao-*/description.txt` and no P15ao
entry in `features.md`**; both are product-owner-owned, so the architect did not write them. Before the developer starts, either the product-owner
adds them (the requirement below is the source), or the human waives them as for P15ak / P15an / P15al ("done directly").

Requirement (the human's words, relayed):
- "I have the M4A1 model in `D:\big-projects\tactical-force\skins\build_m4a1`. Create that weapon in the game."
- "For the armoury entity, it maps to `weapon_m4a1` in original Counter-Strike." (CS armoury item 6.)
- "The weapon class will be `weapon_m4a1`."
- "The model has the same animations as the other rifles, unlike what original Counter-Strike does" (the named 11-animation set, no CS
  silenced / unsilenced sequence pairs, no silencer).

## 0. Questions (each has an architect default the developer uses unless the human says otherwise)

| # | Question | Architect default (and why) |
|---|---|---|
| Q-M1 | **Asset code** | **RESOLVED by the human 2026-12-08: `m4a1`** ("it is the real name"; not the architect default `m4-a1`). Folder and file stem: `models/weapons/m4a1/{v,p}_m4a1.mdl`, `sound/weapons/m4a1/m4a1.wav`, `sprites/weapons/m4a1/...`. The skins folder name equals the code, so the import line is `call :skin m4a1` (no second argument). The fire event stays `"m4a1"` and the class `weapon_m4a1`. |
| Q-M2 | **Gameplay values** (the human named none) | The **CS 1.6 M4A1 unsilenced** values ([RGD], section 2.2): clip 30, damage **32**, range modifier **0.97**, distance 8192, cycle **0.0875 s** (686 RPM), the CS unsilenced spread formula and kick, dry delay 0.2 s, ItemInfo weight 25. No silencer: the silenced damage 33 / 0.95 / 0.025 standing term and the attach / detach secondary are not used. |
| Q-M3 | **Trigger modes** (CS: Full-Auto only) | **Semi and Full-Auto, born in Full-Auto** (`T` toggles), as the AK-47 / MAC-10 ([human] P15j) and the real M4A1's selector (safe / semi / auto). Not the SG 552's 3-round Burst (that is the M4 / M16A2, not the M4A1). |
| Q-M4 | **Ammo, reserve** | The existing **`556nato`** row (id 20, "5.56 NATO", max carry 180, `ammo_556nato`, shared with the FAMAS G2, AUG A1, AR-10, SG 552); **`M4A1_DEFAULT_CARRY 90`** (3 magazines, as the SG 552 / AK-47). No new ammo type, no new ammo id. |
| Q-M5 | **Loaded weight for `tf_speed`** | **3.4 kg** (Colt M4A1 2.88 kg empty + a loaded 30-round aluminium STANAG magazine about 0.5 kg; the P14c method). Penalty 3.4 x `tf_speed::kPenaltyPerKg` (3.746) = 12.7 u/s: top speed in hand **134.8 u/s (3.42 m/s)**, between the MAC-10 (3.5 kg) and the P90 (3.0 kg). Derived only from `tf_speed` (no CS 230 / 250 number). |
| Q-M6 | **Sustained-fire accuracy** | **The defaults** (drop 1 % per shot, min 70 %, stable 1.5 s, 1.2 s crouched): no override was named, and the M4A1 is not a sniper or marksman weapon. So no `SetSustainedAccuracy` call and no `tf_accuracy::SustainedFor` row (the SG 552 / MAC-10 pattern). |
| Q-M7 | **Rate-of-fire range** | **None** (0 / 0): no range was named, the weapon keeps its 0.0875 s cycle. No `tf_rate_of_fire::RangeFor` row. |
| Q-M8 | **Sounds** | **RESOLVED by the human 2026-12-08.** The human supplied the pack the v_ model came from, `C:\Users\Techbank Software\Downloads\_3895-\sound` (read as data only: copied and hashed, nothing run). It holds `weapons/m4a1/m4a1_{boltpull,boltrelease,clipin,clipout,deploy,gungrab,gunmove,magdrop,magin,silencer_*}.wav`, `weapons/m4a1-1.wav`, `weapons/m4a1_unsil-1.wav`, `weapons/m4a1_unsil-2.wav`; it has **no Magtap and no Boltforward file**. Resolution: `m4a1_magin.wav` is installed as the model's baked `m4a1_Magtap.wav`, `m4a1_boltrelease.wav` as its baked `m4a1_Boltforward.wav`; deploy, boltpull, clipin and clipout come from the pack too (installed at the baked paths under the model's names); the main fire sound is the pack's `m4a1_unsil-1.wav` -> `sound/weapons/m4a1/m4a1.wav`; the dry click stays CS `dryfire_rifle.wav` -> `dryfire_m4a1.wav`. All through hash-pinned import rows (section 9, new env `TF_M4A1_SOUND_DIR`); nothing committed. |
| Q-M9 | `TestBackPenetration`'s `kPrimaryCodes` (`client/tf_player_anim_selftest.cpp:579`) has no `"sg-552"`: the SG 552 back placement (P15q) is not penetration-checked. | Add the M4A1 code (required). Adding `"sg-552"` in the same line is a one-word fix the human may approve (8.2 row 11); if the SG 552 then fails, the developer stops and reports (no SG 552 re-tune in this task). **RESOLVED 2026-12-08: approved, `"sg-552"` is added too.** |

Not asked because they do not exist in TF: price (no buy menu), NPC use (no `tf_npc_weapon` row, as the AK-47 / SG 552), silencer (removed from the model).

## 1. Goal

Add the M4A1 as a Semi / Full-Auto 5.56 NATO assault rifle in the Primary slot, class `weapon_m4a1` on CS armoury item 6, on the human's
right-handed v_ and p_ models with the named 11-animation set, a chambered round (30 + 1), the default sustained-fire accuracy, the CS M4A1
unsilenced handling, its p_ model on the back and on the floor, the same on the predicting client and the server, in single-player and multiplayer.

## 2. Findings

### 2.1 The human's model folder `skins\build_m4a1` (read only, never committed)

| File | SHA-256 (2026-12-08) | Notes |
|---|---|---|
| `v_m4a1.mdl` | `ad2170afddbd65f2cea018699fe121f17d9bdacf1a3e1837783deaba4a18aed2` | Right-handed (rig mirrored from the left-handed raw model), unsilenced; 49 bones; 11 sequences, exactly the named set (table below). Attachments: 0 muzzle and 1 shell eject on `Base`, 2 `silencer_mount`, 3-5 `target_view` (so the P15r draw / reload / holster camera tilt applies with no code), 6 `scope_mount`, 7 `laser_mount`. Bodygroup 0 "silencer" is blank (body 0 draws no silencer). 1.7 MB. |
| `p_m4a1.mdl` | `e371f57cce9b01e8694d6b3a2f8b50943361d8840bba66e3517c23700bbd3778` | **On the CS player `Bip01` skeleton** (17 bones, gun under `Bip01 R Hand`, "held like the CS p_sg552"): the engine can merge it onto the player's hand, so unlike the SG 552 (P15q known gap) the M4A1 is visible in hand in third person. Sequences `idle` and `idle_empty` (identical: the bolt is never shown locked back). Att 0 `flash` (muzzle), att 1 shell. |

Sequences of the v_ model (frame counts from the SMDs; the length the game reads is `( frames - 1 ) / fps`, `tf_shoot_anim::FrameLength`):

| Sequence | Frames @ fps | Length | Baked sound events (5004) |
|---|---|---|---|
| idle / idle_empty | 22 @ 30 | 0.700 s | - |
| draw / draw_empty | 18 @ 30 | 0.567 s | `m4a1_Deploy` f0 |
| draw_initial | 40 @ 30 | 1.300 s | `m4a1_Deploy` f0, `m4a1_Boltpull` f8 |
| shoot / shoot_empty | 22 @ 35 | 0.600 s | - |
| reload | 76 @ 30 | 2.500 s | `m4a1_Clipout` f15, `m4a1_Magtap` f32, `m4a1_Clipin` f36 |
| reload_empty | 92 @ 30 | 3.033 s | the three above + `m4a1_Boltpull` f59, `m4a1_Boltforward` f65 |
| holster / holster_empty | 14 @ 30 | 0.433 s | - |

The developer confirms these lengths against the installed model (`TestMigratedModelsComplete` and the play logs); the named set reads them from
the model, the constants of section 6 are fallbacks only.

### 2.2 CS 1.6 M4A1 values ([RGD] `6433fac2`)

Clip 30, default give 30 (`weapontype.h:207`, `:177`), weight 25 (`:238`), max speed 230 (`weapons.h:1379`; TF uses the weight rule), damage 32
unsilenced / 33 silenced (`:1380-1381`), range modifier 0.97 / 0.95 (`:1382-1383`), reload 3.05 s (`:1384`), accuracy divisor 220 (`:1386`).
Fire (`wpn_m4a1.cpp:98-130`, unsilenced): in the air `0.035 + 0.4 x acc`, moving (> 140 u/s) `0.035 + 0.07 x acc`, else **`0.02 x acc`**
(silenced 0.025, not used); cycle 0.0875 s in every case. `acc = shots^3 / 220 + 0.3`, max 1.0 (`:140-143`); 0.2 at spawn, deploy and after a
reload (`:13`, `:68`, `:241`). Distance 8192, penetration 2 (`:184`, not modelled in TF). Dry click delay 0.2 s (`:150`). Idle 1.5 s after a shot
(`:210`), 20 s idle cycle (`:257`). Kick (`:212-227`, **moving is tested first**, then air, ducking, standing): moving `KickBack( 1.0, 0.45, 0.28,
0.045, 3.75, 3.0, 7 )`, air `( 1.2, 0.5, 0.23, 0.15, 5.5, 3.5, 6 )`, ducking `( 0.6, 0.3, 0.2, 0.0125, 3.25, 2.0, 7 )`, standing `( 0.65, 0.35, 0.25,
0.015, 3.5, 2.25, 7 )`. Third person: `DefaultDeploy( ..., "rifle" )` (`:74-76`; TF holds every Rifle-class weapon with `"ak47"`, D9). Armoury item
**6** (`weapons.h:87` `ARMOURY_M4A1`, 0-based after MP5NAVY, TMP, P90, MAC10, AK47, SG552). Ammo `556Nato` (`:51`).

Resulting TF damage (`DamageAtDistance`, CsPower falloff, truncated): **32 / 31 / 31 / 30 / 28 / 26 / 24** at 0 / 250 / 500 / 1000 / 2000 / 3000 /
4096 u. Standing spread: 0.004 at rest (acc 0.2), 0.0061 on the first shot (acc 0.3045), **0.02** from the 6th counted shot on (acc 1.0), before the
sustained-fire term.

### 2.3 TF fit (fork `tf-base-170`)

- **Weapon id 36**: the 5-bit range is full (16-30, 31 avoided); in the 6-bit range 32 C4, 33 SG 552, 34 M61, 35 Flashbang are used, 60-63 are the
  dev weapons, so **36 is the lowest free id** (`m_iId` is 6 bits in `game_dir/delta.lst:24,282`; `MAX_WEAPONS` 64; `tf_back_weapon::kMaxId` and
  `tf_ground_weapon::kMaxId` 63). No `delta.lst` change.
- HUD slot 1 (Primary), **position 14**: 0 dev primary, 1 AWP, 2 M3, 3 FAMAS, 4 AUG, 5 AR-10, 6 MP7, 7 P90, 8 Dragunov, 9 XM1014, 10 AK-47, 11 MAC-10,
  12 SG 552, **13 is the test-build METER** (`tf_dev_meter.h:29`, Primary slot), so 14 is the lowest position free in both builds
  (`MAX_WEAPON_POSITIONS` 16, `client/ammohistory.h:24`: no change).
- `iItemSlot()` 1. Ammo `556nato` (id 20). New bullet type `BULLET_PLAYER_556_M4A1` appended to `Bullet` (`game_shared/item_info.h`, after
  `BULLET_PLAYER_556_SG552`).
- Class `WeaponClass::Rifle`: hold `"ak47"` (`tf_player_anim` kRifleSet, no change), P13t flash size by class, `tf_occlusion::MuzzleFlashType` per id:
  36 joins the `return 30` row (assault-rifle flash).
- Bots (MP only): every primary must be in one bot class (`tf_bot_loadout.cpp` kTable; `TestBotLoadout` counts the primaries): **Rifleman**.
- Armoury: `fy_dust_c11.bsp` in the human's dist holds **12 armoury items with item 6**; today they are removed at map load, after this task they
  spawn M4A1s (intended: the FGD now marks item 6 `[TF]`). `de_dust2_cz` has none. Evidence uses `fy_dust_c11` and `tf_dev_armoury 6`.
- A CS map's `game_player_equip` key `weapon_m4a1` (CS FGD line 1549) now gives the TF M4A1 (`GiveNamedItem`); before it gave nothing. No change to
  that FGD block (it is the CS key list).
- `server/CMakeLists.txt` globs `weapons/*.cpp`, `entities/*.cpp` and `game_shared/weapons/*.cpp`: no CMake change (P15q added none).

## 3. Design decisions

| # | Decision |
|---|---|
| D1 | `CM4A1WeaponContext : CBaseWeaponContext`, a copy of `CSG552WeaponContext` (`game_shared/weapons/sg552.{h,cpp}`) **without the burst** (no `FireBurstRound` override, no `StartBurst`, no `BurstRoundSpread`): `PrimaryAttack` -> dry click or one round; the round uses `SendNamedShootAnim( m_iClip == 0 )`, `ConsumeShotSpread( tf_accuracy::ModeForTrigger(...) )`, `NoteShotResult`, `PlaybackFireEvent`, then the cycle and the CS kick through `tf_recoil::CsKickBack` with `m_accuracy.shots`. Normal volume, bright flash, tracer, `EF_MUZZLEFLASH`. The `TFSHOT` log lines stay (both builds). |
| D2 | **Named 11-animation set**: no sequence-index enum. `Deploy` = `DefaultDeploy( TF_WEAPON_MODEL( M4A1_CODE, "v" ), M4A1_P_MODEL, tf_weapon_anim::kFromSet, M4A1_HOLD_EXT )`; `Reload` = `DefaultReload( M4A1_MAX_CLIP, tf_weapon_anim::kFromSet, M4A1_RELOAD_TIME )`; `WeaponIdle` = `ResetEmptySound(); NamedWeaponIdle();`; `FallbackAnimLength` per role (section 6); registry `M4A1_NAMED_ANIMS true`, `M4A1_LAST_SHOT_ANIM -1` (shoot_empty owns the last shot). The holster before a switch comes from the base (named set). The P15r tilt comes from the model's `target_view` (no code). |
| D3 | Modes (Q-M3): `M4A1_TRIGGER_MODES = ModeDef{ kSemi \| kFullAuto, kFullAuto, BurstDef{} }` + `static_assert( IsValidDef )`. `ArmouryMode` gives Full-Auto. |
| D4 | Accuracy: `ProfileKind::Rifle` profile `kM4A1` = the CS unsilenced formula: scale `{ 0.4, 0.07, 0.02, 0.02 }` (air, moving, ducking = standing: CS has no ducking term), offsets `{ 0.035, 0.035, 0, 0 }`, the same tier for both FireModes (Full-Auto equals Semi, as the SG 552 / AK-47), `accRest 0.2`, `accBase 0.3`, `accDivisor 220`, `accMax 1.0`, exponent 3, decay 0.4 / 0.0225 / cap 15 (the P10a decay of every Rifle profile). It is `kSG552` with air 0.45 -> 0.4 and moving 0.075 -> 0.07. Registry row `{ WEAPON_M4A1, &kM4A1 }`. |
| D5 | Sustained fire (Q-M6): defaults, no `SetSustainedAccuracy`, no `kSustainedRegistry` row; the constructor carries the comment the SG 552 has. One drop per round (Semi or Full-Auto); 30 rounds take 100 % -> 70 % in one magazine (2.6 s of full-auto), recovery 1.5 s standing still (1.2 s crouched), paused while moving. |
| D6 | Kick: `m4a1::KickFor( onGround, ducking, speed2D )` with the CS order (speed2D > 0 first, then not on the ground, then ducking, else standing) and the four `tf_recoil::CsKickParams` of 2.2; kick direction networked in `iuser3` (`WriteNetExtra` / `ReadNetExtra`). |
| D7 | Damage: `tf_ballistics` row `{ BULLET_PLAYER_556_M4A1, M4A1_DAMAGE 32, M4A1_RANGE_MODIFIER 0.97f, M4A1_DISTANCE 8192.0f, "M4A1 5.56 NATO" }`. |
| D8 | Chamber (P11f, CLAUDE.md): `M4A1_CHAMBER true`, passed to the `CBaseWeaponContext` constructor: a reload with at least 1 round loaded fills to 31, from empty to 30. Drop and pick-up keep `m_iClip` (existing weaponbox path). |
| D9 | Third person: `M4A1_HOLD_EXT "ak47"` (every TF Rifle-class weapon; the p_ model was built "held like the CS p_sg552"). No `tf_player_anim` change. |
| D10 | Weight (Q-M5): `M4A1_WEIGHT 25` (ItemInfo, CS), `M4A1_WEIGHT_KG 3.4f` -> `WeightKg()`; the speed penalty comes from `tf_speed::kPenaltyPerKg` (real units). |
| D11 | Shell: `M4A1_EJECTS_SHELLS true`, `TF_AMMO_SHELL( "556nato" )` (installed by the FAMAS block), offsets `M4A1_SHELL_UP -8`, `_FORWARD 10`, `_RIGHT 6` (the SG 552 values), tuned by eye on the right-handed model if the shell leaves visibly off the port (screenshot in the evidence). |
| D12 | World and back model: the p_ model only (`M4A1_P_MODEL`, used by Precache, Spawn, Deploy, `PlayerWeaponModel()`, the registry row, the armoury and the ground row). No `w_` model, no `PRECACHE_MODEL` of a `w_`. |
| D13 | Data file `content/tactical-force/data/weapons/weapon_m4a1.json` (`version` 1, `class` `weapon_m4a1`): **`backWeapon` slot 0 row** started with `tf_dev_backweapon_start <code>` (or `tf_dev_backweapon_fit <code> save`; P15an: `_fit` turns the same face outward, so check the magazine is not against the spine and turn the row 180 degrees about the barrel if it is), hand-tuned with `tf_dev_backweapon_id` / `_ofs` / `_ang` and `tf_dev_backweapon_print save`, judged from screenshots right side and behind-right, standing (and side by side with the SG 552 / AK-47 rows as the reference); **`ground` row** from `tf_dev_groundweapon_start <code> save`, hand-tuned with `tf_dev_groundweapon_id` / `_ofs` / `_ang` and `tf_dev_groundweapon_print save`, judged from a standing view and a close side view. The human approves both by screenshot. Listed in the plan and the PR. |
| D14 | Bots: `tf_bot_loadout` kTable row `{ WEAPON_M4A1, BotClass::Rifleman }` (bots are MP only, the documented exception to SP / MP parity). No NPC row. |
| D15 | Sounds (Q-M8): the server entity precaches the fire sound, the dry click and the six baked paths (`weapons/m4a1/m4a1_Deploy.wav`, `_Boltpull`, `_Clipout`, `_Magtap`, `_Clipin`, `_Boltforward`; as the SG 552 precaches its baked sounds). Fire event `events/m4a1.sc`: per round the CS fire sound at VOL_NORM, ATTN_NORM, pitch 94 + rand(0..15) (as every TF rifle), the tracer from attachment 0, the shell. |
| D16 | SP / MP parity: every rule lives in the shared context (`game_shared`) and the shared registry / armoury / carry tables; nothing in `CHalfLifeRules` or `CHalfLifeMultiplay`. Drop and next-weapon use the P14z shared path. |

## 4. Database / API / environment

- Database: none. API: none.
- Environment variables: **none new.** The import reads the existing `CS_ROOT` (`%CS%`) and `TF_SKINS_DIR` (default
  `D:\big-projects\tactical-force\skins`); neither is secret.

## 5. Files to create / change

Fork (`tf/p15ao-m4a1` from `tf-base-170`):
- **New** `game_shared/weapons/m4a1.{h,cpp}` (constants, `m4a1::KickFor`, `CM4A1WeaponContext`; template `sg552.{h,cpp}` minus the burst).
- **New** `server/weapons/weapon_m4a1.{h,cpp}` (`CM4A1 : CBasePlayerWeapon`, `LINK_ENTITY_TO_CLASS( weapon_m4a1, CM4A1 )`; Spawn sets `M4A1_P_MODEL`
  and `FallInit`; Precache: v_, p_, `TF_AMMO_SHELL( M4A1_AMMO )`, fire sound, dry click, the six baked sounds; template `weapon_sg552.*`).
- **New** `client/events/m4a1_fire_event.{h,cpp}` (`CM4A1FireEvent`, template `sg552_fire_event.*`).
- Change `game_shared/item_info.h` (append `BULLET_PLAYER_556_M4A1, // M4A1 (P15ao): CS M4A1 damage 32, range modifier 0.97`).
- Change `game_shared/weapons/tf_weapon_registry.cpp` (include + row after the SG 552:
  `{ M4A1_CODE, "weapon_m4a1", WEAPON_M4A1, "M4A1", M4A1_TRIGGER_MODES, WeaponClass::Rifle, M4A1_P_MODEL, M4A1_WEIGHT_KG, M4A1_LAST_SHOT_ANIM, M4A1_HOLD_EXT, M4A1_NAMED_ANIMS },	// P15ao`).
- Change `game_shared/weapons/tf_armoury.cpp` (include + append `{ 6, "weapon_m4a1", "M4A1" },	// P15ao: [RGD] weapons.h:87 ARMOURY_M4A1 = 6 (a retail CS 1.6 item); appended so At( 0..16 ) keep their indices`).
- Change `game_shared/weapons/tf_accuracy.cpp` (include, `kM4A1`, registry row; no sustained row) and the doc comment of `tf_accuracy.h:42-43`
  ("Hypothetical M4A1 (Shots archetype)": reword to say the real M4A1 (P15ao) is a Rifle profile and the comment row is only a Shots-archetype
  illustration, or drop it; the developer picks the smaller edit) and `README.md:253` accordingly.
- Change `game_shared/weapons/tf_ballistics.cpp` (include + row), `tf_carry.cpp` (include + `{ WEAPON_M4A1, M4A1_DEFAULT_CARRY }`),
  `tf_occlusion.cpp` (`case 36:` in the `return 30` row, comment "M4A1 (P15ao)"), `game_shared/bot/tf_bot_loadout.cpp` (include + Rifleman row).
- Change `client/weapon_predicting_context.cpp` (include + `case WEAPON_M4A1:`), `client/events/game_event_manager.{h,cpp}` (include + hook
  `TF_WEAPON_EVENT( "m4a1" )` -> `CM4A1FireEvent`), `server/weapons.cpp` `W_Precache` (`UTIL_PrecacheOtherWeapon( "weapon_m4a1" )`),
  `server/entities/armoury_entity.cpp` (header comment `6 -> weapon_m4a1`).
- The self-test files of section 8. `TACTICAL_FORCE.md`: an "M4A1 (P15ao, tf-base-171)" section (class, code, id 36, position 14, values with their
  [RGD] lines, modes, chamber, defaults for sustained fire and rate of fire, the import rows, the two missing baked sounds of Q-M8, the
  `fy_dust_c11` armoury effect); the 5.56 NATO ammo row lists the M4A1.

hl (`features/p15ao-m4a1`):
- `content/tactical-force/tactical-force-cs.fgd` (**CRLF kept**): line 1025 `6: "weapon_m4a1"` -> `6: "weapon_m4a1 (CS M4A1) [TF]"`; header comment
  line 4 lists `6 M4A1` in item order ("... 4 AK-47, 5 SG 552, 6 M4A1, 7 AUG A1, ...").
- **New** `content/tactical-force/sprites/weapon_m4a1.txt` (10 lines, the SG 552 file's layout: weapon `weapons/<code>/select_<code>` 0 45 170 45,
  weapon_s `weapons/<code>/select-active_<code>` 0 45 170 45, ammo `ammo/556nato/hud_556nato` 0 96 24 24, crosshair / autoaim as every file, at 320
  and 640; the crops are the CS `weapon_m4a1.txt` 640 rows).
- **New** `content/tactical-force/events/m4a1.sc` (the one-line comment file of the other events).
- **New** `content/tactical-force/data/weapons/weapon_m4a1.json` (D13). **Listed in the plan and the PR.**
- `scripts/import-dev-assets.bat` (section 9), `scripts/run.bat` (one warning line when `models\weapons\<code>\v_<code>.mdl` is missing, as the
  MAC-10 line 35), `README.md` (an M4A1 weapon entry like the SG 552 / MAC-10 ones), gitlink `game/primext` -> `tf-base-171`, this task's
  `implementation-plan.md` (developer) and `evidence/`.
- No change to `CLAUDE.md` or the agent wiring blocks (the M4A1 uses the defaults everywhere the rules allow a named override).

## 6. Contract (signatures and constants only)

```cpp
// game_shared/weapons/m4a1.h  (includes as sg552.h)
#define WEAPON_M4A1			36	// the 6-bit m_iId range (C4 32, SG 552 33, M61 34, Flashbang 35); 60-63 are the test-build dev weapons
#define M4A1_CODE			"m4a1"	// Q-M1: the asset code, models/weapons/m4a1/{v,p}_m4a1.mdl (skins folder build_m4a1)
#define M4A1_P_MODEL			TF_WEAPON_MODEL( M4A1_CODE, "p" )	// the one source of the p_ model (Precache, Spawn, Deploy, PlayerWeaponModel, registry, armoury, ground)
#define M4A1_HOLD_EXT			"ak47"	// D9: the hold of every TF Rifle-class weapon
#define M4A1_CLASSNAME			weapon_m4a1
#define M4A1_MAX_CLIP			30	// [RGD] weapontype.h:207
#define M4A1_DEFAULT_GIVE		30	// [RGD] weapontype.h:177
#define M4A1_DEFAULT_CARRY		90	// Q-M4: 3 magazines of 30 (5.56 NATO carry limit 180)
#define M4A1_AMMO			"556nato"	// Q-M4: the existing tf_ammo row (FAMAS G2, AUG A1, AR-10, SG 552)
#define M4A1_WEIGHT			25	// [RGD] weapontype.h:238
#define M4A1_WEIGHT_KG			3.4f	// Q-M5: Colt M4A1 2.88 kg + a loaded 30-round magazine about 0.5 kg (speed penalty = weight x tf_speed::kPenaltyPerKg)
#define M4A1_CYCLE_TIME			0.0875f	// [RGD] wpn_m4a1.cpp:119-127 (686 RPM); Q-M7: no rate-of-fire range
#define M4A1_RELOAD_TIME		3.05f	// [RGD] weapons.h:1384 (the fallback; the named set reads reload 2.5 s / reload_empty 3.03 s from the model)
#define M4A1_DEPLOY_DELAY		0.75f	// CS DefaultDeploy (the fallback; the named set reads the draw length from the model)
#define M4A1_DRY_DELAY			0.2f	// [RGD] wpn_m4a1.cpp:150
#define M4A1_DAMAGE			32	// [RGD] weapons.h:1380 (unsilenced; the model has no silencer)
#define M4A1_RANGE_MODIFIER		0.97f	// [RGD] weapons.h:1382
#define M4A1_DISTANCE			8192.0f	// [RGD] wpn_m4a1.cpp:184 (penetration 2 is not modelled)
#define M4A1_CHAMBER			true	// CLAUDE.md (2026-12-04): 30 + 1 after a reload with a round loaded, 30 from empty (P11f)
#define M4A1_EJECTS_SHELLS		true
#define M4A1_TRACER			true
#define M4A1_TRIGGER_MODES		tf_trigger::ModeDef{ tf_trigger::kSemi | tf_trigger::kFullAuto, tf_trigger::kFullAuto, tf_trigger::BurstDef{} }	// Q-M3
static_assert( tf_trigger::IsValidDef( M4A1_TRIGGER_MODES ), "P15ao: the M4A1 mode table is valid" );
// sustained-fire accuracy: the defaults (CLAUDE.md: drop 1 %, min 70 %, stable 1.5 s); no override was named, so no SustainedFor row
// rate of fire: no range named (0 / 0), the weapon keeps M4A1_CYCLE_TIME
#define M4A1_SHOOT_ANIM_TIME		tf_shoot_anim::FrameLength( 22, 35.0f )	// shoot 0.6 s on the human's model, used only when the model cannot be read
#define M4A1_SHOOT_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 22, 35.0f )	// shoot_empty
// the named 11-animation set (tf_weapon_anim.h), found by name: idle .. holster_empty. The model plays weapons/m4a1/m4a1_Deploy, _Boltpull, _Clipout,
// _Magtap, _Clipin and _Boltforward from baked paths (kept under those names; Q-M8)
#define M4A1_NAMED_ANIMS		true
#define M4A1_LAST_SHOT_ANIM		-1	// P14i: the named set owns the last shot (shoot_empty)
#define M4A1_SHELL_UP			-8.0f	// P11h, D11
#define M4A1_SHELL_FORWARD		10.0f
#define M4A1_SHELL_RIGHT		6.0f

namespace m4a1
{
// [RGD] wpn_m4a1.cpp:212-227 KickBack( up_base, lat_base, up_mod, lat_mod, up_max, lat_max, dir_change )
constexpr tf_recoil::CsKickParams kKickMove  = { 1.0f, 0.45f, 0.28f, 0.045f, 3.75f, 3.0f, 7 };
constexpr tf_recoil::CsKickParams kKickAir   = { 1.2f, 0.5f, 0.23f, 0.15f, 5.5f, 3.5f, 6 };
constexpr tf_recoil::CsKickParams kKickDuck  = { 0.6f, 0.3f, 0.2f, 0.0125f, 3.25f, 2.0f, 7 };
constexpr tf_recoil::CsKickParams kKickStand = { 0.65f, 0.35f, 0.25f, 0.015f, 3.5f, 2.25f, 7 };
const tf_recoil::CsKickParams &KickFor( bool onGround, bool ducking, float speed2D );	// speed2D > 0 first (CS order), then air, ducking, standing
}

class CM4A1WeaponContext : public CBaseWeaponContext
{
public:
	CM4A1WeaponContext() = delete;
	CM4A1WeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// base( layer, M4A1_CHAMBER, M4A1_EJECTS_SHELLS, M4A1_TRIGGER_MODES ); m_iDefaultAmmo 30; m_iId 36; precaches events/m4a1.sc
	~CM4A1WeaponContext() = default;
	int iItemSlot() override { return 1; }
	int GetItemInfo( ItemInfo *p ) const override;	// iSlot 0, iPosition 14, ammo 556nato (iMaxAmmo1 = its maxCarry), clip 30, ITEM_FLAG_SELECTONEMPTY, weight 25, iId 36
	bool Deploy() override;			// DefaultDeploy( v_, M4A1_P_MODEL, tf_weapon_anim::kFromSet, M4A1_HOLD_EXT )
	const char *PlayerWeaponModel() const override { return M4A1_P_MODEL; }
	void PrimaryAttack() override;		// dry click (one per press, M4A1_DRY_DELAY) or one round (D1)
	void SecondaryAttack() override {}	// no silencer, no scope
	void Reload() override;			// DefaultReload( M4A1_MAX_CLIP, tf_weapon_anim::kFromSet, M4A1_RELOAD_TIME )
	void WeaponIdle() override;		// ResetEmptySound(); NamedWeaponIdle();
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;	// draws M4A1_DEPLOY_DELAY, shoot / shoot_empty the constants above, reloads M4A1_RELOAD_TIME, else 0
	const char *EmptySound() const override;	// TF_WEAPON_SOUND( M4A1_CODE, "dryfire" )
	float WeightKg() const override { return M4A1_WEIGHT_KG; }
	void WriteNetExtra( WeaponNetExtra &out ) const override { out.iuser3 = m_iKickDirection; }
	void ReadNetExtra( const WeaponNetExtra &in ) override { m_iKickDirection = in.iuser3; }
public:
	int m_iKickDirection;	// CS m_iDirection (0/1), networked in weapon_data_t.iuser3
	uint16_t m_usFireM4A1;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CM4A1WeaponContext> { static constexpr int32_t value = WEAPON_M4A1; };

// game_shared/weapons/tf_accuracy.cpp
constexpr Profile kM4A1 = { ProfileKind::Rifle, { 0.4f, 0.07f, 0.02f, 0.02f }, { 0.4f, 0.07f, 0.02f, 0.02f }, 0,0,0,0, 0,0,0, 0.4f, 0.0225f, 15,
	"M4A1", {}, {}, { { 0.035f, 0.035f, 0.0f, 0.0f }, { 0.035f, 0.035f, 0.0f, 0.0f }, 0.2f, 0.3f, 220.0f, 1.0f, 3 } };

// server/weapons/weapon_m4a1.h
class CM4A1 : public CBasePlayerWeapon { DECLARE_CLASS( CM4A1, CBasePlayerWeapon ); public: CM4A1(); void Spawn( void ); void Precache( void ); };
// client/events/m4a1_fire_event.h
class CM4A1FireEvent : public CBaseGameEvent { public: CM4A1FireEvent( event_args_t *args ); void Execute(); private: Vector GetShootDirection( const matrix3x3 &camera ) const; };
```

## 7. Rules checklist (CLAUDE.md, a new Primary-slot weapon)

| Rule | How this design meets it |
|---|---|
| Named 11-animation set | D2; registry `M4A1_NAMED_ANIMS true`; `TestMigratedModelsComplete` covers it by the registry loop (no list change); the model has exactly the 11 sequences (2.1). |
| v_ right-handed, drawn as is; `target_view` | The human's model is right-handed; att 3-5 `target_view`: the P15r tilt during draw / reload / holster, no code. |
| p_ idle / idle_empty; `call :skin` | 2.1; `call :skin m4a1` (section 9). |
| Round in the chamber | D8 (`M4A1_CHAMBER true`; not an exception). |
| Sustained-fire accuracy | D5 (defaults, no named override; not a sniper / marksman). |
| Rate of fire range | Q-M7 (none). |
| Real-life movement speed | D10 (3.4 kg x `tf_speed::kPenaltyPerKg`, 134.8 u/s in hand). |
| No `w_` model, ground row | D12, D13. |
| Back-weapon data file | D13 (`weapon_m4a1.json` `backWeapon` slot 0). |
| FGD | Section 5 (item 6 label + header comment, CRLF). |
| Weapon assets / never committed | Section 9: models only through `call :skin`, CS sounds and sprites through hash-pinned rows; nothing from `skins\build_m4a1` or the CS install enters git. |
| SP / MP parity | D16; section 8.3 runs every check in both. |
| Test build vs real game | New self-tests sit in the existing test-build-only self-test files (`#ifdef TF_DEV_TESTS`); the weapon, its `TFSHOT` lines and the data file are in both builds; real-build smoke run. |

## 8. Tests

### 8.1 New self-tests (test build)

| File | Function | Covers |
|---|---|---|
| `client/tf_weapons_selftest.cpp` | `TestM4A1` | constants (`WEAPON_M4A1 == 36`, clip 30, give 30, carry 90, weight 25 / 3.4 kg, damage 32, range 0.97, distance 8192, cycle 0.0875, reload 3.05, chamber, shells, tracer, ammo `556nato`); asset macros with the code (v_, p_, fire `weapons/<code>/<code>.wav`, `dryfire_<code>.wav`, `select` / `select-active` sprites); registry row (`FindByCode( M4A1_CODE )`, `Resolve( "weapon_m4a1" )`, `FindById( 36 )`, HUD `M4A1`, `Rifle`, modes Semi + Full-Auto default Full-Auto, p_ model, 3.4 kg, `lastShotAnim -1`, `namedAnims`, hold `ak47`); id within `tf_back_weapon::kMaxId` / `tf_ground_weapon::kMaxId` and the pose round trip `BackIdOf( PackPlayerClass( 36, 3 )) == 36`; the existing `556nato` row, `DefaultCarryFor( 36 ) == 90 <= 180`, `tf_ammo::Count()` unchanged (no new ammo); chamber `ReloadTarget( 30, true, 5 ) == 31`, `( 30, true, 0 ) == 30`; ballistics 32 / 31 / 31 / 30 / 28 / 26 / 24 at 0 / 250 / 500 / 1000 / 2000 / 3000 / 4096 u; armoury `Find( 6 )` -> `weapon_m4a1`, `ModelFor` = `M4A1_P_MODEL`, csName `M4A1`, `At( 17 ).item == 6`; `tf_accuracy::GetProfile( 36 ) != NULL`; `tf_occlusion::MuzzleFlashType( 36 ) == MuzzleFlashType( WEAPON_SG552 )`; `tf_npc_weapon::SpecFor( 36 ) == nullptr`; a context: ItemInfo slot 0 / position 14 / clip 30 / id 36 / `556nato` / select-on-empty, `iItemSlot() == 1`, `UsesNamedAnims()`, `PlayerWeaponModel()`, `EmptySound()`, `m_iDefaultAmmo == 30`, `WeightKg()`; speed: `tf_speed::PenaltyFromWeight( M4A1_WEIGHT_KG )` = 3.4 x `kPenaltyPerKg` (12.74, within 0.01), so 134.8 u/s in hand; no rate-of-fire range (`tf_rate_of_fire::RangeFor( 36 )` is `kNone` and the context's min / max RPM are 0). |
| `client/tf_accuracy_selftest.cpp` | `TestM4A1Profile`, `TestM4A1Sustained` | Rifle kind, csName `M4A1`; acc 0.2 at rest, 0.3045 / 0.3364 / 0.4227 / 0.5909 / 0.8682 for 1-5 counted shots, 1.0 from the 6th; spread standing and ducking 0.02 x acc, moving 0.035 + 0.07 x acc, air 0.035 + 0.4 x acc; Full-Auto equals Semi; `SustainedFor( 36 )` equals `kDefaultSustained` and the context's sustained values are the defaults (1, 70, 1.5); 30 shots from 100 reach 70 and stay; recovery 1.5 s still, 1.2 s crouched, none while moving. |
| `client/tf_trigger_selftest.cpp` | `TestM4A1Context` | Semi + Full-Auto, born Full-Auto, `switch_fire_mode` toggles Semi <-> Full-Auto (no Burst); Full-Auto: a held trigger fires every 0.0875 s; Semi: one round per press; one dry click per press at clip 0 with a 0.2 s delay; the round that empties the magazine plays `shoot_empty`, the others `shoot` (by name); `m4a1::KickFor` order (moving beats air beats ducking); kick direction round-trips through `WriteNetExtra` / `ReadNetExtra`; reload with rounds gives 31, from empty 30. |
| `client/tf_weapon_anim_selftest.cpp` | `TestM4A1NamedSet` | the context `UsesNamedAnims()`; `FallbackAnimLength` returns the constants per role (draw 0.75, shoot 0.6, reload 3.05, idle / holster 0); with the installed model (SKIP when not installed): draw 0.567, draw_initial 1.3, shoot 0.6, reload 2.5, reload_empty 3.033, holster 0.433 within 1 ms. |
| `client/hud_panels_selftest.cpp` | `TestWeaponSlotTableM4A1` | with a pistol + the M4A1 (slot 0, position 14) and, in the test build, the METER (position 13): `GetFirstPos( 0 )` finds the right one and the M4A1 and the METER do not share a cell. |
| existing loops (no change) | `TestMigratedModelsComplete`, `TestBackWeapon`, `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestWeaponNames`, `TestLastShotInstalledModels` | pass with the new registry row, data file and installed model (they iterate the registry). |

### 8.2 Existing tests that must change (**approved by the human 2026-12-08**; line numbers at `tf-base-170`)

| # | Test | Change | Why |
|---|---|---|---|
| 1 | `client/tf_trigger_selftest.cpp:218-224` (`TestModeTable`) | `WEAPON_M4A1` joins the `mp7Rows` branch (Semi + Full-Auto rows); `Count() == 22` -> `23`; `mp7Rows == 5` -> `6`; messages updated | new registry row with Semi + Full-Auto |
| 2 | `client/tf_trigger_selftest.cpp:703-707` (ArmouryMode) | `WEAPON_M4A1` joins the Full-Auto `want` list; message names the M4A1 | the armoury gives Full-Auto |
| 3 | `client/tf_trigger_selftest.cpp:2226-2240` (`TestLastShotRegistry`) | row `{ WEAPON_M4A1, -1, "M4A1" }`; `Count() == 22` -> `23` | new registry row |
| 4 | `client/tf_weapons_selftest.cpp:888` | armoury `Count() == 17` -> `18` | appended armoury row |
| 5 | `client/tf_weapons_selftest.cpp:2385-2389` | `i != 6` added to the "every other item" loop; `Count() == 17` -> `18` (message "Count 18"); the `At( 0..9 )` checks unchanged (the M4A1 is appended) | item 6 is mapped |
| 6 | `client/tf_weapon_anim_selftest.cpp:463-465` (`TestNonMigratedUnchanged`) | `WEAPON_M4A1` joins the named-set id list; message adds P15ao / the M4A1 | new named-set row |
| 7 | `client/tf_npc_selftest.cpp:952` (`TestNpcPlayerAnim`) | literal row `{ M4A1_CODE value, "ak47" }` | every registry row needs a literal hold row |
| 8 | `client/tf_player_anim_selftest.cpp:966-975` (hold list) | `CM4A1WeaponContext m4( L() );` and `{ &m4, M4A1_HOLD_EXT }` | the deploy hold of the new weapon |
| 9 | `client/tf_player_anim_selftest.cpp:316-317` (`TestReloadRateLive` list) | row `{ "M4A1", "ak47", M4A1_RELOAD_TIME }` | the third-person reload pose |
| 10 | `client/tf_bot_selftest.cpp:977` and `:990` | `pool.count == 12` -> `13`; the Rifleman check adds `InCat( Rifleman, pool, IdOf( "weapon_m4a1" ))` and its message | every primary needs a bot class |
| 11 | `client/tf_player_anim_selftest.cpp:579` (`kPrimaryCodes`) | add the M4A1 code (and `"sg-552"` if the human approves Q-M9) | penetration check of the new back placement |
| 12 | `client/tf_view_tilt_selftest.cpp:118-122` (`TestInstalledModels`) | row `{ TF_WEAPON_MODEL( M4A1_CODE, "v" ), "M4A1" }` (recommended, not required) | the model carries `target_view` |
| 13 | `client/tf_weapons_selftest.cpp:146` / `:716` / `:740` (tombstone / filter counts) | **only if** a count moves (it should not: `weapon_m4a1` is in neither list); the developer records it | conditional |

If the developer finds another count or list check that the new registry, armoury or bot row breaks, it is added here and the developer stops for
confirmation.

### 8.3 In-game checks (test build, the developer's own worktree install, never the human's `dist\x64`)

Both **SP** (`scripts\run.bat x64 +map fy_dust_c11`) and **MP** (`scripts\run.bat x64 +map fy_dust_c11 +maxplayers 4` with a second client), the
same list in each, logged to `evidence/log-play-sp.txt` / `log-play-mp.txt`:
1. `give weapon_m4a1` (and `give <code>`), `tf_dev_armoury 6`, and the 12 item-6 armouries of `fy_dust_c11` now spawning the M4A1 (count them).
2. First draw plays `draw_initial`, later draws `draw`, an empty gun `draw_empty` (seq indices in the log); holster before a switch to the pistol,
   `holster_empty` when empty.
3. Full-Auto: `TFSHOT fire` every 0.0875 s; `sust=` falls 1 per round to 70 and recovers in 1.5 s standing still (1.2 s crouched), paused while
   walking; `T` toggles Semi (one round per press) and back.
4. The last round plays `shoot_empty` then `idle_empty`; dry click once per press, 0.2 s apart.
5. Reload with rounds left: `reload`, 31 rounds, 2.5 s; from empty: `reload_empty`, 30 rounds, 3.03 s.
6. **Drop with the pistol carried** selects the pistol (P14z, the non-trivial case); re-pick keeps clip and chamber; a second primary is refused
   while the M4A1 is held (P11d); an `ammo_556nato` box fills toward 180.
7. Speed in hand 134.8 u/s running (the `tf_speed` log line), walk 68.75.
8. Third person (`tf_dev_cam_yaw`, MP second client): the M4A1 visible in hand with the `ak47` hold standing and crouched, idle, firing,
   reloading (`TFPANIM ext=ak47`); muzzle flash, tracer, fire sound, deploy / clip / bolt sounds; the two missing sounds of Q-M8 logged, no error.
9. Back and ground rows (D13): screenshots right side and behind-right standing (back), standing view and close side view (ground), with the SG 552
   or AK-47 as the side-by-side reference; first-person screenshot (shell leaves the port, view tilt during reload).
10. Every self-test suite passes (`evidence/log-selftests.txt`).

**Real-build smoke run** (SP and MP): give, fire a magazine, both reloads, drop and re-pick, no `Host_Error`
(`evidence/real-build-{sp,mp}-smoke.txt`). Agent runs use the no-mouse-capture / no-focus-steal switch of `run.bat`.

## 9. Import script block (M4A1, all-or-nothing, 10 files; then the skin line)

Placed after the SG 552 block: `set M3OK=1`, 10 `:check`, then 10 `:row`, `goto m4a1_done` / `:m4a1_skipped` echo "M4A1 skipped: a source is
missing or differs; no M4A1 sound or icon installed". Block comment: the models are the human's own (`call :skin m4a1`), the sounds come from the
human's sound pack (new optional env `TF_M4A1_SOUND_DIR` = the pack's `sound\weapons` folder, default
`%USERPROFILE%\Downloads\_3895-\sound\weapons`), installed at the v_ model's baked paths under the model's names (Magtap and Boltforward are
substitutes, Q-M8). The 5.56 shell, HUD ammo icon and pick-up pair come from the FAMAS block. Code `m4a1` (Q-M1, resolved):

| Source | Destination | SHA-256 |
|---|---|---|
| `%TF_M4A1_SOUND_DIR%\m4a1_unsil-1.wav` | `sound\weapons\m4a1\m4a1.wav` | `4572a6c631f3ce0308c9ad8e21fbe48ba5b75f2a3fbb42c2d10209cf246f3a4b` |
| `%TF_M4A1_SOUND_DIR%\m4a1\m4a1_deploy.wav` | `sound\weapons\m4a1\m4a1_Deploy.wav` (baked) | `675f0d511733196c8571a58f2a9f940d6a64b0af5d24ab7297c80f5ccbddb707` |
| `%TF_M4A1_SOUND_DIR%\m4a1\m4a1_boltpull.wav` | `sound\weapons\m4a1\m4a1_Boltpull.wav` (baked) | `1af502f80faca31013453627db642ae12276f6a00bfceba05780e46ccc1d6b30` |
| `%TF_M4A1_SOUND_DIR%\m4a1\m4a1_clipout.wav` | `sound\weapons\m4a1\m4a1_Clipout.wav` (baked) | `663cb048007a888e448e9c5bd21fbce231030517b3957686cd60ea9b78f1a3fe` |
| `%TF_M4A1_SOUND_DIR%\m4a1\m4a1_clipin.wav` | `sound\weapons\m4a1\m4a1_Clipin.wav` (baked) | `070856d4260075f97b210087f5dc194031242a15e8f45c5c5530590f52bcee7f` |
| `%TF_M4A1_SOUND_DIR%\m4a1\m4a1_magin.wav` | `sound\weapons\m4a1\m4a1_Magtap.wav` (baked; substitute) | `36ed160819b3c98c6387f240ed9b2cb24e480a9b7905c8173d9a79965920301c` |
| `%TF_M4A1_SOUND_DIR%\m4a1\m4a1_boltrelease.wav` | `sound\weapons\m4a1\m4a1_Boltforward.wav` (baked; substitute) | `32032f7b96eb35e3a4e202f7a8b592915f55d48faec8d0e4d4e01750bbc5f986` |
| `%CS%\sound\weapons\dryfire_rifle.wav` | `sound\weapons\m4a1\dryfire_m4a1.wav` | `c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6` |
| `%CS%\sprites\640hud2.spr` | `sprites\weapons\m4a1\select_m4a1.spr` | `465187f66fa38d4fcc93a2026968af85baff09887255843126e428c02aca61d4` |
| `%CS%\sprites\640hud5.spr` | `sprites\weapons\m4a1\select-active_m4a1.spr` | `80d03d13bedf261bbe20753e26540746dc4c59addd2cce1273bf14b0d15a321c` |

At the end, with the other skin lines: `call :skin m4a1` (no `:skinsound` lines: every sound is a pinned row above).

The developer updates the header's file-count comment and records the printed total. No destination is shared with another block (the AWP and
Dragunov rows read the same `640hud2` / `640hud5` sources into their own folders).

## 10. Risks

- **R1 — Magtap and Boltforward are substitutes** (Q-M8, resolved 2026-12-08): `m4a1_magin.wav` and `m4a1_boltrelease.wav` play at those two events; the human may swap either by editing two `:row` lines.
  them; console lines only. If the human prefers substitutes, it is two `:row` lines instead of the `:skinsound` lines.
- **R2 — `fy_dust_c11` gets 12 M4A1s** on its item-6 armouries (today removed). Intended by the FGD mapping, but it changes that map's loadout in SP
  and MP; the human sees it in the evidence.
- R3 — the code choice (Q-M1) is settled: `m4a1`.
  starts.
- R4 — `accMax` 1.0 and the 0.02 standing term make the M4A1 the most accurate full-auto rifle in TF under short bursts (CS balance); the 1 %
  sustained drop then dominates. Balance is a later human call.
- R5 — the fire sound is the human pack's `m4a1_unsil-1.wav` (Q-M8).

## 11. Done when

Section 8.1 self-tests pass and the 8.2 changes (once approved) are in; clean x64 builds of both kinds (`scripts\build-game.bat x64` and
`scripts\build-game.bat x64 test`); the section 8.3 checks logged in SP and MP; back and floor screenshots approved by the human; real-build smoke
runs; no `Host_Error`; fork PR merged and tagged `tf-base-171`; the hl PR (gitlink, FGD, sprites txt, event script, data file `weapon_m4a1.json`,
import block, run.bat warning, README, plan, evidence) merged; nothing from `skins\build_m4a1` or the CS install committed.
