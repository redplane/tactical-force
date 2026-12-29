# P15cr.2: Spare magazines at spawn and carry limits: implementation plan

Developer, 2026-12-29. Approved under the human's standing authorisation ("Go ahead and I only care about the final result"), so this plan is
written and executed in one go. Follows `architecture-design.md` (D2.1 to D2.9) unchanged; the API names are exactly the design's.

## Changes

Fork `redplane/PrimeXT`, branch `tf/p15cr2-spare-magazines` from `tf-base-433`:
- new `game_shared/weapons/tf_magazines.{h,cpp}` (pure table, `Find`, `SpareAtSpawn`, `SpareRounds`, `CapFor`, `kMaxReserve`); added to the menu sources in `CMakeLists.txt`
  (the server and client glob `game_shared/weapons/*.cpp`).
- new `server/tf_magazines_server.{h,cpp}` (`ResetLimits`, `BeginEquip`, `EquipScope`, `GiveSpare`, `BeforeNewGun`, `OnGunRemoved`, `CapFor`, `NoteCapRefusal`,
  `LogSpawn`, `Limited`); `server/CMakeLists.txt`.
- `server/player.{h,cpp}`: fields `m_tfAmmoLimit`, `m_tfMagCounted`, `m_tfMagLoadoutTypes`, `m_tfMagEquipping`, `m_tfMagLimited`, `m_tfMagNextCapLog`; `Spawn` reset;
  `GiveAmmo` cap + cap log; `AddPlayerItem` hook; `AmmoX` short; `AmmoPickup` amount clamped to a byte.
- `server/user_messages.cpp` (`AmmoX` size 3), `client/ammo.cpp` (`MsgFunc_AmmoX` reads a short).
- `server/gamerules/gamerules.cpp` (`CanHaveAmmo`), `server/entities/armoury_entity.cpp` (`atCap`).
- `server/tf_loadout_server.{h,cpp}`: `Equip` (BeginEquip, EquipScope, LogSpawn), `TopUpReserve` (humans: `GiveSpare`), `ApplyHostagePenalty` (`OnGunRemoved`, secondary given in a scope).
- `server/tf_vip_server.cpp`: the VIP kit of a human brings the Deagle's spare magazines (BeginEquip, EquipScope, LogSpawn); a bot VIP keeps the full reserve.
- `TACTICAL_FORCE.md`: section "Spare magazines (P15cr.2)".
- No weapon is added: no FGD, loadout catalogue, back-weapon, ground or ballistics row changes. No cvar, no `tf_version.h` change.

`hl` repo, branch `features/p15cr2-spare-mags` (the worktree `hl-p15cr2-spare-mags`): this plan and the `game/primext` gitlink bump.

## Test cases

Client self-test `tf_loadout_selftest` (`client/tf_loadout_selftest.cpp`, test build), new:
- `TestMagazineTable`: spare per kind; 26 rows and the per-kind counts; `Find` of the knife, M61, flashbang, shield, C4, "", nullptr and an unknown name is nullptr;
  `SpareRounds` AK-47 60, AUG 60, AWP 20, MP5 90, TMP 90, USP 60, Python 30, M3 24, XM1014 21, Serbu 15, P90 150, knife 0, nullptr 0; USP + UMP-45 = 135; `KindName`.
- `TestMagazineTableCoversGuns`: every registry gun of class Pistol / Shotgun / Rifle / MarksmanRifle / SniperRifle / SubmachineGun has a row; every row names a registry gun.
- `TestMagazineSizesAgree`: every row's magazine equals `ItemInfo::iMaxClip`.
- `TestAmmoCap`: `CapFor( -1, 180 )` 180, `( 60, 180 )` 60, `( 0, 180 )` 0, `( 135, 100 )` 135.

Server `tf_test_loadout <n> <stage>` (`server/tf_loadout_test.cpp`), new stages, each run in single-player and on a listen server with bots:
`mags-spawn` (AK-47 + Glock 18 60 / 100, loaded, limits equal, plus one loadout per other kind, grenades unchanged), `mags-shared` (USP + UMP-45 135, MP5 + Glock 18 190, M3 + Serbu 39),
`mags-limit` (box and duplicate gun refill only to the limit), `mags-pickup` (P90 raises 5.7 mm by 150, a re-pick adds nothing, M4A1 then Galil 60 then 130, a type the loadout gave is not raised),
`mags-bot` (a bot has no limit and a box fills to `maxCarry`; multiplayer only), `mags-cleared` (a melee-only life: no reserve, every limit 0), `mags-penalty` (the hostage penalty removes the spare of the removed gun, the replacement USP brings 60),
`mags-vip` (the VIP kit's Deagle 35), `mags-wide` (P90 + Five-seveN 250), `mags-hud-ak|shared|wide` (loadouts in hand for the HUD screenshots).

## Existing tests touched (approved by the standing authorisation, goal Q12-Q17; each now pins the spare amounts for a human)

`tf_test_loadout` stages `full` (AK-47 60, Glock 100), `serbu` (Serbu 15, M3 + Serbu 39), `ninemm-shared` (MP5 + Glock 190), `beretta` (75, MP5 + Beretta 165), `p228` (65),
`shared` (MAC-10 + USP 150), `own` (guns: the summed spare of the type), `round-report` (Glock 100), `change` (AWP 20, Glock 100), and in `server/tf_vip_test.cpp` the `kit` stage (Deagle reserve = 35 instead of `maxCarry`). Bot stages are unchanged.

## Database impact

None. No environment variable. Network: `AmmoX` carries a short (both DLLs of the same build).

## Branch / PR plan

Fork PR from `tf/p15cr2-spare-magazines` into `master`, tag the next free `tf-base-N` (`git fetch --tags` first). Then the `hl` PR (`features/p15cr2-spare-mags`, base `main`, rebased on `origin/main`) bumps the `game/primext` gitlink and carries this folder. Own worktree and dist; evidence in the test build with `TF_LOADOUT_DIR` set; a real-build smoke run.
