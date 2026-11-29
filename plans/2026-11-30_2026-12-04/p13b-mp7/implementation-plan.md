# P13b — HK MP7: implementation plan (developer, 2026-11-30)

Status: **approved and implemented** (human answers relayed by the coordinator: HUD slot, "keep working"). Design: `architecture-design.md` (ready; section 14 resolutions; section 8.1 changes approved
2026-11-30). `description.txt`: DRAFT line replaced by a change note (confirmation gate); nothing else changed.

## Changes

### Fork `redplane/PrimeXT` — branch `tf/p13b-mp7` from `tf-base-51`, PR into `master`, merge, tag `tf-base-52`

| Path | Change |
|---|---|
| `game_shared/weapons/mp7.{h,cpp}` | new: `CMP7WeaponContext : CBaseWeaponContext` (id 22, 30 + chamber, 0.075 s, reload 2.63 s, kick via `tf_recoil::CsKickBack`, `WriteNetExtra`/`ReadNetExtra`, `FallbackShootAnimLength` 0.667 s, "mp5" deploy extension, dry-fire sound); constants cited `[RGD] file:line` or `[human]`; `mp7_e` |
| `game_shared/item_info.h` | append `BULLET_PLAYER_46X30_MP7` (= 17) |
| `game_shared/weapons/tf_ballistics.cpp` | bullet row: 26 / 0.84 / 8192 |
| `game_shared/weapons/tf_ammo.cpp` | row id 21 `46x30` ("4.6x30mm", MaxCarry 120, box 30, `ammo_46x30`) |
| `game_shared/weapons/tf_carry.cpp` | row 22: DefaultCarry 90 |
| `game_shared/weapons/tf_accuracy.cpp` | live `Shots` profile `kMP7` (copy of `kFixtureMP5Navy`) + registry row; no `SustainedFor` row (defaults 1 / 70 / 1.5 s) |
| `game_shared/weapons/tf_weapon_registry.{h,cpp}` | `WeaponClass::SubmachineGun` (value 5, name `"submachine-gun"`, keeps the dynamic crosshair) + the MP7 row (Semi + Full-Auto, default Full-Auto) |
| `game_shared/weapons/tf_player_anim.{h,cpp}` | `ForClass( SubmachineGun )` = `{ hip nullptr, scoped nullptr, reload true }`; `Resolve` uses the deploy extension when `hip` is null |
| `game_shared/weapons/tf_armoury.cpp` | append row `{ 0, "weapon_mp7", w_ model, "MP5 Navy" }` (`At( 7 )`) |
| `game_shared/weapons/tf_weapon_assets.h` | path macros only if missing |
| `server/weapons/weapon_mp7.{h,cpp}` | new: `CMP7`, `LINK_ENTITY_TO_CLASS( weapon_mp7 )`, precache, `ammo_46x30` via the `tf_ammo` row |
| `server/weapons.cpp`, `server/entities/armoury_entity.cpp`, `server/client.cpp` | include / precache / comment / `give` list (through the registry) |
| `client/events/mp7_fire_event.{h,cpp}`, `game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp` | fire sound, shell (P11h flag), **no tracer, no EF_MUZZLEFLASH light** (D12); event factory case; prediction registration |
| CMake source lists | new .cpp files |
| `TACTICAL_FORCE.md` | section "HK MP7 (P13b)" |
| `client/*selftest*.cpp` | new cases and the approved 8.1 changes (below) |

### `hl` — branch `features/p13b-mp7` from `main`, PR into `main`

- `content/tactical-force/tactical-force-cs.fgd` (**CRLF kept, verified with `file`**): `armoury_entity` item 0 relabelled
  `"weapon_mp7 (CS MP5 Navy) [TF]"`; header comment updated (item 0 HK MP7 added to the kept-items line). Listed in this plan and in the PR.
- `content/tactical-force/sprites/weapon_mp7.txt` (select icons `640hud1`/`640hud4`; ammo icon rect re-measured, P12h).
- `content/tactical-force/events/mp7.sc` (fire event, as the AR-10's).
- `scripts/import-dev-assets.bat`: all-or-nothing MP7 block (design section 9, 13 sources, hash-pinned), header comment, env list, total file count,
  exit-code text. Assets reach a dev install only through this script; nothing committed.
- `README.md`: `TF_MP7_ADDON_DIR` row in the Environment Variables table.
- `game/primext` gitlink to `tf-base-52`; `evidence/` in this folder (smoke logs).
- `plans/.../p13b-mp7/description.txt` change note (already done, CRLF kept).

## Test cases (in-game self-tests, `TF_DEV_TESTS` build; no automated suite exists)

- `tf_weapons_selftest.cpp` `TestMP7`: registry row (code, class name, id 22, HUD name, modes Semi+FullAuto default FullAuto, class SubmachineGun);
  `Find( 0 )` gives `weapon_mp7` + w_ model + csName "MP5 Navy", `At( 7 )`, linked to the registry row; `Find( 1 )`, `Find( 3 )` stay unmapped; ammo row 21
  (name, MaxCarry 120, box 30, unique id/name); DefaultCarry 90 <= MaxCarry; ballistics 26 at 0, `26 x 0.84^(d/500)` truncated at 500/1000/2000/4096,
  0 past 8192, head/stomach/leg multipliers; chamber reload table (5+30 -> 31+4, 0+30 -> 30+0, 31 -> no reload).
- `tf_accuracy_selftest.cpp` `TestMP7Profile`: `GetProfile( 22 )` Shots with CS numbers; spread over shots 0..10 standing equals the fixture's `mp5Expect`;
  air x5 tier; decay after 0.4 s; cap 15; `SustainedFor( 22 )` = defaults.
- `tf_trigger_selftest.cpp` `TestMP7Context`: Full-Auto repeats at 0.075 s, Semi latches, T cycles Semi <-> Full-Auto (no Burst), armoury default Full-Auto.
  `TestMP7ModelLength`: shoot anim length from the installed v_ model = 0.667 s (SKIP if not installed), fallback constant equal.
- `tf_player_anim_selftest.cpp`: `ForClass( SubmachineGun )` hip null / reload true; `Resolve( set, false, "mp5" )` = `"mp5"`; Pistol/Shotgun still nullptr
  (regression); `terror.mdl` has `ref_aim_mp5`, `ref_reload_mp5`, `crouch_reload_mp5` (SKIP without the model).
- `crosshair_selftest.cpp` `TestMP7Crosshair`: Spread gap model opens on shots and recovers.
- Branch coverage: every new `if`/`switch` in `mp7.cpp`, `tf_player_anim.cpp` (hip null vs non-null) and the new rows is hit by the cases above.
  Not unit-testable: the client event drawing and server entity spawn (covered by the smoke runs).
- Smoke (logged in `evidence/`): clean x64 `scripts\build-game.bat`; SP `fy_dust_c11`: item-0 pick-up (`TFARMOURY take item=0 weapon=weapon_mp7`), a full
  magazine in Full-Auto, Semi switch, tactical reload (31) and empty reload (30), `TFSHOT hit` damage at three distances; listen server (`+maxplayers 4`)
  with a second client: shots and `p_` model visible, no `TFSPREAD` mispredicts; no `Host_Error`. v_ mirrored view check (R-3, report only).

## Existing tests touched (all five approved by the human, design 8.1)

1. `tf_trigger_selftest.cpp:208` `Count() == 7` -> `8`.
2. `tf_weapons_selftest.cpp:498-499` `ById( 21 ) == NULL` -> `ById( 22 )`; `tf_ammo::Count() == 5` -> `6`.
3. `tf_weapons_selftest.cpp:1343` add `i != 0` handling to the "unmapped" check and **remove `!Find( 0 )`** (the loop at ~1340-1343).
4. `tf_weapons_selftest.cpp:825, 1345` `tf_armoury::Count() == 7` -> `8`, add `At( 7 ).item == 0`.
5. `tf_weapons_selftest.cpp:~1414-1420` class-name and `HidesHipCrosshair` checks gain the SubmachineGun case.

Beyond 8.1 I expect possibly touching `hud_panels_selftest.cpp` only by **adding** a case if needed (it does not count weapons); I will stop and ask if any
other existing check fails.

## Database impact

None (no database, no diagram).

## Environment variables

New, optional, no secret: `TF_MP7_ADDON_DIR` (pack folder with `models\` and `sound\`; default the Downloads path in design section 6), read only by
`scripts\import-dev-assets.bat`; documented in the README table. `CS_ROOT` reused.

## Branch / PR plan

1. Fork: `tf/p13b-mp7` from `tf-base-51` -> PR into `redplane/PrimeXT` `master` (ready for review, backport trailers not applicable) -> merge after
   build + self-tests + smoke are green -> tag `tf-base-52`.
2. `hl`: `features/p13b-mp7` from `main` (no unmerged dependency; P13a / P12z are merged) -> PR into `main` with the gitlink bump, FGD, sprite txt, event
   script, import script, README, plan and evidence. Merge allowed after tests pass (standing authorisation).

## Needs a human decision / flags

1. **HUD weapon slot and position** for the MP7 are not in the design. Proposal: Primary slot, the lowest free position after the current weapons
   (checked against `hud_panels_selftest` P12t table). Say if you want a specific position.
2. **Reload animation 2.314 s vs CS reload 2.63 s** (D10): keeps the CS value; the weapon idles 0.3 s after the animation. Already approved with the design;
   mentioned only so it is not a surprise.
3. Nothing else blocks; the approved 8.1 list matches the current line numbers (verified in the tree at `tf-base-51`).

## Decisions and deviations recorded during implementation

- **HUD slot and position (human, 2026-11-30: "For mp7, it is primary weapon"):** Primary slot (`iSlot` 0, key 1), `iPosition` 6, the lowest free primary position (0 dev primary, 1 AWP, 2 M3, 3 FAMAS, 4 AUG, 5 AR-10). Weight 25 (CS MP5 Navy).
- **Import block is 14 files, not 13** (the design table lists 14 rows): script total 109 -> 123.
- **Existing tests changed beyond the five approved (design 8.1), all mechanical "new weapon row" whitelists, flagged in the PR:**
  1. `tf_accuracy_selftest.cpp` `TestGetProfile` (ids with a profile): add `i != WEAPON_MP7`.
  2. `tf_trigger_selftest.cpp` `TestModeTable`: the "every other row is Semi only" loop skips the MP7 row (a new `mp7Rows == 1` count), as for the FAMAS and AUG.
  3. `tf_trigger_selftest.cpp` `TestArmouryMode`: the MP7 gives Full-Auto.
  4. `tf_weapons_selftest.cpp` `tf_ammo::ById` "nobody else" list: 21 -> 22 (a second place besides the 8.1 row 2 line).
  5. `tf_weapons_selftest.cpp` "every registry weapon has a world model path": an MP7 branch.
- `Resolve` in `tf_player_anim` now also treats a set with a null `hip` as "keep the deploy extension" (design D4).
- `DamageAtDistance` has no 8192 cut-off for the power falloff (only the trace distance limits it), so the design's "0 past 8192" is not asserted.
- `TestMP7ModelLength` reports SKIP (not a failure) when the model is not installed, as the design says (the AR-10's version fails).
- Sprite txt ammo rect `48 72 24 24` (the CS 9 mm icon cell in `640hud7`), not re-measured pixel by pixel.
