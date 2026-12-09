# P15as.5 implementation plan: fy_ and aim_ maps give only the melee weapon

Design: `architecture-design.md` (READY). Human approval delegated ("I only care about the final result"): implemented without a stop.

## Changes

Fork `redplane/PrimeXT`, branch `tf/p15as5-melee-only-maps` from `tf-base-183`, tag `tf-base-184`:
- `game_shared/weapons/tf_map_loadout.{h,cpp}` (new, both DLLs, globbed by CMake): `RuleForMap`, `Override`, `SlotGiven`, `Apply`, `BotItemGiven`, `RuleName`.
- `server/tf_loadout_server.{h,cpp}`: `CurrentMapRule()` (name rule, then the test-build cvar `tf_dev_melee_only`; one `TFLOADOUT map-rule` line per map), `Equip` applies the rule after `FillDefaultMelee`, `map-rule=` on the equip line, `RegisterDevCvar()` (test build).
- `server/player.cpp` (`TF_GiveDefaultLoadout`): a bot gets only melee items on a melee-only map. `server/bot/tf_bot_loadout_run.cpp` (`GiveRolledPrimary`): nothing given, `TFBOT loadout ... skipped why=melee-only-map`.
- Tests (test build): `client/tf_loadout_selftest.cpp` `TestMapRule`; `server/tf_loadout_test.cpp` stages `melee-map-full`, `-respawn`, `-pickup`, `-change`, `-round-setup`, `-round-report`, `-bot`, `-off`, `full-map`, `clear-armoury` (evidence helper); `server/tf_melee_test.cpp` stage `dslasharmour` (the armour check asked for P15as.4's 441-damage question).
- `TACTICAL_FORCE.md`: section "fy_ and aim_ maps give only the melee weapon (P15as.5)".

hl `features/p15as5-melee-only-maps` from `main` (f4d6bac): gitlink bump to `tf-base-184`, `CLAUDE.md` and the three agent wiring blocks (identical text from design section 6), this plan, the evidence.

No FGD change (no weapon added), no back-weapon or ground rows, no database, no environment variable (the cvar `tf_dev_melee_only` is a test-build console variable). No existing test changes (the P15aq / P15as.3 stages `bot`, `knife-bot` and the full-loadout stages assume a non-prefixed map; their evidence runs use `de_dust2_cz`).

## Test cases
- `TestMapRule` (client self-test): prefixes, letter case, near misses, paths and `.bsp`, empty and null name; `Override` for -1, 2, -5, 0, 1; `SlotGiven`, `Apply` (full, melee-only, empty); `BotItemGiven`; `RuleName` incl. out of range.
- `tf_test_loadout` stages above, SP and MP; bomb-defuse round and bot stages MP.
- Evidence: SP and MP on `fy_dust_c11`, bomb-defuse round with `tf_dev_melee_only 1` on `de_dust2_cz`, `de_dust2_cz` full loadout in the same run, a real-build MP smoke on `fy_dust_c11` with bots, a bot-vs-human knife fight, an armour check.

## Extra checks asked by the caller
1. Real-build MP smoke with bots on an fy_ map: bots spawn knife-only and slash (hits and damage reported).
2. The P15as.4 duel's 441 damage: investigate `p15as4-bot-knife-slash/evidence/log-func-mp.txt`; one run with armour on.

## Results (evidence in `evidence/`)
- Self-tests (test build, all 23 `tf_*_selftest`): 0 failures; `tf_loadout_selftest` 203 passed (TestMapRule new).
- `tf_test_loadout` stages ok in SP (`log-func-sp.txt`) and MP (`log-func-mp.txt`, `log-mpbomb.txt`: bomb-defuse round re-equip with `tf_dev_melee_only 1`, the C4 carrier keeps the C4, bots skip the primary); `de_dust2_cz` (auto) full loadout in the same runs.
- Real build: `real-build-mp-smoke.txt` (fy_dust_c11, 2 bots: all spawn knife-only; 7 slashes: 4 bot-on-human of 49 (100->51->2->-47), 3 bot-on-bot of 35), `real-build-sp-smoke.txt` (knife-only on fy_dust_c11, then full loadout on de_dust2_cz); no Host_Error.
- Check 2 (P15as.4's 441 damage): not a bug. `tf_test_melee botduel` deliberately sets both players to 400 health, armour 0 (`tf_melee_test.cpp`); 9 x 49 = 441 > 400 and the log shows hp=400->351->...->8->-41. Real players have 100. With armour (`dslasharmour`): 49 on armour 0 (health -49), 9 health + 19.6 armour on armour 100, 9 health + 19.6 armour on armour 30 (armour 10.4 left), human on bot 35 -> 7 health + 14 armour. Armour soaks the slash as it does a bullet.
- `log-func-mp-run1.txt`: first MP run, `botreport` failed once with "gaps under the cycle 1" (a timing flake of the P15as.4 duel check; the second run, `log-func-mp.txt`, passes with 0 gaps). Not caused by this task.
- Found, pre-existing (reproduced on the unmodified `tf-base-183` build): an MP listen-server map change from `fy_dust_c11` to `de_dust2_cz` crashes the game (access violation while the server loads the new map); the reverse and SP work. Not fixed here (outside scope).
