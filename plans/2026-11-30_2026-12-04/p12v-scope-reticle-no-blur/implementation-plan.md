# P12v - do not blur the scope reticle sprite

## Human request (verbatim)

"I don't want to blur sniper scope sprite (only sprite), the rest of scope will stay as it is"

No product-owner description or architect design exists for this task (the human: "I only care about the final result, so keep working"; the launcher authorised skipping both stages and the approval stop). Separate fork PR + tag + hl PR (P12t and P12u are separate PRs).

## Root cause / how the blur worked

`client/hud_sniper_scope.cpp` (P11o, P12q): the movement blur is done on the overlay pictures, not on the 3D view: `kBlurLevels` (6) pre-blurred copies of the circle mask AND of the reticle sprite (`scope->reticleSprite` of the `tf_scope` row) were baked, and `DrawOverlay` drew mask level `BlurLevel( blurAmount )` and reticle level `BlurLevel( blurAmount )`. The reticle is drawn after the mask, so it was already a separate draw; the change is which copy it uses. There is one draw path for every scoped weapon (AWP, AUG A2, AR-10), so one change covers all.

## Changes

Fork `redplane/PrimeXT`, branch `tf/p12v-scope-reticle-no-blur` from `tf-base-45`, tag `tf-base-46`:

| Path | Change |
|---|---|
| `client/scope_math.h` | `constexpr int ReticleLevel( int maskLevel )` = 0: the reticle is always drawn from the sharp copy |
| `client/hud_sniper_scope.cpp` | the reticle bake makes only the sharp copy (no gaussian pass, one texture instead of six); `DrawOverlay` binds `reticle.h[ReticleLevel( level )]`. The mask, the black bars, the blur amount, the fade time and the tap table are untouched. |
| `client/scope_selftest.cpp` | new checks (below) |
| `TACTICAL_FORCE.md` | one sentence in the movement-blur paragraph |

`hl`, branch `features/p12v-scope-reticle-no-blur`: gitlink -> `tf-base-46`; this folder (with four small crops in `evidence/`, 22 to 26 KB each).

No FGD change (no new weapon). No database. No new environment variables.

## Test cases

`tf_scope_selftest` (117 = 114 + 3): `ReticleLevel` is 0 for every level and for `BlurLevel( 1.0 )` and `BlurLevel( 0.5 )` (so the reticle is never taken from a blurred copy); the mask keeps its blur levels (`BlurLevel( 1.0 ) == kBlurLevels - 1`, `BlurLevel( 0.5 ) == 3`); the sharp copy of a reticle texel is its sprite alpha bit for bit for every alpha 0 to 255 (`BlendBlurredAlpha` at t = 0).
The draw itself cannot be unit tested (GL); it is checked by screenshots (`evidence/`): AWP before and after in the same moving state (overlay level 4 to 5): before, the reticle arm is a faded grey smear; after, it is crisp black while the mask level is unchanged. The AUG A2 and AR-10 crops (after) show the crisp reticle at overlay level 5.

## Existing tests touched

None.
