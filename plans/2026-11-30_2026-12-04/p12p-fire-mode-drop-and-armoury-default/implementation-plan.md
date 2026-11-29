# P12p implementation plan: firing mode kept on drop; armoury pick-up firing mode

Status: PLAN, awaiting human approval. No code written. Design: `architecture-design.md` (approved 2026-11-29, OQ-P1 and OQ-P2 at recommended defaults).

## 1. Changes

### Fork `redplane/PrimeXT` (branch `tf/p12p-fire-mode-drop-armoury` from `tf-base-39`, PR into `master`, tag `tf-base-40`)

| Path | Change |
|---|---|
| `game_shared/weapons/tf_trigger_mode.h` | add `constexpr TriggerMode ArmouryMode( const ModeDef &d )`: Full-Auto if supported, else Semi if supported, else `d.defaultMode` |
| `server/player.h` | `bool TF_GiveNewItem( const char *classname, bool armouryMode = false );` |
| `server/player.cpp` | `TF_GiveNewItem`: after `DispatchSpawn`, before `DispatchTouch`, if `armouryMode` and entity is a `CBasePlayerWeapon` with a context: `SetTriggerMode( ArmouryMode( TriggerModeDef() ))`, log dev 2 `TFTRIGGER armoury-default w= mode= default=`. `TF_DropWeaponInBox`: log `TFTRIGGER drop w= mode= player=` before `PackWeapon` |
| `server/entities/armoury_entity.cpp` | `ArmouryTouch` passes `true` (line 119) |
| `server/weapons.cpp` | `CWeaponBox::Touch`: after `AttachToPlayer`, log `TFTRIGGER pickup w= mode= player= source=box` |
| `client/tf_trigger_selftest.cpp` | new `TestArmouryMode` registered in the runner (new function only; no existing test edited) |
| `TACTICAL_FORCE.md` | "Firing modes": drop/pick-up keeps mode; armoury rule |

No behaviour change on the drop path is planned (requirement 3 holds by construction; the task adds logs and evidence). Rule R: if any evidence run E2-E8 shows a changed mode after pick-up, stop, record the failing run and cause in the evidence README, fix inside the drop/pick-up path only (no change to `tf_trigger` rules), re-run all of E2-E8, and tell the human.

### Repo `hl` (branch `features/p12p-fire-mode-drop-armoury` from `main`; PR into `main`)

- `game/primext` gitlink to `tf-base-40`
- `README.md`: one line per rule
- this folder: `evidence/` (E1-E9 logs, README, committed crops of at most 150 KB; full screenshots stay in `.tools/p12p/`)

No DB, API, protocol or save-format change. No new env vars or cvars. DB diagram: not applicable.

## 2. Test cases (`TestArmouryMode`, `TF_DEV_TESTS`)

Each rule branch is covered (Full-Auto supported; else Semi supported; else own default):
1. `{kSemi,kSemi}` gives Semi (Semi-only).
2. `{kSemi|kFullAuto,kSemi}` gives Full-Auto (default overridden).
3. `{kSemi|kFullAuto,kFullAuto}` gives Full-Auto.
4. `{kFullAuto,kFullAuto}` gives Full-Auto.
5. `{7,kSemi,burst}` and `{7,kBurst,burst}` give Full-Auto.
6. `{kSemi|kBurst,kBurst,burst}` gives Semi (Semi beats Burst).
7. `{kBurst,kBurst,burst}` gives Burst (own default; OQ-P2).
8. Every registry row: result passes `IsSupported`; USP, Colt, AWP, M3 give Semi; FAMAS gives Full-Auto.
9. `static_assert` that `ArmouryMode` is a constant expression.
10. Live `CTriggerTestContext` `{kSemi|kFullAuto,kSemi}`: `SetTriggerMode( ArmouryMode( TriggerModeDef() ))` returns true and `GetTriggerMode()==kFullAuto`.

Existing tests touched: none (the new parameter has a default; no selftest calls `TF_GiveNewItem`). Branch coverage of the pure rule is complete; the `TF_GiveNewItem` branches (armouryMode false/true, non-weapon entity, ammo-only take) are covered by smoke E8 only (no unit harness for server entities; stated honestly).

## 3. Verification (smoke evidence, developer 2, `sv_cheats 1`)

E1 clean x64 release and dev builds plus all self-test suites 0 failed. E2 SP Semi drop and pick-up. E3 SP Burst drop, save, load, pick-up. E4 listen server B `cl_lw 1`. E5 B `cl_lw 0`. E6 MP death drop with Burst. E7 give-replace drop. E8 armoury `tf_armourytest` item 20 and `tf_dev_armoury 20`, plus the ammo-only take leaving the held mode intact. E9 `scripts\smoke-map.bat fy_dust_c11 60` with no `Host_Error`. Pass conditions as in design section 7.2. Any screenshot not actually viewed is marked NOT verified.

## 4. PR plan

1. Fork PR `tf/p12p-fire-mode-drop-armoury` into `master` (backport trailer not needed), merge after E1-E9 pass, tag `tf-base-40`.
2. `hl` PR `features/p12p-fire-mode-drop-armoury` into `main` (no unmerged dependency, so not stacked), merge after tests pass per merge authorization.
3. P12q will branch from this work once `tf-base-40` exists.

## 5. Notes for the gate

- `description.txt`: no wording change requested. Observation only: acceptance criterion 1 mentions "cl_lw 1 and 0" and HUD, matching E4/E5; criterion 3 "else in its own default" matches OQ-P2. Fine as is.
- Requirement 4 has no visible effect with today's weapons (R-P2); only the self-test proves it.
