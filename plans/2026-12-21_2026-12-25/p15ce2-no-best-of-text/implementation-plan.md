# P15ce.2: No "Best of N" above the round clock: implementation plan

Developer, 2026-12-22. Design APPROVED; the human pre-approved the plans ("Go with your suggestions"), so this goes straight into implementation.
Fork branch `tf/p15ce2-no-best-of-text` from `tf-base-318`; hl branch `features/p15ce2-no-best-of-text` (this PR also lands the P15ce designs commit).

## Changes (fork `redplane/PrimeXT`)

- `client/hud_round_clock.cpp`: the `HUD_DrawBestOf` call is removed.
- `client/hud_panels_draw.cpp`, `client/hud_panels.h`: `HUD_DrawBestOf` deleted (no other caller).
- `server/gamerules/tf_team_round_mode.h`, `.cpp`: comments only (N rides in the byte; no HUD text).
- `TACTICAL_FORCE.md`: "Best of N rounds" HUD bullet.
- Server wire format unchanged (`KillLimitByte` still sends N). No weapon, FGD, catalogue, cvar, env var or database change.

## Tests

No pure logic changes, so no new self-test. Existing self-tests must still build and pass (`tf_bomb_selftest`).

## Existing tests touched

None.

## Evidence

Test build, scratch `TF_LOADOUT_DIR`, `run.bat` window: listen server on a Default map; screenshot of the clock (no text above or under it); real-build smoke run.

## Result (2026-12-22)

- Fork PR https://github.com/redplane/PrimeXT/pull/319 merged, tag `tf-base-319`.
- Test build, listen server `de_dust2_cz` (Default, bomb defuse, 2 bots, scratch `TF_LOADOUT_DIR`): the clock in Freeze and Live shows no text above or under it (`evidence/clock-freeze-no-text.jpg`, `clock-live-no-text.jpg`); the middle score frame still shows the target number as before.
- Real build smoke: SP `smoke-map.bat de_dust2_cz` logcheck OK, MP with 3 bots no `Host_Error` (`evidence/smoke-real-*-engine.log`).
- Deviation: none. No test added (no pure logic changed).
