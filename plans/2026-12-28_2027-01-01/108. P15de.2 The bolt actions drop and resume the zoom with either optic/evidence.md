# Evidence - 108. P15de.2 The bolt actions drop and resume the zoom with either optic

Build: PrimeXT `tf-base-516` (PR #517). Test build, `TF_LOADOUT_DIR=D:\big-projects\hl\.tools\p15de\loadout`, 1600x900 via `scripts\run.bat`, SP `de_dust2_cz`.
The FOV was read with `tf_test_attach 1 zoom` every 8 frames for 128 frames after one shot (60 fps), with the `TFSCOPE` client and server lines.

## Step 1: reproduced before the fix (`evidence/fov-per-8-frames-before-fix.txt`, build tf-base-515)

- **AWP + ACOG:** no drop. FOV 55 at every sample T8 ... T128 after the shot, during the whole bolt cycle (what the human saw).
- **Scout + ACOG:** the same, FOV 55 throughout.
- **AWP + 8x:** correct already. `TFSCOPE zoom=0 (shot)` on the client and the server, FOV 0 from T8 to T64, `TFSCOPE resume fov=40` on both sides, FOV 40 from T72.
- **Root cause:** `tf_scope::ResumesAfterShot` returned true on a bolt action only for an optic whose own row has `resumeAfterShot` (the 8x: P15de.1 reading R2). The ACOG's row has it false. Client prediction and the server agreed in every case: no prediction bug, and the 8x path needed no fix.

## After the fix (`evidence/fov-per-8-frames-after-fix.txt`, build tf-base-516)

| Case | Shot | During the bolt | After the bolt |
|---|---|---|---|
| AWP + ACOG | `TFSCOPE zoom=0 (shot)` client and server | FOV 0 at T8 ... T56 | `TFSCOPE resume fov=55` both sides |
| AWP + 8x | `zoom=0 (shot)` both sides | FOV 0 at T8 ... T64 | `resume fov=40` both sides |
| Scout + ACOG | `zoom=0 (shot)` both sides | FOV 0 at T8 ... T32 | `resume fov=55` both sides |
| Scout + 8x | `zoom=0 (shot)` both sides | FOV 0 at T8 ... T48 | `resume fov=40` both sides |
| AUG A3 + 8x (regression) | full-auto, fire held 64 frames | FOV 40 at every sample, no drop | still FOV 40 |

The zoom comes back when the next shot is allowed, at the end of the bolt, the Scout's 1.25 s cycle and the AWP's 1.45 s cycle. The sampled frame of the resume differs by case because the samples are 8 frames apart.

Screenshots (not committed): `D:\big-projects\hl\.tools\p15de\evidence\p15de2-bolt_00.png` .. `_02.png`: for each bolt-action case the zoomed overlay, the unzoomed view model working the bolt, and the overlay again; and the AUG A3 + 8x still zoomed during a burst.

## Self-tests (test build, `evidence/selftests.txt`)

scope 188/0, attach 135/1 (the pre-existing MP7 p_ seat check, untouched), player_anim 199/0, weapons 1314/0, trigger 997/0. Changed checks: `TestAwpMountedScope` (an ACOG AWP shot drops the zoom and it returns after the bolt), the `ResumesAfterShot` branches, and `TestOpticsLive` Scout + ACOG.

## Video

`D:\big-projects\hl\.tools\p15de\p15de2-bolt-resume.mp4` (captioned, H.264 1280x720, made from per-frame screenshots with `scripts\make-clip.py`): the four bolt-action cases and the AUG A3 + 8x burst.

## Documents

`TACTICAL_FORCE.md` (P15de bolt-action bullet and a "P15de.2" section). `convention-changes.patch` in this folder supersedes task 107's: it carries the P15de.1 wording with the corrected bolt-action rule. It applies cleanly with `git apply --ignore-whitespace` and is not applied, pending the human's own go-ahead.
