# P15k — implementation plan (developer, 2026-12-03). Phase 1: plan only, no code written.

Task: `plans/2026-11-30_2026-12-04/p15k-empty-weapon-manual-reload/` (F15.11). Design: `architecture-design.md` (follow it; this plan only adds the work breakdown).

## 0. Base and what moved since the design

- hl `origin/main` = local `main` (nothing newer, fetched 2026-12-03); `game/primext` gitlink = **tf-base-124** (`9396353c`). Latest fork tag is **tf-base-124**
  (the design read tf-base-112). Fork branch: `tf/p15k-empty-weapon-manual-reload` from `tf-base-124`, or from a newer tag if P15j has landed first (see 6).
- Diff tf-base-112 -> 124 on the files this task touches: only `TACTICAL_FORCE.md` (+209, P15e..P15j/P15n docs), `server/game.cpp` (+69, bomb/round test commands),
  `server/player.h` (+10, bomb state), `client/tf_trigger_selftest.cpp` (7 lines). **No change** in `game_shared/weapon_context.cpp` (branch still at `:219-249`),
  `game_shared/weapon_layer.h`, `tf_scoped_weapon.cpp`, `scope_selftest.cpp`. The design's findings and line numbers still hold (self-test blocks now at `:505-519`).
  The `tf_trigger_selftest.cpp` and `game.cpp` / `player.h` drift is additive, so only rebase offsets change.
- Note from the code: the old branch is `if ( !IsUseable() && cycleOver ) { switch } else { reload }`; when the switch is refused (flag) or fails, it falls to `WeaponIdle` with no
  reload. `Decide` (D2) must keep exactly that shape (the "bot reproduces the old branch" test in 3 pins it).
- Another suite to watch: `tf_weapons_selftest.cpp:2814` checks C4 flags (unchanged). Developer greps all self-tests for reliance on an automatic reload with the default (player)
  layer; only the two blocks of Q-K1 were found by grep (`TestAWP` `LastShotSim` at `tf_trigger_selftest.cpp:2290` has no reserve, unaffected). Any other failure: stop and report.

## 1. Approved decisions

Q-K1 approved (two blocks run under the bot policy, twin player blocks added). Q-K2 bots keep switch and reload. Q-K3 zoom returns after the last bolt for players. Q-K4 no HUD hint.

## 2. Changes

### Fork `redplane/PrimeXT`, branch `tf/p15k-empty-weapon-manual-reload`

| File | Change |
|---|---|
| `game_shared/weapons/tf_empty_weapon.h` (new, header only) | `Owner`, `Policy`, `kPlayerPolicy {false,false}`, `kBotPolicy {true,true}`, `ForOwner`, `OwnerName`, `Action`, `In`, `Decide` (D1, D2); reuses `tf_reload_gate::AutoReloadDue`. |
| `game_shared/weapon_layer.h` | `virtual tf_empty_weapon::Policy GetOwnerEmptyWeaponPolicy() = 0;` + include. |
| `server/server_weapon_layer_impl.{h,cpp}` | implement: `m_pWeapon->m_pPlayer ? m_pPlayer->EmptyWeaponPolicy() : kPlayerPolicy`. |
| `client/client_weapon_layer_impl.{h,cpp}`, `client/weapon_predicting_context.h` | implement from `PlayerState::emptyPolicy` (default `kPlayerPolicy`, never set by prediction code). Any other `IWeaponLayer` implementor found by grep gets the same method (compile-driven). |
| `server/player.h`, `server/player.cpp` | `virtual tf_empty_weapon::Policy EmptyWeaponPolicy() const` (`FL_FAKECLIENT` -> Bot else Player; the test-build `m_iTfDevEmptyOwner` override first); `m_iTfDevEmptyOwner` under `TF_DEV_TESTS`, `-1` in `Spawn`, not saved, not networked. |
| `game_shared/weapon_context.{h,cpp}` | the "no fire button down" branch calls `Decide` once: `Switch` -> existing `GetNextBestWeapon` code (+0.3 s, return) plus `TFEMPTY auto-switch w=<from> owner=bot` log; `Reload` -> existing `Reload()` + `TFRELOADQ auto`; `HoldEmpty` -> `TFEMPTY hold ...` once per empty spell then `WeaponIdle`; `Idle` -> `WeaponIdle`. New unsaved `m_fEmptyHoldLogged`, cleared when clip > 0, in `DefaultDeploy` and `Holster`. Server-only switch stays `#ifndef CLIENT_DLL`, so `Decide`'s `serverSide` is that macro. |
| `game_shared/weapons/tf_scoped_weapon.cpp` | `ReloadPending()`: `m_fReloadQueued \|\| ( clip == 0 && policy.autoReload && !NOAUTORELOAD && reserve > 0 )` (D5). |
| `server/game.cpp` | test build only: `tf_test_emptyweapon <client#> <setup\|owner\|report> <arg>` registered next to `tf_test_nextweapon` (7.2 of the design, `TFEMPTYTEST <single-player\|multiplayer>` prefix, usage and `no such client` messages). Setup cases `a b c d f g` as in design 6.3. |
| `client/tf_trigger_selftest.cpp` | see 3. |
| `client/scope_selftest.cpp` | see 3. |
| `TACTICAL_FORCE.md` | D11: new section "Empty weapon: no automatic switch, no automatic reload for players (P15k)"; edit the P12i, P12q/AWP, P14i, P14p lines; `RetireWeapon` unused note. |

Not touched: engine, FGD, weapon data files (no new weapon), assets, HUD, `delta.lst`, saves, any rules class, `CNpcHuman`. No DB, no env vars, no cvars, no README change.
Existing-test changes: only the two blocks of Q-K1 (approved).

### hl repo (`features/p15k-empty-weapon-manual-reload`, base `main`)

`game/primext` gitlink bump; `plans/.../p15k-.../implementation-plan.md` and `evidence/` (small logs; screenshots only if small, never large ones). The other uncommitted plan folders in the working tree are not staged.

## 3. Test cases

All test build only (`TF_DEV_TESTS`), run via `tf_trigger_selftest` and `tf_scope_selftest` (map loaded), in-memory simulation.

`client/tf_trigger_selftest.cpp`
- `TestEmptyWeaponPolicy`: `ForOwner(Player) == {false,false}`, `ForOwner(Bot) == {true,true}`, `OwnerName` strings; `Decide` over all 2^7 input combinations (serverSide, useable, cycleOver, animOver, clip0, noAutoSwitchFlag, noAutoReloadFlag) x both policies: (a) player never returns `Switch` or `Reload`; (b) bot result equals the old tf-base-124 branch written out in the test (including "switch refused or not useable -> no reload"); (c) `HoldEmpty` only where the bot would act; (d) `Idle` identical for both policies.
- `TestEmptyNoAutoReloadSim` (inside the existing per-weapon-length loop, 3 frame rates): player policy, one round left, fire, then `Lf + 200` idle frames -> `reloadStarts == 0`, clip 0; then R -> reload starts that frame and the clip fills; R during the last-round animation -> queued, starts when it ends; Fire held on empty -> one dry click per press, no reload; no reserve + R -> nothing.
- `TestEmptyRealWeapons`: real contexts USP, Glock17, AK-47, MAC-10, MP7, M3, XM1014: empty with reserve, 3 s idle -> no reload (`m_fInReload`, `m_fInSpecialReload` idle, clip 0); then R -> full magazine (USP 12, AK-47 30, M3 shell by shell); same run with `emptyPolicy = kBotPolicy` -> reload starts by itself when the animation ends. No-reserve variant: weapon stays, no switch request reaches the layer (a counting stub layer records `GetNextBestWeapon` calls on the server-side build path; the in-memory client build cannot switch, so the server path is proven by the server command).
- Changed (Q-K1): blocks at `:505-511` and `:512-519` set `state.emptyPolicy = kBotPolicy` first; check logic unchanged; message prefix "bot:". Twin player blocks are `TestEmptyNoAutoReloadSim`.

`client/scope_selftest.cpp`
- `TestScopedZoomAfterLastRound`: AWP and AR-10 zoomed, last round, reserve 10: player -> `ReloadPending()` false, zoom resumes at the end of the bolt (FOV = zoom FOV, `TFSCOPE resume`), R -> FOV 0 and reload starts; bot -> `ReloadPending()` true, zoom stays down, reload starts by itself; no reserve -> resume under both policies. Also AUG A2 and Dragunov via the shared context (one row each).

Unchanged and must still pass: `AutoReloadDue` truth table, `DecideZoomResume` tables, all queue / R-held tests, P14z `tf_test_nextweapon` and its `static_assert`s, every other self-test.

### Server / rules-class evidence (SP and MP, design 6.3)

Test build `TF_EXPECT_KIND=test`, own worktree and `dist` (never the user's `dist\x64`, never killing the user's game), `scripts\run.bat x64`, `developer 2`.
Each case in single-player (`+map de_dust2_cz`, `CHalfLifeRules`) and on a listen server (`+maxplayers 4`, second client; `CHalfLifeMultiplay`), on client 1 and client 2, via
`tf_test_emptyweapon`, 3 s wait, `report` (PASS/FAIL logged):
A USP empty, no reserve, AK-47 carried (the human's example): USP stays, `TFEMPTY hold reason=no-auto-switch`. B with 24 .45 ACP: no reload, then R -> `TFRELOAD done clip=12`.
C AK-47 empty, USP carried: stays. D USP only: stays, no error. E bot override: A switches (`owner=bot`), B reloads by itself (`TFRELOADQ auto`), `owner auto` restores.
F M3 empty: no shell, R inserts. G AWP zoom returns, R drops it and reloads. H `tf_test_nextweapon` PASS in SP and MP (regression). I `tf_dev_npc_spawn 1`: the NPC still reloads
by itself (`tf_dev_npc_spawn` exists since P15n removed the `tf_npc_spawn` alias at tf-base-124). Plus every self-test with 0 failures. Screenshots of A (USP, `0 / 0` red), B and G, viewed before they are relied on.
Real-build smoke (`build-game.bat x64`): SP and listen server, fire USP empty with and without reserve, wait, R, slot keys; `tf_test_emptyweapon` unknown; no `Host_Error`. Logs go to `evidence/`.

## 4. Build and verify

Clean `scripts\build-game.bat x64` and `scripts\build-game.bat x64 test`; no lint step. Fork PR into `master`, merge, tag `tf-base-N+1`; hl PR bumps the gitlink. Merge own PRs after tests pass (project rule).

## 5. Database / env vars

None. No schema, no diagram, no variables.

## 6. P15j rebase plan

P15j lands first (its tag becomes the new base). Start P15k code from the newest `tf-base-N` at that time; if P15j is still unmerged when I start, branch from `tf-base-124` and
`git rebase`/merge the P15j tag before the PR. Conflict points: `client/tf_trigger_selftest.cpp` (P15j edits `TestModeTable`, `TestAK47Context`, `TestMac10Context` and adds
tests near them; mine edits `:505-519` and adds tests in the per-weapon loop and the run list, so only the run-list call block and offsets can collide) and `TACTICAL_FORCE.md`
(P15j: AK-47 / MAC-10 sections and the Firing-modes list; mine: a new section plus P12i/P12q/P14i/P14p lines). After the rebase: re-run every self-test, since P15j makes
the AK-47 and MAC-10 Semi-capable, so `TestEmptyRealWeapons` rows for those two must be checked in both Semi and Full-Auto (an empty Semi weapon also holds with no auto reload). The MAC-10
chamber (31 rounds) changes only the magazine size the R-reload test expects (read it from the context, not a literal).

## 7. Questions

None blocking. One note for the human: the real-weapon rows of the player's reload tests use the in-memory client layer; the actual `GetNextBestWeapon` refusal on the server is proven only by the
`tf_test_emptyweapon` evidence runs (SP and MP), as the design says.

---

## 8. Implemented (2026-12-03): differences from the plan, results, evidence

Base: tf-base-124, then merged tf-base-125 (P15j: MAC-10 chamber, Semi on the AK-47 and MAC-10). Fork PR and tag: see the hl PR description.

Differences from sections 2 and 3 (all test build only, `TF_DEV_TESTS`):
- `tf_test_emptyweapon` gained two stages: `press <reload|attack|attack2> [s]` (a server-side button hold, because the second client of the listen server has no keyboard in an unattended run;
  `CBasePlayer::m_iTfDevForceButtons` / `m_flTfDevForceUntil`) and `mode <semi|full-auto>` (trigger mode of the weapon in hand), and `setup m` (MAC-10 empty in hand, 90 reserve, USP carried).
  Reason: the coordinator asked for the AK-47 and the MAC-10 in both Semi and Full-Auto after P15j.
- `TestEmptyRealWeapons` runs the AK-47 and the MAC-10 in Semi and in Full-Auto, and every real weapon gets a "Fire held through the last round and 6 s more, no automatic reload" block
  (the P15j developer saw `TFRELOADQ auto` on the MAC-10 held until empty; it is gone for players).
- The Q-K1 blocks: only the `Sim` policy line and the "bot:" message prefix changed; no other existing test changed.
- No changes outside the plan to production code. Files touched in the fork: see section 2 (plus `server/player.cpp` `ItemPostFrame` test-build button hold).

Self-tests (test build, de_dust2_cz, tf-base-125 + P15k): `tf_trigger_selftest` 673/0, `tf_scope_selftest` 132/0, `tf_weapons_selftest` 909/0, `tf_accuracy_selftest` 339/0, `tf_crosshair_selftest` 211/0,
`tf_hud_selftest` 163/0, `tf_minimap_selftest` 122/0, `tf_nav_selftest` 145/0, `tf_npc_selftest` 372/0, `tf_occlusion_selftest` 54/0, `tf_player_anim_selftest` 177/0, `tf_studio_blend_selftest` 19/0 (`evidence/selftests.log`).

Live evidence (worktree `D:\big-projects\hl-wt-p15k`, own dist; ports 27128 / 27127 / 27130, never 27015; multiplayer with `+tf_mode classic`):
- Single-player (`CHalfLifeRules`), `evidence/sp-lines.log`: cases A, B, C, D, F, G, E (bot hook), the AK-47 (C) and MAC-10 (M) in Semi and Full-Auto, MAC-10 fire held until empty, H (`tf_test_nextweapon` PASS): every report PASS.
- Listen server (`CHalfLifeMultiplay`), `evidence/mp-host-lines.log`: the same sequence on client 1 and client 2 (client 2 uses `press`): every report PASS, `tf_test_nextweapon` PASS for both clients.
  Another weapon carried: A, B, C (AK-47 empty, USP carried), E, M. Only one weapon: D.
- `TFRELOADQ auto` appears only in case E (the bot override), once per client; never in the player cases or the held-fire case.
- NPC (case I, `evidence/npc-lines.log`): the Black Ops reloads by itself (`sched=TfReload clip=0` then `clip=30`).
- Real build (`scripts\build-game.bat x64`): single-player and listen server, USP and MAC-10 fired empty with 100 reserve and a carried AK-47: `TFEMPTY hold ... owner=player`, no switch, no automatic reload, R reloads
  (`TFRELOAD done clip=12`), `tf_test_emptyweapon` is `Unknown command`, no `Host_Error` (`evidence/real-build-*.log`).
- Screenshots (not committed, 12 MB, in `D:\big-projects\hl-wt-p15k\shots`): USP empty 0/0 red in hand, AWP zoom back after the bolt with 0/10.
- Cfgs and the runner scripts that produced the logs are in `evidence/` (`gen_cfgs.py` writes the cfgs).
