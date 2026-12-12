# P15az.9: the back shield leans on the back when standing

Human 2026-12-12 (real game): "the shield does not lean on the player's back when he stands, when crouched it is ok." Coordinator: the panel lies flat against the back and follows its slope; not forced vertical in world space.

## Finding
The previous row (P15az.8) stood the panel exactly vertical in the standing aim pose. The standing torso leans forward and the back is not a plane (shoulder blades and the seat protrude, the lumbar line is recessed), so a vertical panel touched the lower back and left about 3 u at the shoulder blades (and the legs bend away below the hips). Crouched, the torso is upright and the panel (rigid on the Bomb bone) already hugged the back.

## One row is enough (no per-pose correction)
A small forward tilt of the panel top plus a 0.5 u move towards the back fits the standing back along its height (shoulder blades through the lower back), and the crouched look stays what the human approved (before / after crouched images are the same within a few degrees). The first try (tilt 10 degrees) opened a gap at the lower back, so the best fit is a small tilt: 3.5 degrees.

- `tf_test_shield <n> backfit <x> <y> <z> [tilt]` (fork PR, test build only): the optional tilt turns the panel top towards the front about the lateral axis.
- `backWeapon` slot 0: **`"origin": [-3.3, 21.0, 5.2]`, `"angles": [31.7, -78.9, -3.3]`** (centre 8.5 u behind the holder's origin, 2 u above it, tilt 3.5 degrees; before `[-1.7, 19.2, 5.9]` / `[36.5, -79.2, -2.8]`). No roll or sideways tilt (the long edge is along the spine).
- The ground row is unchanged.

## Evidence (`evidence/`, test build, own dist)
`after-standing-side-crouched-running-behind-behindright.jpg`, `before-vs-after-standing-side.jpg`, `before-vs-after-crouched-side.jpg`, `after-standing-side-full.jpg`, logs and scripts. The back box (cyan) still covers the panel from behind, behind-right and the side. `tf_test_shield` MP 25 ok, SP 24 ok (back and front reductions 80), real bot knife 5 ok, 29 self-test suites 0 failed.

## Limits
- Judged in the pistol standing pose; a weapon whose standing pose leans differently (a rifle) can leave about 1 to 2 u of gap or contact at one end: the panel is a rigid plane on a curved back.
- Crouched the panel follows the torso (about 30 degrees), as approved.
