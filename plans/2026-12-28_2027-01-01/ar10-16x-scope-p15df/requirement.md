# P15df: the 16x scope, and the AR-10 without a built-in scope

Sprint folder: `plans/2026-12-28_2027-01-01/` (2027-01-02 is a Saturday: the current week's Monday is 2026-12-28; the P15de precedent).
Tasks: `109. P15df.1 ...`, `110. P15df.2 ...` and `111. P15df.3 ...` (numbering continues after `108. P15de.2`).

No product-owner step: the human made these decisions with the coordinator on 2027-01-02. There is no `description.txt` (the product-owner writes
those); this file is the developer's source. The product-owner may add F90 / F91 rows to `features.md` and the `description.txt` files later.

## Requirement (human, 2027-01-02, verbatim)

> "The model is good to me, tell architect to bring this new model into game. Make all the scope compatible to support this 16x scope"

> "When you finish the ar-10, I need video as evidence"

## Assets (built by the designer, approved by the human; never committed)

### AR-10, replaced by a CS:S conversion

Pack "New AR10(T) animations". Built in `D:\big-projects\tactical-force\skins\build_ar-10\`, compiled with PrimeXT pxstudiomdl.

- `v_ar-10.mdl`:
  - the named 11-animation set (`draw_initial` and `reload_empty` come from the pack; the plain `reload` has no bolt release);
  - a `$keyvalues viewmodel { game cstrike_source, fov 74, znear 1 }` block;
  - attachments: 0 muzzle, 1 shell, 2 `silencer_mount`, 3 `scope_mount`, 4-6 `target_view`;
  - `scope_mount` is a child of bone `SNIPER`, local (0, 2.9235, 0.7058), rot (0, 0, -1.5708);
  - no scope, no bipod.
- `p_ar-10.mdl`:
  - `idle` and `idle_empty` (the bolt locked back in `idle_empty`);
  - attachments: 0 muzzle, 1 shell, 2 `silencer_mount`, 3 `scope_mount` (the old p_ had 0 flash, 1 `silencer_mount`, 2 `scope_mount`);
  - `scope_mount` is a child of `gun`, local (2.4215, -0.0006, 3.7977), rot 0;
  - bounds (-61.68, -6.56, 52.59) to (-19.19, 3.14, 60.45); the old p_ was (-57.60, -7.62, 52.39) to (-16.58, 3.21, 59.64), so the
    `ground` and `backWeapon` rows of `weapon_ar10.json` are re-tuned on screenshots;
  - the grip and hand frame are the same as the old p_.
- The existing `call :skin ar-10` line of `scripts\import-dev-assets.bat` installs both models.
- New sounds (staged at `skins\build_ar-10\sound\weapons\ar-10\`; source
  `C:\Users\Techbank Software\Downloads\new_ar10_t_animations\New AR10(T) animations\sound\weapons\AR10\`). They need import rows, or nothing
  is heard:

| Source file | Target game path | Conversion | Source SHA-256 | Output SHA-256 |
|---|---|---|---|---|
| `cloth.wav` | `sound\weapons\ar-10\cloth_ar-10.wav` | stereo to mono | 3797740cb7d31295e76c1a3155591528d8b533db67b2dd0912d01562d187d3d4 | feb2c0fbfaeae2d6ea2b333e58c5874c918a721f9be8267b36bb5d4e23a65246 |
| `clipout.wav` | `sound\weapons\ar-10\clipout_ar-10.wav` | copied | c2f9c421955e1687029e370852a31bc67b450e82f8f76fa14ba05699047df6ab | same |
| `cliptap.wav` | `sound\weapons\ar-10\cliptap_ar-10.wav` | stereo to mono | f393f25ea73174fbd8f468ad13f44cd20a681ad079b0dd9b1cb3819dfb7e47c7 | 1768cb8bb5842c35ea93c9e9ceb0d665ade35206c118df68532c40a9b1fc086e |
| `clipin1.wav` | `sound\weapons\ar-10\clipin_ar-10.wav` | copied | d58cd2715e42216952ea8f202ebc328112ded56e75df86d6748eba881272f5c9 | same |
| `back.wav` | `sound\weapons\ar-10\boltpull_ar-10.wav` | copied | ee2597ce3a0edf8a2a4bb3e940a24784ee82b72ba5c7f6409390d263dade3bd3 | same |
| `forward.wav` | `sound\weapons\ar-10\boltrelease_ar-10.wav` | copied | 3a9baa8893076cf9d57be95560562a65c84d0b5392fa864068de45e8d4a1d08b | same |

The main fire sound `ar-10.wav` is unchanged.

### 16x scope (a new optic, made from the old AR-10 scope)

- `skins\build_16x_scope\16x_scope.mdl` installs as `models\weapons\16x_scope\v_16x_scope.mdl`.
- `skins\build_16x_scope\p_16x_scope.mdl` installs as `models\weapons\16x_scope\p_16x_scope.mdl`.
- The same layout as the 8x and the ACOG: root bone `scope_mount` at rest Rz -1.5708, attachment 0, sequence `idle`, true scale (about 1 u per
  inch), p_ at x1.0.

## Human decisions (2027-01-02)

| # | Decision |
|---|---|
| D1 | A **16x** optic in the Scope slot, token `16x`, the next free wire code (`c`); 0 points; 0.6 kg. **Two zoom levels: the right button cycles FOV 40, then FOV 20, then off.** It uses the AR-10's old scope reticle and zoom click (`sprites\weapons\ar-10\scope_ar-10.spr`, `sound\weapons\ar-10\zoom_ar-10.wav`). |
| D2 | **Every scope-compatible gun takes the 16x:** MP5, MP7, TMP, Galil, M4A1, SG 552, AWP, AUG A3, Scout, **plus the AR-10**. Each gun gets a `mounts.scope.16x` fit row (view and player, with `scale` where the gun model's scale differs), tuned on screenshots. |
| D3 | **The AR-10 loses its built-in scope.** Like the bare AUG A3 and Scout of P15de.1: a Default AR-10 cannot zoom (the right button does nothing); it takes the **ACOG, the 8x and the 16x** through variants (`mounts.scope.acog|8x|16x` rows; the 16x starts from identity on the AR-10: `scope_mount` is at the 16x's own origin). The AR-10 is semi-automatic, not a bolt action: it keeps its firing-mode accuracy and keeps the zoom while firing. It joins the per-map bot / Gun game variant pool automatically. |
| D4 | The AR-10's v_ now carries the CS:S keyvalues block: `TestInstalledViewModelProfiles` gets `{ "ar-10", 74.0f, 1.0f }`; `TestMigratedModelsComplete` still passes; the attach tests (`TestAttachTable`, `TestAttachModelsInstalled`, `TestAttachMountRows`, `tf_attach_selftest`) cover the 16x and the AR-10. |
| D6 | (human 2027-01-02, relayed by the coordinator) **The Dragunov (SVD) becomes bare and takes optics, the same as the AR-10:** a Default SVD cannot zoom; it takes the ACOG, the 8x and the 16x through variants (11 scope guns). A separate task after the AR-10, because the designer is still building its models; the designer reports its `scope_mount` transform and its new p_ bounds. It needs the same video evidence as the AR-10. |
| D5 | **Video evidence** when the AR-10 is done: the new AR-10 in first person (`draw_initial`, shoot, `reload`, `reload_empty`, with sound); the bare AR-10 not zooming; the AR-10 with each optic, including the 16x zooming 40, 20, off; the 16x on a few other scope guns; the new p_ on the back and on the floor. Recorded by `scripts\record-clip.ps1` (or `scripts\make-clip.py`), kept in the git-ignored `.tools`. |

## Not confirmed by the human (open questions, see the task designs for the recommended defaults)

- A bare AR-10 stays a sniper rifle for every sniper rule (the Scout precedent).
- The bare AR-10's weight (the Scout precedent: 4.5 - 0.6 = 3.9 kg, so the AR-10 with the 16x weighs what it does today).
- The AR-10's accuracy tiers once the zoom comes from an optic.
- The zoomed speed rule (0.85 x) with two zoom levels.
- Old profiles with the AR-10 load bare.
- The same three questions for the Dragunov (D6): sniper / marksman rules, its weight without the scope, its accuracy tiers through an optic.

## Constraints

PrimeXT fork PR per task (`tf/<slug>` from the latest `tf-base-N`) and an hl gitlink bump; SP / MP parity; test build for evidence, a real-build
smoke per PR; evidence runs set `TF_LOADOUT_DIR` and use the agent's own dist, never the human's `dist\x64`; fits judged on screenshots; short
evidence runs; `CLAUDE.md` (and the agent wiring blocks) and `game/primext/TACTICAL_FORCE.md` record the AR-10's lost scope and the 16x.

## Human answers (2027-01-02, relayed by the coordinator)

The human: "So bring ar-10 and svd-10 and x16 scope into the game for me. Once done, send me video. I care about the final result."
Read as: **every recommended default of tasks 109-111 is approved** (open questions 1-10 of the architect's report, and the self-test
changes each design lists); run the three tasks to the end (plan -> implement -> evidence -> PR -> merge) without stopping at the gates.

SVD model answers:
1. Hold-open: **same as the AR-10** (the `_empty` sequences show the bolt carrier locked back).
2. The rail adapter stays (the optics seat on it).
3. The p_ keeps scale 1.0.
4. **SVD sounds: the pack's own**, from `C:\Users\Techbank Software\Downloads\svd_40923 (1)\SVD` (sound folder); the designer maps them
   and reports the source -> target table with hashes, as for the AR-10.

## SVD final assets (designer, 2027-01-02, after the hold-open and sound change)

Models: `skins\build_dragunov\v_dragunov.mdl` (11 sequences; `_empty` = carrier locked back, `reload_empty` releases it at ~98; keyvalues cstrike_source/74/1; attachments 0 muzzle, 1 shell, 2 silencer_mount, 3 scope_mount, 4-6 target_view; scope_mount unchanged) and `skins\build_dragunov\p_dragunov.mdl` (idle / idle_empty with a `bolt` bone locked back; attachments 0-3 as the v_; scale 1.0). The download's `p_g3sg1.mdl` row must no longer overwrite the p_.
New p_ gun bounds (compiled model space): (-2.64, -64.39, 52.32) to (4.82, -22.73, 60.53); old (-3.49, -67.52, 52.40) to (7.53, -22.55, 61.25) -> re-tune ground / backWeapon rows.

Sounds (source `C:\Users\Techbank Software\Downloads\svd_40923 (1)\SVD\sound\weapons\svd\`; converted copies staged in `skins\build_dragunov\sound\weapons\dragunov\`; all rewritten as plain PCM 16-bit mono 44100):

| Source | Target | Source SHA-256 | Output SHA-256 |
|---|---|---|---|
| cloth.wav | sound\weapons\dragunov\cloth_dragunov.wav | 04c1ab3b10baafdaabf7d79f4053494d041f9e6297c3d3e9d39e6191fc95c76c | 4848b9cedcfc46a07397dd7130ea0e6bf336b9c6d98187c63c465196d4d14a77 |
| clipout.wav | sound\weapons\dragunov\clipout_dragunov.wav | a42015d0735c3f667bcd672b612ea00d152d8abdeb2515109c504f1e6bb88da3 | 261760df43feeeac2b216448d8f4ec883d10d52692964c10bd9192678ff6e1df |
| cliptap.wav | sound\weapons\dragunov\cliptap_dragunov.wav | 21f6c3763bd43ed389e3b119319119326e8dfda9fd93fa3d87ad277d4a23d8b0 | 21caaa02d65dd4c9b63f7e483dbb609a44ccd32ef79078a88eb53e7fe0f6cb8c |
| clipin1.wav | sound\weapons\dragunov\clipin_dragunov.wav | d67d46c3db2b02619984408204bcee1199f45ce33054d427992d37b1d6c4e0c0 | 33769587cf7f2e476563075c8a27a38d93c071da4e872a9ca83dd6b56a237b33 |
| back.wav | sound\weapons\dragunov\boltpull_dragunov.wav | 9596b901bb43240c5b4eac5ff3e322b48b3f8344fb9b4fb4a8b267da2dab2a10 | 3846bf8bd6aed67ed246d04675a5730c1853cb818790f4fc13c4e68f9bc90486 |
| forward.wav | sound\weapons\dragunov\boltrelease_dragunov.wav | 77834e6637c15006ecfa9c69ba218501665e9470d46031486a1ed979a4dd0cdd | same |

QC events: draw/draw_empty cloth 1; draw_initial cloth 1, boltpull 44, boltrelease 51; reload clipout 29, clipin 63, cliptap 73; reload_empty + boltpull 88, boltrelease 95. The fire sound `dragunov.wav` is unchanged. The old `weapons\g3sg1_clipout/clipin/boltpull.wav` are no longer played by the v_.
