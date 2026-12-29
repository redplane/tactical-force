# P15cr.3: Buying extra magazines in the loadout: implementation plan

Developer, 2026-12-29. Approved under the human's standing authorisation ("Go ahead and I only care about the final result"): written and executed in one go.
Follows `architecture-design.md` (D3.1 to D3.7); API names as in the design. Prices approved: pistol 1, SMG 2, rifle 3, marksman 3, sniper 4, Primary shotgun 2, Serbu 1.

## Changes

Fork `redplane/PrimeXT`, branch `tf/p15cr3-buy-mags` from `tf-base-434`:
- `game_shared/weapons/tf_magazines.{h,cpp}`: `ExtraCost( Kind )`, `ExtraCostFor( class )`, `SpareText`.
- `game_shared/tf_loadout_choice.{h,cpp}`: `Loadout::extraMags[kMagSlots]`, `kMagSlots`, `kMaxExtraMags`, `MagSlotIndex`, `kWireVersion` 4 + `kBaseWireVersion` 3, `WireFieldCount( 4 ) == 11`,
  `ParseWire` reads v4 (BadCount on a bad extra), `BuildWire` writes v4 only when a count is not 0, `SlotCost` adds the magazines, the BadCount text for a Primary / Secondary slot.
- `game_shared/tf_loadout_profile.{h,cpp}`: `Loadout::mags[2]`, JSON keys `primaryMags` / `secondaryMags`, `StepExtraMags`, `CountResult::NotMagSlot`, reset on a different gun / Remove (`PlaceWeapon`, `TryPlace`, `ClearSlot`), `WireForLoadout` / `ToChoice` carry the counts.
- `server/tf_loadout_server.{h,cpp}`: `Give` passes the slot's extras to `TopUpReserve( pl, class, extraMags )` -> `GiveSpare`; the `TFMAG extra` log; the hostage penalty passes the bought magazines to `OnGunRemoved`.
- `server/tf_magazines_server.{h,cpp}`: `OnGunRemoved( pl, class, extraMags = 0 )`.
- `menu/tf_loadout_menu.{h,cpp}`: two magazine cards in the Equipment filter with "-" / "+" (`OnExtraMags`), the slot rows read `SpareText`, the evidence command `tf_dev_loadoutmenu mags`, the state line.
- `TACTICAL_FORCE.md`: section "Buying extra magazines (P15cr.3)".
- No weapon is added: no FGD, catalogue, back-weapon, ground or ballistics row. No cvar, no `tf_version.h` change.

`hl` repo, branch `features/p15cr3-buy-mags`: this plan and the `game/primext` gitlink bump.

## Test cases

Client `tf_loadout_selftest` (new): `TestMagazineCosts` (every kind and every gun row, knife / grenade / shield / null / unknown 0), `TestMagSpareText`, `TestLoadoutMagWire` (v3 parses 0, v4 parses 1 / 2, 0 / 0 writes v3, 1 / 0 writes v4, round trip,
-1 / 11 / x / empty / leading zero / extra on an empty slot / 10 fields are refused, longest v4 70), `TestLoadoutMagCost` (AK-47 5 + 3 + USP 2 = 10; +1 USP mag = 11 over; AWP 6 + 4 = 10; MAC-10 + USP = 8; knife free; Serbu 7),
`TestLoadoutMagProfile` (old file loads +0 and writes no key; set / round trip; `StepExtraMags` Set / OverBudget / OutOfRange / NotMagSlot / Empty / NoProfile; different gun and Remove reset; hand-edited value refused; over-budget refused).
Server `tf_test_loadout <n> <stage>` (new, SP and MP): `mags-bought`, `mags-bought-shared`, `mags-bought-cleared`, `mags-budget`, `mags-apply`, `mags-bought-penalty`, `mags-hud-bought`, `mags-hud-both`.

## Existing tests touched

- `tf_loadout_selftest` `TestLoadoutArmorWire`: the line pinning `WireFieldCount( 4 ) == 0` and `kWireVersion == 3` now pins `WireFieldCount( 4 ) == 11`, `WireFieldCount( 5 ) == 0`, `kWireVersion == 4`, `kBaseWireVersion == 3` (version 4 is the point of this task; a 0 / 0 wire stays the v3 text).
- Task 28's two untested stages (`round-report` in `tf_loadout_test.cpp`, the VIP `kit` stage in `tf_vip_test.cpp`) are run in the evidence and fixed if they fail.

## Database impact

None. No environment variable. The profile JSON gains two optional keys (backward compatible).

## Branch / PR plan

Fork PR `tf/p15cr3-buy-mags` into `master`, tag the next free `tf-base-N` (`git fetch --tags` first, merge master if it moved). Then the hl PR (`features/p15cr3-buy-mags`, rebased on `origin/main`) bumps the gitlink and carries this folder. Own worktree and dist; evidence in the test build with `TF_LOADOUT_DIR` set; a real-build smoke run.

## As built (differences from the plan)

- The new server stages live in their own function `RunBoughtMagStage` (the `else if` chain of `Cmd_f` hit the compiler's nesting limit); the usage string lists them.
- The spawn log for the bought magazines is one extra line `TFMAG extra player=<n> primary=<k>(<class>) secondary=<k>(<class>)` (the `TFMAG spawn` lines show the reserve and limit that include them).
- The hostage penalty passes the bought magazines of the removed gun to `OnGunRemoved` (extra argument, default 0), so a removed gun takes its bought magazines out of the limit too (`mags-bought-penalty`).
- Existing tests touched: `TestLoadoutArmorWire` / `TestLoadoutWireParse` pins (version 4 is valid now, version 5 is the unknown one; `WireFieldCount( 4 ) == 11`, `kWireVersion == 4`), and task 28's `round-report` stage (grenade count 1 + 1: the stage's v1 setup wire has the default count since P15bv.4; it was 2 + 2 before; the Glock 100 check of task 28 is correct). Task 28's VIP `kit` stage passes unchanged (run on `as_oilrig` with the human as VIP: Deagle 35 / 35).
- SP has no rounds (`tf_dev_round_restart`: "the game mode has no rounds"), so `round-report` is a multiplayer stage.
- Evidence (kept in the git-ignored `.tools/evidence` of the worktree): self-tests 419 passed 0 failed in SP and MP; `mags-*` stages ok in SP and MP; loadout screen screenshots; HUD 30 / 90 (AK-47 + 1) and 30 / 204 (MAC-10 + USP with extras); an older `loadouts.json` loaded with +0 and saved without the new keys until a count was set; real-build smoke on `de_dust2_cz` (`logcheck` OK).
