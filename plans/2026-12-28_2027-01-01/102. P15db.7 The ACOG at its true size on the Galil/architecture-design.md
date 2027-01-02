# 102. P15db.7 The ACOG at its true size on the Galil - architecture design

- **Task:** folder 102, P15db.7. Feature: proposed **F83 (P15db.7)**, to be confirmed by the product-owner (F74-F79 are P15db, F80-F82 P15dc).
- **Source:** the human's bug report, 2027-01-02: "the ACOG scope was shrunk into the Galil's Picatinny tiny rail. So the designer agent must edit
  the Galil model to make the ACOG not shrunk on the weapon."
- **description.txt: NOT written by the architect.** The product-owner (with the human) must add `description.txt` to this folder before the
  work starts; this design is written against the report above and will be re-checked against the description once it exists.
- **Depends on:** 96 (P15db.4, the ACOG drawn on the gun) and 98 (P15db.6, acceptance), both merged. Two parts in order: **102a designer**
  (the Galil models, in the skins folder), then **102b developer** (hl and the fork).
- **Single-player / multiplayer:** both (the ACOG is drawn the same in both; nothing here is mode-dependent).
- **Status:** ready once `description.txt` exists and the human answers Q1-Q3 below (each has a default; the work can start on the defaults).
- **Author:** architect agent, 2027-01-02. Conventions followed: CLAUDE.md "Weapon variants and the ACOG (P15db)", "New gun -> its attachment
  row", the designer agent's rules (`.claude/agents/designer.md` sections 4, 6 and 7), the P15db.4 design and evidence (folder 96).

## Goal

The ACOG sits on the Galil's rail exactly as it sits on the other five ACOG guns (its clamp seated on the rail top, its whole body visible, at its
one true size), in first person and third person, because the Galil models carry a `scope_mount` bone in the right place, not because of a
scale or a large fit-row offset.

## Root cause (measured; nothing in the chain scales the ACOG)

**1. No scale exists anywhere in the chain.** Both Galil QCs and both ACOG QCs say `$scale 1.0`; the studio bone format has no geometric scale
(`mstudiobone_t` holds only default DoF values and their compression scales, `engine/studio.h`); SMD skeletons carry position and rotation only;
`CStudioModelRenderer::StudioAttachRoot` (`client/render/gl_studio_draw.cpp`) builds the ACOG root as `bones[scope_mount] x matrix3x4( row origin,
row angles, Vector( 1, 1, 1 ))`, and the ACOG view entity is drawn in the same pass and projection as the v_ Galil (the CS:S fov 74 included). The
ACOG is also at the same scale as the Galil itself: ACOG 5.03 u long against the v_ Galil's 32.0 u (ratio 0.157); a real TA31 (147 mm) on a real
ACE 23 (975 mm) is 0.151.

**2. The ACOG is pushed about 1 u down into the Galil's rail in first person.** The ACOG model's origin is, by its QC, "the centre of the base where
it clamps onto the rail, at rail-top height on the rail centre line"; its lowest point (the clamp jaws) is 0.21 u below its origin and its total
height is 2.10 u. Measured from the sources (vertices of `REF.smd` / `p_galil_ref.smd` transformed into the `scope_mount` bone frame; the top
of the mesh under the ACOG footprint, x -2.9 to 2.2 u, centre strip |y| < 0.5 u):

| Gun | model | rail top below the `scope_mount` bone | fit row origin z | ACOG seat |
|---|---|---|---|---|
| MP5 | v_ / p_ | 0.00 / 0.00 u | 0 / 0 | seated |
| MP7 | v_ | 0.00 u | 0 | seated |
| MP7 | p_ | not measurable from source (finished download, bone inserted into the compiled file by `p15db4_mount_bones.py` on `Line01`) | 0 | judged seated on the P15db.4 screenshots; re-checked in 102b |
| TMP | v_ / p_ | 0.01 / 0.01 u | 0 / 0 | seated |
| M4A1 | v_ / p_ | 0.00 / 0.00 u | 0 / 0 | seated |
| SG 552 | v_ / p_ | 0.00 / 0.00 u | 0 / 0 | seated |
| **Galil** | **v_** | **-0.52 u** (the bone floats 0.52 u above the rail) | **-1.5** | **sunk 0.98 u: the clamp and the lower half of the body (1.2 of its 2.1 u) are inside the rail and the top cover** |
| **Galil** | **p_** | **-0.50 u** | **0** | **floats 0.29 u above the rail in third person** |

The five other guns' `scope_mount` bones were placed by the designer on the rail top, so their rows are zero. The Galil's bone was added later by
`scripts/assets/p15db4_mount_bones.py` at a guessed place (`GALIL_BONE`: v_ (6.0, 0, 3.2), p_ (6.0, 0, 4.4) under `Gun`), 0.5 u above the rail. In
P15db.4 the view row was then tuned by eye against the floating look (evidence of folder 96: "0 is floating, 1.2 low is on the top cover",
chosen -1.5): the clamp was seated on the receiver shoulders beside the rail (-1.37 u) instead of on the rail (-0.52 u), so the rail now runs
inside the ACOG's clamp and the top cover hides the lower half of the scope. Only the upper tube shows, sitting flat on the thin rail: that is the
"shrunk into the tiny rail" look. The p_ row was left at zero, so in third person the ACOG floats instead.

**3. The Galil's rail is not smaller than the others'.** Width of the rail top at the mount: Galil 0.8-1.0 u, MP5 / MP7 / TMP / M4A1 / SG 552 0.8-1.0 u;
flat rail length: Galil 11 u, MP7 11.5, TMP 11, M4A1 11, MP5 13, SG 552 17 (v_ models). The ACOG is 1.44 u wide, the same clamp-over-rail proportion
as on the other guns. No rail rebuild is needed to fix the bug (see Q1).

**Answer to "do the other five have the same problem":** no. Their bones sit on the rail top (table above) and their rows are zero on both v_ and p_.
Only the p_ MP7 cannot be measured from a source; 102b re-checks it on a screenshot beside the others.

## Database changes, API changes, environment variables

None (no database, no API). No new environment variable: the developer removes the use of `TF_REBUILT_DIR` for the Galil only (see 102b); the
variable stays for the p_ MP7.

## 102a - the designer's model edit (skins folder, `D:\big-projects\tactical-force\skins\build_galil\`; nothing is committed to hl)

The designer owns the skins folder and the human's Blender; the other agents treat it as read-only. The fix is a bone in the right place; **the
gun mesh, its scale and its animations are not changed.**

1. **Add `scope_mount` as a first-class project bone of the Galil build** (the same way `silencer_mount` and `target_view` were added, designer
   rules section 6 "Bones"), so the finished `build_galil\v_galil.mdl` and `p_galil.mdl` carry it and no copy has to be patched in hl:
   - v_: in `prep.py` (`LOCAL`, the `Gun` frame: +X forward along the bore, +Y left, +Z up; the same frame in which `silencer_mount` is
     (17.75, 0, 1.33)) add `scope_mount` under `Gun` at **(6.0, 0.0, 2.68)**: x 6.0 is the current mount's place along the rail (the ACOG then spans
     Gun x 3.1 to 8.1 on the rail's flat part, Gun x about 1 to 12, ahead of the rear aperture sight at Gun x -1 to 1); z 2.68 is the measured rail
     top there (3.2 - 0.52). Axes = the `Gun` axes (no rotation). One 0.001 u anchor triangle, as for the other project bones.
   - p_: in `make_p_galil.py` (`extra` list) add `('scope_mount', v2p( <the same v_ Gun-frame point> ), GUN)`, so the p_ bone is derived from the v_
     one exactly as `silencer_mount`, `flash` and `eject` are (measured target under the p_ `Gun`: about (6.0, 0.0, 3.90)).
   - The designer confirms both numbers in Blender on the mesh (the rail-top height at the bone, the rail teeth's top, not the slot floor) before
     exporting; the rule is "the bone's origin is on the rail top on the rail's centre line", the numbers are the measured starting point.
2. **Attachments:** append `$attachment 6 "scope_mount" 0 0 0` to both QCs (v_ through `make_v_qc.py` `ATT`, p_ through `make_p_galil.py`'s QC
   text), after the existing six: attachments 0-5 (muzzle, shell ejection, `silencer_mount`, the three `target_view`) keep their indices; the v_
   `$keyvalues` view block (P15bu.1, fov 74) is unchanged.
3. **Nothing else changes:** `$scale 1.0` stays in both QCs; no bone scale, no mesh change, no rail change (unless the human picks otherwise in
   Q1 / Q2); the 11 named sequences of the v_ model and `idle` / `idle_empty` of the p_ model keep their frames, fps and events;
   `STUDIO_HAS_BONEWEIGHTS` stays set; the p_ model keeps the Bip01 skeleton.
4. **Build and check** (pxstudiomdl, in `build_galil\`): the compiled bone count is one more than the current skins build and equal to the hl
   rebuild's; every existing attachment at the same place as before; `check_mdl.py` / `p_check_scene.py` clean; the seat measure (the one used for
   the table above): the mesh top under the ACOG footprint (bone frame x -2.9 to 2.2 u, |y| < 0.5 u) is **0.00 +/- 0.02 u** on v_ and p_, like the
   other five guns.
5. **Preview for the human** (designer rule "show a preview before exporting"): `acog.smd` placed on the new bone in Blender, the v_ preview camera
   and a side view, beside the M4A1 with its ACOG, before and after; the human approves the look.
6. **Hand-off list** (designer rules section 7) to the developer: the two rebuilt files `build_galil\v_galil.mdl`, `p_galil.mdl`; the bone name and
   attachment index 6; "the fit rows are expected to be zero"; no other game-side need (no animation or sound change).

## 102b - the developer's follow-up (hl and the fork)

Branches: hl `features/p15db7-galil-acog-seat`; fork `tf/p15db7-galil-acog-seat` from the latest `tf-base-N` (only the self-test in the fork).
Own worktree and dist; test build for evidence, one real-build smoke.

1. **Install the designer's models, drop the patched copies.** `scripts\import-dev-assets.bat`: remove the two `call :skinas
   "%TF_REBUILT_DIR%\galil\..."` rows (today lines 1388-1389) so the plain `call :skin galil` row installs the designer's models; keep the p_ MP7 row;
   update the comments that name the Galil (the `TF_REBUILT_DIR` line 56, the block at 1383-1384) and any file count that includes them.
   `scripts\assets\p15db4_mount_bones.py`: remove the Galil part (`GALIL_FILES`, `GALIL_DIRS`, `GALIL_BONE`, `build_galil`, its call and its
   docstring lines); the p_ MP7 binary insert stays. (Leaving it would copy and recompile the designer's sources again for nothing; its
   `add_bone_smd` already skips a source that has the bone.)
2. **Refit the rows.** `content/tactical-force/data/weapons/weapon_galil.json` `mounts.scope`: `view` origin [0, 0, -1.5] -> **[0, 0, 0]**, `player`
   stays [0, 0, 0]. Judge by eye with `tf_dev_attach_force 1`, `tf_dev_attach_id 42` (`WEAPON_GALIL`), `tf_dev_attach_row view|player`,
   `tf_dev_attach_ofs`, `tf_dev_attach_ang`, `tf_dev_attach_print save`; a nudge of at most 0.3 u per axis and 3 degrees is allowed if a screenshot
   shows a gap or a clash; anything larger goes back to the designer (the bone is wrong).
3. **Self-test (new checks, no existing check changes)** in `client/tf_weapon_attach_selftest.cpp`, run by `tf_attach_selftest`:
   - `TestAttachRowsAreNudges` (pure data, always runs): for each of the six ACOG guns, the loaded fit row's `view` and `player` origins are within
     **0.3 u** on every axis and the angles within **3 degrees**: the bone carries the seat, a row never hides a model error. Fails today on the
     Galil (-1.5), passes after step 2.
   - `TestAttachSeatInstalled` (SKIP when the models are not installed, like `TestAttachModelsInstalled`): for each of the six guns, its installed
     v_ and p_ model posed at sequence `idle` frame 0 (the posing and skinning of `tf_back_fit::SkinFrame` with the model's `poseToBone`, as
     `TestInstalledViewModelProfiles` in `client/tf_viewmodel_style_selftest.cpp` does): (a) the `scope_mount` bone matrix has unit axes (length
     1 +/- 0.001, orthogonal): **the ACOG is drawn unscaled on every ACOG gun** (the human's concern, pinned); (b) the gun's skinned vertices,
     in the bone frame shifted by the gun's fit row origin, have their top over the ACOG footprint (x -2.9 to 2.2 u, |y| < 0.5 u, speck bones
     skipped) within **0.15 u** of zero (seated: neither sunk nor floating). The footprint numbers come from the installed ACOG model's own
     bounds (`v_acog.mdl` / `p_acog.mdl` skinned the same way), not constants, so a new attachment model keeps the check valid. One line per model on
     failure: `P15db.7 seat: <class> v_|p_ top=<z> unit=<0|1>`.
   - Existing tests that must change: **none** (`TestAttachTable`, `TestAttachModelsInstalled`, `TestAttachMountRows` keep passing; the Galil row
     changes value, not presence).
4. **Evidence** (`102. P15db.7 .../evidence.md`, screenshots under `.tools`, never committed; test build, `TF_LOADOUT_DIR` scratch, 1600x900,
   no mouse capture; the human's "go faster": one short run per view):
   - First person, idle and mid-reload: the Galil before (the P15db.4 shot `fp-mp7-galil-tmp-idle-final-rows.png`) and after, side by side with the
     M4A1 and the SG 552 (the two other rifles); the ACOG's clamp on the rail and its whole body visible.
   - Third person (a second client looking at the host, `tf_test_attach 1 look 2`): right side and behind-right, in hand; on the back; on the floor;
     the Galil beside the p_ MP7 and the M4A1 (this also re-checks the p_ MP7 seat, which has no source to measure).
   - The ACOG zoom on the Galil unchanged (overlay screenshot), single-player one shot and multiplayer one shot (SP/MP parity).
   - `tf_attach_selftest`: 0 failed, the two new checks passing, with the six seat lines printed once.
   - One real-build smoke (`scripts\smoke-map.bat`, `logcheck --quiet` clean).
5. **Documents:** one line in `game/primext/TACTICAL_FORCE.md` "Weapon variants and the ACOG (P15db)": the `scope_mount` bone sits on the rail top
   on the rail's centre line (the ACOG's origin is its clamp seat), the fit rows are nudges of at most 0.3 u / 3 degrees, pinned by
   `TestAttachRowsAreNudges` and `TestAttachSeatInstalled`. The same sentence is proposed for the CLAUDE.md bullet "New gun -> its attachment row",
   the three agent "Project wiring - hl" blocks, and `.claude/agents/designer.md` section 4 (which today says "the bone only needs a sensible rail
   position"): **these files change only after the human approves** (agent files and CLAUDE.md).

## Files to create / change

| Part | File | Change |
|---|---|---|
| 102a | `D:\big-projects\tactical-force\skins\build_galil\prep.py`, `make_p_galil.py`, `make_v_qc.py`, `v_galil.qc`, `p_galil.qc`, the exported SMDs, `v_galil.mdl`, `p_galil.mdl` | the `scope_mount` bone and attachment 6 (designer only) |
| 102b | `scripts\import-dev-assets.bat` | the two Galil `TF_REBUILT_DIR` rows and their comments removed |
| 102b | `scripts\assets\p15db4_mount_bones.py` | the Galil part removed, the p_ MP7 part kept |
| 102b | `content\tactical-force\data\weapons\weapon_galil.json` | `mounts.scope.view.origin` [0, 0, 0] (or a nudge within 0.3 u) |
| 102b | `game\primext\client\tf_weapon_attach_selftest.cpp` | `TestAttachRowsAreNudges`, `TestAttachSeatInstalled`, both called from `AttachSelfTest_f` |
| 102b | `game\primext\TACTICAL_FORCE.md` | the seat rule line |
| 102b, after approval | `CLAUDE.md`, the three agent files' wiring blocks, `.claude\agents\designer.md` section 4 | the seat rule sentence |
| 102b | `plans\2026-12-28_2027-01-01\102. P15db.7 ...\evidence.md` | the evidence list |

## Contract

- Model contract (both Galil models, like the other five ACOG guns): a bone named `scope_mount`, child of `Gun`, axes = `Gun` axes (+X forward,
  +Z up), origin on the rail top on the rail's centre line; QC attachment 6 names it; no scale anywhere.
- Data contract: `mounts.scope.view` and `.player` rows of every ACOG gun are nudges: |origin| <= 0.3 u per axis, |angles| <= 3 degrees.
- Self-test signatures (file-local, `client/tf_weapon_attach_selftest.cpp`): `void TestAttachRowsAreNudges( void );`,
  `void TestAttachSeatInstalled( void );` (`TF_DEV_TESTS` only, like the file).
- No change to `tf_attach_draw`, `StudioAttachRoot`, `tf_attach_fit` or the ACOG models: the drawing rule was right.

## Done when

- The designer's `v_galil.mdl` / `p_galil.mdl` carry `scope_mount` on the rail top (seat 0.00 +/- 0.02 u), approved by the human on the preview.
- `import-dev-assets.bat` installs them through `call :skin galil`; the Galil rows of `TF_REBUILT_DIR` and of `p15db4_mount_bones.py` are gone.
- The Galil fit rows are zero or a nudge within 0.3 u / 3 degrees; the screenshots show the ACOG seated and whole on the Galil in first and third
  person, on the back and on the floor, like the M4A1 and the SG 552; the p_ MP7 re-checked.
- `tf_attach_selftest` 0 failed (the two new checks included); clean x64 test and real builds; one real-build smoke; conventions met.

## Open questions for the human (each has a default)

- **Q1 The rail.** The Galil's rail measures the same as the other five guns' rails (0.8-1.0 u wide, 11 u long); the "tiny rail" look comes from the
  ACOG being pushed 1 u into it. Default: **keep the rail as is, only the bone moves**. Alternative: the designer also models a taller / longer
  Picatinny rail (changes the plain Galil's look too).
- **Q2 The rear aperture sight.** The Galil's large rear sight (Gun x -1 to 1) stays just behind the ACOG and, being nearer the camera, looks big
  beside it in the CS:S view. Default: **keep it** (the plain Galil needs it). Alternatives: fold it down in the model for every Galil, or hide it
  only when an ACOG is mounted (a bodygroup plus code: a separate, larger task).
- **Q3 Size.** The ACOG stays at its one true size (no per-gun scale; the human asked for no scale hack). On a true-scale Galil a true ACOG is about
  15 % of the gun's length (20 % on the shorter M4A1), so after the fix it will still look a little smaller beside the Galil than beside the M4A1.
  Default: **accept that**. If the human wants it larger on the Galil only, that is a per-gun scale, which he has ruled out so far.
