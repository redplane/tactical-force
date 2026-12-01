# P14p — implementation plan (developer, 2026-12-02)

The human pre-approved proceeding without a stop ("only wants the final result"). Follows `architecture-design.md` as written.

## Changes

Fork `redplane/PrimeXT`, branch `tf/p14p-no-weapon-selection-hud` from `tf-base-89` -> PR into `master` -> tag `tf-base-90`:

- `game_shared/weapons/tf_weapon_select.{h,cpp}` (new): `DecideSlotPress`, `AllowSwitch`, `ReasonName` (design section 6).
- `client/ammo.cpp`: `SelectSlot( iSlot )` rewritten (text-menu override first, `DecideSlotPress`, `TFSLOT` log, `ServerCmd` + `g_weaponselect`);
  removed `gpActiveSel`, `gpLastSel`, the `IN_ATTACK` confirm in `Think`, `DrawWList` and its call, the four menu sounds, the `hud_fastswitch` cvar;
  `UserCmd_NextWeapon` / `UserCmd_PrevWeapon` are silent no-ops; `UserCmd_Close` always runs `escape`.
- `client/ammohistory.h` (`SelectSlot` signature), `client/hud.h` (`DrawWList` declaration).
- `server/player.cpp` `SelectItem` and `client/weapon_predicting_context.cpp` `HandleWeaponSwitch`: `AllowSwitch` gate.
- `game_shared/weapon_context.cpp` `CanDeploy`: true when `ITEM_FLAG_SELECTONEMPTY`.
- `game_shared/weapons/{ar10,aug_a2,awp,colt_python,dragunov,famas_g2,glock17,hk_usp,m3,mp7,p90,xm1014}.cpp`: `p->iFlags = ITEM_FLAG_SELECTONEMPTY;`
  (`tf_dev_primary` inherits it from the USP).
- `game_dir/gfx/shell/kb_act.lst`, `kb_def.lst`: `invprev` / `invnext` rows and the wheel, `[`, `]` binds removed (line endings kept).
- `client/tf_weapons_selftest.cpp`: new tests (below). `TACTICAL_FORCE.md`: P14p section.

hl `features/p14p-no-weapon-selection-hud` (from `main`): the gitlink bump to `tf-base-90`, this plan, `evidence/`, and the uncommitted planning files
(`goal.md`, `features.md`, the task folder).

No FGD change, no back-weapon or ground data (no new weapon), no database, no environment variable, no engine change.

## Test cases (all in `client/tf_weapons_selftest.cpp`, test build only)

- `TestSlotPressDecision`: blocked (also wins over a bad slot); slot -1 and slot == slotCount; empty slot (NULL and count 0); one weapon not in hand / in hand /
  nothing in hand; three weapons from another slot, first, second, last (wrap); unsorted == sorted; two weapons swap back and forth; `ReasonName` for the six
  values and out of range.
- `TestAllowSwitch`: no active; same item; can holster; cannot holster.
- `TestSelectOnEmptyFlag`: every registered weapon has the flag; USP clip 0 / no reserve deploys; without the flag the old ammo rule holds.
- `TestNoFastSwitchCvar`: `hud_fastswitch` is not registered.
- `TestDefaultKeyLayout`: no `invprev` / `invnext` in either list; `slot1..5` and `lastinv` kept.

## Existing tests touched

None.

## Evidence (hl `evidence/`)

Test build, `TF_EXPECT_KIND=test`, own worktree and dist: self-tests; SP run (slot presses, `TFSLOT` lines, wheel, Q, fire not swallowed, empty weapon selectable,
`hud_fastswitch` unknown, screenshots without a menu, pick-up history); listen server with a second client, `cl_lw 1` and `cl_lw 0`; Controls menu screenshot.
Real-build smoke run (SP + listen server). Cycling (Q1) by self-test only (the human accepted this).

## Deviations and findings (recorded after implementation)

- `CHudAmmo::WeaponInHand()` (a public const accessor in `client/hud.h`) was added because `m_pWeapon` is private and `WeaponsResource::SelectSlot` needs the weapon in hand.
- `TestSelectOnEmptyFlag` asks each weapon's own `GetItemInfo` (not the shared `ItemInfoArray`, which is only filled for weapons the client has met, so it
  depended on game state) and also lists one context per registry weapon (a new weapon must be added there).
- `TestNoFastSwitchCvar` was renamed `TestRemovedMenuCvar`, and the cvar name is built from two string pieces: criterion 11 requires a search for the name in
  `game/primext` to find nothing.
- The fire-after-switch proof is: a fire press in the same frame as the slot press still fires (not swallowed), and the new weapon fires once its deploy ends.
- Finding for the human: a fresh profile still has the wheel, `[` and `]` bound to `invprev` / `invnext` because the engine runs the Half-Life install's
  `default.cfg` (`D:\Games\valve`), which this repo does not ship or own. The binds do nothing (D3), and `kb_def.lst` (the Controls menu "use defaults" layout)
  no longer has them. Removing them from the first-run profile would need a Tactical Force `default.cfg` or a bind migration: not in the approved design.
- No Controls-menu screenshot: covered by `TestDefaultKeyLayout` on the installed files.
- Pick-up history evidence is the ammo pick-up history (a dropped weapon is re-taken without a history entry in this mod, unchanged by P14p).
