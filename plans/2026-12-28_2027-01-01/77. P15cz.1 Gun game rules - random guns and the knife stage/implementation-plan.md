# 77. P15cz.1 Gun game rules - random guns and the knife stage - implementation plan

Status: PLAN ONLY, waiting for human approval. No code written.
Inputs: `description.txt`, `architecture-design.md` (this folder), `../gun-game-p15cz/goal.md` (G1-G23, R1-R12), P15cz section of `../architecture.md`.

## Branch / PR plan

- Worktree: `d:\big-projects\hl-wt\p15cz1` (own git worktree, own `dist`, never the human's `dist\x64` or the main checkout's `game/primext`).
  After agent work the main checkout's `game/primext` `core.worktree` is checked (it reads `../../../../game/primext` now: intact).
- Fork `redplane/PrimeXT`: branch `tf/p15cz1-gungame-rules` from `tf-base-481`, PR into `master`, merge, tag `tf-base-482`
  (or the next free N if another task tagged first). No `Backport-of` trailers (no upstream fix).
- `hl`: branch `features/p15cz1-gungame-rules` from `main`, PR into `main`: the `game/primext` gitlink bump + this plan + evidence notes.
  Tasks 78-82 stack on this one, so this PR merges first; no dependency on 84 (D1.13).
- No FGD change (no new weapon), no loadout catalogue row, no tf_version change, no new assets, no environment variables, no DB.

## Changes (all paths under `game/primext/`)

New files
1. `game_shared/tf_deathmatch_type.{h,cpp}`: `DeathmatchType { Default, GunGame, Count }`, `Word`, `Label`, `FromWord`, `FromSaved`, `AppliesTo`.
2. `game_shared/tf_gungame_rules.{h,cpp}`: pure rules, no engine calls: `PoolClass`, `PoolSlot`, `BuildPool` (from `tf_loadout_choice` catalogue + `tf_weapon_registry`
   class; catalogue order; row with no registry entry skipped), `Draw` (D1.3), `KnifeStageScore`, `InKnifeStage`, `KillWhy`, `KillWhyName`, `KillIn`, `KillVerdict`, `Judge` (D1.6).
3. `server/tf_gungame_server.{h,cpp}`: `RegisterCvars`, `BeginMap`, `MatchOn`, `MatchType`, `EquipSpawn`, `KnifeStage`, `OnKill`, `OnDeath`, `OnMatchStart`,
   `OnDisconnect`, `Frame`, `LastGun`; the internal `Reequip( pl, why, stage )` (Strip, BeginGunGame, ApplyArmour None, knife + drawn gun inside
   `tf_vip_server::GrantScope` / `tf_magazines_server::EquipScope`, `GiveSpare`, Instant select); per-slot memory (last gun, pending rolls up to `kMaxPendingRolls`);
   pool built at `BeginMap`; `fy_` / `aim_` melee-only map rule (D1.11). Test build only: cvars `tf_dev_gungame_force`, `tf_dev_gungame_roll`, command `tf_test_gungame <stage>`.
4. `client/tf_gungame_selftest.cpp` (test build): command `tf_gungame_selftest`.

Changed files
5. `server/gamerules/tf_mode.h`: `PlayerKilled( victim, killer, inflictor )` (new parameter), new `virtual bool GunGameStanding( const CBasePlayer *, int &score, int &limit ) const` (default false).
6. `server/gamerules/tf_tdm_mode.cpp`, `tf_ffa_mode.cpp`: in a Gun game match build a `KillIn`, take `Judge`'s verdict; counted kill -> score (TDM `rules::AddKill`, FFA via `FragDelta` returns 1/0, `m_reach` only on counted, verdict kept and cleared per D1.7) and `OnKill`; not counted -> log `TFTDM nokill why=` / `TFGUNGAME kill counted=0`; `GunGameStanding` (team score + `m_killLimit`; frags + `m_fragLimit`); `AllowsLoadoutChange` false in Gun game; `StartMatch` calls `OnMatchStart`; death calls `OnDeath`.
7. `server/gamerules/tf_team_round_mode.{h,cpp}`, `tf_vip_mode.cpp`: mechanical signature change only.
8. `server/gamerules/multiplay_gamerules.cpp`: pass the inflictor into `Mode()->PlayerKilled`; `Think` calls `tf_gungame_server::Frame()` right after `Mode()->Think()`; `ClientDisconnected` calls `OnDisconnect`. `singleplay_gamerules.cpp`: pass the inflictor (no behaviour).
9. `server/gamerules/gamerules.cpp` (`InstallGameRules`): `tf_gungame_server::BeginMap( res )` after `tf_zombie_type_server::BeginMap`, before `tf_handshake_server::Publish`.
10. `server/game.cpp`: `tf_gungame_server::RegisterCvars()`; cvar `tf_deathmatch_type` (default `default`, `FCVAR_SERVER`).
11. `server/tf_loadout_server.cpp` (`PlayerSpawn`): in a Gun game match hand humans (after userinfo parse and `EnforceValid`) and bots (first in the bot branch) to `EquipSpawn` instead of `Equip`.
12. `server/tf_magazines_server.{h,cpp}`: new `BeginGunGame( pl )` (ResetLimits incl. `m_tfMagGuns`, every non-grenade type limit 0, Limited true for humans and bots). `GiveSpare` unchanged (the shared spare rule; 77 never names a `tf_magazines::Context`).
13. `server/tf_kill_mark_server.{h,cpp}`: declare `KnifeKill( killer, inflictor )` (existing function, now shared); test build: `KillPlayer( killer, victim, hitgroup, inflictor, dmgType )` real damage path.
14. `server/bot/tf_bot_manager.cpp`: `GiveBotKit` returns at once in a Gun game match (log `TFBOT kit skipped slot= why=gungame`); per-frame `RefillReserve` off in a Gun game match. Wiring only, behaviour is task 80.
15. `server/CMakeLists.txt`, `client/CMakeLists.txt` (the two `game_shared` files + self-test), top `CMakeLists.txt` menu source list (`tf_deathmatch_type.cpp`, for task 79).
16. `TACTICAL_FORCE.md`: short "Gun game (P15cz.1)" paragraph (full section is task 82).

Log lines (both builds): `TFGUNGAME type= why= match= mode=`, `pool n= list=`, `type-bad value=`, `equip ...`, `roll ...`, `kill ... counted= why=`, `knife-stage ...`, `carry weapon= type= limit= reserve=`, `pool-empty`.

## Test cases

`tf_gungame_selftest` (client command, test build), one function per suite:
- `TestDeathmatchTypeWords`: word/label both ways; letter case and spaces; "", nullptr, "x" -> false and Default; `FromSaved` fallback; `AppliesTo` true only for TDM and FFA (each other Mode false).
- `TestGunGamePoolCoversCatalogue`: every Primary/Secondary gun-class catalogue row is in the pool, in order; shield, knife, M61, flashbang, C4 absent; count equals catalogue gun rows (not pinned to 26); every pool gun has a `tf_magazines` row; a row with no registry entry skipped.
- `TestGunGameDraw`: 2000 chained draws never repeat and every gun appears; `lastId` outside pool -> uniform over all n; n == 1 and is lastId -> that gun with `repeatForced`; n == 0 -> -1; NaN, negative, 1.0, >1 rolls stay in range.
- `TestGunGameJudge`: each `KillWhy` (NotLive, SelfOrWorld, TeamKill, Unassigned, NotKnifeAtStage, Counted); counted below limit - 2 rerolls; reaching limit - 1 enters knife stage, no reroll; at limit - 1 knife kill wins, gun kill not counted (R1); reaching limit directly wins; limits 1 and 0 clamped to 2; `KillWhyName` every value.
- `TestGunGameKnifeStage`: `KnifeStageScore` and `InKnifeStage` at 0, limit - 2, limit - 1, limit, above, limit < 2.
- `TestGunGameTimeout`: TDM `Decide` at time-out with equal scores -> `time-first-kill`; no kill -> `time-draw`; higher score wins; FFA equal frags -> lower reach wins, higher frags wins (pins R3 / G9 with the existing pure rules; no existing test edited).

`tf_test_gungame <stage>` (listen server, `tf_mode tdm|ffa`, `tf_deathmatch_type gungame`, bots; kills via `KillPlayer`), each prints `PASS|FAIL tf_test_gungame <stage> <check>`:
- `spawn`: knife + exactly one pool gun in hand for player and bots; no grenade, armour; `LastGun` set; loadout Primary/Secondary absent; `fy_` map knife only.
- `roll`: gun kill -> different gun next frame, score + 1; knife kill also rolls.
- `nocount`: suicide, world kill (null inflictor), TDM team kill, kill outside live match: no roll, no score.
- `multikill`: `tf_dev_gungame_roll 1 3` -> three roll lines, last in hand, none equal to predecessor; one shot killing several enemies rolls once per kill (AC7).
- `knife-ffa`: limit - 2 then gun kill -> limit - 1, knife only next frame, reserve 0, limits 0; second gun kill same frame `not-knife-at-stage` (score unchanged); death keeps knife-only respawn (AC11); knife kill wins (`TFFFA end why=frag-limit`).
- `knife-tdm`: team at limit - 2; teammate kill -> every living member knife only; a member dying respawns knife only; other team's kill still rolls its killer; both teams at limit - 1 both knife only; only a knife kill wins.
- `carry`: force M4A1 then FAMAS: 5.56 reserve = limit = `GiveSpare` amount, equal across rolls, never the sum (60/60 today, 90/90 after 84); `m_tfMagGuns` = current gun only; other types 0; then Glock 18: 5.56 limit 0, 9x19 limit = `GiveSpare` amount; a bot gets the same; no pack given. Compared to the shared rule, never a hard 60 (holds whichever of 77/84 merges first).
- `join` (TDM, R2): bot moved to the team at limit - 1 spawns knife only; moved back spawns with a gun; new FFA player 0 + gun.
- `default`: `tf_deathmatch_type default` after map reload: `MatchOn` false, spawn gives loadout as today, bots with kit, unknown value logs `type-bad` and plays Default, other modes ignore the setting.
- `noloadout`: B loadout change refused in Gun game (`AllowsLoadoutChange` false), allowed in Default.

Branches not testable by self-test: the empty-pool path (`tf_dev_gungame_force` with a missing class covers force fallback; the empty pool itself is covered by pure `Draw(n=0)`); real-engine disconnect memory clear is checked in the `join` stage log only.

## Existing tests touched

None. `PlayerKilled` signature change is mechanical (no test calls it). `tf_test_tdm`, `tf_test_ffa`, `tf_mode_selftest`, magazine and loadout self-tests must pass unchanged.

## Verification / evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `run.bat` 1600x900; short runs per the human's "go faster")

1. `tf_gungame_selftest` and every `tf_test_gungame` stage: 0 failed; also `tf_test_tdm`, `tf_test_ffa`, `tf_mode_selftest` unchanged.
2. One short FFA Gun game match, 5 bots, a de_ map: equip/roll/kill lines, no repeat, knife stage via `tf_dev_ffa_score`, knife finish; screenshots of a spawn gun and a re-rolled gun.
3. One short TDM Gun game match: team knife stage (`tf_dev_tdm_score`), living members stripped, knife kill win; time-out tie -> `why=time-first-kill`.
4. Default TDM short match unchanged (`TFLOADOUT equip`, bots with kit).
5. Real-build smoke (`scripts\smoke-map.bat`, logcheck clean) with `tf_mode tdm` and `tf_deathmatch_type gungame`.
6. If task 84 is merged first, the carry log shows M4A1 90, FAMAS 90, Glock 120, M3 56.
Builds: `scripts\build-game.bat x64` and `x64 test`. No lint step.

## Database impact / environment variables

None. Server cvar `tf_deathmatch_type` (not an environment variable); test-only cvars `tf_dev_gungame_force`, `tf_dev_gungame_roll`. No README table change.

## Open points for the human

None blocking. Assumptions: tag number `tf-base-482` (or next free); the `TACTICAL_FORCE.md` paragraph is short, the full section is task 82.

## Implementation notes (2027-01-01, plan approved by the human)

Deviations from the plan (all small, none changes a behaviour or a rule):
- `tf_kill_mark_server::KnifeKill` is in an anonymous namespace; it is exposed as `KnifeKillOf( killer, inflictor )` (same rule, no copy). The test `KillPlayer` is not used: `tf_test_gungame` kills through `CBaseEntity::Killed` with `g_pevLastInflictor` set (the same `PlayerKilled` path, spawn protection bypassed like `tf_test_tdm`'s `DevKill`).
- The TDM standing for the test stages is set through the new test-build virtual `ITfGameMode::DevGunGameSetScores` (the server command queue is not re-entrant from a running command).
- The `BeginMap` call sits before `tf_weather_server::BeginMap` (still before `tf_handshake_server::Publish`).
- The PrimeXT branch was merged with master (tf-base-483: P15cx.6 / P15cx.7, hostage and bot code, no conflict) before the PR.

Evidence (test build, own dist `hl-p15cz1\dist\x64`, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `run.bat` 1600x900, de_dust2, 5 bots); logs kept in `evidence/`:
- `tf_gungame_selftest`: 44 passed, 0 failed.
- FFA `tf_test_gungame` spawn 13/0, roll 3/0, nocount 2/0, multikill 2/0, carry (first run: the Glock line failed because the test read ammo "9x19"; the name is "9mm"; fixed, passes in the TDM run), knife-ffa 5/0, noloadout 1/0.
- TDM `tf_test_gungame` spawn 13/0, roll 3/0, nocount 3/0, multikill 2/0, carry 8/0 (M4A1 60, FAMAS 60, Glock 100 for human and bot), knife-tdm 5/0 (after fixing the test's victim choice), join 2/0, noloadout 1/0.
- Default (`tf_deathmatch_type default`): `TFGUNGAME type=default match=off`, `TFLOADOUT equip` as today, `tf_test_gungame default` 2/0.
- Time-out tie: `TFTDM end match=1 winner=rebel why=time-first-kill score=60-60 first=rebel`.
- Real-build smoke (`kind=game`, `tf_mode tdm`, `tf_deathmatch_type gungame`, 5 bots, about 2 minutes on de_dust2): `logcheck engine --quiet` OK, 0 warnings.
- Spare today is the shared rule (60 for a 30-round 5.56 rifle, 100 for the Glock); task 84 raises it to 90 / 120 with no change in 77.
- Screenshots (1600x900) of a spawn gun and a re-rolled gun were taken in the run (`scrshots\de_dust2_shot0002.png` in the scratch dist), not committed.
