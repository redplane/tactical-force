# P15cm.7b evidence (2026-12-27)

Own worktree, fork cloned inside it, own `dist\x64`, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`. Natural play as P15cm.7: a listen server, 10 bots (5 v 5), no staging, the host a Rebel killed every 12 s (`evidence/st_rounds.cfg`), the product clock (5:00 for a hostage round), `evidence/run_rounds.sh` (several instances at a time), tables `evidence/tables7b.py` -> `evidence/tables-final.md`, per-round reach `evidence/reach.py` -> `evidence/reach.md`. A listen match ends after 5 round wins and the vote then picks the next map, so a run counts the rounds of its own mode; rounds that started with fewer than 10 players (the warm-up) are not counted. Builds:

- **before** = `tf-base-401` (P15cm.7, test build).
- **h46** = H46 + H47 only (the build before H48 was added; the human added H48 while the runs were going).
- **m1** = H46 without the run-past of far enemies (`tf_dev_bot_early_fetch 1`, an experiment).
- **after** = the shipped build: H46 + H47 + H48.

## 1. Hostage rescue, 5:00 clock (completed rounds, 2 to 4 runs per row)

| Map | Build | Completed rounds | **Rescue wins** | SF win by elimination | Rebel win by elimination | Clock run-out | Hostages rescued by bots (single) | Rounds with a hostage rescued |
|---|---|---|---|---|---|---|---|---|
| cs_office | before | 21 | **0** | 11 | 3 | 7 | 5 | 3 |
| cs_office | h46 | 27 | **0** | 10 | 5 | 12 | 1 | 1 |
| cs_office | m1 | 14 | **0** | 5 | 3 | 6 | 2 | 1 |
| cs_office | **after (H46+H47+H48)** | 18 | **0** | 6 | 2 | 10 | 5 | 3 |
| cs_italy | before | 17 | **0** | 4 | 8 | 5 | 2 | 1 |
| cs_italy | h46 | 27 | **0** | 8 | 16 | 3 | 1 | 1 |
| cs_italy | m1 | 15 | **0** | 5 | 9 | 1 | 0 | 0 |
| cs_italy | **after (H46+H47+H48)** | 15 | **0** | 6 | 7 | 2 | 0 | 0 |

(Full table with plans, pushes and early-fetch lines: `evidence/tables-final.md`; reach: `evidence/reach.md`.)

**Result, honestly: 0 rescue wins in every setting, in 154 counted rounds over all builds.** None of the three changes produced a rescue win.

- The Special Force bots already reach and call hostages in most rounds before the change (an SF bot made a hostage follow in 30 of 38 `before` rounds) and lead them out in the same rounds; so the early fetch has little to add. What stops the rescue is after the call: the escort of 8000 u and more (`TFBOTH lead ... path=8251`), followers that wait with `no-route` and a leader that goes `lead-back` with lag 550 u, and the fights.
- **H46 alone (h46 rows) looks worse than before** on partial rescues: hostages rescued by bots 7 in 38 rounds (before) against 2 in 54 (h46), the Rebels' elimination wins 3 of 21 -> 5 of 27 on cs_office and 8 of 17 -> 16 of 27 on cs_italy. The sample is small and the statistic noisy, but the difference in hostages rescued is larger than chance would give. The run-past is not the cause: the `m1` build (no run-past) was not better (2 in 29). The probable cause is that the P15cm.7 plan, which starts at once and makes the distractors cover the approach, is replaced by bots that arrive one by one; this was not isolated further.
- **With H48 (after rows) the partial rescues come back** (5 hostages in 33 rounds, as before's 7 in 38), and cs_office Rebel eliminations of the Special Force fall to 2 of 18; the rounds ended by the clock rose to 10 of 18 (the Rebels' SMGs and shotguns no longer kill the Special Force bots at range, nobody wins the round fast). The Rebel bot's loadout is the biggest effect seen in these runs, but still no rescue win. H48 changes the numbers of every row measured after it, so `after` is not comparable with `before` for H46 alone.
- Early-fetch lines (`extracts/flank-lines.txt`): the early fetch ended because a Rebel was seen in a hostage room (`why=held`) at 30 to 45 s in most cs_office rounds and at the window's end (`why=window`, 45 s) on cs_italy, whose hostage rooms are far from the spawn; the P15cm.7 plan was then made for the remaining bots (cs_office flank x10, waves x8; cs_italy waves x9).
- Screenshot looked at: `evidence/shots/early-fetch-sf-bots-on-stairs-italy.jpg` (cs_italy, round clock 03:56: Special Force bots running in single file down the cellar stairs toward the hostages, 4 hostages alive, 0 rescued). **No natural rescue was captured: none of the counted rounds ended with a full rescue; the few single rescues happened in rounds without a camera.**

## 2. Bomb retake (de_ maps, 8 runs per build)

| Build | Completed rounds | Rounds with a planted bomb | Defused | Exploded | Other |
|---|---|---|---|---|---|
| before (`tf-base-401`) | 63 | 12 | 1 | 8 | 3 |
| after (H47; the shipped H48 does not touch de_ rounds, measured as `h46`) | 62 | 15 | 2 | 11 | 2 |

`TFBOTFLANK skip objective=bomb why=flank-too-slow` fired 5 times (`de_cbble` 2, `de_dust2` 2, `de_inferno` 1) and the round then went straight to the P15o defuse; plans made: flank x8, waves x3 against flank x7 before. **The defuse count (1 -> 2 of 12 and 15 planted) is too small to say anything; the planted-bomb rounds are rare in natural play (about one in four) and the bots defuse about one in ten**: the retake itself, not only the flank, is the weak part. No claim of improvement is made.

## 3. H48: the live check (test build, `tf_test_vip banspawn` / `banpickup`, host a Rebel)

`extracts/h48-hostage-round.txt` (cs_office, mode=hostage-rescue): the Rebel's loadout `ak47, glock18, knife, m61, flashbang` spawns as `glock18, knife` (`TFLOADOUT hostage-ban ... weapon_ak47 / weapon_m61 / weapon_flashbang`, `banspawn: ok holds=weapon_glock18,weapon_knife`); pick-ups: AK-47, M4A1, M61 and the AK-47 from an armoury are refused (`TFLOADOUT hostage-ban refused ... via=pickup`, `taken=0`), the MP5 and the M3 are taken (`taken=1`). `extracts/h48-de-dust2.txt` (de_dust2, mode=bomb-defuse): the same loadout is kept whole (`holds=weapon_ak47,weapon_glock18,weapon_knife,weapon_m61,weapon_flashbang`) and every pick-up is taken: unchanged. Screenshots looked at: `shots/h48-hostage-round-rebel-ak47-grenades-refused.jpg` (cs_office: the three chat lines "Rebels may not carry this in a hostage round: AK-47 / M61 / Flashbang", the Glock in hand, only 9 mm ammo, clock 04:16) and `shots/h48-de-dust2-same-loadout-unchanged.jpg` (de_dust2: the same loadout; the grenade and 7.62 ammo columns in the HUD). Not run live: single-player (the rule is the mode object's hook, the same in SP and MP; covered by the self-test of the rule only) and the Ghost-match combination (not run).

## 4. Self-tests (test build, `extracts/selftests.txt`)

`tf_bot_selftest` 1943 (1930 + 13 new: `TestEarlyFetch`, `TestFlankArrivesInTime`), `tf_hostage_selftest` 255 (250 + 5: `TestHostageBan`, every registry weapon), `tf_killmark_selftest` 84, `tf_nav_selftest` 338, `tf_navmesh_selftest` 233 (with `TestNavSourcePriority`), `tf_mode_selftest` 270, `tf_npc_selftest` 372, `tf_ghost_selftest` 125, `tf_zombie_selftest` 263, `tf_bomb_selftest` 341, `tf_create_server_selftest` 144: all 0 failed. No existing test was changed.

## 5. Real build

`scripts\build-game.bat x64` (kind game) and `scripts\smoke-map.bat cs_office 60`: `logcheck: engine log OK (0 warnings)` (`extracts/smoke-real.txt`).

## Failed / skipped / deviations

- 0 rescue wins; H46 alone did not help and looks harmful on partial rescues (above): **a human decision is needed whether to keep H46** (see the PR). It was shipped as decided.
- Several runs stalled (the known listen-server stall at a round change) and were killed; their completed rounds are used (counts are completed rounds only).
- The bomb numbers are from the build before H48 (`h46`); H48 only affects hostage rounds.
- H46 design choices (all the team goes, no separate party; the plan only when a Rebel is seen in a hostage room) are mine, stated in the plan.
- Single-player live check of H48 not run.
