# Architecture — sprint 2026-12-07 to 2026-12-11

Author: architect agent, 2026-12-06. `goal.md` and `features.md` for this sprint are the product-owner's and do not exist yet.

## Stack decision

Unchanged and binding (decided 2026-11-28): C++ PrimeXT game code (fork `redplane/PrimeXT`, submodule `game/primext`) on stock Xash3D FWGS, Windows x64,
SP and MP. No re-evaluation was requested.

## Entity model / database diagram

Not applicable: no database and no persistent data.

## Module map (changes this sprint)

| Module | Where | Change |
|---|---|---|
| `tf_grenade` (pure) | `game_shared/weapons/tf_grenade.{h,cpp}` | P15af: per-type throw ranges, the landing-speed throw model, state `PinReturning` |
| `tf_weapon_anim` | `game_shared/weapons/tf_weapon_anim.{h,cpp}` | P15af: grenade role `HolsterPulledPin` (6-animation grenade set) |
| `CBaseWeaponContext` / `CGrenadeWeaponContext` | `game_shared/weapon_context.*`, `game_shared/weapons/tf_grenade_weapon.*` | P15af: the holster role hook, the pin-out switch |
| M61 | `game_shared/weapons/m61.{h,cpp}`, `server/tf_player_grenade.cpp` | P15af: 150 damage, 8 m blast, 18 m shake, 12 / 15 m throw |

## Tasks

## P15af - M61: 6-animation grenade set, switch with the pin pulled, damage 150 / 8 m, throw 12 m / 15 m running (architect 2026-12-06; confirmed [human] 2026-12-06; implemented, fork tf-base-159)

| Task | Folder | Status |
|---|---|---|
| P15af: `holster_pulledpin` (grenade set 5 -> 6), a switch with the pin pulled plays it (pin back in) then draws the target, M61 150 damage / 8 m blast / 18 m shake, throw at most 12 m (15 m at a full forward run) measured on the floor | `p15af-m61-pulled-pin-holster-damage-throw/` | DONE (developer 2026-12-06): fork PR #160 merged, tag `tf-base-159`; the seven questions took the proposed defaults, the existing-test changes were approved. description.txt written by the architect, to be confirmed by the product-owner |
