# P15ca.2 implementation plan (developer, 2026-12-17)

Pre-approved by the human for hands-off delivery; follows `architecture-design.md` as written.

## Root cause
See the design, section 2 (and `game/primext/TACTICAL_FORCE.md`, "Server-made switches show their draw"). The server skips `SVC_WEAPONANIM` for a predicting owner; the client's corrector replays only a different sequence index; throw = 2 and draw = 2 collide.

## Changes
Fork `redplane/PrimeXT`, branch `tf/p15ca2-grenade-last-throw-draw` from `tf-base-270`:
- `server/tf_server_switch.h` (new): `CTfServerSwitchScope`.
- `server/player.h`: `m_iTfServerSwitch`, `m_fTfInSpawn`, `TF_AnimToOwner()`.
- `server/player.cpp`: `Spawn` sets `m_fTfInSpawn` (RAII) and resets the depth; `SwitchWeapon` opens a scope for a live player outside Spawn.
- `server/tf_player_grenade.cpp`: `TF_RetireGrenadeWeapon` opens a scope.
- `game_shared/weapon_context.{h,cpp}`: `SendWeaponAnim` sends to the owner while a scope is open; `TFWANIM to-owner` log; test counter `s_weaponAnimsToOwner`.
- `client/hud_redraw.cpp`: test-build `TFVMANIM` log.
- `server/tf_loadout_test.cpp`: stages `draw-after-last-grenade`, `draw-after-retire-pending`, `draw-after-drop`, `no-force-own-switch`, `no-force-spawn`, `scope-nesting`.
- `TACTICAL_FORCE.md`: paragraph with the root cause.
hl `features/p15ca2-grenade-last-throw-draw` (from `main`): gitlink bump, this folder, `plans/.../p15ca-execution.md`, `evidence/`.

## Tests
The six stages above in SP and MP (they fail before the fix: the counter does not move); existing suites unchanged. Evidence: see design 7.3; real-build smoke via `scripts\smoke-map.bat`.

## Existing tests touched
None. No database, no new environment variables, no FGD / weapon-data change (no new weapon).
