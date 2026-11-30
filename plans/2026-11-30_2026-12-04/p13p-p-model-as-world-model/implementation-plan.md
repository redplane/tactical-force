# P13p implementation plan: the p_ model is the world model

Status: PLAN ONLY, waiting for the human's approval. Design: `architecture-design.md` (approved with Q1 to Q10 at their defaults, including
Q6 the eight changed self-test checks and Q7 the convention text in `CLAUDE.md` and the agent wiring blocks).

## Branch / PR plan
- Fork `redplane/PrimeXT`: branch `tf/p13p-p-model-as-world-model` from `tf-base-65` (P13o, merged: `280c554`), built in a separate worktree
  (`.tools\p13p\fork`), PR into `master`, merge, tag `tf-base-66`.
- `hl`: branch `features/p13p-p-model-as-world-model` from `main`: gitlink bump to `tf-base-66` (set with `git update-index --cacheinfo`, so the
  shared `game/primext` checkout is not switched), the data files, `CLAUDE.md` and the three agent wiring blocks (Q7), this folder, `evidence/`.
  Not stacked. Runs use a private install under `.tools\p13p` (copied from `dist\x64`), never `dist\x64` itself.
- P13q (anti-wallhack) starts from the tag P13p leaves.

## Changes (fork `game/primext`)
As design section 6, in this order:
1. NEW `game_shared/weapons/tf_ground_weapon.{h,cpp}` (tag in `iuser2`, rows table, `Decide`, `SourceName`).
2. `game_shared/weapons/tf_armoury.{h,cpp}`: `ItemMap::worldModel` removed, `ModelFor( map )` returns the registry row's `playerModel`;
   `server/entities/armoury_entity.cpp`: `Precache`/`Spawn` use `ModelFor`, `Spawn` tags `iuser2`, `TFGROUND armoury` log.
3. `server/weapons.h/.cpp`: `GetWorldModel()` returns `PlayerWeaponModel()` when set; `TF_SetGroundTag`; tag in `FallInit`, cleared in
   `AttachToPlayer` and `PackWeapon`; `CWeaponBox::SetModelOfContents` sets the tag, `TFGROUND box` log. (P13o's `TF_ShotPushState` members of
   `CWeaponBox` / `CArmoury` are separate lines; no conflict.)
4. `server/weapons/weapon_{hkusp,coltpython,awp,m3,famasg2,auga2,ar10,mp7,p90,dragunov,tf_devprimary}.cpp`: `Spawn` uses `<W>_P_MODEL`,
   the `w_` `PRECACHE_MODEL` line removed.
5. NEW `client/tf_ground_fit.{h,cpp}` (pure `RowFromAxes`, `PlacedBounds`), NEW `client/tf_ground_weapon_draw.{h,cpp}` (placement, automatic row
   cache, cvar `tf_groundweapon_debug`, `TF_DEV_TESTS` commands `tf_dev_groundweapon_id/_ofs/_ang/_start/_print`); both `.cpp` added to
   `client/CMakeLists.txt` beside `tf_back_weapon_draw.cpp`.
6. `client/render/gl_studio_draw.cpp`: hook 1 in `StudioSetUpTransform` (line 368), hook 2 in `StudioComputeBBox` (line 214);
   `client/entity.cpp` (`TF_GroundWeapon_Prepare` in `HUD_AddEntity`); `client/cdll_int.cpp` (`_VidInit` beside line 178, `_Init` beside 196).
7. `client/tf_weapon_data.{h,cpp}`: `ParseGround`, `LoadAllGround`, `SaveGroundRow`; `Init` and `tf_weapondata_reload` call `LoadAllGround`.
   Existing `Parse`, `LoadOne`, `LoadAll`, `SaveBackRow` unchanged.
8. `client/tf_weapons_selftest.cpp`: new tests (below) after `TestItemPush`, and the eight changed checks (below).
9. `TACTICAL_FORCE.md`: a "p_ model on the ground (P13p)" section and the four sentences that mention the `w_` model updated.

## Changes (hl)
- NEW `content/tactical-force/data/weapons/weapon_hkusp.json`, `weapon_coltpython.json` (ground row only); `ground` row added to the 9 existing
  files (`backWeapon` rows byte-identical). Each row is hand-tuned in game on screenshots (standing and close side view, per weapon), started
  from `tf_dev_groundweapon_start <code> save`.
- `CLAUDE.md` and the three `.claude/agents/*.md` wiring blocks: the Q7 text (asset line without `w_`, new "no w_ model, add a ground row" bullet).
  The three agent files are edited together, and the P11d/P12 weapon-asset lines are kept in sync.
- Not changed: `scripts\import-dev-assets.bat` (Q4), the FGD (no new weapon), `delta.lst`, any engine file. No `w_` file is deleted or committed.

## Test cases
New self-tests exactly as design 7.1: `TestGroundTag`, `TestGroundDecide`, `TestGroundRows`, `TestGroundParse`, `TestGroundFit`,
`TestGroundModelSingleSource`, `TestGroundDataFiles`, `TestGroundPrecache` (in a map), `TestGroundPlacedMeshes` (in a map), every branch of
`Decide` and every error of `ParseGround`. In-game checks as 7.2 (SP all 10 weapons on the floor, drops and swaps, a P13o shot at a p_ weapon
with `tf_dev_itemaim`, listen server with a second client, a client missing one row, `gl_renderer 0` noted, no `Host_Error`).

## Existing tests touched (needs your confirmation; Q6 says yes)
The eight checks of design 7.3 in `client/tf_weapons_selftest.cpp` (`TestBoxFate`, `TestFamasG2`, `TestAugA2`, `TestAR10`, `TestMP7`, `TestP90`,
`TestDragunov`, `TestArmoury`): from the `w_` path to the p_ model (`ModelFor` / `playerModel`), nothing else. All other tests untouched.

## Drift found against `tf-base-65`
- Line references moved by 1 to 12 lines only: `GetWorldModel` `weapons.h:114` (design 113), `FallInit` model line `weapons.cpp:479` (476),
  `SetModelOfContents` `weapons.cpp:1274` (1277), `armoury_entity.cpp:46/68` use `worldModel`. `StudioComputeBBox` 214, `StudioSetUpTransform` 368,
  `cdll_int.cpp` 178 and 196, `client/CMakeLists.txt` 37, `AddToFullPack` `iuser2` `client.cpp:1354` (design 1330) and baseline 1510 (1486) all hold.
- P13o (now merged) added `TF_ShotPushState` and `m_tfSlide` to `CWeaponBox` and `CArmoury` and the selftest `TestItemPush`; P13p rebases on them as
  designed. P13o also gave a dev aid, `tf_dev_itemaim` / `tf_dev_itempush`, that I will use for check 3.
- No `data/weapons/weapon_hkusp.json` or `weapon_coltpython.json` exists yet (as the design says); 9 files exist.

## Anti-wallhack constraint (P13q)
P13p adds no network data about anything the client cannot see: the only new networked value is the `iuser2` ground tag, which rides on the item
entity that is already sent (it is 0 and unsent for an item the server does not send). P13p adds no message and no new entity. Items stay in the
normal `AddToFullPack` path that P13q will gate.

## Database / environment
None. New client cvar `tf_groundweapon_debug` (not archived) and dev-only commands; no `.env` or README table entry.

## Questions
- None blocking. The row tuning (10 weapons, by eye on screenshots) is the long part; I will show the screenshots in the PR for your judgement
  before merging, since the visual result is yours to approve.


## Implementation results (2026-11-30)
Fork PR redplane/PrimeXT#67 (branch `tf/p13p-p-model-as-world-model`, commit `a855351`), **not merged: waiting for the human to judge the ground screenshots**. hl PR: this one (the gitlink is on the fork commit; it is bumped to `tf-base-66` after the fork merge).

Differences from the plan (all small):
- Ground rows: the shipped rows are the automatic rows (`tf_dev_groundweapon_start <code> save`) of the 10 weapons, written into the 9 existing files and the 2 new pistol files; the dev primary copies the USP row. They are not hand-adjusted: the automatic row already lays every gun on its side, centred, on the floor, muzzle at +Y; the human may ask for a tweak per weapon (`tf_dev_groundweapon_ofs` / `_ang`, then `tf_dev_groundweapon_print save`).
- `RowFromAxes( weaponId, axes, gap )` has no `muzzle` argument: `ComputeWeaponAxes` already points the long axis to the muzzle. The 'muzzle at either end' and 'hasMuzzle' cases of the planned fit test became 'a gun along y' and 'a gun along x'.
- New dev aids beyond the plan: `tf_dev_itemview` (noclip, looks at a weapon lying in the world), `tf_dev_armoury` 4th argument `[right]` and level placement (yaw only), and dev armouries get the targetname `tf_dev_armoury`. P13o's `tf_dev_itemaim` was used for the shot check.
- `CLAUDE.md` and the `architect` and `developer` wiring blocks get the new bullet and the asset line without `w_`; the `product-owner` block has no weapon conventions and is unchanged.

Tests: tf_weapons_selftest 734 passed, 0 failed (671 before: +63); accuracy 300, scope 127, crosshair 197, minimap 48, hud 147, trigger 380, player_anim 126, all 0 failed, 0 skipped. In a map `TestGroundPrecache` (no `w_` precached, every p_ model present) and `TestGroundPlacedMeshes` (every gun placed within 0.1 u of the origin in x and y, lowest point within 0.1 u of the floor, at most 3.4 u high) ran. Clean x64 dev and release builds; the release build boots with 10 rows and no error.

Checks (logs in `evidence/`; builds and runs in a private install `.tools\p13p`, `dist\x64` untouched):
- 7.2 item 1: all 10 weapons as armouries on the floor, from the side (el 20 deg, 70 u) and from above, standing and close views; screenshot montages: `.tools\p13p\shots_side.jpg`, `.tools\p13p\shots_top.jpg` (not committed).
- Item 2: drop and give swap: the weaponbox takes the p_ model and the tag of the first packed weapon (`TFGROUND box`, mp7, awp, hk-usp, colt-python); a shot at a dropped p_ weapon and at an armoury pushed it (`TFPUSH hit`, `slid 9.2`): `.tools\p13p\shots_drop.jpg`.
- Item 4: listen server with a second client: it saw the same guns on the floor and the first player: `.tools\p13p\shots_mp_client2.jpg`; a dropped box still expired (`tf_weapon_staytime 20`).
- Item 5: with no ground rows installed the first run printed one warning per weapon and drew each gun with the automatic row (`evidence/p13p_rows.txt` first lines in the log); a missing file and a bad reload are self-tested.
- Item 6 (`gl_renderer 0`): not run (accepted limit, Q9). Item 7: no `Host_Error` in any log.
- Not done: the hand tuning by eye per weapon beyond the automatic row (the human judges the screenshots first); P11c/P11d/P12e sentences about `w_` in `TACTICAL_FORCE.md` were updated.

## Re-shoot after the human's review (2026-11-30)
- **Black guns:** not a lighting-origin problem. Lifting the studio light lookup 0, 12, 40, 100 and 400 u above the floor changed nothing (screenshots compared), and the guns in a player's hand (third person) are as dark. The p_ textures themselves are almost black: mean brightness (0 to 255) of the textures of each p_ model: hk-usp 12 to 35, famas-g2 17 to 31, awp 40, aug-a2 24 to 66, ar-10 8 to 27, m3 25 to 74, mp7 22 to 35, p90 19 to 36, dragunov 12 to 72, colt-python 27. The AWP and the M3 body are the lightest, so they show a hint of shading. The lift was reverted (no change in the studio renderer beyond the two P13p hooks).
- **Missing MP7 in the top view:** a screenshot-run artefact, not a culling bug: the camera (a player standing next to the armoury) picked the MP7 up (`TFARMOURY take`). A noclipping player now does not pick up an armoury, and `tf_dev_setpos` starts each run from the same spot; the MP7 shows in the new top view (its cull box is moved with the row, hook 2).

## Approval and merge (2026-11-30)
The human approved the look: the dark guns are their near-black p_ textures and are accepted. Fork PR #67 merged, tag `tf-base-66` (`8a7dec5`); the gitlink of this PR is bumped to it.
