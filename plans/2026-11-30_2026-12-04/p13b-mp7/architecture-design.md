# P13b — HK MP7 submachine gun (CS MP5 Navy handling, armoury item 0): architecture design

- **Task:** P13b (`plans/2026-11-30_2026-12-04/p13b-mp7/`), item 1 of the human's 2026-11-30 request (corrected the same
  day: "it is mp7, but I keep the same thought about armoury entity").
- **Feature ID:** none (no product-owner pass). Suggested F13.2. `description.txt` is a DRAFT.
- **Depends on:** P13a (`tf-base-50`), P12z (`tf-base-51`), and as merged P12s, P12u, P12p, P12i, P12m, P12e, P11p.
  Lands as `tf-base-52`.
- **Status:** **ready** — every open question in §10 (OQ-M1..M8, at the recommended defaults) and the existing self-test changes in §8.1 were approved by the human on 2026-11-30 ("approves", relayed by the coordinator). See §14.
- **Author:** architect agent, 2026-11-30. No production code written. Downloads read only, with header readers kept in the
  session scratch folder (files passed as arguments; nothing run from the downloads).
- **References:** **[RGD]** ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839` (`regamedll/dlls/wpn_shared/wpn_mp5navy.cpp`,
  `weapons.h`, `weapontype.h`, `weapons.cpp`), the same pin as P11c-P12s, fetched again on 2026-11-30 to check the values
  below.

## 1. Goal

Add the HK MP7 as a full-auto submachine gun with the CS 1.6 MP5 Navy's damage and handling. It replaces the MP5 Navy on CS
maps' `armoury_entity` item 0, and the server and the predicting client agree on every shot.

## 2. Findings

### 2.1 The download (read only)

Folder `cz_mp5_darkelfas_navy_seal_tactica\[CZ MP5] DarkElfa's Navy Seal Tactical HK MP-7 PDW\`. It is a **TMP-based "MP-7 PDW"
compiled to replace the Condition Zero MP5**. The internal model names are `v_tmp.mdl`, `p_tmp.mdl` and `w_tmp.mdl`. `credits.txt`
lists the TMP model by Schmung, a silencer model, animations by The Specialist and sounds by Vunsunta, and it points to
csnation's terms. There is no licence, so the files are for personal use only: dev install only, never committed or copied.

| File | Size | SHA-256 | Notes |
|---|---|---|---|
| `models\v_mp5.mdl` | 1 314 216 | `f5b48d5e8806a636a77d9c3a50eebc3ae0741353709cde62d386e8b9596163eb` | studio v10, 11 bones, 6 seq, 6 textures embedded, **2 attachments, both on bone `pdw` at (0, 200, 0)**, which parks them 200 units away (see R-1) |
| `models\p_mp5.mdl` | 934 188 | `abbc962ddd329651101657ddc9d0cbaa0366a5ef39764ba3e6b6d40b1c131dd5` | 13 bones, 1 seq, 1 attachment (bone `flash`, (-3, 0, 0)) = muzzle |
| `models\w_mp5.mdl` | 932 652 | `279f6dae684f25bd16d1206efcee7a825c0458d5b4c533ad9a332da172b1d0f3` | 1 bone, 1 seq, no attachment (a proper world model) |
| `sound\tmp_clipout.wav` | 9 774 | `a7a7628f320cea685bd10295b3d57ba732a92faf34226671c951f110146b9483` | PCM mono 22 050 Hz 16-bit, 0.219 s |
| `sound\tmp_clipin.wav` | 8 264 | `c1f583aee36d8f994ea7b7a82e744426899b273381139546bb66bc86faeeaaa2` | 16-bit, 0.186 s |
| `sound\tmp_slideback.wav` | 13 114 | `6da35f8b1caf35da7654598995aea1541e20e3225fc1a8b988e247aa092aa575` | 16-bit, 0.294 s |

The pack has **no fire sound, no HUD sprites and no shell**. Every WAV's `data` chunk fits its file, so no repair is needed.

`v_mp5.mdl` sequences (they match [RGD] `weapons.h:607-612` `mp5n_e`: idle, reload, draw, shoot1-3):

| # | Name | fps | frames | Length | Events |
|---|---|---|---|---|---|
| 0 | idle | 30 | 31 | 1.000 s | none |
| 1 | reload | 35 | 82 | **2.314 s** | 5004 `weapons/mp5_clipout.wav` @17, `mp5_clipin.wav` @40, `mp5_slideback.wav` @58 |
| 2 | draw | 30 | 31 | 1.000 s | none |
| 3-5 | shoot, shoot2, shoot3 | 30 | 21 | 0.667 s | 5001 "11" @0 (muzzle flash on attachment 0) |

The reload sounds are baked into the model as `weapons/mp5_*.wav`, the CS MP5 names, but the pack ships them as `tmp_*.wav`
(R-2).

### 2.2 CS 1.6 MP5 Navy values ([RGD], verified 2026-11-30)

| Value | CS | Source |
|---|---|---|
| Damage | **26** | `weapons.h:596` `MP5N_DAMAGE` |
| Range modifier | **0.84** per 500 units | `weapons.h:597` |
| Distance, penetration | 8192, 1 | `wpn_mp5navy.cpp:123` |
| Bullet | `BULLET_PLAYER_9MM` | `:123` |
| Cycle | 0.075 s (full-auto) | `:72, :76` |
| Magazine, default give | 30, 30 | `weapontype.h:204, :174` |
| Ammo, carry | `9mm`, MaxCarry 120, buy 30 | `:46`, `weapontype.h:252, :314` |
| Reload | 2.63 s | `weapons.h:598` |
| Speed | 250 (TF penalty 0) | `weapons.h:595` |
| Spread | air 0.2 × acc, ground 0.04 × acc | `:70-77` |
| Accuracy | acc = shots² / 220.1 + 0.45, max 0.75; reset 0 on deploy and reload | `:88-91`, `weapons.h:600`, `:61`, `:37` |
| Kick | `KickBack` air (0.9, 0.475, 0.35, 0.0425, 5.0, 3.0, 6); moving (0.5, 0.275, 0.2, 0.03, 3.0, 2.0, 10); ducking (0.225, 0.15, 0.1, 0.015, 2.0, 1.0, 10); standing (0.25, 0.175, 0.125, 0.02, 2.25, 1.25, 10) | `:149-162` |
| Idle after shot | 2.0 s | `:145` |
| Animation extension | `mp5` | `:65` |
| Armoury | **item 0** = `ARMOURY_MP5NAVY`; row `{ "weapon_mp5navy", "9mm", 60, MAX_AMMO_9MM }`; `models/w_mp5.mdl` | `weapons.h:81`, `weapons.cpp:2657, 2478` |
| Weapon id | `WEAPON_MP5N` = 19 (taken in TF by the AUG) | `weapontype.h` |

The MP5's accuracy curve is exactly the P10a `Shots` profile kind (`acc(k) = min( base + k² / divisor, accMax )`). The CS MP5 is
already a P10a test fixture (`client/tf_accuracy_selftest.cpp:66-74`, `kFixtureMP5Navy`), so P13b promotes those values to a live
profile.

### 2.3 Counter-Strike install (`CS_ROOT`, read only)

| File | SHA-256 | Use |
|---|---|---|
| `sound\weapons\mp5-1.wav` (= `mp5-2.wav`, byte-identical) | `f448c5ede6b657e8e54a0dc95cf4df9335e59d81c67fe623ef7849d298fac87f` | fire sound if the MP7 is **not** suppressed (OQ-M6) |
| `sound\weapons\tmp-1.wav` | `ad639a5078516499cbccee2600b5ce084643e5aeeea336340862f6fcf5608d2a` | fire sound if the MP7 **is** suppressed (OQ-M6, recommended) |
| `sound\weapons\mp5_clipout.wav` / `mp5_clipin.wav` / `mp5_slideback.wav` | `f357d3fd…7d09` / `0dbe2052…8ca` / `d7639d5c…9a7d` | the alternative for R-2 |
| `sound\weapons\dryfire_rifle.wav` | `c80e1ae2…0ed6` | dry click (the AR-10's) |
| `sprites\640hud1.spr` / `640hud4.spr` | `1909f7c3…e8ed` / `17a98c4d…a59d` | select icons (CS `weapon_mp5navy.txt`: `640hud1 0 180 170 45`, `640hud4 0 180 170 45`) |
| `sprites\640hud7.spr` | `41236e63…6998916` | 9 mm ammo icon (`48 72 24 24`; re-measure the ink rect, P12h) |
| `models\pshell.mdl` | `5cff2c28…91cc` | pistol-calibre shell |

## 3. Design decisions

| # | Decision | Why |
|---|---|---|
| D1 | **Weapon id 22** (`WEAPON_MP7`) | The lowest free id in [16, 32). Used ids: 16, 17, 18, 19, 20, 21, 26, 30, plus 31 as noted in `aug_a2.h`. CS 19 is taken by the AUG. `m_iId` is 5 bits in `delta.lst`. |
| D2 | **Class name `weapon_mp7`, code `mp7`, HUD name `MP7`** (OQ-M1) | It is an MP7, not an MP5. The armoury maps CS item 0 to it, so CS maps still work. No `weapon_mp5navy` alias, following the FAMAS/AUG/AR-10 precedent, which added no CS-name alias. |
| D3 | **New weapon class `WeaponClass::SubmachineGun`** (appended, value 5; `WeaponClassName` = `"submachine-gun"`) | Smgs need their own third-person set (D4) and keep the dynamic crosshair (`HidesHipCrosshair` false). P13c reuses it. |
| D4 | Third-person animation: `tf_player_anim::ForClass( SubmachineGun )` returns a new set `{ hip = nullptr, scoped = nullptr, reload = true }`, and `Resolve` uses the deploy extension when `hip` is null. The MP7 deploys with `"mp5"`, the CS extension. | CS uses `mp5` for the MP5 and `carbine` for the P90, and `terror.mdl` has `ref/crouch_{aim,shoot,reload}_mp5` and `_carbine`, so each SMG keeps its CS pose and gets the reload pose. This is an additive change: Pistol and Shotgun still map to nullptr. |
| D5 | Accuracy: a live `Shots` profile `kMP7` copying `kFixtureMP5Navy`: air 0.2, ground 0.04, with the P10a OQ-A1 extensions moving ×1.5 and ducking ×0.5; divisor 220.1, base 0.45, max 0.75, decay 0.4 / 0.0225, cap 15 | The same formula as CS. The fixture already encodes and self-tests it. |
| D6 | Damage 26, range modifier 0.84, distance 8192, `BULLET_PLAYER_46X30_MP7` (enum value 17, appended), CS power falloff in `tf_ballistics`; no wall penetration (TF rule) | "Damage should be the same as Counter strike" read as the CS MP5 Navy (OQ-M2). |
| D7 | Ammo: new type `46x30` ("4.6x30mm", id 21, MaxCarry 120, box 30, `ammo_46x30`), DefaultCarry 90 | The MP7's real cartridge. No other weapon uses it, and the carry figures are CS's 9 mm (OQ-M3). |
| D8 | Firing modes: Semi + Full-Auto, born in Full-Auto (an armoury take gives Full-Auto, P12p). Cycle 0.075 s in both modes. | The real MP7 has semi and auto; CS is full-auto only (OQ-M4). |
| D9 | Chambered round `MP7_CHAMBER true` (30 + 1 after a tactical reload) | The precedent of every TF rifle (FAMAS, AUG, AR-10; OQ-M5). |
| D10 | Reload 2.63 s (CS); the model's animation is 2.314 s | The CS value, as with the AR-10. The animation ends first and the weapon idles for 0.3 s. |
| D11 | Kick: `tf_recoil::CsKickBack` with the four CS tiers, direction networked through `WriteNetExtra` (the FAMAS/AUG pattern) | Identical to CS. |
| D12 | Suppressed: no tracer and no `EF_MUZZLEFLASH` dynamic light (`MP7_TRACER false`); the fire sound is CS `tmp-1.wav` | The model has a silencer and parks its flash attachment 200 units away, as suppressed CS models do. Without this, the P11e tracer would start 200 units in front of the player (R-1, OQ-M6). |
| D13 | Sustained accuracy: the defaults (drop 1, min 70, stable 1.5); no `SustainedFor` row | CLAUDE.md: a non-sniper uses the defaults unless the human names an override. |
| D14 | Armoury: `{ 0, "weapon_mp7", TF_WEAPON_MODEL( MP7_CODE, "w" ), "MP5 Navy" }`, appended as the last row (`At( 7 )`) | A missing `item` key means item 0 (CS default), so those entities now give an MP7, as CS gives an MP5. On fy_dust_c11 that is the 4 entities counted as "item 0 x4". |
| D15 | Speed penalty 0 (250, CS `MP5N_MAX_SPEED`) | P11p rule. |

## 4. Database changes

None (no database).

## 5. API changes

None (no HTTP API). Game interfaces:

- **New console names:** `give mp7`, `give weapon_mp7`, entity `weapon_mp7`, `ammo_46x30`.
- **Fire event:** `events/mp7.sc` (new file under `content/tactical-force/events/` or `game_dir/events/`, following the AR-10).

## 6. Environment variables

| Name | Purpose | Required | Default | Read by |
|---|---|---|---|---|
| `TF_MP7_ADDON_DIR` | the pack folder that holds `models\` and `sound\` | optional | `%USERPROFILE%\Downloads\cz_mp5_darkelfas_navy_seal_tactica\[CZ MP5] DarkElfa's Navy Seal Tactical HK MP-7 PDW` | `scripts\import-dev-assets.bat` (existence and SHA-256 checked per file) |

`CS_ROOT` is reused. No cvars. No secrets.

## 7. Files to create / change

**Fork (`game/primext`, branch `tf/p13b-mp7` from `tf-base-51`):**

- New `game_shared/weapons/mp7.{h,cpp}` (`CMP7WeaponContext : CBaseWeaponContext`; every value cited `[RGD] file:line` or `[human]`).
- New `server/weapons/weapon_mp7.{h,cpp}` (`CMP7`, `LINK_ENTITY_TO_CLASS( weapon_mp7 )`), plus `ammo_46x30` through the `tf_ammo` row.
- New `client/events/mp7_fire_event.{h,cpp}` (fire sound, shell with the P11h flag, no tracer, no flash light).
- Change: `game_shared/item_info.h` (append `BULLET_PLAYER_46X30_MP7`), `game_shared/weapons/tf_ammo.cpp` (row id 21),
  `tf_ballistics.cpp` (bullet row), `tf_accuracy.cpp` (`kMP7` profile and registry row), `tf_carry.cpp` (row 90),
  `tf_weapon_registry.{h,cpp}` (`SubmachineGun` class and the row), `tf_player_anim.{h,cpp}` (D4), `tf_armoury.cpp` (D14),
  `tf_weapon_assets.h` if a path macro is missing, client prediction registration (where `CAR10WeaponContext` is registered),
  `server/client.cpp` `give` list (through the registry), CMake source lists, `TACTICAL_FORCE.md` (new section "HK MP7 (P13b)").
- Self-tests: `client/tf_weapons_selftest.cpp` (`TestMP7`), `client/tf_accuracy_selftest.cpp` (`TestMP7Profile`),
  `client/tf_trigger_selftest.cpp` (`TestMP7Context`, `TestMP7ModelLength`), `client/tf_player_anim_selftest.cpp`
  (SubmachineGun row), `client/crosshair_selftest.cpp` (`TestMP7Crosshair`: Spread gap model).

**hl (branch `features/p13b-mp7`):**

- `content/tactical-force/tactical-force-cs.fgd`: item `0: "weapon_mp7 (CS MP5 Navy) [TF]"`. In the header, line 3 lists the
  added/relabelled items and line 4 starts "Items 0 HK MP7, 7 AUG A2, …". Keep CRLF.
- `content/tactical-force/sprites/weapon_mp7.txt` (select icons from `640hud1/4`, ammo icon rect re-measured, P12h).
- `scripts/import-dev-assets.bat`: an all-or-nothing **MP7 block** (section 9), plus the header comment, env list, total
  file count and exit-code text.
- `game/primext` gitlink to `tf-base-52`; this task folder's `implementation-plan.md` and `evidence/`.

## 8. Tests to define

There is no automated suite. The tests are the in-game self-tests (`TF_DEV_TESTS` build), a clean x64 build and logged smoke runs.

| File | Function | Covers |
|---|---|---|
| `client/tf_weapons_selftest.cpp` | `TestMP7` | registry row (code, classname, id 22, HUD name, modes Semi+FullAuto default FullAuto, class SubmachineGun); `Find( 0 )` gives `weapon_mp7`, its w_ model and csName "MP5 Navy" as `At( 7 )`, linked to the registry row; `Find( 1 )` and `Find( 3 )` stay unmapped; ammo row 21 (`46x30`, MaxCarry 120, box 30, unique id and name); DefaultCarry 90 ≤ MaxCarry; ballistics: 26 at 0 units, `26 × 0.84^(d/500)` truncated at 500 / 1000 / 2000 / 4096, 0 past 8192; head/stomach/leg multipliers; the chamber reload table (5 + 30 gives 31 + 4, 0 + 30 gives 30 + 0, 31 gives no reload) |
| `client/tf_accuracy_selftest.cpp` | `TestMP7Profile` | `GetProfile( 22 )` is Shots with the CS numbers; the spread sequence over shots 0..10 standing equals the fixture's `mp5Expect`; air ×5 tier; decay after 0.4 s; cap 15; `SustainedFor( 22 )` gives the defaults |
| `client/tf_trigger_selftest.cpp` | `TestMP7Context`, `TestMP7ModelLength` | Full-Auto repeats at 0.075 s, Semi latches, T cycles Semi ↔ Full-Auto (no Burst), the armoury default is Full-Auto; shoot animation length read from the installed v_ model = 0.667 s (SKIP if not installed), fallback constant equal |
| `client/tf_player_anim_selftest.cpp` | extend the class rows | `ForClass( SubmachineGun )` gives hip null and reload true; `Resolve( set, false, "mp5" )` gives `"mp5"`; `terror.mdl` has `ref_aim_mp5`, `ref_reload_mp5` and `crouch_reload_mp5` (SKIP without the model) |
| `client/crosshair_selftest.cpp` | `TestMP7Crosshair` | the Spread gap model opens on shots and recovers |

Smoke (logged, under `evidence/`): SP `fy_dust_c11`: pick up an item-0 display (`TFARMOURY take item=0 weapon=weapon_mp7`),
fire a full magazine in Full-Auto, switch to Semi, reload tactically (31) and from empty (30), `TFSHOT hit` damage at three
distances against a bot or monster_generic. Listen server with a second client: the second client sees the shots and the
`p_` model, and there are no prediction mispredicts in `TFSPREAD` logs. No `Host_Error`.

### 8.1 Existing tests that must change (approved by the human, 2026-11-30)

| # | Test | Change | Why |
|---|---|---|---|
| 1 | `tf_trigger_selftest.cpp:208` | `Count() == 7` becomes `== 8` | a new registry row |
| 2 | `tf_weapons_selftest.cpp:499` | `tf_ammo::Count() == 5` becomes `6`; `:498` `ById( 21 ) == NULL` becomes `ById( 22 ) == NULL` | a new ammo row with id 21 |
| 3 | `tf_weapons_selftest.cpp:1340-1343` | add `i != 0` to the "unmapped" loop, and **remove `!Find( 0 )`** | item 0 is now mapped |
| 4 | `tf_weapons_selftest.cpp:825, 1345` | `tf_armoury::Count() == 7` becomes `8` (`At( 7 ).item == 0`; indices 0..6 unchanged) | a new armoury row (appended) |
| 5 | `tf_weapons_selftest.cpp:1414-1420` | the class-name and `HidesHipCrosshair` checks gain the SubmachineGun case (additive, but inside existing checks) | a new class |

The same kind of change was approved for P12r and P12s.

## 9. Import script block (MP7, all-or-nothing)

| Source | Destination | Note |
|---|---|---|
| `%TF_MP7_ADDON_DIR%\models\v_mp5.mdl` | `models\weapons\mp7\v_mp7.mdl` | |
| `…\models\p_mp5.mdl` | `models\weapons\mp7\p_mp7.mdl` | |
| `…\models\w_mp5.mdl` | `models\weapons\mp7\w_mp7.mdl` | |
| `…\sound\tmp_clipout.wav` | `sound\weapons\mp5_clipout.wav` | baked name kept (AUG precedent); OQ-M7 |
| `…\sound\tmp_clipin.wav` | `sound\weapons\mp5_clipin.wav` | baked name |
| `…\sound\tmp_slideback.wav` | `sound\weapons\mp5_slideback.wav` | baked name |
| `%CS%\sound\weapons\tmp-1.wav` (or `mp5-1.wav`, OQ-M6) | `sound\weapons\mp7\mp7.wav` | fire |
| `%CS%\sound\weapons\dryfire_rifle.wav` | `sound\weapons\mp7\dryfire_mp7.wav` | |
| `%CS%\sprites\640hud1.spr` | `sprites\weapons\mp7\select_mp7.spr` | |
| `%CS%\sprites\640hud4.spr` | `sprites\weapons\mp7\select-active_mp7.spr` | |
| `%CS%\sprites\640hud7.spr` | `sprites\ammo\46x30\hud_46x30.spr` | follow the existing ammo-icon layout (FAMAS block) |
| `%CS%\models\pshell.mdl` | `models\ammo\46x30\shell_46x30.mdl` | |
| `%CSV%\w_9mmarclip.mdl` + `w_9mmarclipt.mdl` | `models\ammo\46x30\w_46x30.mdl` + `w_46x30T.mdl` | the pick-up pair, as the FAMAS block does for `556nato` |

## 10. Open questions (recommended default in bold)

- **OQ-M1 — Name.** **`weapon_mp7`, code `mp7`, HUD "MP7"**; or keep the classname `weapon_mp5navy` the human first wrote.
  Is item 0 (the CS MP5 Navy display) the armoury slot the human means? The architect's reading is **yes**.
- **OQ-M2 — Damage.** CS has no MP7, so **the CS MP5 Navy's 26 at range modifier 0.84** is the default; the alternative is the
  CS TMP's (20, 0.85; the model is a TMP base) or a custom value.
- **OQ-M3 — Ammo.** **New `46x30` (4.6x30mm, carry 120, box 30)**; or a `9mm` type shared with future 9 mm weapons.
- **OQ-M4 — Modes.** **Semi + Full-Auto, born Full-Auto**; or Full-Auto only (CS).
- **OQ-M5 — Chamber.** **30 + 1** (FAMAS/AUG/AR-10 rule); or 30 always.
- **OQ-M6 — Suppressed?** The model has a silencer and parks its muzzle attachments 200 units away. **Suppressed: CS `tmp-1.wav`
  as the fire sound, no tracer, no muzzle light.** If not suppressed, the fire sound is `mp5-1.wav`, and the v_ attachment 0 must
  be fixed by an import-time binary patch (12 bytes, pinned before/after hashes, the `:repair` precedent) at a muzzle position the
  developer measures. Otherwise the tracer starts 200 units ahead.
- **OQ-M7 — Reload sounds.** **The pack's `tmp_*.wav` installed under the baked `mp5_*` names**; or the CS MP5 sounds.
- **OQ-M8 — SMG class.** **New `SubmachineGun` class with the CS `mp5` third-person set**; or classify the MP7 as `Rifle`
  (`ak47` set, no new class).

## 11. Risks

- **R-1** v_ attachments 0/1 parked at 200 units (see OQ-M6). With D12 nothing uses attachment 0 for the MP7: no tracer, and the
  model's own 5001 flash is drawn far away, so it is invisible. P11g shells come from a fixed origin, so attachment 1 is not used.
- **R-2** The reload sounds' file names differ from the baked names, and the import renames them.
- **R-3** The v_ model is a CZ compile: check in game that the mirrored view (P11g) puts it on the right (CS handedness). If it
  shows on the left, report it to the human: no code fix.

## 12. Contract (signatures only)

```cpp
// game_shared/weapons/mp7.h
#define WEAPON_MP7            22
#define MP7_CODE              "mp7"
#define MP7_MAX_CLIP          30      // [RGD] weapontype.h:204
#define MP7_DEFAULT_GIVE      30      // [RGD] weapontype.h:174
#define MP7_DEFAULT_CARRY     90
#define MP7_AMMO              "46x30"
#define MP7_CYCLE_TIME        0.075f  // [RGD] wpn_mp5navy.cpp:72,76
#define MP7_RELOAD_TIME       2.63f   // [RGD] weapons.h:598
#define MP7_DAMAGE            26.0f   // [RGD] weapons.h:596
#define MP7_RANGE_MODIFIER    0.84f   // [RGD] weapons.h:597
#define MP7_DISTANCE          8192.0f
#define MP7_CHAMBER           true    // [human] OQ-M5
#define MP7_EJECTS_SHELLS     true
#define MP7_TRACER            false   // [human] OQ-M6
#define MP7_TRIGGER_MODES     /* Semi | FullAuto, default FullAuto */
enum mp7_e { MP7_IDLE = 0, MP7_RELOAD, MP7_DRAW, MP7_SHOOT1, MP7_SHOOT2, MP7_SHOOT3 };

class CMP7WeaponContext : public CBaseWeaponContext {
public:
    CMP7WeaponContext( std::unique_ptr<IWeaponLayer> &&layer );
    int iItemSlot() override;                 // 1 (Primary)
    int GetItemInfo( ItemInfo *p ) const override;
    bool Deploy() override;                   // "mp5" extension
    void PrimaryAttack() override;
    void Reload() override;
    void WeaponIdle() override;
    float FallbackShootAnimLength( int iAnim ) const override;
    const char *EmptySound() const override;
    void WriteNetExtra( /* as FAMAS */ ) const override;   // kick direction
    void ReadNetExtra( /* as FAMAS */ ) override;
    uint16_t m_usFireMP7;
};
// tf_weapon_registry.h: enum class WeaponClass { Pistol, Shotgun, Rifle, MarksmanRifle, SniperRifle, SubmachineGun };
// tf_player_anim.h:     struct AnimSet { const char *hip; const char *scoped; bool reload; };  // hip == nullptr -> deploy extension
```

## 13. Done when

The self-tests in §8 pass, including the §8.1 changes once confirmed. The clean x64 build passes (`scripts\build-game.bat`).
`scripts\import-dev-assets.bat` installs the MP7 block, and the smoke logs are in `evidence/`. The fork PR is merged and tagged
`tf-base-52`, and the hl PR bumps the gitlink with the FGD, sprite txt and import script. `TACTICAL_FORCE.md` has the P13b section.
CLAUDE.md conventions are met (assets renamed, never committed, FGD updated, sustained defaults).

## 14. Resolutions (human, 2026-11-30, "approves", relayed by the coordinator)

Every §10 question is **resolved at the recommended default**; the design above already encodes these values.

- OQ-M1: `weapon_mp7`, code `mp7`, HUD "MP7"; armoury **item 0** (the CS MP5 Navy display) gives it. No `weapon_mp5navy` alias.
- OQ-M2: damage 26, range modifier 0.84 (the CS MP5 Navy's).
- OQ-M3: new ammo `46x30` (4.6x30mm, id 21, MaxCarry 120, box 30, DefaultCarry 90).
- OQ-M4: Semi + Full-Auto, born in Full-Auto.
- OQ-M5: chambered round, 30 + 1.
- OQ-M6: suppressed: fire sound CS `tmp-1.wav`, no tracer, no `EF_MUZZLEFLASH` light (D12). No v_ attachment patch.
- OQ-M7: the pack's `tmp_*.wav` installed under the baked `mp5_*` names (§9).
- OQ-M8: new `WeaponClass::SubmachineGun` with the CS `mp5` third-person set (D3, D4).
- §8.1: the five existing self-test changes are approved.
