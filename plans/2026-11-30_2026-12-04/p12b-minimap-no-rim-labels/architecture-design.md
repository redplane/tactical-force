# P12b — Remove the N/E/S/W labels from the minimap rim: architecture design

- **Task:** P12b (`plans/2026-11-30_2026-12-04/p12b-minimap-no-rim-labels/`). `description.txt` is the product-owner's and
  is not edited here.
- **Feature ID:** F12.2 (OQ-C1 in `../goal.md`). Supersedes P9's "N/E/S/W on the rim" (`../p9-minimap/description.txt`
  already carries the product-owner's change note).
- **Depends on:** none (P9 minimap as delivered, fork at `tf-base-23`). Runs in parallel with P12a; no shared behaviour.
- **Blocks:** nothing functionally; P12c branches from the tag that contains both P12a and P12b (§7).
- **Design approval:** approved in advance by the human on 2026-11-29 ("just do, I only care about the final result"),
  relayed by the main session.
- **Status:** **ready**. No existing test changes.
- **Author:** architect agent, 2026-11-29. No production code written. Source read: `game/primext/client/hud_minimap.cpp`
  at `tf-base-23` (`Minimap_DrawImpl`, lines about 398-530), `client/minimap_selftest.cpp`, `TACTICAL_FORCE.md:32-57`.

## 1. Goal

Stop drawing the four compass letters and their dark backing discs on the minimap rim, in both the rotating and the
north-up modes, and change nothing else on the minimap.

## 2. Findings

`Minimap_DrawImpl` draws the labels in exactly two places, both self-contained loops over the four directions:

1. **Backing discs** — the block commented `// N/E/S/W backing quads`: for `i` in 0..3, the position
   `( R - 14 )` from the centre at `i * 90° − ( rotate ? viewBearing : 0 )` and `Tri_FillCircle( lx, ly, 8.0f, 16, 0.03f,
   0.04f, 0.06f, 0.75f )`. It sits between the marker loop and the player arrow.
2. **Letters** — the block commented `// --- text: N/E/S/W on the rim and the objective letters`: the
   `static const char *letters[4]` array and its loop of `DrawCenteredString( ... letters[i], ... )`, after the TriAPI state
   reset and before the objective badge letters.

Nothing else reads `letters`, the label radius `R - 14`, or the label positions: the rim rings, the 24 ticks (the four
major ticks at 0/90/180/270 stay), markers, `PinToRim`, height chevrons, the arrow, the cone and the badge letters are
independent. The heading/zone label under the minimap was already removed in P9 on 2026-11-28; nothing draws there today
and nothing is brought back (C1, product-owner reading). No self-test covers the labels (`minimap_selftest.cpp` tests
`MinimapMath`, markers and the radar message only).

## 3. Database / API / environment

- **Database changes:** none.
- **API changes:** none (no message, cvar or network change).
- **Environment variables:** none. The existing `tf_minimap_*` cvars are unchanged.

## 4. Design

- Delete block 1 (the backing-disc loop) and block 2 (the `letters` array and its loop) from `Minimap_DrawImpl`.
- Keep, in place and unchanged: the `gEngfuncs.pTriAPI->Color4f( 1, 1, 1, 1 ); CullFace( TRI_FRONT ); RenderMode(
  kRenderNormal )` reset that precedes the text (the badge letters still need it), the badge-letter loop, and every other
  draw call.
- Change the comment above the remaining text loop to `// --- text: the objective badge letters` and add one line at the
  former label place: `// P12b (human, 2026-11-29): no N/E/S/W letters or backing discs on the rim, in either mode`.
- No new code, no new constant, no cvar. Draw order of everything that remains is unchanged, so badges and rim-pinned
  teammates that used to be partly covered by a letter disc are now fully visible (edge case).

## 5. Contract

No interface changes. Invariant: `Minimap_DrawImpl` issues no draw for compass letters or their discs, whatever
`tf_minimap_rotate` is.

## 6. Files to create / change

Fork (`tf/p12b-minimap-no-rim-labels`, base tag in §7):

| Path | Change |
|---|---|
| `client/hud_minimap.cpp` | the two deletions and the comments of §4 |
| `TACTICAL_FORCE.md` | line 43, "N/E/S/W, player arrow, ..." → "player arrow, ..."; add "(P12b, 2026-11-29: no compass letters on the rim)" |

`hl` (`features/p12b-minimap-no-rim-labels`): the gitlink bump, this folder's `implementation-plan.md` and `evidence/`.
No script, content or README change (`README.md` does not mention the letters; checked).

## 7. Fork tag order

Both P12a and P12b branch from **`tf-base-23`**. Tags follow merge order: the first fork PR merged into `master` is
**`tf-base-24`**, the second merges `master` into its branch (only conflict: one line of `TACTICAL_FORCE.md`), rebuilds,
re-runs E1 and becomes **`tf-base-25`**. Recommended order: **P12b first** (this task, deletion only) → `tf-base-24`;
P12a → `tf-base-25`. The `hl` PRs bump the gitlink in the same order. P12c then starts from `tf-base-25`.

## 8. Tests to define

### 8.1 Existing tests that must change

None. If one turns out to need a change, the work stops and goes back to the human through the product-owner.

### 8.2 New self-test cases

None: the change only deletes draw calls; there is no pure logic left to test, and adding a function only to assert it
would test nothing real. Coverage is the unchanged `tf_minimap_selftest` plus the screenshot evidence below.

### 8.3 Smoke runs and evidence (`evidence/` logs and small crops of the minimap, under 100 KB each; full screenshots in
`.tools\p12b\`, git-ignored)

| ID | Run | Pass condition |
|---|---|---|
| E1 | clean x64 build, `TF_DEV_TESTS` build; `tf_minimap_selftest`, `tf_weapons_selftest` | clean build; all PASS |
| E2 | **before** (build of `tf-base-23`, kept from the current dist or rebuilt): SP `scripts\run.bat x64 +map de_crossfire`, `tf_minimap_rotate 1` then `0`, screenshots | letters and discs visible in both modes (reference) |
| E3 | **after**, same places and view directions, both modes | no N/E/S/W letter and no dark disc on the rim; rim rings, ticks, arrow, view cone, frame, size and position identical to E2 |
| E4 | after, de_crossfire: stand so that objective A/B badges and a teammate (E5) are pinned to the rim at the former letter positions (turn until a badge sits at the top of the rim in north-up mode) | badges and pinned markers fully visible and readable |
| E5 | listen server `scripts\run.bat x64 +maxplayers 4 +map de_crossfire`, second client B joins; both modes on the host and on B; B walks out of range | teammate dot and pinned dot drawn; no letters on either client; no `Host_Error` on host or B |
| E6 | after: look under the minimap | no heading or zone label (unchanged since 2026-11-28) |

## 9. Done when

Clean x64 build; existing self-tests pass unchanged; E2-E6 recorded; no `Host_Error`; `TACTICAL_FORCE.md` updated; fork
PR merged and tagged per §7; `hl` gitlink bumped.

## 10. Risks and remaining ambiguity

- **R1 — Heading label.** The human's C1 said "the heading read-out stays"; it was already removed in P9, so nothing is
  restored (product-owner reading, flagged to the human). If the human meant to bring it back, that is a new task.
- **R2 — Merge overlap with P12a:** one line of `TACTICAL_FORCE.md` only; resolved by the second PR (§7).
