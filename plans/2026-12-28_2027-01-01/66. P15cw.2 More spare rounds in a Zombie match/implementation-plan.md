# 66. P15cw.2 More spare rounds in a Zombie match: implementation plan

Status: IMPLEMENTED (plan approved by the human 2027-01-01). Fork PR redplane/PrimeXT#475, tag tf-base-474. Design: `architecture-design.md` (READY, approved 2027-01-01).

## Branch / PR plan
- Fork `redplane/PrimeXT`: branch `tf/p15cw2-zombie-spare-rounds` from the latest `tf-base-N` tag; PR into `master`, merge, tag `tf-base-N+1`.
- `hl` repo: branch `features/p15cw2-zombie-spare-rounds` from `main`, PR bumping the `game/primext` gitlink, plus this task folder.
- Work in a worktree and a separate dist, never the user's `dist\x64`; evidence runs set `TF_LOADOUT_DIR` to a scratch folder (`<worktree>\.tools\loadout`) and use the test build.

## Changes (fork `game/primext`)
1. `game_shared/weapons/tf_magazines.h/.cpp` (pure): add `enum class Context { Normal, Zombie }`, constants `kZombieRifleAmmoSpare` 90, `kZombie9mmSpare` 120, `kZombie12GaugeSpare` 56, `SpareFloor( Context, const char *ammo )` (Zombie: 556nato, 762x39, 762nato 90; 9mm 120; 12gauge 56; else 0) and `TypeSpareAfter( Context, int fromGunsSoFar, const char *classname )` (Normal: fromGunsSoFar + SpareRounds; Zombie: max( that, floor ); clamp `kMaxReserve`; class not in table -> fromGunsSoFar). Kept as the single reusable rule so task 68 (infection drop pick-up) calls it unchanged. `SpareAtSpawn`, `SpareRounds`, the table and `tf_ammo_packs` untouched.
2. `server/tf_magazines_server.cpp/.h`: `GiveSpare` uses `TypeSpareAfter( ctx, m_tfAmmoLimit[idx] - m_tfMagBought[idx], class )` (packs are added after guns), `ctx = tf_zombie_server::MatchOn() ? Zombie : Normal`; `BeforeNewGun` raises the limit by `TypeSpareAfter( ctx, 0, class )` for a type the loadout did not give; log `TFMAG zombie-floor player= type= guns= spare=` when the floor raised a type. `OnGunRemoved` unchanged (hostage penalty only, never in a Zombie match), comment added. Reserve is set from the new limit exactly as today; bots keep `maxCarry`.
3. `client/tf_loadout_selftest.cpp`: new `TestZombieSpareRounds`, registered in the runner (test build only).
4. `server/tf_zombie_test.cpp`: new live stage `tf_test_zombie ammo` (test build only, `#ifdef TF_DEV_TESTS`).
5. `game/primext/TACTICAL_FORCE.md`: short note under the zombie / magazine sections. No FGD change (no new weapon), no catalogue/table rows, no new env vars, no DB, `tf_version.h` untouched.

## Test cases
`TestZombieSpareRounds` (pure):
- `SpareFloor`: Zombie 556nato / 762x39 / 762nato 90, 9mm 120, 12gauge 56; Zombie 45acp, 57mm, 46x30, 338mag, 357sig, 50ae, 357mag 0; Normal every type 0; null ammo 0.
- `TypeSpareAfter` Zombie from 0: M4A1, FAMAS, SG 552, Galil (90, not 70/105), AUG, AR-10, AK-47 90; Scout, Dragunov 90; Glock, Elites, MP5, TMP 120; M3, XM1014, Serbu 56; M3 then Serbu 56 (39 < 56); USP 60, P90 150, MP7 90, AWP 20 unchanged; Glock then MP5 190 and MP5 then Glock 190.
- `TypeSpareAfter` Normal equals `SpareRounds` for every table row, USP + UMP-45 = 135.
- Clamp at 999; class not in table returns `fromGunsSoFar`; null classname.
- Existing P15cr.2 tests unchanged and still pass.

`tf_test_zombie ammo` (live, Zombie match, `TFZOMBIETEST ammo case= ... PASS|FAIL`): (a) M4A1 + Glock 90 / 120; (b) AK-47 + Elites 90 / 120; (c) Galil + TMP 90 / 120; (d) MP5 + Glock 9x19 190; (e) AUG + USP 5.56 90, .45 60; (f) Scout + USP 7.62 NATO 90; (f2) M3 + Serbu 56, XM1014 + USP 56, M3 with 1 pack 64; (g) M4A1 with 2 packs 150 reserve and limit; (h) picked-up M4A1 with a USP loadout limit 90; (i) a bot reserve = maxCarry.

Branch coverage: every branch of `SpareFloor` (each ammo, default, null, Normal) and `TypeSpareAfter` (Normal, Zombie floor wins, sum wins, clamp, unknown class) is hit above; the server `GiveSpare` / `BeforeNewGun` Zombie and Normal paths by the live stage plus the Team Deathmatch run.

## Existing tests touched
None.

## Verification / evidence (short, per "go faster")
- Clean x64 test build; `tf_loadout_selftest` all pass.
- `tf_test_zombie ammo` in a Zombie match, Classic round and Nemesis round (about 3 rounds); same loadout in Team Deathmatch shows 60 / 100 (unchanged).
- One real-build smoke run (`scripts\smoke-map.bat`, quiet logcheck, no `Host_Error`).
- Single-player: a Zombie match is multiplayer only; SP spare rules unchanged (stated in the PR).

## Database / env
No schema change, no new environment variables.

## As built (differences from the plan)
- Added `m_tfMagGuns[MAX_AMMO_SLOTS]` (`server/player.h`): the guns' normal spare per ammo type, before the Zombie floor. Needed so a second gun of one type adds to the normal sum, not to the floored value (Glock + MP5 stay 190, M3 + Serbu 56). `GiveSpare` / `BeforeNewGun` use it; cleared by `ResetLimits`.
- `tf_test_zombie ammo` runs in any mode: in a Zombie match it expects the floors, otherwise today's numbers (the Team Deathmatch evidence). Case (h) uses a loadout with no primary (a second primary cannot be picked up); case (i) checks the bot has no limit (-1) and the type's own cap (a bot spawns with a partial reserve, unchanged).

## Evidence (test build, scratch TF_LOADOUT_DIR, own worktree and dist, de_dust2_cz, 3 bots)
- `evidence/test-build-classic.txt`, `test-build-nemesis.txt`: tf_loadout_selftest 459 passed 0 failed; `tf_test_zombie ammo` 14 of 14 cases PASS in the Zombie Classic and Zombie Nemesis runs.
- `evidence/test-build-tdm.txt`: same stage in Team Deathmatch: all PASS with today's numbers (5.56 60, 9x19 100, 12-gauge 24, pick-up limit 60).
- `evidence/real-build-smoke-logcheck.txt`: real build (`build-game.bat x64`, kind game), multiplayer Zombie run with bots, `logcheck engine --quiet`: engine log OK (0 warnings).
