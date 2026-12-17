# P15ca.3 implementation plan (developer, 2026-12-17)

Pre-approved by the human for hands-off delivery; follows `architecture-design.md` as written. Same root cause as P15ca.2 (see its plan).

## Changes
Fork branch `tf/p15ca3-loadout-change-draw`, on top of `tf/p15ca2-grenade-last-throw-draw` (rebased onto the P15ca.2 tag before the PR):
- `server/tf_loadout_server.cpp`: `Apply` opens `CTfServerSwitchScope( pl, "loadout-change" )` around `Equip( pl, "change" )` only.
- `server/tf_loadout_test.cpp`: stages `change-during-draw`, `change-same-primary`, `change-to-knife-only`, `change-refused`, `change-same`.
- `TACTICAL_FORCE.md`: one line under the P15ca.2 paragraph.
hl `features/p15ca3-loadout-change-draw`, stacked on `features/p15ca2-grenade-last-throw-draw`: gitlink, this folder, `evidence/`.

## Tests
Five stages in SP and MP; they fail before the fix (counter unchanged). Existing suites unchanged. Real-build smoke.

## Existing tests touched / DB / env vars / FGD
None.
