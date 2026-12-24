# P15cj.1 - implementation plan (developer)

Design: `architecture-design.md` (CONFIRMED by the human 2026-12-24, "Approve all"). This plan only sequences it; decisions D1 to D12 and the contract (section 6) are not repeated here. **Status: IMPLEMENTED (plan approved by the human 2026-12-24: "I care about the final result, do it"). Results at the end.**

## 1. Branch / PR plan
- Fork `redplane/PrimeXT`: branch `tf/ghost-shield-flash-bots` from tag `tf-base-359`; PR into `master`; merge; tag `tf-base-360`. Backport trailers: none.
- `hl`: branch `features/ghost-shield-flash-bots` (worktree `D:\big-projects\hl-ghostflash`, from main e951e50); PR `--base main` bumping the `game/primext` gitlink to `tf-base-360`, with this plan folder and `evidence/`. Not stacked.
- Step 0 (before any code): root-cause evidence run on the unmodified tf-base-359 test build (section 5, run A), kept in `evidence/root-cause/`.

## 2. Changes (exact paths; all under `game/primext/` unless noted)
| File | Change |
|---|---|
| `game_shared/tf_ghost_rules.h/.cpp` | `ConcussionImmune`, `kGhostShieldShare`, `GhostShieldCount` (D1, D4) |
| `game_shared/bot/tf_bot_profile.h/.cpp` | `TraitName` (D7) |
| `game_shared/bot/tf_bot_zombie.cpp` | `ZombieTraitName` forwards to `TraitName` |
| `game_shared/bot/tf_bot_ghost.h/.cpp` | `GhostShieldStyle`, `GhostShieldStyleFor`, names, constants, `GhostApproachStep`, `NextGhostApproach` (D7, D8) |
| `game_shared/bot/tf_bot_grenade.h/.cpp` | `PickFlashLanding(..., throwerImmune)`, `FlashUseful` (D9, D11) |
| `server/tf_ghost_server.h/.cpp` | `ImmuneToDamage` (+ rate-limited `TFGHOST immune` log), `GhostShieldCountNow` (D2, D5) |
| `server/player.cpp` | `ImmuneToDamage` first in `CBasePlayer::TakeDamage` (D2) |
| `server/tf_player_grenade.cpp` | `TF_FlashBlast` eye loop skips living ghosts, `TFFLASH immune` log (D3) |
| `server/bot/tf_bot_manager.h/.cpp` | round-start ghost carrier draw (`PickCarriers`, C4 carrier not excluded for ghosts), mid-round spawn rule (`SpawnTakesShield`), dropped-shield pick-up rule, `GhostShieldCarriers`, `TFGHOST bot-shield` log; the three Rebel "never a shield" gates (lines ~219, ~1132, ~1196) replaced (D5) |
| `server/bot/tf_bot_loadout_run.cpp` | `GiveGhostShieldKit`, `TFGHOST bot-equip` log (D6) |
| `server/bot/tf_bot.h/.cpp`, `tf_bot_brain.cpp` | `Face.away`, `SetFace(..., away)`, yaw + 180 (D10); ghost state fields; |
| `server/bot/tf_bot_shield_run.cpp` | `ShieldPostureStep` returns early for ghost bots |
| `server/bot/tf_bot_ghost_run.cpp` | approach steps, forced flash, flee lowers the shield, `TFBOT ghost-approach` log (D8, D11) |
| `server/bot/tf_bot_grenade_run.cpp` | forced GhostCharge: no roll / cooldown, immune landing search, `impactSafe` skipped; Special Force flash vs ghost target skipped + `flash-no=immune` stat (D9, D11) |
| `client/tf_ghost_selftest.cpp`, `client/tf_bot_selftest.cpp` | new pure tests (section 3) |
| `server/tf_ghost_test.cpp`, `server/bot/tf_bot_ghost_rebel_test.cpp` | new live stages; the approved change of check at `tf_ghost_test.cpp:122` |
| `TACTICAL_FORCE.md` | Ghost section: immunity, the 70 %, shield styles, forced flash |

`hl` repo: `CLAUDE.md` and `.claude/agents/{product-owner,architect,developer}.md` (the "Damage kinds and armour" item and the matching "Project wiring" block): append "a living ghost takes no concussion damage and is never flashed (P15cj.1)" (approved). Also `plans/.../features.md` / `goal.md` P15cj section is the product-owner's, not mine.
Not touched: FGD, loadout catalogue, ballistics table, VIP ban list, back-weapon / ground data, registry (no new weapon), `tf_version.h`, the engine, the existing bot/shield tests other than the approved one.

## 3. Test cases
Pure (client DLL, test build):
- `tf_ghost_selftest.cpp`: `TestConcussionImmune` (living ghost x each kind; non-ghost + Concussion false; out-of-range kind false; flash bits immune, frag bits not; mixed blast+concussion bits stay explosion), `TestGhostShieldCount` (0,1,2,3,4,5,10,32 -> 0,1,1,2,3,4,7,22; not allowed -> 0; negative -> 0; never above n).
- `tf_bot_selftest.cpp`: `TestGhostShieldStyle` (None for every personality without shield; Rusher Back; Normal / Careful Front; names; `TraitName` == `ZombieTraitName`), `TestGhostApproach` (every D8 rule in order, edges 12 m and 4 m inclusive, NaN -> Stalk), `TestFlashLandingImmune` (refused / picked by `throwerImmune`; `enemyEyeClear` / `reachable` false refused in both; nearest to enemy wins), `TestFlashUseful`.
Live (server DLL, test build):
- `tf_test_ghost immune <client#>`: concussion 15 leaves health/armour, returns 0; bullet 1 still hurts; real flashbang burst 2 m ahead: ghost's `TF_LastFlashSent` unchanged, Special Force player gets afterimage, ghost bot not Blind.
- `tf_test_ghost botshield`: carriers == `GhostShieldCount(living Rebel bots, true)` after round start, carriers hold knife in hand + shield in Primary slot, no Special Force bot has one, as_ -> 0.
- `tf_test_ghostrebel`: args `trait`, `shield`; checks `shieldfront`, `shieldback`, `flash` (single dummy facing the bot), `flashfirst`, `noblind`.
- Branch coverage: every branch of the new pure functions is in the tests above; server-side glue is covered by the live stages and the evidence runs (untestable-in-isolation: engine-bound `TakeDamage` / `TF_FlashBlast` paths, covered by the live stage).
Existing tests touched: only the approved check `server/tf_ghost_test.cpp:122` (Rebel bot "no shield" -> "shield only if a drawn carrier, never on as_"). `TestShieldBotsInGhost`, `TestFilterLoadout`, `TestGhostMayCarry`, `TestNavSourcePriority` unchanged and must pass. P15cf.10 evidence "facing dummy -> no charge" now only for a bot with no shield and no flashbang (approved).

## 4. SP / MP parity
Ghost and bots are MP only; every new rule is keyed on `tf_ghost_server::IsGhost` / `MatchOn`, false in SP, so SP is unchanged by construction. Both the Default-gameplay MP rules and SP are smoke-run. The immunity check uses the shared damage kind, in both rules classes the same path (`CBasePlayer::TakeDamage`).

## 5. Evidence plan (test build, `TF_EXPECT_KIND=test`, `run.bat` 1600x900, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `tf_mode ghost`, own dist, no mouse capture)
A. **Root cause, before the fix**, tf-base-359 test build, cs_italy_cz, 5+5 bots, 3 rounds: `TFBOT grenades` (1 flash per Rebel), `grenade-stats` flash rejections, absence of `ghost-flash` and of any shield; log excerpts in `evidence/root-cause/`.
B. After the fix on cs_italy_cz: `TFGHOST bot-shield count=4`, `bot-equip` with trait/style, `ghost-approach` steps, `ghost-flash` before each first charge, `TFFLASH immune`; screenshots with `tf_dev_ghost_reveal 1` (aggressive back-first with shield on back; neutral/defensive behind raised shield; ghost in a burst at full health), judged side by side.
C. Human ghost on the Rebel side: no white screen in a burst, health unchanged; Special Force bot blind.
D. A de_ map with a `.pwf` (70 % over 3 rounds, carrier plants C4 with shield on back); E. an as_ map (count 0, flash approach works); F. waypoints-win (`TestNavSourcePriority`); G. SP smoke (flashed as today) and Default-match smoke; H. real-build smoke `scripts\smoke-map.bat` on cs_italy_cz in a Ghost match; I. all self-tests listed above.
After submodule/worktree work: verify `git -C D:\big-projects\hl\game\primext config core.worktree` = `../../../../game/primext`.

## 6. Database / env vars / docs
No database change, no new environment variables, no README table change. CRLF kept in the plan files and any touched CRLF source.

## 7. Risks / notes
- The root cause is read from code, not yet confirmed; run A may change the fix (e.g. unknown human side/profile). If run A contradicts the design I stop and report.
- The forced flash drops self-safety checks only because ghosts are immune; Special Force-side planner paths are unchanged.
- Approach logic touches the P15cf.10 brain; the P15cf.10 `tf_test_ghostrebel` stages must keep passing.

## Results (developer, 2026-12-25)

### Root cause (confirmed before the fix, `evidence/root-cause/root-cause-before-fix.log`, cs_italy_cz, tf-base-359 test build, 5 + 5 bots, 3 rounds)
- Shield: `TFBOT shield-skip why=ghost` at every round start; the five Rebel bots had `shield=0`. P15cf.6 / P15cg.4 shut the shield out in the kit, the carrier pick and the pick-up.
- Flashbang: every Rebel bot had `flashbang=1`; 20 `ghost-attack` charges, 0 `ghost-flash`. The 3 `ghost-charge` opportunities were won (`will=0.75..1.00`) and each ended `throw-skip ... flash-landing=0` / `throw-flash ... note=no-landing` (the thrower-eye self-flash rule), and one flashbang was spent on a `why=hunt` opportunity first. This confirms the design's reading; the Hunt-opportunity spend is an addition (a ghost's flashbang is now reserved for the approach).

### What was built (fork PR #363 `tf-base-363`, and a follow-up fork PR for the straight-approach headway fix)
All of design D1 - D12 and the contract of section 6, with these deviations: `GhostShieldCountNow` / `GhostShieldCarriers` live in `tf_bot_manager` (the bot table); `ImmuneToDamage` also takes the damage (for the log); `FromBits` gives concussion precedence over blast (the design said the opposite; the self-test pins the real rule); extra bot-run pieces found necessary by the evidence: `RemoveGhostShield` (a bot that spawned with a shield and was not drawn gives it up), the ghost's flashbang reserved for the forced approach throw (Hunt / route no longer spend it), the hit answer / `hit` / `enemy-near` / `self-flash` aborts do not end a ghost's forced throw, a hull-traced straight approach with a graph fallback when it makes no headway for 1.5 s, `kBackLatch` / `kBackHold` for the back approach, `host_framerate` in the evidence cfgs (the `wait` counts frames, the frame rate changed with the draw load). No FGD, catalogue, ballistics, registry, `tf_version.h` change.

### Tests (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch)
- Pure: `tf_ghost_selftest` 125 passed 0 failed; `tf_bot_selftest` 1485 / 0 (1507 / 0 on the merged master with the other agents' tests); `tf_navmesh_selftest` 233 / 0 and `tf_nav_selftest` 201 / 0 (`TestNavSourcePriority`: waypoints win). New cases: `evidence/selftest-new-cases.log`.
- Live: `tf_test_ghost botshield` 15 / 0 on cs_italy_cz and de_dust2_cz (count 4 of 5 in every round), 8 / 0 on as_oilrig (count 0); `tf_test_ghost equip` 35 / 0 on all three (changed check approved); `tf_test_ghost immune` (`evidence/run-immune.log`): concussion and blast+concussion nothing, a bullet hurts, a human ghost and a ghost bot get no flash from a burst 80 u ahead while the Special Force bot beside them is flashed, own flashbang too; `tf_test_ghostrebel` stages S1 - S7 21 / 21 ok (`evidence/run-rebel-stages.log`: shieldfront, shieldback, flash before the charge `flashfirst`, `noblind`, charge, no charge into the gun with no shield and no flashbang, walk and run unchanged); the P15cf.10 regression run (`evidence/run-regress-cf10.log`, R1 - R5 incl. flee, spot and resume 10.1 s) all ok.
- Evidence runs: cs_italy_cz Ghost match (`run-cs_italy_cz-match.log`: bot-shield count 4 of 5 per round, `ghost-approach` steps, `ghost-flash ... thrown`, `TFFLASH immune`), de_dust2_cz (`run-de_dust2_cz.log`: a shield carrier plants the C4, `TFBOMB planted player=6`), as_oilrig (`run-as_oilrig.log`: `count=0 allowed=0`, the flash approach still works), single-player flash smoke (`run-singleplayer-smoke.log`: flashed as today), a Default bomb-defuse match (`run-default-smoke.log`: no ghost line, Special Force shield carriers unchanged), real-build smoke (`smoke-real-build.txt`, `logcheck --quiet` OK). Screenshots (`tf_dev_ghost_reveal 1`): `rebel-stages-contact-sheet.jpg`, `ghost-shield-front-approach.jpg`, `ghost-shield-back-approach.jpg`, `ghost-flash-front-shield.jpg`.
- Known evidence limits: the host noclip camera is sometimes blocked by level geometry in the contact sheet; `host_framerate` makes the `tf_test_ghostrebel ... resume` check of the P15cf.10 cfg time out (frame-counted waits), so the regression run keeps the original pacing.
