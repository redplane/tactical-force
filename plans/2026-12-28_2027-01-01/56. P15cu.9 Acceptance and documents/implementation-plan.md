# P15cu.9 Acceptance and documents - implementation plan

Human: "I only care about the final result" (2026-12-30): no approval gates; this plan is written, then executed in the same run.

## Changes

`hl` (branch `features/p15cu9-acceptance`, base `main`):
- `CLAUDE.md` and the "Project wiring - hl" block of `.claude/agents/product-owner.md`, `architect.md`, `developer.md` (identical text, edited by one script):
  - the bullet "New weapon -> its magazine kind" becomes "New weapon -> its magazine kind and its ammo pack (P15cr.2, P15cu.7, P15cu.8)": P15cr.3 buying marked REPLACED by the 12 ammo packs (sizes, packs never lost, separate item, carry limit, profile `ammoPacks`, wire v5, every new gun's ammo type needs a pack row);
  - a new bullet "Ghost equipment, knife and bots (P15cu.3 - P15cu.6b)": no ghost shield, ghost armour, x 1.5 from behind (rear 90 degrees), Special Force shield allowed (humans; the VIP keeps his on as_) and no sniper / marksman rifle, the ghost bots, the knife-on-shield sound; P15cf.6, P15cg.4, P15cg.7 and the shield part of P15cj.1 marked REPLACED;
  - the Hostage rescue bullet gets the HP bar sentence (P15cu.1, P15cu.2, H115-H120);
  - the Nemesis bullet's "bought magazines" becomes "bought ammo packs".
- `plans/2026-12-28_2027-01-01/56. P15cu.9 Acceptance and documents/` (this plan, `evidence.md`, small images).
- `game/primext` gitlink -> the new `tf-base-N`.

PrimeXT fork (branch `tf/p15cu9-acceptance` from `tf-base-462`, PR into `master`, tag `tf-base-N+1`; the next free tag after fetching):
- `server/tf_hostage_test.cpp` (test build only, open item 2): `Place()` skips a spot whose eye -> hostage-centre distance is above the 2 m close range when the stage asked for a spot inside it (stairs / ledge spots made the `control` stage's Special Force call 2.1 m, a coward then yields).
- open item 3 (`tf_test_ghostrebel ... check nowait`): see `evidence.md` for the cause and the change.
- `TACTICAL_FORCE.md`: checked section by section (48-55 and 57 wrote theirs); only the corrections found are edited.

## Acceptance runs (details in `evidence.md`)

Test build, `TF_EXPECT_KIND=test`, own worktree `D:\big-projects\hl-p15cu9` and own `dist\x64`, `TF_LOADOUT_DIR` in the worktree `.tools`, `run.bat` 1600x900 or smaller windows for bot rounds, `TF_NO_MOUSE=1`, no focus steal: hostage round with HP bars in Default and Ghost on cs_, Ghost on a de_, a cs_ and an as_ map, Default and the Zombie kinds unchanged, the loadout menu with packs in single-player and multiplayer, the final kill cam with a hostage HP bar, then the real-build smoke runs.

## Test cases

No new code test. Re-run: `tf_hostage_selftest`, `tf_nametags_selftest`, `tf_killcam_selftest`, `tf_ghost_selftest`, `tf_bot_selftest`, `tf_loadout_selftest`, `tf_shield_selftest`, `tf_melee_selftest`, `tf_nav_selftest` (`TestNavSourcePriority`), `tf_navmesh_selftest`, `tf_zombie_selftest`, `tf_vip_selftest`; the stages `tf_test_hostage hpbar / control`, `tf_test_killcam hostages`, `tf_test_ghost equip / pickup / sfsniper / backstab`, `tf_test_ghostrebel` stages, `tf_test_loadout packs-*`.

## Existing tests touched

Only the two open items: the `tf_test_hostage control` placement helper and, if the cause is in the stage and not the bot, the `tf_test_ghostrebel nowait` stage setup. Both are test-build code; each change is explained in `evidence.md`. The tests changed by tasks 48-55 are listed in `evidence.md` with their decision.

## Database impact / environment variables

None.

## Result (written at the end)

PrimeXT PR #465 merged, tag `tf-base-464` (master of `tf-base-463`, task 46, merged in); `game/primext` -> `tf-base-464`. Open items: 1 shown (final kill cam with the hostage HP bar), 2 fixed (two stale-stage causes, no rule change), 3 fixed (the round clock; the cfg's staring target). Test-build changes and every changed existing test: `evidence.md` section 9.
