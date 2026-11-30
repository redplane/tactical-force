# P13t implementation plan: first-person muzzle flash

Status: PLAN ONLY, waiting for the human's approval. Design: `architecture-design.md` (READY, approved: Counter-Strike sprites imported through
`import-dev-assets.bat`, every flash in one code path, a size per weapon class with pistols smallest; Q4 to Q6 at the defaults).

## Tag order change
The design says P13t lands as `tf-base-68` and P13r as `tf-base-69`. P13r was implemented first (the human allowed it while this plan waited) and
is merged as **`tf-base-68`** (fork PR #69). So P13t branches from `tf-base-68` and tags **`tf-base-69`**.

## Branch / PR plan
- Fork `redplane/PrimeXT`: branch `tf/p13t-first-person-muzzle-flash` from `tf-base-68`, separate worktree (`.tools\p13t\fork`), PR into `master`,
  merge after the human approves the sizes on the screenshots, tag `tf-base-69`.
- `hl`: branch `features/p13t-first-person-muzzle-flash` from `main`: `scripts\import-dev-assets.bat` (3 rows), the gitlink (`git update-index
  --cacheinfo`, the shared `game/primext` checkout is not switched), this folder with `evidence/`, a P13t line in the sprint `architecture.md`.
  Private installs under `.tools\p13t`; `dist\x64` untouched. No sprite is committed: the 3 CS files are copied into my private install from
  `C:\Games\Counter-Strike Half-Life Edition\cstrike\sprites` by running the import script against the private install (the script takes the
  destination from its arguments; if it can only target `dist\x64`, I copy the three files by hand and say so, and test the script rows by running
  it only with a dry-run or on a copy).

## Changes (fork `game/primext`)
1. NEW `game_shared/weapons/tf_muzzle_flash.{h,cpp}` (pure): `kSprites` (3 paths `sprites/weapons/muzzleflash1..3.spr`), `SpriteIndex`, class scale
   table (starting values 0.20 pistol, 0.30 SMG, 0.40 shotgun and rifle, 0.45 marksman, 0.50 sniper), per-weapon override table, `ScaleForWeapon`,
   `Scale( id, viewModel )`, `ViewModelToWorldProjection`. Own plain `Vec3` as in P13o / P13q (the pure files stay free of the engine `Vector`).
2. `client/entity.cpp`: `HUD_MuzzleFlash` draws the sprite temp entity (`kRenderTransAdd`, random frame and roll, `EF_FULLBRIGHT`; the view model
   adds `EF_NOREFLECT|EF_NODEPTHTEST`), signature `( e, pos, fwd, type, weaponId )` replacing `mul`; the weapon id comes from the local player's
   weapon for the view model and from the shooter's `weaponmodel` for a player model (`TF_WeaponIdForPlayerModel`, cached); the 5001 / 5011 / 5021 /
   5031 cases and P13q's `TF_RemoteMuzzleFlash` (which already finds the weapon from `weaponmodel`) call the new signature; cvar `tf_muzzle_debug`.
3. `client/render/gl_studio_draw.cpp` / `gl_studio.h`: `R_StudioViewModelFov()` accessor (the view-model FOV factor of 4.3); the frame-0 event guard of
   4.5 only if the first-person check shows a shot without a `TFMUZZLE` line (I record in the results whether it was needed).
4. `server/weapons.cpp:403`: `PRECACHE_MODEL( "models/m_flash1.mdl" )` replaced by the 3 sprites; the client no longer asks for `m_flash1.mdl`
   (`entity.cpp:367`), which removes the engine.log error.
5. `client/tf_weapons_selftest.cpp`: `TestMuzzleFlash` (new function, called from the existing command). `TACTICAL_FORCE.md`: "Muzzle flash (P13t)".

## Changes (hl)
`scripts\import-dev-assets.bat` (3 rows with the SHA-256 hashes of the design, the file count in its summary), the gitlink, `README.md` or the script
header line that lists the imported files if it counts them, this folder. No FGD, back-weapon, ground-row or CLAUDE.md change (CLAUDE.md already has the
shared-asset form `sprites/weapons/<role>...`; I check it still names the muzzle sprites correctly).

## Test cases
- `TestMuzzleFlash` exactly as design 7.1: `SpriteIndex` (24 to 1, 33 to 0, 15 to 2, 11 to 1, 22 to 2, 51 to 1, 10 to 0, -5 to 0); `ScaleForWeapon` for every
  registered weapon (class row), pistols smaller than every other class, an override wins, unknown id, the third-person factor; one scale row per
  `WeaponClass`; sprite paths under `sprites/weapons/`; `ViewModelToWorldProjection` (equal FOVs, 70 / 90, straight ahead); the table of each
  weapon's option and sprite.
- In game (SP and a listen server with a second client): each of the 10 weapons in first person, standing and crouched, one at `cl_viewmodel_fov 70`,
  screenshots with the flash on the barrel tip; `tf_muzzle_debug 1` logs one `TFMUZZLE vm=1` line per shot (a FAMAS burst 3, an M3 pull 1, none on a
  dry fire, none while scoped); the second client's third-person flash (`vm=0`); no `m_flash1` error; no `Host_Error`. The human approves the sizes on
  the screenshots before I merge; a per-weapon override row only if one weapon looks wrong.
- All existing self-tests stay green (weapons 734, accuracy 300, scope 127, crosshair 197, minimap 48, hud 147, trigger 380, player_anim 126, occlusion 54).

## Existing tests touched
None.

## Drift against `tf-base-68`
- `HUD_MuzzleFlash` is at `entity.cpp:342` (P13q added `TF_RemoteMuzzleFlash` above it, which calls it with `mul` 2.0); both call sites move to the new
  signature. `m_flash1` is at `entity.cpp:367` and `server/weapons.cpp:403`.
- `WeaponClass` has the six values the design lists (`Pistol, Shotgun, Rifle, MarksmanRifle, SniperRifle, SubmachineGun`).
- `import-dev-assets.bat` has 153 `call :row` lines today (I read the real count when I edit it).

## Database / environment
None. One client cvar (`tf_muzzle_debug`); no `.env`, no README table entry beyond the asset list line.

## Questions
- One: the import script's destination. If `scripts\import-dev-assets.bat` can only write into `dist\x64`, I will not run it there (another session may be
  using it); I copy the three sprites into my private install by hand and test the new script rows on a throw-away destination. Say if you would rather
  I run it into `dist\x64` once at the end.


## Implementation results (2026-11-30)
Fork PR redplane/PrimeXT#70 (branch `tf/p13t-first-person-muzzle-flash`, commit `034e605`), **not merged: waiting for the human to approve the flash sizes**. Branch from `tf-base-68`; it will tag `tf-base-69`. The gitlink of this PR is on the fork branch commit.

**Human feedback during the screenshot round: "the muzzle flash does not come from the weapon tip of the barrel."** Causes checked:
1. **Attachment 0 is not on the barrel tip in several v_ models: this applied.** With `tf_muzzle_debug 2` (a marker every frame: red = attachment 0, green = the drawn tip) the red marker sat at the grip or the scope on the Colt Python, AUG, MP7 and P90 (and the Dragunov was 14 u short in the sequence-0 dump), at the tip on the USP. `tf_dev_muzzle_dump <code>` reads the attachments of each v_ model: the MP7 attachment sits at x -187 (broken), the Dragunov 14 u short of the mesh end, the M3, AUG, AR-10 and Colt 3 to 7 u off (`evidence/p13t_dump.txt`). Fix: no per-weapon rows and no model edit; the view model flash uses the farthest vertex of the skinned view model along the view forward (`CStudioModelRenderer::StudioViewModelTip`), attachment 0 is the fallback. Green markers then sit on the barrel tip of the USP, Colt, M3, FAMAS, AUG, MP7, P90 and Dragunov (`dbg_idle.jpg`).
2. The P11g mirror: **not a cause** (the tip is skinned from this frame's bones, mirror included; the markers are on the drawn side).
3. The view-model FOV: **not a cause**: the renderer already formats attachments for the world projection (`StudioFormatAttachment`, the view-model FOV factor); the tip goes through the same function. The planned `ViewModelToWorldProjection` helper was therefore not needed and is not in the code.
4. Previous-frame or pre-first-frame data: **not a cause** (the flash event runs after the bones of the same frame; the tip is skinned at the event).
5. Sprite origin: the CS sprites are centred glows; no forward offset was needed.
The AWP and AR-10 barrels end outside the first-person screen (as in Counter-Strike), so their flash is not on screen.

Differences from the plan: no `ViewModelToWorldProjection` (see 3); dev tools beyond the plan (`tf_dev_muzzle_life`, `tf_dev_muzzle_shot`, `tf_dev_muzzle_dump`, `tf_muzzle_debug 2`).

Tests: `TestMuzzleFlash` 8 checks; tf_weapons_selftest 742 passed, 0 failed; accuracy 300, scope 127, crosshair 197, minimap 48, hud 147, trigger 380, player_anim 126, occlusion 54, all 0 failed. Clean x64 dev and release builds. No `Could not load model models/m_flash1.mdl` in the log; no `Host_Error`.

Import: `scripts\import-dev-assets.bat` has 3 new rows (hashes of the human files, checked with `sha256sum`); the rows were exercised by running the script into a scratch `dist` of the worktree. The real `dist\x64` is not written until after the merge (the other session was idle, no xash process).

Screenshots for the sizes (not committed, under `.tools\p13t\`): `shots_fp_weapons.jpg`, `shots_fp_variants.jpg` (crouched pistol, pistol and rifle at `cl_viewmodel_fov 70`), `review\NN_<weapon>.jpg` (one per weapon, full size), `dbg_idle.jpg` (the markers).
