# P15bw.1: the Glock 18 replaces the Glock 17 (CS 1.6 Glock 18 damage; Semi only; 9 mm; chambered round), Secondary slot, loadout, armoury item 24: architecture design

- **Task:** P15bw.1 (`plans/2026-12-14_2026-12-18/p15bw1-glock18/`). Feature: F15bw.1 (not yet in `features.md`: the product-owner adds the P15bw section; `description.txt` is a draft written by the architect).
- **Depends on:** none open. Builds on done work: **P14m / P15q** (the Glock 17 being replaced), **P15bl.1** (the Five-seveN: the newest pistol and the CSO2 sound block shape), **P15bu.1** (CS:S view-model profile), **P15bn.1** (`RelocateMisplacedAll`: the profile-normalise-on-read pattern), P15aq.1 (catalogue), P15ba.8 (`BulletForWeapon`), P13p (p_ as world model), P11f / P15v (chamber), P15p / P15u / P15r (named set, `target_view`).
- **Coordinates with:** **P15bv.5** (loadout point budget, designed, not merged at `tf-base-262`): its `Choice::cost` column gives the Glock 2 points (human list "Glock 2"). Whichever of the two lands second gives the `weapon_glock18` row cost 2 and fixes the other's test wires (`glock17` -> `glock18`). P15bv.5 makes a profile with an unknown item invalid (it blocks Create Server / Join), so the profile migration of D6 is required, not cosmetic.
- **Branches:** fork `redplane/PrimeXT` **`tf/p15bw1-glock18`** from the latest `tf-base-N` at implementation time (`tf-base-262` today), PR into `master`, tag `tf-base-N+1`; hl **`features/p15bw-glock18`** (this worktree) bumps the gitlink and carries the content, the import script, README, this plan and its evidence. No engine or mainui change.
- **Status: READY.** The human answered on 2026-12-16 (section 10): damage 28, magazine 20 + 1, **a 9 mm spare reserve of 90 for every 9 mm weapon** ("make 90 for all", replacing the earlier 100), old dev-install files deleted only in the worktree `dist`, the 8.2 test changes approved (follow-on value changes of the 90 decision included). Q4 (points cost 2) has no answer and stays a coordination note with P15bv.5; it does not block.
- **Author:** architect agent, 2026-12-16. No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Replace in place | The Glock 18 **takes over the Glock 17's id, slot, position, armoury item and bullet enum slot**; the Glock 17 disappears (no alias class, no second weapon). Weapon id **`WEAPON_GLOCK18 27`** (the Glock 17's; the 5-bit range is full and the 6-bit range needs no new id). | human (replace) / architect |
| D2 | Identity | Class **`weapon_glock18`** (the CS class name: a CS map's `weapon_glock18` and the `game_player_equip` key `weapon_glock18` now give the TF Glock with no alias), asset code **`glock-18`** (the hyphenated pattern of `glock-17`, `m-3`, `xm-1014`; class = `weapon_` + code without hyphens), wire token **`glock18`**, fire event `glock18` (`events/glock18.sc`), display name **"Glock 18"**, HUD name **"GLOCK 18"**. Files `game_shared/weapons/glock18.{h,cpp}`, `server/weapons/weapon_glock18.{h,cpp}`, `client/events/glock18_fire_event.{h,cpp}` (each a `git mv` of its glock17 file, then edited, so history follows); classes `CGlock18WeaponContext`, `CGlock18`, `CGlock18FireEvent`; macro prefix `GLOCK18_` (no existing macro uses it in the fork). Import line `call :skin glock-18 glock18` (folder `build_glock18`, files `v_glock18.mdl` / `p_glock18.mdl`). | architect |
| D3 | Slot / HUD | Unchanged from the Glock 17: **Secondary** (`iSlot 1`, key 2, `iItemSlot() 2`), **position 2** (USP 0, Colt Python 1, Desert Eagle 3, Five-seveN 4, TMP 5), `ITEM_FLAG_SELECTONEMPTY`, `iWeight 5` ([RGD] `GLOCK18_WEIGHT`), class `WeaponClass::Pistol`, hold `onehanded`. | CS / existing |
| D4 | Fire mode | `tf_trigger::kSemiOnly` (the Glock 17's): one round per pull, T refused, no burst. CS's burst (`WPNSTATE_GLOCK18_BURST_MODE`, secondary attack) is not ported. `SecondaryAttack()` stays empty. | human |
| D5 | Damage (Q1) | **28 / 0.75 / 8192** (human, 2026-12-16: "28, like the Glock 17"; the CS 25 + 10 % of 2026-12-01 kept). The range modifier 0.75 and the distance 8192 are the CS values (section 1). Bullet enum value **`BULLET_PLAYER_9MM_GLOCK17` renamed in place to `BULLET_PLAYER_9MM_GLOCK18`** (same position, so every later enum value keeps its number; nothing is appended). | human (Q1) |
| D6 | Saved profiles | A new **retired-name table** in `tf_loadout_choice` (`{ "weapon_glock17", "glock17" } -> "weapon_glock18"`). (a) **Profiles:** `tf_loadout_profile::RenameRetiredAll` runs in `ParseJson` **before** `RelocateMisplacedAll`, rewrites every stored `weapon_glock17` to `weapon_glock18`, counts in `LoadReport::renamedSlots`, logs `TFLOADOUT profile renamed=<n>`; the store is written back by the next normal save (as `movedSlots`). So the menu never shows "Unknown: weapon_glock17", the wire carries `glock18`, and a P15bv.5 profile check never sees an unknown item. (b) **Wire:** `ParseWire` accepts the retired token `glock17` as the `weapon_glock18` choice (an older client, same version gate, still gets his Glock). The table is the one place a future rename adds a row. | architect |
| D7 | Ammo | The existing **`9mm`** row (`tf_ammo` id 24, shared with the MP5 and TMP), its **max carry lowered from 120 to 90** (human, 2026-12-16, D8). Shell `TF_AMMO_SHELL( "9mm" )` (CS `pshell.mdl`). | existing / human |
| D8 | Magazine and reserve (Q2) | **Magazine 20** (the CS Glock 18 magazine, [RGD] `weapontype.h:191`): `GLOCK18_MAX_CLIP 20`, `GLOCK18_DEFAULT_GIVE 20`, 20 + 1 with the chamber. **9 mm spare reserve 90 for every 9 mm weapon, in every path** (human, 2026-12-16: "make 90 for all"): the `9mm` row's `maxCarry` goes **120 -> 90** (`tf_ammo.cpp`, comment: [human] 2026-12-16, no longer the CS `MAX_AMMO_9MM` 120), and `GLOCK18_DEFAULT_CARRY 90` (= `MP5_DEFAULT_CARRY` / `TMP_DEFAULT_CARRY` 90; there is no default to inherit: a weapon without a `tf_carry` row brings 0). No special Glock rule, no new code: every path already reads the ammo max carry. | human (Q2) |
| D8a | What the 90 cap changes (every path reads `tf_ammo::AmmoType::maxCarry` of `9mm`) | **Loadout spawn and VIP kit** (`tf_loadout_server::TopUpReserve`: fills to max carry): 90 for the Glock, MP5 or TMP (was 120); a loadout with two 9 mm weapons (MP5 + Glock, MP5 + TMP) shares one pool of 90. **New weapon** (pick-up, armoury, `give`, weapon box: `tf_carry::ForNewWeapon` / `ForDuplicate`, `DefaultCarry` 90 capped by max carry): 20 + 90 for an empty pool; a second 9 mm weapon adds only up to 90. **9 mm ammo box** (`ammo_9mm`, 30 per box, `GiveAmmo( ..., maxCarry )`): stops at 90. **Armoury** (`armoury_entity.cpp:160` "at cap" refusal): at 90. **HUD / WeaponList** (`iMaxAmmo1` from `GetItemInfo`, the Glock 18 / MP5 / TMP): 90 (a byte; fine). **Bots** (`BotSpawnReserve` / `BotReserveRefill`: min( 1 or 2 magazines x clip, maxCarry ) = at most 60 for a 30-round TMP): unchanged in practice; bots never get the Glock or the MP5 at spawn (`RollSecondary` gives the USP or TMP). **NPCs** use their own `reserveAmmo` (`tf_npc_types`), not this row: unchanged. | architect |
| D9 | Chamber, accuracy, RPM | `GLOCK18_CHAMBER true` (CLAUDE.md; not a named exception). Sustained accuracy: the **defaults** (no `SetSustainedAccuracy`, no `SustainedFor` row). Rate of fire: none (0 / 0; the 0.15 s cycle). | CLAUDE.md |
| D10 | Weight | `GLOCK18_WEIGHT_KG 0.9f` (Glock 18 about 0.62 kg empty + a loaded 9 mm magazine about 0.25 kg; the same 0.9 kg as the Glock 17, so 144.1 u/s in hand, unchanged). | architect |
| D11 | Accuracy profile | The `tf_accuracy` profile `kGlock17` is already the CS Glock 18 semi profile; it is **renamed `kGlock18`** (label "Glock 18") with the same numbers (section 1). | CS |
| D12 | Armoury | Item **24** (`ARMOURY_GLOCK18`, [RGD] `weapons.h:105`) row `{ 24, "weapon_glock18", "Glock 18" }` **edited in place** (index 11), so `At( 0..25 )` keep their indices; `Count()` unchanged. | CS |
| D13 | Model (CS:S, P15bu.1) | The human's `build_glock18\v_glock18.mdl` and `p_glock18.mdl` used as built, installed as `models/weapons/glock-18/{v,p}_glock-18.mdl`. The v_ model is a **CS:S conversion kept at the CS:S position and never hand-moved**; its QC already carries `$keyvalues { "viewmodel" { "game" "cstrike_source" "fov" "74" "znear" "1" } }` (compiled by pxstudiomdl, `keyvalues 80 bytes` in `v_compile.log`). `TestInstalledViewModelProfiles` adds the pinned row `{ "glock-18", 74, 1 }`. The v_ model is **bone-weighted** (`STUDIO_HAS_BONEWEIGHTS`), so the near-plane check (no vertex within znear + 0.5 u in any frame of the 11 sequences) skins it with its `poseToBone` (`tf_back_fit::SkinFrame`), as the Galil. The p_ model is not bone-weighted (rigid `Glock18` bone under `Bip01 R Hand`), so the ground fit uses the rigid path; the `SkinFrame` path is used for any fit of a bone-weighted model. | human |
| D14 | Sounds | Sound dir env var **`TF_GLOCK18_SOUND_DIR`** (default `%USERPROFILE%\Downloads\cso2_glock_v1\sound\weapons\glock`), an **all-or-nothing Glock 18 block** (section 4.3). Fire `glock18-1.wav` (16-bit 44.1 kHz **stereo**) -> `sound\weapons\glock-18\glock-18.wav`, **converted** to 16-bit mono (`:convert`, as the Galil and Five-seveN). The v_ model plays four sounds from baked paths `weapons/glock/glock_{magout,magin,maghit,sliderelease}.wav` (all 16-bit 44.1 kHz mono): installed under those names (`sound\weapons\glock\...`, plain rows), the same accepted deviation from `<role>_<code>.wav` as the Five-seveN (human Q1, 2026-12-16), Galil, TMP and UMP-45. Dry click CS `dryfire_pistol.wav` -> `sound\weapons\glock-18\dryfire_glock-18.wav`. | human (source), architect (mapping) |
| D15 | HUD icons | Unchanged cells: CS `640hud1.spr` / `640hud4.spr` (the CS Glock cell `0 45 170 45`) -> `sprites\weapons\glock-18\select_glock-18.spr` / `select-active_glock-18.spr`; `content/tactical-force/sprites/weapon_glock18.txt` (the `weapon_glock17.txt` rows with the new paths); ammo icon `ammo/9mm/hud_9mm`. | CS |
| D16 | 9 mm shared files | The Glock 17 block also installs the 9 mm HUD icon, the 9 mm shell and the `w_9mm` pick-up pair used by the MP5 and TMP. They move to a **standalone "9 mm ammo" block** (4 rows, all-or-nothing, before the MP5 block) so the MP5 / TMP no longer depend on a pistol block; the MP5 / TMP comments are updated. | architect |
| D17 | Glock 17 removal | Everything in section 5 is deleted or renamed in the repos. On a **dev install**, the import script never deletes (P15q precedent: "an install of an older build keeps its glock17\ folders, unused"); the developer deletes the stale Glock 17 files **only in the worktree's own `dist`** and lists them in the PR for the human to delete in his installs (human Q3, 2026-12-16). The human's `skins\build_glock17` folder and the `Downloads\115_glock17` pack are not touched. | human (Q3) |
| D18 | Bots | No change: bots roll the HK USP or the TMP (`tf_bot_loadout::RollSecondary`); they never get the Glock and never pick up a pistol. MP only. | existing |
| D19 | Muzzle flash, shell | The v_ model's `shoot` / `shoot_empty` fire event 5001 option **11** (sprite 1, as the Five-seveN / TMP / MP7); `TestMuzzleFlash` gains `{ WEAPON_GLOCK18, 11, 1 }`. Attachment 0 is `silencer_mount` (0, 0, 0) (R1). The shell offsets `GLOCK18_SHELL_{UP,FORWARD,RIGHT}` start from the Galil's CS:S values (-8, 10, 6) and are tuned by eye on screenshots (the eye-relative offset, as every TF gun). | architect |

## 1. The CS 1.6 Glock 18, verified (ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839`, read only)

Sources: the local read-only copies `D:\big-projects\hl\.tools\p10a\weapons.h` and `wpn_glock18.cpp` (taken from `github.com/s1lentq/ReGameDLL_CS` at `1f16a7f2`, re-read 2026-12-16); `weapontype.h` lines as cited by the existing `glock17.h`.

| Value | Source | TF |
|---|---|---|
| Base damage 25 | `weapons.h:1061` `GLOCK18_DAMAGE = 25.0f`; used `wpn_glock18.cpp:226` | **`GLOCK18_DAMAGE 28`** (human Q1, 2026-12-16: 28 like the Glock 17; CS 25 + 10 % = 27.5 set to 28) |
| **Range modifier 0.75** | `weapons.h:1062` `GLOCK18_RANGE_MODIFER = 0.75f` | `GLOCK18_RANGE_MODIFIER 0.75f` |
| **Distance 8192, penetration 1, `BULLET_PLAYER_9MM`** | `wpn_glock18.cpp:228` `FireBullets3( vecSrc, vecAiming, flSpread, 8192, 1, BULLET_PLAYER_9MM, flBaseDamage, GLOCK18_RANGE_MODIFER, ... )` | `GLOCK18_DISTANCE 8192.0f`; penetration 1 = the bullet stops at the first surface: TF has no wall penetration, so nothing to model; own TF bullet row (D5) |
| Damage over distance (CS `damage x 0.75^(d / 500)`, truncated) | the formula `tf_ballistics::DamageAtDistance` already implements | for 28: **28 / 24 / 21 / 15 / 11** at 0 / 250 / 500 / 1000 / 1500 u (28 x 0.866 = 24.2, x 0.75 = 21, x 0.5625 = 15.75, x 0.4219 = 11.8); head x4 -> **112** (the Glock 17's table, unchanged) |
| Armour | CS scales the armour ratio per weapon in `CBasePlayer::TakeDamage` (not re-read for this design) | not modelled: `tf_armour::PenetrationFor` is 1.0 for every weapon (human Q-PEN, P15bv.3) |
| Semi spread: air 1.0, moving 0.165, ducking 0.075, standing 0.1, each x (1 - accuracy) | `wpn_glock18.cpp:139-151` | profile `kGlock18` (D11) |
| Cycle 0.2 - 0.05 = **0.15 s** | `:139-151` pass 0.2; `:172` `flCycleTime -= 0.05f` | `GLOCK18_CYCLE_TIME 0.15f` |
| Semi only in its semi mode | `:167` `if( ++m_iShotsFired > 1 ) return;` | `kSemiOnly` |
| Accuracy 0.9 at rest; per shot `acc -= ( 0.325 - dt ) x 0.275`, clamp [0.6, 0.9] | `:18`, `:75`, `:280`; `:178-186` | profile (unchanged) |
| Dry fire 0.2 s | `:197` | `GLOCK18_DRY_DELAY 0.2f` (the Glock 17 literal, now named) |
| No view kick | `:257` `KickBack( 0, ... )` dummy | none |
| Reload 2.2 s | `weapons.h:1063` | fallback only; the model's lengths are used |
| Magazine 20, give 20 | `weapontype.h:191` (per `glock17.h`) | 20 (+1 chambered); 90 spare (human, D8) |
| 9 mm carry 120 | `wpn_glock18.cpp:55` `MAX_AMMO_9MM`; `weapons.cpp:2681` | **90** (human, D8; the `9mm` row for every 9 mm weapon) |
| Weight 5, hold `onehanded` | `wpn_glock18.cpp:63`; existing | D3 |
| Armoury item 24 | `weapons.h:105` `ARMOURY_GLOCK18` | D12 |
| Burst mode (3 rounds, 0.5 s, spread 1.2 / 0.185 / 0.095 / 0.3) | `:100-132`, `:249` | **not ported** (human: Semi only) |
| Max speed 250 | `weapons.h:1060` | never used (D10) |

Differences from CS: damage 28 (human), the 9 mm carry 90 (human, every 9 mm weapon), and the TF rules: the chamber (+1), the sustained-accuracy defaults, real-weight speed, SELECTONEMPTY, no burst.

## 2. Behaviour

Identical to the Glock 17 of P15q except the numbers of D5 / D8 and the model, sounds and names. Draw picks `draw_initial` (first draw of this instance; the slide release is heard at frame 14) / `draw` / `draw_empty`; a shot plays `shoot`, the round that empties the magazine `shoot_empty` (slide locks back); the idle is `idle` / `idle_empty`; a reload plays `reload` (rounds left, 20 + 1) or `reload_empty` (from empty, 20; slide release at frame 71); a switch plays `holster` / `holster_empty`. All lengths come from the model (`kFromSet`); the fallbacks are used only when it cannot be read. The view tilts by `target_view` during draw (max 4.25 degrees), reload (5.0) and holster (3.29). SP and MP run the same shared code (weapon context, loadout give, armoury, pick-up / drop).

## 3. The human's models (read from `D:\big-projects\tactical-force\skins\build_glock18`, read only; `check_mdl.log`, `p_check_mdl.log`, `check_slide.log`, both QCs)

**v_glock18.mdl** (974 588 bytes, pxstudiomdl tf-base-1 amd64, 64 bones, bone-weighted, textures `v_glock18.bmp` 556x554 and `v_hands.bmp`):

| Sequence | fps | frames | length | events | tilt max |
|---|---|---|---|---|---|
| `idle` | 30 | 1 | loop | - | 0 |
| `idle_empty` | 30 | 1 | loop | - (slide back 1.29) | 0 |
| `draw` | 36 | 33 | 0.917 s | - | 4.25 |
| `draw_initial` | 30 | 27 | 0.900 s | 14: `weapons/glock/glock_sliderelease.wav` | 3.99 |
| `draw_empty` | 36 | 33 | 0.917 s | - | 4.25 |
| `shoot` | 30 | 31 | 1.033 s | 1: 5001 "11" | 0 |
| `shoot_empty` | 30 | 31 | 1.033 s | 1: 5001 "11" (slide locks back) | 0 |
| `reload` | 34 | 75 | 2.206 s | 14 magout, 44 magin, 53 maghit | 5.00 |
| `reload_empty` | 34 | 103 | 3.029 s | 14 magout, 44 magin, 53 maghit, 71 sliderelease | 5.00 |
| `holster` | 30 | 14 | 0.467 s | - | 3.29 |
| `holster_empty` | 30 | 14 | 0.467 s | - | 3.29 |

- **The named 11-animation set is complete**; nothing missing. Sequence order matches the set, but the code finds them by name.
- **Attachments:** 0 `silencer_mount` (0, 0, 0) = muzzle (R1), 1 `Glock18` (-0.35, 0, 2.05) = shell ejection, 2-3 mounts, 4-6 `target_view`. A `target_view` bone exists (bone 8), so the P15r tilt applies with no code.
- **CS:S conversion:** the `$keyvalues` viewmodel block (cstrike_source, fov 74, znear 1) is in the QC and compiled (D13). Kept at the CS:S position.
- `reload_empty` (3.03 s) is longer than the CS 2.2 s: the model's length is what the player waits (named-set rule); recorded, not a question.

**p_glock18.mdl** (379 788 bytes, 18 bones on the CS `Bip01` chain, not bone-weighted): sequences `idle` (slide forward) and `idle_empty` (slide back 1.29), both present; the same attachment order as the v_ model. Also the world model (P13p).

## 4. Contract

### 4.1 `game_shared/weapons/glock18.h` (git mv of `glock17.h`, edited)

```cpp
#define WEAPON_GLOCK18		27	// the Glock 17's id (P15bw.1 replaces it in place)
#define GLOCK18_CODE		"glock-18"
#define GLOCK18_CLASSNAME	weapon_glock18
#define GLOCK18_P_MODEL		TF_WEAPON_MODEL( GLOCK18_CODE, "p" )
#define GLOCK18_HOLD_EXT	"onehanded"
#define GLOCK18_MAX_CLIP	20	// [human] 2026-12-16 = [RGD] weapontype.h:191
#define GLOCK18_CHAMBER		true
#define GLOCK18_EJECTS_SHELLS	true
#define GLOCK18_DEFAULT_GIVE	20
#define GLOCK18_DEFAULT_CARRY	90	// [human] 2026-12-16: "make 90 for all": the spare rounds a new Glock 18 brings, as the MP5 / TMP; = the 9mm carry limit 90
#define GLOCK18_AMMO		"9mm"
#define GLOCK18_WEIGHT		5
#define GLOCK18_WEIGHT_KG	0.9f
#define GLOCK18_DAMAGE		28	// [human] 2026-12-16: 28 like the Glock 17 (CS 25 + 10 % = 27.5 -> 28; [RGD] weapons.h:1061)
#define GLOCK18_RANGE_MODIFIER	0.75f	// [RGD] weapons.h:1062
#define GLOCK18_DISTANCE	8192.0f	// [RGD] wpn_glock18.cpp:228
#define GLOCK18_CYCLE_TIME	0.15f	// [RGD] wpn_glock18.cpp:139-151, :172
#define GLOCK18_DRY_DELAY	0.2f	// [RGD] wpn_glock18.cpp:197
#define GLOCK18_RELOAD_TIME	2.2f	// [RGD] weapons.h:1063 (fallback)
#define GLOCK18_DEPLOY_DELAY	0.75f	// [RGD] weapons.cpp:1509 (fallback)
#define GLOCK18_TRIGGER_MODES	tf_trigger::kSemiOnly
#define GLOCK18_SHOOT_ANIM_TIME		tf_shoot_anim::FrameLength( 31, 30.0f )	// fallback = the model's shoot
#define GLOCK18_SHOOT_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 31, 30.0f )	// fallback = the model's shoot_empty
#define GLOCK18_NAMED_ANIMS	true
#define GLOCK18_LAST_SHOT_ANIM	-1
#define GLOCK18_SHELL_UP	-8.0f	// start values (the Galil's CS:S offsets), tuned by eye
#define GLOCK18_SHELL_FORWARD	10.0f
#define GLOCK18_SHELL_RIGHT	6.0f

class CGlock18WeaponContext : public CBasePlayerGun	// same overrides as CGlock17WeaponContext
{ ... uint16_t m_usFireGlock18; };
template<> struct CBaseWeaponContext::AssignedWeaponID<CGlock18WeaponContext> { static constexpr int32_t value = WEAPON_GLOCK18; };
```

`glock18.cpp`: the Glock 17 body with the `GLOCK18_*` names, `TF_WEAPON_EVENT( "glock18" )`, `BULLET_PLAYER_9MM_GLOCK18`, the dry delay through `GLOCK18_DRY_DELAY`.

### 4.2 Fork tables and wiring

| File | Change |
|---|---|
| `game_shared/item_info.h` | `BULLET_PLAYER_9MM_GLOCK17` -> `BULLET_PLAYER_9MM_GLOCK18` **in place** (comment: Glock 18, P15bw.1, damage 28 / 0.75); the MP5 comment "the Glock 17 row is 28 / 0.75" -> "the Glock 18 row is 28 / 0.75" |
| `game_shared/weapons/tf_ballistics.cpp` | `{ BULLET_PLAYER_9MM_GLOCK18, GLOCK18_DAMAGE, GLOCK18_RANGE_MODIFIER, GLOCK18_DISTANCE, "Glock 18 9x19mm" }` with the section-1 citation; `BulletForWeapon` row `{ WEAPON_GLOCK18, BULLET_PLAYER_9MM_GLOCK18, 1 }` |
| `game_shared/weapons/tf_accuracy.cpp` | `kGlock17` -> `kGlock18`, label "Glock 18", map row `{ WEAPON_GLOCK18, &kGlock18 }` |
| `game_shared/weapons/tf_weapon_registry.cpp` | `{ GLOCK18_CODE, "weapon_glock18", WEAPON_GLOCK18, "GLOCK 18", GLOCK18_TRIGGER_MODES, WeaponClass::Pistol, GLOCK18_P_MODEL, GLOCK18_WEIGHT_KG, GLOCK18_LAST_SHOT_ANIM, GLOCK18_HOLD_EXT, GLOCK18_NAMED_ANIMS }` (same index) |
| `game_shared/weapons/tf_carry.cpp` | `{ WEAPON_GLOCK18, GLOCK18_DEFAULT_CARRY }` (90) |
| `game_shared/weapons/tf_ammo.cpp` | the `9mm` row: `maxCarry` **120 -> 90**, comment [human] 2026-12-16 "make 90 for all" (the 4.6x30 comment that cites `MAX_AMMO_9MM` 120 for the MP7's own row stays: that row keeps 120) |
| `game_shared/weapons/mp5.h`, `tmp.h` | comments only: "the 9 mm carry limit is 120, shared with the Glock 17" -> "is 90, shared with the Glock 18"; `MP5_DEFAULT_CARRY` / `TMP_DEFAULT_CARRY` stay 90 |
| `game_shared/weapons/tf_armoury.cpp` | D12 |
| `game_shared/tf_loadout_choice.{h,cpp}` | catalogue row `{ "weapon_glock18", "glock18", Slot::Secondary, "Glock 18" }` (same position); D6 contract below |
| `game_shared/tf_loadout_profile.{h,cpp}` | D6 contract below |
| `server/weapons/weapon_glock18.{h,cpp}` | `LINK_ENTITY_TO_CLASS( weapon_glock18, CGlock18 )`; Precache: v_ and p_ models, the 9 mm shell, `TF_WEAPON_FIRE_SOUND`, `dryfire`, and the four baked `weapons/glock/glock_{magout,magin,maghit,sliderelease}.wav` (replacing the four `weapons/Glock17/*.wav`) |
| `server/weapons.cpp` | `UTIL_PrecacheOtherWeapon( "weapon_glock18" )`, comments |
| `server/entities/armoury_entity.cpp` | header comment `24 -> weapon_glock18` |
| `client/events/glock18_fire_event.{h,cpp}`, `client/events/game_event_manager.{h,cpp}` | `CGlock18FireEvent`, `RegisterGlock18Events`, `TF_WEAPON_EVENT( "glock18" )` |
| `client/weapon_predicting_context.cpp` | `case WEAPON_GLOCK18: ... CGlock18WeaponContext` |
| comments only | `deagle.{h,cpp}`, `deagle_fire_event.cpp` (a stale "offsets are in glock17.h"), `fiveseven.cpp`, `tmp.{h,cpp}`, `mp5.h`, `ak47.h`, `hk_usp.h`: "Glock 17" -> "Glock 18" where they describe the current table |
| `TACTICAL_FORCE.md` | the "Glock 17 (P14m)" section becomes "Glock 18 (P15bw.1, replaces the Glock 17 of P14m / P15q)" with the section-1 values, the profile migration and the assets; line 585 (sustained defaults list) renamed; the 9mm ammo line ("max carry 120") and the MP5 / TMP sections that say the 9 mm carry is 120 now say 90 (human 2026-12-16) |

**D6 contract** (`tf_loadout_choice.h`):

```cpp
// P15bw.1: a weapon that was renamed or replaced; its old names still resolve to the new catalogue row on reading
struct Retired { const char *classname; const char *token; const char *replacedBy; };	// replacedBy: a catalogue classname
int RetiredCount( void );
const Retired &RetiredAt( int index );
const char *ReplacementFor( const char *classname );	// "weapon_glock17" -> "weapon_glock18"; nullptr when not retired
// FindByToken is unchanged; ParseWire: a token that FindByToken misses and that is a Retired token resolves to FindByClassname( replacedBy )
```

`tf_loadout_profile.h`:

```cpp
// P15bw.1: a stored retired weapon (tf_loadout_choice::Retired) is rewritten to its replacement; runs before RelocateMisplacedAll
int RenameRetiredAll( Store &s );	// how many slots it rewrote
struct LoadReport { ...; int renamedSlots = 0; };
```

Invariants (self-tested): every `Retired::replacedBy` is a catalogue row; no retired classname or token is a catalogue row or a registry class.

### 4.3 Content and assets (hl repo; third-party files never committed)

| File | Change |
|---|---|
| `content/tactical-force/data/weapons/weapon_glock17.json` | **deleted** |
| `content/tactical-force/data/weapons/weapon_glock18.json` | **new**: `{ "version": 1, "class": "weapon_glock18", "ground": { ... } }` (ground row only; started with `tf_dev_groundweapon_start glock-18 save`, tuned with `tf_dev_groundweapon_id` / `_ofs` / `_ang`, `tf_dev_groundweapon_print save`, judged on screenshots, standing view and close side view, side by side with the Five-seveN's) |
| `content/tactical-force/sprites/weapon_glock17.txt` -> `weapon_glock18.txt` | git mv; paths `weapons/glock-18/select_glock-18`, `select-active_glock-18` |
| `content/tactical-force/events/glock17.sc` -> `glock18.sc` | git mv; comment |
| `content/tactical-force/tactical-force-cs.fgd` (**keep CRLF**) | header line 5: `24 Glock 18 (weapon_glock18, P15bw.1)`; armoury item `24: "weapon_glock18 (CS Glock 18) [TF]"`; `game_player_equip` key `weapon_glock18` label `"Give Glock 18 [TF]"` (the class now exists, as "Give Five-seveN [TF]") |
| `scripts/import-dev-assets.bat` | below |
| `README.md` | the "Glock 17 pistol (P14m)" section becomes "Glock 18 pistol (P15bw.1)" (`give glock-18`, the sound env var, credits: model by the human from the CSO2 Glock download, sounds CSO2 download, personal use); the Desert Eagle line "after the Glock 17" -> "after the Glock 18"; every MP5 / TMP / 9 mm sentence that gives a 120 reserve -> 90; the armoury list |

**Import script:**

1. Remove `TF_GLOCK17_ADDON_DIR` (header doc and default line) and the whole Glock 17 block (`set G=...` to `:glock17_done`), and the `call :skin glock-17 glock17` line with its comment; update the `:skin` comment example to `call :skin glock-18 glock18`.
2. New **9 mm ammo block** (D16), all-or-nothing, 4 plain rows (the hashes are the current ones): `640hud7.spr` -> `sprites\ammo\9mm\hud_9mm.spr`, `pshell.mdl` -> `models\ammo\9mm\shell_9mm.mdl`, `w_9mmclip.mdl` / `w_9mmclipt.mdl` -> `models\ammo\9mm\w_9mm.mdl` / `w_9mmT.mdl`. The MP5 and TMP comments point to it.
3. New env var `TF_GLOCK18_SOUND_DIR` (doc line in the header, default line) and the **Glock 18 block** (all-or-nothing, 7 distinct sources checked, 8 files):

| Source (`%D%` = `TF_GLOCK18_SOUND_DIR`) | SHA-256 (source) | Destination | How |
|---|---|---|---|
| `%D%\glock18-1.wav` (stereo) | `7706384d6c04dcf13fd91336ae2ce3165447f618a4ccb7bd11856b0f89b7dbb0` | `sound\weapons\glock-18\glock-18.wav` | `:convert` (the output hash is pinned by the developer after the first conversion) |
| `%D%\glock_magout.wav` | `52e00f93d45eb75944acaa2dfaf332c21847b34a1c0601e408d78ff269540841` | `sound\weapons\glock\glock_magout.wav` | `:row` |
| `%D%\glock_magin.wav` | `d05867b1de6e1dbf9a596b5e83843a4bd6c58d3bd7accf49127abc1e77cd2214` | `sound\weapons\glock\glock_magin.wav` | `:row` |
| `%D%\glock_maghit.wav` | `2f8f7df4fb88a61ac60338934455222b06933c8c0e7dfce81d7e85b45a551f98` | `sound\weapons\glock\glock_maghit.wav` | `:row` |
| `%D%\glock_sliderelease.wav` | `799feb762ea160cb8579d7c726d4d8086d986646fac244bc9b9c5ef4313597ff` | `sound\weapons\glock\glock_sliderelease.wav` | `:row` |
| `%CS%\sound\weapons\dryfire_pistol.wav` | `343e1461...` (existing pin) | `sound\weapons\glock-18\dryfire_glock-18.wav` | `:row` |
| `%CS%\sprites\640hud1.spr` | `1909f7c3...` (existing pin) | `sprites\weapons\glock-18\select_glock-18.spr` | `:row` |
| `%CS%\sprites\640hud4.spr` | `17a98c4d...` (existing pin) | `sprites\weapons\glock-18\select-active_glock-18.spr` | `:row` |

   The pack's `scripts\`, `materials\` and `models\` (the CS:S source model) are never read; `glock_slideback.wav` is named in the pack's sound script but not shipped and not played by the model (no row).
4. `call :skin glock-18 glock18` in the P15p skin list (replacing the Glock 17 line).
5. The exit-code total: 361 - 14 (Glock 17) + 4 (9 mm) + 8 (Glock 18) = **359** (the developer recounts and updates the header line 2 weapon list).

## 5. Glock 17 references removed or renamed (complete list at `tf-base-262`)

- **Renamed by `git mv` then edited:** `game_shared/weapons/glock17.{h,cpp}`, `server/weapons/weapon_glock17.{h,cpp}`, `client/events/glock17_fire_event.{h,cpp}`; hl `content/tactical-force/sprites/weapon_glock17.txt`, `content/tactical-force/events/glock17.sc`.
- **Deleted:** hl `content/tactical-force/data/weapons/weapon_glock17.json` (replaced by `weapon_glock18.json`, a new ground row: the model differs).
- **Edited:** the 4.2 table files; the FGD; README; `TACTICAL_FORCE.md`; the import script (14 rows, the env var, the skin line).
- **Not touched:** `game_dir/primext.fgd:3316` ("Glock (normal)", the HL grunt body), `tf_map_filter.h` (`weapon_glock`, `ammo_glockclip`: HL tombstones), `server/game.cpp` / `gamerules.cpp` / `multiplay_gamerules.cpp` ("Glock Round" HL skill cvars), `tf_npc_types.cpp` (`massn_glock` body part), the `TF_GLOCK17` history in older plans.
- **Dev install (not deleted by the script; human Q3: the developer deletes them only in the worktree's own `dist` and lists them in the PR for the human):** `models\weapons\glock-17\`, `sound\weapons\glock-17\`, `sound\weapons\Glock17\`, `sprites\weapons\glock-17\`, and the pre-P15q `glock17\` folders if present. No code references them after this task, so they are dead files.
- **Old SP save games** that hold a `weapon_glock17` entity lose that item on load (the engine finds no class). Accepted: no alias class is kept (the human asked for removal); recorded as R2.

## 6. Environment variables

| Name | Purpose | Required | Default | Read by | Validation |
|---|---|---|---|---|---|
| `TF_GLOCK18_SOUND_DIR` | the CSO2 Glock download's `sound\weapons\glock` folder | optional | `%USERPROFILE%\Downloads\cso2_glock_v1\sound\weapons\glock` | `scripts\import-dev-assets.bat` | every file is SHA-256 pinned; a missing or different file skips the whole block with one line |
| `TF_GLOCK17_ADDON_DIR` | **removed** | - | - | - | - |

Evidence runs set `TF_LOADOUT_DIR` (existing).

## 7. Database / API

None (no database, no HTTP API). The loadout wire gains one accepted legacy token (D6); its format and version are unchanged.

## 8. Tests

### 8.1 New or rewritten self-tests (test build)

| Test (file) | Covers |
|---|---|
| `TestGlock18` (`client/tf_weapons_selftest.cpp`, rewrites `TestGlock17`) | registry row `glock-18` / `weapon_glock18` id 27, Pistol, 0.9 kg, named set, last-shot -1, `Resolve( "weapon_glock17" ) == nullptr`, `FindByCode( "glock-17" ) == nullptr`; Semi only; asset macros `models/weapons/glock-18/{v,p}_glock-18.mdl`, `weapons/glock-18/glock-18.wav`, `dryfire_glock-18.wav`, 9 mm shell; constants 20 / 20 / chambered / 28 / 0.75 / 8192; the `9mm` row `maxCarry == 90`; `DefaultCarryFor` Glock 18, MP5 and TMP all 90; `ForNewWeapon( 20, 90, 0, 90 )` = 20 + 90, `ForNewWeapon( 20, 90, 60, 90 )` adds 30 (capped; an MP5 carried first); `GetBulletDef( BULLET_PLAYER_9MM_GLOCK18 )` 28 / 0.75 / 8192; damage 28 / 24 / 21 / 15 / 11 at 0 / 250 / 500 / 1000 / 1500 u; head x4 = 112; the enum order (`BULLET_PLAYER_12GAUGE_XM1014 < BULLET_PLAYER_9MM_GLOCK18 < BULLET_PLAYER_762X39_AK47`); armoury item 24 -> `weapon_glock18` at index 11, `ModelFor` = the p_ model; pistol muzzle flash |
| `TestGlock18Profile` (`client/tf_accuracy_selftest.cpp`, rewrites `TestGlock17Profile`) | the `kGlock18` numbers (unchanged values), no `SustainedFor` row (defaults 1 / 70 / 1.5 / 1.2) |
| `TestGlock18Context`, `TestGlock18ModelLength` (`client/tf_trigger_selftest.cpp`) | Semi latch, 0.15 s cycle, dry click 0.2 s once per press, no burst; the fallback shoot / shoot_empty lengths equal the installed model's (31 frames at 30 fps) or SKIP when not installed |
| `TestGlock18Crosshair` (`client/crosshair_selftest.cpp`) | renamed |
| `TestInstalledViewModelProfiles` (`client/tf_viewmodel_style_selftest.cpp`) | pinned list gains `{ "glock-18", 74.0f, 1.0f }`: the installed v_ model carries the block, and no skinned vertex (SkinFrame with `poseToBone`, bone-weighted) of any of the 11 sequences is nearer than 1.5 u; SKIP when not installed |
| `TestMuzzleFlash` (`client/tf_weapons_selftest.cpp`) | row `{ WEAPON_GLOCK18, 11, 1 }` |
| `TestLoadoutRetired` (new, `client/tf_loadout_selftest.cpp`) | `ReplacementFor( "weapon_glock17" )` = `weapon_glock18`, `ReplacementFor( "weapon_ak47" )` / `nullptr` -> nullptr; every `replacedBy` is a catalogue row; no retired classname / token is a catalogue row or a registry class; `ParseWire( "1,ak47,glock17,,m61,flashbang" )` -> secondary `weapon_glock18`, no reject; `ParseJson` of a profile with `weapon_glock17` in Secondary -> `weapon_glock18`, `renamedSlots == 1`, `WireForSelected` carries `glock18`; `weapon_glock17` stored in Primary -> renamed then moved to Secondary (`renamedSlots 1`, `movedSlots 1`); a second pass renames nothing; an unknown name (`weapon_foo`) is kept and not counted |
| existing coverage tests | `TestLoadoutCatalogueCoversRegistry`, `TestBulletForWeaponCoversGuns`, `TestMigratedModelsComplete`, `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestChamberRule`, `TestVipBanAgreement` pass with the renamed rows (no list edit needed beyond 8.2) |

### 8.2 Existing tests that must change (needs the human's confirmation; lines at `tf-base-262`)

**Approved by the human (Q5, 2026-12-16)** with damage 28, magazine 20 and the 9 mm carry 90 for every 9 mm weapon (the follow-on value changes of "make 90 for all" are covered). All are renames of the Glock 17 to the Glock 18 (class, token, code, macro, context class), the magazine 17 -> 20, the Glock's new-weapon reserve 51 -> 90, and the 9 mm max carry 120 -> 90 (which also changes the MP5 and TMP expectations listed here). The damage stays 28. Any failure that is not one of these: stop and report.

- `client/tf_weapons_selftest.cpp`: `TestGlock17` (2034-2070, rewritten as above; 2051-2052 the `9mm` row `maxCarry == 120` -> `90`, message "max 90"); 2143 (enum order); **MP5** 2229 (text), 2249 (`a->maxCarry == 120` -> `90`, message "max carry 90"), 2253-2254 (text "Glock 17" -> "Glock 18", the value 28 stays), 2274-2275 (MP5 ItemInfo `iMaxAmmo1 == 120` -> `90`, message "9 mm max 90"); **TMP** 2282 (text), 2339 (`maxCarry == 120` -> `90`), 2343-2344 (text), 2361-2362 (TMP ItemInfo `iMaxAmmo1 == 120` -> `90`); the gun lists at 3215, 3286, 3344, 3445, 3622, 4534 (`CGlock17WeaponContext` -> `CGlock18WeaponContext`); 3391 (message text); 4716 (call). Not changed: 1172 and 1182 (the MP7's own 4.6x30 row, 120).
- `client/tf_accuracy_selftest.cpp` (45 lines), `client/tf_trigger_selftest.cpp` (28), `client/crosshair_selftest.cpp` (8): the Glock tests renamed; in `tf_trigger_selftest.cpp` 2678-2679 (Glock ItemInfo: `iMaxClip == 17` -> `20`, `iMaxAmmo1 == 120` -> `90`, message "clip 20, 9mm (carry 90)") and **TMP** 3233-3234 (`iMaxAmmo1 == 120` -> `90`, message "max 90"). Not changed: 1807 (MP7, 4.6x30).
- `client/tf_loadout_selftest.cpp` (13 lines: 122-156, 219-228, 429-432, 587-588, 664-670, 766): token `glock17` -> `glock18`, class `weapon_glock17` -> `weapon_glock18`. **Kept on purpose:** line 664-670 (an old format-1 file naming `weapon_glock17`) now expects the read value `weapon_glock18` (that is the migration).
- `server/tf_loadout_test.cpp` (57 lines): every wire `glock17` -> `glock18`, every `weapon_glock17` -> `weapon_glock18`. The reserve checks compare with `MaxCarry( ... )`, which reads the ammo row, so they need no literal change (the Glock checks at 277, 537-553, 627 now mean 90). New stage **`ninemm-shared`** (SP and MP rules): wire `1,mp5navy,glock18,,,` -> one 9 mm pool of 90; `1,,tmp,,,` -> 90.
- `server/tf_vip_test.cpp` (497-501, 763), `client/tf_vip_selftest.cpp` (309, 362-370): renamed.
- `client/tf_bot_selftest.cpp` (1224-1226): the exclusion list names `weapon_glock18`.
- `client/tf_weapon_anim_selftest.cpp` (35, 786-788), `client/tf_view_tilt_selftest.cpp` (5, 22, 127), `client/tf_player_anim_selftest.cpp` (67, 964, 996), `client/tf_npc_selftest.cpp` (951: `{ "glock-18", "onehanded" }`): renamed.
- If P15bv.5 lands first: its test wires `glock17` -> `glock18`, and its cost table row.

### 8.3 Model and sound checks (before the code)

Done in this design (section 3, D14): 11 sequences present, attachments 0 / 1, `target_view`, the `$keyvalues` block, bone weights, p_ idle / idle_empty, sound formats (fire stereo -> convert; four mono). The developer re-reads `check_mdl.log` if the human rebuilds the model before the implementation.

### 8.4 Evidence (worktree with its own `dist`, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, test build `TF_EXPECT_KIND=test`, logs and small screenshots in `evidence/`)

1. **Import:** the 9 mm block (4) and the Glock 18 block (8, one `converted ... 16-bit PCM mono` line), `skin glock-18: v_glock-18.mdl copied (sha256 ...)` and `p_glock-18.mdl copied`; total `359`; no Glock 17 line; the MP5 / TMP still find the 9 mm files.
2. **Self-tests** green (the Glock 18 rows not skipped, `TestInstalledViewModelProfiles` passes for `glock-18`).
3. **Profile migration:** a scratch `loadouts.json` with `weapon_glock17` in Secondary of loadout 1 and in Primary of loadout 2: the menu shows "Glock 18" in both Secondary slots, no "Unknown", log `TFLOADOUT profile renamed=2`; after a save the file holds `weapon_glock18`.
4. **SP** `de_dust2_cz`, profile `ak47` + `glock18`: `draw_initial` with the slide release heard, no `S_LoadSound` warning; screenshots: idle (CS:S fov 74 look, nothing clipped by the near plane), tilted draw and reload, a shot (flash at the muzzle: R1; the shell from the port, offsets tuned), `idle_empty` after the last round, third person standing and crouched (`onehanded`). Semi: 5 pulls = 5 `TFSHOT` >= 0.15 s apart; holding fires once; T refused. Empty -> `shoot_empty`, one dry click. Reload 21 and 20. Damage: `tf_dev` hit log on an NPC or bot at about 250 u reads 24 (body) before armour. Reserve: a spawn with `ak47,glock18` shows 9 mm 90; `give weapon_mp5navy` afterwards adds nothing (at the cap); a spawn with `mp5navy,glock18` shows one pool of 90; `give glock-18` on an empty 9 mm pool gives 20 + 90; a 9 mm box (`ammo_9mm`) stops at 90; a TMP-only spawn shows 90 (was 120). Drop (G) with the AK carried -> the AK is selected; pick up again; a dropped Glock lies on its ground row.
5. **MP** `+maxplayers 4`, a second client and bots (`tf_mode classic` for respawns): the same on the host; the client sees the hold, the fire sound and the dropped p_ model; a shared 9 mm reserve with `give weapon_mp5navy`.
6. **Armoury (SP and MP):** `tf_dev_armoury 24` gives the Glock 18; with the USP held it refuses.
7. **fy_ / as_:** melee-only spawn on `fy_dust_c11` (`tf_dev_melee_only 0` for the full loadout check); `as_oilrig` non-VIP keeps it.
8. **Ground fit:** standing view and close side view, side by side with the Five-seveN's.
9. **Real-build smoke run** SP and MP: spawn with it, fire, reload, drop / pick up; no `Host_Error`.

## 9. Done when

The Glock 18 is chosen from the loadout, given at spawn, found in item-24 armouries and as `weapon_glock18` / the `game_player_equip` key, dropped / picked / lies on the floor, and fires with the section-1 numbers in SP and MP, magazine + 1 from the shared 9 mm reserve; a saved profile naming the Glock 17 reads as the Glock 18 with no error; no Glock 17 class, file, row or import line remains; every self-test passes; test and real builds succeed; evidence in `evidence/`; FGD (CRLF), data file, sprite txt, event script and import lines in the hl PR; nothing third-party committed; every CLAUDE.md new-weapon rule met (named set, chamber, sustained defaults, catalogue row, `BulletForWeapon` row, FGD, ground row, `call :skin glock-18 glock18`, no `w_`, real-unit speed, SP/MP parity, P15bu.1 view-model block pinned in `TestInstalledViewModelProfiles`).

## 10. Decisions of the human (2026-12-16, relayed by the coordinator)

| # | Question | Answer (human, 2026-12-16, relayed by the coordinator) |
|---|---|---|
| **Q1** | Damage: 28 (the Glock 17's) or the CS 25? | **28**, like the Glock 17; the CS range modifier 0.75 is kept (28 / 24 / 21 / 15 / 11 at 0 / 250 / 500 / 1000 / 1500 u, head 112) |
| **Q2** | Magazine and reserve | **20 rounds (20 + 1 chambered)**. Reserve: first "100", then replaced by **"make 90 for all"**: the 9 mm spare reserve is 90 for the Glock 18, MP5 and TMP in every path (the `9mm` max carry 120 -> 90; D8, D8a) |
| **Q3** | Old Glock 17 files on dev installs | the developer deletes them only in the worktree's own `dist` and lists them for the human to delete in his |
| **Q4** | Loadout points (P15bv.5): the Glock 18 costs 2 ("Glock 2")? | **no answer**: kept as a coordination note (cost 2; whichever of P15bv.5 and P15bw.1 lands second applies it). Not blocking. |
| **Q5** | The existing-test changes of 8.2 | **approved**, with damage 28, magazine 20, 9 mm carry 90 (follow-on value changes included) |

Recorded, not blocking: **R1** attachment 0 is the `silencer_mount` bone at (0, 0, 0); if the first-person flash is not at the muzzle, the developer reports it with a screenshot (the model is the human's; it is not edited). **R2** old single-player save games holding a dropped `weapon_glock17` lose that item on load (no alias class kept). **R3** `reload_empty` lasts 3.03 s (the model's length, longer than CS 2.2 s). (R4 of the earlier draft is gone: the hard 90 cap applies to every 9 mm weapon.) **R5** the MP5 and TMP lose 30 rounds of spare (120 -> 90) at spawn and from boxes: the human's decision, recorded so the MP5 / TMP sections of `TACTICAL_FORCE.md` and README (which say 120) are updated in this task.