# P15d — C4 weapon (weapon_c4) as a carried item: architecture design

- **Task:** P15d (`plans/2026-11-30_2026-12-04/p15d-c4-weapon/`). Feature ID **F15.4**.
- **Depends on:** **P15b**, **P15c**. Through them P13a, P12z, P13l / P13p / P14k (p_ model is the world model, ground rows), P13q, P14p (no
  selection HUD, number keys), P11d (one weapon per slot, G drops). Fork branch `tf/p15d-c4-weapon` from P15c's tag; hl branch `features/p15d-c4-weapon`.
- **Status: READY after P15c** (Q-D1 to Q-D3 answered by the human on 2026-12-03: D1 the p_c4 with its ground row, D2 and D3 as proposed).
- **Author:** architect agent, 2026-12-03. Code at `tf-base-110`. Assets read as data only (headers parsed by a scratch script run with `python -I`).
- **References:** [RGD] ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839`, fetched 2026-12-03 (no local CS source checkout exists:
  searched `D:\`, `D:\big-projects\**\.tools`, `C:\Users\Techbank Software`): `wpn_shared/wpn_c4.cpp` (`:5-33` Spawn, `:43-58` ItemInfo slot 4
  position 3, ammo `C4` max 1, `ITEM_FLAG_LIMITINWORLD | ITEM_FLAG_EXHAUSTIBLE`; `:60-74` Deploy "c4" hold; `:285-320` idle), `weapons.h:78-110`
  (`ArmouryItemPack`: **no C4 item**), `weapons.h:859-868` (max speed 250, arming 3.0 s, anims IDLE1 / DRAW / DROP / ARM), `weapontype.h:162,223,266,336`.

## 0. Questions (answered by the human 2026-12-03)

| # | Question | Answer |
|---|---|---|
| **Q-D1** | **Model of the planted bomb** (a world entity, P15e). The rule "a weapon ships v_ and p_ only; its p_ model is also what it shows lying in the world" covers the dropped C4. The pack also has `w_c4.mdl` (a 1-bone world model, the CS planted-bomb look). | **[human] (A):** the planted bomb draws `p_c4.mdl` with the weapon's `ground` row, like every other weapon; **no `w_c4`** (not imported). |
| **Q-D2** | **Weapon id.** Ids 16-30 are used and 31 is avoided (HL `WEAPON_SUIT`); the 5-bit `m_iId` in `game_dir/delta.lst:24,282` is full (P14v risk R1). | **[human] as proposed:** widen `m_iId` to **6 bits** in both lines (no engine change; `MAX_WEAPONS` is 64 and the player's weapon bits are a 64-bit byte array, `player.cpp:4041-4047`), and give the C4 **id 32**. The back-weapon id (`playerclass`, 5 bits) is not widened: the C4 is never a back weapon. |
| **Q-D3** | **A `weapon_c4` placed by a map.** The FGD's CS entity (`tactical-force-cs.fgd:2921-2937`) describes a pre-planted bomb (named = planted when triggered; `detonatedelay`, `detonatetarget`, `defusetarget`). | **[human] as proposed:** unnamed: a C4 lying on the floor (pick-up rules of D7), as ReGameDLL `CC4::Spawn` does. Named (pre-planted bomb): **out of scope**, removed at spawn with `TFC4 map weapon_c4 named=<name> ignored (pre-planted bombs are not supported)`. |

## 1. Goal

Add `weapon_c4` as a Counter-Strike-style C4 in HUD slot 5 that a Rebel carries, deploys, drops and picks up, with the pack's v_ / p_ models,
the CS sounds and HUD sprites, a ground row, and no shooting; planting is P15e.

## 2. Findings

### 2.1 The download `this_cannot_be_god_until_you_relea` (read only)

`credits.txt`: model "se", smoothed by mullet; skin chimp or prodigy; animations mullet, edited by fub; compiles fub / stab. Licence: no
modification, redistribution only as the original package: **personal use, dev install only, never committed or copied elsewhere**.

| File | Size | SHA-256 | Content |
|---|---|---|---|
| `original drop\v_c4.mdl` | 760 188 | `f054d00cd6c48c148765409b91e2a51a2f327e46a6dd9991b31776031fd1ae89` | internal name `v_mp5navy.mdl`, 52 bones, 2 textures, 4 body parts, **no attachments**, 4 sequences: `idle` (0, 32 f, fps 0 = still), `shoot1` (1, 32 f @ 25 = 1.28 s), `shoot2` (2, 32 f @ 30 = 1.07 s), `shoot3` (3, 85 f @ 30 = 2.83 s, event 5004 `weapons/c4_click.wav` at f26, f31, f40, f55). By index they are CS's `C4_IDLE1, C4_DRAW, C4_DROP, C4_ARM` (the CS v_c4 has `idle1, draw, drop, pressbutton`, its clicks are on `pressbutton`): **0 idle, 1 draw, 2 drop (place), 3 arm (keypad)**. To be confirmed by eye in the first run. |
| `original drop\p_c4.mdl` | 303 244 | `f136be5df367c299048deef50aff270a51e865964606a28ca6b3c4c74e3350d6` | 12 bones, 1 sequence, 1 texture (identical to the top-level `p_c4.mdl`). |
| `original drop\w_c4.mdl` | 301 832 | `ba79513d8db1cad3842e827eae4f38ba7700c7fdfdfbdc629d046ba09851c8ac` | 1 bone, 1 sequence. **Not imported** (Q-D1). |
| `edited drop\v_c4.mdl` | — | `24908da5...` | another v_ variant; **not used** (the human named "original drop"). |
| `sounder\c4_click.wav` | 5 648 | `35696b8eb458ffb92170859659614160b30de1f4b16b9bfcd4f4620e917dfbe9` | the keypad click the v_ model plays (differs from the CS install's `c4_click.wav` `27869247…`). |
| `alternate textures\blip3_prodigy.bmp` | — | — | not used. |

The `sounder` folder has only the click. The other CS C4 sounds come from the Counter-Strike install (`CS_ROOT`, as for other weapons), see 3.4.

### 2.2 Counter-Strike values ([RGD])

Slot 4 (HUD key 5) position 3, ammo "C4" max 1, no clip, `ITEM_FLAG_EXHAUSTIBLE` (the weapon is removed when the last is planted), weight 3 (HL
auto-switch weight), max speed 250 (no penalty), third-person hold `c4` (`ref_aim_c4`, `ref_shoot_c4`, `crouch_aim_c4`, `crouch_shoot_c4`,
`ref_reload_c4` exist in both terror.mdl and sas.mdl), idle anim every 10-15 s (`wpn_c4.cpp:285-320`). CS has **no `armoury_entity` item for the C4**
(`weapons.h:78-110`).

### 2.3 TF code

- Registry `game_shared/weapons/tf_weapon_registry.{h,cpp}` (one row per weapon; `WeaponClass` has no non-firing class).
- Slots: Primary iSlot 0, Secondary iSlot 1 (`iItemSlot()` = iSlot + 1); `MAX_WEAPON_SLOTS` 5, `MAX_ITEM_TYPES` 6, so iSlot 4 / item slot 5 exist.
- Ground rows: `content/tactical-force/data/weapons/<class>.json` `ground`; `TestGroundDataFiles`, `TestGroundModelSingleSource`.
- Anti-wallhack (TACTICAL_FORCE.md "Anti-wallhack (P13q)"): `CBasePlayerItem` and `CWeaponBox` lying in the world are culled per client; the carried
  C4 travels in the player's entity.

## 3. Design

### 3.1 Identity

| Item | Value |
|---|---|
| code / class / HUD name | `c4` / `weapon_c4` / `C4` |
| id | 32 (Q-D2) |
| slot | iSlot **4** (key 5), iPosition 0, `iItemSlot()` 5 |
| class | new `WeaponClass::Equipment` (appended; "equipment"): no crosshair, no muzzle flash, no accuracy profile, no NPC use |
| ammo | **none** (`pszAmmo1` null, `iMaxAmmo1` -1, `iMaxClip` `WEAPON_NOCLIP`): the C4 is a single item; planting removes the weapon (P15e). No ammo id is used. The ammo panel shows the HUD name only. |
| weight | `C4_WEIGHT_KG 0.0f` (CS 250 u/s with the C4 in hand = no penalty); HL `iWeight` 3 (CS) |
| trigger modes | `tf_trigger::kSemiOnly` (Primary = start planting, P15e); no mode switch |
| hold | `C4_HOLD_EXT "c4"` (registry `holdExt`) |
| last-shot anim | -1 |
| sustained accuracy | **exempt by construction**: the C4 fires no shot, so the per-shot drop is never applied; it uses the defaults (no `SetSustainedAccuracy`, no `tf_accuracy::SustainedFor` row) and `TestWeaponSustained` asserts `SustainedFor( WEAPON_C4 )` == the defaults and that the C4 context never calls the shot-accounting path. |
| back weapon | **none**: not a Primary-slot weapon; no `backWeapon` row (`TestWeaponDataFiles` requires it only for iSlot 0). |

### 3.2 Behaviour in this task

| # | Decision |
|---|---|
| D1 | `CC4WeaponContext : CBaseWeaponContext` (`game_shared/weapons/c4.{h,cpp}`) + `CC4` (`server/weapons/weapon_c4.{h,cpp}`, `LINK_ENTITY_TO_CLASS( weapon_c4 )`). Deploy plays sequence 1 (draw), idle sequence 0, a random idle replay every 10-15 s (CS). `PrimaryAttack` calls `tf_bomb::PlantStep( player, weapon )` **if P15e is present**; in this task it is a stub that center-prints `#C4_Plant_At_Bomb_Spot` text ("C4 must be planted at a bomb site") and sets the next attack 1.0 s later (CS `wpn_c4.cpp:126-131`). No reload, no secondary. |
| D2 | **Prediction:** the client context only plays deploy / idle; everything else (planting in P15e) is decided on the server, which sends the animations (`SendWeaponAnim( anim, skiplocal = 0 )`), because the bomb-site test needs server state. Logged risk R2. |
| D3 | **Who carries it:** `CBombDefuseMode::CanHavePlayerItem` refuses `weapon_c4` to a non-Rebel (CS: a CT never picks up the bomb); in the classic mode `give c4` works (test / screenshots) and anyone can carry it. A refused touch on a dropped C4 does nothing (no message). |
| D4 | **Carrier look (CS):** while a Rebel carries the C4 and it is not in hand, `pev->body = 1` (terror.mdl body part `backpack` = the C4 pack; sas.mdl also has the part, unused); 0 otherwise. Set on add / remove / deploy / holster. Screenshot with a primary on the back (the back weapon and the pack share the `Bomb` bone area: risk R3). |
| D5 | **Drop (G) and death:** the C4 drops like any weapon (P11d `DropPlayerItem`, a weaponbox drawing `p_c4.mdl` with the ground row, `iuser2` ground tag). On death in bomb defuse it always drops (CS), even in modes where other weapons do not. |
| D6 | **World model:** `C4_P_MODEL "models/weapons/c4/p_c4.mdl"` for `Spawn`, weaponbox, Deploy (`PlayerWeaponModel()`), registry `playerModel`; **no** `PRECACHE_MODEL` of a `w_` (P13p). The planted bomb uses the same model and ground row (Q-D1; P15e's `C4_PLANTED_MODEL` is `C4_P_MODEL`). |
| D7 | **Anti-wallhack (P13q) and the bomb rule (human 2026-12-03):** the dropped C4 is a `CWeaponBox` / `CBasePlayerItem` -> already culled per client by P13q. In bomb defuse a **dropped C4 is also a "bomb" for the team rule of P15e 3.9** (`tf_bomb_vis`): a Special Force client is never sent it (entity, radar, sound) unless a living Special Force player has line of sight to it, **even with `tf_anti_wallhack 0`**. The planted bomb (P15e) follows the same rule. P15d adds the hook `CWeaponBox::TF_IsBomb()` (true when it holds `weapon_c4`) that P15e's rule reads. |
| D8 | **`give c4` / `give weapon_c4`** (registry row). `impulse 101` does **not** give it (it is not a gun). The test-build armoury command does not apply (no armoury item). |
| D9 | **FGD (CRLF kept):** no `armoury_entity` change (CS has no C4 item); the header comment gains "weapon_c4 (P15d) is the C4: there is no armoury item for it in Counter-Strike, so it is not in the armoury_entity list"; the `weapon_c4` PointClass title becomes `"C4 Plastique Bomb [TF] (unnamed: a C4 on the floor; named pre-planted bombs are not supported)"` per Q-D3. |
| D10 | **HUD:** `content/tactical-force/sprites/weapon_c4.txt` (committed: text only) as the other weapons: `weapon` / `weapon_s` from `weapons/c4/select_c4` / `select-active_c4` (CS `640hud1` / `640hud4` at `0 0 170 45`, CS `weapon_c4.txt`), crosshair / autoaim rows as the Glock's (unused: Equipment hides the crosshair), no `ammo` row. A carried-C4 status icon (CS `c4` 640hud7 `0 148 32 32`) is **out of scope** (no status-icon HUD in TF yet). |

### 3.3 `ground` row

`content/tactical-force/data/weapons/weapon_c4.json`: `{ "version": 1, "class": "weapon_c4", "ground": { origin, angles } }`, started with
`tf_dev_groundweapon_start c4 save`, hand-tuned with `tf_dev_groundweapon_id 32` / `_ofs` / `_ang` and `tf_dev_groundweapon_print save`, judged on
screenshots (standing view and close side view), approved by the human. The planted bomb (P15e, option A) reuses this row.

### 3.4 Assets (import only, `scripts\import-dev-assets.bat`, new all-or-nothing block "C4 (P15d)")

Env var `TF_C4_ADDON_DIR` (default `%USERPROFILE%\Downloads\this_cannot_be_god_until_you_relea`).

| Source | Destination | Hash |
|---|---|---|
| `%TF_C4_ADDON_DIR%\original drop\v_c4.mdl` | `models\weapons\c4\v_c4.mdl` | `f054d00cd6c48c148765409b91e2a51a2f327e46a6dd9991b31776031fd1ae89` |
| `%TF_C4_ADDON_DIR%\original drop\p_c4.mdl` | `models\weapons\c4\p_c4.mdl` | `f136be5df367c299048deef50aff270a51e865964606a28ca6b3c4c74e3350d6` |
| `%TF_C4_ADDON_DIR%\sounder\c4_click.wav` | `sound\weapons\c4_click.wav` (**the path the v_ model's events ask for**, as the MAC-10's baked sounds; not renamed, the model is not edited) | `35696b8eb458ffb92170859659614160b30de1f4b16b9bfcd4f4620e917dfbe9` |
| `%CS%\sound\weapons\c4_plant.wav` | `sound\weapons\c4\plant_c4.wav` | `982c6c1d931cf26c7eed1b0129cfa35cae0384d6f875f1b89519557093bbfe1b` |
| `%CS%\sound\weapons\c4_beep1.wav` … `c4_beep5.wav` | `sound\weapons\c4\beep1_c4.wav` … `beep5_c4.wav` | `afce45457f73331e116e6b1b6596d57e59d3bd40352c1b99284aec0166eacaa5`, `6a6d5a7b9eca859811e4917acb000a4a501c05611bd718f811a341f749fc63aa`, `15b482ced6391b0e369b14656cacf937a74cb345060d4376175a57bdb2bfaf0a`, `e1c253472c98c811978a7703c2f2dc9065ef7f9cdd8c43ff1fdd702435fbc480`, `d0081aac58745a11b809bc64bfd066a82bca10f9c98b882b739a3b0d60808de0` |
| `%CS%\sound\weapons\c4_disarm.wav` | `sound\weapons\c4\disarm_c4.wav` | `beec0d6971c4f266218e1839d87c63065b7fd6cbdc94846a1944dfee924e75bf` |
| `%CS%\sound\weapons\c4_disarmed.wav` | `sound\weapons\c4\disarmed_c4.wav` | `fc9ddd991c9bd10043d519d8d9a0d09c735183e06f4d8e654618dc0b4f3cdaad` |
| `%CS%\sound\weapons\c4_explode1.wav` | `sound\weapons\c4\explode_c4.wav` | `2eae6ca69fb20ee96a729ab481f2c45d926ad568f7398d4dbe8f28c1bc29b474` |
| `%CS%\sprites\640hud1.spr` | `sprites\weapons\c4\select_c4.spr` | `1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed` |
| `%CS%\sprites\640hud4.spr` | `sprites\weapons\c4\select-active_c4.spr` | `17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d` |
| `%CS%\sprites\ledglow.spr` | `sprites\weapons\c4\glow_c4.spr` (the planted bomb's blink, P15e) | `3ad8e2e3e1299f087d0fe244aa2e638f32d1bfad5445da0686ac5a55b010834e` |

The plant / beep / disarm / explode sounds and the glow sprite are used by P15e but imported here so the block is one unit. Hashes measured
2026-12-03 (`sha256sum`). Exit-code header comment and file count updated; no destination collides with an existing row (checked: no `c4` destination today).

## 4. Database / API / environment

Database: none. API: none. Env var for the import script: `TF_C4_ADDON_DIR` (optional, default above; read by `import-dev-assets.bat` only). No cvars.

## 5. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_dir/delta.lst` | `m_iId` 5 -> 6 bits at lines 24 and 282 (Q-D2). |
| fork | `game_shared/weapons/c4.{h,cpp}` | new context, constants (`WEAPON_C4 32`, `C4_V_MODEL`, `C4_P_MODEL`, `C4_PLANTED_MODEL`, `C4_HOLD_EXT`, `C4_WEIGHT_KG`, `C4_TRIGGER_MODES`, `C4_ARMING_TIME 3.0f`, anim enum, sound paths). |
| fork | `server/weapons/weapon_c4.{h,cpp}` | entity, precache (v_, p_, the click; P15e adds its own), D3-D5, Q-D3 named-map rule. |
| fork | `game_shared/weapons/tf_weapon_registry.{h,cpp}` | `WeaponClass::Equipment` + name "equipment"; the `c4` row. |
| fork | `game_shared/weapons/tf_player_anim.cpp`, `tf_muzzle_flash.cpp`, `client/tf_weapon_data.cpp`, crosshair / accuracy class switches | handle `Equipment` (hold = the weapon's ext, no reload pose, no flash, hidden crosshair, no profile). |
| fork | `game_shared/weapons/tf_back_weapon.cpp` | nothing (not primary); `kMaxId` stays 31 (back ids only). |
| fork | `server/player.cpp` | body 1 rule (D4); death drop of the C4 (D5). |
| fork | both CMake lists | new sources. |
| fork | `client/tf_weapons_selftest.cpp`, `client/tf_accuracy_selftest.cpp` | tests below. |
| fork | `TACTICAL_FORCE.md` | "C4 (P15d)". |
| hl | `content/tactical-force/data/weapons/weapon_c4.json` | ground row (3.3). |
| hl | `content/tactical-force/sprites/weapon_c4.txt` | D10. |
| hl | `content/tactical-force/tactical-force-cs.fgd` | D9 (CRLF). |
| hl | `scripts/import-dev-assets.bat` | block 3.4. |

## 6. Tests to define

| File | Test | Covers |
|---|---|---|
| `client/tf_weapons_selftest.cpp` | `TestC4` | registry row (code, class, id 32, HUD "C4", `Equipment`, `kSemiOnly`, p_ model path, weight 0, `lastShotAnim -1`, `holdExt "c4"`; `Resolve( "c4" )`, `Resolve( "weapon_c4" )`, `FindById( 32 )`); ItemInfo slot 4 / position 0 / no ammo / no clip; `WeaponClassName( Equipment ) == "equipment"`; asset macros; `tf_npc_weapon::SpecFor( 32 ) == nullptr`; `MuzzleFlashType` none; armoury `Find` has no C4 row. |
| same | `TestWeaponIdWidth` | every registry id < 64; the C4 id 32 survives the delta round trip as the engine would encode it (pure: `id & ((1 << 6) - 1) == id`); the back-weapon id rule still refuses ids > 31 (`kMaxId`). |
| same | `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource` | unchanged code; they now see `weapon_c4.json` (ground row present, no backWeapon row required for slot 4). |
| `client/tf_accuracy_selftest.cpp` | `TestWeaponSustained` (C4 case added) | `SustainedFor( WEAPON_C4 )` == defaults; the C4 has no accuracy profile. |
| `client/tf_player_anim_selftest.cpp` | `TestModelSequences` (C4 case) | `ref_aim_c4`, `crouch_aim_c4` resolve on terror.mdl (and sas.mdl when installed). |
| logged run (test build) | classic `fy_dust_c11` SP: `give c4` -> key 5 deploys (draw then idle), Fire -> the "bomb site" text; G drops it, the p_ model lies per the ground row (screenshots: standing view, close side view), pick-up works. Bomb defuse `de_dust2_cz` listen server: a Special Force player walks over a dropped C4 -> not picked; a Rebel picks it; the Rebel's third-person model shows the pack when the C4 is holstered (screenshot) and not when in hand; death drops it. |
| logged run | v_ model sequences by eye: 1 = draw, 3 = keypad with clicks heard (`sound/weapons/c4_click.wav`). |
| real-build smoke | `give c4` in SP, deploy, drop, pick up; listen server join; no `Host_Error`; delta widening causes no `delta` warnings in the log. |

**Existing tests that must change:** none removed; `TestWeaponSustained` and `TestModelSequences` gain rows.

## 7. Contract

```cpp
// game_shared/weapons/c4.h
#define WEAPON_C4            32      // Q-D2: the first id of the widened 6-bit m_iId
#define C4_V_MODEL           "models/weapons/c4/v_c4.mdl"
#define C4_P_MODEL           "models/weapons/c4/p_c4.mdl"
#define C4_PLANTED_MODEL     C4_P_MODEL               // Q-D1: no w_ model
#define C4_HOLD_EXT          "c4"
#define C4_WEIGHT_KG         0.0f
#define C4_TRIGGER_MODES     tf_trigger::kSemiOnly
#define C4_ARMING_TIME       3.0f                     // [RGD] weapons.h:860
#define C4_CLICK_SOUND       "weapons/c4_click.wav"
enum c4_anim_e { C4_IDLE = 0, C4_DRAW, C4_DROP, C4_ARM };	// by index (2.1)

class CC4WeaponContext : public CBaseWeaponContext
{
public:
	CC4WeaponContext( std::unique_ptr<IWeaponContextBackend> &&backend );
	int  iItemSlot() override { return 5; }
	bool GetItemInfo( ItemInfo *p ) const override;	// slot 4, position 0, no ammo, WEAPON_NOCLIP, weight 3
	bool Deploy() override;
	void PrimaryAttack() override;	// server: tf_bomb::PlantStep (P15e); stub text in P15d
	void WeaponIdle() override;
	float WeightKg() const override { return C4_WEIGHT_KG; }
};
// game_shared/weapons/tf_weapon_registry.h: enum class WeaponClass { ..., SubmachineGun, Equipment };
```

## 8. Risks

- R1 — the `delta.lst` widening changes the network format: a client and a server of different builds cannot play together (they never could across
  delta changes). Both builds ship together.
- R2 — server-decided planting (no client prediction of the arming start): a ping-long delay before the arm animation starts on remote clients. CS
  predicts; TF accepts the delay for a server-authoritative bomb.
- R3 — body 1 (the pack) and a back weapon both sit on the upper back: judged on screenshots; if they clash the human may drop the pack (D4) or
  shift the back rows when the carrier has the pack.

## 9. Done when

Builds clean; self-tests pass; the ground row and the carrier look approved from screenshots; logged runs and the real-build smoke pass; FGD, import
script, data file and TACTICAL_FORCE.md updated; PRs merged, tag, gitlink.
