# P15p phase A (F15.14) — implementation plan

- **Task:** P15p, phase A only (`plans/2026-11-30_2026-12-04/p15p-weapon-animation-set/`). Phase B (F15.15, p_ empty pose: D21-D26) is a separate handoff and is not planned here.
- **Contract:** `architecture-design.md` (approved 2026-12-04, Q-P1..Q-P5 = defaults). Decision numbers D1-D20 below refer to it. Code checked at fork tag `tf-base-132`.
- **Status:** PLAN ONLY, waiting for the human's approval. No branch, build or run yet.

## 0. Working rules (apply when implementing)

- **Separate worktree and dist:** `git worktree add D:\big-projects\hl-p15p -b features/p15p-a-weapon-animation-set main`, then `git submodule update --init` in it (the fork checkout inside it gets `tf/p15p-a-weapon-animation-set` from tag `tf-base-132`). Build the engine in the worktree (`scripts\build-engine.bat x64`), the game with `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64`. Everything runs from `D:\big-projects\hl-p15p\dist\x64`; **never** `D:\big-projects\hl\dist\x64`. The old worktrees `hl-wt-p15j` / `hl-wt-p15k` are not touched.
- **Processes:** I only kill processes I started (tracked by PID); never the human's game.
- **Runs:** always `scripts\run.bat x64 ...` with `TF_NO_MOUSE=1` (no mouse capture, no focus steal), 1600x900 default window, `developer 2`; evidence runs use the test build with `TF_EXPECT_KIND=test`.
- **Skins folder** `D:\big-projects\tactical-force\skins` is read-only: only `build_hk-usp\v_hk-usp.mdl` and `p_hk-usp.mdl` are read, nothing is written there. Models never committed. Large screenshots stay out of git (`evidence/` keeps log excerpts and small/cropped images only; the rest in the git-ignored scratch).
- **Engine:** never edited. **Merges:** merge commits; I may merge my own PRs once tests pass; no branch or repo deletion without the human.
- **Git flow:** (1) fork PR `tf/p15p-a-weapon-animation-set` -> `redplane/PrimeXT` `master`, merge, tag `tf-base-133`; (2) hl PR `features/p15p-a-weapon-animation-set` -> `main` bumping the `game/primext` gitlink to `tf-base-133`.

## 1. Changes

### 1.1 Fork `redplane/PrimeXT` (branch `tf/p15p-a-weapon-animation-set`)

| File | Change | Decision |
|---|---|---|
| `client/render/tf_viewmodel_hand.h` | `kMirrored = false`, comment "P15p: v_ models are right-handed and drawn as is" (the three renderer branches stay, dead) | D1 |
| `game_shared/weapons/tf_weapon_anim.h`, `.cpp` (new) | pure animation set: `Role`, labels, aliases, `Fallback`, `AnimSet`, `Resolve`, `Pick`, `MissingMask`, `DrawRole` / `ShootRole` / `ReloadRole` / `HolsterRole`, `IdleFor`, `kFromSet`, `PackDrawn` / `DrawnOf` | D2, D5 |
| `game_shared/weapons/tf_weapon_switch.h`, `.cpp` (new) | pure switch state machine `OnRequest`, `CompleteDue`, `RequestName` | D12 |
| `game_shared/weapons/tf_weapon_registry.h/.cpp` | trailing `bool namedAnims`; USP row `HKUSP_NAMED_ANIMS`, `lastShotAnim` -1 | D3 |
| `game_shared/weapon_layer.h`; `server/server_weapon_layer_impl.{h,cpp}`; `client/client_weapon_layer_impl.{h,cpp}` | `GetViewModelHeader()`; `GetViewModelSequenceLength` rebuilt on it | D4 |
| `game_shared/weapon_context.{h,cpp}` | `m_fDrawnBefore`, `UsesNamedAnims`, `IsAnimEmpty`, `NamedAnims` (cache keyed by view model), `NamedAnim`, `NamedAnimLength`, `FallbackAnimLength`, `SendNamedShootAnim`, `NamedWeaponIdle`, `HolsterLength`, `StartHolster`, `kFromSet` in `DefaultDeploy` / `DefaultReload`, `HoldsLastShotPose` false for named weapons, `TFWANIM` logs | D4-D11, D19 |
| `game_shared/weapons/hk_usp.{h,cpp}`; `client/events/hkusp_fire_event.cpp` | named-set USP (index enum and `HKUSP_LAST_SHOT_ANIM` removed), `HKUSP_SHELL_UP/FORWARD/RIGHT` constants moved to the header and tuned by eye | D17, AC11 |
| `server/weapons.cpp` (+ `.h` if needed) | clear `m_fDrawnBefore` in `CBasePlayerWeapon::AddToPlayer` (not on a duplicate pick-up); `DEFINE_BASEPLAYERWEAPON_FIELD` | D5 |
| `server/player.{h,cpp}` | `SelectItem( ..., How = Holster )`, `SelectLastItem` via `OnRequest`; `m_pTfPendingItem` (saved), `TF_StartPendingSwitch`, `TF_CompletePendingSwitch`, `TF_CancelPendingSwitch`, `TF_PendingSwitchId`; completion at the top of `ItemPostFrame`; cancels in `Killed`, `RemoveAllItems`, `Spawn`, `DropPlayerItem`/`TF_DropItem`, `SwitchWeapon`, `RemovePlayerItem`, `HideWeapons( TRUE )`, `How::Instant`; `give` (`:4985`) passes `Instant` | D13, D15 |
| `server/client.cpp` | `GetWeaponData`: bit 6 drawn flag; `UpdateClientData`: `cd->vuser3.x = TF_PendingSwitchId()` | D5, D14 |
| `client/weapon_predicting_context.{h,cpp}`; `client/entity.cpp`; `client/ammo.cpp` | `PlayerState::pendingSwitch`, read/write `vuser3.x`; `PostThink` completion; `HandleWeaponSwitch` via `OnRequest`; drawn flag read/write; `TF_PendingWeaponSwitch()`; `WeaponsResource::SelectSlot` passes pending-or-active id | D14, D16 |
| `server/bot/tf_bot_loadout_run.cpp`; `server/game.cpp` | `How::Instant` for loadout and the existing test commands; new `tf_test_weaponanim <client#> <setup\|select\|report> [arg]` (test build only; the `ground` stage belongs to phase B) | D13, 7.2 |
| `game_dir/delta.lst` | `weapon_data_t.m_iWeaponState` 6 -> 7 bits (line 281); clientdata `vuser3[0]` already sent (16 bits), no change | D5, D14 |
| `client/tf_weapon_anim_selftest.cpp` (new) + `client/CMakeLists.txt` | self-test command `tf_weapon_anim_selftest` (test build only) | 6.1 |
| `client/tf_weapons_selftest.cpp`, `client/tf_trigger_selftest.cpp` | the eight approved edits (section 3) | Q-P1 |
| `TACTICAL_FORCE.md` | replace P11g mirror rule and the P11e asset line; new "Weapon animation set (P15p)" section with the "migrating a weapon" checklist; edits to P11c, P11f, P12i A6, P13g, P13t, P14i | D20 |

### 1.2 Repo `hl` (branch `features/p15p-a-weapon-animation-set`)

| File | Change |
|---|---|
| `scripts/import-dev-assets.bat` | `TF_SKINS_DIR` (default `D:\big-projects\tactical-force\skins`), routine `:skin <code>` copying exactly `build_<code>\v_<code>.mdl` and `p_<code>.mdl` to `models\weapons\<code>\`, no hash pin, prints `skin <code>: v_ copied (sha256 <first 16>)`; missing folder/file prints `SKIP skin <code>: <file> not found, the old model stays`, exit code unchanged; one `call :skin hk-usp` after the pinned USP addon rows; header comment lists the variable |
| `CLAUDE.md`, `.claude/agents/{product-owner,architect,developer}.md` | one identical "Weapon models" bullet (Q-P4 wording from the design) in Conventions and in each wiring block |
| `README.md` | USP paragraph, asset-convention line (v_ right-handed, as is), `TF_SKINS_DIR` row in an Environment Variables table |
| `game/primext` | gitlink -> `tf-base-133` |
| `plans/.../p15p-weapon-animation-set/implementation-plan.md` (this file), `evidence/` | plan and phase A evidence (logs, small images) |

No FGD change, no back-weapon row, no ground-row change (no new weapon; USP ground row re-check is phase B AC15). Database: none, no diagram. New environment variable: `TF_SKINS_DIR` (optional, script only).

## 2. Implementation order

1. Worktree + submodule + engine build; baseline: test build, run all current self-tests (record that they pass at `tf-base-132`).
2. Pure headers first (`tf_weapon_anim`, `tf_weapon_switch`) with their tests, then registry/layer, weapon base, USP, server/player, client prediction, delta, test command, docs.
3. Import script, import the new USP models into the worktree dist, self-tests, SP/MP evidence, shell tuning by screenshots, real-build smoke.
4. Fork PR, merge, tag `tf-base-133`; hl PR with the bump; merge when green.

## 3. Test cases

All self-tests are test build only (`TF_DEV_TESTS`); the real build gets a smoke run.

**New `client/tf_weapon_anim_selftest.cpp` (`tf_weapon_anim_selftest`)** — as in design 6.1:
- `TestAnimRoles`: the 11 labels exact and in order; `Fallback` for all 11 (6 fallbacks, 5 none); `DrawRole` 4 combinations; `ShootRole`, `ReloadRole`, `HolsterRole` both branches; `IdleFor` all 8 combinations of (empty, has idle_empty, has shoot_empty), `Hold` only for (empty, no idle_empty, shoot_empty).
- `TestAnimSetResolve`: synthetic headers: all 11 (mixed case "IDLE_Empty"), none, the old USP labels (alias `shoot1`, holster missing), one subset per fallback row, null header.
- `TestDrawnFlagPack`: `PackDrawn` / `DrawnOf` round trip for all 64 `PackNetState` values x 2; `UnpackNetState` ignores bit 6; packed < 128; `delta.lst` says `m_iWeaponState` 7 bits.
- `TestSwitchStateMachine`: every `OnRequest` branch and the 4 `CompleteDue` cases.
- `TestNamedUspSim` (installed new model, SKIP with a line otherwise): first deploy `draw_initial` (seq 3, 1.0333 s, flag set), redeploy `draw` (2), 12 pulls = 11 x `shoot` (5) then `shoot_empty` (6), then `idle_empty` (1) never a held frame, reload from empty seq 8 / 2.6667 s -> 12, with 5 rounds seq 7 / 1.875 s -> 13, empty redeploy `draw_empty` (4), flag cleared + empty -> `draw_empty` (not `draw_initial`), `HolsterLength` 0.4333 loaded and empty, `StartHolster` sends 9 / 10 and cancels a running and a queued reload.
- `TestNamedUspFallback`: no view model header: no animation sent, next attack 0.75, reload 2.7, `HolsterLength` 0, no crash.
- `TestMigratedModelsComplete`: every `namedAnims` row's installed v_ model has all 11 (FAIL naming weapon + missing labels; this is the AC9 report).
- `TestNonMigratedUnchanged`: every other row: `namedAnims` false, `HolsterLength() == 0`, Colt and Glock last-shot hold as before.
- `TestPredictedHolsterSim`: USP + AK-47 contexts driven like `CWeaponPredictingContext`: holster seq 9, next attack 0.4333, fire held -> no shot, complete at next attack <= 0, retarget, cancel -> `draw`, the empty variant (seq 10), AK -> USP instant.

**Replacing an existing test (approved, Q-P1; the eight blocks of design 6.2, nothing else):** `tf_weapons_selftest.cpp:425-431` `TestViewModelHand` -> `TestViewModelNotMirrored` (`static_assert( !kMirrored )`, `cl_righthand` still unregistered); `:254` index guard -> `WEAPON_HKUSP == 16` + USP row `namedAnims`; `tf_trigger_selftest.cpp:2188` USP expects -1; `:2201` Colt half only; `:2228-2247` `namedAnims` rows skipped with a note; `:2858` USP `LastShotPistolChecks` removed (Colt, Glock stay); `:603-604` USP shoot-length rows looked up by name (`shoot`, `shoot_empty`), lengths still 0.3667; `:2196-2197` message text. If any other existing check fails, I stop and report.

**Server and rules classes, SP and MP: `tf_test_weaponanim`** (design 7.2: `setup usp-ak|usp-only|usp-empty|usp-5`, `select <code>`, `report`): covers server `SelectItem` / `SelectLastItem`, pending switch, completion in `ItemPostFrame`, every cancel path, save/restore, with log lines `TFWANIMTEST <single-player|multiplayer>`.

## 4. Evidence plan (SP `+map de_dust2_cz`; MP listen server `+maxplayers 4` + a second client + a SyPB bot)

Test build, each case with `TFWANIM` / `TFSWITCH` log lines and a screenshot judged by eye (design 6.3 cases A-N, Q, plus self-tests and the real-build smoke):

- A first draw `draw_initial`, fire refused 1.03 s; right-handed view model (reference side-by-side with the model's own pose).
- B switch away/back (`holster` then AK draw; back `draw`); C 12 shots -> `shoot` x11, `shoot_empty`, `idle_empty` (screenshot of slide back), stays in hand; D empty -> AK (`holster_empty`), back `draw_empty`; E press 2 mid-holster -> cancel + `draw`; F last request wins, fire held through holster fires nothing; G reload then switch (reload cancelled); H reload from empty 2.667 s -> 12 and with 5 rounds 1.875 s -> 13; I drop mid-holster, death, `give` (no holster, `TFSWITCH cancel`); J re-pick an empty USP into an empty hand (`draw_empty`); K bot holsters, draws, drops (MP only per the bots-MP-only rule; SP covers the same code through the player); L only weapon (no target); M SP save mid-holster / before the first draw, load; N old model only (scratch install, `SKIP skin`, alias animation, instant holster, no crash); Q NPC unchanged.
- The non-trivial SP+MP cases: switch with another weapon carried (USP+AK), pick-up while carrying another weapon, the bot switching.
- USP shells (out to the right), first-person flash at the barrel tip and tracer start: screenshots from the right-handed model, constants tuned by eye until they look right.
- Real-build smoke: SP and listen server: draw, dry fire, reload, switch, drop; `tf_test_weaponanim` and `tf_weapon_anim_selftest` unknown; no `Host_Error`.
- Owner prediction check: a log of `TFANIMSYNC` corrections during switch (no restart or snap on the owner's screen), slot-key switch (predicted) and Q (accepted delay, Q-P3).

## 5. Existing tests touched

Exactly the eight blocks in section 3 (human-confirmed Q-P1). No others.

## 6. Notes found while reading the code (none blocks the plan; I propose to handle them as stated)

1. **D14 `vuser3.x` write location:** in `server/client.cpp` `UpdateClientData` the other `vuser3`/`vuser4` writes (`:2031`) sit inside the `if ( weapon && ...UsePredicting() )` branch. The pending-switch id must be written **outside** it (and be 0 when dead or nothing in hand), or a stale non-zero value would reach the client after the weapon is lost. I will write it unconditionally before that branch. `delta.lst` already sends `vuser3[0]` and `[1]` (16 bits signed), so no delta line is needed for it; only `m_iWeaponState` changes.
2. **Phase A alone shows the old pose on the third-person p_ model:** until phase B the new USP p_ model is drawn at sequence 0 (`idle`), so another player's empty USP looks loaded. Expected and accepted by the phase split; stated so it is not read as a bug in the phase A evidence.
3. **CLAUDE.md, README and the wiring blocks have no handedness/mirror text today** (searched); the rule was only in `TACTICAL_FORCE.md`. So D20's "replace" there is "add" (Q-P4 bullet, README asset line). No conflict, just not a replacement.
4. **Import script on re-run:** the pinned `:row` for the old USP models would copy the old addon model first and `:skin` then overwrites it, every run. Correct, but a second run prints an extra `copied` for the old row. Fine; `:skin` must stay after the USP rows (D18 says so).
5. **`TriggerSwitchFrame` (fire-mode switch) runs before the next-attack gate**, so it must also be refused during a holster (the USP has switch modes). I will gate it on `TF_PendingSwitchId() == 0` on the server and `pendingSwitch == 0` in prediction, and cover it in `TestPredictedHolsterSim`; the design does not state it explicitly (AC7 says fire, reload, zoom).
6. **`IsAnimEmpty` on the client** needs `ItemInfoArray[ m_iId ]` (already used by `iMaxClip()`, `weapon_context.cpp:536`), so no new data path.

I found nothing in the design that is wrong; the points above are additions inside its decisions, not changes to them.

## 7. Approval

- [x] The human approves this plan (2026-12-04, "approve").

## 8. Change during implementation: the drawn flag belongs to the weapon instance (human, 2026-12-04)

Replaces the Q8 default (D5 "cleared in `CBasePlayerWeapon::AddToPlayer`"). `m_fDrawnBefore` starts 0 only when a weapon **instance** is created (the loadout and `give` make new ones, the armoury and map weapons too, a respawning map weapon is a new entity). `AddToPlayer` no longer touches it. A weapon dropped after its first draw keeps the flag (it is the same entity inside the weaponbox, and the flag is saved with it), so a pick-up by the same or another player plays `draw`, never `draw_initial` again. A duplicate pick-up only takes ammo and destroys the dropped instance; the carried weapon keeps its own flag. Paths checked: the G drop and `TF_DropItem`, death drop, `TF_PackWeaponInBox` / `PackWeapon` (same instance), the weaponbox touch, the armoury, the weapon respawn (a new instance = fresh), `RemoveAllItems` / round reset (instances destroyed). Code change: one removed line in `server/weapons.cpp`; self-tests: a fresh instance is 0, `Holster` does not clear the flag, a redeploy after a drop plays `draw`. New test-build stages: `tf_test_weaponanim <n> setup none` and `take` (the weaponbox touch).

## 9. Results (2026-12-04)

- Builds: clean x64 test and real builds. The installed USP model is the latest from the skins folder (`TF_SKINS_DIR`, re-imported before every final pass; the human updated it several times during the work).
- Self-tests (test build, SP map): `tf_weapon_anim_selftest` 61 passed / 0 failed; `tf_trigger_selftest` 666 / 0; `tf_weapons_selftest` 909 / 0; accuracy 339, player_anim 177, hud 163, crosshair 211, scope 132, occlusion 54, bot 377, mode 75, bomb 288, nav 145, corpse 35, npc 372: all 0 failed (`evidence/log-selftests.txt`). The eight Q-P1 edits were the only existing-test changes.
- SP evidence (`log-sp.txt`, `log-sp2.txt`, `log-flag_sp.txt`): cases A, B, C, D, E, F, F2 (retarget to the C4, pending target pressed again), G, H, I (drop mid-holster, death, give), J (drop and pick up), L, M (save mid-holster; save with the USP carried and never drawn), shells and flash; flag rule: fresh -> draw_initial, drop -> take -> draw, a drop with the AK in hand, a fresh `give` -> draw_initial.
- MP evidence (`log-mp.txt`, `log-flag_mp.txt`): listen server, second human client (server-driven cases), a SyPB bot (its own weapon choice holsters, `TFSWITCH ... p=3`); a second player picks up a dropped drawn USP: `draw`; a fresh `give`: `draw_initial`.
- Owner prediction: `TFANIMSYNC` fires only for server-initiated changes (setup, drop auto-select), not for the owner's own slot-key switches, holsters, shots or reloads.
- Fallback run on purpose: `log-caseN-old-model-fallback-ON-PURPOSE.txt` (the old CS USP model installed deliberately: `missing=idle_empty,draw_initial,draw_empty,reload_empty,holster,holster_empty`, shoot by the alias, instant switch, no crash). Every other run uses the new model (shoot seq 5, shoot_empty 6).
- Real build smoke (SP and listen server with a second client): `log-real_sp.txt`, `log-real_mp.txt`: same animations, `tf_test_weaponanim` and `tf_weapon_anim_selftest` unknown, no `Host_Error`.
- USP shells tuned by eye on the right-handed model: `HKUSP_SHELL_UP/FORWARD/RIGHT` = -10 / 13 / 5 (was -12 / 20 / 4); the flash at the barrel tip and the tracer start looked right.
