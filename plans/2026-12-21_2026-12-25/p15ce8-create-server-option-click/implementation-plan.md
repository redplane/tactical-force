# P15ce.8: Create server: a click on an option selects that option: implementation plan

Developer, 2026-12-22. Design APPROVED, plans pre-approved by the human: straight into implementation.
Fork branch `tf/p15ce8-create-server-option-click` from `tf-base-321`; hl branch `features/p15ce8-create-server-option-click`. No mainui change.

## Changes (fork `redplane/PrimeXT`)

- `menu/tf_create_server_menu.cpp`: the five segmented rows (`target`, `tdmKills`, `ffaKills`, `matchTime`, `players`) set `bMouseToggle = false` and `bKeepToggleWidth = true` in `_Init`; the test-build `DevClick` gains `<players|target|tdmkills|ffakills|time>:<value>` (cursor at the centre of that segment, real KeyDown / KeyUp path; `refused unknown-value`, `refused unknown-target`, `refused hidden`).
- `TACTICAL_FORCE.md`: Create server bullet.
- No weapon, FGD, catalogue, cvar, env var or database change.

## Tests

Menu evidence through `tf_dev_createserver click <row>:<value>` + `state` (no pure logic changed): players 8 -> 16 -> 2 -> 2 (unchanged) -> 8; rounds 9 -> 13 -> 5 -> 5 -> 9; TDM kills 150 / 50 / 100 and time 30 / 10 / 15; FFA kills 60 / 15 / 30 and time 30 / 15; refusals for a bad value and target.

## Existing tests touched

None.

## Result (2026-12-22)

- All clicks select the clicked value (`evidence/test-engine.log`, `TFCREATESTATE` lines), a repeated click on the selected value changes nothing, refusals as expected.
- Screenshot of the form after the click on Players 16 (`evidence/form-after-click-players-16.jpg`) and Rounds 13 (`form-after-click-target-13.jpg`).
- Deviation: the "real mouse clicks by hand" of the design are the test build's `DevClick`, which moves the cursor and sends KeyDown / KeyUp of the left button through the screen's own dispatch (no human hand on the mouse in an agent run).
- Real-build smoke: SP logcheck OK, MP with 3 bots no `Host_Error`.
