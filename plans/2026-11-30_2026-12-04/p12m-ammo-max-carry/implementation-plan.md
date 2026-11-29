# P12m implementation plan — MaxCarry per ammo type, DefaultCarry per weapon, clip-only drops, armoury quantity 1, no auto-switch

Status: **IMPLEMENTED** (plan approved by the human 2026-11-29). Fork PR redplane/PrimeXT#36, tag tf-base-36.
Spec: `architecture-design.md` in this folder (confirmed by the human 2026-11-29, "approve all": OQ-1 to OQ-8 take the
recommended answers; §7.1 rows 1-8 approved). The design is the spec; this plan only orders and details the work.
No `description.txt` exists by the human's choice.

## 1. Branch / PR plan

| Repo | Branch | Base | PR target | After merge |
|---|---|---|---|---|
| `redplane/PrimeXT` (`game/primext`) | `tf/p12m-ammo-max-carry` | tag `tf-base-35` (latest; if a newer tag exists, branch from it) | `master` | tag `tf-base-36` (latest + 1) |
| `redplane/tactical-force` (`hl`) | `features/p12m-ammo-max-carry` | `main` | `main` | none |

Order: fork PR (merge after the self-test and smoke runs pass) -> tag -> `hl` PR bumping the `game/primext` gitlink, with
`README.md`, this folder (`implementation-plan.md`, `evidence/`). Not stacked (no unmerged dependency). Merge commits; I may
merge my own PRs once tests pass (memory: merge authorization); no branch deletion without confirmation. Fork commits
touching the removed behaviour carry no `Backport-of` trailer (not an upstream backport). Commit/PR attribution lines per the
session reminder.

## 2. Changes (all paths relative to `game/primext/` unless noted)

Implementation order (each step compiles on its own where possible):

1. **Ammo table** — `game_shared/weapons/tf_ammo.cpp`: `357mag` 36 -> 60, `338mag` 30 -> 60, `12gauge` 40 -> 64, `45acp` stays
   100; comments per design §4.2. `tf_ammo.h`: comment on `maxCarry`. `pickupAmount` untouched (OQ-5).
2. **`tf_carry` module** — create `game_shared/weapons/tf_carry.{h,cpp}` (design §4.3: `kMaxReserve`, `DefaultCarryFor`,
   `CappedAdd`, `Grant`, `ForNewWeapon`, `ForDuplicate`, `PickupKind`, `DecidePickup`, `PickupKindName`), `DefaultCarryFor` as a
   constexpr row table (no id if-chain; dev row `WEAPON_TF_DEVPRIMARY` under `TF_DEV_TESTS`). `git rm`
   `game_shared/weapons/tf_magazines.{h,cpp}`. Code of `CappedAdd`, `DecidePickup`, `PickupKindName` moved unchanged.
   Both DLLs pick it up via the existing `game_shared/weapons/*.cpp` globs; I will confirm no explicit file list references
   `tf_magazines` (grep of the fork shows none in build files).
3. **Weapon constants** — `hk_usp.h` `HKUSP_DEFAULT_CARRY 100`; `colt_python.h` `COLTPYTHON_DEFAULT_CARRY 30`; `awp.h`
   `AWP_DEFAULT_MAGAZINES 3` replaced by `AWP_DEFAULT_CARRY 30`; `m3.h` `M3_DEFAULT_CARRY 32` and the `M3_DEFAULT_GIVE` comment;
   `m3.cpp:33` comment. `*_DEFAULT_GIVE` unchanged (OQ-2).
4. **Context accessor** — `game_shared/weapon_context.h:83` `DefaultMagazines()` -> `DefaultCarry()`; `weapon_context.cpp:423`
   returns `tf_carry::DefaultCarryFor( m_iId )`; include `weapons/tf_carry.h`.
5. **Server grant** — `server/weapons.cpp` `CBasePlayerWeapon::ExtractAmmo` (§4.5): `carry` instead of `mags`, call
   `tf_carry::ForNewWeapon` / `ForDuplicate`, log tag `TFMAG ... mags=` -> `TFCARRY ... carry=`; include switch.
6. **Pick-up decision** — `server/gamerules/gamerules.cpp`: `tf_magazines::` -> `tf_carry::`, include, comment (§4.6).
7. **Clip-only drops** — `server/player.{h,cpp}`: `TF_DropWeaponInBox( pItem, origin, velocity )` (drop `packReserveAmmo` param and
   the packing block ~4765-4773), new `TFDROP ... clip=%d reserve-kept=%d` logs, `TF_DropItem` caller and comment; MP death
   drop in `PackDeadPlayerItems` (`GR_PLR_DROP_GUN_TF`): remove `rgAmmoIds` / `rgCarries` / `AssignReserveAmmo` use. Check
   `give` swap (`TF_GiveWeapon`) goes through `TF_DropItem` only. Delete `tf_loadout::AssignReserveAmmo` and drop the
   `deathDropOrder` comment text about reserve.
8. **Spawn loadout** — `game_shared/weapons/tf_loadout.cpp` row `{ "weapon_hkusp", "45acp", 100 }` + comment; comment in
   `TF_GiveDefaultLoadout` (`player.cpp` ~3341).
9. **Armoury** — `game_shared/weapons/tf_armoury.{h,cpp}`: `SanitizeCount` -> `constexpr int kQuantity = 1`;
   `server/entities/armoury_entity.{h,cpp}`: `count` key consumed into non-saved `m_iMapCount`; `Spawn` sets
   `m_iCount = kQuantity` with the new log; `ArmouryTouch` sets `m_iCount = 0` after a successful give; comments updated.
10. **No auto-switch** — `game_shared/weapons/tf_loadout.{h,cpp}`: add `ShouldDeployOnPickup( bool hasActiveItem, bool newCanDeploy )`;
    `server/gamerules/singleplay_gamerules.cpp:68` and `multiplay_gamerules.cpp:270` `FShouldSwitchWeapon` return it, with the
    `developer 2` `TFPICKUP ... (no auto-switch)` line. Only these two overrides exist (grep: `gamerules.h` declares at lines
    182, 269 for `CHalfLifeRules` / `CHalfLifeMultiplay`; no other override), `AddPlayerItem` unchanged.
11. **Self-test** — `client/tf_weapons_selftest.cpp`: the eight approved changes (section 4) and new `TestDefaultCarry`;
    rename the call at line ~1166.
12. **Docs in fork** — `TACTICAL_FORCE.md` (design §6 list: DefaultCarry section, drop bullets, M3 numbers, armoury, new
    "No auto-switch on pick-up (P12m)" bullet, loadout 12 + 100, `TFCARRY` tag).

`hl` repo: gitlink bump to `tf-base-36`; `README.md` edits listed in design §6 (drop paragraph lines ~71-76, M3 ~111, `give` swap
~119, USP ~133, Colt/AWP numbers, armoury paragraph, one auto-switch sentence); `plans/.../implementation-plan.md` and
`plans/.../evidence/` (logs E1-E13).

Entities / DTOs / services / endpoints / migrations: none. No new network message, user message, cvar or console command.
`WeaponList` unchanged (already carries `iMaxAmmo1`).

## 3. Database impact, environment variables

- Database / DB diagram: none (no database).
- New environment variables or cvars: none (values fixed in code). README Environment Variables table: not touched.
- Save/restore: no new saved field (`m_iMapCount` is deliberately not saved). Old SP saves: armoury `m_iCount` > 1 is
  zeroed by the first take (design R4).

## 4. Existing tests touched (all approved by the human, OQ-7, 2026-11-29)

All in `client/tf_weapons_selftest.cpp` (line numbers at `tf-base-35`); nothing else is edited or deleted:

| # | Where | Change |
|---|---|---|
| 1 | ~204-205 `TestLoadoutAndPaths` | `reserveAmmo == 60` -> `== 100`, message updated |
| 2 | ~491-493 `TestColtPython` | `maxCarry == 36` -> `== 60` |
| 3 | ~534-536 `TestAWP` | `maxCarry == 30` -> `== 60` |
| 4 | ~856-858 `TestM3Data` | `maxCarry == 40` -> `== 64` |
| 5 | ~886-890 `TestM3Data` tf_magazines block | `tf_carry::DefaultCarryFor( WEAPON_M3 ) == 32`; `ForNewWeapon( M3_MAX_CLIP, 32, 0, 64 )` -> {8, 32}; at cap `( ..., 64, 64 )` -> {8, 0} |
| 6 | ~808-850 `TestDefaultMagazines` | deleted, replaced by `TestDefaultCarry`; call renamed |
| 7 | ~1089 `TestArmoury` | `SanitizeCount` checks -> `kQuantity == 1` plus `static_assert` |
| 8 | ~299-305 five `AssignReserveAmmo` checks | deleted with the function |

If any other existing assertion needs to change, I stop and ask. Unchanged: `TestAmmo`, the Colt reload-math literal 36.

## 5. Test cases

There is no automated suite; tests are the `TF_DEV_TESTS` self-tests (`client/tf_weapons_selftest.cpp`) plus logged smoke runs.
Every pure function and every branch below is covered by the self-test; server glue by smoke runs (the branch listed there).

### 5.1 New self-test function `TestDefaultCarry` (design §7.2)

- `DefaultCarryFor`: USP 100, Colt 30, AWP 30, M3 32; `WEAPON_TF_DEVPRIMARY` 100 (dev); unknown 0, 31, 99, -1 -> 0.
- Table integrity: every `tf_weapon_registry` row has `DefaultCarryFor > 0`; for the four weapons `DefaultCarryFor <= maxCarry` of its ammo.
- MaxCarry values: 45acp 100, 357mag 60, 338mag 60, 12gauge 64.
- Constants: `HKUSP_DEFAULT_CARRY` 100, `COLTPYTHON_DEFAULT_CARRY` 30, `AWP_DEFAULT_CARRY` 30, `M3_DEFAULT_CARRY` 32; `*_DEFAULT_GIVE == *_MAX_CLIP`.
- `CappedAdd` (7 P12c cases): (60,0,100) 60; (60,60,100) 40; (60,100,100) 0; (60,120,100) 0; (30,0,30) 30; (-5,0,100) 0; (10,0,-1) 0.
- `ForNewWeapon`: USP (12,100,0,100) {12,100}; Colt (6,30,0,60) {6,30}; AWP (10,30,0,60) {10,30}; M3 (8,32,0,64) {8,32}; at cap
  (12,100,100,100) {12,0}; partial (6,30,45,60) {6,15}; (12,100,40,100) {12,60}; carry 0 {12,0}; carry -5 {12,0};
  (12,100000,0,100) {12,100}; no clip (-1,30,0,60) {0,30}.
- `ForDuplicate`: (100,24,100) 76; (100,100,100) 0; (30,50,60) 10; (32,0,64) 32; (0,0,64) 0; (30,0,-1) 0.
- `DecidePickup` / `PickupKindName`: the P12c cases moved unchanged (free slot Take; other weapon Refuse; new duplicate AmmoOnly;
  dropped duplicate Refuse; primary full Refuse; dropped into free slot Take; unknown slot Take; names, "" for 99).
- Loadout cross-check: `DefaultLoadout()[0].reserveAmmo == DefaultCarryFor( WEAPON_HKUSP )`.
- `ShouldDeployOnPickup`: (false,true) true; (false,false) false; (true,true) false; (true,false) false (all four branches).
- Armoury: `kQuantity == 1`; `Decide( kQuantity, ... )` never `Empty`; `Decide( 0, ... )` is `Empty`.

Exceptions: none thrown by these functions (no exception types in this codebase's game code); invalid input is covered by the
clamp cases above (negative carry, negative cap, unknown id, size < 1).

### 5.2 Smoke runs (design §7.3, E1-E13), logs saved to `evidence/`

Branches of the server glue each smoke run exercises:

- `ExtractAmmo`: new first copy (E2, E3), duplicate with room (E6, E8), duplicate at cap -> refused, nothing consumed (E8), dropped
  weapon pick-up adds clip only (E4), non-TF weapon HL path untouched (regression via `give` of a stock item if present).
- `TF_DropWeaponInBox`: G (E4), `give` swap (E3, reserve-kept), MP death (E11); box contains no ammo.
- Armoury: take (E7), take-ammo (E8), refuse-at-cap (E8), refuse-slot-full, dev `tf_dev_armoury 25 3` quantity 1 (E9), save/reload (E10).
- `FShouldSwitchWeapon`: holding a weapon -> no switch (E12, SP and MP), empty-handed -> deploy (E12, spawn in E2), `give` still selects (E12).
- E1 clean x64 build + all six self-test commands PASS; E13 no `Host_Error` anywhere (listen server with client B in E11/E12).
- Build / lint: `scripts\build-game.bat` clean x64 and the `TF_DEV_TESTS` build; no lint step exists. Coverage tooling does not exist
  here, so branch coverage is shown by the case list above plus the smoke-run logs; I will say so in the report.

## 6. Risks to keep in mind

Design R1-R4 (death loses the reserve; reserve without weapon after G; large ammo from a new duplicate; old saves). Extra: the
`TF_DEV_TESTS` row in `DefaultCarryFor` must compile in both configs; removing `tf_magazines` must not leave a stale include
(grep before build).

## 7. For the human to decide

Nothing blocks the plan: the design is fully confirmed. Points worth a glance before approving:

1. **Plan-level choice:** fork work is one branch/PR (`tf/p12m-ammo-max-carry`) covering all five behaviour changes, as the
   design lists them. Say if you would rather split the auto-switch change into its own task/PR.
2. **Coverage:** no coverage tool exists in this repo; the >= 80% rule is met by listing branch cases, not measured. Say if you
   want something else.
3. **Tag number:** `tf-base-36` assumes no newer tag appears before merge.
