# P15bi.1 implementation plan

Follows `architecture-design.md` (READY) without deviation. Approved in advance by the main session on the human's authorization (2026-12-15).

## Changes
Fork `redplane/PrimeXT`, branch `tf/p15bi1-round-armoury-fy` from tf-base-243; tag the next free tf-base at merge.
- `server/gamerules/tf_mode.cpp`: `Cmd_TestRound_f` rewritten (taker, AK-47 take, owned Primary slot with restore, refusal, second-taker, VIP, ban, `TFROUNDTEST` lines), helpers `RoundTestTaker`, `RoundTestClearSlot`, `RoundTestRestore`; new `tf_dev_armouries`. All inside `#ifdef TF_DEV_TESTS`.
- `server/entities/armoury_entity.h`: const getters `Item`, `Count`, `Home`.
- `server/entities/armoury_entity.cpp`: ` ent=` appended to the take log, `TFARMOURY reset` log in `ResetForRound`, header comment.
- `TACTICAL_FORCE.md`: armoury section (reset on every map kind, the fy_ spawn situation, the test premise, `tf_dev_armouries`, log lines).
- hl: this plan with a Result section, `evidence/`, the `game/primext` gitlink bump, F15bi.1 done in `features.md`.
No FGD, catalogue, ballistics, back / ground data, asset, version or engine change. No gameplay change.

## Tests
`tf_test_round` (existing, rewritten, section 6.3 of the design, confirmed by Q2): cases 1-13 as in design 3.1. Run on de_dust2_cz, fy_dust_c11 (twice), as_oilrig, SP fy_dust_c11, plus the evidence runs 7.1-7.7 of the design (tf-base-241 check, unfixed-build isolation, in-game bots round reset, suites, real-build smoke). aim_ / cs_ maps are not installed: skipped and stated, with the `tf_dev_melee_only 1` substitute.
## Existing tests touched
Only `tf_test_round` (decided). Others re-run unchanged.
## Database / env vars
None.

## Result (implemented 2026-12-15 / 16)
PrimeXT PR #246 (`tf/p15bi1-round-armoury-fy`, merged), tag **tf-base-245** (master had moved to tf-base-244 / #245 during the work: merged in, test build rebuilt and the matrix below re-run on the merged build). Evidence in `evidence/` (cfgs in `evidence/cfg/`; test build `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch folder, `TF_NO_MOUSE=1`, `developer 2`, run through `scriptsun.bat`).

**Root cause (AC3): the test was wrong, the game is right.** `tf_test_round` assumed player 1's Primary slot is free. On fy_dust_c11 every spawn stands 32 u from an armoury row; the host takes a Primary in his first frame (`TFARMOURY take item=7 weapon=weapon_auga1 player=Player`), the test's AWP armoury is then refused (`TFARMOURY refused item=10 ... reason=refuse-slot-full count=1`), stays visible and solid, and the reset does not count it. No game change was needed or made. The knife-only spawn is not the cause. A second latent premise fault (the AWP is banned for a non-VIP on as_ maps, player 1 may be the VIP) is fixed too.

**tf-base-241 check (AC4, `run71_b241_run*.txt`):** the build before P15be.1, fy_dust_c11 elimination, 3 runs: the same 2 FAIL each time ("taking the armoury hides it", "the reset reports a taken armoury"), 6 passed 2 failed, with the host's AUG A1 take and the `refuse-slot-full` line. **Not a regression of P15be.1.** On tf-base-243 (unfixed): fy_dust_c11 the same 2 FAIL (`run72a_b243_fy.txt`); de_dust2_cz plain 8/0, then after `give weapon_m4a1` and after `give weapon_ak47` the same 2 FAIL with `refuse-slot-full` (`run72b_b243_de.txt`): the cause is the taker's Primary, not the map or mode. (The spawn is the same every run, so "random spawn" did not vary.)

**Fixed build, merged with tf-base-244 (AC5, AC6):** `tf_test_round` 0 failures everywhere:
- de_dust2_cz (bomb-defuse) 11/0 plain, after `give weapon_m4a1`, after `give weapon_ak47` (premise line shows the slot cleared and restored), and with `tf_dev_melee_only 1`.
- fy_dust_c11 (elimination) 11/0 twice in a row, both with `primary-before=1 [weapon_auga1 ]` (the restore works).
- as_oilrig (VIP mode) 12/0 with no VIP (the VIP case SKIPs, the ban case runs), and with `tf_test_vip pick`: host as VIP (taker is a bot) 13/0 and a bot as VIP 13/0, skipped=0: the VIP-refusal (`TFVIP pickup refused`) and ban (`TFVIP ban refused ... weapon_awp`) cases run.
- SP fy_dust_c11 (`TFGAMERULES rules=singleplay`): 10/0 (second-taker, VIP and ban cases SKIP with reasons); `tf_dev_armouries` before it shows the host's spawn take (`ent=50`) as shown=0 (`run74_sp_merged.txt`).
- **aim_ / cs_: skipped, no such map is installed.** Labelled substitute (not an aim_ run): de_dust2_cz with `tf_dev_melee_only 1`, 11/0.

**In-game round reset with bots (AC2, AC8, `run75_rounds_merged.txt`, `round2_armoury_rows.jpg`):** fy_dust_c11 elimination, 4 bots: the host takes ent=93 at spawn (AUG A1), two bots take ent=53 and ent=95; `tf_dev_armouries` round 1: those three `shown=0`; `tf_dev_round_restart` -> `TFROUND restart ... armouries=3`, `TFARMOURY reset ent=93 ... taken=1`; round 2: all three `shown=1` at their home; the host takes ent=98 in round 2 -> `armouries=1`, `reset ent=98 taken=1`, back in round 3. A taken item is back at the next round on fy_ maps.

**Suites (merged build), 0 failures:** tf_intermission_selftest 12, tf_test_intermission 7 (MP) / 5 (TDM), tf_occlusion_selftest 54, tf_mode_selftest 179, tf_locked_rules_selftest 37, tf_test_ffa 39, tf_bot_selftest 964, tf_weapons_selftest 1192, tf_test_tdm 11. `tf_test_loadout` melee-map-full / respawn / pickup / change / bot / off all ok in MP (de_dust2_cz and fy_dust_c11) and SP (AC7). The P15as.5 cfg's later `tf_test_melee dslasharmour` / `botreport` stages print FAIL, identically on tf-base-243 (`run76_loadout_mp_base243.txt`): pre-existing, not part of this task.

**Real-build smoke (AC8, `run77_*`, `TFBUILD kind=game`, `TF_EXPECT_KIND=game`):** MP fy_dust_c11 elimination, 4 bots, `mp_roundtime 1`: 4 rounds, takes with `ent=`, `TFROUND restart ... armouries=3 / 2 / 1`, 62 `TFARMOURY reset` lines, no `Host_Error`, no crash; SP fy_dust_c11 loads (`rules=singleplay`).

**Observation, not changed (follow-up candidate):** on fy_dust_c11 the armouries settle during round 1 about 33 u below their map origin (`home z -47`, `at z -80`; SP and MP), so the first reset counts almost every item as `moved=1` (threshold 4 u) and puts it back at its map origin (`TFARMOURY reset ... taken=0 moved=1`); from then on items rest at the map origin. Items are not lost or duplicated and the take / reset rules hold; whether the round-1 settle position or the map origin is the intended resting place was not decided here.

**Limits:** the dist copy of fy_dust_c11 and the weapon assets not importable from Downloads were copied from the human's dist (read only) into the worktree dist; no coverage tool exists for this C++ project.
