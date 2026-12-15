# P15bd.1 implementation plan: dropped items are bounded; a long match never runs out of edicts

Task: `description.txt` (AC1-AC12) + `architecture-design.md` (D1-D12, READY). Context: `../p15bd-dropped-weapon-cleanup/goal.md`. Plan approval is delegated by the human to the main session.

## 1. Branches, worktree, PR flow

- Worktree of `hl`: `D:\big-projects\hl-wt\p15bd1`, branch `features/p15bd1-dropped-weapon-cleanup` from `origin/main` (2aee32f); own `dist` (`scripts\build-engine.bat x64`, `scripts\build-game.bat x64 test`, later `scripts\build-game.bat x64`). Never the user's `dist\x64` or game. `TF_LOADOUT_DIR=<worktree>\.tools\loadout`; runs never capture the mouse or take focus.
- Fork `redplane/PrimeXT`: branch `tf/p15bd1-dropped-weapon-cleanup` from `tf-base-233`. Before tagging: fetch tags, rebase onto the newest `tf-base-N`, rebuild, rerun the self-tests, take the next free tag (expected `tf-base-234`). PR into `master`, merge, tag.
- `hl` PR: gitlink bump, this plan with "Implementation result", text evidence, `features.md` row F15bd.1 marked done (CRLF kept). Merge both once tests pass. No branch deletion.

## 2. Changes (exact paths under `game/primext/`, as in design section 4)

New:
- `game_shared/tf_dropped_items.h`, `.cpp`: pure module (3.1): constants, `Reason`/`ReasonName`, `ItemFacts`/`Counts`, `MayExpire`, `Candidate`/`OlderThan`, `NextSeq`, `ChooseCapRemovals`, `MarginEdicts`, `ChooseBackstopRemovals`.
- `server/tf_dropped_items_server.h`, `.cpp`: `OnDropped`, `StartFrame`, `Remove`, `LogRemoval`, `CountDropped`, `FactsFor`; test build: `Census`, `DevForceUsed`, `RegisterCommands` (`tf_dev_edicts`).
- `server/tf_dropped_items_test.h`, `.cpp` (`#ifdef TF_DEV_TESTS`): `tf_test_dropclean <player> <cap|redrop|keep|rule|backstop|race|stress n|all>`.

Changed:
- `server/weapons.h`, `server/weapons.cpp`: `CWeaponBox` fields `m_flTFDropTime`, `m_iTFDropSeq`, `m_bTFDropped` (DATADESC), `TF_PackedItemCount`, `TF_RemoveNow`, `TF_ExpireThink`; `TF_PackWeaponInBox` uses `MayExpire` for the expiry think (D6) then calls `OnDropped`.
- `server/player.cpp`: `PackDeadPlayerItems` legacy box calls `OnDropped`; `GiveNamedItem` removes a refused item ONLY if the census shows loose weapons growing (D9).
- `server/client.cpp`: `StartFrame` calls `tf_dropped_server::StartFrame()` after `g_pGameRules->Think()`, before the `g_fGameOver` return, both builds.
- `server/game.cpp`: test build registers `tf_dev_edicts`, `tf_test_dropclean`.
- `server/CMakeLists.txt`, `client/CMakeLists.txt`: add the new sources (client: the shared .cpp only).
- `client/tf_weapons_selftest.cpp`: group "dropclean" (6.1).
- `TACTICAL_FORCE.md`: "Dropped items" paragraph (cap, backstop, never-removed list, census).

`hl`: gitlink, this plan, `evidence/` (text only), `features.md` F15bd.1 done. No FGD, content, script, version, setting or env var change; no DB impact; engine untouched.

## 3. Test cases

Pure (`tf_weapons_selftest`, group "dropclean"), exactly design 6.1: `ReasonName` (3 names + out of range "?"); `Counts` (true only stamped; false each for pending, bomb, VIP, unstamped); `MayExpire` (SP false, MP true, MP+bomb false, MP+VIP false); `OlderThan` (time, then seq, equal false both ways); `NextSeq` (0->1, 41->42, -5->1); `ChooseCapRemovals` (n<cap, n==cap, 130/128 -> 2 oldest, unsorted, tie, re-dropped survives, maxOut small, cap negative, null out with maxOut 0); `MarginEdicts` (2048->205, 1000->100, 0, -1); `ChooseBackstopRemovals` (1843->0, 1844->1, 1850->4, pendingFree 10->0, not enough -> all, n 0, 3-edict items).

Live (`tf_test_dropclean`), design 6.2: cap, redrop, keep, rule, backstop, race (a/b/c), stress; `all` in SP and MP, both summaries in the evidence.

Existing tests touched: none (design 6.3). Re-run green: `tf_weapons_selftest`, `tf_mode_selftest`, `tf_test_droprepick`, `tf_test_dropreserve`, `tf_test_drop`, `tf_test_tdm`, `tf_test_ffa`, `tf_test_round`, `tf_test_vip`, `tf_test_bomb`, `tf_test_grenade`, `tf_test_shield`, `tf_bot_selftest`.

## 4. Evidence (design 7, logs and parsed summaries in `evidence/`, text only)

Classic 30 min (8 bots, P15bc.2 setup: peak <= 1024, late peak <= 1.10 x early peak, no backstop line, per-class minute 30 vs 10), TDM 15 min, FFA 15 min, bomb defuse several rounds, stress (MP and SP), SP runs (>128 drops, drop with carried secondary, no expiry after 6 min), MP self-tests with a second client, real-build smoke (classic 6 min, SP fy_dust_c11). Stop rule: any threshold failing or a real leak beyond scope -> stop and report numbers.

## 5. Deviations from the design

None planned. Notes: the worktree's `game/primext` submodule is initialised in Phase 2; the sequence number is recomputed from the boxes in the world (D11), no global.
