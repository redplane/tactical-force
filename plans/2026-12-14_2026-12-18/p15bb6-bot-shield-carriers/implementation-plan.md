# P15bb.6 implementation plan: bots carry and use the ballistic shield

Task: `description.txt` (AC1-AC6) + `architecture-design.md` (D1-D8, approved by the human 2026-12-14, including D2: Classic and FreeForAll share one server-wide count of 1 or 2).
Context: `../p15bb-bot-aim-reaction-shields/goal.md`, the P15bb section of `../features.md`, "Implementation result" of P15bb.1 / 1a / 2 / 3 / 3a / 4
(tf-base-223 / 224 / 225 / 226 / 227 / 228). Plan approval delegated by the human to the main session.

## 1. Branches, worktree, PR flow

- Worktree of `hl`: `D:\big-projects\hl-wt\p15bb6`, branch `features/p15bb6-bot-shield-carriers` from the latest `origin/main` at start (checked 2026-12-15: `5371780`, PR #263, P15bb.4).
  Own `dist` (`scripts\build-engine.bat x64`, `scripts\build-game.bat x64 test`, later `scripts\build-game.bat x64`); never the user's `dist\x64`, never kill the user's game.
- Fork `redplane/PrimeXT` (submodule `game/primext` of the worktree): branch `tf/p15bb6-bot-shield-carriers` from the **latest tf-base tag on the remote at start** (`tf-base-228` today).
  P15bb.5 is being built in parallel and takes `tf-base-229`: before tagging I re-check the remote tags, rebase onto `master` if P15bb.5 merged (the two touch `server/bot/tf_bot_manager.cpp`,
  `tf_bot_mission_run.cpp` and both CMakeLists: expect trivial conflicts), and take the next free number (230 expected). PR into `master`, merge (merge commit), tag, then the `hl` PR:
  gitlink bump, this plan with an "Implementation result", evidence extracts, the `features.md` row (F15bb.6 done). I may merge my own PRs once tests pass.
- Commit trailer `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`; PR bodies end with the Claude Code line. No engine or mainui edit, no `description.txt` edit.
- Every evidence and smoke run: `TF_LOADOUT_DIR=<worktree>\.tools\loadout` (scratch), `scripts\run.bat` (1600x900), `TF_EXPECT_KIND=test` for test builds, the agent opt-out of mouse capture
  and focus steal, `+maxplayers 10` (12 where more bots are needed).
- SP / MP: bots and the team-round modes are multiplayer only (the agreed parity exception); SP NPCs and `CHalfLifeRules` are untouched; the real-build run also loads SP fy_dust_c11.

## 2. Changes (under `game/primext/` in the fork)

Facts checked in the code (so the design's open order question is closed): `GiveBotKit` (`server/bot/tf_bot_manager.cpp` l. 54) is called from `OnRoundStart` (after the respawns and the C4 give,
per its header comment), from `OnBotSpawn` (respawn modes, late joiners) and from `Add` (a bot added while alive). `GiveRolledPrimary` (`tf_bot_loadout_run.cpp` l. 53) already skips the VIP and
melee-only maps and strips the HUD-slot-1 items without a drop. So the carrier pick in `OnRoundStart` runs after the C4 holder is known; no D3 fallback is expected.

New, pure (`game_shared/bot/`, built into both DLLs):
1. `tf_bot_shieldcarry.h`, `tf_bot_shieldcarry.cpp`: exactly design 3.1: `ShieldMapRule`, `ShieldBotsAllowed`, `ShieldCountRoll`, `ShieldCountPerRound`, `CarrierCand`, `PickCarriers`
   (uniform pick without repeat among the eligible: alive, not kicking, not VIP, not C4 carrier; rolls consumed in order; NaN roll -> 0), `SpawnTakesShield`, `ShieldPickupIn`, `MayPickUpShield`.
2. `game_shared/bot/tf_bot_mission.h/.cpp`, `tf_bot_goals.cpp`: role inputs gain the trailing `bool shieldCarrier = false`; with it, Rebel never Guard / Cover / Defend (Rush to the plan site or
   Escort of the C4 carrier), Special Force never Defend / Camp (Hunt / Search, after a plant the move to the site). With false every existing result is unchanged.

Server:
3. `server/bot/tf_bot_manager.h/.cpp`: `g_shieldCount[3]` (index 0 = no-team group), `g_shieldCountMap`, `AssignShieldCarriers()` (round modes: draw per team, pick, mark, called in `OnRoundStart`
   before the kit loop), the spawn rule in `OnBotSpawn` and `Add` (respawn modes: count drawn once per map at the first kit after `LevelStart`; Classic / FreeForAll use the single group 0),
   `LivingBotCarriers( team )`; `GiveBotKit` takes the carrier branch (`GiveShieldKit` instead of `GiveRolledPrimary`; non-carriers keep the rolled primary, which strips a shield left from the
   previous round). Test build: the `tf_dev_bot_shieldcount` override (-1 random, 0 none, 1, 2). Logs of design 3.4 in both builds.
4. `server/bot/tf_bot.h`, `tf_bot_loadout_run.cpp`: `GiveShieldKit( pl, why )` (strip slot 1 without a drop like `GiveRolledPrimary`, give `weapon_ballisticshield`, keep USP and knife, select it),
   `ShieldCarrier()` / `SetShieldCarrier()`; `ResetLife` clears it; pick-up sets it.
5. `server/bot/tf_bot_perception.cpp`, `tf_bot_brain.cpp`: the separate shield scan (600 u, the weapon scan's visibility test, not gated by `tf_bot_pickup_weapons`) filling `pc.item` with
   `weaponClass = kClassShield` when `MayPickUpShield`; `BrainDecide` accepts it for `PickupItem`. `BotMayCarry( Shield )` and `WeaponUsable( shield )` stay false.
6. `server/bot/tf_bot_mission_run.cpp`: passes `shieldCarrier` to the role decisions; the carrier's hunt re-arm every 2 s instead of 4 s (D6).
7. `server/CMakeLists.txt`, `client/CMakeLists.txt`: the new files.

Test build only (`#ifdef TF_DEV_TESTS`):
8. `server/bot/tf_bot_shieldcarry_test.cpp` (new): `tf_test_botshieldcarry count | rounds <n> | spawn | pickup <bot#> | push <bot#> <enemy#> | banned | melee`
   (`TFBOTSHIELDCARRYTEST stage=<s> ... ok|FAIL`, design 5.2) and the `tf_dev_bot_shieldcount` cvar.
9. `client/tf_bot_selftest.cpp`: the new tests of 3 below, appended and registered. No existing test edited.
10. `TACTICAL_FORCE.md`: "Bot shield carriers (P15bb.6)": D1-D7 and the shared no-team count; the P15ba.6 / P15ba.8 sentences "no other bot gets a shield (OQ-8.6)" replaced (the human reversed it
    outside as_ maps on 2026-12-14).

Not changed: no new weapon (no FGD, loadout, back, ground, ballistics or as_ ban row: the shield already has them), no `tf_version.h`, no DB, no environment variable, no real-game cvar, no
description.txt. The `kBannedPrimaries` list is unchanged.

## 3. Test cases

Self-tests (`client/tf_bot_selftest.cpp`, all new, appended):
- `TestBotShieldAllowed`: MeleeOnly -> false (with and without a VIP round); VIP round on Normal -> false; Normal, no VIP round -> true.
- `TestBotShieldCount`: roll 0 and 0.49 -> 1; 0.5 and 0.999 -> 2; NaN -> 1; `ShieldCountPerRound` true for round modes, false for respawn modes.
- `TestBotShieldPick`: count 2 of 5 eligible -> 2 distinct entities, different rolls give different picks, the same rolls the same pick; count 2 with 1 eligible -> 1; count 2 with 0 -> 0;
  count 0 -> 0; the VIP, a C4 carrier, a dead and a kicking bot are never picked; a count above `n` never writes past `out`; a NaN roll is safe.
- `TestBotShieldSpawnRule`: 0 and 1 living carriers with count 2 -> take; 2 -> no; 0 with count 1 -> take; 1 with count 1 -> no; count 0 -> no.
- `TestBotShieldPickup`: each gate off one at a time (not allowed, item not a shield, primary not free, enemy seen, VIP, banned, carriers >= count) -> false; all pass -> true.
- `TestBotShieldRoles`: with `shieldCarrier` a Rebel is never Guard / Cover / Defend and a Special Force bot never Defend / Camp, over every plan input; with false the result equals today's.
- Existing `TestBotShieldNeverUsable` and the mission role tests pass unchanged (`BotMayCarry( Shield )` false, role inputs default false).
- Branch coverage of the new pure files: every `if` / `switch` case above is hit.

Server stages (`tf_test_botshieldcarry`, test build, each prints `ok` or `FAIL`):
`count` (carriers per team = min( count, eligible bots ), count in {1,2}, humans never counted), `rounds 10` (both counts seen, carriers change between rounds), `spawn` (tdm: after the
carriers are killed, respawns refill to the count and no further), `pickup <bot#>` (under count: walks to a dropped shield 200 u ahead and logs `why=pickup`; at count: does not),
`push <bot#> <enemy#>` (shield up in >= 80 % of samples while advancing, lowered and the pistol fired within 2.5 s once the enemy is Seen within 400 u), `banned` (as_oilrig: only the VIP
holds a shield after 3 rounds, a dropped shield is not picked up), `melee` (fy_dust_c11: no bot holds a shield).

Existing tests touched: none.

## 4. Evidence (test build, worktree dist; extracts in `plans/.../p15bb6-bot-shield-carriers/evidence/`, full logs in the worktree `.tools/evidence-logs`; screenshots checked by eye before relaying)

1. Self-tests green in the test build.
2. de_dust2_cz team rounds, 8 bots, several rounds (at least 6): `shield-count` lines show the per-round draw of 1 or 2 per team and both values occur; `shield-carrier` lines; screenshots
   of the carriers with the shield in hand at the round start (one per team); `count`, `rounds 10`.
3. Push: `push` ok; screenshots (side and front) of a shield bot advancing with the shield up, then firing its pistol with the shield lowered (shield on its back); the P15ba.8 `shield-posture`
   lines show the raise / lower; the mission-mode forward role (Rush / Hunt) in the log.
4. Pick-up: `pickup` ok under and at the count (screenshot of the bot holding the picked shield).
5. Respawn modes: de_dust2_cz `tf_mode tdm` (`spawn` ok, 5 minutes with `why=spawn` lines keeping each team at its count, respawned carriers re-armed) and `tf_mode classic` / `ffa`
   (one server-wide count, lines with `team=all`).
6. as_oilrig: `banned` ok, `shield-skip why=vip-round`, only the VIP with a shield (screenshot); fy_dust_c11 and an aim_ map: `melee` ok, `shield-skip why=melee-only`.
7. P15bb.1 regression: in a 5-round de_dust2_cz match the other team's bots shoot what they can hurt: `vsshield` lines show the preference against the shield bots; rounds still end, bombs are
   planted and defused (the C4 order check: a carrier is never the C4 holder).
8. Real-build smoke (`scripts\build-game.bat x64`): MP de_dust2_cz with bots for 2 rounds (shield bots present), as_oilrig 1 round, SP fy_dust_c11 loads; no `Host_Error`.

## 5. Order of work

Worktree and fork branch -> pure files and self-tests -> manager / kit / perception / mission wiring -> test build and self-tests -> `tf_test_botshieldcarry` stages -> evidence runs 2-7 ->
`TACTICAL_FORCE.md` -> real build and smoke -> fork PR, merge, rebase and tag (next free number) -> `hl` PR with the gitlink, plan result and evidence.

## 6. Risks / open points

- P15bb.5 (team spacing) merges meanwhile: rebase and tag-number check before tagging (section 1).
- A shield bot fights with a pistol only: balance is the human's call from the evidence match; no tuning beyond the design.
- If the C4 is in fact given after `OnRoundStart` (the code comment says before; the developer verifies in the first run), apply the design's D3 fallback (read the holder after the give).
- `Add` of a bot while alive also reaches the kit: it counts against the same per-team living-carrier rule, so no extra carrier appears.

## Implementation result (2026-12-15)

Fork PR redplane/PrimeXT #231 (merged), tag **tf-base-229** (`c1e3518f`, on master `7a4f849f`). P15bb.5 (PrimeXT #230) was still open: it must rebase onto tf-base-229 and take **tf-base-230**
(the two touch `tf_bot_manager.cpp`, `tf_bot_mission_run.cpp` and the CMakeLists only trivially: this PR adds no CMake line, the sources are globbed).

### Tests
- Self-tests (test build): `tf_bot_selftest` **822 passed, 0 failed** (was 781 at tf-base-228: +41 new checks in `TestBotShieldAllowed`, `TestBotShieldCount`, `TestBotShieldPick`,
  `TestBotShieldSpawnRule`, `TestBotShieldPickup`, `TestBotShieldRoles`); npc 372, accuracy 374, grenade 181, weapons 1147, loadout 211, vip 72, mode 179, shield 79, melee 168, nav 145, corpse 35: all 0 failed
  (`evidence/extract-selftests.txt`). No existing test changed; `TestBotShieldNeverUsable` (BotMayCarry( Shield ) false) unchanged and passing.
- Live stages (`tf_test_botshieldcarry`, all ok in the final build): `count` and `rounds` (7 restarted rounds on de_dust2_cz: Rebel counts 2,2,1,1,1,2,2 and SF 2,2,2,2,2,2,1, carriers changed in 5 of 6
  round changes: `extract-draw-rounds.txt`), `spawn` / `spawncheck` (tdm, classic, ffa), `pickup` / `pickupcheck` (under the count: takes it; at the count: does not), `push` / `pushcheck`
  (85 moving samples, shield up 100 %), `faceoff` / `faceoffcheck` (pistol fired 12 -> 0, foe hurt), `holders` / `banned` (as_oilrig: only the VIP holds one, no bot picks one up), `melee` (fy_dust_c11: none).
- Real build (`scriptsuild-game.bat x64`, `BUILD_KIND` game): MP de_dust2_cz 4 rounds with 8 bots (shield bots present), as_oilrig 2 rounds (`shield-skip why=vip-round`), SP fy_dust_c11 loads;
  no Host_Error / Sys_Error (`evidence/extract-real-build-smoke.txt`).

### Evidence (screenshots are contact sheets of 1600x900 frames, each checked by eye)
- `screens-advance-shield-up-earlier-build.jpg`: Rebel and Special Force carriers advancing with the shield held up in front; `screens-natural-round-push-and-fight.jpg`: a natural round: carriers move with the
  shield up (frames 2-5, 7, 10-12) and, once in a fight, fire the pistol with the shield on the back (frames 6, 8, 9); `screens-faceoff-pistol-shield-on-back.jpg`: a carrier stood in front of a foe fires its pistol with
  the shield on its back (muzzle flash, brass); `screens-pickup-sequence-earlier-build.jpg`: a stripped bot (frame 3, the shield lies on the floor) then holding the picked-up shield raised (frames 4-6).
  The advance and pick-up sheets are from the test build one iteration before the last pick-up nudge (logic identical for those frames); the faceoff and natural-round sheets are the final build.
- `extract-tdm.txt`, `extract-classic.txt`, `extract-ffa.txt`: respawn modes. tdm: count drawn once per team at the map start (`scope=map`), every killed carrier replaced by the next spawns until `carriers=k/count`;
  classic and ffa: one group `team=all`, count 1 or 2 shared server-wide.
- `extract-oilrig.txt`, `extract-melee-fy_dust_c11.txt`: no bot shield on as_ (VIP only) and fy_ (only `fy_dust_c11` is installed: no `aim_` map to run; the aim_ rule is the same prefix rule as fy_ in `CurrentMapRule`).
- Match (7 full rounds instead of 5: `extract-match-stats.txt`, `extract-match-p15bb1-regression.txt`): 7 full de_dust2_cz rounds with 10 bots; plants, defuses, detonations and eliminations all occurred; 100 `vsshield` lines
  (aim-exposed 42, close-in 12, fallback 12, throws 7) and 17 `prefer-hurtable` target decisions: the P15bb.1 preference against shield holders works with bot holders.

### Balance notes for the human (7 full rounds, 10 bots, difficulty 2, pistol-only carriers; `evidence/extract-match-stats.txt` lists every round's carriers and kills)
- Roster: 21 carrier-slots of 70 bot-slots (30 %). Kills by carriers 15 of 36 (42 %), **all 15 with the HK USP**; deaths of carriers 8 of 36 (22 %). K/D of carriers 1.9 against 0.75 for the other bots (small sample;
  humans and world deaths excluded). The first death of a round was never a carrier (0 of 7).
- So with these settings the shield bots do **better than average**: the shield takes the frontal rifle fire and the other bots often skip or fall back from a holder (P15bb.1 / P15ba.8 tactics), while their pistol still
  wins duels (faceoff: the magazine of 12 emptied, 234 damage to the foe at 450 u). They do not look weak; if they prove too strong, the knobs are the count (1 or 2) and the 0.5 split in `ShieldCountRoll`.
- Leading the push: the roles do what the design says (Special Force carriers hunt, Rebel carriers escort the plan site and are never Guard / Camp); the measured proof is `pushcheck` (shield up in 100 % of 85 moving samples)
  and the screenshots. That they arrive first is not measured (no per-bot arrival time was logged); they are not the first to die.

### Deviations from the design (all kept inside the approved intent)
1. **Item-touch gates changed (design D7 said the existing touch / armoury code gives the shield):** it refused a bot: `CGameRules::CanHavePlayerItemDefault` (`gamerules.cpp`) and `CArmoury::ArmouryTouch`
   (`armoury_entity.cpp`) both stopped a bot on `!BotMayCarry( Shield )`. They now also let it through when `tf_bot_manager::ShieldPickupOk` (the D7 rule). `BotMayCarry( Shield )` itself stays false.
2. **"Primary slot free" is the HUD slot** (`TF_CountItemsInSlot( 0 )`), not the server item list 0 (the list index is not the HUD slot).
3. **Perception shield scan uses a clear line only**, not the radar view cone (a shield on the floor under the bot is outside the cone): within 600 u, `UTIL_TraceLine` eye to item.
4. **Pick-up task rules:** a shield pick-up is allowed in any role except Carry / Rush / Fetch / Escape / Defuse / VipEscape and does not wait for `HuntEnemy` to end (the weapon pick-up needs role None); the bot
   walks the last 80 u straight onto the shield (the direct walk stops 24 u short and the shield's touch box is small); the task ends within 10 u (new `m_itemShield` flag).
5. `tf_bot::AdvanceWatch` (P15ba.8 test struct) gained four counters (moving / fighting samples) for `pushcheck`; no behaviour change.
6. Test-build additions beyond design 5.2: stages `faceoff`, `watch`, `pickcam`, `pickup auto <group>`; bot name shortcuts `shield`, `shield2..4` in the bot-command resolver (test build only).
7. Logs: the first `shield-count` of a map prints before any bot exists (`shield-skip why=no-eligible`, harmless); a VIP's own kit never logs `why=pickup`.
8. The evidence runs pause every other bot in the `faceoff` and `pickup` stages (deterministic scenes); the natural-round and match runs pause nothing.
9. No `aim_` map installed: aim_ only by the shared prefix rule (self-test `TestBotShieldAllowed` pins MeleeOnly for both).

