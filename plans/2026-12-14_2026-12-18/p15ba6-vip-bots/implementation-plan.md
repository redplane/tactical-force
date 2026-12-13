# P15ba.6 - Bots play VIP rounds: implementation plan

Developer, 2026-12-13. Design: `architecture-design.md` (READY; OQ-3.2 resolved). The human approved every requirement and design decision on 2026-12-13 and delegated the plan gate.

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15ba6-vip-bots` from tag `tf-base-216`, PR into `master`, tag `tf-base-217`.
- `hl`: `features/p15ba6-vip-bots` from `main`: gitlink `game/primext` -> `tf-base-217`, this plan + evidence, `features.md` status of the six P15ba rows (done).

## Changes (fork, all CRLF)
- `game_shared/bot/tf_bot_types.h`: `Role::VipEscape` appended; `MissionFacts` gets `vipRound`, `vipEnt`, `vipAlive` (default member initialisers: every six-value initialiser stays valid).
- `game_shared/bot/tf_bot_vip.{h,cpp}` (new, pure): `VipSelf`, `VipOrder`, `DecideVip`, `RoleName` (the role log table moves here), constants `kVipEscortFar` 500, `kVipStillTime` 3, `kVipFightDesire` 80, `kVipHuntMemory` 20.
- `game_shared/bot/tf_bot_combat.{h,cpp}`: `TargetInfo::isVip` (double score like the C4 carrier), `kClassShield = 10`, `WeaponUsable( kClassShield, ... )` false.
- `server/gamerules/tf_vip_mode.cpp`: `GetMissionFacts` fills the three VIP facts (`hasMission` stays false).
- `server/bot/tf_bot_map.{h,cpp}`: `VipZoneNodes`, `NearestVipZoneNode`, `InVipZone`, `VipZoneCentre` (goal nodes in a zone box grown by 32 u; else the node nearest the zone centre in the largest connected part; computed on first use per map; log `TFBOT vip-zone nodes=<n> source=goal|nearest|none`).
- `server/bot/tf_bot_mission_run.cpp` + `tf_bot.h`: `VipMissionStep` (facts -> `DecideVip` -> tasks, role log, Rebel sighting memory), `VipMoveStep` (VIP / guard to the zone node, escort to the VIP or along the route), `MissionStep` calls it before the "no bomb sites" return.
- `server/bot/tf_bot_brain.cpp`: `TargetInfo.isVip` from `ITfGameMode::VipIndex()`; `VipEscape` counts as a mission role (no noise hunts).
- `server/bot/tf_bot_perception.cpp`, `tf_bot_ammo.cpp`: the bot VIP never looks for ground weapons and never rolls the low-ammo pickup.
- `server/tf_vip_test.cpp` (test build): `tf_test_vip zonenodes`, `tf_test_vip botvip`.
- `client/tf_bot_selftest.cpp` (test build): `TestBotVipDecide`, `TestBotVipTarget`, `TestBotShieldNeverUsable`.
- `TACTICAL_FORCE.md`: Bots, VIP rounds.
- No FGD, no loadout row, no new weapon, no data file, no new cvar, no environment variable. No database.

## Tests
New self-tests (above): every branch of `DecideVip`, the VIP target score, the shield never usable in every combination, `RoleName`. Existing tests touched: none (the new fields have defaults).
Evidence per design 6.4 (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, 1600x900): items 1 to 7; extracts and cfgs in `evidence/`.

## Result (implemented 2026-12-13)
Fork PR `redplane/PrimeXT` #218, tag `tf-base-217`. x64 test and real builds clean. Evidence (`evidence/*.cfg` run scripts, `extract-*.txt` log extracts; screenshots under `.tools/shots/p15ba6`, not committed; `TF_EXPECT_KIND`, `TF_LOADOUT_DIR=.tools/loadout/p15ba6`, `TF_NO_MOUSE=1`, 1600x900):
1. Self-tests: all 29 suites 0 failed; `tf_bot_selftest` 443 passed (33 new `vip` / `shield` checks, `extract-selftest-vip.txt`, `selftests-summary.txt`).
2. as_oilrig MP, `tf_bot_quota 8`, `mp_roundtime 4`: `TFBOT vip-zone nodes=1 source=goal list=[ 82 ]`; three bot VIPs escaped on their own (`TFVIP escaped` round 2 at 127.9 s, round 3 at 119.4 s, round 4 at 87.9 s, `why=vip-escaped`), `extract-bots-rounds.txt`; roles `vip-escape`, `escort` (goal vip / vip-route), `guard` (goal zone), `hunt` (`extract-bots-roles.txt`); the route is 9222 u long, 60 nodes (`extract-route.txt`); a Rebel picked the VIP at 501 u over a Special Force bot at 306 u (`TFBOT target ... nearest-other=306`, `extract-target.txt`).
3. 522 `botvip` samples: the bot VIP always holds `weapon_deagle`, never the shield, never FAIL; `TFVIP pickup refused ... weaponbox`; `tf_test_vip banbot`: 7 living non-VIP bots, 0 banned weapons.
4. A human VIP (real-build run, `extract-real-mp.txt`): Special Force bots `escort` and then `guard` the zone when he stands still.
5. Waypoint file renamed away (`extract-nowp.txt`): `TFBOT nav=none`, `TFBOT vip-zone nodes=0 source=none (no waypoints)`, 6 bots join and fight, no crash.
6. Regression: de_dust2_cz bomb round (carry / escort / defend / fetch / hunt lines as before, `extract-dust2.txt`), fy_dust_c11 team round (no mission lines, `extract-fy.txt`).
7. Real build: MP as_oilrig with 8 bots, 3 rounds, no `Host_Error` (`extract-real-mp.txt`); SP as_oilrig: `mode=classic`, no VIP, no bot (`extract-real-sp.txt`).
Screenshots (verified, not committed): the bot VIP from the front with the shield on his back, Armor 200 % on the HUD, a Special Force escort beside him.

## Deviations from the design (all behaviour tuning found by the evidence)
- `VipMissionStep` takes the facts as a third argument (`( pl, now, f )`).
- A duel with several enemies swaps the target, so "runs on after a long duel" (`kVipDuelTime` 5 s, desire `kVipRunOnDesire` 92, `VipSelf::duelLong`) is clocked per fight (first enemy near until 2 s without any), not per target; without it a bot VIP stood 3 minutes in a fight with armour soaking the hits.
- The route escort is not held back when it is ahead of the VIP (a first version stood still in a corridor and blocked him); escorts walk on to the zone node.
- A Rebel's hunt goal is where it last SAW the VIP (its own sighting, 20 s memory); heard shots and hits carry no entity, so they cannot be tied to the VIP; the usual nearest-known-enemy hunt covers the rest. A Rebel's `m_role` is `Hunt` only while that sighting is fresh.
- Several zones: the nearest zone node is by straight distance, not graph distance (as_oilrig has one).
- Added `TFBOT target ...` (VIP chosen with others in view) and `tf_test_vip node|route` for the evidence.
- Known: the CZ lift (`func_door` + `func_button`) is not used by the graph (P14b: no lift support); the route avoids it. At the default `mp_roundtime` 2.5 min the long route (9222 u) is barely walkable: the escape needs about 90 to 130 s of walking, so a lost fight or a jam costs the round.
