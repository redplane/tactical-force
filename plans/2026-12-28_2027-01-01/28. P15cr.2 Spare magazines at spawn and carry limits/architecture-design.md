# P15cr.2: Spare magazines at spawn and carry limits: architecture design

- **Task:** `28. P15cr.2 Spare magazines at spawn and carry limits`, feature F11 (P15cr.2).
- **Depends on:** none. Fork branch `tf/p15cr2-spare-magazines` from the latest `tf-base-N` (433 at design time); hl branch
  `features/p15cr2-spare-magazines`. Own worktree and own dist.
- **Status: ready.** Approved under the human's standing authorisation of 2026-12-29 (goal Q12-Q17, Q13 as changed), including the existing
  self-test changes listed below.
- **Author:** architect agent, 2026-12-29. Code read at fork `tf-base-433` (`d911bbe9`). No production code.

## Goal

A human spawns with a fixed number of spare magazines per gun kind (summed per ammo type), and that amount is also his carry limit for the life;
bots keep today's full reserve.

## What exists

- `tf_loadout_server::Equip` (both rules classes, `PlayerSpawn`) strips (every ammo count cleared), gives the loadout (`Give`) and calls
  `TopUpReserve( pl, classname )` per gun: the ammo type is filled to `tf_ammo::AmmoType::maxCarry`. A new gun also brings its
  `tf_carry::DefaultCarryFor` through `CBasePlayerWeapon::ExtractAmmo` -> `CBasePlayer::GiveAmmo( n, name, maxCarry )`.
- `TopUpReserve` is also used by the VIP kit (`tf_vip_server.cpp`, `k.fullReserve`) and the hostage penalty (`ApplyHostagePenalty`).
- Every pick-up caps at the type's `maxCarry`: `CBasePlayer::GiveAmmo` (its `iMax`), `CGameRules::CanHaveAmmo`, `CanHavePlayerItem`
  (`gamerules.cpp:191`), the armoury's `atCap` (`armoury_entity.cpp:161`), the `ammo_*` entities.
- Bots get their reserve in `player.cpp` (`items[i].reserveAmmo`, capped by `maxCarry`); impulse 101 (test) fills the USP.
- `AmmoX` (`user_messages.cpp`, size 2) clamps a reserve to one byte (254); the HUD draws 3 digits.

## Decisions

| # | Decision |
|---|---|
| D2.1 | One table, `tf_magazines` (pure, `game_shared/weapons`), keyed by **class name** (the menu DLL uses it in task 29 without the weapon registry): kind and magazine size of every gun. Kinds and spare magazines at spawn: Rifle 2 (AK-47, FAMAS G2, Galil, M4A1, SG 552), Marksman 2 (AUG A3), Sniper 2 (AWP, Scout, AR-10, Dragunov), SMG 3 (MAC-10, MP5, MP7, P90, UMP-45, TMP), Pistol 5 (HK USP, Colt Python, Glock 18, Desert Eagle, Five-seveN, Beretta M9 `weapon_elite`, P228), Shotgun 3 (M3, XM1014), Secondary shotgun 5 (Serbu). Magazine = the weapon's `<W>_MAX_CLIP` (a self-test checks every row against `ItemInfo::iMaxClip`). |
| D2.2 | A human's reserve of an ammo type at spawn = the sum over the guns **really given** (after the map rule, Ghost, Zombie, VIP and hostage bans) of `spare x magazine`; his limit for that type = the same sum. The gun itself is loaded as today. Grenades, the knife, the shield and the C4 are not in the table and keep their rules. |
| D2.3 | Per-player limits: `CBasePlayer::m_tfAmmoLimit[MAX_AMMO_SLOTS]` (-1 = the type's `maxCarry`, the bots' and every grenade type's value) and `m_tfMagCounted` (a bit per weapon id that has added to a limit this life). `CBasePlayer::Spawn` sets every limit to -1; `Equip` (humans) sets every non-grenade TF ammo type to 0 before `Give`. |
| D2.4 | Every ammo cap goes through `tf_magazines_server::CapFor( pl, ammoIndex, typeMax )` (limit >= 0 ? limit : typeMax): `CBasePlayer::GiveAmmo` (replaces its `iMax`), `CGameRules::CanHaveAmmo`, the armoury `atCap`. The `ammo_*` entities and `ExtractAmmo` keep passing `maxCarry` (the cap is applied inside `GiveAmmo`). A human's limit may exceed `maxCarry` (USP + UMP-45 = 135 > 100, goal Q14). |
| D2.5 | Equip accounting: `tf_magazines_server::EquipScope` (RAII, set in `Equip` around `Give`) makes the pick-up hook silent; `TopUpReserve` for a human becomes `GiveSpare( pl, classname, 0 )`: reserve += spare rounds, limit += spare rounds, the class marked counted (set directly, not through `GiveAmmo`). Bots keep the old fill. The VIP kit and the hostage penalty use `TopUpReserve`, so they follow the same rule. The new gun's `DefaultCarry` adds nothing during Equip (the limit is still 0 when it is extracted). |
| D2.6 | Pick-up raise (A5): `CBasePlayer::AddPlayerItem` calls `tf_magazines_server::BeforeNewGun( this, weaponId )` just before `AddToPlayer` (new items only, not a duplicate): for a human with limits, a gun in the table whose class is not counted yet and whose ammo type was **not given by his loadout** raises that type's limit by its spare rounds (then its `DefaultCarry` or a box's ammo fills up to it); the class is marked counted either way. A dropped and re-picked gun adds nothing. Logs `TFMAG raise player=<i> weapon=<class> type=<ammo> limit=<old>-><new>`. |
| D2.7 | `AmmoX` becomes `byte index, short count` (size 3, clamp 0..`tf_magazines::kMaxReserve` 999); the client reads a short. A reserve above 254 (P90 + Five-seveN = 250, with task 29's bought magazines more) is shown and predicted correctly. |
| D2.8 | Logs (both builds): `TFMAG spawn player=<i> type=<ammo> reserve=<n> limit=<n> guns=<class,...>` once per ammo type at Equip; `TFMAG cap player=<i> type=<ammo> have=<n> limit=<n>` at most once a second when a pick-up is refused by the limit. |
| D2.9 | SP and MP: one path (`Equip`, `GiveAmmo`); the test-build `give` and `tf_test_give` go through `AddPlayerItem` and follow D2.6 (a weapon given that way to a human raises the limit of a type his loadout did not give). |

## Database / API / Environment variables

None. No cvar. `tf_version.h` untouched. Network: `AmmoX` short (both DLLs of the same build).

## Contract

```cpp
// game_shared/weapons/tf_magazines.h (new, pure; server, client and (task 29) menu DLL)
namespace tf_magazines
{
enum class Kind : unsigned char { None = 0, Pistol, Smg, Rifle, Marksman, Sniper, Shotgun, SecondaryShotgun, Count };
const char *KindName( Kind k );			// "none", "pistol", "smg", "rifle", "marksman", "sniper", "shotgun", "secondary-shotgun"
struct Row { const char *classname; Kind kind; int magazine; };
int RowCount( void );
const Row &RowAt( int i );
const Row *Find( const char *classname );	// exact match; nullptr for anything not a gun of the table (knife, grenades, shield, C4, unknown)
int SpareAtSpawn( Kind k );			// Rifle 2, Marksman 2, Sniper 2, Smg 3, Pistol 5, Shotgun 3, SecondaryShotgun 5, None 0
int SpareRounds( const char *classname );	// SpareAtSpawn( kind ) * magazine; 0 when not in the table
constexpr int kMaxReserve = 999;		// the most a reserve is set to and sent (3 HUD digits)
int CapFor( int playerLimit, int typeMax );	// playerLimit >= 0 ? playerLimit : typeMax
}

// server/tf_magazines_server.h (new)
namespace tf_magazines_server
{
void ResetLimits( CBasePlayer *pl );			// Spawn: every limit -1, nothing counted (bots stay so)
void BeginEquip( CBasePlayer *pl );			// Equip of a human: every non-grenade TF ammo type's limit 0, nothing counted
struct EquipScope { explicit EquipScope( CBasePlayer *pl ); ~EquipScope(); CBasePlayer *m_pl; };	// BeforeNewGun is silent inside
int GiveSpare( CBasePlayer *pl, const char *classname, int extraMags );	// reserve and limit += ( spare + extraMags ) * magazine (clamped to kMaxReserve), class counted; returns the rounds added (task 29 passes extraMags)
void BeforeNewGun( CBasePlayer *pl, int weaponId );	// D2.6
int CapFor( const CBasePlayer *pl, int ammoIndex, int typeMax );
void LogSpawn( CBasePlayer *pl );			// the TFMAG spawn lines (end of Equip)
bool Limited( const CBasePlayer *pl );			// a human whose limits were set by Equip
}

// server/player.h (CBasePlayer, not saved; reset at Spawn)
int m_tfAmmoLimit[MAX_AMMO_SLOTS];
unsigned long long m_tfMagCounted;	// bit = weapon id (ids < 64)
bool m_tfMagEquipping;
```

## Files to create / change

Fork:
- create `game_shared/weapons/tf_magazines.{h,cpp}`, `server/tf_magazines_server.{h,cpp}`
- change `server/player.{h,cpp}` (fields, `Spawn` reset, `GiveAmmo` cap, `AddPlayerItem` hook, `AmmoX` short), `server/user_messages.cpp`
  (`AmmoX` size 3), `client/ammo.cpp` (`MsgFunc_AmmoX` reads a short), `server/gamerules/gamerules.cpp` (`CanHaveAmmo`),
  `server/entities/armoury_entity.cpp` (`atCap`), `server/tf_loadout_server.cpp` (`Equip`: `BeginEquip`, `EquipScope`, `LogSpawn`;
  `TopUpReserve`: humans -> `GiveSpare`), `server/CMakeLists.txt`, `client/CMakeLists.txt`, the menu sources in the root `CMakeLists.txt` (for
  task 29: add `game_shared/weapons/tf_magazines.cpp` now), `client/tf_loadout_selftest.cpp`, `server/tf_loadout_test.cpp`,
  `server/tf_vip_test.cpp` / hostage tests where they pin a human's full reserve (see below), `TACTICAL_FORCE.md` (new section "Spare magazines
  (P15cr.2)").
- hl: the gitlink only.

**Shared with task 29 (next in this lane):** `tf_magazines.*`, `tf_magazines_server.*`, `tf_loadout_server.cpp`. 29 starts after 28 merges
(or from 28's branch head) and merges after 28. No file shared with tasks 27 or 30.

## Tests to define

Client `tf_loadout_selftest` (`client/tf_loadout_selftest.cpp`):
- `TestMagazineTable` (new): every kind's spare count (D2.1); the 26 rows with their kind; `Find` of the knife, M61, flashbang, shield, C4 and
  "" is nullptr; `SpareRounds`: AK-47 60, AUG 60, AWP 20, MP5 90, TMP 90, USP 60, Colt Python 30, M3 24, XM1014 21, Serbu 15, P90 150.
- `TestMagazineTableCoversGuns` (new): every registry row whose class is Pistol, Shotgun, Rifle, MarksmanRifle, SniperRifle or SubmachineGun
  (dev weapons excluded) has a `tf_magazines` row (a new gun without one fails), and no row names a non-gun.
- `TestMagazineSizesAgree` (new): each row's magazine equals `CBaseWeaponContext::ItemInfoArray[id].iMaxClip` (client registry).
- `TestAmmoCap` (new): `CapFor( -1, 180 ) == 180`, `CapFor( 60, 180 ) == 60`, `CapFor( 0, 180 ) == 0`, `CapFor( 135, 100 ) == 135`.

Server `tf_test_loadout` (`server/tf_loadout_test.cpp`, test build), new stages, each run in SP (`map tf_...` single-player) and MP:
- `mags-spawn`: AK-47 + Glock 18: 7.62x39 reserve 60 and 9 mm 100, both loaded (30 / 20 + chamber rule), limits equal.
- `mags-shared`: USP + UMP-45: .45 ACP reserve and limit 135; MP5 + Glock 18: 9 mm 190; M3 + Serbu: 12-gauge 39.
- `mags-limit`: a reload lowers the reserve; an `ammo_*` box and a dropped AK of the same type refill only up to the limit.
- `mags-pickup`: a human with an AK-47 picks up a P90 (5.7 mm not given): limit 150, reserve up to its `DefaultCarry` 100 capped at 150;
  dropping and re-picking the P90 adds no limit; picking up an M4A1 (5.56 not given) raises 5.56 by 60, then a Galil (also 5.56, a new class,
  type now a pick-up type) raises again by 70.
- `mags-bot`: a bot's reserve is today's full carry and an ammo box fills to `maxCarry`.
- `mags-cleared`: on an fy_ map (melee only) and with a hostage-round ban: no reserve, every limit 0.
- `mags-vip`: the VIP kit's guns bring their spare magazines (as_ map).
- `mags-wide`: P90 + Five-seveN: 5.7 mm reserve 250, the client HUD shows 250 (AmmoX short; checked by the client's `TFMAG` HUD dev print).

**Existing tests that change (approved under the standing authorisation, goal Q12-Q17):** `tf_test_loadout` stages `full`, `serbu`,
`ninemm-shared`, `beretta`, `p228`, `shared` (they pin the full carry 180 / 64 / 90 / 52 / 100 for a human: they now pin the spare amounts),
and any other server test stage that pins a **human's** reserve to `MaxCarry` (the developer greps `MaxCarry(` and `Reserve(` in
`server/*_test.cpp`, e.g. the VIP kit and the hostage penalty stages) and lists each change in the PR. Bot stages are unchanged.

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch with a profile per stage, `TF_NO_MOUSE=1`)

1. Self-tests 0 failed; every `tf_test_loadout mags-*` stage ok in SP and MP; the changed old stages ok.
2. HUD screenshots: AK-47 30 / 60, USP + UMP-45 shared 135, P90 + Five-seveN 250.
3. A bot's reserve unchanged (`TFMAG` absent for bots; the bot's reserve in `tf_dev_zombie_dump`-style dump or a test print).
4. Real-build smoke (`scripts\smoke-map.bat de_dust2_cz 40`) and a single-player smoke.

## Done when

The tests pass; SP and MP show the same amounts, also with two weapons on one ammo type; bots unchanged; fork PR merged and tagged; hl PR merged.
