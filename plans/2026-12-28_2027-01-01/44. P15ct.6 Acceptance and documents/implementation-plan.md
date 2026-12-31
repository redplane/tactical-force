# P15ct.6 Acceptance and documents - implementation plan

Human: "I only care about the final result" (2026-12-29 and 2026-12-31): no approval gates; this plan is written, then executed in the same run.

## Changes

`hl` (branch `features/p15ct6-acceptance`, base `main` = `575ced9`, game/primext `tf-base-465`):
- `CLAUDE.md` and the "Project wiring - hl" block of `.claude/agents/product-owner.md`, `architect.md`, `developer.md` (the same lines, edited by one script `.tools/docs_ct6.py`):
  - the "Hostage rescue" bullet: title cites P15ct and H81-H114; the fallback zone sentence (4 m round `info_player_start`, H29 reworded); a new **Reversed spawns** sentence (H81-H86, H113: Special Force at `info_player_deathmatch`, Rebels near a zone from the spawn file, the CSDM points, generated points saved for later use, `info_player_start` last; the spawn file tool); **Call and follow** gets strict follow (H96-H104) and marks the take-over, the 1.5-3 m band and the walk / run rule REPLACED; **Gunfight** and **Leader killed** get their H98 / H104 limits; **Zone run** is rewritten (H105-H109: route reach 80 / 50 / 30 m, safe, never in the first 10 s, human 2026-12-31 "accept current"); **Bots**: the Rebel guard groups (H37, H64, H65, H78 cap, H79) marked REPLACED by zone holders and hunters (H87, H88), the hold-fire geometry (P15ct.1 R5), the P15cq.10 routes marked REPLACED by the escort in a hostage round, H49 moot, H52 extended; the escort paragraph (task 43) is kept;
  - the "Damage kinds and armour" bullet: bullets use the per-weapon Counter-Strike armour penetration (H92), REPLACING P15bv.3 Q-PEN's 1.0, with the table values and the six TF-only twins;
  - a new bullet "New gun -> add its armour-penetration row (P15ct.2)" next to the other new-gun rules (`TestArmourPenetrationTable`);
  - a new bullet "Bots fire at once (P15ct.1, H90)" (no hold for a mode switch, the moving burst pause per difficulty, the shared trace budget, the guard's fire on the walk back, the fast first turn);
  - the "Hit boxes = the drawn pose (P15ct.9)" bullet written by task 47 is checked, not rewritten.
- `plans/2026-12-28_2027-01-01/hostage-rescue-p15ct/proposal.md`: new section 10 "Decisions" (H81-H114 in the P15cq section-8 format, the list of replaced decisions).
- `plans/2026-12-28_2027-01-01/44. P15ct.6 Acceptance and documents/` (this plan, `evidence.md`, small images).
- `game/primext` gitlink -> the new `tf-base-466`.

PrimeXT fork (branch `tf/p15ct6-acceptance` from `tf-base-465`, PR into `master`, tag `tf-base-466`):
- `server/tf_hostage_test.cpp` (test build only): `Place()` skips a spot over `kCloseRange - 2 u` of eye-to-centre distance only when the requested floor distance is itself under `kCloseRange - 2 u` (the P15cu.9 guard made `strict-fight`, `strict-stuck`, `strict-jump`, which place the leader exactly 2 m away, find no spot).
- `TACTICAL_FORCE.md`: P15cq.9 / P15cq.10 sections marked REPLACED where they stand, a section "P15ct in one place: acceptance and the rules it leaves (P15ct.6)".

## Acceptance runs (details in `evidence.md`)

Test build (`TF_EXPECT_KIND=test`), own worktree `D:\big-projects\hl-p15ct6` and own `dist\x64`, `TF_LOADOUT_DIR` in the worktree `.tools` (`loadout`, `lo-*`), `run.bat` (800x450 for the stage and bot-round runs to keep three instances at once within the GPU, `TF_NO_MOUSE=1`: no mouse capture, no focus steal), at most 3 instances at a time (`TF_INSTANCE`, own ports). Runs: the hostage stage suite on cs_office and cs_italy (cs_siege and cs_assault for the known list) against the known-failure list; natural 5 v 5 bot rounds in Default and Ghost on cs_office, cs_italy, cs_assault, cs_siege; Team Deathmatch on de_dust2_cz (the bot fire fixes outside a hostage round); the armour hits to kill in single-player and multiplayer; the hit boxes (`tf_test_hitbox`, `tf_hitbox_selftest`, one paired-client gap run); then the real build: clean x64 build and `scripts\smoke-map.bat` (cs_office, de_dust2_cz) and a listen server with a second client.

## Test cases

No new code test (tasks 39-47 own them). Re-run on the merged code: `tf_bot_selftest`, `tf_hostage_selftest`, `tf_mode_selftest`, `tf_armour_selftest`, `tf_nav_selftest`, `tf_navmesh_selftest` (`TestNavSourcePriority`), `tf_hitbox_selftest`, and the stages `tf_test_hostage` (call / lost / gunfight / leader / link / blocked / strict-* / saferun-* / zonerun-* / control / lead / spawns / spawngen), `tf_test_bot_hostage` (holdzone, hunt-ambush, guard, leash, escort, rescue-first), `tf_test_bot_flank`, `tf_test_hitbox`, `tf_test_armour_hit`, `tf_test_botreact`.

## Existing tests touched

Only the test-build stage helper `Place` (above). The tests changed by tasks 39-47 are listed in `evidence.md` section "Tests changed across P15ct".

## Database impact / environment variables

None.
