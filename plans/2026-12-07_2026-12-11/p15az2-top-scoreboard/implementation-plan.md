# P15az.2: top-centre score display: implementation plan

Developer, 2026-12-12. Design: `architecture-design.md` (this folder).

## Amendment of 2026-12-12 (the human, via the coordinator): team rounds, not deathmatch

The human decided that the default game play on fy_, aim_, cs_ and de_ maps is **team rounds** (Counter-Strike style); a separate task will turn fy_/aim_/cs_
into team rounds. This supersedes design D1 and acceptance criterion 2 of `description.txt` (the product-owner owns that file and makes the edit; this plan
records the change so the implementation is not blocked):

- The display is keyed on the **game mode**, not on `de_`: every team-round mode shows the team frames (SF round wins | best-of target | REB round wins).
  Today the only team-round mode is bomb defuse (`de_`); when the fy_/aim_/cs_ task adds its mode, it adds one wire value to `tf_score_panel::PanelFor`
  (one `case`) and gets the display, with no HUD change.
- The YOU / TOP "Default deathmatch" form is **not built** (`Panel::Deathmatch`, `TopFrags`, `LocalLeads` of the design are dropped). A plain classic
  deathmatch server shows no top-centre display (the Tab scoreboard is its score). Open: if a plain deathmatch server is kept after the team-round task,
  a YOU / TOP form can be added later (the free-for-all frames and `PanelFor` already exist).
- Team deathmatch and free-for-all are unchanged. Single-player: no display.

## Changes (fork `redplane/PrimeXT`, branch `tf/p15az2-top-score` from `tf-base-199`)

| File | Change |
|---|---|
| `game_shared/tf_score_panel.h`, `.cpp` | new, pure: `PanelFor( mode, phase, multiplayer, intermission )`, `MiddleNumber( mode, limitByte )` |
| `client/CMakeLists.txt` | add the new `.cpp` |
| `client/hud_round_clock.cpp` | `DrawScorePanel` and the one `PanelFor` choice; the team deathmatch / free-for-all clock stays bottom centre; bomb defuse keeps its clock and "BEST OF N" |
| `client/hud_panels_draw.cpp` | `HUD_ScoreboardTop` and `HUD_DeathNoticeTop` use `PanelFor` (no mode 2 / 3 literals) |
| `client/hud_panels_selftest.cpp` | `TestScorePanel` (test build) |
| `TACTICAL_FORCE.md` | section "Score display on the default maps (P15az.2)" |

hl repo (`features/p15az2-top-score`): gitlink bump, this plan, evidence screenshots listed in the plan (screenshots are not committed if large).

No FGD change (no weapon), no new weapon rules, no network message, no cvar, no environment variable, no database.

## Test cases (`TestScorePanel`, every branch of both functions)

- `PanelFor`: classic MP / SP / idle -> None; bomb defuse Idle -> None, Freeze / Live / Ended -> Teams (also in the intermission); bomb defuse SP -> None;
  team deathmatch Live / Ended -> Teams, Freeze / Idle -> None; free-for-all Live / Ended -> FreeForAll, Idle -> None; SP in modes 2 / 3 -> None; mode 99 -> None.
- `MiddleNumber`: 1 / 9 -> 9, 2 / 50 -> 50, classic -> 0, zero byte -> 0.

Existing tests touched: none (the TDM / FFA answers are pinned by the new test).

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, 1600x900, `TF_NO_MOUSE=1`)

de_dust2_cz MP round 1 and after a round end; team deathmatch regression; classic MP (fy_dust_c11) no display; SP fy_dust_c11 no display; Tab scoreboard under
the display; real-build smoke SP + MP.

## Result

Fork PR redplane/PrimeXT#202 merged, tag `tf-base-201` (tf-base-200 was taken by P15az.3). Evidence: `evidence/README.md`.
