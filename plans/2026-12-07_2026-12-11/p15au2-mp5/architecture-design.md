# P15au.2: the MP5 (CS MP5 Navy handling; 2-Round Burst and Full-Auto), loadout and armoury_entity: architecture design

- **Task:** P15au.2 (`plans/2026-12-07_2026-12-11/p15au2-mp5/`). Feature: F15au (the features.md entry is still to be added by the product-owner).
- **Depends on:** **P15au.1** (`CBasePlayerGun`, `tf_trigger::MakeBurst`, `BurstRounds()`). Builds on P13b (the MP7, which already carries the CS MP5 Navy
  numbers), P15p/P15u (named 11-animation set), P11f/P15v (chamber), P12o (Burst), P12e/P12p (armoury), P13l/P13p (data files, p_ as world model),
  P15aq.1 (loadout catalogue), P15as.3/.5 (knife, fy_/aim_ melee-only maps).
- **Branches:** fork `redplane/PrimeXT` `tf/p15au2-mp5` from the **latest `tf-base-N` tag when the work starts** (after P15au.1 is merged and tagged);
  PR into the fork's `master`, tag `tf-base-N+1`; hl `features/p15au2-mp5` bumps the gitlink and carries the content (FGD, data file, sprite txt,
  event script), the import-script lines and the plan. No engine change, no mainui change.
- **Status: READY after P15au.1** (updated 2026-12-10 with the human's answers, relayed by the coordinator): Q1 answered (the human's own p_ model),
  Q2 answered (the v_ model recompiled with sounds under `weapons/mp5/`), Q3 answered (the MP7 gets its own TF armoury item, interpretation in
  D11), Q4-Q7 defaults kept, the existing-test changes of section 8.2 not objected to (the developer lists them again at the plan gate). Still
  open, non-blocking: the two sound defaults of D12 (draw and retract sources) and the D11 reading of the human's Q3 sentence.
- **Author:** architect agent, 2026-12-10. No production code.

## 0. Decisions and open questions

| # | Point | Decision / default in this design | Who |
|---|---|---|---|
| D1 | Class name, asset code | Class **`weapon_mp5navy`**, asset code **`mp5`** (folders `models/weapons/mp5/`, `sound/weapons/mp5/`, `sprites/weapons/mp5/`; skins folder `build_mp5` = the code, so the import line is `call :skin mp5`), fire event `mp5`, wire token `mp5navy`, HUD and loadout name **"MP5"**. **Why not `weapon_mp5`:** `weapon_mp5` is Half-Life's MP5 (the 9mmAR) and is in the P11a tombstone list (`tf_map_filter.h`): it is refused at spawn and exported by the tombstone class, and its row count is pinned by self-tests. `weapon_mp5navy` is the Counter-Strike class name (so a CS map's `game_player_equip` key `weapon_mp5navy` and a placed `weapon_mp5navy` give the TF MP5 with no alias, as `weapon_knife` does since P15as), and the MP5N is a real variant with the retractable stock the human's model has. The data file is therefore `weapon_mp5navy.json` (the rule: the file name is the weapon class). | architect |
| D2 | Weapon id | `WEAPON_MP5NAVY 39`: the next free id of the 6-bit `m_iId` range after the knife's 38 (59-63 are test-build dev weapons). | architect |
| D3 | HUD position | Primary slot (`iSlot 0`), **position 16**. Positions 0-15 are all taken (0 dev primary and 13 meter are test-build only, but the test build needs them), and `MAX_WEAPON_POSITIONS` is 16. This task raises `MAX_WEAPON_POSITIONS` (client game code, `client/ammohistory.h`) from 16 to **32**; the server sends the position in a byte, so nothing else limits it. | architect |
| D4 | Fire modes | `ModeDef{ kFullAuto \| kBurst, kFullAuto, MP5_BURST_DEF }`: **born in Full-Auto** (the CS MP5 is automatic; the FAMAS and SG 552 precedent), T toggles Full-Auto <-> Burst (`NextSupported` skips the missing Semi), `ArmouryMode` gives Full-Auto. | architect (default; Q4) |
| D5 | Burst table | `MP5_BURST_DEF tf_trigger::MakeBurst( MP5_CYCLE_TIME, MP5_CYCLE_TIME, 0.55f, MP5_BURST_ROUNDS )` with `MP5_BURST_ROUNDS 2`: the 2nd round 0.075 s after the 1st (the cyclic rate, as a real MP5 2-round burst), `laterGap` unused with 2 rounds (must be > 0 for `IsValidBurst`), the next pull 0.55 s after the 1st round (the FAMAS / SG 552 burst cycle). | architect (default; Q5) |
| D6 | Handling numbers | The CS MP5 Navy values, the same ones the MP7 already cites ([RGD] ReGameDLL `wpn_mp5navy.cpp`, `weapons.h`, `weapontype.h`): magazine 30, damage 26, range modifier 0.84, distance 8192, cycle 0.075 s, reload 2.63 s (fallback only), CS weight 25, the `KickBack` tables, the Shots accuracy profile (`0.45 + k^2 / 220.1`, max 0.75). Not suppressed (unlike the MP7): tracer on, normal gun volume and bright flash, `EF_MUZZLEFLASH`. | architect (CS reference) |
| D7 | Ammo | The existing **`9mm`** type (id 24, MaxCarry 120, shared with the Glock 17). Default give 30, a new MP5 brings **90** reserve (3 magazines, as the MP7 and the MAC-10). A new bullet row `BULLET_PLAYER_9MM_MP5` (26 / 0.84 / 8192), appended, because the Glock's 9 mm row is 28 / 0.75. Shell `TF_AMMO_SHELL( "9mm" )`. | architect |
| D8 | Chamber, accuracy, RPM | `MP5_CHAMBER true` (30 + 1); sustained accuracy: the **defaults** (no `SetSustainedAccuracy`, no `SustainedFor` row; Burst drops 1 % per round, so 2 % per burst); rate of fire: none (0 / 0, the 0.075 s cycle). | CLAUDE.md rules |
| D9 | Weight | `MP5_WEIGHT_KG 3.4f` (HK MP5A3 / MP5N about 2.9 kg + a loaded 30-round magazine about 0.5 kg); the speed penalty comes from `tf_speed::PenaltyFromWeight` (real units, no CS 250-scale number). | architect (default; Q6) |
| D10 | Bots | `WEAPON_MP5NAVY` joins `BotClass::SubMachineGunner` in `tf_bot_loadout.cpp` (the self-test "every registry primary is in exactly one class" requires a class). | architect |
| D11 | Armoury items (the human's Q3 answer, 2026-12-10: "Change mp7 in armoury entity to weapon_mp7 instead of weapon_mp5") | **Reading:** CS item 0 (MP5 Navy) now gives the real MP5, and the MP7 keeps an armoury item of its own, presented as the MP7 (`weapon_mp7 [TF]`), no longer as the CS MP5. The armoury matches the map's `item` key as a plain integer (`armoury_entity.cpp` `atoi`, `tf_armoury::Find` exact match), so a **TF-only item number outside the CS range** works with no code beyond the table row. **Rows:** a new row `{ 0, "weapon_mp5navy", "MP5 Navy" }` **appended** (index 19, so `At( 0..18 )` keep their indices); the MP7's row (index 7) changes in place from item 0 to **item 100** (`tf_armoury::kTfItemBase = 100`, the first Tactical Force item number; the CS / ReGameDLL numbers end at 29, so 30-99 stay free for them), its `csName` becomes `"MP7"` (no CS counterpart; the field is what the `TFARMOURY` log prints). Item 1 (TMP) is **not** used: that would present the MP7 as a CS TMP, which is what the human asked to stop doing for the MP5. Consequences: a retail CS map's item-0 armoury (or one with no `item` key) now gives an MP5 instead of an MP7; an MP7 armoury exists only on maps made with the TF FGD (or with `tf_dev_armoury 100`). If the human meant something else (for example only the FGD label), the fix is one table row and one FGD line. | human (Q3), number by the architect |
| D12 | The v_ model's sounds (the human recompiled `v_mp5.mdl`, Q2 answered) | The model's event 5004 paths are `weapons/mp5/mp5_draw.wav`, `mp5_retract.wav`, `mp5_boltpull.wav`, `mp5_boltrelease.wav`, `mp5_clipout.wav`, `mp5_clipin.wav`. **Naming deviation, accepted:** they are `mp5_<role>.wav` inside the code folder, not the convention's `<role>_mp5.wav`; the import installs each file at the exact path the model asks for (the model wins, as the M4A1, P90 and MAC-10 baked paths). The MP7's `sound/weapons/mp5_clipout.wav`, `mp5_clipin.wav`, `mp5_slideback.wav` are a different folder and stay untouched. **Mapping** (package = `Downloads\mp5package\sound\weapons`): `mp5_boltpull.wav` <- package `mp5_boltpull.wav`; `mp5_boltrelease.wav` <- package `mp5_boltslap.wav` (the bolt slapped forward is the release); `mp5_clipout.wav` / `mp5_clipin.wav` <- the package files of the same names; **`mp5_draw.wav` <- `%CS%\sound\weapons\de_deploy.wav`** (Counter-Strike's generic weapon draw, already pinned in the script for the XM1014: SHA-256 `ee25642d...`; a second row to a different destination is allowed); **`mp5_retract.wav` <- package `mp5_safety.wav`** (the package's only other mechanical click; it plays at frame 20 of `draw_initial`, before the bolt pull at 53). Both are defaults the human can replace by naming a file. **A missing file breaks nothing:** the client plays a 5004 event by name, the engine fails to load it, prints one console warning and plays nothing; no crash, no `Host_Error`. | architect (defaults; the human may replace draw / retract) |
| D13 | The p_ model (Q1 answered) | The human's own **`build_mp5\p_mp5.mdl`** (QC: sequences `idle`, `idle_empty`; attachments 0 `flash`, 1 `bolt`, 2 `silencer_mount`, 3 `scope_mount`, 4-6 `target_view`). It is `MP5_P_MODEL` = `models/weapons/mp5/p_mp5.mdl`, installed only by `call :skin mp5` (which copies both `v_mp5.mdl` and `p_mp5.mdl`); **no third-party p_ fallback row**. It is the world model, the back weapon and the ground model. | human |
| D14 | Fire sound | The package's `mp5-1.wav` and `mp5-2.wav` are **byte-identical** (same SHA-256 `f2ee7ff0...`), so there is one fire sound, `weapons/mp5/mp5.wav`, and no random second sound (the `fire2` role is not used). | architect |
| Q4 (open, low) | Default mode | Full-Auto (D4). | human |
| Q5 (open, low) | Burst cycle | 0.55 s from the 1st round, the other TF bursts' value (D5). One constant. | human |
| Q6 (open, low) | Weight | 3.4 kg (D9). One constant. | human |
| Q7 (open, low) | HUD burst icon | The HUD shows **3** bullet icons for Burst whatever the rounds (`tf_trigger::BulletCount`), because 2 icons already mean Full-Auto. Kept as is. | human |

## 1. Goal

A player can choose the MP5 in the Primary slot, find it in armouries (CS item 0) and on the floor, and it handles exactly like the Counter-Strike MP5 Navy
with two fire modes, Full-Auto and a 2-round Burst, in single-player and multiplayer.

## 2. Behaviour (per value, with its source)

| Property | Value | Source |
|---|---|---|
| Slot / HUD | Primary, key 1, `iSlot 0`, `iPosition 16`, `iItemSlot() 1`, `ITEM_FLAG_SELECTONEMPTY`, `iWeight 25` | TF primary pattern; [RGD] `MP5NAVY_WEIGHT` |
| Magazine | 30 (+1 chambered after a reload with a round loaded) | [RGD] `weapontype.h` MP5NAVY_MAX_CLIP; P11f/P15v |
| Give / reserve | 30 / 90, ammo `9mm` (MaxCarry 120 shared with the Glock 17) | [RGD] default give; D7 |
| Cycle | 0.075 s Full-Auto (800 RPM); Burst: 2 rounds 0.075 s apart, next pull 0.55 s after the 1st | [RGD] `wpn_mp5navy.cpp:72,76`; D5 |
| Damage | 26, range modifier 0.84, distance 8192, one hit | [RGD] `weapons.h:596-597`, `wpn_mp5navy.cpp:123` |
| Spread | Shots profile `kMP5` = the MP7's `kMP7` numbers (air 0.2 x acc, ground 0.04 x acc; moving x1.5, ducking x0.5 TF extensions); burst rounds 2..n use `BurstRoundSpread()` (the 1st round's cone + its own sustained term) | [RGD] `wpn_mp5navy.cpp`; P10a; P12o |
| Recoil | `mp5::KickFor` = the MP7's CS `KickBack` tables (air / moving / ducking / standing); the 1st round of a pull kicks, later burst rounds do not (the base rule) | [RGD] `wpn_mp5navy.cpp:149-162` |
| Sustained accuracy | defaults: drop 1 % per round (each burst round counts), min 70 %, stable 1.5 s (1.2 s crouched) | CLAUDE.md |
| Fire modes | Full-Auto (default) and Burst (2); no Semi; T toggles | the human; D4 |
| Dry fire | one click per press, 0.2 s, `weapons/mp5/dryfire_mp5.wav` | the MP7 pattern |
| Animations | named 11-set (`kFromSet`, `SendNamedShootAnim`, `NamedWeaponIdle`), fallbacks only when the model cannot be read; `target_view` tilt automatic | P15p/P15u/P15r |
| Third person | hold extension `"mp5"` (terror.mdl `ref/crouch_*_mp5`), class `WeaponClass::SubmachineGun` | P13b/P14w |
| Muzzle | not suppressed: `NORMAL_GUN_VOLUME`, `BRIGHT_GUN_FLASH`, `EF_MUZZLEFLASH`, tracer on; occlusion flash radius 30 (the SMG / rifle row) | D6 |
| Shells | ejected (attachment 1), `TF_AMMO_SHELL( "9mm" )` | P11h |
| Speed | `tf_speed::PenaltyFromWeight( 3.4 kg )` | P14c, real units |
| Fire sound | `weapons/mp5/mp5.wav` (the package's `mp5-1.wav`; `mp5-2.wav` is the identical file, D14); model-played draw / bolt / magazine sounds under `weapons/mp5/mp5_<role>.wav` (D12) | CS; asset convention, model paths |

SP / MP: all of this is in the shared weapon context and the shared tables, so both rules classes get it unchanged; the loadout, armoury, drop and
back-weapon paths are already shared (P14z, P15aq.1).

## 3. Contract

### 3.1 `game_shared/weapons/mp5.h` (new; template `mp7.h` for the numbers, `sg552.h` for the burst)

```cpp
#define WEAPON_MP5NAVY		39
#define MP5_CODE		"mp5"
#define MP5_P_MODEL		TF_WEAPON_MODEL( MP5_CODE, "p" )	// the one source of the p_ model (Precache, Spawn, Deploy, PlayerWeaponModel, registry, ground, armoury)
#define MP5_HOLD_EXT		"mp5"
#define MP5_CLASSNAME		weapon_mp5navy
#define MP5_MAX_CLIP		30
#define MP5_DEFAULT_GIVE	30
#define MP5_DEFAULT_CARRY	90
#define MP5_AMMO		"9mm"
#define MP5_WEIGHT		25
#define MP5_CYCLE_TIME		0.075f
#define MP5_RELOAD_TIME		2.63f	// NPC / third-person fallback only
#define MP5_DRY_DELAY		0.2f
#define MP5_DAMAGE		26.0f
#define MP5_RANGE_MODIFIER	0.84f
#define MP5_DISTANCE		8192.0f
#define MP5_WEIGHT_KG		3.4f
#define MP5_CHAMBER		true
#define MP5_EJECTS_SHELLS	true
#define MP5_TRACER		true
#define MP5_BURST_ROUNDS	2	// [human] 2026-12-10: a 2-round burst (CBasePlayerGun::BurstRounds; the default is 3)
#define MP5_BURST_DEF		tf_trigger::MakeBurst( MP5_CYCLE_TIME, MP5_CYCLE_TIME, 0.55f, MP5_BURST_ROUNDS )
#define MP5_TRIGGER_MODES	tf_trigger::ModeDef{ tf_trigger::kFullAuto | tf_trigger::kBurst, tf_trigger::kFullAuto, MP5_BURST_DEF }
static_assert( tf_trigger::IsValidDef( MP5_TRIGGER_MODES ), "P15au.2: the MP5 mode table is valid" );
static_assert( tf_trigger::BurstRoundsOf( MP5_TRIGGER_MODES ) == 2, "P15au.2: the MP5 fires 2 rounds per burst" );
#define MP5_NAMED_ANIMS		true
#define MP5_LAST_SHOT_ANIM	-1
// fallback animation lengths (used only when the model cannot be read), from the human's v_mp5.qc frame counts and fps
#define MP5_SHOOT_ANIM_TIME, MP5_DRAW_ANIM_TIME, MP5_DRAW_INITIAL_ANIM_TIME, MP5_RELOAD_ANIM_TIME, MP5_RELOAD_EMPTY_ANIM_TIME, MP5_HOLSTER_ANIM_TIME

namespace mp5 { kKickAir, kKickMove, kKickDuck, kKickStand (the CS MP5 Navy tables); const tf_recoil::CsKickParams &KickFor( bool onGround, bool ducking, float speed2D ); }

class CMP5WeaponContext : public CBasePlayerGun
{
public:
	CMP5WeaponContext() = delete;
	CMP5WeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// CBasePlayerGun( layer, MP5_CHAMBER, MP5_EJECTS_SHELLS, MP5_TRIGGER_MODES ); m_iDefaultAmmo, m_iId, the fire event
	int iItemSlot() override { return 1; }
	int GetItemInfo( ItemInfo *p ) const override;		// section 2 (slot 0, position 16, 9mm, MaxClip 30)
	bool Deploy() override;					// DefaultDeploy( v_mp5, MP5_P_MODEL, kFromSet, MP5_HOLD_EXT )
	const char *PlayerWeaponModel() const override { return MP5_P_MODEL; }
	void PrimaryAttack() override;				// dry click, or FireRound( true ); in Burst then StartBurst()
	void FireBurstRound() override;				// round 2 of a burst: FireRound( false )
	void SecondaryAttack() override {}
	void Reload() override;					// DefaultReload( MP5_MAX_CLIP, kFromSet, MP5_RELOAD_TIME )
	void WeaponIdle() override;				// ResetEmptySound(); NamedWeaponIdle()
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;
	const char *EmptySound() const override;		// TF_WEAPON_SOUND( MP5_CODE, "dryfire" )
	float WeightKg() const override { return MP5_WEIGHT_KG; }
	void WriteNetExtra( WeaponNetExtra &out ) const override { out.iuser3 = m_iKickDirection; }
	void ReadNetExtra( const WeaponNetExtra &in ) override { m_iKickDirection = in.iuser3; }
	int m_iKickDirection;
	uint16_t m_usFireMP5;
private:
	void FireRound( bool first );	// the SG 552 pattern: first = ConsumeShotSpread( ModeForTrigger(...)) + kick; !first = BurstRoundSpread(), no kick
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CMP5WeaponContext> { static constexpr int32_t value = WEAPON_MP5NAVY; };
```

`FireRound` follows `CSG552WeaponContext::FireRound` exactly (one round, `SendNamedShootAnim( m_iClip == 0 )`, `FireBullets( 1, ..., MP5_DISTANCE,
spread, BULLET_PLAYER_9MM_MP5, seed )`, `NoteShotResult`, the fire event with `bparam1` = last round, `m_flNextPrimaryAttack =
GetNextPrimaryAttackDelay( MP5_CYCLE_TIME )`, then in Burst `StartBurst()` last so the 0.55 s burst cycle wins). The `TFSHOT` log lines match the MP7's.

### 3.2 Server, client, tables

| Where | Contract |
|---|---|
| `server/weapons/weapon_mp5navy.{h,cpp}` (new) | `class CMP5Navy : public CBasePlayerWeapon` (`Spawn`, `Precache`), `LINK_ENTITY_TO_CLASS( weapon_mp5navy, CMP5Navy )`; precaches the v_ and p_ models, the fire sound (`weapons/mp5/mp5.wav`), the dry-fire sound, the shell, the event; **no `w_` model** (Spawn sets `MP5_P_MODEL`) |
| `server/weapons.cpp` | `UTIL_PrecacheOtherWeapon( "weapon_mp5navy" )` next to the MP7 |
| `client/weapon_predicting_context.cpp` | `case WEAPON_MP5NAVY:` creates `CMP5WeaponContext` |
| `client/events/mp5_fire_event.{h,cpp}` (new), `client/events/game_event_manager.{h,cpp}` | `CMP5FireEvent` (template `CMP7FireEvent` without the suppressor: muzzle flash light, tracer, the `weapons/mp5/mp5.wav` sound, shell `9mm`); `RegisterMP5Events()` hooks `TF_WEAPON_EVENT( "mp5" )` |
| `game_shared/item_info.h` | `BULLET_PLAYER_9MM_MP5` **appended** at the end of `Bullet` |
| `game_shared/weapons/tf_ballistics.cpp` | `{ BULLET_PLAYER_9MM_MP5, MP5_DAMAGE, MP5_RANGE_MODIFIER, MP5_DISTANCE, "MP5 9mm" }` |
| `game_shared/weapons/tf_accuracy.cpp` | `constexpr Profile kMP5` (the `kMP7` numbers, name `"MP5"`), row `{ WEAPON_MP5NAVY, &kMP5 }`; no `SustainedFor` row |
| `game_shared/weapons/tf_carry.cpp` | `{ WEAPON_MP5NAVY, MP5_DEFAULT_CARRY }` |
| `game_shared/weapons/tf_weapon_registry.cpp` | `{ MP5_CODE, "weapon_mp5navy", WEAPON_MP5NAVY, "MP5", MP5_TRIGGER_MODES, WeaponClass::SubmachineGun, MP5_P_MODEL, MP5_WEIGHT_KG, MP5_LAST_SHOT_ANIM, MP5_HOLD_EXT, MP5_NAMED_ANIMS }` |
| `game_shared/tf_loadout_choice.cpp` | `{ "weapon_mp5navy", "mp5navy", Slot::Primary, "MP5" }` (alphabetical, before the MP7) |
| `game_shared/weapons/tf_armoury.{h,cpp}` | `constexpr int kTfItemBase = 100;` (header, with a comment: item numbers below it are CS / ReGameDLL numbers, from it Tactical Force items); MP7 row (index 7): item 0 -> **`kTfItemBase` (100)**, csName `"MP7"`, comment `P15au.2: a TF item (the human, 2026-12-10)`; new last row `{ 0, "weapon_mp5navy", "MP5 Navy" }` with the `[RGD] weapons.h:81 ARMOURY_MP5NAVY = 0` comment; `#include "weapons/mp5.h"`; the header's numbering comment updated (0 MP5 Navy -> MP5, 100 -> MP7). `kTrackedItems` stays 32: it only sizes the per-item tally of **removed** armouries, and a kept item 100 is never tallied there (D11) |
| `server/entities/armoury_entity.cpp` | the header comment's item list (`0 -> weapon_mp5navy`, `100 -> weapon_mp7`; item 1 stays the unmapped CS TMP, removed at map load) |
| `game_shared/bot/tf_bot_loadout.cpp` | `{ WEAPON_MP5NAVY, BotClass::SubMachineGunner }` |
| `game_shared/weapons/tf_occlusion.cpp` | `case 39:` in the SMG / assault-rifle flash row (30) |
| `game_shared/weapons/mp7.h` | header comment: no longer the weapon of the armoury's CS item 0; it is armoury item 100, a TF item (D11) |
| `client/ammohistory.h` | `MAX_WEAPON_POSITIONS 32` (D3), comment updated; `scout.cpp` comment "the last free Primary position" updated |
| `game_shared/npc/tf_npc_weapon.cpp` | **no row** (NPCs with the MP5 are out of scope) |

### 3.3 Content and assets (hl repo; third-party files never committed)

| File | Change |
|---|---|
| `content/tactical-force/data/weapons/weapon_mp5navy.json` (new, committed) | `{ "version": 1, "class": "weapon_mp5navy", "backWeapon": { "slots": [ { "slot": 0, ... } ] }, "ground": { ... } }`: started with `tf_dev_backweapon_start mp5` / `tf_dev_groundweapon_start mp5 save`, hand-tuned with `tf_dev_backweapon_*` / `tf_dev_groundweapon_*` and judged on screenshots (back: right side and behind-right, standing; ground: standing view and close side view). Tuned on the human's `p_mp5.mdl` (D13). |
| `content/tactical-force/sprites/weapon_mp5navy.txt` (new, committed) | the `weapon_mp7.txt` layout: `weapons/mp5/select_mp5` and `select-active_mp5` cell `0 180 170 45` (the CS MP5 icon of `640hud1` / `640hud4`), ammo `ammo/9mm/hud_9mm 48 72 24 24` (as the Glock 17), crosshair rows |
| `content/tactical-force/events/mp5.sc` (new, committed) | the one-line event script (the `mp7.sc` comment). Half-Life's `valve/events/mp5.sc` has the same name; the mod folder's file wins and no Half-Life handler hooks that name since P11a, so the name is free |
| `content/tactical-force/tactical-force-cs.fgd` | armoury `item(choices)` list: `0: "weapon_mp5navy (CS MP5 Navy) [TF]"`, and a new last choice `100: "weapon_mp7 [TF]"` (no CS name: a Tactical Force item; after `29:`); 1 stays `"weapon_tmp"`; header comment (lines 3-5): Items 0 MP5, 2 FN P90, ..., 29 Colt Python and the Tactical Force item 100 HK MP7 are kept on a map; `game_player_equip`: the `weapon_mp5navy` key label becomes `"Give MP5 [TF]"`. **Keep CRLF** (the working tree is CRLF, git stores LF: `i/lf w/crlf`; edit without changing line endings). |
| `scripts/import-dev-assets.bat` | a new **all-or-nothing MP5 block** after the MP7 block (every source checked for existence and SHA-256 first, then copied). Sources and pins (package = `%TF_MP5_PACKAGE_DIR%`): `mp5-1.wav` (`f2ee7ff08b05aefe0906834b0ab7666f39404da8da2ec1bf0746c1fb7655e233`) -> `sound\weapons\mp5\mp5.wav`; `mp5_boltpull.wav` (`074849452fdfac9c59b9fbf0172d1b033903f42b2736f5155c4b0babc8af6671`) -> `sound\weapons\mp5\mp5_boltpull.wav`; `mp5_boltslap.wav` (`48dc0c888572f5fe170f9cf3aaa9f21eaf283a7d8b9f42e94faa36de023b55ce`) -> `sound\weapons\mp5\mp5_boltrelease.wav`; `mp5_clipout.wav` (`761fdb5d17037a10ed6ba20e77545d2301d9731eb2fc9300fcac7eb328ed4ce6`) -> `sound\weapons\mp5\mp5_clipout.wav`; `mp5_clipin.wav` (`389834d96ca2ba9463ecb736e089c51b0097bfd1ec3ca8c2f6933e8d9ec1d5e8`) -> `sound\weapons\mp5\mp5_clipin.wav`; `mp5_safety.wav` (`a75692ac253de5e73a80041df152b326fa60b875503fe2d38888ab1196651e0e`) -> `sound\weapons\mp5\mp5_retract.wav`; `%CS%\sound\weapons\de_deploy.wav` (pinned as in the XM1014 block) -> `sound\weapons\mp5\mp5_draw.wav`; `%CS%\sound\weapons\dryfire_rifle.wav` -> `sound\weapons\mp5\dryfire_mp5.wav`; `%CS%\sprites\640hud1.spr` -> `sprites\weapons\mp5\select_mp5.spr`; `%CS%\sprites\640hud4.spr` -> `sprites\weapons\mp5\select-active_mp5.spr` (10 files; the block comment states that the `mp5_<role>.wav` names follow the model's baked paths, D12). **No model row**: one line `call :skin mp5` in the skins list at the end copies the human's `build_mp5\v_mp5.mdl` and `p_mp5.mdl` (D13). The header's file totals (all N files copied, the per-weapon counts) are updated. The 9 mm HUD icon and shell are installed by the Glock 17 block already. |
| `game/primext/TACTICAL_FORCE.md` | the MP5 paragraph (values, modes, armoury item 0, the MP7 on TF item 100, the sound-path deviation), the weapon list |

## 4. Environment variables

| Name | Purpose | Required | Default | Example | Read by | Validation |
|---|---|---|---|---|---|---|
| `TF_MP5_PACKAGE_DIR` | the MP5 sound download (its `sound\weapons\` folder) | optional | `%USERPROFILE%\Downloads\mp5package` | `C:\Users\<user>\Downloads\mp5package` | `scripts\import-dev-assets.bat` | each file's SHA-256 is pinned; a missing or different file skips the whole MP5 sound block with one message and exit code 7 / 6 (the existing rules); the models do not depend on it (`call :skin mp5`) |

No game cvar, no secret. Evidence runs keep `TF_LOADOUT_DIR` (scratch) and `TF_EXPECT_KIND=test`, as always.

## 5. Database / API

- **Database changes:** none. **API changes:** none (no new network message; the MP5 uses the existing `weapon_data_t` fields: `iuser3` kick direction,
  `m_iWeaponState` mode / latch / burst left, `m_flPumpTime` burst timer, `m_fNextAimBonus` burst spread).

## 6. Files to create / change (summary)

Fork (`game/primext`): `game_shared/weapons/mp5.{h,cpp}` (new), `server/weapons/weapon_mp5navy.{h,cpp}` (new), `client/events/mp5_fire_event.{h,cpp}` (new),
`client/events/game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp`, `client/ammohistory.h`, `game_shared/item_info.h`,
`game_shared/weapons/{tf_ballistics,tf_accuracy,tf_carry,tf_weapon_registry,tf_armoury,tf_occlusion,scout,mp7}.*`, `game_shared/tf_loadout_choice.cpp`,
`game_shared/bot/tf_bot_loadout.cpp`, `server/weapons.cpp`, `server/entities/armoury_entity.cpp`, the self-test files of section 8, `TACTICAL_FORCE.md`.
hl: `content/tactical-force/{data/weapons/weapon_mp5navy.json, sprites/weapon_mp5navy.txt, events/mp5.sc, tactical-force-cs.fgd}`,
`scripts/import-dev-assets.bat`, this plan and its evidence.

## 7. Single-player / multiplayer

Every rule here is shared code (the weapon context, the tables, the loadout server, the armoury touch rule). The evidence covers both, including the
multi-item cases: dropping the MP5 while a secondary and the knife are carried selects the next best weapon in SP and in MP; picking an armoury MP5
while carrying another primary follows the slot rule in both.

## 8. Tests

### 8.1 New self-tests (test build)

| Test (file) | Covers |
|---|---|
| `TestMP5` (`client/tf_weapons_selftest.cpp`, the per-weapon block pattern of P13b / P15q) | constants (30, 26, 0.84, 8192, 0.075, 9mm, chamber, ejects, tracer); registry row (`mp5` / `weapon_mp5navy` / id 39 / "MP5" / SubmachineGun / modes `kFullAuto\|kBurst` / default Full-Auto / burst 2 / named anims / p_ model); `Resolve( "mp5" )`, `Resolve( "weapon_mp5navy" )` -> the MP5 row and **not** the MP7's; bullet row 26 / 0.84 / 8192; carry 90; ammo `9mm` MaxCarry 120; accuracy profile `kMP5` present and equal to `kMP7`'s numbers; `GetItemInfo` slot 0 / position 16 / MaxClip 30 / weight 25; `iPosition < MAX_WEAPON_POSITIONS`; armoury `Find( 0 )` -> `weapon_mp5navy`, csName "MP5 Navy", `At( 19 )`, `ModelFor` == `MP5_P_MODEL`; `ArmouryMode( MP5_TRIGGER_MODES ) == kFullAuto`; `Find( 100 )` -> `weapon_mp7` (csName "MP7", `At( 7 )`), `tf_armoury::kTfItemBase == 100` |
| `TestMP5Burst` (`client/tf_trigger_selftest.cpp`, the FAMAS / SG 552 burst simulation pattern) | `CMP5WeaponContext::BurstRounds() == 2`; `NextSupported` Full-Auto -> Burst -> Full-Auto (never Semi); one pull in Burst fires exactly 2 rounds (clip 30 -> 28), `TFBURST start left=1`, the 2nd round 0.075 s after the 1st, the next pull refused before 0.55 s and allowed after; a pull with 1 round left fires 1 round and ends the burst `EndEmpty`; sustained drop 1 % per round (2 points after one burst); Full-Auto held fires every 0.075 s; a reload with 5 rounds gives 31, from 0 gives 30 |
| `TestMigratedModelsComplete` (`client/tf_weapon_anim_selftest.cpp`) | the installed `v_mp5.mdl` has the 11 named sequences (routine: the MP5 joins its list) |
| `TestWeaponDataFiles`, `TestBackWeapon`, `TestBackPenetration`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestLoadoutCatalogueCoversRegistry` | pass with the MP5 row (no edit beyond the routine lists, section 8.2) |
| `TestGunBase` (P15au.1) | the MP5 is a gun with `BurstRounds() == 2` (one added line) |

### 8.2 Existing tests that must change (the human did not object, 2026-12-10; the developer re-lists them at the implementation-plan gate)

Non-routine (they encode earlier decisions):

| File:line (today) | Today | After | Why |
|---|---|---|---|
| `client/tf_weapons_selftest.cpp:1123` | `Resolve( "mp5navy" ) == NULL && Resolve( "weapon_mp5navy" ) == NULL && Resolve( "mp5" ) == NULL` "no mp5navy alias (OQ-M1)" | `Resolve( "weapon_mp5navy" )` and `Resolve( "mp5" )` give the **MP5** row (not the MP7's); `Resolve( "mp5navy" )` follows `Resolve`'s rule for a token | the real MP5 now owns these names (P13b's OQ-M1 said the MP7 must not take them) |
| `client/tf_weapons_selftest.cpp:1166-1172` | `Find( 0 )` -> `weapon_mp7`, MP5 Navy, `At( 7 )`; `Find( 1 ) == NULL` | `Find( 100 )` -> `weapon_mp7`, csName MP7, `At( 7 )`; `Find( 0 )` is the MP5's (checked in `TestMP5`); `Find( 1 ) == NULL` stays | D11 |
| `client/tf_weapons_selftest.cpp:1007, 1254, 1342, 2064` | `Find( 1 ) == NULL` as the unmapped-item probe | **no change** (item 1 stays unmapped with D11); listed only because the first design moved them | - |

Routine (every new weapon updates them; listed for completeness):

| File:line | Change |
|---|---|
| `client/tf_weapons_selftest.cpp:943` | `tf_armoury::Count() == 19` -> `20` |
| `client/tf_weapons_selftest.cpp:2786-2817` `TestChamberRule` | the MP5 context joins `all[]` (count = registry count); `noChamber` stays 11 |
| `client/tf_loadout_selftest.cpp:79-80, 294` | catalogue 20 -> 21 rows, Primary 14 -> 15 ("All 21, Primary 15") |
| `client/tf_bot_selftest.cpp:1044` | "Sub-machine gunner = MP7, P90, MAC-10" gains the MP5 |
| `client/tf_weapon_anim_selftest.cpp` `TestMigratedModelsComplete` | the MP5 joins the named-set list |
| any per-registry context list in `tf_trigger_selftest.cpp` / `tf_weapons_selftest.cpp` that asserts "one context per registry weapon" | the MP5 joins it |
| `client/tf_npc_selftest.cpp:951` (code -> hold extension list), `client/tf_player_anim_selftest.cpp:321` (per-weapon reload / hold list), if they assert registry coverage | the row `{ "mp5", "mp5" }` / `{ "MP5", "mp5", MP5_RELOAD_TIME }` is added |

### 8.3 Evidence (test build in the worktree's dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat` 1600x900, no mouse capture)

1. `scripts\import-dev-assets.bat` into the worktree dist: the MP5 block copies its 10 files, `skin mp5: v_mp5.mdl copied` and `skin mp5: p_mp5.mdl copied`; the MP7's `sound\weapons\mp5_clip*.wav` are unchanged (same hashes before and after).
2. Self-tests green (the totals and the `TestMP5`, `TestMP5Burst`, `TestGunBase` lines).
3. **SP** `de_dust2_cz` (not fy_/aim_, so the loadout applies) with a scratch profile whose Primary is `mp5navy`: spawn holding the MP5 (`draw_initial`
   on the first draw); screenshots: first person idle, a tilted frame during reload, third person. Fire Full-Auto (held): `TFSHOT` every 0.075 s;
   T -> Burst (`TFTRIGGER` switch), three pulls: three `TFBURST start ... left=1` and 6 rounds; T -> Full-Auto. Reload with rounds left -> 31,
   from empty -> 30 (`TFRELOAD` lines). Drop (G) with the HK USP and the knife carried: the USP is selected; pick the MP5 up again (mode kept).
4. **MP** `+maxplayers 4` with a second client and bots: the same sequence on the listen host, and the second client sees the third-person model,
   the back weapon (MP5 holstered, USP in hand) and the dropped MP5 on the ground; a bot of the SMG class carries an MP5 at least once
   (`tf_bot` log or `tf_test_give` to a bot).
5. **Armoury:** `fy_dust_c11` (melee-only spawn; armouries stay) or `tf_dev_armoury 0`: touching an item-0 armoury gives the MP5 in Full-Auto, SP and MP;
   `tf_dev_armoury 100` gives the MP7 (D11); `tf_dev_armoury 1` is still removed (TMP, not a TF item). During the reloads of step 3 the console
   shows no `S_LoadSound` warning for `weapons/mp5/*`.
6. **Screenshots for the human:** back weapon (right side and behind-right, standing) and ground (standing view and close side view), tuned rows saved
   in `weapon_mp5navy.json`.
7. Real-build smoke: SP and MP map load, spawn with the MP5 from the scratch profile, fire, no `Host_Error`.

## 9. Done when

- The MP5 is chosen from the loadout, given at spawn, found in item-0 armouries, dropped / picked / carried on the back, and fires Full-Auto and 2-round
  Burst with the CS MP5 Navy numbers in SP and MP; the MP7 is on the TF armoury item 100 (D11).
- Every self-test passes (new ones included; the changed ones as confirmed); x64 test and real builds succeed; the evidence of 8.3 is in
  `p15au2-mp5/evidence/`; no `Host_Error`.
- FGD (CRLF kept), data file, sprite txt, event script and import lines are in the hl PR; no third-party file is committed.
- Fork PR merged and tagged, hl gitlink bumped; `TACTICAL_FORCE.md` updated; CLAUDE.md weapon rules met (named set, chamber, sustained accuracy
  defaults, catalogue row, FGD, back and ground rows, `call :skin`, no `w_` model, real-unit speed).

## 10. Amendment 2026-12-10 (the human): asset codes `mp5-navy` and `mp-7`

Overrides D1's asset code and the earlier "exception" idea. **MP5:** asset code `mp5-navy` (`MP5_CODE`), class `weapon_mp5navy` (the registry rule "classname = weapon_ + code without hyphens" holds, so no test exception). Paths: `models/weapons/mp5-navy/{v,p}_mp5-navy.mdl`, `sound/weapons/mp5-navy/mp5-navy.wav` and `dryfire_mp5-navy.wav`, `sprites/weapons/mp5-navy/{select,select-active}_mp5-navy.spr`, import `call :skin mp5-navy mp5` (the skins folder stays `build_mp5`). The fire event stays `events/mp5.sc` (events are named after the class, as `sg552`). The six sounds baked into the compiled v_ model keep `sound/weapons/mp5/mp5_<role>.wav` (D12) until the human recompiles the model with `weapons/mp5-navy/` paths. **MP7:** asset code `mp7` -> `mp-7` (`MP7_CODE`; class `weapon_mp7`, wire token `mp7` and event `mp7` unchanged): models, sounds, sprites under `mp-7`, `call :skin mp-7 mp7`; the MP7 model's own baked paths (`weapons/mp5_clipout.wav`, `mp5_clipin.wav`, `mp5_slideback.wav`) are not touched. Existing self-tests that name the MP7 code or its paths (`FindByCode( "mp7" )`, `Resolve( "mp7" )`, the asset-name checks, the NPC / anim code lists, the spawner) change to `mp-7` (consequence of the rename, human-decided).

## 11. Amendment 2026-12-10 (the human): a Semi mode

Supersedes D4 and the "no Semi" lines of sections 2 and 8: `MP5_TRIGGER_MODES = ModeDef{ kSemi | kFullAuto | kBurst, kFullAuto, MP5_BURST_DEF }`, still born in Full-Auto (an armoury MP5 gives Full-Auto, `ArmouryMode` prefers Full-Auto). The T cycle is the shared `tf_trigger::NextSupported` order, the same as the FAMAS G2 and SG 552: Semi -> Full-Auto -> Burst -> Semi (from Full-Auto: Burst, then Semi, then Full-Auto). Semi fires one round per pull (the latched trigger), the 0.075 s cycle applies. Tests: `TestMP5`, `TestMP5Burst` (Semi simulation, the cycle), the registry mode-table rows. Out of scope item "a Semi mode" no longer applies.
