# P15bq.1: the Five-seveN is shown as "Five Seven": implementation plan

Developer plan, 2026-12-16. Design: `architecture-design.md` (confirmed).

## Human answers (2026-12-16, recorded)

- Q1 rename the HUD name too: **yes** ("FIVE-SEVEN" -> "FIVE SEVEN").
- Q2 FGD labels: **yes** (TF `game_player_equip` key and header comment; the armoury item keeps "(CS Five-SeveN)").
- Q3 keep names in log lines and the test-build readout: **keep**.
- The two existing self-test lines that pin the old strings may change: `client/tf_weapons_selftest.cpp:2441` and `:2482`.

The architecture-design status line (BLOCKED) is thereby resolved; the product-owner owns any edit of the design/description.

## Branches / PR

- Fork `redplane/PrimeXT`: `tf/p15bq1-five-seven-display-name` from the latest `tf-base-N` tag at start (252 today). PR into `master`, merge, tag the **next free** `tf-base-N+1` at merge time (P15br.1 and P15bs.1 are in parallel; the tag is taken in merge order, no number assumed now; if the tag moved, rebase the branch first).
- hl: `features/p15bq1-five-seven-display-name` from `main`: gitlink bump, FGD, README, this plan, `evidence/`. PR base `main`.
- Work in a worktree with its own dist (never the user's `dist\x64`).

## Changes

Fork (`game/primext`):
1. `game_shared/tf_loadout_choice.cpp:41`: displayName `"Five-seveN"` -> `"Five Seven"` (comment P15bq.1).
2. `game_shared/weapons/tf_weapon_registry.cpp:77`: hudName `"FIVE-SEVEN"` -> `"FIVE SEVEN"`.
3. `client/tf_weapons_selftest.cpp:2441` hudName check -> `"FIVE SEVEN"`; `:2482` displayName check and message -> `"Five Seven"` (approved existing-test edits; nothing else in that file touched; csName check at :2458 stays).
4. `client/tf_loadout_selftest.cpp`: new check (below).
5. `client/tf_player_anim_selftest.cpp:328`: cosmetic row label to "FIVE SEVEN" (optional, no assertion depends on it).
6. `TACTICAL_FORCE.md` section "Five-seveN (P15bl.1)" (line 1832): HUD name and display name statements; add the P15bq.1 line.

hl:
7. `content/tactical-force/tactical-force-cs.fgd`: line ~1485 `"Give Five Seven [TF]"`, header comment line 5 `27 Five Seven (weapon_fiveseven, P15bl.1)`. CRLF kept: edit with the Edit tool / a CRLF-safe method, then check with `file` and `git diff --stat` (no whole-file diff). Armoury item 27 and the stock "Give Five-Seven (57mm Calibre)" stay. This is a label change, not a new weapon, so no armoury index change.
8. `README.md:209`: "(Five Seven)" in the loadout sentence.
9. Gitlink bump of `game/primext`; `evidence/`.

Not changed: identifiers, wire token `fiveseven`, paths, `csName`/log strings (N6), JSON data files, engine, mainui, assets. No DB, no env vars, no new weapon rules (no ground/back/catalogue rows).

## Test cases

New, in `client/tf_loadout_selftest.cpp` (one check, new function or appended to the catalogue test):
- `FindByToken("fiveseven")` is non-null, displayName equals "Five Seven".
- No catalogue row's displayName contains "Five-seveN" (loop over the catalogue; regression guard).
- Wire token and class unchanged: the same row has className `weapon_fiveseven` (old profiles load).

Existing, run unchanged: `TestWeaponNames` in `hud_panels_selftest.cpp` (every hudName in the HUD font, at most 12 chars: "FIVE SEVEN" is 10, space is allowed), `TestLoadoutCatalogueCoversRegistry`, `TestFiveSeven*`, full suites.

Existing tests touched: only the two approved lines in `tf_weapons_selftest.cpp` (2441, 2482). Branch coverage: the change is data-only; the new check covers the new string path.

## Verification and evidence (test build, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, `tf_mode classic` where deathmatch respawns are needed)

1. `scripts\build-game.bat x64 test` and real `scripts\build-game.bat x64`: clean; self-test suites 0 failures.
2. Screenshots: loadout screen filter Secondary ("Five Seven" card), a profile with it in the Secondary row, SP HUD ammo panel ("FIVE SEVEN") with `tf_test_give`/`give five-seven`; a scratch `loadouts.json` with token `fiveseven` written before the change loads with the pistol.
3. MP listen server (`+maxplayers 4`): HUD name screenshot (same table).
4. Real-build smoke: SP map and MP listen server load, loadout screen opens, no `Host_Error`.
5. Logs in `evidence/`.

No lint step.

## Results (implemented 2026-12-16)

- Fork PR redplane/PrimeXT#255 merged, tag `tf-base-253` (the fork's latest was `tf-base-252`; no sibling tag existed at merge time). hl gitlink bumped to it.
- Real display names changed as planned. Unchanged and still shown by greps: `csName` / log strings. Note: `hudName` is not drawn by any HUD code today (grep of client, server, menu: only the registry and self-tests read it), so "FIVE SEVEN" is pinned by the self-tests only; no HUD screenshot can show it (the ammo panel draws the ammo icon and the counts).
- Test build (worktree dist, `TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, 1600x900, no mouse): `tf_loadout_selftest` 219 / 0 (includes the new P15bq.1 check), `tf_weapons_selftest` 1213 / 0, `tf_hud_selftest` 222 / 0 (TestWeaponNames), accuracy 390 / 0, player_anim 180 / 0 (4 skipped), melee 168 / 0, grenade 181 / 0, meter 61 / 0, mode 240 / 0, npc 372 / 0, in an SP and an MP (`+maxplayers 4`) session. Two failures, both in the Galil installed-model timing check P15ay.2 (`tf_weapon_anim_selftest` 1, `tf_trigger_selftest` 1): not related to this change (the dev install's Galil model timings; P15br.1 replaces that model).
- Screenshots (`evidence/`): `p15bq1_loadout_cards_five_seven.jpg` (loadout screen, card "Five Seven" and Secondary row), `p15bq1_sp_ingame_loadout_row.jpg`, `p15bq1_real_sp_loadout_row.jpg` (real build). A profile written in the old format (class `weapon_fiveseven`, as saved before the change) loads with the pistol in hand (`TFLOADOUT equip given=weapon_fiveseven,weapon_knife`).
- Real build smoke (`TF_EXPECT_KIND=game`): SP and MP (`+maxplayers 4`) de_dust2_cz load, pistol given, loadout screen opens, 0 `Host_Error` (`evidence/real_sp_engine.log`, `real_mp_engine.log`).
- Files: FGD (TF key label and header comment, CRLF kept), README.md line 209; fork: see PR #255.
