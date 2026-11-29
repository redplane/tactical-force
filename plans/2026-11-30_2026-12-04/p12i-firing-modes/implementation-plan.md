# P12i implementation plan: firing modes (Semi / Full-Auto) and no reload during the shoot animation, queued

- **Task:** `plans/2026-11-30_2026-12-04/p12i-firing-modes/` (F12.9). Contract: `description.txt` (revised 2026-11-29) and `architecture-design.md`. Neither is edited here.
- **Approval:** the plan gate is **pre-approved**. The human said "just do, I only care about the final result" (2026-11-29); the main session relayed it and told this agent to treat the implementation-plan gate as approved in advance and to record that here. The four behaviour changes of the design (M3 no longer repeats on held Fire; an early reload is queued; the automatic reload waits for the last-round animation; the AWP zoom stays down while a reload is queued or pending) are pre-approved by the same instruction.
- **Stop rule:** the design changes no existing self-test. If one has to change, the work stops and goes back to the main session instead of editing it.

## 1. Baseline (re-read at `tf-base-31`, because the design was written on P12g's unmerged tree)

- Fork `redplane/PrimeXT` master = `tf-base-31` (P12h, PrimeXT#31); `hl` main gitlink = `tf-base-31` (hl PR #42).
- `awp.cpp` `ItemPostFrameBegin` (P12g, merged): `UpdateKick()` first, then the zoom-resume `if`. `Reload()` clears `m_fResumeZoom` and the kick only when a reload really starts. Both match the design's description.
- `weapon_context.cpp` `ItemPostFrame`: the chain `IN_ATTACK2` / `IN_ATTACK` (honours the latch only when `IsSemiAuto()`) / `IN_RELOAD` / no-button branch (auto-switch and auto reload) exactly as design section 4.5 "Today". The design's line numbers are not used; edits were made by content.
- Differences found against the design: none that change the design. Two details settled in code: (a) the Full-Auto test mode uses a test-only weapon context driving the real `ItemPostFrame`; (b) the M3 reload keeps `m_fInSpecialReload` as its "reload running" marker, so "a reload began" is measured as `m_fInReload || m_fInSpecialReload` going from false to true.

## 2. Changes

### Fork `redplane/PrimeXT`, branch `tf/p12i-firing-modes` from `tf-base-31`, PR into `master`, tag `tf-base-32`

| File | Change |
|---|---|
| `game_shared/weapons/tf_trigger_mode.h` | new, pure: `TriggerMode`, `ModeMask`, `ModeDef`, `kSemiOnly`, `kLegacyAuto`, `IsSingleKnownMode`, `IsSupported`, `IsValidDef`, `TrySet`, `FromState`, `ModeName`, `ShouldFire`, `LatchAfterAttack` |
| `game_shared/weapons/tf_shoot_anim.h` | new, pure: `SequenceLength( studiohdr_t *, seq )` = `( numframes - 1 ) / fps`, `FrameLength`, `kTimerStep` |
| `game_shared/weapons/tf_reload_gate.h` | new, pure: `Due`, `In`, `Out`, `Decide`, `AutoReloadDue` |
| `game_shared/weapon_context.{h,cpp}` | constructor takes a `ModeDef`; private current mode with `GetTriggerMode`/`SetTriggerMode`/`ApplyTriggerModeState`; non-virtual `IsSemiAuto`; `m_flShootAnimEnd`, `m_fReloadQueued`, `SendShootAnim`, `ShootAnimOver`, `CancelQueuedReload`; `ItemPostFrame` reload gate, Semi latch after every attack and the automatic-reload rule; `Holster` and `DefaultDeploy` clear queue and block; `TFRELOADQ`, `TFANIM`, `TFTRIGGER` logs |
| `game_shared/weapon_layer.h`, `server/server_weapon_layer_impl.{h,cpp}`, `client/client_weapon_layer_impl.{h,cpp}` | `GetViewModelSequenceLength`; client free function `TF_ClientSequenceLength` |
| `game_shared/weapons/hk_usp.*`, `colt_python.*`, `awp.*`, `m3.*` | `<X>_TRIGGER_MODES` + `static_assert`, fallback shoot-animation constants, `FallbackShootAnimLength`, `SendShootAnim` in the shot path, `IsSemiAuto` overrides removed; AWP `awp::DecideZoomResume` and `ReloadPending()`; M3 `Reload` timer check on `m_flNextSecondaryAttack` |
| `game_shared/weapons/tf_weapon_registry.{h,cpp}` | `WeaponEntry::triggerModes` (last member), `FindById` |
| `server/client.cpp` | `GetWeaponData` sends the three free fields and `iuser2` for every weapon; dev-only `tf_dev_trigger` command (`TF_DEV_TESTS`) |
| `server/player.cpp` | `UpdateWeaponTimers` counts `m_flShootAnimEnd` down |
| `server/weapons.cpp` | save field `m_iTriggerMode` through the accessors |
| `client/weapon_predicting_context.cpp` | read/write the new fields, count the timer down, `TFANIMSYNC` log in the desync corrector |
| `client/tf_trigger_selftest.cpp` (new), `client/CMakeLists.txt`, `client/hud_spread_debug.cpp` | the `tf_trigger_selftest` suite (`TF_DEV_TESTS` only) and its registration |
| `TACTICAL_FORCE.md` | new section "Firing modes and the reload rule (P12i)"; M3, AWP, USP and Colt bullets updated |

`delta.lst`, the engine and content are unchanged. Network use: `weapon_data_t.m_flNextReload` (shoot-animation timer), `m_fInZoom` (queue), `m_iWeaponState` (mode), `iuser2` (latch, now for every weapon).

### `hl`, branch `features/p12i-firing-modes` from `main`, PR into `main`

`game/primext` gitlink bump to `tf-base-32`; `README.md` (M3 and reload rule sentences); `plans/2026-11-30_2026-12-04/p12i-firing-modes/` (description, design, this plan, `evidence/`); the P12i row of `plans/2026-11-30_2026-12-04/architecture.md` if it is still uncommitted.

## 3. Test cases (`tf_trigger_selftest`, dev build, run in a map)

Mapping to the design section 8.2: `TestModeFlags`, `TestModeTable` (registry rows, `FindById`, a real context of each weapon type, dev primary), `TestModeInvariant` (`TrySet` over both masks and all four flag combinations, a 2000-step LCG, `FromState` for 0 1 2 3 4 255 -1, the real context set/state paths), `TestTriggerDecision` (the `ShouldFire` truth table and the real `ItemPostFrame` for Semi and Full-Auto at 100 fps), `TestReloadGate` (`Decide` over 16 inputs, `Due`, `AutoReloadDue`, and for each of the five lengths 0.3667, 0.7429, 0.6500, 1.9143, 1.0556 at 100, 30 and 300 fps: queued and not started at 0, L/2 and one frame before L, start within one frame of L, immediate at L and L + 1 frame, three taps and held R give one reload; at 100 fps: second shot moves the start, holster / holster-deploy / drop / death cancel, dry click then R starts at once, automatic reload at the end of the last-round animation, held Fire blocks it, full magazine or no reserve clears the queue), `TestShootAnimLength` (synthetic header, fallback constants, the installed models within 1 ms), `TestZoomResume` (16 combinations), `TestNoClash`.

Existing suites run unchanged: `tf_weapons_selftest`, `tf_accuracy_selftest`, `tf_scope_selftest`, `tf_crosshair_selftest`, `tf_hud_selftest`, `tf_minimap_selftest`.

## 4. Existing tests touched

None planned. `TestSemiAutoLatch` tests the pure `tf_semiauto::NextTriggerLatch`, which is unchanged. No existing check calls `IsSemiAuto()`. If any existing check fails or needs editing, stop and report.

## 5. Smoke runs E1 to E17

As in the design section 8.3 (evidence in `evidence/`, full screenshots in the git-ignored `.tools/p12i/`, committed crops small): E1 builds and suites, E2 measured lengths, E3 to E5 queue / triple tap / cancel per weapon, E6 and E7 AWP zoom and last round, E8 M3 held Fire and reload interplay, E9 USP and Colt click rules, E10 dry click, E11 nothing to do at the due time, E12 persistence, E13 death and give-replace, E14 and E15 listen server with client B (`cl_lw 1` and `cl_lw 0`, zero `TFANIMSYNC`), E16 frame rates, E17 release build and `scripts\smoke-map.bat`. Every screenshot and log excerpt is opened and described in the evidence README.

## 6. Database, environment variables

No database change (no DB diagram). No new environment variable, cvar or console variable (`tf_dev_trigger` is a dev-build-only command).

## 7. Branch and PR plan

1. Fork: `tf/p12i-firing-modes` from `tf-base-31`, PR into `master` (merge commit), tag `tf-base-32`. Commits end with the `Co-Authored-By` line; no backport trailer (not a backport).
2. `hl`: `features/p12i-firing-modes` from `main`, gitlink to `tf-base-32`, PR into `main` (merge commit).
3. Both PRs are merged by this agent once the self-tests and smoke runs pass (standing merge authorisation). No branch is deleted; candidates are listed in the report.
