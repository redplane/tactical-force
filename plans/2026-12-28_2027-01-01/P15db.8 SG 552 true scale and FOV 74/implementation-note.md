# P15db.8 SG 552 true scale and FOV 74 (follow-up, human 2027-01-02)

Approved by the human in chat: the designer rescaled the SG 552 models to true scale 0.77 (`scope_mount` centred on the rail, viewmodel block fov 74 znear 1 so the ACOG looks as large as on the M4A1 and Galil). Models: `D:\big-projects\tactical-force\skins\build_sg552\`, installed by `call :skin sg-552 sg552` (no bat change).

- PrimeXT PR #515 (tag tf-base-514): `{ "sg-552", 74, 1 }` in `TestInstalledViewModelProfiles`; TACTICAL_FORCE.md P15bu.1 list; first-person muzzle flash factor `tf_muzzle_flash::kViewModelFactors` `{ WEAPON_SG552, 0.72 }` (first person only) pinned in `TestMuzzleFlash`.
- hl: gitlink bump, `weapon_sg552.json` back row `[-7.7, -49.8, -34.6] / [5.1, 0.1, -81.3]`, ground row `[9.2, 42.5, 50.3] / [-0.4, 173.9, -171.5]`, CLAUDE.md and agent wiring P15bu.1 bullet names the SG 552.
- Evidence (not committed): designer renders `skins\build_sg552\renders\acog_fix_20270102\`; flash before / after (row 1 before rescale, row 2 after at factor 1.0, row 3 factor 0.72) `.tools\flash_before_after.png` in the worktree `D:\big-projects\hl-sg552fov`.
- Mean bright flash area (px, 1600x900, cs_747, 5-8 shots): before rescale 90.8k, after 171k, M4A1 125k, Galil 107k, final 81k.
