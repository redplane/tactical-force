# Evidence - 96. P15db.4 The ACOG drawn on the gun

Test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` a scratch folder, `TF_NO_MOUSE=1`, 1600x900, a private dist under `D:\big-projects\hl\.tools\p15db4` (never the human's `dist\x64`).
Screenshots and contact sheets (never committed, about 13 files) are in `D:\big-projects\hl\.tools\p15db4\evidence\`; the raw shots are in
`D:\big-projects\hl\.tools\p15db4\dist\x64\tactical-force\scrshots\`. Other-player views: a listen server (host = client 1) and a second game instance (client 2, `TF_INSTANCE`)
that stands still while the host looks at it (`tf_test_attach 1 look 2 ...`); the host's own shots show what another client receives.

## Models (AC1, AC2, AC10)

- `scripts\import-dev-assets.bat` installs `models\weapons\acog\{v,p}_acog.mdl` from the skins folder (read only) and removes `models\weapons\attachments\`.
- The human's skins folder was not written. `scripts\assets\p15db4_mount_bones.py` copies the sources it needs into the git-ignored `.tools\p15db4-models` and builds there:
  - v_ and p_ Galil: the Galil SMD sources get a `scope_mount` node (child of `Gun`) in every nodes list and skeleton frame plus one `$attachment` after the existing six (the
    compiler keeps a bone an attachment names); compiled with pxstudiomdl. The unmodified sources compile byte for byte to the skins folder's own `.mdl`, so nothing else moved.
    Muzzle, shell ejection and the P15bu.1 view block are unchanged; the hand bones of the v_ model moved one index (the bone is not last in the compiled order), which the
    name-matched animations do not notice.
  - p_ MP7 (`models\weapons\mp-7\p_mp-7.mdl`, a finished download with no source): one bone inserted into the compiled file (bone array, one empty animation per sequence
    blend, every later offset moved). `mdlcheck` against the original: all 78 animation channels, every mesh and every texture identical, one more bone, 124 bytes longer.
  The bone of the MP7 first sat on the hand bone and the ACOG hid behind the arm in third person; it now sits on the gun mesh's own bone (`Line01`) on the rail top.
- `tf_attach_selftest`: see the last section.

## First person (AC3, AC9)

- `fp-mp5-mp7-tmp-idle-draw-reload.png`, `fp-mp7-tmp-galil-m4a1-idle.png`, `fp-mp7-galil-tmp-idle-final-rows.png`: the ACOG on the rail above the iron sights of the MP5 Navy, MP7,
  TMP, Galil, M4A1 and SG 552 (idle), and moving with the gun in the reload. The M4A1 and Galil models carry the CS:S view block (fov 74): the ACOG is in the same pass and projection,
  so it keeps the gun's own view field (no drift against the gun in any shot).
- Galil: the bone I first placed was 1.5 u too high, the ACOG floated (`fp-galil-view-row-candidates.png`, six candidates: 3.2 low and 2.2 low sink it into the receiver, 0 is
  floating, 1.2 low is on the top cover). Its **view row is `[0, 0, -1.5]`**; every other gun sits on its rail with the zero row.
- `switch-acog-to-plain-secondary.png`, `switch-plain-secondary-to-acog.png` (a shot every 5 frames): M4A1 with ACOG -> HK USP: the ACOG leaves with the gun in the holster, the
  pistol is drawn with no ACOG (no flash of it on the pistol); HK USP -> M4A1: the ACOG comes up with the gun in the deploy.
- A model without the mount point draws no ACOG and logs `TFATTACH nobone model=models/weapons/knife/v_knife.mdl` once (seen in the first runs, before the view item was tied to
  the drawn view model).

## Other players, back, floor (AC4, AC5, AC9)

- `other-player-hand-six-guns-right-side.png` (a second client's view of the host's hand gun: MP5, MP7, TMP, Galil, M4A1, SG 552), `other-player-mp5-hand-and-back.png`,
  `other-player-mp7-hand-after-bone-fix.png`: the ACOG on the gun in the hand of another player and on the gun on his back (the back ACOG follows the back gun).
  The hand and the back are told apart: a player holding the knife with an ACOG M4A1 on the back shows the gun with its ACOG on the back and no ACOG in the hand
  (`TFATTACHTEST stage=back ... backId=36 back=1 hand=0 packed=4 pass=1`); own body in third person, five primaries: `back-own-body-five-primaries.png`, `back-m4a1-acog-closeup.png`.
- `floor-six-guns.png` (4x crops of the six dropped guns): every dropped ACOG gun shows its ACOG; the armoury and a map weapon send no item (`TFATTACHTEST stage=floor ... tagItem=1 armouryItem=0 pass=1`).
- The ACOG is dark on the floor as the gun is (same light origin as its parent).
- Iron sights: no sight visibly pokes through the ACOG on any of the six guns in these views (nothing to report for a separate task).

## Kill cam, spectator (AC6)

- `killcam-replay.png`: the personal kill cam of a bot with an ACOG MP5 (the gun got its ACOG 2 s before the kill): the first three replay shots show the plain MP5 (recorded
  before the mount), the fourth shows the ACOG, exactly as the live view did (a plain gun never shows one: the bot's first kill cam, before I gave it the ACOG, shows the plain MP5).
- Spectator in-eye: NOT shown. The clientdata `vuser2.z` of an in-eye spectator is set from the watched player's hand item in `tf_spectate::FillClientData` and read by
  `ViewItemFor` (observer branch); the `tf_test_attach <n> spectate` stage printed `watched=0` in classic mode (the staged spectator never got an in-eye target there), so it proves nothing
  and the in-eye view was not seen on a screenshot (the bot's own view was unusable). Left to the acceptance task (98) on a team map.

## AC7 and AC11

- The ACOG entity copies the parent's `rendermode`, `renderamt`, `renderfx`, colour and `EF_NOSHADOW` every frame (`CopyLook`), is lit at the parent's origin, and is hidden with a
  camera-only ghost; a live ghost ACOG TMP was not staged (only read from the code).
- AC11 (`tf_dev_attach_fps 600`: the average real time per frame over 600 frames; the host holds an M4A1 and ten more lie on the floor in front of him, so eleven ACOG
  attachment entities, ACOG against plain): **5.000 ms against 5.122 ms in the last pair (5.002 against 5.000 in the pair before; a first pair with ten bots, which killed each other,
  5.079 against 5.015)**. The engine holds the frame at 5 ms (200 fps), so the cost of the ACOGs is below what this measurement can resolve on this machine (the slower reading of the
  last pair was a 19 ms hitch in the plain run); the ACOG is one small single-bone studio model per gun, added once per frame, with no extra pass. No number better than
  "below 0.1 ms for eleven of them" can be claimed from these runs.

## Tests

- `tf_attach_selftest` (test build, rebased build, 2027-01-02): **89 passed, 0 failed** (with the new P15db.4 groups: codes, delta fields, installed models, mount rows, view item).
- `tf_test_attach 1 hand|back|floor`: `hand ... pass=1`, `floor ... tag=0x2064 tagItem=1 armouryItem=0 pass=1`, `back ... backId=36 back=1 hand=0 packed=4 pass=1`. Single-player (first run on `de_dust2_cz`, `+map` only) and a listen server (`+maxplayers`) both ran.
- Real build (`TF_TEST_BUILD=OFF`): built clean twice (1308 steps) and `scripts\smoke-map.bat de_dust_cz 70` on it: `logcheck: engine log OK (0 warnings)`, exit 0.
