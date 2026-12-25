# P15ci.8 follow-up: a lighter, more see-through blink (human 2026-12-25)

Human request, verbatim: "I want the color to be a bit lighter (more transparency)".

Small tweak, no separate plan-approval stop (the human already asked for it).

## Change

Only the tint constants of `tf_zombie_rules::LowHealthTint()` (`game_shared/tf_zombie_rules.cpp`); the shader
(`scene_studio_fp.glsl`) and the renderer take them from the uniform, so no shader edit.

| constant | before | after |
|---|---|---|
| red (r, g, b) | 1.0, 0.04, 0.02 | 1.0, 0.12, 0.08 (lighter) |
| floor | 0.30 | 0.36 |
| gain | 1.2 | 1.2 |
| maxMix | 0.90 | 0.58 (the zombie's texture shows through) |

The pixel becomes `mix( pixel, red * ( 0.36 + luma * 1.2 ), 0.58 * strength )`.
Unchanged: blink rate and shape (`BlinkStrength`), the 20 % threshold, who sees it, the dynamic-light handling.

## Tests

`TestLowHealthTintNight` (dark pixel at night stays clearly red) and `TestBlinkStrength` need no edit: they
pin ratios and the strength curve, not the constants. They are re-run in the test build.
`game/primext/TACTICAL_FORCE.md` (P15ci.8 Blink bullet) quotes the new numbers.

## Evidence

`evidence/shots-lighter/`: red and normal phase at Original clear, Night clear, Night + dense fog, Dusk rain
(de_dust2_cz, 130 u from a 19 % zombie) and `compare-*.jpg` old vs new side-by-sides (old = `evidence/shots/`).
