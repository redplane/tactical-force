# P15ba.11 - Bots throw grenades often enough to notice: implementation plan

Developer, 2026-12-13. Design: `architecture-design.md` (READY, written by the developer: a small tuning task, no architect pass). The human approved the description ("Allow to tune") and delegated the plan gate: the plan is approved and was implemented without a stop.

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15ba11-bot-grenade-tuning` from tag `tf-base-221`, PR into `master`, merge, tag `tf-base-222`.
- `hl`: `features/p15ba11-bot-grenade-tuning` from `origin/main`: gitlink `game/primext` -> `tf-base-222`, `description.txt`, the design, this plan, `evidence/` (cfgs and log extracts, no screenshots), the `features.md` row.

## Changes (fork)
- `game_shared/bot/tf_bot_grenade.h`: the tuning constants (`kFlashCandRadius` 400, `kRoutePassDist` 600, `kRouteLookAhead` 1000, `kHuntMatchRadius` 500, `kKnownFresh` 10, `kHeardFresh` 6, `kDuelMinTime` 3, `kRetryAfterFail` 1, `kFragCandRadius` 250, `kFragCandTries` 6, the entry flash `kEntryMinAhead` 150 / `kEntryMaxAhead` 500 / `kEntryWill` 1.0 / `kEntryRollGap` 4 / `kEntryMinFlash` 1; the two fresh constants move here from the run file), `Opportunity::Entry`, `EntryRole`, `GrenadeViewPitch( ..., lob )`, `GrenadeArcLong`.
- `game_shared/bot/tf_bot_grenade.cpp`: `ThrowWill` 0.4 / 0.75 / 0.9 / 1.0, `OpportunityName( Entry )`, `EntryRole`, the lob solution, `GrenadeArcLong` (61 points; `GrenadeArc` keeps 41).
- `server/bot/tf_bot_grenade_run.cpp`: the opportunity search uses the constants (route for every path-following role, 24-node window), the entry opportunity, `FragLandingFor` tries the nodes near the enemy when the landing on him fails, `FlashLandingFor` (40 candidates, reach and slope prefilters, 16 traced aims), `SolveAim` tries the lob when the low arc fails, the diagnostics `GrenStats` counters and the `TFBOT grenade-stats` line (logged at each round give, developer 2).
- `server/bot/tf_bot.h`: `GrenStats` (public member `m_gs`).
- `server/bot/tf_bot_grenade_test.cpp` (test build): `place` / `scan` mode `ahead`; the `flashcheck` afterimage threshold 0.5 -> 0.3.
- `client/tf_bot_selftest.cpp` (test build): `TestBotThrowWill` new values and the tuning-constant checks.
- `TACTICAL_FORCE.md`: "Tuning (P15ba.11)" in the bot grenades section.
- No CMake edit, FGD, loadout catalogue, data file, version, weapon, cvar, environment variable or database change. The human-set M61 / flashbang range and blast values are not touched.

## Existing tests touched
- `TestBotThrowWill`: the `ThrowWill` values change (the requirement: "Self-tests updated for any changed willingness"; the human approved the tuning).
- `tf_test_botgrenade flashcheck`: the target afterimage must exceed 0.3 (was 0.5): the flash may now land up to 400 u from him (was 300 u), so a valid landing can be weaker (0.44 measured). No other existing test changes.

## Test cases
- `tf_bot_selftest`: `TestBotThrowWill` (the four values, strictly increasing), tuning constants (frag candidates inside the 315 u blast, flash candidates inside the 590 u flash radius, fresh windows no shorter than before, retry <= 2 s, bounded tries); P15ba.10's `TestBotGrenadeDecide`, `TestBotFragSafe`, `TestBotFlashLanding`, `TestBotGrenadePitch`, `TestBotSpotTaken`, `TestBotGrenadeGive` unchanged and passing.
- Runtime: P15ba.10's `tf_test_botgrenade` stages (frag, flash, friend, spam, abort, push), the new `scan <foe> ahead` + `fragcheck` (the frag lands short of a target beyond reach and hurts him, not the thrower), P15ba.8's `tf_test_botshield` stages.
- Evidence: throw counts per round before / after on `de_dust2_cz` and `as_oilrig` (test build, team rounds, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, 1600x900), screenshots of a flash push, a real-build smoke (MP with bots, SP load).

## Database impact / environment variables
None.

## Evidence and result (developer, 2026-12-14)
Test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, 1600x900 through `run.bat`, 8 bots, default team rounds (`mp_roundtime 3`); cfgs and extracts in `evidence/`, screenshots under `.tools/shots/p15ba11` (not committed). Counts: `evidence/throw-counts.txt`; the funnel (opportunities, rolls, landing failures, reasons): `evidence/extract-grenade-stats.txt`.

| map | before (P15ba.10) | after |
|---|---|---|
| `de_dust2_cz` | 2 throws in 11 rounds (0.18 per round: M61 0.09, flash 0.09) | run 1: 10 in 7 rounds (M61 0.43, flash 1.00 per round); run 2: 16 in 6 rounds (M61 1.17, flash 1.50 per round) |
| `as_oilrig` | 2 in 5 rounds (0.40: M61 0.20 (the VIP), flash 0.20) | 8 in 8 rounds (M61 0.12, flash 0.88 per round) |
| real build MP dust2 / oilrig, 500 s | (P15ba.10: 0 in 3 min) | 5 in 4 rounds (M61 4, flash 1) / 7 in 4 rounds (flash 7, 1.75 per round) |

- Self-tests: `tf_bot_selftest` 623 passed 0 failed (was 622 + 1 new check family), `tf_grenade` 181, `tf_weapons` 1147, `tf_loadout` 211, `tf_vip` 72, `tf_mode` 179, all 0 failed.
- Runtime stages (`tf_mode classic` for a deterministic bot role): frag, flash (afterimage 0.44), `ahead` (frag lands short of a target 600 u away, 52 damage, thrower unhurt), unsafe (no frag), abort: all ok. P15ba.8 shield regression (`tf_test_botshield` stages, dust2): 50 ok, 0 FAIL.
- Real build smoke (kind `game`): MP dust2 and as_oilrig with 8 bots, 500 s each, and an SP-style load (`maxplayers 1`), no `Host_Error`; grenades given and thrown as above.
- Deviation from the acceptance target ("several flashbang throws per round on average"): reached 1.0 to 1.5 per round on dust2 and 0.9 to 1.75 on oilrig (from about 0.1 to 0.2), M61 0.1 to 1.2. The remaining funnel is geometry, not willingness: most valid-looking flash landings fail the traced flight (a wall or a stair edge before the first floor landing, `not-flat` / `error` in `solve-no`) and a teammate often sees the burst; both are safety / accuracy rules that stay.
