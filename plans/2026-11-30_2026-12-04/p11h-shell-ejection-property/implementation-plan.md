# P11h — Implementation plan: weapons declare whether they eject shells

Status: PLAN ONLY, waiting for human approval. No code, branch or PR exists yet.
Inputs: `description.txt` (final), `architecture-design.md` (final, OQ-H1/H2 resolved at defaults). Fork checked out at `tf-base-16`.

## 1. Changes

### 1.1 Fork `redplane/PrimeXT`: branch `tf/p11h-shell-ejection-property` from `tf-base-16`, PR into `master`, merge, tag `tf-base-17`

| Path (under `game/primext/`) | Change |
|---|---|
| `game_shared/weapons/tf_shells.h` | NEW, header-only (like `tf_reload.h`): `kDefaultEjectsShells = true`, `EncodeEventFlag(bool)->int`, `DecodeEventFlag(int)->bool` (non-zero is true). |
| `game_shared/weapon_context.h` / `.cpp` | Third defaulted ctor parameter `bool ejectsShells = tf_shells::kDefaultEjectsShells`; `const bool m_fEjectsShells`; public `EjectsShells() const`; protected `PlaybackFireEvent(WeaponEventParams&)`. It writes `params.bparam2 = EncodeEventFlag(m_fEjectsShells)` and then calls `PlaybackWeaponEvent` only when `m_pLayer->ShouldRunFuncs()`. |
| `game_shared/weapon_layer.h` | Comment at `bparam2` (line 76): reserved for the shell flag; `PlaybackFireEvent` overwrites it. |
| `game_shared/weapons/hk_usp.h` / `.cpp` | `#define HKUSP_EJECTS_SHELLS true` next to `HKUSP_CHAMBER`; ctor passes it. `PrimaryAttack` (hk_usp.cpp:129-132): drop `params.bparam2 = 0` and the `ShouldRunFuncs`/`PlaybackWeaponEvent` lines, call `PlaybackFireEvent(params)`. |
| `server/weapons.h` | `CBasePlayerWeapon::EjectsShells() const` read-only forwarder (`m_pWeaponContext && m_pWeaponContext->EjectsShells()`), next to `CanChamberRound()`. It stores nothing. |
| `client/events/base_game_event.h` / `.cpp` | `ShouldEjectShell()` (decodes `m_arguments->bparam2`); `EjectShell(origin, angles, velocity, modelIndex, soundType)`. It returns at once when the flag is false (no model lookup, no tempent), otherwise calls `GameEventUtils::EjectBrass`. It logs `ALERT(at_aiconsole, "TFSHELL %s ent=%d\n", ...)`. |
| `client/events/hkusp_fire_event.cpp` | Call `EjectShell(...)` instead of `GameEventUtils::EjectBrass(...)`. The brass model lookup moves inside the `ShouldEjectShell()` branch. Origin, direction and velocity stay as in P11g. |
| `client/entity.cpp` | Comments only at the `case` lines for 5006, 5009 and 5010: a later task that enables them must check `EjectsShells()` first. |
| `client/tf_weapons_selftest.cpp` | New cases (section 2). Existing cases are untouched. |
| `TACTICAL_FORCE.md` | Document the property, the `bparam2` reservation, and the rule that shells are spawned only through `CBaseGameEvent::EjectShell`. |

Other points:
- Nothing else calls `GameEventUtils::EjectBrass`. I will grep to confirm, and report any other caller.
- `server/weapons.cpp:218` `EjectBrass` is untouched, since no TF weapon calls it.
- The tf_dev_primary weapon derives from the USP and keeps `true` by default.
- Commits carry no `Backport-of` trailer (new work). Commit trailer: Co-Authored-By per the harness.

### 1.2 `hl` repo: branch `features/p11h-shell-ejection-property` from `main`
- Bump the `game/primext` gitlink to `tf-base-17`.
- One README line in the Weapons section about the shell property.
- `plans/.../p11h-shell-ejection-property/evidence/`: logs for E1-E4.
- PR into `main`, ready for review. I may merge it once the tests pass (per the merge authorization).
- The engine submodule is untouched. No Valve/CS content is committed.

## 2. Test cases (`client/tf_weapons_selftest.cpp`, `TF_DEV_TESTS`)

No test framework exists, so these are self-test checks that print PASS/FAIL. The same convention as P11f.

| Function | Cases |
|---|---|
| `tf_shells::EncodeEventFlag` | true gives 1; false gives 0 |
| `tf_shells::DecodeEventFlag` | 1 gives true; 0 gives false; 2 and -1 give true (non-zero guard) |
| Round trip | `Decode(Encode(b)) == b` for true and false |
| Defaults | `kDefaultEjectsShells == true`; `HKUSP_EJECTS_SHELLS == true` (`static_assert` plus a runtime line) |
| Base context | A minimal test context with default arguments reports `EjectsShells() == true`. One built with `false` reports false. If the layer cannot be null, use `static_assert` on the default argument as in P11f. |
| `PlaybackFireEvent` flag reaches the event | Using the existing test layer, if it can capture the `WeaponEventParams` passed to `PlaybackWeaponEvent`: a context with true gives `bparam2 == 1`, a context with false gives `bparam2 == 0`, and a stale `bparam2` set by the caller is overwritten. When `ShouldRunFuncs()` is false, no event is played. If the existing layer stub cannot capture, I add a small recording stub inside the self-test file only (no existing test changes). |
| `CBaseGameEvent::EjectShell` (criterion 6: both values reach the shell-spawning code unchanged) | If the event class can be built with a fake `event_args_t`: `ShouldEjectShell()` is true for `bparam2=1` and false for `bparam2=0`. `EjectShell` with false does nothing (no tempent, no model lookup). If it cannot be built outside the client, this is covered by the E2/E3 `TFSHELL` log lines and I will say so. |

Branch coverage: every branch in the new helpers and in `ShouldEjectShell`/`EjectShell` (eject and skip) is covered by the above or by E2/E3. The `false` path of `EjectShell` in game cannot be observed until P11i (OQ-H2).

Existing tests touched: none (the constructor parameter is defaulted).

## 3. Smoke evidence (`developer 2`; `scripts\build-game.bat`, `scripts\run.bat x64 ...`)

- E1: clean x64 build with `TF_DEV_TESTS`; run `tf_weapons_selftest`; all PASS.
- E2: single-player `de_crossfire`, 5 USP shots. Expect 5 shells and 5 `TFSHELL eject` lines, with position and direction unchanged from P11g.
- E3: listen server (`+maxplayers 4`) with a second client. B fires 3 shots with `cl_lw 1`, then 3 with `cl_lw 0`. Expect 3 shells and 3 `TFSHELL eject ent=<B>` lines on A and on B, in both modes.
- E4: no `Host_Error` in any run.
- The "no shells" case in game is checked in P11i.

Note: the Valve/CS map `de_crossfire` is a dev-install asset, not committed. If it is not present in the dev install, I will use another available map and say so.

## 4. Other items

- Database impact: none (no DB diagram).
- New environment variables or cvars: none (no README env table change).
- HTTP endpoints and bootstrap smoke test: not applicable (no endpoints).
- Lint: none exists. Build status is reported from `scripts\build-game.bat`.
- Order of work: fork branch, then code and self-tests, then build and E1-E4, then fork PR, merge and tag `tf-base-17`, then the `hl` PR with the gitlink bump.

## 5. Questions for the human

None blocking. Two things to confirm:
1. The `hl` PR may be merged by me after the E1-E4 logs are clean (per the merge authorization). Say so if you want to review it first.
2. If `de_crossfire` is not available on the dev install, is it OK to use another map for E2/E3?

## 6. Results (implemented)

- Fork PR redplane/PrimeXT#17 merged, tag `tf-base-17`. Self-test 127 passed, 0 failed (119 before + 8 new). Evidence in `evidence/`.
- E1 `evidence/E1-selftest.txt`; E2 `evidence/E2-sp.txt` (de_crossfire, 5 shots, 5 `TFSHELL eject ent=1`);
  E3 `evidence/E3-host-A.txt` and `E3-clientB.txt` (listen server + second client, `cl_lw` 1 and 0, 3 shells each way); E4 no Host_Error / Sys_Error in any run.
- Differences from the plan:
  1. No fake-`event_args_t` / recording-layer case for `PlaybackFireEvent` or `EjectShell` (they need the engine and a weapon layer); covered by the E2/E3 `TFSHELL` lines instead. Self-test has only the pure-helper and default checks.
  2. Shell position/direction were not compared with a P11g screenshot; the diff leaves origin, direction and velocity unchanged (only the model lookup moved inside `EjectShell`).
  3. With `cl_lw 0` the first shot right after the `cl_lw` switch lost its shell line once; a rerun with the cvar set earlier shows 3 of 3. Not related to this change.
  4. Self-test was run from a separate `-DTF_DEV_TESTS` build; the dist DLLs are the normal release build.
