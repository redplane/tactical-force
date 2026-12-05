# P15af implementation plan (developer, 2026-12-06)

Task: M61 grenade: the 6-animation grenade set (`holster_pulledpin`), switch with the pin pulled, damage 150 / blast 8 m, throw 12 m (15 m running forward).
Design: `architecture-design.md` (confirmed). The human relayed (2026-12-06) "Defaults are ok, keep doing the work, I will verify once done in game", and asked the
developer to proceed straight to implementation without stopping for plan approval.

## Decisions recorded ([human] 2026-12-06)

| # | Decision |
|---|---|
| Q-P1 | The pin is put back: the grenade is kept, the count is unchanged, nothing is thrown or dropped. |
| Q-P2 | The pin is back in at frame 40 (1.333 s) of `holster_pulledpin` (the model's `pinpull.wav`); killed before it the grenade leaves the hand live, after it it is safe and lost with the body. |
| Q-P3 | A switch during `pullpin` waits for its end, then `holster_pulledpin` plays; the switch wins, no throw. |
| Q-P4 | 12 m / 15 m are measured on the floor the thrower stands on, from the release point to the first floor impact, at the best angle. |
| Q-P5 | "Running forward" is linear from 0 to the full run speed (range = 12 m + 3 m x f). |
| Q-P6 | The screen-shake radius is 18 m (8 m blast + 10 m). |
| Q-P7 | G (drop) while the pin is out stays refused (until the pin seats). |
| 5.3 | The existing-test changes of the design section 5.3 are approved. |

## Branches / PRs

- Fork `redplane/PrimeXT`: `tf/p15af-m61-pulled-pin` from `tf-base-158` -> PR into `master`, merge, tag `tf-base-159`.
- `hl`: `features/p15af-m61-pulled-pin` (worktree `D:\big-projects\hl-p15af`, own dist, own `.tools`) bumps the `game/primext` gitlink to `tf-base-159`
  and carries the convention changes (CLAUDE.md, the three `.claude/agents/*.md` wiring blocks), the sprint index row and this folder.

## Changes (fork, `game/primext`)

| File | Change |
|---|---|
| `game_shared/weapons/tf_weapon_anim.{h,cpp}` | `GrenadeRole::HolsterPulledPin` (label `holster_pulledpin`), 6 roles |
| `game_shared/weapons/tf_shoot_anim.h` | `SequenceFps( hdr, seq )` (the pin-seat time is frame / fps of the model) |
| `game_shared/weapons/tf_grenade.{h,cpp}` | `Def::throwRange` / `runThrowRange` (+ `IsValid`), `State::PinReturning` (6), `PinOut( s, phaseLeft )`, `BusyLeft` (Armed, PinReturning -> 0), `Step` (queued switch wins at the end of `pullpin`; `Armed` + queued switch never releases; `PinReturning` -> Idle), `NetState`, `StateName`; `LandingSpeedFor`, `LandingRange`, `RunFraction`, `RangeFor`, `ThrowVelocity`; removed `kMaxThrowRangeM`, `kMaxThrowRange`, `MaxThrowSpeed`, `LaunchVelocity`, `kArmedBusy` |
| `game_shared/weapon_context.{h,cpp}` | `GrenadeHolsterRole()` / `OnGrenadeHolsterStart()` hooks; `HolsterLength` / `StartHolster` use one role; the `TFGREN holster` log gets `role=` |
| `game_shared/weapons/tf_grenade_weapon.{h,cpp}` | `GrenadeHolsterRole`, `OnGrenadeHolsterStart` (Armed -> PinReturning), `PinSeatTime`, pure `PinSeatFrame` / `FallbackPinSeatTime`, `IsPinOut`, `ThrowInProgress`, `ReleaseForDeath` by `IsPinOut`, `AdvanceTimers` logs `TFGREN pin-seat`, `Holster` logs `safe why=holster-pulledpin` |
| `game_shared/weapons/m61.{h,cpp}` | 150 / 8 m / shake 18 m, `M61_THROW_RANGE_M` 12, `M61_RUN_THROW_RANGE_M` 15, `M61_HOLSTER_TIME` 0.8, `M61_HOLSTER_PULLEDPIN_TIME` 2.733, `M61_PIN_SEAT_FRAME` 40, `M61_PIN_SEAT_TIME` 1.333; comments |
| `server/tf_player_grenade.cpp` | `TF_ThrowPlayerGrenade` -> `ThrowVelocity` (run speed from `tf_speed`, release height above the feet), the spin, the `throw-aim` log |
| `server/player.cpp` | drop-refusal log reason by `IsPinOut()` |
| `server/game.cpp` (test build) | `tf_test_grenade`: explosion / shake distances from the `Def` row, death during `holster_pulledpin`, the switch with the pin out (real `SelectItem`, multi-item), the throw range checks; stage `runthrow` |
| `client/tf_grenade_selftest.cpp` (test build) | the new checks and the approved rewrites of design 5.3 |
| `TACTICAL_FORCE.md` | "Player grenades" section updated |

hl repository: `CLAUDE.md` and `.claude/agents/{architect,developer,product-owner}.md` ("Grenade animation set" and "New grenade type" bullets, identical),
the sprint index `plans/2026-12-07_2026-12-11/architecture.md` (P15af row), this folder.

No FGD change (no new weapon), no new data file (M61 `ground` row stays), no `import-dev-assets.bat` change (`call :skin m-61` copies the new model), no
database, no environment variable, no engine change.

## Test cases

All in the test build only (`TF_DEV_TESTS`).

- `tf_grenade_selftest` (client): table row (8 m / 150 / 18 m shake / 12 m / 15 m, `IsValid` for the ranges), `LandingSpeedFor`, `LandingRange`, best-angle sweep for
  h = 0, 30, 64, 100, `RunFraction`, `RangeFor`, `ThrowVelocity` (standing 12.0, full run 15.0, walk 13.4, backward < 12, strafing, power, 1000 random inputs),
  blast falloff 150 / 75 / 0, shake 18 m, `Step` (queued switch at the end of `pullpin`, Armed with a queued switch, PinReturning), `BusyLeft`, `PinOut`, `NetState`,
  `StateName`, six labels / mask 63, the installed model (six sequences, lengths 0.8 / 2.733, tilt on `holster_pulledpin`, loop idle, pin-seat frame at 30 fps),
  `TestM61Context` (Armed not busy, role, PinReturning timeline, net round trip, reselect, queued switch during pullpin, fallback lengths).
- `tf_test_grenade <n>` (server, SP and MP): explosion at half the radius and past it, shake at 0 / 20 / 50 / 96 % of the radius and past it, death during
  `holster_pulledpin` before / after the seat, the real `SelectItem` switch with the pin out (USP with 2 M61 and dev-grenade-2 carried, then USP -> dev-grenade-2 -> M61),
  the throw landing 12 m standing / 15 m at a full run / never beyond at 400 u/s, backward, or any pitch.
- Evidence runs (SP `tf_grenadetest`, MP listen server with a second client, real-build smoke) under `evidence/`.

## Existing tests touched (approved, design 5.3)

`tf_grenade_selftest.cpp`: `TestGrenadeTable` (M61 row), `TestThrowPhysics` (rewritten), `TestBlastFalloff`, `TestShakeFalloff`, `TestGrenadeStep` (BusyLeft / PinOut lines),
`TestGrenadeAnimSet` (6 labels, lengths), `TestM61Context` (Armed busy, holster note), `TestGrenadeModelsComplete` (message); `server/game.cpp` `tf_test_grenade`
(explosion / shake distances).

## Known deviations from the design

- The client self-test cannot start the real switch (`HandleWeaponSwitch`) because `GrenSim` has no readable model (`HolsterLength` 0); the switch with the pin out is
  covered by the server `tf_test_grenade` (real `SelectItem`, real model) and by the live runs, and the client side by the `OnGrenadeHolsterStart` / `PinReturning`
  timeline in `TestM61Context`.
- The `armedswitch` stage is not added: `tf_test_grenade <n> armed`, then `tf_test_grenade <n> select <code>` while the pin is out, is the same live run.

## Database impact / new environment variables

None.

---

# Implementation report (2026-12-06)

Fork PR `redplane/PrimeXT#160` (branch `tf/p15af-m61-pulled-pin` from `tf-base-158`), merged, tag **`tf-base-159`**. Worktree `D:\big-projects\hl-p15af` with its own `dist` and
`.tools` (the user's `dist\x64` untouched, no running game killed, all runs `TF_NO_MOUSE=1`).

## Results

- Clean x64 **test** build and clean x64 **real** build: no errors.
- `tf_grenade_selftest` **135 passed, 0 failed** (installed `v_m-61.mdl` read: six sequences, holster 0.8 s, holster_pulledpin 2.733 s, 30 fps, pin-seat frame 40, loop idle,
  tilt on `holster_pulledpin`). Every other suite 0 failed (weapons 956, anim 86, trigger 687, player_anim 180, accuracy 339, bot 391, mode 165, npc 372, hud 192, crosshair 211,
  scope 139, occlusion 54, nav 145, corpse 35, eye 71, view_tilt 23, bomb 288, minimap 122, studio_blend 19, meter 61). `evidence/sp-selftests.txt`.
- `tf_test_grenade 1` PASS single-player (`sp-selftests.txt`); `tf_test_grenade 1` and `2` PASS multiplayer (`mp-host.txt`), including the death-during-`holster_pulledpin`,
  real `SelectItem` switch with the pin out (USP, 2 M61, dev-grenade-2 carried; USP -> dev-grenade-2 -> M61) and the throw-range checks (12.00 m standing, 15.00 m at a full run,
  never beyond at 400 u/s or any pitch, running backward 6.2 m).
- Live SP (`evidence/sp-throws.txt`): standing first floor impact (`TFGREN bounce n=1 dist=`) 9.5 / 11.0 / 11.5 / 11.7 / 11.6 / 11.3 / 9.7 m at view pitch -10 / -20 / -25 / -31 / -35 /
  -40 / -50, never above 12.0 m; running (`run=0.994`) 14.3 / 14.7 / 14.6 m at -25 / -31 / -35, never above 15.0 m; crouched (h = 40.5 u) cap 409 u/s, range 12.00 (`sp-pin-switch.txt`).
- Live SP pin-out switch (`sp-pin-switch.txt`): Fire held, key to the USP: `TFGREN holster role=holster_pulledpin len=2.7333`, `pin-return seat=1.3333`, `pin-seat` at 1.333 s,
  `safe why=holster-pulledpin`, `TFSWITCH complete`, M61 count 2 (unchanged), nothing thrown; switch back: `draw`, pin in. Switch during `pullpin`: `TFSWITCH defer`, `defer-due`,
  `holster_pulledpin`, NO release, count 2. Switch from Idle: plain `holster` 0.8 s. Normal throw unchanged.
- Live MP (`mp-host.txt`, `mp-client2.txt`): client 2 through the real `weapon_hkusp` command: server `holster role=holster_pulledpin`, `pin-return`, `pin-seat`, `safe`; client 2
  prediction `pin-seat`, `safe` and `TFMODELSOUND weapons/pinpull.wav` in step; during-pullpin switch: no throw; client 2 running throw `run=0.994 range=14.98`; the host switch too.
  No `Host_Error`.
- NPC blast (`sp-npc.txt`): a Black Ops NPC killed on the stairs by the M61 (`dmg=150.0 radius=315.0`), `TFNPC corpse settled ... gap=0.0 ... floorz=16.0`, `TFCORPSE settled supported=5/5`.
  The side screenshots of the old P15ac camera spots did not frame the body any more (map / camera drift), so the corpse evidence is the log lines; the rule itself is untouched.
- Real-build smoke SP and MP (`real-sp.txt`, `real-mp-host.txt`, `real-mp-client2.txt`): `give m-61`, pin-out switch (`holster_pulledpin`, `pin-seat`, `safe`), throw, explosion
  (`radius=315.0 dmg=150.0`), second client the same; `tf_grenade_selftest`, `tf_test_grenade`, `tf_dev_grenade_fuse` and `give dev-grenade-1` are unknown; no `Host_Error`.

## Deviations from the design

- `armedswitch` stage not added (see above); `runthrow` sends `+forward` to the client (a forced button set in `ItemPostFrame` is applied after the movement and never ran the player);
  `tf_test_grenade <n> stuff -forward` stops it.
- The client self-test starts the pin-out holster through `OnGrenadeHolsterStart()` (no readable model in `GrenSim`); the real switch is in the server self-test and the live runs.
- Environment note: this machine's `Downloads` sources of the AWP, FAMAS G2 and C4 are gone, so `scripts\import-dev-assets.bat` skips them. The worktree dist copied those dev assets
  from the older `hl-p15ac` dist (never committed) so the weapons suites run as before; without them `tf_weapons_selftest` / `tf_trigger_selftest` report 1 failed each (missing models).
- A rolling grenade travels further than 12 m after the first impact (rest 13.4 to 15.8 m standing, 18.7 to 19.9 m running): the 12 m / 15 m cap is the first floor impact
  (Q-P4), bounce constants unchanged.
