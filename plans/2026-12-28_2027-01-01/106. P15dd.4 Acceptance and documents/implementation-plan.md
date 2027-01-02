# Implementation plan - 106. P15dd.4 Acceptance and documents

Status: PLAN ONLY, waiting for the human's approval. No file outside this folder has been edited.

## Correction to the architecture design

- The "Project wiring - hl" block is carried by **three** agent files, not four: `.claude/agents/architect.md`, `developer.md`, `product-owner.md` (`designer.md` has no such block; checked with grep on "exactly six guns"). `README.md` in `.claude/agents` does not repeat it. The architecture says "every file that carries the block", so the plan follows that: three files plus `CLAUDE.md`.

## Changes

Branches / PRs:
1. PrimeXT `tf/p15dd4-docs` from `tf-base-512` (or latest tag): `TACTICAL_FORCE.md` only (plus the two test-file fixes below if approved). PR into `master`, merge, tag `tf-base-N+1`.
2. hl `features/p15dd4-acceptance` from `main`: `evidence.md`, gitlink bump, `features.md` P15dd marked done, and (only after the wording below is approved) `CLAUDE.md` + the three agent blocks. PR into `main`.

Files:
- `plans/2026-12-28_2027-01-01/106. P15dd.4 Acceptance and documents/evidence.md` (new): one row per AC with log lines, self-test lines, screenshot paths under git-ignored `.tools`.
- `game/primext/TACTICAL_FORCE.md` (PrimeXT), sections:
  - Scope section: example row (~354) and every "not zoomed the AWP has no crosshair" / "no crosshair while not zoomed" line (~373-374, ~584, ~644) become "every gun shows the dynamic crosshair unzoomed (snipers included); zoomed = reticle; the ballistic shield and the C4 none; knife and grenades keep theirs". Shared behaviour (~562) and the class rule (~565) updated: the AWP has no built-in scope, its scope is the ACOG (AUG-like: zoom stays after a shot, right button does nothing on a Default AWP).
  - AWP section: no scope, 6.5 kg (6.95 kg with ACOG), accuracy table (75 % unzoomed spread 0.0625, 85 % zoomed ACOG 0.0375, tier table from goal Q1), still a sniper rifle for every rule (R1), saved profiles become Default AWP (R3), NPC AWP spread unchanged (D8), new back / ground / `mounts` rows.
  - P15db ACOG section: "seven guns" (MP5, MP7, TMP, Galil, M4A1, SG 552, AWP), per-map pool of 7, `TFVARIANT pool n=7`, Gun game line "New weapon: AWP (ACOG)".
  - Speed section: zoomed speed = unzoomed x 0.85 for every zoomed weapon (four built-in scopes minus the AWP, and every ACOG gun), replacing the sniper fixed 39.3 u/s extra; floor 68.75 (`kMinMaxSpeed`); crouch rule applied to the zoomed speed; slowest zoomed run about 103 u/s (AWP + ACOG) so `kRunThreshold` 75 still sits between walk and slowest run; meter exemption as implemented in 104 (I will copy the exact wording from 104's Result section).
  - Viewmodel profiles: the installed `v_awp.mdl` carries a `goldsrc_scaled` viewmodel block, fov 90, znear 0.5 (human-approved 2027-01-02); list it next to the CS:S profiles and say the block is not a CS:S model.
- `plans/2026-12-28_2027-01-01/features.md`: P15dd section marked done (after approval of the finished work).
- `CLAUDE.md`, `.claude/agents/architect.md`, `developer.md`, `product-owner.md`: the wording below, applied only after approval, then checked byte-identical between the three blocks and against `CLAUDE.md` with a diff of the changed bullets.

## Proposed wording for the convention changes (for approval; nothing applied)

1. **P15db bullet** ("Weapon variants and the ACOG"): replace "is offered on exactly six guns: **MP5, MP7, TMP, Galil, M4A1, SG 552**" with "is offered on exactly seven guns: **MP5, MP7, TMP, Galil, M4A1, SG 552, AWP** (P15dd)". Replace "builds a per-map pool of one ACOG variant per ACOG gun" unchanged in meaning (it now holds 7). Replace "when a bot is given one of the six guns" with "one of the seven guns". Add one sentence: "**The AWP has no built-in scope** (P15dd, human 2027-01-02): a Default AWP cannot zoom (the right button does nothing); the ACOG AWP zooms like the AUG A3 and stays zoomed after a shot; the AWP weighs 6.5 kg (6.95 kg with the ACOG); accuracy (spread, standing and settled) 75 % unzoomed (0.0625) and 85 % zoomed (0.0375); it stays a sniper rifle for every sniper rule (as_ ban, Ghost ban, 2 spare magazines, armour ratio 1.95, sustained-fire row, cost)."
2. **"Real-life movement speed" bullet:** replace "the scope penalty" in "Weapon weight penalties, the scope penalty, the ladder are the P14c values times kRealScale" with "the ladder are the P14c values times kRealScale" and add: "**Zoomed speed (P15dd.2, human 2027-01-02):** every zoomed weapon (the Scout, AR-10, Dragunov and AUG A3 scopes and every ACOG gun, the AWP with the ACOG included) runs at 0.85 x its unzoomed speed, never below the walk speed 68.75 u/s; it replaces the snipers' fixed extra penalty; the slowest zoomed run is the ACOG AWP at about 103 u/s, so `kRunThreshold` 75 stays between the walk and the slowest run; the crouch rule applies to the zoomed speed."
3. **New bullet "Crosshair (P15dd.1, human 2027-01-02):"** "every gun, the knife and the grenades show the dynamic crosshair while not zoomed, in single-player and multiplayer, first person and first-person spectator (snipers included); zoomed shows the scope reticle or overlay instead; the ballistic shield and the C4 show none. A new gun gets it with no code."
4. **"Round in the chamber" bullet:** unchanged (the AWP chamber stays).
5. **Converted view models bullet (P15bu.1):** add "A GoldSrc model that the designer scaled up carries `game goldsrc_scaled`, `fov 90`, `znear 0.5` (today the AWP); `TestInstalledViewModelProfiles` pins it." Exact text adjusted to the test's real rows when I write it.
6. **"New gun -> its attachment row" bullet:** no change.

## Acceptance run (short, "go faster": one run per mode, no repeat batches)

Own worktree (`D:\big-projects\hl-p15dd4`, created from `main` after the gitlink is at tf-base-512 or later), own dist built there with `build-game.bat x64 test`, never the human's `dist\x64`; `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout` (scratch profile: Default AWP and an AWP ACOG variant), `run.bat x64` at 1600x900, no mouse capture.

- **SP run** (`+map de_dust2`): `give` AWP / Scout / AR-10 / Dragunov / shield / C4. Screenshots: crosshair on the four snipers unzoomed, reticle zoomed, none on shield and C4 (AC1; `tf_crosshair_debug 2` `TFCROSS vis=`). Speed log (`tf_dev_speed_log`): Scout, AUG A3, M4A1 ACOG, AWP ACOG zoomed = 0.85 x unzoomed (AC2). Default AWP first person / floor / back; ACOG AWP first person zoomed, back, floor; the Variants page (AC3). `tf_spread_log 1` 0.0625 / 0.0375; ACOG drop and pick-up; SP save and load keep the ACOG (AC4).
- **MP run** (listen `+maxplayers 4`, second client or spectator, bots, `tf_mode` as needed): same crosshair and speed lines; the ACOG AWP seen by the other client and in-eye spectator (AC3); a Default AWP bot unzoomed and an ACOG AWP bot zooming (`TFBOTREACT`), `tf_test_gungame botguns`, a Gun game roll "New weapon: AWP (ACOG)", `TFVARIANT pool n=7` (AC5).
- **Self-tests** (AC6): `tf_weapons_selftest`, `tf_scope_selftest`, `tf_crosshair_selftest`, `tf_accuracy_selftest`, `tf_attach_selftest`, `tf_viewmodel_style_selftest`, bot, loadout, killcam; recorded with pass/fail counts, failures split into known (listed below) and new.
- **One real-build smoke**: `scripts\smoke-map.bat de_dust2` (quiet `engine.log`, logcheck).
- Known open item from task 105: the AWP first-person ACOG (`mounts.scope.view`, provisional -10 u) awaits the designer's shrunk `v_awp.mdl`; I will check whether it landed, screenshot it, and if the model is still the old one record it as an open item in `evidence.md` and ask the human, not tune it here.

## Open test failures: fix here or leave

| Failure | Cause | Proposal |
|---|---|---|
| `tf_attach_selftest` 3 failures (MP7) | The installed `p_mp7.mdl` has no `scope_mount` bone: an asset problem of the dev install (third-party model imported by `import-dev-assets.bat`), the code and the row are right; the designer must add the bone to the source model. | **Leave** in the code, record in `evidence.md`, report to the human as a designer task. Not faked by editing the test (the rule is correct: P15db says the bone is required). The fourth failure, "the AWP view row is not a nudge", goes away when the designer's shrunk v_awp lets me set a real view row: leave, same open item. |
| `tf_viewmodel_style_selftest` 1 failure (installed `v_sg-552.mdl` carries a viewmodel block the test does not expect) | The installed model changed (the SG 552 v_ now has a block) after the test pinned today's list (Galil, Glock 18, Five-seveN). | **Fix here**, but only after I read the block: if the SG 552 block is intended (a converted model kept at its game's position, value fov 74), add it to the pinned list in `TestInstalledViewModelProfiles` together with the AWP row (this touches an existing test: I ask for approval when I find the exact change, as the rule requires). If the block is not intended, it is an asset problem: leave and report. |
| Stale comment in `TestInstalledViewModelProfiles` still naming Galil / Glock 18 / Five-seveN | Comment not updated when rows were added. | **Fix here** in the same PrimeXT docs PR (comment only, no behaviour change; still listed for approval as it is in an existing test file). |

Tests touched: only `client/tf_viewmodel_style_selftest.cpp` (list row and comment) and only with approval; no other existing test changes.

## Database, environment variables

- Database: none. Environment variables: none new.

## Report / PR plan

- PrimeXT docs PR + tag, then hl PR with the gitlink bump, `evidence.md`, `features.md`; the `CLAUDE.md` and agent-block PR part waits for the human's approval of the wording above and of the finished work (AC7). PRs are ready for review, merged by me only after tests pass as allowed.
- At the end: check `game/primext` `core.worktree` in the main checkout and restore if an agent worktree broke it.

## Questions for the human

1. Approve the proposed wording (points 1-5).
2. Approve touching `tf_viewmodel_style_selftest.cpp` (pinned list and comment).
3. Confirm the MP7 `scope_mount` and the AWP view row stay open as designer items.
