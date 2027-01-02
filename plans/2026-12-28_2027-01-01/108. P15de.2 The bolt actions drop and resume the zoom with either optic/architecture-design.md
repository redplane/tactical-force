# Architecture design - 108. P15de.2 The bolt actions drop and resume the zoom with either optic

- **Task:** 108, P15de.2, feature F89; the human's follow-up of 2027-01-02 (see description.txt). Depends on 107 (PrimeXT tf-base-515).
- **Root cause (reproduced in the test build before the fix, `evidence/fov-per-8-frames-before-fix.txt`):** `tf_scope::ResumesAfterShot( id, item )`
  returned true on a bolt action only when the item's row had `resumeAfterShot` (the 8x); the ACOG row has it false, so an ACOG AWP or ACOG Scout kept
  FOV 55 for all 128 frames after a shot while the bolt was worked. The 8x path was already right on the client and the server (`TFSCOPE zoom=0 (shot)`
  then `TFSCOPE resume fov=40` on both sides, about 1.1 s later). No prediction mismatch.
- **Change:** `ResumesAfterShot`: own row -> its flag (AR-10, Dragunov: false); a bolt action (`kBoltActionMounts`: AWP, Scout) -> true for any
  mounted optic that has a zoom row; else false. Nothing else changes: `CScopedWeaponContext::ScopedShot` already drops the zoom and arms the resume
  (`iuser3`), `ItemPostFrameBegin` resumes at the end of the bolt, reload / holster / toggle cancel it. The mount-path guns and the AUG A3 never call
  the resume. The 8x row keeps `resumeAfterShot` true (documentation only; the gun decides).
- **Files:** PrimeXT `game_shared/weapons/tf_scope.{h,cpp}` (rule), comments in `tf_scoped_weapon.cpp`, `awp.{h,cpp}`, `scout.{h,cpp}`;
  `client/scope_selftest.cpp`; `TACTICAL_FORCE.md`. hl: plans, the gitlink.
- **Tests changed:** `scope_selftest`: `TestAwpMountedScope` (AWP + ACOG: a shot drops and the zoom returns after the bolt, was "keeps the zoom"),
  the `ResumesAfterShot` branch check (ACOG on the Scout / AWP now true, ACOG on the AUG A3 false), `TestOpticsLive` Scout + ACOG (drop and resume).
- **No API, database or environment change.**
