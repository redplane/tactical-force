# P15j implementation plan: MAC-10 chambered round, Semi + Full-Auto on the AK-47 and the MAC-10

Phase: PLAN ONLY, awaiting human approval. Design: `architecture-design.md` (same folder). Feature F15.10.

## 0. Base and what moved since the design

- hl: `origin/main` = `2dd442d` (fetched 2026-12-03). Its `game/primext` gitlink is `9396353c` = fork tag **`tf-base-124`** (the latest tag; the design read `tf-base-112`).
- Checked the 12 files this task touches (the four weapon sources, the three self-tests, `TACTICAL_FORCE.md`, `tf_reload.h`, `weapon_context.cpp`, `tf_accuracy.cpp`) between `tf-base-112` and `tf-base-124`:
  the four weapon sources, `tf_reload.h`, `weapon_context.cpp` and `tf_accuracy.cpp` are **unchanged**; the three self-tests and `TACTICAL_FORCE.md` only gained other tasks' lines.
  So the design holds as written. Only line numbers moved (e.g. `TestModeTable` autoRows block is now `tf_trigger_selftest.cpp:205-222`, the `TestMac10` chamber checks `tf_weapons_selftest.cpp:1968` and `:2015-2016`, the AK-47 / MAC-10 registry checks `:1888-1891` and `:1982-1985`). I re-find each by name, not by line.
- Approvals taken from the human's message: Q-J1 yes (existing tests may change, none deleted); Q-J2 30 rounds for a new MAC-10; Q-J3 Semi cone = Full-Auto cone; Q-J4 both start in Full-Auto.

## 1. Branch and PR plan

- Work happens in a **separate worktree** (never the user's tree or `dist\x64`): `git worktree add D:\big-projects\hl-wt-p15j -b features/p15j-ak47-mac10-chamber-and-semi origin/main`, `git submodule update --init game/primext engine/xash3d-fwgs` there; builds go to that worktree's own `dist`. The user's running game is never touched.
- Fork `redplane/PrimeXT`: branch `tf/p15j-ak47-mac10-chamber-and-semi` from tag `tf-base-124`; PR into the fork's `master`, merge, tag `tf-base-125` (re-check the tag number just before tagging: P15k or another task may have taken it; if so, use the next free number).
- hl: branch `features/p15j-ak47-mac10-chamber-and-semi` from `origin/main`; PR (ready, base `main`) bumps the `game/primext` gitlink and adds this plan, the evidence and a short `evidence/` note. The other uncommitted plan folders in the user's tree are not touched or committed (the worktree has none of them).
- P15j lands first; P15k rebases on it (shared: `client/tf_trigger_selftest.cpp`, `TACTICAL_FORCE.md`). I keep my edits in those two files local to the named functions / the AK-47 and MAC-10 sections to keep the rebase trivial.

## 2. Changes (fork `game/primext/`)

| File | Change |
|---|---|
| `game_shared/weapons/mac10.h` | `MAC10_CHAMBER` -> `true` (comment `[human] 2026-12-03 (P15j): 30 + 1 after a reload with a round left, 30 from empty (P11f); replaces P14w Q7`); `MAC10_TRIGGER_MODES` -> `tf_trigger::ModeDef{ tf_trigger::kSemi \| tf_trigger::kFullAuto, tf_trigger::kFullAuto, tf_trigger::BurstDef{} }` (the MP7 literal), `static_assert` kept (message "P15j: ..."); update file-header and `SecondaryAttack` comments ("open bolt", "Full-Auto only"). |
| `game_shared/weapons/mac10.cpp` | `PrimaryAttack`: `ConsumeShotSpread( tf_accuracy::ModeForTrigger( *AccuracyProfile(), GetTriggerMode()))` (was `FireMode::Primary`); update the comments in the file header, `GetItemInfo` (`iMaxClip`) and `Reload` ("no chamber"). `Reload()` already calls `DefaultReload( MAC10_MAX_CLIP, ... )`, so no logic change. |
| `game_shared/weapons/ak47.h` | `AK47_TRIGGER_MODES` -> the same Semi + Full-Auto literal (default Full-Auto), `static_assert` kept; header and `SecondaryAttack` comments. |
| `game_shared/weapons/ak47.cpp` | `PrimaryAttack`: same `ConsumeShotSpread( ModeForTrigger( ... ))` call; file-header comment. |
| `client/tf_weapons_selftest.cpp` | edit existing checks (section 4 rows 1-2); add `TestMac10ChamberP15j` and call it from the run list right after `TestMac10`. |
| `client/tf_trigger_selftest.cpp` | edit existing checks (rows 3-5); add `TestMac10ChamberReload`, `TestAK47SemiMode`, `TestMac10SemiMode` (one template over the two Sims) and call them after `TestAK47Context` / `TestMac10Context`. |
| `client/tf_accuracy_selftest.cpp` | add `TestAK47Mac10ModeCone`, called from the run list. |
| `TACTICAL_FORCE.md` | AK-47 section (`## AK-47`, intro line "Full-Auto only" and the Mode bullet): Semi + Full-Auto, born in Full-Auto, T cycle; MAC-10 section: intro line, **Values** bullet (chambered round 30 + 1, a new weapon 30), Mode bullet, Tests bullets (new test names); the sustained-fire paragraph (~line 548-550): one sentence "Semi on the AK-47 and MAC-10 is one drop per click (2 / 1 points), no exemption"; the Firing-modes section: list of weapons with Semi + Full-Auto (add AK-47, MAC-10). |
| hl `game/primext` | gitlink bump to the new tag. |
| hl `plans/.../p15j-.../` | this file; `evidence/` (screenshots, logs excerpt). |

Not changed (checked against the design D12): FGD (no new weapon), `content/tactical-force/data/weapons/weapon_ak47.json` / `weapon_mac10.json`, assets, import script, HUD layout, NPC code, `tf_trigger::kFullAutoOnly` (stays defined; `TestTriggerFullAutoOnly` untouched), `tf_accuracy::SustainedFor` rows (AK-47 row `{70, 2, 1.5, ...}` and MAC-10 defaults stay).
No entities, DTOs, services, endpoints, migrations, env variables or cvars. Database diagram: no change (no database).

## 3. Sustained-fire accuracy (CLAUDE.md rule)

No new value. Each Semi click = one shot = one drop, same as Full-Auto: AK-47 2 points per round (existing named override), MAC-10 1 point (defaults); floor 70 %, full recovery in 1.5 s standing (1.2 s crouched), only after 0.3 s without a shot, never while moving. Semi is not an exemption (tested below). I add no `SetSustainedAccuracy` call and no new `SustainedFor` row.

## 4. Existing tests that change (approved as Q-J1; none deleted)

| # | Test (find by name) | Change |
|---|---|---|
| 1 | `tf_weapons_selftest.cpp` `TestMac10`: constants check (`!MAC10_CHAMBER`) and the reload-target check (`ReloadTarget ... == 30`, `RoundsToLoad( .., 10, 90 ) == 20`) | `MAC10_CHAMBER`; 10 left -> 31, 0 -> 30, 30 -> 31; `RoundsToLoad( .., 10, 90 ) == 21`; `( .., 0, 90 ) == 30`; `( .., 10, 3 ) == 3`; message "chambered round" |
| 2 | `TestAK47` registry check (`supported == kFullAuto`, "Full-Auto only") and the same check in `TestMac10` | `supported == ( kSemi \| kFullAuto )`, `defaultMode == kFullAuto`; message "Semi and Full-Auto" |
| 3 | `tf_trigger_selftest.cpp` `TestModeTable` (`autoRows`, `mp7Rows == 2 && autoRows == 2`) | AK-47 and MAC-10 join the `mp7Rows` group (`mp7Rows == 4`); `autoRows` removed; message text updated |
| 4 | `TestAK47Context`: "modes 2 (Full-Auto only)", `!SetMode( kSemi )`, "T cycle stays on Full-Auto" | modes 3; `SetMode( kSemi )` accepted, Burst / 0 / 3 refused; T cycle Full-Auto -> Semi -> Full-Auto |
| 5 | `TestMac10Context`: same as row 4 plus the "no chamber" block (10 left -> 30, reserve 70; "no reload at 30") | same as row 4; block asserts 10 left -> 31 (reserve 69), reload at 30 loads 1 (31, reserve 89), no reload at 31 |

Unchanged on purpose: `TestTriggerFullAutoOnly`; the `ArmouryMode` loop in `tf_trigger_selftest.cpp` (~line 691, both weapons already expect Full-Auto, still true). If any other existing check fails after the change, I stop and report it instead of editing it.

## 5. Test cases (test build only, `TF_DEV_TESTS`; in-memory harness `AK47Sim`, `Mac10Sim`, `CClientWeaponLayerImpl`)

1. **`TestMac10ChamberP15j`** (`tf_weapons_selftest.cpp`): `MAC10_CHAMBER` true; `ReloadTarget( 30, MAC10_CHAMBER, c )` for c = 10, 0, 30, 31 -> 31, 30, 31, 31; `RoundsToLoad` for (10, 90) 21, (0, 90) 30, (30, 90) 1, (31, 90) 0, (10, 3) 3, (10, 0) 0; a context reports `CanChamberRound()` and `m_iDefaultAmmo == 30`; `ForNewWeapon( 30, 90, 0, 100 )` loads 30 (new weapon has no +1).
2. **`TestMac10ChamberReload`** (`tf_trigger_selftest.cpp`, simulation): clip 10 + R -> 31, reserve 90 -> 69; clip 30 + R -> 31, reserve 89; clip 31 + R -> no reload; clip 0 + R -> 30, reserve 60; clip 10 / reserve 0 -> no reload; clip 10 / reserve 1 -> 11; `DisplayClip( 31 )` fits the 3 HUD cells.
3. **`TestAK47SemiMode` / `TestMac10SemiMode`** (one template): (a) new context in Full-Auto, mask 3, default Full-Auto, equals its registry row; (b) `SetMode` kSemi / kFullAuto accepted; kBurst, 0, 3 refused and the mode unchanged; (c) `NextSupported` Full-Auto -> Semi -> Full-Auto; (d) `switch_fire_mode` (`IN_ALT1` one frame) while idle switches; refused while firing, reloading and in the deploy delay (one row per `SwitchBlock` reason); (e) Semi, Fire held 1 s -> exactly 1 round; (f) Semi, clicks every 0.02 s -> rounds never closer than the cycle (0.0955 s AK-47 / 0.07 s MAC-10, +-1 frame); (g) Semi, empty clip, Fire held -> one dry click, latched; (h) sustained drop: AK-47 10 clicks 0.2 s apart standing -> 80 +-0.5; MAC-10 30 clicks 0.1 s apart -> 70 (floor); then 2.0 s still -> 100; (i) clicks 0.6 s apart standing: recovery runs between clicks; with `speed2D` 200 between the same clicks no recovery (drop accumulates); (j) Full-Auto behaviour unchanged (the edited Context tests); (k) `ApplyTriggerModeState( kSemi )` keeps Semi, `ApplyTriggerModeState( 4 )` -> Full-Auto with `replaced`; (l) `ArmouryMode( def ) == kFullAuto`.
4. **`TestAK47Mac10ModeCone`** (`tf_accuracy_selftest.cpp`): for `kAK47` and `kMac10`, `ModeForTrigger( p, kSemi ) == Primary`, `( p, kFullAuto ) == Secondary`; `NextSpread( Primary ) == NextSpread( Secondary )` for shots 0, 1, 5, 15, 30 and the four movement tiers (Q-J3); `SustainedFor( WEAPON_AK47 )` drop 2, burstDrop 2; `SustainedFor( WEAPON_MAC10 )` = defaults (1, 70, 1.5).
5. Branch coverage note: there is no coverage tool in this repo. The branches I add or change are the chamber flag (both true in this build), the mode mask (both modes), and the spread tier (both tiers), each hit by tests 1-4. The Burst branch of `ModeForTrigger` is not reachable for these two weapons (refused by `SetMode`), which (b) asserts.
6. **Existing suites**: all of `tf_weapons_selftest`, `tf_trigger_selftest`, `tf_accuracy_selftest` plus the other self-tests must report 0 failures after the row 1-5 edits.

## 6. Verification and evidence

- Builds in the worktree: `scripts\build-engine.bat x64` (if not built), `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` (clean, no new warnings).
- Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat x64`, 1600x900, `developer 2`), SP and MP (listen server `+maxplayers 4` + second client), exactly the table in design 6.3: MAC-10 tactical reload to 31 and from empty to 30 (HUD screenshots, `TFRELOAD` lines); T cycles on both guns (HUD 1 / 2 bullets, `TFTRIGGER switch` lines, select-fire sound); Semi hold-fire = one `TFSHOT mode=semi`; Semi click spam widens and recovers the crosshair; drop / pick up / save / load keeps Semi; MP client 2 sees single shots and no `TFTRIGGER state` mismatch; the non-trivial cases (switch while carrying another weapon, drop the MAC-10 in Semi with a USP carried, pick it up). Screenshots checked against the expected HUD before I relay them.
- Real-build smoke (SP + listen server): `give ak47`, `give mac10`, T, fire, reload; no `tf_test_*` command, no `Host_Error`.
- Screenshots stay small and go under `evidence/` only if they are small (CLAUDE.md: no large screenshots committed); otherwise they stay referenced by path in the PR.

## 7. Questions for the human

1. Plan approval to start coding. No new questions; Q-J1 to Q-J4 are taken as answered.
2. One small clarification: should the docs sentence in the sustained-fire paragraph (section 2, `TACTICAL_FORCE.md`) be added, or keep the sustained-fire text untouched? I will add it unless told otherwise.

## 8. Result (implemented 2026-12-03)

- Fork PR redplane/PrimeXT#126 merged, tag **tf-base-125**. hl PR bumps `game/primext` to it.
- Deviations from the plan: none in code. `TestAK47SemiMode` / `TestMac10SemiMode` are one template (`SemiModeChecks`) and drive the sustained recovery with a small helper (`SustFrame`) because the sims do not run the player-side `AdvanceSustained`. The HUD-cell check uses `hud_panels::DisplayClip`.
- Self-tests: all 14 suites 0 failed (counts in `evidence/README.md`). Evidence and the real-build smoke run: `evidence/` (screenshots are left untracked: 0.8-1.7 MB each).
- Evidence note: two game instances on the same machine must use different `-port` values (a second worktree's game was answering on the default port 27015 during the first MP attempts).
