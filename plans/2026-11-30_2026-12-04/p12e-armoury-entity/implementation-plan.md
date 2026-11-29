# P12e implementation plan: armoury_entity gives Tactical Force weapons

**Approval:** the human said "just do, I only care about the final result" (2026-11-29, relayed by the main session). This plan gate is treated as approved in advance; implementation follows the architect's design (`architecture-design.md`, status ready) without changes to its contract.

## Changes

Fork `redplane/PrimeXT` (`game/primext`), branch `tf/p12e-armoury-entity` from `tf-base-27`, PR into `master`, tag `tf-base-28` on the merge:

| Path | Change |
|---|---|
| `game_shared/weapons/tf_armoury.{h,cpp}` | new pure module: `Find`/`Count`/`At` (items 10, 11, 25, 29), `SanitizeCount`, `Decide` + `TouchResultName`, `Tally`/`Reset`/`NoteKept`/`NoteRemoved`/`Format`/`MapTally` (globbed into both DLLs) |
| `server/entities/armoury_entity.{h,cpp}` | new `CArmoury` (`armoury_entity`): `KeyValue` (`item`, `count`), `Spawn` (removal of unmapped items), `ArmouryTouch`, `Hide`, save fields `m_iItem`, `m_iCount` |
| `server/player.{h,cpp}` | `CBasePlayer::TF_GiveNewItem` (GiveNamedItem that reports success and removes a refused leftover) |
| `server/world.cpp`, `server/client.cpp` | tally reset in `CWorld::Spawn`; one summary line in `ServerActivate`; `TF_DEV_TESTS`-only `tf_dev_armoury <item> [count] [distance]` in `ClientCommand` |
| `server/game.cpp` | `TF_DEV_TESTS`-only `tf_test_health <client#>` (prints health, used for the optional M3 damage check) |
| `client/tf_weapons_selftest.cpp` | new `TestArmoury` (new function, no existing assertion touched) |
| `TACTICAL_FORCE.md` | new section "armoury_entity on Counter-Strike maps (P12e)" |

`hl` repo, branch `features/p12e-armoury-entity` from `main`: gitlink bump to `tf-base-28`, `README.md` paragraph, this folder (`implementation-plan.md`, `evidence/`). No script or content change.

No DTO, endpoint, migration or schema is involved. No new environment variable.

## Test cases

Self-tests (`tf_weapons_selftest`, `TestArmoury`): `Find` (4 rows, models, every other value -1..40 and 99 is nullptr, `Count`), registry link (ids 18, 21, 16, 26), `SanitizeCount` (0, -3, 1, 3), `Decide` (Empty, TakeAmmo, RefuseAtCap, RefuseSlotFull for Colt-with-USP and M3-with-AWP, TakeWeapon, cap ignored for a free slot), `TouchResultName` (5 names and out of range), `Tally`/`Format` (the fy_dust_c11 distribution as the exact line, `other x2`, nothing removed, `Reset`, 16-byte truncation, null/zero buffer).

Smoke runs (design section 8.3, E1 to E12, `developer 2`): SP on `fy_dust_c11` (summary line, M3 take, AWP refused, duplicate at cap and with room, count 3, USP duplicate, Colt refused then taken after the drop, unmapped and count 0/-2 via `tf_dev_armoury`), save and load, missing AWP model, listen server with a second client (two players on one armoury, no respawn, restart), plus the optional M3 pellet damage on the second client.

## Existing tests touched

None. No registry, ammo, profile or filter row is added.

## Database impact

None. No DB diagram.

## Environment variables

None.

## Judgement calls (planned)

- `tf_dev_armoury` takes an optional third argument, the distance in front of the player (default 64; 0 = at the feet), so a single-player test does not have to walk; the dev-only `tf_test_health` is added for the damage check. Both are `TF_DEV_TESTS` only.
- The `SetObjectCollisionBox` override listed in the design is not added: `UTIL_SetSize` gives the same (-16 -16 0)-(16 16 16) box through the base class.
- `UTIL_PrecacheOtherWeapon` is not called from the armoury (it is not declared in a header and `W_Precache` already precaches all four weapons).
