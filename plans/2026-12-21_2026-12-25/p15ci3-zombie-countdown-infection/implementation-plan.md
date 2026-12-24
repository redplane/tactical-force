# P15ci.3: The Zombie round: implementation plan

Developer, 2026-12-24. Follows `architecture-design.md` (D3.1 to D3.10). The human approved the whole P15ci design ("I only care about the final result"), so the plan was written and then implemented without a stop for approval.

## Branches and PRs

- Fork `redplane/PrimeXT`: `tf/p15ci3-zombie-countdown-infection` from `tf-base-350` (rebased onto the self-test fix); PR into `master`, merge, tag the next free `tf-base-N` (tags fetched again before tagging).
- `hl`: `features/p15ci3-zombie-countdown-infection` from `main`: the `game/primext` gitlink bump, `scripts/import-dev-assets.bat` (23 rows), this plan, the evidence.
- Work in the worktree `D:\big-projects\hl-p15cg6` (own `dist`); the user's `dist\x64` is never used. The spawn change (P15ci.7) is another developer's: no spawn function is touched.

## Changes (fork, `game/primext/`)

- `game_shared/tf_zombie_rules.{h,cpp}`: `ZPhase`, `kCountdownSeconds`, `WirePhase`, `CountdownSoundFor`, `CentreText`, `FirstZombieCount`, `PickFirstZombies`, `FirstZombieHealth`, `InfectsOnHit`, `HumanDamageHurtsZombie`, `SidesMayHurt`, the infected / appear / win sound tables.
- `game_shared/tf_mission_result.h`: `Result::ZombieWin` 3, `HumanWin` 4 (appended).
- `server/gamerules/tf_team_round_mode.{h,cpp}`: hooks `OnRoundTick`, `JoinsLateRound`, `CheckRoundNow`; `tf_team_mode.h`: `SendMissionResults` virtual. Behaviour of the other modes unchanged.
- `server/gamerules/tf_zombie_mode.{h,cpp}`: countdown, selection, `FPlayerCanTakeDamage`, `JoinsLateRound`, `DecideRound` with `selected`, `OnRoundEnded` (win sound), `SendMissionResults` (winner image), `CheckRound`, `LivePhase`.
- `server/tf_zombie_server.{h,cpp}`: round state, round sounds (precached when installed), `SelectFirstZombies`, `OnMeleeHit`, `Infect`, `NoteGrenadeDamage`, the TFZombie phase and countdown bytes.
- `server/tf_player_melee.cpp` (the infection hook), `server/player.cpp` (grenade log).
- Client: `tf_zombie_hud.{h,cpp}` (phase, countdown, centre text), `hud_redraw.cpp` (draw call), `hud.h` / `hud_mission_result.cpp` (two more images), `death.cpp` (the `d_zombie_infect` icon falls back to `d_crowbar`).
- Tests: `client/tf_zombie_selftest.cpp` (+43 cases), `server/tf_zombie_test.cpp` (`round`, `infect`, `damage`, `flash`, `frag`, cvars `tf_dev_zombie_countdown`, `tf_dev_zombie_pick`). No existing test changed.
- `TACTICAL_FORCE.md` section "The Zombie round".
- hl: `scripts/import-dev-assets.bat`: 23 plain rows (countdown 1-10, infected x4, appear x5, two win sounds, two win images), total 428.

No weapon is added (no FGD, catalogue, ballistics, back or ground row). No database, no environment variable, `tf_version.h` untouched.

## Deviations

- The kill-feed hand icon: `hud.txt` is the stock Valve file (not ours), so `d_zombie_infect` has no sprite; the client uses `d_crowbar` as the stand-in.
- The infected cry is played on the victim's entity (he and those near him hear it), the countdown, appear and win sounds are global.
- Win images are new `TFMission` values 3 / 4 shown to every human client.
- `tf_test_zombie look` (P15ci.1) assumes nobody is a zombie: run it before the selection.

## Results (2026-12-24)

Test build (`TF_EXPECT_KIND=test`), own dist in `D:\big-projects\hl-p15cg6`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, 1600x900, `de_dust2_cz`, `+tf_mode zombie`, on `tf-base-351` (P15ci.7 random spawns) after the rebase. Scripts `run_ci3a.sh` to `run_ci3d.sh`, filtered logs and screenshots are in `evidence/`.

- **Self-tests** (`evidence/selftests.txt`): `tf_zombie_selftest` 142 passed 0 failed (99 + 43 new); `tf_weapons_selftest` 1305, `tf_weapon_anim_selftest` 199, `tf_viewmodel_style_selftest` 88: all 0 failed (the fix of tf-base-350); the other 34 suites (`tf_bomb_selftest` 325 included) 0 failed, same counts as P15ci.2.
- **Countdown**: `run-a-countdown-lines.txt`: `n=20` to `n=11` `sound=none`, `n=10` to `n=1` `sound=zombie/countdown/<n>.wav`, then `select` and an appear sound; screenshots `countdown-15.jpg`, `countdown-10.jpg` ("Zombies appear in N" in the centre; small console font), `selection-first-zombie.jpg`.
- **Selection**: 6 players `count=1` (health 7500), 10 players `count=2` (8000 each), 3 players 4500 (`run-b-lines.txt`).
- **Infection** (`tf_test_zombie infect`, through the real slash and stab code): armoured (Kevlar + Helmet, `armour=100` logged before) slash, unarmoured slash and armoured stab all infect at once: Classic 2500 HP, armour 0, one weapon (the hand), no death, +1 frag; the last human ends the round in the same frame (`TFROUND end winner=rebel why=humans-infected`, `TFMISSION ... image=zombie_win`). Kill feed screenshot `infect-armoured-killfeed.jpg`.
- **Damage**: `tf_test_zombie damage` 12 passed (same side never, also with `mp_friendlyfire 1`; human on zombie yes; zombie on human refused; self and world yes). Flashbang at 2 m: zombie loses 12 HP, armour untouched, push 0, a human 2 m from the blast takes 0; frag at 2 m: 118 HP, push 59.06 u/s (the 1.5 m/s limit), the other human 0 (`TFZOMBIE grenade` lines).
- **Who wins**: zombies (humans-infected), humans by clock (time-up), humans by every zombie dead (zombies-eliminated): the images and sounds in `run-b-lines.txt`, screenshots `zombies-win-image.jpg`, `humans-win-*.jpg`.
- **Late joiner**: a second client joined 26 s into a 45 s countdown: `TFROUND late-join player=6 into=26.3 spawn=1` (`run-c-lines.txt`). A joiner after the selection in a round with one human restarts the round by the existing P15ce.1 rule (`TFROUND void why=joiner`); the "waits for the next round" branch (two or more humans) is the unchanged base code; it was run afterwards with three real clients (2026-12-24, `evidence/addendum-late-join.md`, runs `run_ci3e.sh` several living humans and `run_ci3f.sh` exactly two): the joiner after `TFZOMBIE select` gets `TFROUND late-join ... spawn=0 (waits for the next round)` and `TFSPECTATE start`, the round is not restarted (no `TFROUND void`), and at the next round he spawns as a human with his look at a random CSDM spawn. No code change.
- **Real build**: Zombie match with 5 bots for 100 s: no Host_Error / Sys_Error / crash (`smoke-real-zombie-engine.log`; the quiet real log shows no TF lines); single-player `scripts\smoke-map.bat de_dust2_cz 40`: `logcheck: engine log OK (0 warnings)`.
- Note: `tf_test_zombie look` (P15ci.1) reports 3 failures once a zombie exists (it assumes all humans); in `selftests.txt` it ran after the selection. It is not a regression.
