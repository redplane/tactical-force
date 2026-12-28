# P15cp.4 evidence (2026-12-28)

Own worktree and dist, test build (`TF_EXPECT_KIND=test`), scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, `tf_mode zombie`, de_dust2_cz.

- Self-tests: 58 suites, 0 failed (`selftests-merged.txt`), run on the tree merged with P15cp.1 (tf-base-417). `tf_zombie_selftest` 264 passed.
- `tf_test_zombie knock` / `knock check`: 13 ok, 0 FAIL (`knock-after.txt`; 177.2, 236.2, 44.3 floor, 0.75 s interval, stagger over after 0.25 s).
  Note: the existing check "his top speed is a fifth (50 u/s) while staggered" is flaky by itself when the zombie bot happens to use its skill (275 * 0.2 = 55): it failed once in a run where the bot had started the skill, and passed on the rerun. Not changed (not part of the approved rewrites); the run used `tf_dev_bot_hold_move -1` so the bots stay still.
- Measured push, `tf_test_zombie chase 10` (new, test build): a zombie bot driven straight at a standing godded human from 25 m, no skill (250 u/s), the human fires one 30-damage bullet every 0.1 s, arrival = within 130 u; 10 runs each, deterministic:

| | control (no shots) | with the rifle | closing speed | lost |
|---|---|---|---|---|
| before P15cp.4 (tf-base-416 constants) | 3.51 s | 4.49 s | 5.57 m/s | 22 % |
| after P15cp.4 | 3.48 s | 6.22 s | 4.02 m/s | 44 % |

  (`chase-before.txt`, `chase-after.txt`; the estimate in the design was 19 % -> 40 %.)
- Clip for the phone: `D:\big-projects\hl\.tools\clips\p15cp4\zombie-knockback-option-a.mp4` (25 s, from per-frame screenshots, no sound; first half no shots, second half the rifle).
- Real build: `scripts\smoke-map.bat de_dust2_cz 40` logcheck OK; a 120 s Zombie match with 2 bots on the real game, logcheck `--quiet` OK, no Host_Error.
- Files changed in the fork (PR #419, tag tf-base-418): `game_shared/tf_knockback.h`, `client/tf_zombie_selftest.cpp`, `server/tf_zombie_test.cpp`, `server/tf_zombie_server.{h,cpp}` (comments), `server/bot/tf_bot.cpp` (test-build hook), `TACTICAL_FORCE.md`. No FGD, loadout, ballistics, back-weapon or ground-row change (no weapon added).
