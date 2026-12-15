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

## Implementation result

PrimeXT PR #235 (tag `tf-base-234`) and PR #236 (tag `tf-base-235`: the clear step of `tf_test_dropclean` removes the packed weapons too; test build only, found after #235 had merged). The `game/primext` gitlink points at `tf-base-235`. Evidence (text only): `evidence/`.

### Root cause (AC8)

Volume, not a leak (design section 0, confirmed). With the cap the census of the 30-minute classic run shows the boxes reaching 128 at the first `minute` line (t=65 s; the first `reason=cap` removal logs `age=36.3 s`, i.e. the cap is reached after about 35 s) and staying at 128 to the end (5412 `reason=cap` removals); before the fix the 8 bots made about 223 boxes a minute (2 edicts each) and the 300 s stay time could never be reached before the 2048 edicts were gone (crash at 240-262 s in the P15bc.2 logs). The roughly 130 edicts the boxes did not explain at the crash are gibs: the census shows 20 to 226 `gib` entities per sample (they come and go with the kills, they do not grow).

### Self-tests

- `tf_weapons_selftest`: 1171 passed, 0 failed (SP and MP), including the new group "dropclean".
- `tf_test_dropclean <host> all`: MP (listen server, classic) passed=33 failed=0; SP (fy_dust_c11) passed=33 failed=0. The one failure of the first MP run (the VIP stand-in box still got an expiry think) was a real bug: the pack-time VIP check ignored the test stand-in; fixed with `tf_dropped_server::DropperIsVip`, used by both the pack and the counts.
- Existing suites re-run: `tf_mode_selftest` 179/0, `tf_bot_selftest` 964/0, `tf_test_droprepick` PASS, `tf_test_tdm` 11/0, `tf_test_ffa` all PASS, `tf_test_round` 8/0, `tf_test_bomb` 11/0 (`evidence/reg_*.suites.txt`). `tf_test_vip drop|pickup|kit` could not run: the headless as_oilrig round (8 bots, host god / noclip) never made a living VIP (`phase=2 vip=0` for 2 minutes), so the stages stop at "needs a living VIP" before any code of this task runs; the VIP rule is covered by the `keep` case of `tf_test_dropclean` (a VIP stand-in box is neither counted nor given an expiry think) and by the pure `Counts` / `MayExpire` tests. `tf_test_dropreserve report` and `tf_test_drop` ran inside the classic regression run without error; `tf_test_grenade 1` printed no failure.

### Evidence runs (test build, `TF_LOADOUT_DIR` scratch, de_dust2_cz, 8 bots unless said)

| Run | Result | Peak edicts (highest `peak`) | Counted boxes | Removals |
|---|---|---|---|---|
| classic 30 min (t = 1806 s) | no `Host_Error`, no backstop | **692** (minutes 1-10: 662, minutes 11-30: 692, ratio 1.045; limit 1024 and 1.10) | 128 from t=65 s to the end | 5412 `cap` |
| team deathmatch | the match ended by its time limit at t = 605 s (10 min, `mp_tdm_timelimit 10`), not 15 min | 193 | up to 8 | 140 `expired` (15 s) |
| free-for-all | the match ended by its kill limit at t = 365 s (about 6 min) | 199 | up to 20 | 524 `expired` (15 s) |
| bomb defuse, 10 min | rounds restarted 6 times; each restart cleared its boxes (`TFROUND restart removed boxes=12, 8, 8, 10, 8`); no `TFDROPCLEAN` line at all, so the C4 was never removed | 191 | up to 8 | 0 (round clean-up) |
| stress `tf_test_dropclean 1 stress 400`, MP | 400 drops, highest counted 128, no backstop | 404 | 128 | cap, oldest first |
| stress, SP | 400 drops, highest counted 128, no backstop | 390 | 128 | cap |
| SP drop with a carried weapon (`tf_test_droprepick setup`, then `drop`) | the HK USP stays in the inventory and is selected; the dropped AK-47 box is still there 6 minutes later (`TFEDICTS` `dropped=1` from t=9 s to t=359 s, 117 edicts flat) | 117 | 1 | none (SP has no expiry) |
| real build smoke (`TF_EXPECT_KIND=game`), classic 8 bots | game time reached 351 s (past the old 250 s crash point) with no `Host_Error`; 866 `TFDROPCLEAN remove` lines (`reason=cap`) in the real build, no backstop | n/a (no census in the real build) | n/a | 866 `cap` |
| real build smoke, SP fy_dust_c11 | loads, no `Host_Error` | | | |

The TDM and FFA runs did not reach 15 minutes because the modes' own match limits ended the match first (the same cfg was used for both); the criteria (no `Host_Error`, count bounded, far below 1024) hold over the 10 and 6 minutes they ran, and the removals are the 15 s expiry as required. The cap never bit there (at most 20 boxes standing).

### Leak audit (AC9, D9): per class, minute 10 against minute 30 of the classic run (`evidence/classic30.tfedicts.txt`)

| Class | minute 10 | minute 30 | Verdict |
|---|---|---|---|
| `weaponbox` | 128 | 128 | capped |
| `weapon_hkusp` (carried + packed) | 69 | 69 | flat |
| `gib` | 120 | 36 | fluctuating 20-226 (it follows the kills), no growth |
| `func_*`, `info_*`, `cycler_sprite` (map) | constant | constant | flat |
| loose weapons (`loose=`) | 0 | 0 | 0 on every line of every run: the `GiveNamedItem` fix was **not needed** (not changed) |
| carried weapons | 25 | 27 | flat (10-43) |
| live grenades | 0 | 0 | 0-1 |
| total used | 537 | 455 | flat (the highest sample per minute is 473-692) |

No growing class, so no leak and no follow-up. Observation only (out of scope): classic's kill rate is about 3x free-for-all's in the same setup.

### The backstop never fires in a normal match

0 `TFDROPCLEAN backstop` lines in the 30-minute classic run, TDM, FFA, bomb, both stress runs and the real-build smoke run; it fired only in the `backstop` case of `tf_test_dropclean` (forced edict count): `used=1848 max=2048 margin=205 removed=3 left=17`.

### Deviations from the design

- A second PrimeXT PR (#236, tag `tf-base-235`) for the test-only clear-step fix; the planned tag `tf-base-234` carries the game code.
- The pack-time VIP check goes through `tf_dropped_server::DropperIsVip` (public, both builds) instead of a local call, so the test stand-in and the production check agree.
- The live test runs as a step queue (one step per frame, 0.2 s apart; `TF_DroppedItems_TestFrame` from `StartFrame`) instead of one synchronous command, because the backstop case must see freed edicts of the earlier case (`pendingFree`); `tf_dev_edicts` also gained `DevBackstopNow`.
- TDM and FFA ran 10 and 6 minutes (the match limits), see above; `tf_test_vip` stages not run (precondition), see above.
