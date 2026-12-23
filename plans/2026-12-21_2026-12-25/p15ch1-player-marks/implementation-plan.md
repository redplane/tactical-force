# P15ch.1: Player marks under the top-centre score display, and a DEAD tag in the Tab scoreboard: implementation plan

Status: IMPLEMENTED (plan approved by the human 2026-12-23 per the coordinator; see sections 8 and 9). PRs are open and NOT merged (the human judges the look).
Inputs: `description.txt`, `architecture-design.md` (approved by the human 2026-12-23, including the defaults of Q11 and Q12).
Worktree: `D:\big-projects\hl\.claude\worktrees\agent-a2293c7e6804b2e4e` (branch `worktree-agent-a2293c7e6804b2e4e`, game/primext at tf-base-338).

## 0. description.txt changes proposed (confirmation gate; NOT applied, the product-owner applies them after approval)

The human's answers 2, 6, 7, 10 plus Q11 and Q12 change the acceptance criteria. Exact edits:

1. Title line 1: "who is alive, who is dead" stays. Add at the end: " and a DEAD tag in the Tab scoreboard".
2. Line 25 (heading) unchanged. Replace the three criteria below, and add two:
   - Criterion 1 (line 26-27): replace "one mark per Special Force player is drawn under the SF frame and one per Rebel player under the REB frame" with
     "one plain square per Special Force player is drawn under the SF frame and one per Rebel player under the REB frame (both teams are shown to every viewer)".
   - Criterion 2 (line 28-29): replace with "Given a player of a team is alive, then his square is filled in his team's colour (gold for the VIP); given he is dead (or on a team but not yet spawned, or waiting to respawn), then his square is the dead square (grey with a red X). The marks are plain squares drawn in code, no person silhouette and no image file. The own player's square is not highlighted."
   - Criterion 3 (line 30-31): replace with "Each team's squares start at the side nearest the screen centre and grow outward; each player has a fixed place in his team's row (the order he joined the team, the newest outermost): dying, spawning and a round restart never move a square, the square only changes look in place; when a player leaves the team the squares outward of him move one place inward; at most 8 per row, then a new row below."
   - Line 35 (criterion "The server sends only..."): keep.
   - Add: "Given the Tab scoreboard is open in a team game play (Default team rounds, Team Deathmatch, Ghost), then every dead player's row shows a red DEAD tag next to his frags (a dead VIP shows DEAD and VIP side by side); Free For All, the classic mode and single-player show no DEAD tag."
   - Add: "A long player name may run under the DEAD / VIP tag, as the VIP tag already does."
3. Line 14-15 reference note: add "(the reference's person images are not used: the human chose plain squares, 2026-12-23)".
4. "Free For All, the classic mode and single-player show no marks" (line 33): add "and no DEAD tag".

## 1. Branch / PR flow

- PrimeXT fork: branch `tf/p15ch1-player-marks` from tag `tf-base-338`; one commit (or a few); PR into the fork's `master` (`gh pr create --base master`, ready for review); after tests pass merge (merge commit, per standing authorisation), tag `tf-base-339`.
- hl: branch `features/p15ch1-player-marks` (this worktree's branch is renamed or a fresh branch is created from it; base `main`); PR into `main` containing the `game/primext` gitlink bump to `tf-base-339`, `plans/2026-12-21_2026-12-25/p15ch1-player-marks/` (description, design, this plan, `evidence/` logs and small screenshots). Large screenshots are not committed.
- Backport trailer not needed (no upstream fix). Commit trailers: Co-Authored-By line as given.
- Never touch the engine, the user's dist\x64 or the user's game. Builds and runs in this worktree's own dist.

## 2. Changes (fork `game/primext`)

New files:
- `game_shared/tf_player_marks.h`, `game_shared/tf_player_marks.cpp`: the pure rules of the design contract: `Applies`, `SubjectOf`, `AliveOf`, `Same` (order-sensitive), `Encode`, `Decode` (strict), `Places` with `ResetPlaces` / `UpdatePlace` / `PlaceOrder` (D5), `Side`, `Split`, `Rows`, `Shown`, `Tag`, `ShowsDeadTag`, `RowTags` (D11-D12). Compiled into both the client and server DLL (add to both CMake source lists; copy how `tf_name_tags.cpp` is listed).
- `server/tf_player_marks_server.h`, `server/tf_player_marks_server.cpp`: `Reset`, `OnPutInServer`, `OnDisconnect`, `Frame`, and `RegisterDevCommands` (`#ifdef TF_DEV_TESTS`, `tf_test_playermarks list|modes|sent|order`). `Frame` runs `UpdatePlace` for every slot (team from `m_tfTeam`), builds the list once in place order, and sends `TFMarks` per human receiver (bots skipped) on any change or first send; log `ALERT( at_aiconsole, "TFMARKS send client=%d n=%d sf=%d/%d reb=%d/%d\n" )`. When `Applies` is false the list is empty (n=0 sent once).
- `client/hud_player_marks.cpp`: `CHudPlayerMarks` (Init hooks `TFMarks`, `MsgFunc_TFMarks` -> `Decode`, VidInit clears, `Marks()` accessor, `Draw` guarded by `HIDEHUD_ALL` and `Shown( PanelFor(...) )` with the same arguments as `CHudRoundClock`, gold square for `gHUD.m_tfVipIndex`); client log `Con_DPrintf( "TFMARKS client n=%d sf=%d/%d reb=%d/%d order=...\n" )`.
- `client/tf_player_marks_selftest.cpp`: command `tf_playermarks_selftest` (`#ifdef TF_DEV_TESTS`).

Changed files:
- `client/hud.h`, `client/hud.cpp`: add `CHudPlayerMarks m_PlayerMarks`, Init / VidInit / Draw wiring.
- `client/hud_panels.h`, `client/hud_panels.cpp`: `MarkShape`, `MarkCoverage`, `MarkSize`, `MarksLayout`, `LayoutMarks`, `MatchHudBounds`, `ScoreboardTopFor` (additions only; `ScoreboardTop`, `ScoreHudBounds`, `DeathNoticeTop` keep signature and results).
- `client/hud_panels_draw.cpp`: baked square and cross textures (`HUD_PanelEnsureBaked` pattern), `HUD_DrawPlayerMark`, and `HUD_ScoreboardTop` / `HUD_DeathNoticeTop` use `MatchHudBounds` when the marks are shown. Test-build cvars `tf_dev_playermarks_fake` and `tf_dev_playermarks_size`.
- `client/scoreboard.cpp` (`DrawPlayers`): replace the single VIP tag draw with the `RowTags` loop (DEAD red 200 60 60, VIP amber 255 160 0 unchanged, right edge `KILLS_RANGE_MIN + xpos_rel - 8`, VIP left of DEAD by 4 px); team header rows get no tag.
- `server/user_messages.h`, `server/user_messages.cpp`: `gmsgTFMarks = REG_USER_MSG( "TFMarks", -1 )`.
- `server/client.cpp`: hooks in map start `Reset`, put-in-server, disconnect, `StartFrame` (beside the `tf_name_tags_server` calls). `server/game.cpp`: register the dev command.
- `client/CMakeLists.txt`, `server/CMakeLists.txt`: new sources.
- `TACTICAL_FORCE.md`: new section "Player marks and the DEAD tag (P15ch.1)" (message, place rule, per-game-play rule, layout, scoreboard tag, dev commands).
- No asset, FGD, loadout, weapon data, version file, engine or menu change; no database; no environment variable. (The CLAUDE.md / agent wiring blocks are not changed: this is a feature, not a project-wide rule; the coordinator may decide otherwise.)

## 3. Implementation steps (order)

1. Pure rules `tf_player_marks` + CMake; self-test cases for them first (Applies, Shown, SubjectOf/AliveOf, Encode/Decode, Same, Places, Split, Rows, ShowsDeadTag, RowTags).
2. Pure layout in `hud_panels` (`MarkCoverage`, `LayoutMarks`, `MatchHudBounds`, `ScoreboardTopFor`) with their self-test cases.
3. Server: message registration, `tf_player_marks_server`, hooks, `tf_test_playermarks`.
4. Client: element, store, drawing, neighbour offsets (scoreboard top, death notices), Tab DEAD tag, dev cvars.
5. Build test game (`scripts\build-game.bat x64 test`), run self-tests, tune the square size / gap on screenshots (values become constants), then evidence runs, then real build.
6. Docs (`TACTICAL_FORCE.md`), fork PR, tag `tf-base-339`, hl PR.

## 4. Test cases

Existing tests touched: none (no existing self-test changes; `tf_hud_selftest`, `tf_nametags_selftest` and the VIP self-test must keep passing).

New, `tf_playermarks_selftest` (client, test build, PASS/FAIL per case plus a summary line), exactly the list in the design's "Tests to define":
- `Applies` (4 team modes MP true; SP, FFA, classic false); `Shown` (only `Panel::Teams`; via `PanelFor`: TDM Freeze no, TDM Live yes, bomb defuse Freeze yes, idle no, SP no).
- `SubjectOf` / `AliveOf` (team 0 / 3 / disconnected; spectating; `iuser1 != 0`; dead).
- `Encode` / `Decode`: round trips of 0, 1, 32 entries with order; outSize 0; short buffer; n 33; team 0 and 3; index 0 and 33; duplicate index; alive bit and both teams.
- `Same`: identical true; reordered false; alive flip, team change, add/remove false.
- Places: join order 3,1,7; death/spawn/round restart keep order; leave closes the gap; team change goes outermost; spectator and back; reconnect in the same slot; `ResetPlaces`; 32 players each once.
- `Split` (interleaved list keeps order, counts, alive counts, empty); `Rows` (0,1,8,9,16,32).
- `LayoutMarks` at 640x480, 1280x720, 1600x900, 1920x1080, 2560x1440 with (0,0), (1,1), (5,5), (8,9), (16,16), (32,0): squares, inner anchors equal the frame edges, outward growth, no overlap with the middle frame or each other, first row top, max 8 per row, row pitch, mirror within 1 px, inside the screen, empty bounds for (0,0).
- `MatchHudBounds` / `ScoreboardTopFor` (no marks equals the existing values; 2 rows below the second row + Margin; empty rect gives 15).
- `MarkCoverage` (Square full inside, 0 outside, edge between; Cross on both diagonals, none at mid-edges and corners; range 0..255; side <= 0 gives 0).
- DEAD tag: `ShowsDeadTag` (listed dead true, listed alive false, not listed false, empty list false); `RowTags` four combinations.
- Client store: a good `TFMarks` body sets the list, a bad body clears it, `VidInit` clears it.

New, server `tf_test_playermarks` (test build, `TFMARKSTEST <case> PASS|FAIL`): `list <client#>`, `modes`, `sent <client#>`, `order`.

Branch coverage of the new pure functions: every if/else branch above is exercised by at least one case; the draw code and message plumbing (not unit-testable) is covered by the evidence runs.

## 5. Evidence (test build; `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `scripts\run.bat`, 1600x900, no mouse capture, own dist)

Exactly the 10 items of the design's Evidence plan, saved to `evidence/` (logs and small screenshots A-L):
1. self-tests PASS; 2. de_dust2, 4 bots a side: alive (A), kill 2nd SF place + one REB flip in place (B), local player killed (C); 3. Tab with DEAD tags (D), `tf_dev_round_restart` (E); 4. team change and bot kick, place order before/after (F); 5. `tf_dev_playermarks_fake "12 4 10 6"` at 1600x900 and 1280x720, Tab with 2 rows (G); 6. as_ VIP gold (H), dead VIP DEAD+VIP (I), Ghost from an SF client (J); 7. TDM flip back on respawn, FFA none (K), classic none; 8. single-player none (L); 9. listen server with a second client sees the same order; 10. real-build smoke run (`scripts\build-game.bat x64`, `scripts\smoke-map.bat`, de_dust2 MP with bots and a SP map, `logcheck --quiet` clean, one quiet-game screenshot with marks and one with Tab open).
SP / MP: SP shows neither marks nor DEAD tag (item 8); MP shows both. Screenshots are verified against the expectation (counts, flips in place) before being reported; the human confirms the "plain squares, both teams" reading on A, B, D.

## 6. Other

- Database impact: none. New environment variables: none. README unchanged.
- Risks: the 32-player scoreboard rows with the tag slot (Q12 accepted); `TFMarks` size -1 limit is 192 bytes (1 + 2 x 32 = 65, fine).

## 7. Questions for the human

None blocking. One confirmation: approve the description.txt edits in section 0.

## 8. Decided by the human 2026-12-24: "Square must be smaller, by 75%"

The square side is 25 % of the first design: `hud_panels::kMarkSideOfFrame` = 0.125 of the score frame height (was 0.50), so a square is 6 px at 1600x900. The gap between squares and rows scales with it: `kMarkGapOfSide` = 0.35 of the side, at least 2 px (was 0.18; 2 px at 1600x900, row pitch 8 px). Both are named constants (`client/hud_panels.h`), used by `MarkSize`, the dev cvar default and pinned by the layout self-test (`LayoutMarks: side = 12.5 % of the frame height ... gap at least 2`). To keep the dead square's red X readable at 6 px, `MarkCoverage( Cross )` uses no inset under 8 px (1 px from 8 to 11, 20 % from 12) and an arm thickness of at least 1.6 px; a new self-test case pins that the X is solid on both diagonals at the real size. Evidence: `evidence/shots/02-zoom-4x-dead-X-readable.jpg` (4x enlargement: the red X on the grey square is clearly distinct from the live squares), `08-vip-gold-zoom.jpg`, `09-vip-dead-zoom.jpg`, `10-ghost-zoom.jpg`.

## 9. Results (test build, own worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, 1600x900, no mouse capture)

- Self-tests: `tf_playermarks_selftest` 76 passed, 0 failed; `tf_hud_selftest` 239 / 0; `tf_nametags_selftest` 79 / 0 (`evidence/run-selftest-engine.log`). Server `tf_test_playermarks` modes / list / sent / order PASS (the `sent` case needs a human receiver: client 6 of the second-client run).
- Build: test and real x64 builds clean; real build smoke: `scripts\smoke-map.bat de_dust2_cz 40` and a quiet MP run with bots both `logcheck: engine log OK (0 warnings)`, 0 Host_Error / Sys_Error (`evidence/smoke-real-*`).
- Evidence index (`evidence/shots/`): 01 all alive, 02 mix (dead square flips in place, order unchanged), 03 Tab DEAD tags and the scoreboard below the marks, 04 the local player dead (marks stay), 05 round restart (all alive, same places, no DEAD), 06 team change (the mover takes the outermost place, `order` before / after in the logs; the old team closes the gap on a bot kick), 07 two rows (`tf_dev_playermarks_fake "12 4 10 6"`, 1600x900 and 1280x720, Tab below the rows), 08 / 09 VIP gold square, dead VIP shows `DEAD` + `VIP`, 10 Ghost from a Special Force client, 11 Team Deathmatch, 12 Free For All (no marks, no DEAD), 13 classic (none), 14 Tab contact sheet, 15 single-player (none), 16 second client sees the same squares and DEAD tags (host and client logs show the same `order=`), 17 real build.
- Not applied: the `description.txt` edits of section 0 (the product-owner applies them after the human approved them; this developer does not edit that file).
- Not done: the PR merges and the tag `tf-base-339` (after the human judges the look; the hl gitlink currently points at the fork branch commit).

## 10. Renumbered

The task was planned as P15cg.1 but that number is another task on main (p15cg1-bot-stuck-reroute). It is P15ch.1 (folder `p15ch1-player-marks`). The branch names (`tf/p15cg1-player-marks`, `features/p15cg1-player-marks`) keep the old slug. `description.txt` still says P15cg.1 in its title and is the product-owner's file.
