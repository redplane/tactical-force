# P15cg.7 - implementation plan (approved by the human 2026-12-24 via the main session)

## Changes
- Fork `redplane/PrimeXT` `tf/p15cg7-ghost-one-hit-kill` from `tf-base-345`, PR #346, tag `tf-base-346`: `game_shared/tf_ghost_rules.{h,cpp}`, `server/tf_ghost_server.{h,cpp}` (`MeleeKillsAtOnce`, test-build
  `tf_dev_ghost_armour`), `server/tf_player_melee.cpp`, `client/tf_ghost_selftest.cpp` (`TestMeleeOneHit`, a new test; no existing test touched), `TACTICAL_FORCE.md`.
- `hl`: gitlink `tf-base-346`, this folder, `goal.md` / `features.md` rows. No FGD, weapon, loadout, data file, `tf_version.h`, environment variable or database change.

## Tests
- `tf_ghost_selftest` `TestMeleeOneHit` (8 checks): ghost vs Special Force true; outside a Ghost match false; Special Force attacker (vs Rebel or SF) false; Rebel vs Rebel false; attacker not a ghost (0) false;
  victim 0 / 3 / -1 false; `MeleeHitDamage` 35 / 42 -> 1000, 2000 stays, no one-hit keeps the knife damage; 1000 x 0.90 >> health.

## Results (test build, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, scratch `TF_LOADOUT_DIR`, own dist, de_dust2_cz, Ghost, host = Rebel ghost with the knife, 4 paused Special Force bots; cfg `evidence/cg7_a.cfg`, log `evidence/run-cg7.log`)
- `tf_ghost_selftest`: 112 passed, 0 failed.
- Slash on a bot with 100 HP + Kevlar + Helmet: `TFGHOST onehit attacker=1 victim=2 hp=100 armour=100 dmg=1000`, hp 100 -> -800, "Player killed Tango with knife", kill feed + First Kill mark
  (`shots/slash-onehit-killfeed.jpg`); slash on 100 HP + Kevlar: same (hp -> -800); stab (hold, release) on 100 HP + Kevlar + Helmet: same.
- Not run: a Special Force knife control hit and a bot-ghost attacker (same code path, covered by the pure self-test and `IsGhost` for fake clients); the real-build smoke run is with P15cg.8.
