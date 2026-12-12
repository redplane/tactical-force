# P15az.5 implementation plan: CBasePlayerShield and the ballistic shield

Design: `architecture-design.md` (READY, human approvals 2026-12-11 / 12 for the 8.2 self-test changes and the section 9 convention text). Fork branch `tf/p15az5-ballistic-shield` from `tf-base-203`; hl branch `features/p15az5-ballistic-shield`.

## Changes (fork `game/primext`)
- New: `game_shared/weapons/tf_shield_weapon.{h,cpp}` (CBasePlayerShield), `game_shared/weapons/ballistic_shield.{h,cpp}`, `server/weapons/weapon_ballisticshield.{h,cpp}`, `client/tf_shield_selftest.cpp`.
- Changed: `game_shared/weapon_context.{h,cpp}` (AsShield / IsShield, shield set: UsesShieldAnims, ShieldAnim(s), DefaultDeploy / HolsterLength / StartHolster branches), `weapons/tf_weapon_anim.{h,cpp}` (ShieldRole, kFromShieldSet -5, ResolveShield, ShieldSetComplete), `weapons/tf_weapon_registry.{h,cpp}` (WeaponClass::Shield, shieldAnims column, BotMayCarry, row id 43), `weapons/tf_player_anim.cpp` (Shield hold row, no reload pose), `weapons/tf_armoury.cpp` (item 19), `server/entities/armoury_entity.cpp` (bot refusal), `server/gamerules/gamerules.cpp` (CanHavePlayerItemDefault: a bot never gets a shield), `server/bot/tf_bot_perception.cpp` (a bot never walks to a shield), `server/weapons.cpp` (precache), `client/weapon_predicting_context.cpp` (factory), `game_shared/tf_loadout_choice.cpp` (catalogue row), `client/hud.cpp`, `client/CMakeLists.txt`, `TACTICAL_FORCE.md`.
- hl: `content/tactical-force/data/weapons/weapon_ballisticshield.json` (back + ground rows), `content/tactical-force/sprites/weapon_ballisticshield.txt`, `content/tactical-force/tactical-force-cs.fgd` (item 19 + header, CRLF kept), `scripts/import-dev-assets.bat` (`call :skin ballistic-shield`, two HUD cell rows, 332 files), `CLAUDE.md` + the three agent wiring blocks (shield animation set / new shield convention, design section 9), the gitlink bump, this plan, `evidence/`.

## Tests (test build)
New `tf_shield_selftest` (45 checks): TestShieldBase (properties, AsShield / AsGun, clamp, bashable probe calls Bash), TestShieldContext (deploy, idle, attack / attack 2 / reload send no animation and no empty sound), TestShieldAnimSet (labels, by-name resolve, complete / incomplete branches), TestShieldModelsComplete (installed v_ / p_), TestShieldRegistry (row, exclusive set column, class name, crosshair, BotMayCarry, armoury 19, catalogue row).

## Existing tests touched (approved: design 8.2 and its row 4, every registry-wide list gets the shield)
`TestGunBase` and `TestChamberRule` lists (+ `|| IsShield()`, noChamber 11 -> 12); the unmapped armoury probe 19 -> 16 and the armoury / catalogue counts (23 -> 24 items, 24 -> 25 rows, 17 -> 18 primaries); the registry-wide lists (P13m, P15x rate of fire, P14p empty, hold-ext registry, NPC extension literal list, trigger registry and last-shot counts 30 -> 31, bot reserve class list, DefaultCarry and muzzle-flash class skips for Shield); `TestHoldSetsInstalled` skips shoot / reload for the Shield class (terror.mdl and sas.mdl have only the two aim poses of `shielded`).

## Database / environment variables
None.

## Notes
- HUD sprite path limit: `sprites/weapons/ballistic-shield/select-active_ballistic-shield` is 67 characters (limit 63): the active cell is `active_ballistic-shield`.
- Not done: a server-side `tf_test_shield` command (the SP / MP runs in `evidence/` cover give, hold, holster, drop with the next-best weapon, loadout spawn, bot refusal); a live armoury 19 pick-up (`TFARMOURY kept item=19` shows the item loads; the touch path is the shared armoury code).
