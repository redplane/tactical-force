# P15x: rate of fire range per weapon: implementation plan

Status: IMPLEMENTED (phase 2 done; fork PR redplane/PrimeXT#145 merged, tag tf-base-144). Original: phase 1 (plan only). Contract: `architecture-design.md` (READY, Q-X1..Q-X4 answered). No code is written before approval.

## 1. Branches and PRs

- Worktree: `D:\big-projects\hl-p15x` (new, from `origin/main`; its own `dist\x64`, test build + dev assets via `scripts\import-dev-assets.bat`). The
  `hl-p15s` worktree is not reused (it sits on the merged `features/p15w-aug-a1`). Never build or run in `d:\big-projects\hl\dist\x64`.
- Fork `redplane/PrimeXT`: `tf/p15x-rate-of-fire` from tag `tf-base-143`; PR into `master`, merge, tag `tf-base-144`.
- hl: `features/p15x-rate-of-fire` from `origin/main`; PR into `main`: the gitlink bump to `tf-base-144`, this folder (plan + evidence),
  and the already-written `CLAUDE.md` + `.claude/agents/{product-owner,architect,developer}.md` convention line (Q-X4, moved from the main
  checkout's uncommitted edits into the worktree, same text). No engine change.
- Fork commits carry no `Backport-of` trailer (new feature).

## 2. Changes (fork, `game/primext`)

| File | Change |
|---|---|
| `game_shared/weapons/tf_rate_of_fire.h`, `.cpp` | new, namespace `tf_rate_of_fire`, exactly the 4.1 signatures (`MakeRange`, `IsDefined`, `Pick`, `NeedsPick`, `FromState`, `IntervalFor`, `ShotInterval`, `RangeFor`, `kMaxRpm` 2000, `kNetBits` 11). Pure, no engine calls. |
| `game_shared/weapon_context.h/.cpp` | members `m_iMinRateOfFire`, `m_iMaxRateOfFire`, `m_iRateOfFire` (default 0); `SetRateOfFireRange`, `RateOfFireRange`, `RateOfFire`, `HasRateOfFire`, `PickRateOfFire` (logs `TFROF pick`), `ApplyRateOfFireState`, `ShotInterval`. No change to `ReloadAnimOver()` / `GetIdleIn()` (Q-X3). |
| `game_shared/weapons/aug_a1.h/.cpp` | `AUGA1_MIN_RPM 650`, `AUGA1_MAX_RPM 750` (`[human] P15x`); `auga1::ShotCycle( zoomed, rpm )`; constructor `SetRateOfFireRange`; `PrimaryAttack` uses `ShotCycle( zoomed, RateOfFire() )` (Q-X1 A); `TFSHOT fire` gains `rpm= next= t=`. |
| `server/weapons.h/.cpp` | `CBasePlayerWeapon::TF_EnsureRateOfFire( why )`; called in `AddToPlayer` ("give", also logs `TFROF keep` on re-pick) and at the top of `ItemPostFrame` ("late"); datadesc custom field `m_iRateOfFire` (save, read back through `ApplyRateOfFireState`). Roll `RANDOM_LONG( min, max )`; test build: `tf_dev_rof_force` replaces it. |
| `server/client.cpp` | `GetWeaponData`: `data->iuser4 = ctx->m_iRateOfFire` for every weapon. |
| `client/weapon_predicting_context.cpp` | Read: `ApplyRateOfFireState( data.iuser4 )` + `TFROF net` log on change; Write: `data.iuser4 = m_iRateOfFire`. |
| `game_dir/delta.lst` | `weapon_data_t`: `DEFINE_DELTA( iuser4, DT_INTEGER, 11, 1.0 )` after `iuser3` (verify the field name and the copy by `build-game.bat`). |
| `server/game.cpp` (`#ifdef TF_DEV_TESTS`) | cvar `tf_dev_rof_force`; command `tf_test_rof <client#> [setup [rpm] \| report]`. |
| `client/tf_trigger_selftest.cpp`, `client/tf_weapons_selftest.cpp` | new tests (section 3). |
| Build lists | add `tf_rate_of_fire.cpp` to the client and server DLL sources (client `CMakeLists.txt` lists sources by file; the server lists `weapon_context.cpp` by path; confirm whether `game_shared/weapons/*.cpp` is globbed and add it where it is not). |
| `TACTICAL_FORCE.md` | new section "Rate of fire (P15x)" (properties, pick rule, `ShotInterval`, `iuser4` 11 bits, logs, `tf_dev_rof_force`, `tf_test_rof`, AUG row 650-750, Q-X1 A, Q-X3). |

No FGD, back-weapon, ground-row, `import-dev-assets.bat` change (no new weapon or model). No database, API or env var change.

## 3. Test cases

All in the test build only (`TF_DEV_TESTS`). Every branch of `tf_rate_of_fire` is covered.

`client/tf_trigger_selftest.cpp`
- `TestRateOfFireRules`: `MakeRange` (650,750) kept / (750,650) swapped / (0,750), (650,0), (-5,700) -> none / (650,5000) -> max 2000; `IsDefined` true+false; `Pick` undefined -> 0, roll below / inside / above; `NeedsPick` (defined, 0) true, (defined, 700) false, undefined false; `FromState` undefined -> 0, raw 0 and -3 -> 0, 600 -> 650, 800 -> 750, 700 -> 700; `IntervalFor` 600/750/650/0; `ShotInterval` rpm 0 -> fallback, 700 -> 60/700; `RangeFor( WEAPON_AUGA1 )` = 650/750, `RangeFor( WEAPON_AK47 )` none; `kMaxRpm <= (1 << kNetBits) - 1`.
- `TestRateOfFireAugContext` (`AugSim`, RPM applied through `ApplyRateOfFireState`): new context has range 650/750, RPM 0 (client never picks), interval = fallback; 750 RPM held 1 s: 12 to 13 rounds, gaps >= 0.08 s minus a frame; 650: 10 to 11 rounds; 3 s at 700: mean gap 60/700 +- 0.01; **shoot animation does not gate fire** (rounds 2..n fire while `ShootAnimOver()` is false, each round moves `m_flShootAnimEnd`); zoomed gap equals unzoomed (`ShotCycle( true, 700 ) == ShotCycle( false, 700 )`, `ShotCycle( true, 0 ) == 0.135`); Semi never two rounds closer than 60/RPM; R during animation queued and T refused with `animation` (P12i kept); idle due at the end of the last animation; Holster + Deploy keep RPM; sustained accuracy still `100 - N` floored at 70.
- `TestRateOfFireUndefinedWeapons`: AK-47 with `ApplyRateOfFireState( 700 )` stays 0 and fires at `AK47_CYCLE_TIME`; a default `Probe : CBaseWeaponContext` has range 0/0 and `ShotInterval( x ) == x`.

`client/tf_weapons_selftest.cpp`
- `TestRateOfFireTable`: one context per registry weapon (count == `tf_weapon_registry::Count()`), only the AUG A1 defined, range == `RangeFor( id )`, RPM starts 0.
- `TestRateOfFireDelta`: `delta.lst` has `weapon_data_t.iuser4`, unsigned, `DT_INTEGER`, multiplier 1, 11 bits (SKIP if the file cannot be read).

Server `tf_test_rof` (SP and MP, prints the active rules class; every line `TFROFTEST <mode>: ok|FAIL`): AUG rpm in [650, 750], USP 0; drop AUG with USP carried -> box holds same instance, re-pick keeps the same RPM (D-a), client has both; second `weapon_auga1` while carrying one leaves the RPM unchanged (D-b); 30 strip + give cycles all in range with >= 2 distinct values; `tf_dev_rof_force 712` -> 712, 900 -> 750, 0 -> random. `setup [rpm]` / `report` for live runs.

Existing tests touched: **none** (`TestAugContext` runs on a client context with no pick, so it keeps using the CS cycle). If one turns out to need a change, I stop and ask.

## 4. Verification and evidence (saved under `evidence/`)

1. Clean x64 test build and real build (`scripts\build-game.bat x64 test`, `scripts\build-game.bat x64`).
2. `tf_trigger_selftest` and `tf_weapons_selftest`: 0 failed; other suites keep their counts.
3. SP (`fy_dust_c11`, cfg modelled on the P15w evidence cfgs): `tf_test_rof 1` PASS; setup 650 and 750, fire a magazine unzoomed and zoomed, `TFSHOT` gaps average 0.0923 / 0.08 s; `TFRELOADQ queued` when R is pressed in the animation; drop and re-pick -> `TFROF keep`.
4. MP (`+deathmatch 1 +maxplayers 4`, second client, bot): `tf_test_rof 1` and `2` PASS on multiplayer; independent picks via armoury and `give`; client `TFROF net` equals the server pick; client predicted shots match server `TFSHOT` count; host drop, client 2 picks up -> `TFROF keep` with the host's RPM; bot pick and fire.
5. Real-build smoke SP and MP: `TFROF pick` appears, `tf_test_rof` / `tf_dev_rof_force` absent, no `Host_Error`.
All runs: `TF_NO_MOUSE=1`, `TF_EXPECT_KIND` set, `run.bat` 1600x900, worktree dist only.

## 5. Open points for the human

- None blocking. Two notes: (a) the client and server DLLs must be the same build (new delta field, as in P13n / P14v); (b) the `CLAUDE.md` / agent-file line is moved into the P15x PR from the main checkout's uncommitted edits (the main checkout is left as is).

## 6. Results (phase 2)

- Fork: `redplane/PrimeXT` PR #145 (branch `tf/p15x-rate-of-fire` from `tf-base-143`), merged, tag `tf-base-144`. The build lists needed no change: `game_shared/weapons/*.cpp` is globbed into both DLLs (`tf_rate_of_fire.cpp` compiled in the server and client builds).
- Extra deviation from the plan text: `tf_test_rof` includes `weapons/aug_a1.h` in `server/game.cpp` (for the range constants). The Semi self-test bound is "a round every 9 frames at most" (the sim fires at the 60 / 700 s gap, rounded up to whole frames), not the rough 8-12 rounds first written.
- Self-tests (test build, `evidence/log-selftests.txt`): `tf_trigger_selftest` 655 -> 688 passed, 0 failed; `tf_weapons_selftest` 945 -> 950 passed, 0 failed; every other suite unchanged (`tf_weapon_anim` 83, `tf_accuracy` 339, `tf_player_anim` 180, `tf_hud` 169, `tf_crosshair` 211, `tf_scope` 139, `tf_occlusion` 54, `tf_bot` 379, `tf_mode` 116, `tf_bomb` 288, `tf_nav` 145, `tf_corpse` 35, `tf_npc` 372), 0 failed. No existing test changed.
- SP (`evidence/log-play-sp.txt`, `analysis-sp.txt`, cfg `p15x_sp.cfg`, map `fy_dust_c11`): `tf_test_rof 1` PASS on single-player; 650 RPM held a magazine unzoomed and zoomed: mean gap 0.0926 / 0.0927 s (648 RPM); 750 RPM: 0.0805 s both (745 RPM); R during the shoot animation `TFRELOADQ queued`, the reload starts when it ends; real `drop` + touch gives `TFROF keep` with the same rpm.
- MP (`evidence/log-play-mp.txt`, `analysis-mp.txt`, cfg `p15x_mp.cfg`, `+deathmatch 1 +maxplayers 4 +map de_dust2_cz`, two SyPB-style bots as the other players): `tf_test_rof 1` and `tf_test_rof 2` PASS on `multiplayer` (including another player taking the dropped AUG: same instance, same rpm). Host at 700 RPM held: 30 server `TFSHOT fire`, 30 client-predicted `TFWANIM shoot`, 30 server `TFWANIM shoot` (no doubled or missing shot), mean gap 0.0857 s = 700 RPM; client `TFROF net` equals the server pick. A bot given an AUG logs its own pick (`p=2`).
- Real build smoke (`evidence/log-real-sp.txt`, `log-real-mp.txt`, cfg `p15x_real.cfg`): `TFROF pick` and `TFROF net` appear, AUG fires at the pick (734 RPM achieved for 739 / 741 picked), `tf_test_rof` and `tf_dev_rof_force` are unknown commands, no `Host_Error` / `Sys_Error`.
- Not done: a second real xash3d client (a networked human client) was not run; "client 2" in the MP run is a bot, and the client-side prediction / `TFROF net` check is on the listen-server host's own client.
