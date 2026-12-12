# P15az.5: CBasePlayerShield and the ballistic shield in the Primary slot: architecture design

- **Task:** P15az.5 (`plans/2026-12-07_2026-12-11/p15az5-ballistic-shield/`). Feature F15az.5 (items 5 and 6 of the human's request of 2026-12-11; the damage
  part of item 5 is P15az.6).
- **Depends on:** P15az.4 (the gun state leaves `CBaseWeaponContext`, so the shield carries none). It can be built on P15au.1's tree if P15az.4 slips (the
  shield would then carry the unused gun fields like the knife does today); the order P15az.4 -> P15az.5 is the plan.
- **Branches:** fork `tf/p15az5-ballistic-shield` from the latest `tf-base-N`; hl `features/p15az5-ballistic-shield` (gitlink, content, FGD, import script,
  TACTICAL_FORCE.md, plan).
- **Status: READY.** The human approved the existing self-test changes of section 8.2 and the shield animation set convention of section 9 on
  2026-12-11 (answers to questions 1 and 3). The P15az.5 developer applies the section 9 text to `CLAUDE.md` and the three agent wiring blocks (kept
  identical) in the hl PR.
- **Author:** architect agent, 2026-12-11. No production code.

## 0. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | Where `CBasePlayerShield` sits | A weapon **context** deriving from `CBaseWeaponContext` (`game_shared/weapons/tf_shield_weapon.{h,cpp}`), the sibling of `CBasePlayerGun`, `CPlayerBaseMelee`, `CGrenadeWeaponContext`. The ballistic shield is `CBallisticShieldWeaponContext : CBasePlayerShield` plus a thin server entity `CBallisticShield : CBasePlayerWeapon`. | Same two-layer rule as the gun (P15az.4 D1): behaviour in the context, predicted by the client. |
| D2 | Class, code, id | Class `weapon_ballisticshield`, asset code `ballistic-shield` (the skins folder `build_ballistic-shield` and the model names already use it), weapon id **43** (the next free id after the Galil's 42), Primary slot `iSlot 0`, `iPosition 19` (the next free primary position after the Galil's 18), wire token `ballisticshield` (15 characters), display name "Ballistic Shield". | Conventions of the registry and the loadout catalogue; `weapon_shield` is left free for a later generic name. |
| D3 | Registry class | New `tf_weapon_registry::WeaponClass::Shield` (appended, value 10), name `"shield"`. `HidesCrosshair( Shield )` true; no accuracy profile, no NPC use, no bullet, no ammo row. | A shield is neither a gun, nor melee, nor equipment (the C4 class has C4-specific uses). |
| D4 | Animation set | **The shield animation set** (new, the 5th set): the v_ model holds `idle`, `draw`, `holster` (required for every shield) and `bash` (required when the shield is bashable; the human's model has it as a copy of idle and it is never played for a non-bashable shield). Found by name, never by index. Registry column `shieldAnims` (`<W>_SHIELD_ANIMS true`; the other four set columns false), `DefaultDeploy` takes `tf_weapon_anim::kFromShieldSet`, fallback lengths `FallbackShieldAnimLength` (used only when the model cannot be read), `TestShieldModelsComplete` fails if the installed v_ misses a required role. The p_ model has `idle` only (no empty pose). | The human's v_ has exactly idle / draw / bash / holster (qc and compile log in the skins folder); no existing set fits (no shoot, no reload, no empty variants). Mirrors the melee set's rules. |
| D5 | Hold | `<W>_HOLD_EXT "shielded"`: terror.mdl and sas.mdl both have `ref_aim_shielded` / `crouch_aim_shielded` (checked in the installed models); no reload pose. The p_ model is built on the CS Bip01 chain with a `shield` bone under `Bip01 L Hand` (the skins folder's make_p script), so the engine's bone merge puts it on the left hand. | |
| D6 | Attack keys | `PrimaryAttack`: bashable -> `Bash()` (a virtual hook, empty in the base: the bash damage is a later shield's task); not bashable -> nothing. `SecondaryAttack`, `Reload`: nothing. `PlaysEmptySound()` false (never a dry click). The P15aq.3 weapon-used latch still counts the press (its rule: a press counts even when the weapon refuses it). | The human: "The ballistic shield cannot bash". No dry click: a shield has no trigger. |
| D7 | Damage reduction value | `CBasePlayerShield::DamageReduction()` returns the constructor value (`BALLISTICSHIELD_DAMAGE_REDUCTION 80`); also on the registry? No: one source, the context (P15az.6 reads it from the carried shield's context). | The human: "The number 80 is stored in a property of CBasePlayerShield". |
| D8 | Weight | `BALLISTICSHIELD_WEIGHT_KG 8.0f` (a level IIIA hand-held ballistic shield with a viewing window weighs about 7 to 9 kg); the penalty comes from `tf_speed::PenaltyFromWeight` while it is held. | Real-unit rule; no human number given, a defensible real value. |
| D9 | Chamber / accuracy / rate of fire rules | Exempt (no magazine, never fires): `BALLISTICSHIELD_CHAMBER false`; no `SetSustainedAccuracy`, no `SetRateOfFireRange` (they are gun-only after P15az.4). `iMaxClip` -1 (`WEAPON_NOCLIP`), no ammo. | As the melee exemption (CLAUDE.md "New melee weapon"). |
| D10 | Droppable | The Primary slot's rule (droppable), `DropOverride` = `SlotRule`. | "equip the shield like a primary weapon". |
| D11 | Armoury item | CS item 19 = ReGameDLL `ARMOURY_SHIELD`; label `weapon_ballisticshield (CS Tactical Shield) [TF]`. | The FGD rule (the weapon's CS item index). |
| D12 | Bots | Never rolled (`tf_bot_loadout` has no row for it), never picked up (the bot pick-up check skips `WeaponClass::Shield`). | A bot with only a shield in hand would not fight; bot shield use is out of scope. |
| D13 | Sounds and HUD icon | No fire sound. Draw / holster sounds only if the model has events (it has none: silent, like the CS shield deploy has its own sound we do not copy now). HUD selection icons: from the Counter-Strike sheet named by CS `sprites/weapon_shieldgun.txt`, copied by `:row` lines with hash pins into `sprites/weapons/ballistic-shield/{select,select-active}_ballistic-shield.spr`; if the developer cannot find that sheet in the CS install, no icon (the name only, as the HUD does for a weapon without a sprite) and a note in the PR. | Conventions for weapon assets; no new third-party download. |

## 1. Goal

A new weapon kind, the shield, with `CBasePlayerShield` (damage reduction, bashable) as its base and the ballistic shield as the first one, fully wired
as a Primary-slot weapon (models, animation set, back, ground, loadout, armoury, FGD, HUD, self-tests) in SP and MP.

## 2. Database / API / environment

Database: none. API: none. Network: none new (the weapon id fits the 6-bit `m_iId` and the back-weapon id fields: 43 <= 63). Environment variables: none.

## 3. Contract

### 3.1 `game_shared/weapons/tf_shield_weapon.h` (new)

```cpp
// P15az.5: the base of every shield. A shield is carried in the Primary slot, held in front of the player or carried on his back, and reduces damage
// (P15az.6). It is not a gun: no magazine, no ammo, no chamber, no accuracy, no rate of fire, a single trigger mode.
class CBasePlayerShield : public CBaseWeaponContext
{
public:
	CBasePlayerShield() = delete;
	CBasePlayerShield( std::unique_ptr<IWeaponLayer> &&layer, int damageReduction, bool bashable );
	CBasePlayerShield *AsShield() override { return this; }
	const CBasePlayerShield *AsShield() const override { return this; }

	int DamageReduction() const { return m_iDamageReduction; }	// whole damage points taken off a hit the shield stops (0..1000, clamped by the constructor)
	bool IsBashable() const { return m_fBashable; }

	void PrimaryAttack() override;		// bashable -> Bash(); otherwise nothing at all
	void SecondaryAttack() override {}
	void Reload() override {}
	virtual void Bash() {}			// a bashable shield plays `bash` and does its damage here (later task)
	bool PlaysEmptySound() const override { return false; }
	void WeaponIdle() override;		// `idle` when the idle is due
	tf_loadout::DropOverride DropOverride() const override { return tf_loadout::DropOverride::SlotRule; }
protected:
	bool ShieldDeploy( const char *viewModel, const char *playerModel, const char *holdExt );	// DefaultDeploy( ..., kFromShieldSet, holdExt )
private:
	const int m_iDamageReduction;
	const bool m_fBashable;
};
```

`CBaseWeaponContext` gains `virtual CBasePlayerShield *AsShield()` / `const` returning nullptr and `bool IsShield() const` (as `AsGun`).

### 3.2 `game_shared/weapons/ballistic_shield.{h,cpp}` (new), constants

```
WEAPON_BALLISTICSHIELD            43
BALLISTICSHIELD_CODE              "ballistic-shield"
BALLISTICSHIELD_CLASSNAME         weapon_ballisticshield
BALLISTICSHIELD_P_MODEL           TF_WEAPON_MODEL( BALLISTICSHIELD_CODE, "p" )   // Precache, Spawn, Deploy, PlayerWeaponModel, registry, ground, back, armoury
BALLISTICSHIELD_HOLD_EXT          "shielded"
BALLISTICSHIELD_DAMAGE_REDUCTION  80        // [human] 2026-12-11
BALLISTICSHIELD_BASHABLE          false     // [human] 2026-12-11
BALLISTICSHIELD_WEIGHT_KG         8.0f
BALLISTICSHIELD_WEIGHT            20        // HL auto-switch weight (never auto-switched to: TF has no auto switch)
BALLISTICSHIELD_CHAMBER           false
BALLISTICSHIELD_SHIELD_ANIMS      true      // NAMED / GRENADE / SHOTGUN / MELEE false
BALLISTICSHIELD_ARMOURY_ITEM      19
BALLISTICSHIELD_DRAW_ANIM_TIME    tf_shoot_anim::FrameLength( <frames of draw>, 45.0f )     // the developer reads the frame counts from the model
BALLISTICSHIELD_HOLSTER_ANIM_TIME tf_shoot_anim::FrameLength( <frames of holster>, 45.0f )
BALLISTICSHIELD_BASH_ANIM_TIME    tf_shoot_anim::FrameLength( <frames of bash>, 40.0f )
```

`CBallisticShieldWeaponContext : CBasePlayerShield` (constructor passes 80 / false; `GetItemInfo`: slot 0, position 19, no ammo, max clip -1, flags as
the knife's; `Deploy`; `PlayerWeaponModel`; `WeightKg`; `FallbackShieldAnimLength`), `AssignedWeaponID` specialisation.

### 3.3 Animation set (`game_shared/weapons/tf_weapon_anim.{h,cpp}`)

```cpp
enum class ShieldRole : unsigned char { Idle = 0, Draw, Holster, Bash, Count };
struct ShieldAnimSet { int seq[(int)ShieldRole::Count]; };	// -1 = absent
ShieldAnimSet ResolveShield( const studiohdr_t *hdr );			// by name: "idle", "draw", "holster", "bash"
bool ShieldSetComplete( const ShieldAnimSet &s, bool bashable );	// idle, draw, holster present; bash too when bashable
constexpr int kFromShieldSet = /* the next free sentinel after kFromMeleeSet */;
```

`CBaseWeaponContext`: `UsesShieldAnims()`, `ShieldAnims()`, `ShieldAnim( ShieldRole )`, `ShieldAnimLength( ShieldRole, ... )`,
`virtual float FallbackShieldAnimLength( ShieldRole ) const { return 0; }`, the cache members, and the `StartHolster` / `HolsterLength` / `DefaultDeploy`
branches for the shield set (copy of the melee branches). `tf_weapon_registry::WeaponEntry` gains `bool shieldAnims = false;` (never together with another
set; the registry validity check enforces it).

### 3.4 Server entity, tables, content

| Where | Row / change |
|---|---|
| `server/weapons/weapon_ballisticshield.{h,cpp}` | `CBallisticShield : CBasePlayerWeapon`, `LINK_ENTITY_TO_CLASS( weapon_ballisticshield, ... )`, Spawn (p_ model), Precache (v_, p_) |
| `client/` predicting factory (where every context is created by id) | the shield id |
| `game_shared/weapons/tf_weapon_registry.cpp` | row: code, class, id 43, hud name "SHIELD", `tf_trigger::kSemiOnly`-style single-mode table (whatever the knife uses), `WeaponClass::Shield`, p_ model, 8.0 kg, last-shot -1, hold "shielded", `shieldAnims true` |
| `game_shared/weapons/tf_weapon_registry.h` | `WeaponClass::Shield`, `WeaponClassName` "shield", `HidesCrosshair` |
| `game_shared/tf_loadout_choice.cpp` | `{ "weapon_ballisticshield", "ballisticshield", Slot::Primary, "Ballistic Shield" }` |
| `game_shared/weapons/tf_armoury.cpp` | item 19 -> `weapon_ballisticshield` |
| `game_shared/weapons/tf_player_anim.cpp` | no `AnimSet` row (the class keeps its deploy extension "shielded"); `HasReloadPose( Shield )` false |
| `game_shared/bot/tf_bot_loadout.cpp` | no row (D12); the bot pick-up filter skips `WeaponClass::Shield` (where bots judge a ground weapon) |
| `game_shared/weapons/tf_back_weapon` / client | nothing new: `Decide` already shows any Primary-slot weapon not in hand |
| `content/tactical-force/data/weapons/weapon_ballisticshield.json` | `version 1`, `class`, `backWeapon.slots[0]` (from `tf_dev_backweapon_start ballistic-shield save`, tuned with `_ofs` / `_ang` / `print save` on screenshots right side and behind-right, standing), `ground` (from `tf_dev_groundweapon_start ballistic-shield save`, tuned on standing and close side screenshots) |
| `content/tactical-force/tactical-force-cs.fgd` (CRLF) | `19: "weapon_ballisticshield (CS Tactical Shield) [TF]"` in the `armoury_entity` list, item 19 named in the header comment of kept items |
| `scripts/import-dev-assets.bat` | `call :skin ballistic-shield` (with a dated `rem` line like the others); the HUD icon `:row` lines of D13 if the CS sheet exists, with their hash pins, and the file count in the header comment |
| `sprites/weapon_ballisticshield.txt` (content, committed only if it is our own text file; the sprite sheets are CS content and are never committed) | the HUD list entries |

## 4. Files to create / change (fork unless noted)

New: `game_shared/weapons/tf_shield_weapon.{h,cpp}`, `game_shared/weapons/ballistic_shield.{h,cpp}`, `server/weapons/weapon_ballisticshield.{h,cpp}`,
`client/tf_shield_selftest.cpp` (or a section in `tf_weapons_selftest.cpp`; the developer follows where the melee tests went).
Changed: `game_shared/weapon_context.{h,cpp}` (`AsShield`, shield set plumbing), `game_shared/weapons/tf_weapon_anim.{h,cpp}`,
`game_shared/weapons/tf_weapon_registry.{h,cpp}`, `game_shared/tf_loadout_choice.cpp`, `game_shared/weapons/tf_armoury.cpp`,
`game_shared/weapons/tf_player_anim.cpp`, the bot pick-up filter, the client context factory, `server/CMakeLists.txt` / `client/CMakeLists.txt`, the
self-tests of 8, `TACTICAL_FORCE.md` (new section "Shields and the ballistic shield (P15az.5)" plus the shield animation set). hl:
`content/tactical-force/data/weapons/weapon_ballisticshield.json`, `content/tactical-force/tactical-force-cs.fgd`, `scripts/import-dev-assets.bat`,
`CLAUDE.md` and the three agent wiring blocks (a "Shield animation set" convention line, like the melee one: **proposed text in section 9, applied only
after the human approves**).

## 5. Behaviour details

- Deploy: `draw` (target_view tilt automatic), then `idle`; `draw_initial` does not exist for a shield.
- Holster: `holster` through the shared `StartHolster`; the switch waits for it like every named weapon.
- Pick-up when the player already carries a primary: the existing one-weapon-per-slot rule (P11d) applies unchanged.
- Spawn on a fy_ / aim_ map: the shield is not melee, so it is not given (P15as.5, unchanged rule).
- The C4 carrier with a shield: unchanged (the C4 is slot 5).
- `TF_AnimEmpty()` is false for a shield (no empty pose): `IsAnimEmpty()` already returns false for `m_iClip == -1`? The developer checks; if not, the
  shield overrides so the p_ never asks for `idle_empty`.

## 6. Edge cases

- The shield in hand and the player crouches: `crouch_aim_shielded`.
- A shield and no secondary (a loadout of only the shield and the knife): key 2 does nothing, key 3 the knife.
- Drop with G while holding it: the next best weapon is selected (the P14z shared rule, SP and MP).
- An old dev install without the skins folder: `call :skin` prints SKIP; the self-test `TestShieldModelsComplete` reports the missing model (as for every
  weapon).

## 7. SP / MP

Every rule is in the shared context, registry and loadout code; SP and MP are evidenced separately (8.3). Bots (MP only) never use it (D12).

## 8. Tests

### 8.1 New self-tests (test build)

- `TestShieldBase`: the ballistic shield context: `IsShield()`, `AsShield()` identity, `AsGun() == nullptr`, `DamageReduction() == 80`, `!IsBashable()`,
  `PlaysEmptySound() == false`, `iMaxClip() == -1`, no ammo name, `CanChamberRound() == false`; a test-only bashable probe shield
  (`CBasePlayerShield( L(), 50, true )`) reports bashable and its `PrimaryAttack` calls `Bash()` (counted), the ballistic one's does not; the constructor
  clamps a negative reduction to 0.
- `TestShieldModelsComplete` (client, reads the installed v_): idle, draw, holster present for every registry row with `shieldAnims`; bash present for a
  bashable one; `ShieldSetComplete` branches (missing bash with bashable false -> complete; with true -> incomplete).
- `TestShieldRegistry`: the row (id 43, class Shield, slot 0 / position 19, p_ model = `BALLISTICSHIELD_P_MODEL`, exactly one set column), `WeaponClassName(
  Shield ) == "shield"`, `HidesCrosshair( Shield )`.
- Armoury: `Find( 19 )` maps to the shield row.
- Loadout: the catalogue row is in the Primary slot; `TestLoadoutCatalogueCoversRegistry` passes (it already requires a row for every non-Equipment,
  non-Tool class).
- Back / ground data: `TestBackWeapon`, `TestBackPenetration`, `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource` pass with the new
  file (they fail without it, by design).

### 8.2 Existing tests that must change (approved by the human 2026-12-11)

| Test | Change | Why |
|---|---|---|
| `client/tf_weapons_selftest.cpp` `TestGunBase` (line ~3077): the context list and its count check | add the ballistic shield context (expected not a gun) | "a new weapon must be added here": the count equals the registry |
| `client/tf_weapons_selftest.cpp` `TestChamberRule` (line ~3022): the context list, the exception predicate, `noChamber == 11` and its message | add the shield, add `|| IsShield()` to the exceptions, 11 -> 12, the message names "every shield" | the shield has no magazine (D9) |
| `client/tf_weapons_selftest.cpp:952` `Find( 19 ) == NULL` "19 and 30 stay unmapped" | the unmapped probe keeps 30 and uses 16 (item_kevlar) instead of 19; message updated | item 19 is the shield now (D11) |
| any other test that lists every registry weapon with a count (the developer runs the full self-test once before the change and lists every failure of this kind in the PR) | add the shield | same pattern as every new weapon (P15aw, P15ay) |

### 8.3 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, 1600x900, no mouse capture)

1. Self-tests green, including the new ones; `import-dev-assets.bat` output shows the two `skin ballistic-shield` lines.
2. SP `fy_dust_c11` with `tf_dev_melee_only 0` and a scratch profile whose Primary is the shield: spawn with it; screenshots of draw (mid-tilt) and idle;
   attack / attack2 / reload: no `TFEMPTY`, no sound, no animation (log); switch to the pistol: holster plays; screenshots of the back (right side,
   behind-right) and, after G, the ground (standing, close side); re-pick.
3. MP `de_dust2_cz` `+maxplayers 4`, a second client: the other client's view of the third-person hold (standing and crouched) and of the back; armoury 19
   on a test map (or `tf_test_give ballisticshield` where no map has item 19, plus the armoury self-test); a bot never picks it up (drop it next to a bot,
   log).
4. Speed: `TFSPEED` (or the existing speed log) with the shield held vs on the back.
5. Real-build smoke: SP and MP load, the shield given and held, no `Host_Error`.

## 9. Convention text (CLAUDE.md and the three agent wiring blocks; APPROVED by the human 2026-12-11, applied by the P15az.5 developer)

"**Shield animation set (every shield, P15az.5):** a shield does not use the gun, grenade, shotgun or melee sets. Its v_ model holds `idle`, `draw`,
`holster` and, for a bashable shield, `bash`, found by name, never by index. Its registry row sets `<W>_SHIELD_ANIMS true` (the other set columns false),
`DefaultDeploy` takes `tf_weapon_anim::kFromShieldSet`, the fallback lengths are `FallbackShieldAnimLength` constants used only when the model cannot be read,
and `TestShieldModelsComplete` fails if the installed v_ model misses one. Its p_ model has only `idle`. **New shield (P15az.5):** a context deriving from
`CBasePlayerShield` (`game_shared/weapons/tf_shield_weapon.h`, damage reduction and bashable set by its constructor), a registry row
(`WeaponClass::Shield`), the Primary slot, the loadout catalogue row, a back-weapon and a ground row, `call :skin <code>`, the FGD item where CS has one; it
is exempt from the sustained-accuracy, rate-of-fire and chamber rules (`<W>_CHAMBER false`)."

## 10. Done when

The shield is chosen, given, held, carried on the back, dropped, picked up (also from armoury 19) in SP and MP with the screenshots of 8.3 checked
against references; every self-test passes (the changes of 8.2 only after confirmation); x64 test and real builds succeed; fork PR merged and tagged;
hl PR with the gitlink, the JSON, the FGD and the import line merged; TACTICAL_FORCE.md updated.
