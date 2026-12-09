# P15au.1: implementation plan (developer, 2026-12-10)

Task: `plans/2026-12-07_2026-12-11/p15au1-gun-base-burst-rounds/` (description.txt + architecture-design.md, design approved by the human 2026-12-10).
Phase: IMPLEMENTED (plan approved by the human 2026-12-10, including the 12 direct guns). Fork PR redplane/PrimeXT#187, tag `tf-base-186`.

## 0. Needs the human's decision

1. **Existing self-tests changed: none.** Nothing needs approval on that point. The four `CBaseWeaponContext` probes (`client/tf_trigger_selftest.cpp`
   `CTestWeapon` and `Probe`, `client/tf_weapons_selftest.cpp` two `Probe`s) keep compiling because the base keeps its constructor and API in this step.
   `TestChamberRule` keeps `CBaseWeaponContext *all[]` and the count of 26 registry weapons (it is not edited; `TestGunBase` has its own list).
2. **Design wording to confirm (small, no code effect):** the design says "the 12 direct guns" and lists them. They are USP, Colt Python, Glock 17, M3,
   FAMAS G2, MP7, P90, XM1014, AK-47, MAC-10, SG 552, M4A1 (12, verified in the tree). The scoped ones (AWP, AUG A1, AR-10, Dragunov, Scout, the
   test-build meter) go through `CScopedWeaponContext`; the dev primary goes through the USP. I assume this is right (no action unless you object).
3. **Open point O1 (design): do you want P15au.3** (move the gun data into `CBasePlayerGun`)? Architecture.md says it is already approved after the
   MP5, so I treat it as answered; this task does not touch it.
4. **`MakeBurst` argument type:** `rounds` is `uint8_t` with a `static_assert`/`IsValidBurst` limit of 2..3 (net field 2 bits). The MP5's 2-round
   burst (P15au.2) uses `MakeBurst( first, later, cycle, 2 )`. No decision needed; noted for P15au.2.

## 1. What P15au.2 (MP5) relies on from this task

- `CBasePlayerGun` in `game_shared/weapons/tf_gun_weapon.h`, constructor `( layer, canChamberRound, ejectsShells, ModeDef )`, all three explicit.
  The MP5 context derives from it and passes `MP5_CHAMBER, MP5_EJECTS_SHELLS, MP5_TRIGGER_MODES`.
- `tf_trigger::MakeBurst( firstGap, laterGap, cycle, rounds = kDefaultBurstRounds )` (default 3; the MP5 passes 2) and `kDefaultBurstRounds`.
- `CBasePlayerGun::BurstRounds()` / `SupportsBurst()` (the MP5 must report 2); `tf_trigger::BurstRoundsOf`, `SameBurst`.
- `CBaseWeaponContext::AsGun()` / `IsGun()`.
- `TestGunBase` in `client/tf_weapons_selftest.cpp`: its context list is "one per registry weapon" with a count check, so **P15au.2 must add the MP5
  to that list and to the expectation tables** (guns true, `BurstRounds() == 2`). I will leave a comment at the list saying so.
- The fork tag `tf-base-186` (assuming 185 is still the latest when I start; I take the real latest) is what P15au.2 branches from.
- Data stays on `CBaseWeaponContext` (no move), so the MP5 uses the same generic fields as the FAMAS/SG 552 do today.

## 2. Branches and PRs

- Worktree of `hl` at `D:\big-projects\hl\.claude\worktrees\p15au1` (branch `features/p15au1-gun-base`, from `main`). Its `game/primext` submodule
  checked out in the worktree; own `dist` / `.tools` there (never the user's `dist\x64`).
- Fork `redplane/PrimeXT`: branch `tf/p15au1-gun-base` from the latest `tf-base-N` tag (185 now); PR into `master`; merge; tag `tf-base-N+1`.
- `hl` PR into `main`: bumps the `game/primext` gitlink, adds this plan and the evidence. Not merged by me before the human reviews, except as the
  project rules allow after tests pass (no merge unless asked).

## 3. Changes (exact paths, in `game/primext/`)

New:
- `game_shared/weapons/tf_gun_weapon.h`, `game_shared/weapons/tf_gun_weapon.cpp`: `CBasePlayerGun` per design 3.2 (deleted default ctor, 4-arg ctor,
  `AsGun()` x2, `BurstRounds()`, `SupportsBurst()`). Picked up by the existing `file(GLOB ...)` of both DLLs (will verify the glob in both
  `server` and `client` CMake lists; if a list is explicit, add the file there and name it in the PR).

Changed:
- `game_shared/weapons/tf_trigger_mode.h`: `kDefaultBurstRounds`, `MakeBurst`, `BurstRoundsOf`, `SameBurst`, the `static_assert`, header comment (P15au.1).
  `BurstDef{}` keeps `rounds = 0`.
- `game_shared/weapon_context.h`: forward declaration `class CBasePlayerGun;`, `virtual AsGun()` (2 overloads) returning nullptr, `IsGun()`.
- `game_shared/weapons/{hk_usp,colt_python,glock17,m3,famas_g2,mp7,p90,xm1014,ak47,mac10,sg552,m4a1}.h` and `.cpp`: `#include "weapons/tf_gun_weapon.h"`,
  base `CBasePlayerGun`, init list `CBasePlayerGun( std::move( layer ), <W>_CHAMBER, <W>_EJECTS_SHELLS, <W>_TRIGGER_MODES )`. Where a `.cpp` calls
  `CBaseWeaponContext::Holster()` (M3, XM1014 and any other) it stays valid (indirect base), unchanged.
- `game_shared/weapons/tf_scoped_weapon.h` and `.cpp`: base `CBasePlayerGun`, forwarded init list. `CScopedWeaponContext::Holster` keeps calling `CBaseWeaponContext::Holster()`.
- `game_shared/weapons/famas_g2.h`, `sg552.h`: `*_BURST_DEF` become `tf_trigger::MakeBurst( 0.05f, 0.10f, 0.55f )`, plus
  `static_assert( tf_trigger::SameBurst( ..._BURST_DEF, tf_trigger::BurstDef{ 3, 0.05f, 0.10f, 0.55f } ), ... )`; CS citation comments kept.
- `client/tf_weapons_selftest.cpp`: new `TestGunBase`, called next to `TestChamberRule()` (line ~3914).
- `TACTICAL_FORCE.md` (fork): "Gun base (P15au.1)" paragraph: hierarchy, burst-rounds property and default 3, the P15au.3 follow-up.

`hl` repo: gitlink bump, `plans/.../implementation-plan.md` (this file, with the list above kept current), evidence notes. No engine, mainui, content, FGD,
loadout, back-weapon or ground-row change (no new weapon). No database diagram (none exists). No new environment variables, no README table change.

## 4. Test cases

New `TestGunBase` (test build only, in the existing `#ifdef TF_DEV_TESTS` area of `tf_weapons_selftest.cpp`; built like `TestChamberRule`: one
context per registry weapon plus the `Count()` check "a new weapon must be added here"):

1. Count: contexts == `tf_weapon_registry::Count()`.
2. Guns: `IsGun()` true for USP, Colt Python, Glock 17, AWP, M3, FAMAS G2, AUG A1, AR-10, MP7, P90, Dragunov, XM1014, AK-47, MAC-10, SG 552, M4A1,
   Scout, meter; false for knife, dev melee, M61, flashbang, three dev grenades, C4. (The dev primary is not a registry row; I will also construct
   it separately if the registry does not list it, since it is a gun by inheritance.)
3. Registry agreement: per registry row, `IsGun()` == (class in Pistol, SubmachineGun, Rifle, Shotgun, SniperRifle, MarksmanRifle, or `weapon_meter`).
4. `AsGun()` identity, const and non-const: equals `static_cast<CBasePlayerGun*>`; nullptr for a non-gun (both overloads).
5. `BurstRounds()`: 3 for FAMAS G2 and SG 552; 0 for every other gun; `SupportsBurst()` agrees (both branches of `BurstRoundsOf`).
6. Default: `MakeBurst( a, b, c ).rounds == 3`; `MakeBurst( a, b, c, 2 ).rounds == 2`; `BurstRoundsOf( kFullAutoOnly ) == 0`; `BurstRoundsOf( kSemiOnly ) == 0`;
   `BurstDef{}.rounds == 0`.
7. Regression pin: `SameBurst( FAMASG2_BURST_DEF, BurstDef{ 3, 0.05f, 0.10f, 0.55f } )` and the SG 552 equivalent; `SameBurst` false when each of the four
   fields differs (one probe per field).
8. Validity: `IsValidBurst( MakeBurst( 0.075f, 0.075f, 0.55f, 2 ))` true; `IsValidBurst( MakeBurst( 0.05f, 0.1f, 0.55f, 4 ))` false; rounds 1 false.
9. Compile-time: `static_assert`s in the headers (default 3; FAMAS and SG 552 unchanged).

Existing tests touched: none (see section 0.1). All existing self-tests, including the trigger/burst tests and registry rows pinning `burst.rounds == 3 / 0`,
must pass unchanged. I will compare the self-test totals in the log against a baseline run on the untouched `tf-base-185` build.

## 5. Verification and evidence (worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`)

1. `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` clean; the self-test log shows `TestGunBase` and unchanged totals.
2. SP `fy_dust_c11`, `tf_dev_melee_only 0`, `tf_test_give famasg2`: Burst (T), three pulls -> three `TFBURST start ... left=2` and 9 `TFSHOT`; the SG 552 the same;
   Full-Auto held fire unchanged.
3. MP (`+maxplayers 4`, second client, one bot): same two weapons, no crash, no `Host_Error`.
4. Real-build smoke: SP and MP map load, fire one weapon, no `Host_Error`.
Agent runs: no mouse capture / focus steal (per the run.bat switch), never the user's game or dist.

## 6. Risks

- Header-only ripple: `weapon_context.h` change recompiles everything (build time only).
- `CBasePlayerGun() = delete` plus `AssignedWeaponID<T>` specialisations on `CBaseWeaponContext` are unaffected (they key on the derived type).
- A weapon I missed re-parenting would show up as `IsGun()` false in `TestGunBase` (registry agreement check), so it fails loudly.

## 7. Result (implemented)

- Fork PR `redplane/PrimeXT#187` (branch `tf/p15au1-gun-base` from `tf-base-185`), merged, tag **`tf-base-186`**. hl branch `features/p15au1-gun-base` (worktree `D:ig-projects\hl-p15au1`, own dist) bumps the gitlink.
- As planned; `tf_gun_weapon.cpp` is picked up by the existing GLOB of both DLLs (no CMake edit). No existing test changed.
- Test build: every `*_selftest` 0 failed (`evidence/sp-selftests.txt`; `tf_weapons_selftest` 1037 passed incl. the 14 `TestGunBase` checks). SP and MP (host + second client + a bot):
  FAMAS G2 and SG 552 in Burst, 3 pulls each = 3 `TFBURST start ... left=2` and 9 `TFSHOT mode=burst`; Full-Auto held fire unchanged (`evidence/sp-burst.txt`, `evidence/mp-host.txt`).
  The second client's connection is shown by the bot taking slot 3 (no separate client log). Real build smoke SP and MP: no `Host_Error` (`evidence/real-sp.txt`, `evidence/real-mp.txt`; the real build logs no `TFSHOT` lines).
- Environment note: the worktree dist got the missing dev assets (p_awp, p_famas-g2, p_c4, ammo models) copied no-clobber from the main install (read only) so the P13p precache self-test passes.
- For P15au.2: see section 1; `TestGunBase` list in `client/tf_weapons_selftest.cpp` must get the MP5 (expect `BurstRounds() == 2` via `MakeBurst( ..., 2 )`); also the `TestChamberRule` and `TestRateOfFireTable` lists each have the same count check.
