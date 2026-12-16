# P15br.1: implementation plan (Galil moves to the ACE 23 model and sounds)

Design: `architecture-design.md` (approved 2026-12-16, answers in `human-answers.md`: Q0 replace, Q1 4.4 kg, Q2 "Galil", Q3 three sounds left out, Q4 icon kept).

## Branches and PRs
- Fork `redplane/PrimeXT`: `tf/p15br1-galil-ace23-model` from the latest `tf-base-N` tag (today `tf-base-252`; rebase on the newest tag at the time I start, since P15bq.1 and P15bs.1 also tag). PR into `master`, merge, tag the next free `tf-base-N+1` (taken in merge order; not assumed now).
- `hl`: `features/p15br1-galil-ace23-model` from `main`; PR into `main` bumping the `game/primext` gitlink. Worktree with its own `dist` (never the human's `dist\x64`).

## Changes
Fork (`game/primext`):
1. `game_shared/weapons/galil.h`: D3 fallback constants (shoot 31 f @35, draw 26 @32, draw_initial 36 @30, reload 77 @42, reload_empty 103 @42, holster 14 @30) and the header comment (ACE 23, old CZ in `old_cz_build`). `GALIL_SHELL_UP/_FORWARD/_RIGHT` re-tuned only if the first-person shot screenshot shows the shell not leaving the port (D5). Weight stays 4.4.
2. `client/tf_trigger_selftest.cpp` (approved existing-test change): lines 3734-3737 fractions become `30/35` (shoot, shoot_empty), `25/32` (draw, draw_empty), `35/30` (draw_initial), `76/42` (reload), `102/42` (reload_empty), holster `13/30` unchanged; the message becomes "0.857 s, 0.781 s, 1.167 s, 1.810 s, 2.429 s, 0.433 s"; line 3798 message text becomes "draw_initial (1.167 s) ... draw (0.781 s)" (assertion untouched).
3. `TACTICAL_FORCE.md`, "Galil (P15ay.2)" section: ACE 23 model, new lengths, sound sources and conversion.

hl:
4. `content/tactical-force/data/weapons/weapon_galil.json`: `backWeapon` slot 0 and `ground` rows re-tuned for the new p_ (D4), by `tf_dev_backweapon_fit galil save` / `_start`, `_id/_ofs/_ang`, `_print save`; `tf_dev_groundweapon_start galil save`, `_id/_ofs/_ang`, `_print save`; judged on screenshots, human approves.
5. `scripts/import-dev-assets.bat`: default `TF_GALIL_SOUND_DIR` (line 63) and header line 45; Galil block comment (472-476); 4 `:check` lines (new names, pinned SHA-256 from the design); 3 `:convert` (galil-1 -> galil.wav, Clipout -> galil_clipout.wav, Clipin -> galil_clipin.wav, converted-copy hashes computed from a first conversion and pinned) and 1 `:row` (Boltpull -> galil_boltpull.wav); remove the old `z7_galil_mar_1` rows and hashes; the dryfire and HUD sprite rows unchanged; totals stay 361, summary text "(7, P15ay.2, P15br.1: 3 converted, 4 copied)".
6. `README.md`: line 205 text and the `TF_GALIL_SOUND_DIR` row (line ~368: new default and files; split it from the glued UMP-45 row).
7. gitlink bump, this plan, `evidence/`.

Not changed: FGD, catalogue, ballistics, registry, sprite txt, event script, weapon .cpp files, `tf_version.h`, engine, mainui. `tf_weapons_selftest.cpp:2491` and `tf_trigger_selftest.cpp:3711` (weight) untouched (Q1 keep). No `description.txt` edit; no file of the human's model folder edited; no third-party file committed.

## Test cases
No new test file: the existing suites already pin every rule. Cases to run and pass (test build, `TF_EXPECT_KIND=test`):
- Changed: the P15ay.2 Galil named-set check (FallbackAnimLength per Role: Shoot/ShootEmpty 30/35, Draw/DrawEmpty 25/32, DrawInitial 35/30, Reload 76/42, ReloadEmpty 102/42, Holster/HolsterEmpty 13/30, Idle/IdleEmpty 0, `UsesNamedAnims`); the first-Deploy / second-Deploy wait check (draw_initial then draw, macros).
- Must pass unchanged against the installed new model, not skipped: `TestMigratedModelsComplete` (Galil's 11 names), `TestBackWeapon`, `TestBackPenetration`, `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestLoadoutCatalogueCoversRegistry`, `TestBulletForWeaponCoversGuns`, `TestChamberRule`, the Galil suites (Semi/Full-Auto, 35+1, 0.0875 s cycle) and the registry-wide checks.
- Branch note: the only code change is constants plus test numbers; no new branches.

## Evidence (design 7.3, in `evidence/`)
Import into the worktree dist with SHA-256 before/after; self-tests; SP (de_dust2_cz, scratch profile) screenshots (idle, draw_initial, tilted reload, shot frame for flash and shell), no missing-sound log lines, reload counts 36 / 35, Full-Auto cadence, T cycle, drop with secondary, pick-up refusal; MP (+maxplayers 4, `tf_mode classic`, bots) third person, back, ground, Rifleman bot; back and ground tuning screenshots for the human; `tf_dev_armoury 22` SP and MP; real-build smoke SP and MP, no `Host_Error`. Evidence runs set `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, no mouse capture.

## Existing tests touched
Exactly the approved ones: `client/tf_trigger_selftest.cpp` lines 3734-3737 and the messages at 3737 and 3798.

## Other
- Database: none (no diagram). New environment variables: none; `TF_GALIL_SOUND_DIR` only changes default (README row updated).
- Stop after this plan; implement only on approval.

## Implementation notes (2026-12-16)

- Done as planned. One addition: `client/tf_weapon_anim_selftest.cpp` `TestGalilNamedSet` also pinned the old model's lengths (fallback fractions and the installed-model lengths, two checks failed with the new model: draw 0.781 not 0.567, etc.). It is the same kind of pin as the approved `tf_trigger_selftest.cpp` lines; changed to the ACE 23 values and **flagged for the human's confirmation** (it was not in the approved list).
- Back row (`backWeapon` slot 0), **re-tuned after the human's review (2026-12-16: the first row hung muzzle-up on the right side and stuck out right of the torso)**: `{ origin [16.9, -12.4, -65.8], angles [-17.0, -2.5, -43.6] }`: the `tf_dev_backweapon_start galil 0 -30` row moved 8 u along the Bomb x axis (`tf_dev_backweapon_ofs`), so the gun lies diagonally across the back, muzzle up over the left shoulder, stock at the right hip, like the AK-47 (side-by-side screenshot in the evidence). The first row was `[-9.4, -19.0, -64.3] / [19.0, 24.9, -42.4]`. `TestBackPenetration` (player and sas, five poses) passes.
- Ground row: `{ origin [-4.3, -45.5, 50.8], angles [0.9, -4.4, -171.2] }` from `tf_dev_groundweapon_start galil save`; the self-test places it centred, lowest point 0.1 u from the floor; screenshots show it lying flat.
- Muzzle flash and shell (D5): the first-person flash sits at the muzzle, the shell leaves the right of the receiver; `GALIL_SHELL_*` unchanged.
- The `.tools` scratch loadout (`Evidence` profile, Primary galil, secondary hkusp) is the `TF_LOADOUT_DIR` of every run.
- A rifleman bot carrying the Galil was not observed in the evidence runs (about 10 bot spawns rolled P90, USP, TMP, Dragunov; the Galil is in the Rifleman pool, pinned by `tf_bot_selftest`).
