# P13e — Primary weapon on the player's back: implementation plan (developer, 2026-11-30)

Authorised by the human (relayed by the coordinator): the design (every open question at the architect's default, design section 13; no existing test changes) and the CLAUDE.md convention of
design 3.5 are approved; for this batch the stop-for-approval gate on implementation plans is waived ("keep working, I only care about the final result").
`description.txt`: the DRAFT line was replaced by a change note (confirmation gate); nothing else changed.

## Changes

Fork `redplane/PrimeXT`, branch `tf/p13e-back-weapon` from `tf-base-54`, PR into `master`, merge, tag `tf-base-55`:

| Path | Change |
|---|---|
| `game_shared/weapons/tf_back_weapon.{h,cpp}` | new, pure: `Decide`, the `Placement` table (default + one row per Primary-slot weapon), the anchor bone chain, the render tag |
| `server/player.{h,cpp}`, `server/client.cpp` | `CBasePlayer::TF_BackWeaponId()`, the `TFBACK` log latch, `AddToFullPack` sets the id for players |
| `game_dir/delta.lst` | `entity_state_player_t` `playerclass` 4 -> 5 bits (the id, 0..31) |
| `client/tf_back_weapon_draw.{h,cpp}`, `client/CMakeLists.txt`, `client/entity.cpp`, `client/cdll_int.cpp` | the persistent per-slot entities, model cache, cvars `tf_backweapon` / `tf_backweapon_debug`, dev tuning cvars, calls from `HUD_CreateEntities`, `HUD_Init`, `HUD_VidInit` |
| `client/render/gl_studio_draw.cpp` | the follow-branch hook (about 40 lines): root = parent anchor bone x placement, then `StudioSetupBones` |
| `client/tf_weapons_selftest.cpp`, `client/tf_player_anim_selftest.cpp`, `TACTICAL_FORCE.md` | `TestBackWeapon`, `TestBackAnchor`, the P13e section |

`hl`, branch `features/p13e-back-weapon`: gitlink -> `tf-base-55`; `CLAUDE.md` (Conventions) and the identical "Project wiring - hl" blocks of `.claude/agents/architect.md` and `developer.md` (the product-owner file has no such block)
get the approved convention ("a new Primary-slot weapon adds a `tf_back_weapon` placement row"); `description.txt` note; this plan and `evidence/`. No FGD change (no new weapon), no import-script change, no new environment variable.

## Decisions taken (the design was inconsistent with the code, or left them open)

- **Network field: `playerclass`, not `iuser4`.** `HUD_TxferLocalOverrides` (`client/entity.cpp`) overwrites the local player's `iuser1..iuser4` with clientdata, so an `iuser4` id would never reach the local
  player's own third-person view (design 2 assumed it was free). `playerclass` is unused for players (`AddToFullPack` copies it only for non-players) and the delta entry is simply widened to 5 bits. The back entity keeps its own client-only tag in its `curstate.iuser4` (`kRenderTag`).
- **Bone setup:** instead of `StudioMergeBones` for the tagged entity, the hook sets `m_protationmatrix` to the root and calls the existing `StudioSetupBones` (its bone cache compares the root matrix, so a moving player recomputes).
- **Back entity index 0** (the renderer copies attachments to `GET_ENTITY( index )` when the index is above 0, which would overwrite the player's).
- **Placement tuning:** the anchor frame was measured in game (`tf_backweapon_debug 2`); the eight primaries were then tuned from screenshots. The `w_` models do not share an axis convention, so three weapons have their own angles (see `TACTICAL_FORCE.md`). Screenshots are not committed (CLAUDE.md: no large screenshots, and they show CS models).
- Dev tuning cvars `tf_dev_backweapon_ofs` / `_ang` exist in `TF_DEV_TESTS` builds only; `tf_dev_backweapon_print` was dropped (the placement rows are in one table).

## Test cases

`tf_weapons_selftest` `TestBackWeapon`: `Decide` (dead, observer, no-draw, no primary, primary active, pistol in hand, no active item, id above 31, negative id, id 31, every real primary with the pistol and when selected);
`PlacementFor` (default row for 0, unknown and negative ids; the AWP row), `HasOwnPlacement`; **every non-pistol registry weapon has its own row**; every value finite, in range, no duplicate rows; the render tag
round-trips every id and never collides with one; the anchor bone chain. `tf_player_anim_selftest` `TestBackAnchor`: `terror.mdl` has `Bomb` under `Bip01 Spine2`; `FindAnchorBone( NULL )` and a header with no bones give -1 (SKIP without the model).

## Existing tests touched

None.

## Database / environment

No database. No new environment variable.
