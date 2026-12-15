# P15bh.1: tf_trigger_selftest crash: cause, fix, result

Fork branch `tf/p15bh1-trigger-selftest-crash` from `tf-base-242`, redplane/PrimeXT#244 (merged, tag `tf-base-243`); hl branch `features/p15bh1-trigger-selftest-crash`; worktree
`D:\big-projects\hl-wt\p15bh1`.

## Cause

- **Where:** `client/tf_trigger_selftest.cpp`, `TestAR10ModelLength` (runs right after the AR-10 context tests, which is why the last
  line printed before the crash is "AR-10 empty: no round fires ...").
- **What:** the check formats its name into `char name[160]` with `sprintf_s`. When the AR-10 v_ model cannot be read, the text gets
  " (dev assets missing, run scripts\import-dev-assets.bat)" appended and is 163 bytes. `sprintf_s` does not truncate: on overflow it
  calls the CRT invalid-parameter handler, which ends the process at once with a fast fail (0xC0000409), so the engine's crash handler
  writes no stack and the suite never prints its summary.
- **When:** only when the model cannot be read: the suite run from the main menu (no map loaded, so no model can be loaded), or an
  install without `v_ar-10.mdl`. With a map loaded and the model installed it passes (900 passed, 0 failed, SP). It is not SP / MP
  specific. It is a code bug in test-only code (a too-small message buffer), not a missing asset: a missing asset should give a FAIL
  line, not kill the game. No gameplay code is touched.

## Fix (test build only; the real game is unchanged)

- The six client self-test files that used `sprintf_s` for messages and paths (`tf_trigger`, `tf_weapon_anim`, `tf_flashbang`,
  `tf_grenade`, `tf_melee`, `tf_shield` selftests, 77 calls) use `snprintf` (same arguments; it truncates instead of aborting), so a
  long message can never crash the game again.
- The two "installed model" name buffers that carry the suffix are 256 bytes, so the full text is printed.

## Results

- Main menu, before: crash 0xC0000409. After: no crash, `tf_trigger_selftest: 848 passed, 40 failed`; the 40 are the checks that
  need models (installed-model lengths and the reload / empty-weapon checks that read them) and fail with a clear line, as expected
  without a map (`evidence/log-crash-before-after.txt`).
- SP and MP (`+maxplayers 2`), de_dust2_cz, `tf_mode classic`: all 30 client self-tests ran; `tf_trigger_selftest: 900 passed, 0 failed`
  in both; every other suite 0 failed except the pre-existing `P13p precache` in `tf_weapons_selftest` (fails on tf-base-238 too on
  this install) (`evidence/log-selftests-sp-mp.txt`).
- Test build and real build x64 clean; real-build SP smoke, no `Host_Error` (`evidence/log-real-build-smoke.txt`).
