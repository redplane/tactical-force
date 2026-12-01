# P14i implementation plan: the last round plays the view model's last-shot animation

Status: IMPLEMENTED 2026-12-01 (plan approved by the human the same day); see section 8. Design: `architecture-design.md` (approved 2026-12-01, Q1 to Q4 at the defaults:
weapons without a last-shot sequence play their normal shoot animation; the slide-back frame is held until reload or switch; no CLAUDE.md / agent-wiring convention line).

## 1. Branches and PRs

- Fork `redplane/PrimeXT`: branch `tf/p14i-last-shot-animation` from `tf-base-80` (5b3c5e5, merge commit 0a1be57 is the gitlink), one code commit, PR into `master`, merge commit, tag **tf-base-81**.
- hl: branch `features/p14i-last-shot-animation` (worktree `D:\big-projects\hl-p14i`, created from origin/main a383c90, own `dist\x64`; `D:\big-projects\hl\dist\x64` is never touched and no game process I did not start is killed). The hl PR (base `main`) carries:
  the gitlink bump to `tf-base-81`; this plan with its result section and `evidence/`; **and the previously uncommitted design material copied from the main checkout**: the modified
  `plans/2026-11-30_2026-12-04/architecture.md` (P14h to P14m section) and the design folders `p14h-npc-corpse-removal/`, `p14j-studio-additive-textures/`, `p14k-remove-weapon-w-models/`,
  `p14l-xm1014/`, `p14m-glock17/` (already copied into the worktree). `p14h-npc-corpse-removal/` is included as it is in the main checkout, with no edit: P14h's merged PR #93 already carries its own plan, so if that folder collides with files on main I keep main's version and add only what is missing (checked at commit time).
- Nothing in `D:\big-projects\hl` (the main checkout) is edited, deleted or checked out.
- Order: build and test in the fork submodule of the worktree -> fork PR merge + tag -> hl commit with the gitlink -> hl PR.

## 2. Changes (fork, `game/primext/`)

1. `game_shared/weapons/tf_shoot_anim.h` (pure, no engine calls beyond the studio header struct):
   `kNoSequence = -1`; `FindSequenceByLabel( const studiohdr_t *hdr, const char *label )` (case-insensitive; -1 for a null header, wrong ident, no match, null label); `FindLastShotSequence( hdr )`
   (names in this order, first match wins: `shoot_empty`, `shootempty`, `shoot_last`, `shootlast`, `fire_empty`, `fire_last`, `lastshot`, `shoot_lastround`); `ChooseShootAnim( lastShot, lastShotAnim, normalAnim )`.
2. `game_shared/weapons/tf_weapon_registry.{h,cpp}`: new `WeaponEntry::lastShotAnim` (int, -1 = none); ten rows filled from the per-weapon `<W>_LAST_SHOT_ANIM`.
3. The ten weapon headers (`hk_usp.h`, `colt_python.h`, `ar10.h`, `aug_a2.h`, `awp.h`, `dragunov.h`, `famas_g2.h`, `m3.h`, `mp7.h`, `p90.h`): `#define <W>_LAST_SHOT_ANIM` next to the sequence enum:
   `HKUSP_SHOOT_EMPTY` (4), `COLTPYTHON_SHOOT_EMPTY` (3), `-1` for the other eight. The existing `HKUSP_SHOOT_EMPTY` / `COLTPYTHON_SHOOT_EMPTY` constants and `*_SHOOT_EMPTY_ANIM_TIME` stay.
4. `game_shared/weapon_context.{h,cpp}`: `CBaseWeaponContext::LastShotAnim()` (registry row of `m_iId`, else -1, e.g. the dev primary), `PlaysLastShotAnim()` and `HoldsLastShotPose()`
   (both `m_iClip == 0 && LastShotAnim() >= 0`; the first is called after the decrement). One small log line on the shot is not added: the existing `TFANIM shoot ... seq=` line (`SendShootAnim`) is the evidence on both sides.
5. The ten weapon `.cpp` files, fire path: the anim is `PlaysLastShotAnim() ? LastShotAnim() : <normal pick>`, via `ChooseShootAnim` where the pick is a plain value. USP and Colt: the random number is
   still drawn only when the normal pick is used (today's order, so client and server stay in step and the event `iparam1` is unchanged); `bparam1 = (m_iClip == 0)` is untouched. The eight others call the
   same helper (their `LastShotAnim()` is -1, so behaviour is identical). AWP / M3 keep their own paths (one decrement per pull, a multi-pellet pull is one decrement).
   `WeaponIdle` of all ten: early return when `HoldsLastShotPose()`; the USP / Colt `if( m_iClip != 0 )` test is replaced by it (same behaviour).
   The fire event and the client event files are unchanged (`EV_WeaponAnimation( iparam1 )` already plays what the weapon sent).
6. `client/tf_trigger_selftest.cpp`: the four new groups of section 3 (added to `TriggerSelfTest_f`, test build only, `#ifdef TF_DEV_TESTS` as the file already is).
7. `TACTICAL_FORCE.md`: a "Last-shot animation" paragraph (the rule, the registry field, the pose hold, the self-test) and one line in the "Adding a weapon" checklist.

No FGD change, no back-weapon or ground data file (no weapon is added). No database, no new environment variable, no new cvar, no `delta.lst` or message change, no change to `CLAUDE.md` / agent files.
No existing test changes (the USP and Colt constants and their tests stay as they are).

## 3. Test cases (test build self-tests, `tf_trigger_selftest`)

- `TestLastShotLookup` (pure, synthetic in-memory header): `FindSequenceByLabel`: null header, wrong ident, zero sequences, null label, exact match, mixed case (`Shoot_Empty`), no match, label that is only a prefix of a sequence name (no match).
  `FindLastShotSequence`: `Fire_Empty`, `ShootLast`, `LastShot`, two candidates (the earlier name in the list wins, regardless of sequence order), none (a `reload_empty` model returns -1, like the FAMAS).
  `ChooseShootAnim`: last shot with a sequence, last shot with -1, not last shot with a sequence, not last shot with -1.
- `TestLastShotRegistry`: USP 4, Colt 3, the other eight -1 (constants, no model needed); every row is -1 or below the sequence count of its model when installed (SKIP line otherwise); a weapon id with no row gives -1.
- `TestLastShotInstalledModels`: for every registry row, `FindLastShotSequence` of the installed v_ model (`CL_LoadModel`, the `TestDragunovModelLength` pattern) equals `lastShotAnim`; a SKIP line per missing model, never a failure.
  A weapon that ignores a last-shot sequence its model has therefore fails.
- `TestLastShotContext` (USP and Colt with the client layer, then an AR-10 and an MP7): clip 2 -> fire -> a normal shoot anim, no pose hold, idle still runs; clip 1 -> fire -> the last-shot anim (4 / 3) in `SendWeaponAnim` and in the
  event `iparam1`, `HoldsLastShotPose()` true; `WeaponIdle` after the idle time sends no animation while empty; a dry click does not play an animation; after `Reload` completes (clip > 0) the hold is released and the idle plays again;
  a redeployed empty weapon sends its normal draw (the draw index) and then no idle; AR-10 / MP7 at clip 1: a normal shoot anim, idle still runs, `HoldsLastShotPose()` false.
- Every branch of the new helpers is covered by the cases above (`LastShotAnim` with row / without row; `PlaysLastShotAnim` and `HoldsLastShotPose` clip 0 / clip > 0 x sequence / none).
- Existing groups (nav, weapons, accuracy, scope, trigger, crosshair, player anim, npc) must stay all-pass; their counts are logged before and after.

## 4. In-game evidence (test build, own worktree dist, `scripts\run.bat x64 +map <map>`, window 1600x900, `TF_EXPECT_KIND=test`)

All in `evidence/` of this task folder (configs, logs, small JPEGs).

1. **USP last round (the human's "very important" check):** give the USP, set `tf_dev` ammo so the magazine is short or fire the 12 rounds; screenshot **right after the last shot** (slide locked back), and one **3 s later** (slide still back, no idle motion);
   logs `TFANIM shoot w=hk-usp seq=4 ... side=client` and `side=server` on the last round, `seq=1..3` before it; a `TFSHOT fire clip=0` line next to it. A further screenshot after the reload shows the slide forward.
2. **Colt Python last round:** the same two screenshots and `TFANIM shoot w=colt-python seq=3 ... side=client` and `side=server`.
3. **A weapon without a last-shot sequence (MP7):** the last round logs a normal `TFANIM shoot` seq (not a reload / other index) on client and server, the idle then runs as before.
4. **Listen server (`+maxplayers 4`) with a second client:** the second client's own USP last round shows the same `seq=4` on its `side=client` log and the server's `side=server p=<index>`; no `Host_Error`.
5. **Real-build smoke run** (`build-game.bat x64`): single-player map, a few USP rounds including the last one, the `TFANIM` / `TFSHOT` lines are present (they are in both builds), no `Host_Error`; the test-only self-test commands are absent (as designed).
6. Developer rules of P14f section 8: builds and runs only in `D:\big-projects\hl-p14i`; each run stops only the PID it started (the P14h scripts `run1.sh` / `mp.sh` pattern, copied into `.tools/`); the user's `dist\x64` and game are never touched.

## 5. Builds and checks

`scripts\build-engine.bat x64` (once for the worktree), `scripts\build-game.bat x64 test`, `scripts\build-game.bat x64`: clean, 0 errors. `import-dev-assets.bat` into the worktree dist so the installed-model self-test runs (not SKIP).
Self-test run `tf_trigger_selftest` and the other groups, logs saved. No lint step.

## 6. Existing tests touched

None.

## 7. Risks and notes

- The pose hold depends on the idle returning early only while `m_iClip == 0`. If a weapon is switched away and back empty it plays its normal draw and then holds (the draw's last frame), as agreed in Q3.
- `SendShootAnim` blocks the reload for the last-shot animation's length (as today for the USP / Colt); unchanged.
- Client prediction: the choice uses only `m_iClip` and the constant, so the predicting client and the server cannot diverge; the `side=client` / `side=server` logs prove it.
- The Glock 17 (P14m) and XM1014 (P14l) later add their own `<W>_LAST_SHOT_ANIM` row; `TestLastShotInstalledModels` fails them if forgotten.

## 8. Result (implemented 2026-12-01)

Fork: branch `tf/p14i-last-shot-animation` from `tf-base-80`, one code commit (58687dc), fork PR #82 (merge commit), tag **tf-base-81** (merge commit `dca7276`, the hl gitlink).
All builds and runs in the worktree `D:ig-projects\hl-p14i` with its own `distd`; `D:ig-projects\hl\distd` was not touched; each run stopped only the PID it started (`.tools/run1.sh`, `.tools/mp.sh`).

Implemented as planned (section 2). Deviations, all small:
- The self-test hold check uses a magazine with **no reserve ammo**: an empty weapon with reserve ammo reloads by itself when the shoot animation ends (`tf_reload_gate::AutoReloadDue`, unchanged, so the pose is held "until the reload"). With no ammo at all the pose stays. The first test run failed 4 checks on exactly this (reserve 60 started the auto reload); the test was fixed, not the rule.
- `TF_ClientStudioHeader( modelIndex )` was added to `client_weapon_layer_impl.{h,cpp}` (test needs the studio header of the installed model).
- `p14h-npc-corpse-removal/`: main already had its `implementation-plan.md` and `evidence/` (PR #93), so main's version is kept and only the missing `description.txt` and `architecture-design.md` are added in this PR.

Builds: `build-engine.bat x64`, `build-game.bat x64 test` and `build-game.bat x64`: clean, 0 errors.
Self-tests (`evidence/run-test-selftests.log`, installed dev assets so no SKIP): `tf_trigger_selftest` **421 passed, 0 failed** (380 before, +41: lookup, registry, installed models for all 10 weapons, USP / Colt / AR-10 / MP7 / P90 contexts); npc 243, nav 143, weapons 760, accuracy 300, scope 127, crosshair 197, player anim 126: all 0 failed.

In-game checks (test build, `de_dust2_cz`, `developer 2`, no `Host_Error` in any log):

| # | Check | Result |
|---|---|---|
| 1 | USP last round (`run-test-usp.log`, `run-test-usp-hold.log`, `shot-usp-*.jpg`) | rounds 1 to 11 log `TFANIM shoot w=hk-usp seq=1..2`, the 12th logs **`seq=4` on `side=client` and `side=server`** next to `TFSHOT fire clip=0`. Screenshot right after the last round: slide locked back (`shot-usp-after-last-round.jpg`). Hold run: all 112 rounds fired (reserve 0 at the end, `TFRELOAD done clip=4 reserve=0`), last round `seq=4`; `shot-usp-empty.jpg` / `shot-usp-6s.jpg`: HUD 0/0, slide still back 6 s later, no idle motion |
| 2 | Colt Python last round (`run-test-colt.log`, `shot-colt-*.jpg`) | every magazine ends with **`seq=3` on client and server**; final round with reserve 0; `shot-colt-6s.jpg` (0/0) shows the hammer-back last-shot pose still held after 6 s, `shot-colt-ref.jpg` is the normal pose for comparison |
| 3 | MP7 (no last-shot sequence, `run-test-mp7.log`) | the empty round logs `TFSHOT fire clip=0` with a normal `seq=3` (shoot1..3 are 3..5); the idle runs after it |
| 4 | listen server `+maxplayers 4` with a second client (`run-test-mp.log`) | `players : 2 active (4 max)`; the second client's own USP: `TFANIM shoot w=hk-usp seq=4 ... side=server p=2`. The second client's `side=client` lines are not in the log (both processes share one `engine.log`); the client side is proven by checks 1 and 2 |
| 5 | real build smoke (`run-game-usp.log`) | `build-game.bat x64`, single-player, USP: last round `seq=4` on client and server, no error. No self-test or `tf_dev_*` command in this build |

Notes for the human: (1) with reserve ammo the USP and Colt play `shoot_empty` and then start the automatic reload about 0.4 s (USP) later, as before; the long hold is visible when there is no ammo left or the weapon was not auto-reloaded. This is the existing reload rule and was not changed. (2) The AWP, M3, AR-10, Dragunov idle already skipped clip 0; that is untouched (they have no last-shot sequence, so `HoldsLastShotPose()` is false for them).

Files: fork `game_shared/weapons/tf_shoot_anim.h`, `tf_weapon_registry.{h,cpp}`, the 10 weapon `.h` / `.cpp`, `game_shared/weapon_context.{h,cpp}`, `client/client_weapon_layer_impl.{h,cpp}`, `client/tf_trigger_selftest.cpp`, `TACTICAL_FORCE.md`; hl: gitlink `tf-base-81`, this plan, `evidence/`, the P14h to P14m design material (`architecture.md` section, `p14h` description and design, `p14j` to `p14m` folders). No FGD, back-weapon or ground-row change (no weapon added), no CLAUDE.md change (Q4).
