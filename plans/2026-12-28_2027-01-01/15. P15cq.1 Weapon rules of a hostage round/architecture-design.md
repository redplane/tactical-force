# P15cq.1: Weapon rules of a hostage round: architecture design

- **Task:** `15. P15cq.1 Weapon rules of a hostage round`; feature: the human's item 1 and his answer to Q1; decisions H54, H55, H56, H80.
- **Depends on:** none. Fork branch `tf/p15cq1-hostage-weapons` from the latest `tf-base-N`; hl branch `features/p15cq1-hostage-weapons`.
- **Followed by:** P15cq.9 (guards use the pick-up step; Rebel bots throw frags).

## Goal

In a hostage round the Rebel loadout adds the frag grenade and keeps the flashbang banned, the Special Force loadout and pick-up lose the frag,
a Rebel may pick up any weapon, and Rebel bots go for the strongest weapon they see and can reach.

## Findings (code at `tf-base-416`)

- One verdict, `ITfGameMode::WeaponBanned( pl, weaponId )`, serves the loadout at spawn (`tf_vip_server::ApplyBan`), the pick-up
  (`tf_vip_server::RefusesBanned`, called from `CGameRules::CanHavePlayerItem`, `gamerules.cpp:112`), the bot kit (`tf_bot_loadout_run.cpp:50`,
  `tf_bot_grenade_run.cpp:120-122`, `tf_bot_manager.cpp:1315,1327`) and the bot pick-up targets (`tf_bot_perception.cpp:116,129,635,642`).
- `CHostageMode::WeaponBanned`: the Ghost rule first, then for a Rebel `tf_hostage_ban::RebelBanned( class )`. Frag and flashbang share
  `WeaponClass::Grenade`; `tf_grenade::DefFor( weaponId )->blastKind` (`Frag` / `Flash`) tells them apart.
- Bot pick-up: gated by `tf_bot_pickup_weapons` (default 0), only `Role::None`, perception offers the **nearest** visible weapon within 600 u
  (classes 0-5), the brain asks `ShouldPickUp( carriedClass, groundClass, ... )` (rank Rifle 5 > Marksman 4 > SMG 3 > Shotgun 2 > Sniper 1).

## Design

| # | Decision |
|---|---|
| D1.1 | **Pure verdicts** in `tf_hostage_ban.h` (header-only, client + server): `enum class Use { Loadout, Pickup }`; `bool Allowed( Team team, WeaponClass c, bool explosiveGrenade, Use use )`. Rebel + Loadout: Pistol, Shotgun, SubmachineGun, Melee, Shield, Equipment, Tool, and Grenade **only when explosive**. Rebel + Pickup: everything. Special Force (both uses): everything but an explosive Grenade. Any other team: everything. `Team` is a small local enum (`Rebel`, `SpecialForce`, `Other`) so the header stays engine-free. `RebelMayCarry` / `RebelBanned` are removed (their only users are the hostage mode and the self-test). |
| D1.2 | **Explosive** = `tf_grenade::DefFor( id ) && DefFor( id )->blastKind == BlastKind::Frag` (a new grenade kind is decided by its blast kind, as P15cd.2). Helper `bool tf_hostage_ban::IsExplosiveGrenade( int weaponId )` in a small `tf_hostage_ban.cpp` (it needs the grenade table). |
| D1.3 | **Split the mode hook:** `ITfGameMode::PickupBanned( const CBasePlayer *pl, int weaponId ) const` (new virtual, default `return WeaponBanned( pl, weaponId );`, so VIP, Zombie and Ghost keep today's behaviour). `CHostageMode::WeaponBanned` = Ghost rule, then `!Allowed( team, class, explosive, Use::Loadout )`; `CHostageMode::PickupBanned` = Ghost rule, then `!Allowed( ..., Use::Pickup )`. |
| D1.4 | **Callers:** `tf_vip_server::PickupBanned( pl, weaponId )` (new, mirrors `Banned`) is used by `RefusesBanned` (the pick-up refusal) and by the three bot pick-up-target checks in `tf_bot_perception.cpp` (lines 635, 642 and the slot check at 116 / 129 when it is about pick-up; the kit checks stay on `Banned`). The log of a refused pick-up in a hostage round reads `TFLOADOUT hostage-ban refused player=%d weapon=%s via=pickup team=%d`. |
| D1.5 | **Next round:** every round respawns the player with his loadout and `ApplyBan` clears banned slots; a picked-up banned weapon therefore never comes back. The developer confirms that a surviving player is re-equipped at the round start (not kept); if survivors keep their items, `CHostageMode::OnRoundBegun` strips items that fail `Use::Loadout` (one `TFLOADOUT hostage-ban stripped` line). |
| D1.6 | **Bot kit:** the bots' grenade pools already ask `tf_vip_server::Banned( pl, WEAPON_M61 / WEAPON_FLASHBANG )`; with D1.3 a Rebel bot gets frags and no flashbang, a Special Force bot flashbangs and no frag. `meleeOnly` in `tf_bot_grenade_run.cpp:122` stays correct (both banned only in the Ghost rule). |
| D1.7 | **Rebel bots go for a stronger weapon** (H56). New pure `game_shared/bot/tf_bot_pickup.h`: `struct ItemSeen { int ent; int weaponClass; float routeLen; };` `int PickBestItem( const ItemSeen *items, int n, int carriedClass, Difficulty d, Personality p, float maxRoute );` returns the index of the item with the highest `ShouldPickUp` rank that beats the carried class, ties to the shorter route, items with `routeLen < 0` (no route) or `> maxRoute` skipped; -1 none. Constant `kHostageRebelPickupRoute = 15 m` (590.6 u). |
| D1.8 | **Where it runs:** `tf_bot_perception` collects every visible pick-up candidate (not only the nearest) when `HostageRebelPickup( pl )` (a Rebel in `Mode::HostageRescue`, not a Ghost Rebel), measures the route length with the bot's path search (at most 4 searches per perception tick; candidates beyond 600 u straight are skipped), and fills `pc.item` with `PickBestItem`. For such a bot the brain's pick-up step ignores `tf_bot_pickup_weapons`, allows `Role::GuardHostages` as well as `Role::None` (not a hunter in a chase, P15cq.9) and still never runs with an enemy seen (`haveSeen`). One `TFBOTH pickup slot=%d item=%d class=%d route=%.0f` line per choice. Special Force bots and every other mode keep today's rule. |

## Database / API / environment changes

None / none / none.

## Tests to define

- `client/tf_hostage_selftest.cpp` **`TestHostageBan`** (rewritten, approved H80): for every registry weapon and both teams, the loadout and the
  pick-up verdicts: Rebel loadout allows pistols, shotguns, SMGs, melee, shield, C4, tool and the M61, bans the flashbang, rifles, marksman,
  sniper; Rebel pick-up allows every weapon; Special Force bans the M61 for both uses and allows the flashbang and every gun; team `Other`
  allows everything; the class count pin (`(int)WC::Shield == 10`) kept.
- New **`TestExplosiveGrenade`**: `IsExplosiveGrenade( WEAPON_M61 )` true, `WEAPON_FLASHBANG` false, a gun false, an unknown id false.
- `client/tf_bot_selftest.cpp` new **`TestPickBestItem`**: no item -> -1; a pistol on the ground never wins; a rifle beats an SMG at a longer
  route; an item beyond `maxRoute` or with no route skipped; nothing better than the carried class -> -1; tie -> shorter route.
- Server stage (test build) `tf_test_hostage weapons` on `cs_office`: a Rebel and a Special Force bot spawn with a scratch loadout holding an
  AK-47, an M61 and a flashbang (log: Rebel keeps M61, loses AK-47 and flashbang; Special Force loses the M61); an AK-47 and an M61 dropped in
  front of each: the Rebel picks both up, the Special Force player is refused the M61 (log line); the next round the Rebel has no AK-47.
- Bot stage `tf_test_hostage botpickup`: an AWP and an M4A1 placed 8 m and 12 m from a guarding Rebel bot with an MP5: it takes the M4A1
  (`TFBOTH pickup` line) and returns to its post; with an enemy in sight it does not move.
- **Existing tests that change (approved, H80):** `TestHostageBan` (above). No other existing test reads `RebelMayCarry`.

## Files to create / change

- `game_shared/tf_hostage_ban.h` (rewrite), `game_shared/tf_hostage_ban.cpp` (new; add to the client, server and menu build lists where the
  header is compiled)
- `server/gamerules/tf_mode.h`, `server/gamerules/tf_hostage_mode.cpp`
- `server/tf_vip_server.h/.cpp` (`PickupBanned`, `RefusesBanned` uses it)
- `game_shared/bot/tf_bot_pickup.h/.cpp` (new), `server/bot/tf_bot_perception.cpp`, `server/bot/tf_bot_brain.cpp`
- `server/tf_hostage_test.cpp` (stages), `client/tf_hostage_selftest.cpp`, `client/tf_bot_selftest.cpp`
- `game/primext/TACTICAL_FORCE.md` (the H48 paragraph rewritten)

## Contract

```cpp
namespace tf_hostage_ban {
enum class Team : unsigned char { Rebel, SpecialForce, Other };
enum class Use : unsigned char { Loadout, Pickup };
bool Allowed( Team team, tf_weapon_registry::WeaponClass c, bool explosiveGrenade, Use use );
inline bool Banned( Team t, tf_weapon_registry::WeaponClass c, bool explosive, Use u ) { return !Allowed( t, c, explosive, u ); }
bool IsExplosiveGrenade( int weaponId );
}
// ITfGameMode
virtual bool PickupBanned( const CBasePlayer *pl, int weaponId ) const { return WeaponBanned( pl, weaponId ); }
// tf_vip_server
bool PickupBanned( CBasePlayer *pl, int weaponId );
// tf_bot (game_shared/bot/tf_bot_pickup.h)
constexpr float kHostageRebelPickupRoute = 15.0f * 39.37f;
struct ItemSeen { int ent; int weaponClass; float routeLen; };
int PickBestItem( const ItemSeen *items, int n, int carriedClass, Difficulty d, Personality p, float maxRoute );
```

## Done when

The self-tests pass (test build), the two stages log as described in both a Default and a Ghost cs_ match, a natural 5 v 5 `cs_office`
round shows Rebel bots with frags and Special Force bots without, x64 real and test builds are clean, a real-build smoke run is clean, and
`TACTICAL_FORCE.md` states the new rule.
