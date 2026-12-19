# P15ca: execution plan for the six parallel tasks (architect, 2026-12-17)

## Blockers

**None.** Every task is READY. The human's own review at the end should look at these decisions (defaults applied, nothing waits for them):

| Task | Decision taken for the human | Where |
|---|---|---|
| P15ca.1 | The AUG's class is `weapon_aug` (the CS name), code `aug-a3`, "AUG A3", id 19; no alias for `weapon_auga1`; saved profiles are renamed. | `p15ca1-aug-a3/architecture-design.md` D1, O2 |
| P15ca.1 | RPM range 650-750 carried over from the AUG A1 (nothing in the code makes it wrong). | D8, O1 |
| P15ca.1 | Existing self-tests change by the rename (OQ-R7 "no weapon_aug alias" becomes "weapon_aug is the class"; the A1 fallback 52-frame shoot becomes 32). | 7.2 |
| P15ca.2 / .3 | One root cause for both bugs (section "Root cause" of P15ca.2) and one fix: a server-made switch sends its draw to the owner. | P15ca.2 section 2 |
| P15ca.4 | The Tab scoreboard team rows switch from sand / blue-grey to the score display's red / blue so all three agree. | D2, O1 |
| P15ca.5 | `pstep_1..6.wav` and `concrete4.wav` do not exist in the CZ install (nor anywhere on this PC): the material table is pointed at the CS / HL sounds instead; nothing is imported. | O1 |
| P15ca.6 | First kill in every mode, revenge implemented as the plugin meant it, opaque 2.5 s + fade 2.5 s, lower-middle placement. | O1-O4 |

## Starting point

- hl `main` at `739579e` (P15bz.2 merged). Fork `redplane/PrimeXT` `master` at `b8c05305`, **latest tag `tf-base-270`** (checked 2026-12-17 with `git tag -l 'tf-base-*' --sort=-v:refname`).
- The task folders and this file are written in the main checkout `D:\big-projects\hl\plans\2026-12-14_2026-12-18\` and are **not committed**. Each developer copies **its own** task folder (`p15caN-<slug>\description.txt`, `architecture-design.md`) from that absolute path into its worktree and commits it in its hl PR. The first PR of the stack (P15ca.2) also commits this file.

## Stack order

Tasks that touch the same files sit next to each other. The tag numbers below are what the order gives; the real number is always "latest `tf-base-N` + 1" at merge time (see the procedure).

| # | Task | Fork branch (from `tf-base-270`) | Expected tag | hl branch | hl PR base while stacked |
|---|---|---|---|---|---|
| 1 | P15ca.2 grenade last throw draw | `tf/p15ca2-grenade-last-throw-draw` | `tf-base-271` | `features/p15ca2-grenade-last-throw-draw` | `main` |
| 2 | P15ca.3 loadout change draw | `tf/p15ca3-loadout-change-draw` (**rebased on #1's fork branch before writing code**, D1 needs its types) | `tf-base-272` | `features/p15ca3-loadout-change-draw` | `features/p15ca2-...` |
| 3 | P15ca.1 AUG A3 | `tf/p15ca1-aug-a3` | `tf-base-273` | `features/p15ca1-aug-a3` | `features/p15ca3-...` |
| 4 | P15ca.6 kill mark effect | `tf/p15ca6-kill-mark-effect` | `tf-base-274` | `features/p15ca6-kill-mark-effect` | `features/p15ca1-...` |
| 5 | P15ca.4 kill feed team colours | `tf/p15ca4-kill-feed-team-colours` | `tf-base-275` | `features/p15ca4-kill-feed-team-colours` | `features/p15ca6-...` |
| 6 | P15ca.5 missing material sounds | `tf/p15ca5-missing-material-sounds` | `tf-base-276` | `features/p15ca5-missing-material-sounds` | `features/p15ca4-...` |
| 7 | P15ca.8 Beretta M9 (added 2026-12-18, after P15ca.7 took `tf-base-277`) | `tf/p15ca8-beretta-m9` from **`tf-base-277`** | `tf-base-278` | `features/p15ca8-beretta-m9` | `main` |
| 8 | P15ca.9 Serbu Super-Shorty (added 2026-12-18) | `tf/p15ca9-serbu-shotty` from **`tf-base-277`**, rebased on #7's tag before its PR | `tf-base-279` | `features/p15ca9-serbu-shotty` | `features/p15ca8-...` |

Why this order: #1 and #2 share the server-switch mechanism (`server/player.h`, `server/tf_loadout_test.cpp`); #3 and #4 both edit `scripts\import-dev-assets.bat` (block + header total) and `README.md`; #4 and #5 both touch the kill / death HUD area and #4 edits `server/player.h` after #1; #6 is independent and smallest. Allowed reorders if a task is late: #5 and #6 may move to any position; #2 must stay after #1; #4 should stay after #3 (import header total). The coordinator decides a reorder; the procedure below works for any order.

## Procedure for every developer (parallel work, serial merge)

Work in parallel:
1. Own git worktree of hl (never the main checkout, never `D:\big-projects\hl\dist\x64`), its own `dist\x64` (build with `scripts\build-game.bat x64 test`; engine with `scripts\build-engine.bat x64` if the worktree has none).
2. In the worktree's `game/primext`, create the fork branch from **`tf-base-270`** (`git fetch --tags origin && git checkout -b tf/<slug> tf-base-270`). Exception: P15ca.3 investigates from `tf-base-270` but writes its code on top of `origin/tf/p15ca2-grenade-last-throw-draw` once P15ca.2 has pushed its mechanism commit (P15ca.2 pushes its branch early, as soon as `CTfServerSwitchScope` compiles).
3. Create the hl branch from `main`. Implement, build (test and real), run the self-tests and the evidence of the design. Push both branches. Do **not** open the fork PR or tag before your turn.

Your turn comes when the previous task's **fork PR is merged and tagged** (the coordinator tells you, or `git ls-remote --tags origin 'tf-base-*'` shows the previous tag):
4. Fork: `git fetch --tags origin`, `git rebase <previous tag>` (for #1: `tf-base-270`, nothing to do), resolve conflicts (section "Files per task"), rebuild the test and real builds, rerun the self-test suites and your own stages (a short re-check, not the whole evidence, unless the conflicts touched your code), push `--force-with-lease`.
5. Fork PR `tf/<slug>` -> `master` (merge commit). Merge it once its checks pass. Tag the merge commit **`tf-base-<latest+1>`** (read the latest tag again right before tagging; never reuse a number), `git push origin tf-base-<N>`.
6. hl: `git fetch origin`; rebase your hl branch onto the previous task's hl branch (or onto `main` if it is already merged); set the gitlink to your tag (`cd game/primext && git checkout tf-base-<N>`, `git add game/primext`); a gitlink conflict is always resolved by taking **your** tag (it contains every earlier fork change). Open the hl PR with base = the previous task's hl branch if that PR is still open (stacked), else `main`. Body: summary, open points, evidence list, the old-install note where the design has one, the attribution line.
7. When the previous hl PR merges into `main`, retarget yours (`gh pr edit <n> --base main`), rebase on `main`, push, and merge once green. Do **not** delete branches (deletions need the human's confirmation).
8. Tell the coordinator the tag and both PR numbers. The next developer starts at step 4.

When all six are merged, the coordinator checks out `main` (gitlink `tf-base-276` or the last tag) for the human.

## Files per task (conflict prediction)

| File | .2 | .3 | .1 | .6 | .4 | .5 | Conflict note |
|---|---|---|---|---|---|---|---|
| `game/primext/TACTICAL_FORCE.md` | x | x | x | x | x | x | each adds its own section; append, resolve by keeping both |
| `server/player.h` | x |   |   | x |   |   | different members; keep both |
| `server/player.cpp` | x |   |   | x |   |   | `.2` `SwitchWeapon` + `Spawn` flag, `.6` spawn hook; keep both |
| `server/tf_loadout_test.cpp` | x | x |   |   |   |   | new stages in the same `if / else if` chain; keep both |
| `game_shared/weapon_context.{h,cpp}` | x |   |   |   |   |   | |
| `server/tf_player_grenade.cpp`, new `server/tf_server_switch.h` | x |   |   |   |   |   | |
| client `TFVMANIM` log file (`client/view.cpp` or `hud_redraw.cpp`) | x |   |   |   |   |   | |
| `server/tf_loadout_server.cpp` | | x |   |   |   |   | |
| AUG files (`aug_a1/3`, `weapon_aug*`, `aug*_fire_event`), registry / tables (`tf_weapon_registry`, `tf_accuracy`, `tf_armoury`, `tf_ballistics`, `tf_back_weapon`, `tf_carry`, `tf_rate_of_fire`, `tf_scope`, `tf_bot_loadout`, `tf_loadout_choice`), `server/{client,game,weapons}.cpp`, `armoury_entity.cpp`, `game_event_manager.*`, `weapon_predicting_context.cpp`, 13 client self-tests, `tf_viewmodel_style_selftest.cpp` | | | x | | | | `.2` does not touch `weapon_predicting_context.cpp` (its log goes elsewhere): keep it that way |
| `content/tactical-force/{data/weapons,events,sprites}/*aug*`, FGD | | | x | | | | |
| `scripts/import-dev-assets.bat` | | | x | x | | | `.1` rewrites the AUG block and the header total (+2); `.6` adds a block after the mission block and +16 to the total: recount after the rebase |
| `README.md` (hl) | | | x | x | | x | different sections; keep all |
| new `game_shared/tf_kill_mark.*`, `server/tf_kill_mark_server.*`, `client/hud_kill_mark.cpp`, kill-mark self-test | | | | x | | | use a new `tf_test_killmark` command (not `tf_loadout_test.cpp`) to avoid a conflict with `.2` / `.3` |
| `client/hud.h`, `client/hud.cpp`, `server/user_messages.*`, `server/gamerules/{multiplay_gamerules.cpp,tf_mode.h,tf_tdm_mode.cpp,tf_ffa_mode.cpp,tf_match_mode.cpp}`, `server/combat.cpp`, `server/basemonster.h`, `server/entities/tf_planted_c4.cpp` | | | | x | | | |
| `client/death.cpp`, `client/scoreboard.cpp`, `game_shared/tf_tdm_rules.{h,cpp}`, `client/tf_mode_selftest.cpp` | | | | | x | | |
| `game_dir/scripts/materials.def`, `game_shared/material.cpp`, material self-test | | | | | | x | |
| `plans/.../p15caN-*/` | own | own | own | own | own | own | `.2` also commits `p15ca-execution.md` |

## Evidence needs per task

Common to all: the **test build** (`scripts\build-game.bat x64 test`, `TF_EXPECT_KIND=test`) in the worktree's own `dist\x64`; launch with `scripts\run.bat` (1600x900) and `TF_NO_MOUSE=1` (no mouse capture, no focus steal); `TF_LOADOUT_DIR=<worktree>\.tools\loadout` (scratch profiles, never `%APPDATA%\TacticalForce`); SP and MP (`+maxplayers 4`, a second client through `TF_INSTANCE`, `tf_mode classic` where deathmatch respawns are needed, `tf_dev_melee_only 0` on fy_ / aim_ maps when a full loadout is needed); a real-build smoke run (`scripts\smoke-map.bat`, quiet `engine.log`) before the PR; screenshots go to `evidence/` (small JPGs, never large files); never run or kill the human's game or touch `D:\big-projects\hl\dist\x64`.

| Task | Specific evidence |
|---|---|
| P15ca.2 | E0 on the base build (root-cause logs, `cl_lw 0` contrast); after: `TFWANIM to-owner` + client `TFVMANIM` after the last throw (knife, USP, never-drawn primary, shield), drop and pick-up cases, a player-made switch with one draw only; `tf_test_loadout` stages in SP and MP |
| P15ca.3 | E0 (change during `draw_initial` right after spawn); after: change during draw_initial / draw / idle / same primary, refused and same changes replay nothing; two scratch profiles in `TF_LOADOUT_DIR`; stages in SP and MP |
| P15ca.1 | **The source model is in the human's `dist\x64\tactical-force\models\weapons\aug-a3`: do not run or build there.** The identical files are in `D:\big-projects\tactical-force\skins\build_aug-a3\` (same SHA-256, checked 2026-12-17) and `call :skin aug-a3` copies them from there into the worktree dist; if the human rebuilds the model during the task, re-import (the `:skin` row is not pinned). Sounds from `C:\Users\Techbank Software\Downloads\csgo_aug\GO_AUG\cstrike\sound\weapons\aug` (read only, nothing in it is run). Screenshots: first person (idle, draw_initial, reload, shot, zoom), back (right side, behind-right) and ground (standing, close side) for the human's approval; SP and MP; armoury item 7; a profile holding `weapon_auga1` loads as the A3 |
| P15ca.6 | Import of the 16 TGAs into the worktree dist; `tf_dev_killmark` placement screenshots at 1600x900 and `TF_WINDOW_SIZE=1280x1024` for the human's approval; SP NPC kills; MP bomb defuse / team rounds (first kill, revenge, plant, defuse), TDM and FFA with low limits (last kill); host and second client each see only their own marks; `tf_test_killmark` stages |
| P15ca.4 | MP team mode with bots: kill feed red / blue both ways, Tab scoreboard rows, a chat line per team; FFA / classic names unchanged; SP notice unchanged |
| P15ca.5 | `engine.log` before / after a map load (SP and MP): no `Could not load sound` for material sounds; footsteps on default and wood floors; the regression self-test red on the base build, green after. Reads `D:\Games\valve` (the HL base) read-only; never runs the clean-up tool |
| P15ca.8 | Import (9 files, one converted, total 386) and `call :skin beretta-m9`; self-tests incl. `TestInstalledViewModelProfiles` (beretta-m9 pinned) and `TestMigratedModelsComplete`; SP / MP first-person screenshots (idle, draw_initial, reload, shot, idle_empty), third person, Semi 0.15 s, 16 / 15 reloads, 9 mm pool 90, armoury 26 and `weapon_elite` map key, drop / pick-up, ground fit beside the Glock 18 for the human's approval; real-build smoke run |
| P15ca.9 | Import (6 files, total 392) and `call :skin serbu-shotty`; self-tests incl. `TestShotgunModelsComplete`, `TestChamberRule` (13 no-chamber), `TestInstalledViewModelProfiles` over 14 sequences; SP / MP screenshots of every reload stage, a shot, third person (AK on the back, Serbu never), `tf_test_weaponanim` serbu-* setups, 3 shells never 4, a shared 12-gauge pool of 64 with an M3, `give` / `game_player_equip`, ground fit beside the M3; real-build smoke run |

## P15ca.8 / P15ca.9: two new weapons (architect, 2026-12-18)

The human gave both requirements directly on 2026-12-18 (final answers relayed by the coordinator). Task folders: `p15ca8-beretta-m9\` and `p15ca9-serbu-shotty\` (description, architecture design). Rows 7 and 8 of "Stack order" and of "Evidence needs per task" above.

**Blockers:** each design waits only for the human's yes on its section 8.2 existing-test changes (Q-T). Defaults applied, for the human's review: P15ca.8 Q1 cycle 0.15 s, Q2 P228 HUD cell, Q3 `magin` converted from the download, Q4 main-checkout assets copied (not a full re-import); P15ca.9 Q1 class `weapon_serbu`, Q2 the M3's cone / kick / cycle, Q3 no armoury item (FGD header comment + `game_player_equip` key), Q4 the M3 HUD cell.

**Parallel work, serial merge** (the procedure above): both start from `tf-base-277`; P15ca.8 merges first (`tf-base-278`), P15ca.9 rebases on it (`tf-base-279`) and re-counts.

| File | .8 | .9 | Conflict note |
|---|---|---|---|
| `game_shared/weapons/{tf_weapon_registry,tf_accuracy,tf_carry,tf_ballistics,tf_occlusion}.cpp`, `game_shared/tf_loadout_choice.cpp`, `server/weapons.cpp`, `client/weapon_predicting_context.cpp`, `client/events/game_event_manager.{h,cpp}` | x | x | both append a row after the previous last one: keep both, the Beretta first |
| `game_shared/item_info.h`, `game_shared/weapons/tf_armoury.{h,cpp}`, `server/entities/armoury_entity.cpp` | x | | the Serbu adds no bullet type and no armoury item |
| `game_shared/weapons/tf_muzzle_flash.cpp`, `server/game.cpp` (`tf_test_weaponanim` setups) | | x | |
| self-test files (`tf_weapons_selftest`, `tf_trigger_selftest`, `tf_loadout_selftest`, `tf_weapon_anim_selftest`, `tf_accuracy_selftest`, `tf_player_anim_selftest`, `tf_npc_selftest`, `tf_vip_selftest`, `tf_bot_selftest`, `tf_viewmodel_style_selftest`), `server/tf_loadout_test.cpp` | x | x | counts: after both, registry 35, catalogue 31 (Secondary 8), armoury 27; keep both list entries; re-count after the rebase |
| `TACTICAL_FORCE.md` | x | x | each adds its own section; the Serbu also edits the chamber and shotgun-set sections |
| `scripts/import-dev-assets.bat` | x | x | .8 adds a block after the Glock 18 block (+9, total 386), .9 after the M3 block (+6, total 392); both add a `call :skin` line (Beretta first); recount the header total after the rebase |
| `content/tactical-force/tactical-force-cs.fgd` (CRLF) | x | x | .8: armoury item 26, header, `weapon_elite` equip label; .9: a header comment and a `weapon_serbu` equip key; different lines |
| `README.md` | x | x | different paragraphs; keep both |
| `CLAUDE.md`, `.claude/agents/{product-owner,architect,developer}.md` | | x | the chamber and shotgun-set rule text (the three wiring blocks identical) |
| `content/tactical-force/{data/weapons,sprites,events}/` new files | own | own | |
| `plans/.../p15ca8-*`, `p15ca9-*` | own | own | P15ca.8 also commits this file |

**After both are merged (the human's request, once, by the coordinator):** check out `main` in the main checkout `D:\big-projects\hl` (gitlink = the P15ca.9 tag); only when the human's game is not running (never kill it), build the **real game** with `scripts\build-game.bat x64` into `D:\big-projects\hl\dist\x64`; put the two weapons' assets there per P15ca.8 Q4 (default: copy only the files the two PRs list, from a worktree `dist`; a full `import-dev-assets.bat` run in the main checkout would also re-copy every other pinned row, including the user-modified `fy_dust_c11.bsp`, so it needs the human's yes); a quiet smoke start (`scripts\smoke-map.bat`, `logcheck --quiet`); report the build log tail and the smoke result. The evidence of both tasks is captured before that, in the worktrees.

## P15ca.13: SIG P228 (architect, 2026-12-19)

The human asked directly on 2026-12-19 (decisions relayed by the coordinator): class `weapon_p228`, the CS 1.6 values, cost 2. Task folder `p15ca13-p228\` (description, architecture design). **Status: READY** (no blocker; the 8.2 test changes are counts and list memberships, approved in advance as relayed).

**Status 2026-12-19: DONE** by the developer: fork PR #284 merged, tag `tf-base-284`; the hl PR carries the gitlink bump, content, import script, README, this folder and the evidence. Own dist, SP and MP evidence, real-build smoke run (no Host_Error); the flash scale row `{ 48, 0.175 }` was needed (D18: measured 30 % larger than the USP / Glock 18 / Beretta M9 at class Pistol 0.20); the P228 ground row is the automatic start row (lies like the Beretta M9).

**Starting point:** hl `main` at `efaaca4` (gitlink `tf-base-283`), no open PR. Fork branch `tf/p15ca13-p228` from **`tf-base-283`**, expected tag **`tf-base-284`** (read the latest tag again before tagging); hl branch `features/p15ca13-p228` from `main`, PR base `main`. Own worktree and `dist`, the common procedure and evidence rules above. Commit this section with the hl PR.

**Key numbers:** weapon id 48, Secondary position 8, damage 32 / 0.8 / 4096, 0.15 s Semi, 13 + 1, new ammo `357sig` (tf_ammo **id 13**, `kFirstTFAmmoId` 16 -> 13, carry 52, box 13, new `ammo_357sig` entity), a new P228 brings 13 + 39, armoury item 28 (`Count` 27 -> 28), registry 35 -> 36, catalogue 31 -> 32 (Secondary 9), import total 392 -> 405 (one all-or-nothing block of 13 files, sounds pinned from `build_p228\sound\weapons\p228`).

Decisions taken for the human (defaults applied, for review; details in the design, section 0):

| # | Decision |
|---|---|
| D3 | Weapon id 48 (next free after the Serbu's 47). |
| D8 | .357 SIG is a new ammo type with id 13: the [16, 32) range is full in the test build; 13-15 were never HL ids; `MAX_AMMO_SLOTS` stays 32. |
| D9 | A new P228 brings 3 magazines (39) of reserve, as the Desert Eagle and Five-seveN; a loadout spawn fills to the CS limit 52. |
| D12 | 1.0 kg, 143.75 u/s in hand. |
| D14 | The P228 uses its own CS P228 HUD cell; the Beretta M9 keeps the same cell unchanged (one secondary at a time, so never side by side). |
| D15 / D16 | The human's prepared mono sounds from `build_p228\sound\weapons\p228` as pinned rows (no new env var); `p228_slidepull.wav` not installed (nothing plays it); `copy_sounds.py` never run. |
| D18 | Flash size measured beside the Glock 18 / USP; a `kWeaponScales` row only if about 10 % larger. Shell offsets start at the Beretta's. |
| D22 | The CS `ammo_357sig` equip key is left as written. |
| D23 | Two stray characters from P15ca.8 fixed in comment / doc lines of the import script and README. |

| File | Note |
|---|---|
| `game_shared/weapons/{tf_weapon_registry,tf_accuracy,tf_carry,tf_ballistics,tf_occlusion,tf_ammo}.cpp`, `tf_ammo.h`, `tf_armoury.{h,cpp}`, `item_info.h`, `tf_loadout_choice.cpp`, `server/weapons.cpp`, `armoury_entity.cpp`, `weapon_predicting_context.cpp`, `game_event_manager.{h,cpp}` | a row appended after the Beretta / Serbu rows |
| new `server/entities/ammo_357sig.{h,cpp}` | the `ammo_50ae` pattern |
| self-test files (as P15ca.8 plus the `tf_ammo` counts at `tf_weapons_selftest.cpp:657/659`) | counts and list memberships only |
| `scripts/import-dev-assets.bat`, `README.md`, the FGD (CRLF) | block after the Beretta block, `call :skin p228` after `serbu-shorty`; armoury 28, header, `weapon_p228` equip label |

## P15ca.14 - P15ca.17: killcam, spectator mode, team choice, end-of-match vote (architect, 2026-12-19)

The human asked directly on 2026-12-19 for four multiplayer features, one worktree each ("I only care about the final result, only ask me the necessary questions"). Task folders (description written by the architect, no product-owner pass, as P15ca.13): `p15ca14-killcam\`, `p15ca15-spectator-mode\`, `p15ca16-team-choice\`, `p15ca17-map-vote\`. Every default the architect chose is listed in each `description.txt` ("ARCHITECT DEFAULTS"; the human may override any).

**Status:** all four READY. The human approved the four designs and every default on 2026-12-19, and the P15ca.15 8.2 change (the Create server plan carries 7 settings instead of 6, `tf_spectate_mode` appended).

**Change 2026-12-19 (the human: "For kill cam, when a round end (last kill), every body in the server will watch it")**: P15ca.14 adds a **final killcam** (its `description.txt` F1 to F9, design 2.6): the player kill that ends a round (last player of a team, the VIP) or a TDM / FFA match (the limit) is replayed to every human; the round restart waits for it (`m_phaseEnd = max( today, FinalHoldUntil())` in `tf_team_round_mode.cpp`); at a match end the intermission starts as today and **P15ca.17's vote starts after it**: `tf_map_vote_server::Begin( now, holdUntil )`, `holdUntil` 0 until P15ca.14 is merged, then P15ca.17's rebase passes `tf_killcam_server::FinalHoldUntil()` and removes P15ca.14's interim intermission hold in `multiplay_gamerules.cpp` `Think`. The merge order is unchanged (P15ca.17 after P15ca.14). **The P15ca.17 developer (worktree already created) must add the `holdUntil` argument to its plan.**

**Starting point:** hl `main` at `5c52908` (gitlink `tf-base-284`). Each task: its own worktree and `dist`, fork branch from **`tf-base-284`**, hl branch from `main`; the common procedure and evidence rules at the top of this file. The four work in parallel; they merge one after the other in the order below (rebase on the previous tag before the fork PR; the tag is always "latest + 1" at merge time).

| # | Task | Worktree | hl branch | Fork branch (from `tf-base-284`) | Expected tag | hl PR base while stacked |
|---|---|---|---|---|---|---|
| 1 | P15ca.16 team choice | `D:\big-projects\hl-p15ca16` | `features/p15ca16-team-choice` | `tf/p15ca16-team-choice` | `tf-base-285` | `main` |
| 2 | P15ca.15 spectator mode | `D:\big-projects\hl-p15ca15` | `features/p15ca15-spectator-mode` | `tf/p15ca15-spectator-mode` | `tf-base-286` | `features/p15ca16-...` |
| 3 | P15ca.14 killcam | `D:\big-projects\hl-p15ca14` | `features/p15ca14-killcam` | `tf/p15ca14-killcam` | `tf-base-287` | `features/p15ca15-...` |
| 4 | P15ca.17 end-of-match vote | `D:\big-projects\hl-p15ca17` | `features/p15ca17-map-vote` | `tf/p15ca17-map-vote` | `tf-base-288` | `features/p15ca14-...` |

Why this order: .16 is the smallest and owns the first new Create server row; .15 adds the second row (rebase: keep both rows, final order Room name, Game play, Map, Team, A, B, Spectate, Bots, Bot difficulty, Players, Password; both set `kRowH` 48); .14 plugs into the spectator start (`tf_spectate_rules::StartDue( now, diedAt, holdUntil )`: the killcam passes its end time) and the view chain left by .15; .17 is independent of the others (new screen, intermission only) and may move to any position; .14 must stay after .15, .15 after .16. The coordinator decides a reorder.

| File | .16 | .15 | .14 | .17 | Conflict note |
|---|---|---|---|---|---|
| `menu/tf_create_server_menu.cpp` | x | x |   |   | two new rows; keep both, the order above, `kRowH` 48 (identical line) |
| `game_shared/tf_create_server.{h,cpp}`, `client/tf_create_server_selftest.cpp` |   | x |   |   | .15 only (Spectate enum, `GameForm.spectate`, the 7th setting); .17 only links `tf_create_server.cpp` into the server |
| `menu/tf_join_server_menu.cpp` | x |   |   |   | |
| `server/gamerules/tf_team_mode.{h,cpp}`, `game_shared/bot/tf_bot_quota.*`, `server/bot/tf_bot_manager.cpp` | x |   |   |   | |
| `server/player.{h,cpp}` |   | x | x |   | `PlayerDeathThink`: the killcam early return goes before the spectator start; `Spawn`: both stop calls; keep both |
| `server/client.cpp` |   | x | x | x | different functions (`UpdateClientData` .15; `StartFrame`, `SetupVisibility`, `AddToFullPack`, `ClientCommand` .14; `ClientDisconnect` one line each of .14 / .15 / .17) |
| `client/r_view.cpp` |   | x | x |   | `V_CalcRefdef` branch order: final killcam, intermission, killcam, spectator, camera, third person, first person |
| `client/entity.cpp`, `client/hud.{h,cpp}`, `client/hud_redraw.cpp`, HUD hide checks (`hud_crosshair`, `ammo`, `health`, `hud_minimap`, `hud_sniper_scope`, `hud_meter`) |   | x | x |   | keep both conditions |
| `client/events/base_game_event.cpp` |   | x |   |   | |
| `server/tf_occlusion.{h,cpp}`, `server/server_weapon_layer_impl.cpp`, `server/tf_player_melee.cpp` |   |   | x |   | |
| `server/gamerules/multiplay_gamerules.{h,cpp}` |   |   | x | x | .14: `PlayerKilled` (`OnMatchWinningKill`) and an interim intermission hold in `Think`; .17 (after .14): keeps the first, replaces the hold by `Begin( now, FinalHoldUntil())` |
| `server/gamerules/gamerules.cpp` |   |   |   | x | |
| `server/gamerules/tf_team_round_mode.cpp`, the freeze gate (`playermove.cpp` max speed, weapon fire gate where `tf_mode::RoundFrozen()` is read) |   |   | x |   | .14 final killcam: restart wait, alive viewers frozen |
| `server/user_messages.{h,cpp}`, `server/game.cpp` (cvars, dev commands) |   | x | x | x | append; keep all |
| `server/CMakeLists.txt`, `client/CMakeLists.txt`, `CMakeLists.txt` (menu sources) | x | x | x | x | append; keep all |
| `TACTICAL_FORCE.md`, hl `README.md` | x | x | x | x | own sections / paragraphs |
| new files (`tf_team_choice.*`, `tf_spectate_rules.*`, `tf_spectate.*`, `tf_killcam*.*`, `hud_killcam.cpp`, `hud_spectate.cpp`, `tf_map_vote*.*`, `menu/tf_vote_menu.cpp`, the four self-tests) | own | own | own | own | |
| `plans/.../p15ca1[4-7]-*/` | own | own | own | own | .16 (first to merge) also commits this file |

| Task | Specific evidence |
|---|---|
| P15ca.16 | Create server Team row (active Default / TDM, greyed FFA); host on the chosen team (`TFTEAM assign ... why=choice`) on a de_ map and in TDM; a second client from Join server with the other team; Join greyed for an FFA row; `jointeam` refused; fill-bot balance; `tf_test_teamchoice` |
| P15ca.15 | Spectate row (11 rows after the rebase, 1600x900 and 1280x1024); each setting in a bomb-defuse round with bots: first person with view model and a shot, chase, roam (Free look only), `tf_anti_wallhack_debug 2` from the watched eye, target-death switch, round restart; TDM / FFA no spectating; `tf_test_spectate` |
| P15ca.14 | TDM killcam frames (start, shot, kill) and banner, skip with Space, 7 s respawn; bomb defuse killcam then spectator (after the rebase); classic, FFA, second client, grenade and knife kills, the wall case (`TFKILLCAM build ... hidden=`), no killcam for suicide / fall / SP NPC; 16 players 5 minutes without overflow; final killcam: the round-winning kill seen by the alive host and a dead spectating second client, restart wait, one-client skip, a bomb-won round without it, the TDM match-winning kill before the intermission; `tf_test_killcam` incl. `final` / `finalnone` |
| P15ca.17 | After the rebase on P15ca.14: the vote starts after the match-winning final killcam (log times). Both vote stages and the Show stage (screenshots), TDM -> FFA by vote, Default -> Default, a second client voting (counts, tie rule), early close, Escape and `tf_vote_menu`, late joiner, bot-only skip, `tf_map_vote 0`; `tf_test_mapvote` |
