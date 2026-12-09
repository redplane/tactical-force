# P15aq.3 implementation plan: change the loadout in a match with B

- **Task:** `plans/2026-12-07_2026-12-11/p15aq3-loadout-ingame-change/` (description.txt, architecture-design.md; goal `../p15aq-inventory-loadouts/goal.md`).
- **Approval:** the gate is waived for this task (human, 2026-12-09: "continue, I care about the final result"); this plan is written and then implemented at once.
- **Base:** `hl` `main` at `d053876`; fork `redplane/PrimeXT` tag `tf-base-175` (gitlink `8604a09`). Worktree `D:\big-projects\hl-p15aq3` (own `dist\x64`, own `.tools`).
- **Branches / PRs:** fork `tf/p15aq3-loadout-ingame-change` from `tf-base-175`, PR #177 into `master`, merged, tagged `tf-base-176`; `hl` `features/p15aq3-loadout-ingame-change` from `main`, gitlink bump + plan + evidence. **No menu fork change** (the in-game variant is our `menu/` code; the engine's own `KEY_GetBinding`, `GetCvarString` and `ClientCmd` are enough), so no `tf-menu-base-3`.

## 1. Changes (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/tf_loadout_choice.{h,cpp}` | pure: `kChangeRadius` 393.7, `kApplyCooldown` 0.5, `kStatusInterval` 0.25, `Verdict`, `Event`, `ChangeFacts`, `DecideChange`, `ApplyCooldownOver`, `VerdictName`, `VerdictText`, `WeaponAction`, `WeaponActionFromButtons`, `WeaponActionName`, `WireTag`, `UiState`, `ParseState`, `UiStatusLine`, `UiCanApply` |
| `server/tf_loadout_server.{h,cpp}` | `NoteWeaponAction` (the latch), `CurrentVerdict`, `SendStatus`, `ThinkStatus`, `Apply` (+ `ApplyResult`), `ClientCommand` (`tf_loadout_apply <wire>`, `tf_loadout_status`); `PlayerState` keeps the wire last equipped; `PlayerSpawn` stores the spawn time and the buttons of the spawn frame |
| `server/player.{h,cpp}` | members `m_flTfLastApply`, `m_flTfNextStatus`, `m_iTfVerdictSent`, `m_flTfSpawnTime`, `m_iTfSpawnPressed` (not saved); the one hook in `CBasePlayer::ItemPostFrame`; `ThinkStatus` in `PostThink`; the test-build forced buttons count as a new press |
| `server/client.cpp` | `ClientCommand` forwards `tf_loadout_apply` / `tf_loadout_status` |
| `server/gamerules/tf_mode.h` | `ITfGameMode::AllowsLoadoutChange` (default true: OQ-B) |
| `server/user_messages.{h,cpp}` | `gmsgTFLoadout` (4 bytes: verdict, event, short wire tag) |
| `client/tf_loadout_client.{h,cpp}`, `client/hud.cpp` | message hook, cvar `tf_loadout_state`, commands `tf_loadout_menu` (B), `tf_loadout_status`, `tf_loadout_apply`, `TF_Loadout_VidInit` |
| `menu/tf_loadout_menu.{h,cpp}`, `menu/tf_menu_style.h` | in-game lines (in use, server verdict, Use now, hint), `Draw` polls the cvar, `OnUseNow`, the bound key closes the screen, `menu_tfloadout_ingame`; test build: `tf_dev_loadoutmenu use` / `key` |
| `game_dir/gfx/shell/kb_def.lst`, `kb_act.lst` | `b` -> `tf_loadout_menu`, label in the Controls screen |
| `client/tf_loadout_selftest.cpp`, `server/tf_loadout_test.cpp` | tests below |
| `TACTICAL_FORCE.md` | "Loadouts: the B change (P15aq.3)" |

Deviations from the design (small, each for a stated reason):
1. `TFLoadout` carries a third field, a 16-bit tag of the wire the server equipped. The acceptance criterion "the loadout in use is marked" needs it: the server only knows the wire, never a tab number, and the userinfo cannot say which tab was equipped. The screen tags the wire of each of the three tabs and marks the match. Without it a reopened screen could not tell the tab in use from the tab chosen.
2. The latch hook runs after the test-build forced-button block (still before every weapon gate), so a forced press in the grenade / throw evidence counts as a new press like a key.
3. Attack presses during the freeze time of a bomb-defuse round do not lock (the freeze strips attack, so the weapon cannot act); a reload or fire-mode press does. The press that respawns a player in multiplayer (same frame) does not lock the new life.
4. `Apply` of the loadout already in use does nothing (no strip, no refill) and answers a plain status; a bot's apply is ignored.

## 2. Test cases

Client self-test (`tf_loadout_selftest`, test build): `TestLoadoutWeaponAction` (each of attack, attack2, reload, fire-mode alone; the priority; use, jump, duck, movement, turning, run, score and none = None; names), `TestLoadoutChangeRule` (all good; each condition alone; the order; 0, 393.7 allowed; 393.71, 394, the next float above, NaN, -1 = TooFar), `TestLoadoutChangeCooldown` (0.49 s refused, 0.5 s allowed, first apply, a clock that went back), `TestLoadoutVerdictText` (every verdict a name and a text, the description's texts, out of range), `TestLoadoutUiState` (parse, damaged texts, the status line, Use now only for Allowed, the wire tag).

Server `tf_test_loadout <client#> <stage>` (SP and MP; `Press` runs the real `ItemPostFrame`): `change`, `change-empty`, `refuse-shot`, `used-dryfire`, `used-reload` (full and partial magazine, then a weapon switch), `used-scope`, `used-firemode`, `used-pin` (then holstered), `used-throw-setup` / `-report`, `used-c4` (MP bomb defuse), `free-switch`, `free-move` (also damage), `free-use`, `free-drop`, `held-at-spawn`, `refuse-far` (394 u, straight up, 424 u diagonal), `edge`, `twice`, `same`, `again`, `respawn`, `levelchange`, `not-playing`, `mode`, `bot-apply`, `latch-round-setup` / `-report` (MP bomb defuse round restart).

Menu (test build `tf_dev_loadoutmenu`): `place`, `remove`, `profile-*`, `filter` refused in game, `tab` accepted, `use`, `key b`.

Existing tests touched: none changed. Database, API, env vars: none (`TF_LOADOUT_DIR` already exists).

## 3. Evidence plan

Worktree dist, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, `TF_EXPECT_KIND=test`, 1600x900: SP and MP (listen server, second client) stage logs; screenshots of the B screen (allowed, locked after a shot, too far, after Use now with the new weapon in hand); the keyboard path (`bind b tf_loadout_menu`, `tf_loadout_menu`, `tf_dev_loadoutmenu key b`); the real build smoke run (one accepted change, one refusal).

## 4. Implementation notes and results

Deviations from the plan above, none changing behaviour: B is also bound by a one-time migration (`TF_MigrateBinds`, `tf_binds_version` 3: bind B only when no key is bound to `tf_loadout_menu`), because `kb_def.lst` only reaches "Use defaults" (an existing config keeps its binds; the Valve install's `config.cfg` is what a fresh dist reads, so a fresh evidence dist showed B unbound until the script bound it). `tf_loadout_apply` quotes the wire (the engine tokenizer splits an unquoted argument at every comma: found by the first SP run, which equipped nothing).

Results (worktree dist, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, `TF_EXPECT_KIND=test` / `game`, 1600x900, only worktree processes):
- Builds: `build-game.bat x64 test` and `build-game.bat x64` clean (the real build has no test code).
- `tf_loadout_selftest: 129 passed, 0 failed` (`log-sp-stages.txt`; 5 new tests with 44 new checks, no existing test changed).
- Server stages: SP 24 ok / 0 FAIL (`log-sp-stages.txt`), MP listen server 25 ok / 0 FAIL (`log-mp-stages.txt`, includes `bot-apply`), MP bomb defuse (`log-mp-bomb-defuse.txt`: `used-c4`, `bot-apply`, `held-at-spawn`, `latch-round-setup/report` across `tf_dev_round_restart`, `change`, `refuse-shot`, `respawn`) 9 ok / 0 FAIL. No `Host_Error` / `Sys_Error` anywhere.
- Screens (`sp-*.jpg`, `mp-*.jpg`, `mpbomb-*.jpg`, 800 px, checked against the `TFMENUSTATE` lines): allowed with the in-use tab marked, tab 2 chosen with Use now enabled, after Use now (AWP in hand), locked after a shot (chosen tab kept for the next spawn), locked past 10 m, the multiplayer game running behind the screen (a second human's apply is processed while the screen is open, `log-mp-visual.txt`), the screen open across a bomb-defuse round restart (locked before, allowed again after, new round).
- Real-build smoke (`real-build-sp-smoke.txt`, `real-build-sp-refuse-smoke.txt`, `real-build-mp-smoke.txt`, `real-*.jpg`): SP one accepted change (`TFLOADOUT change ... applied=1`, then `equip why=change`), SP one refusal after an attack (`verdict=weapon-used`), MP both on a listen server with a second human.

Known limits: the keyboard (B) and mouse (tab, Use now) paths cannot be pressed in an agent run (no focus, no mouse): the runs call the commands the key and the button queue (`tf_loadout_status` + `menu_tfloadout_ingame`, `tf_loadout_apply`), because a command a DLL queues with `ClientCmd` runs only after the whole `+exec` script. `tf_loadout_menu` itself was run (log `TFLOADOUT client key`) and the key-closes-the-screen path is `tf_dev_loadoutmenu key b`. In single-player the engine pauses behind the open screen, so a weapon cannot be used while it is open (SP refusal evidence uses an attack before the screen). The human should press B, click a tab and Use now once.

## 5. P15aq.3b: client weapon table fix (found by the human in the real build)

Bug: after any loadout equip the client had the weapon bits but an empty weapon table: no ammo HUD, every slot key `TFSLOT ... reason=empty`. It was there from the first spawn (P15aq.1), in SP and MP. Root cause: `tf_loadout_server::Strip` called `UpdateClientData()`; at the first spawn that runs inside `Spawn()`, before the client can receive, and it used up the one-time `WeaponList` / `ResetHUD` / `InitHUD` messages. Fix (PrimeXT PR #178, tag `tf-base-177`): remove the call. Regression test `tf_test_clientsync` (client weapon table == weapon bits): `FAIL bits=4 table=0` without the fix (`hudfix-log-t-sp-unfixed.txt`), `ok` with it after spawn, respawn / bomb-defuse round restart and Use now (`hudfix-log-t-sp.txt`, `hudfix-log-t-bomb.txt`), slot 2 and slot 4 select the pistol and the grenade each time. Real build (`hudfix-log-r-sp.txt`, `hudfix-log-r-bomb.txt`) shows the same selects. Screenshots `hudfix-*.jpg` show the health / ammo HUD and the pistol / grenade in hand (checked). Why it was missed: my evidence scripts never pressed a slot key or looked at the HUD.

## 6. P15aq.3c: B does nothing when the change is not allowed (human decision 2026-12-09)

Human: "When the loadout cannot be changed in game, press B will do nothing. For now the loadout menu still displays." (replaces the OQ-G assumption that a refused change still opens the screen). `Menu_f` now only asks the server (`tf_loadout_status`) and remembers that B was pressed; the `TFLoadout` reply opens the screen (`menu_tfloadout_ingame`) only on an Allowed verdict (`tf_loadout_choice::ShouldOpenOnB`), within 1 s; a stale client verdict never opens it. Locked, dead, too far, no spawn point, mode, or no reply: nothing happens. Main menu and Esc menu entries unchanged (the Esc entry still shows the read-only screen with the refusal text, which is inconsistent with B; left as decided). Fork branch `tf/p15aq3c-b-locked-noop` from `tf-base-177`, tag `tf-base-178`. Tests: `TestLoadoutBKey` (self-test), log `TFLOADOUT client B decision=open|nothing`, scripted SP and MP runs with screenshots (`bkey-*`).
