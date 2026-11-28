# P8 plan: flashlight texture

Problem: `R_SetupPlayerFlashlight` uses `gfx/flashlight` (gl_export.cpp:993, `TF_SPOTLIGHT` = NOMIPMAP|BORDER,
the same flags and extension-less lookup as `gfx/spotlightN`, so a `.dds` is found by the engine loader).
The file is not in `game_dir` (content pack), so the fallback `tr.defaultProjTexture` is used.

Change (hl repo only): `content/tactical-force/gfx/flashlight.dds` = copy of PrimeXT `spotlight4.dds`
(512x512 DXT1). Choice: all six spotlight textures are soft round discs that differ by tint. 1 is blue-grey and
dim, 2 orange, 3 green-yellow, 6 is a tiny 128 px cyan star. 5 is pure white, 4 is a pale warm white
(230,227,160 at the centre), closest to an incandescent torch beam. `build-game.bat` already copies
`content\tactical-force\*` (gfx included) into `dist`. NOTICE.txt records the provenance.

Tests: file present in the dist copy; `engine.log` no longer has `couldn't load "gfx/flashlight"`;
screenshots on de_crossfire with `sv_cheats 1; give item_suit; impulse 100`, flashlight off vs on, with and
without the file; difference images show the beam shape. Screenshots stay out of git (`.tools\p8`).
