# Architecture design - 106. P15dd.4 Acceptance and documents

- **Task:** 106, P15dd.4, feature **F87**. Goal `awp-acog-crosshair-p15dd/goal.md` (approved 2027-01-02).
- **Depends on:** 103, 104, 105 (merged in PrimeXT and bumped in hl).
- **Repos:** hl only (`features/p15dd4-acceptance`: `evidence.md`, documents); `game/primext/TACTICAL_FORCE.md` is a PrimeXT file (a small
  PrimeXT docs PR `tf/p15dd4-docs`, then the gitlink bump).

## Goal

Show the crosshair, the zoomed speed and the AWP / ACOG AWP working in single-player and multiplayer with bots, then write the rules down.

## Design (evidence plan; short runs, no repeat batches, one real-build smoke)

Every run: test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR=<worktree>\.tools\loadout` (a scratch profile with an AWP ACOG variant and a
Default AWP loadout), `scripts\run.bat x64` at 1600x900, no mouse capture, a separate dist (never the human's `dist\x64`).

| AC | Run | What is recorded |
|---|---|---|
| AC1 | SP `+map de_dust2` (or a tf_ test map) and MP listen `+maxplayers 4`; `give` AWP, Scout, AR-10, Dragunov, shield, C4 | screenshots unzoomed (crosshair), zoomed (reticle), shield and C4 (none); `TFCROSS vis=` at `tf_crosshair_debug 2` |
| AC2 | same runs, `tf_dev_speed_log 0.5`, run forward zoomed and not | `TFSPEED` / `TFSPEEDLOG` max for Scout, AUG A3, M4A1 ACOG, AWP ACOG = 0.85 x unzoomed; the floor by the 104 self-test |
| AC3 | SP and MP with a second client / spectator | Default AWP first person, back, floor; ACOG AWP first person, zoomed (AUG overlay), back, floor, seen by the other client and in-eye spectator; the Variants page with the AWP ACOG variant (menu screenshot) |
| AC4 | `tf_spread_log 1` | AWP spreads 0.0625 unzoomed / 0.0375 zoomed standing settled; a dropped ACOG AWP picked up by the other player keeps the ACOG (`TFATTACH`); SP save / load keeps it |
| AC5 | MP with bots (`tf_bot_*`), `tf_test_gungame botguns`, Gun game TDM | a Default AWP bot firing unzoomed (`TFBOTREACT`, no zoom hold), an ACOG AWP bot zoomed, "New weapon: AWP (ACOG)", `TFVARIANT pool` with seven entries |
| AC6 | all self-tests (`tf_weapons_selftest`, `scope_selftest`, `crosshair_selftest`, `tf_accuracy_selftest`, `tf_attach_selftest`, ...) ; real build `scripts\smoke-map.bat` | pass lines; the quiet `engine.log` clean |

Evidence goes to `plans/2026-12-28_2027-01-01/106. P15dd.4 Acceptance and documents/evidence.md` with screenshot paths under the git-ignored
`.tools` (no large screenshots committed).

**Documents (AC7), only after the human approves the finished work:**
- `game/primext/TACTICAL_FORCE.md`: the scope section (line ~354 example row, ~373-374 "not zoomed the AWP has no crosshair", ~562 shared
  behaviour, ~565 the class rule, ~584 and ~644 "no crosshair while not zoomed"), the AWP section (no scope, 6.5 kg, Q1 tiers, ACOG), the P15db
  ACOG section (seven guns), the speed section (0.85 x rule, floor, `kRunThreshold` rationale, the meter exemption), NPC AWP unchanged.
- `CLAUDE.md` and the three agent wiring blocks (kept identical in every agent file that carries it): the P15db bullet "offered on exactly six guns" -> seven with the AWP; the AWP
  has no built-in scope; the "Real-life movement speed" bullet (scope penalty -> the 15 % zoomed rule with the walk floor, the slowest run is a
  zoomed weapon ~103 u/s); the crosshair on every gun unzoomed (the shield and the C4 none); "Round in the chamber" text that mentions the AWP's
  chamber stays.
- `plans/2026-12-28_2027-01-01/features.md` P15dd section marked done.

## Database changes

None.

## API changes

None.

## Environment variables

None new (`TF_LOADOUT_DIR`, `TF_EXPECT_KIND`, `TF_WINDOW_SIZE` as today).

## Tests to define

None new (this task runs the tests of 103-105 and records evidence).

## Files to create/change

- `plans/2026-12-28_2027-01-01/106. P15dd.4 Acceptance and documents/evidence.md` (new).
- `game/primext/TACTICAL_FORCE.md` (PrimeXT), `CLAUDE.md`, `.claude/agents/architect.md`, `developer.md`, `product-owner.md` and
  `designer.md` (every file that carries the "Project wiring - hl" block; `README.md` only if it repeats the changed text),
  `plans/2026-12-28_2027-01-01/features.md`.

## Contract

None (documents only).

## Done when

Every AC has its screenshot, log line or self-test line in `evidence.md`, the real-build smoke passes, the human approves the finished work, and
the documents are merged with the three wiring blocks identical.
