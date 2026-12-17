# P15bz.1 - implementation plan (developer, 2026-12-17; pre-approved by the human the same day)

Follows `architecture-design.md` (decisions D1 to D7, human answers at its end). No existing test changes. No database, no new environment variable besides `TF_DEV_LOG` (README table).

## Changes

PrimeXT fork (`tf/p15bz1-quiet-logs` from `tf-base-268`, tag `tf-base-269`):
- `client/hud_box_log.h` (new, pure, header-only); `client/hud_panels_draw.cpp` (D6: `HUD_DrawPanelBox` uses `hud_box_log::ShouldLog`).
- `client/hud_panels_selftest.cpp`: `TestBoxLogOnce` (8 checks).
- D4: real-build `Con_Printf( "TF...` -> `Con_DPrintf` in 22 client / menu files (62 sites; the PR lists them). Not changed (D5): test-only code (`#ifdef TF_DEV_TESTS`), `*selftest*` files, errors the player needs (`Loadout: ... could not be read`, `Client Error: Mobile API`, `ERROR: Can't load sprites/sniperN.spr`, `PM Got a NaN`), the `tf_spread_log` cvar output.
- `TACTICAL_FORCE.md`: section "Log lines (P15bz.1)".

hl (`features/p15bz1-quiet-real-game-logs`): `scripts/run.bat` (log level D1/D2, `TF_DEV_LOG`), `scripts/smoke-map.bat` (comment), `README.md` (`TF_DEV_LOG` row, run section note), `CLAUDE.md` and `.claude/agents/{architect,developer,product-owner}.md` (one sentence in the "Test build vs real game" bullet), `game/primext` gitlink -> `tf-base-269`, this folder (evidence).

FGD, loadout catalogue, back / ground rows: not applicable (no weapon).

## Test cases

- `tf_hud_selftest` `TestBoxLogOnce` (test build): once per (name, rect); three boxes under one name; alternating health / tdm never again (the flood); changed rect; new screen size; 17th entry replaces the oldest, no overflow; replaced entry logged again; Reset.
- Evidence runs E1 to E8 of the design (batch script and log gating have no unit harness): see `evidence/README.md`.

## Existing tests touched

None.
