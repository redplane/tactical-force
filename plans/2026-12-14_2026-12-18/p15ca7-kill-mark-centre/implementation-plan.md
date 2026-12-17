# P15ca.7: kill mark centred: implementation plan

Branches: fork `tf/p15ca7-kill-mark-centre` from `tf-base-276`, hl `features/p15ca7-kill-mark-centre` (gitlink bump, base `main`).

## Changes (fork)
- `game_shared/tf_kill_mark.{h,cpp}`: drop `kAnchorX`; add `kOpaqueAlpha` (16), `Extent { minCol, maxCol }`, `kWholeCanvas`, `MeasureTga( data, len, Extent& )` (512 x 256, 32-bit, uncompressed, honours the id field and the right-origin bit; false and `out` untouched when unusable or fully transparent) and `Place( screenW, screenH, Extent )`: x puts the middle of the visible columns, `( min + max + 1 ) / 2` canvas pixels times the scale, on `screenW / 2`; an invalid extent uses the whole canvas (the canvas centre); y, scale and size unchanged.
- `client/hud_kill_mark.cpp`, `client/hud.h`: `VidInit` reads each TGA (`COM_LoadFile`), measures it, keeps `m_minCol` / `m_maxCol` per mark (-1 = unmeasured; logs `TFKILLMARK unmeasurable` at developer 1); `Draw` passes the extent to `Place`.
- `client/tf_kill_mark_selftest.cpp`: `TestMeasureTga` (columns, full width, one column, alpha threshold both sides, mirrored, id field, transparent, short / truncated / null, compressed, colour-mapped, 24-bit, wrong width, wrong height), `TestPlacement` (whole canvas, art middle on the centre at 6 sizes and 4 extents within 1 px, unchanged height, invalid extents fall back, zero screen), installed-image check prints each image's visible columns and requires all 16 to measure.
- `TACTICAL_FORCE.md` section updated.

## Tests / evidence
`tf_killmark_selftest`; test-build screenshots 1600x900 and 1280x1024 checked by measuring the art's middle against the crosshair column; real-build smoke after the final rebase. No database, no env var, no existing test touched (the P15ca.6 placement checks are replaced by the new ones in the same file; the old anchor check is obsolete by this task).
