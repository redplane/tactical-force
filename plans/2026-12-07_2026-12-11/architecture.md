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
| Flashbang (P15ag) | `game_shared/weapons/flashbang.{h,cpp}`, `tf_flashbang.{h,cpp}` (pure), `server/tf_flash_trace.*`, `server/tf_player_grenade.cpp`, `client/tf_flash_effect.*` | P15ag: a second grenade type; `tf_grenade::Def` gains `BlastKind` + per-type sounds + `effectTime`; blast dispatch by kind; wall-thickness path trace; `TFFlash` message; client afterimage / ring; server room-type muffle |

## Tasks

## P15af - M61: 6-animation grenade set, switch with the pin pulled, damage 150 / 8 m, throw 12 m / 15 m running (architect 2026-12-06; confirmed [human] 2026-12-06; implemented, fork tf-base-159)

| Task | Folder | Status |
|---|---|---|
| P15af: `holster_pulledpin` (grenade set 5 -> 6), a switch with the pin pulled plays it (pin back in) then draws the target, M61 150 damage / 8 m blast / 18 m shake, throw at most 12 m (15 m at a full forward run) measured on the floor | `p15af-m61-pulled-pin-holster-damage-throw/` | DONE (developer 2026-12-06): fork PR #160 merged, tag `tf-base-159`; the seven questions took the proposed defaults, the existing-test changes were approved. description.txt written by the architect, to be confirmed by the product-owner |

## P15ag - Flashbang grenade (architect 2026-12-07; awaiting the human)

| Task | Folder | Status |
|---|---|---|
| P15ag: `weapon_flashbang` (grenade slot 2): white flash + frozen-frame afterimage + tinnitus (ring + muffle), effect time property 5 s, 8 m radius, about 15 damage, linear range falloff, any non-glass wall blocks the screen effect ([human] 2026-12-07), damage and tinnitus/muffle reduced 10 % per 0.1 m of non-glass wall, glass ignored, facing away -5 % | `p15ag-flashbang-grenade/` | BLOCKED: awaiting the human's answers to Q-F1..Q-F5 and Q-F7..Q-F16 (Q-F6 answered 2026-12-07) (design section 0), confirmation of the existing-test changes (section 5.3) and the human's updated flashbang model (6 sequences + p_). description.txt written by the architect, to be confirmed by the product-owner |
