# P15ci.2: The Classic zombie: implementation plan

Developer, 2026-12-24. Follows `architecture-design.md` (D2.1 to D2.10). The human approved the whole P15ci design on 2026-12-24 ("I only care about the final result"), so this plan was written and then implemented without a stop for approval.

## Branches and PRs

- Fork `redplane/PrimeXT`: `tf/p15ci2-classic-zombie` from `tf-base-348`; PR into `master`, merge, tag `tf-base-349`.
- `hl`: `features/p15ci2-classic-zombie` from `main`: the `game/primext` gitlink bump, `CLAUDE.md` and the four `.claude/agents/*.md` blocks (the Zombie speed exception), `scripts/import-dev-assets.bat`, this plan, the evidence, and the P15ci planning documents that were still untracked (`architecture.md`, `p15ci2` to `p15ci6`).
- Work happens in the worktree `D:\big-projects\hl-p15cg6` (own `dist`, own build folders); the user's `dist\x64` is never used.

## The hand model is not delivered yet

`v_NANO_KNIFE.mdl` re-sequenced to the melee set (`build_zombie-classic\v_zombie-classic.mdl` in the skins folder) [P15ci.7: the human delivered it as `build_knife_zombie\v_knife_zombie.mdl`, installed by `call :skin zombie-classic knife_zombie`] does not exist yet. Everything else is built and tested; the task runs on the design's logged fallback: the knife's own v_ model is drawn, `TFZOMBIE warning: hand model ... is missing` is logged once at precache, `TestMeleeModelsComplete` prints a SKIP for the hand. When the human delivers the model: run `scripts\import-dev-assets.bat` (the `call :skin zombie-classic` line installs it), nothing else changes (the class row already names `models/weapons/zombie-classic/v_zombie-classic.mdl`); `TestMeleeModelsComplete` then checks its six sequences and the evidence screenshots of the first-person hand are re-taken. The model's lengths may differ from the knife's, which the code reads from the model (the fallback lengths only matter when the model cannot be read).

## Changes (fork, `game/primext/`)

New:
- `game_shared/tf_zombie_class.{h,cpp}`: the class table (`Def`, `HealRow`, `SkillRow`, `Table`, `Find`, `FromPhysKey`, `HandModelFor`); the Classic row.
- `client/tf_zombie_hud.{h,cpp}`: the `TFZombie` message, `DisplayHealth`, `DisplayArmour`.

Changed:
- `game_shared/tf_zombie_rules.{h,cpp}`: `kMaxWireHealth`, `ClampHealth`, `StockHealthByte`, `HealClock`, `HealStep`, `MaxSpeedCvarRaise`.
- `game_shared/weapons/tf_speed.{h,cpp}`: `kZombieClassicRunSpeed` 250, `kZombieClassicSkillSpeed` 275, `kZombiePhysKey`, `FactorsFromKeys`, two `static_assert`s.
- `game_shared/playermove.cpp` (`PM_Duck` reads both keys), `client/weapon_predicting_context.cpp` (the run factor from both keys).
- `game_shared/weapon_layer.h`, `client/client_weapon_layer_impl.{h,cpp}`, `server/server_weapon_layer_impl.{h,cpp}`: `GetOwnerPhysValue`, `ModelFileExists` (non-pure, default nullptr / true).
- `game_shared/weapons/knife.h` (`ViewModel()`, `WorldModel()` from the key), `game_shared/weapon_context.cpp` (an empty world model string = no third-person model), `game_shared/weapons/tf_melee_weapon.cpp` (the zombie draw sound).
- `game_dir/delta.lst`: `health` 10 -> 14 bits.
- `server/tf_zombie_server.{h,cpp}`: `ClassOf`, `Precache`, `PlayerModelInstalled`, `PlayerModelPath`, `Zombify`, `Humanize`, `SyncPhysKey`, `SpeedFactor`, `Frame` (healing, sv_maxspeed, TFZombie), `SendState`, `HandDef`, `PainSound`, `DeathSound`, `RefusesPickup`, `WeaponBanned`, `ApplyLoadout` (zombie), the dev heal counters.
- `server/gamerules/tf_zombie_mode.{h,cpp}`: the zombie model key / path, `AllowsWorldPickup`, `AllowsLoadoutChange`, `MoveToSide`, `WeaponBanned` (melee only for a zombie), `OnRoundPlayer` -> `Humanize`.
- `server/player.{h,cpp}`: `m_tfZombieClass` (saved), `Pain` / `DeathSound` hooks, the speed factor, the key sync in `PostThink` and `Killed`, the stock `Health` byte clamp.
- `server/client.cpp` (`tf_zombie_server::Frame`, `Precache`), `server/user_messages.{h,cpp}` (`TFZombie`), `server/tf_vip_server.cpp` (`RefusesPickup` asks the zombie rule), `server/tf_player_melee.cpp` (`HandDef` sounds), `server/tf_ghost_server.{h,cpp}` (`DevGrantActive`, test build).
- `client/hud_msg.cpp`, `client/hud.cpp`, `client/health.cpp`, `client/hud_panels.h`, `client/hud_panels_draw.cpp` (the HP row shows up to 9999: `kMaxHealthDisplay`; `DisplayValue` and its existing test are untouched).
- `client/tf_zombie_selftest.cpp`, `client/tf_melee_selftest.cpp` (hand model of every class in `TestMeleeModelsComplete`), `server/tf_zombie_test.cpp`; `client/CMakeLists.txt`, `server/CMakeLists.txt`; `TACTICAL_FORCE.md` ("The Classic zombie (P15ci.2)").

hl: `scripts/import-dev-assets.bat` (the ZP model as `models\player\zombie\zombie.mdl`, six TFM sounds under `sound\zombie\classic\`, `call :skin zombie-classic`), `CLAUDE.md` and the four `.claude/agents/*.md` (the "Zombie exception (P15ci.2)" sentence in the speed rule).

No weapon is added (the hand is the knife): no FGD, catalogue, ballistics, back-weapon or ground row. `tf_version.h` is not touched. No database, no environment variable.

## Deviations from the design (small, listed in the PR)

- `HealClock` carries `quietSince` as well as `lastTick` (the design's one-field struct could not tell "still for 3 s" from "still now"); `HealStep` takes the P15cf.7 still flag and the time of the last hurt as the design says.
- The sounds live under `sound/zombie/classic/` (the design text says both "code-based `sound/zombie/<class code>/`" and `sound\zombie\classic\`; the literal folder won).
- `IWeaponLayer` gains two non-pure virtuals (`GetOwnerPhysValue`, `ModelFileExists`) so the shared knife code reads the physics key and the file system on both sides; the design said "Server and client read the same physics key" without naming the mechanism.
- `Humanize( pl, why )` takes the reason for the log line.
- `DecideRound` still passes `selected = false` (P15ci.3 owns the selection): a round with test-made zombies and no human left is not decided by `DecideZombie` (it returns none), so evidence runs keep one human alive.

## Test cases

New `tf_zombie_selftest` cases: the class table (one row Classic, code, model key, health 2500 / 1000 / 8000, fits the wire, speeds 250 / 68.75 / crouch factor and the 54.03 u/s, heal row, skill row, hand model and keys, every sound path set and under 64 characters, unique codes and keys, `Find` out of range); `FromPhysKey` ("1", "1s", nullptr, "", "0", "x", "11", "1S", "s") and `HandModelFor`; `ClampHealth` (0, -5, 1, 2500, 8191, 8192, 9000, 2e9), `StockHealthByte` (-1, 0, 100, 255, 256, 2500), `kMaxWireHealth`, the zombie HUD with no message; `HealStep` (3 s still: nothing early, +300 at 3 s, the next 3 s later; hurt restarts the stretch; moving resets it; capped at the start health and 0 at or above it; dead gives 0 and resets; NaN time gives 0 and leaves the clock), `MaxSpeedCvarRaise`; `FactorsFromKeys` (run 250, crouch factor, 275 in skill, plain keys, the ghost key wins, ghost-only unchanged), the knife's 250.00 top speed, the 54.03 crouch, the walk and crouch silent, the freeze and death, the footstep rule.

New server `tf_test_zombie zombify [n]` (a human with a rifle, a grenade, the knife and armour becomes a zombie in place: origin within 1 u, stance kept, side Zombie, only the knife selected, armour 0, no ammunition, health and max 2500, the key names the hand, the view model is the hand (or the knife's own with no hand model), no third-person weapon model, model key zombie, key tfzm 1; a give of a rifle and a grenade is refused, armoury / weapon box / armour pick-ups are refused, the mode bans every class but melee, no loadout change or world pickup, a loadout applied keeps only melee; every other player is still a human; `Humanize` reverses side, class, look model and key), `speed [n]` (maxspeed and key of every player against the rule, the zombie's exactly 250, sv_maxspeed at least 275), `heal arm|check [n]` (the first heal at least 3 s after the stretch started, health = start + 300 per heal, never above the start health).

Existing tests changed: none (the HUD `DisplayValue` clamp test is untouched; the melee model test gained cases, not edits).

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE`)

Self-tests, `tf_test_zombie zombify | speed | heal`, a zombie run at 250.0 u/s, walk 68, crouch 54.0 (host and a second client), the HUD at 2500 and 1500, a zombie from the side and the front, a killed zombie on the floor, the next round (everybody a human again), a real-build smoke run with `+tf_mode zombie` and the unchanged single-player smoke. Paths are in the PR.

## Results (2026-12-24)

Test build, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, scratch `TF_LOADOUT_DIR` (`.tools\loadout`), own dist in `D:\big-projects\hl-p15cg6`, 1600x900, `de_dust2_cz`, `+tf_mode zombie`. Run scripts, filtered log lines, screenshots and the smoke logs are in `evidence/` (`run_ci2a.sh` to `run_ci2d.sh`, `run-a-lines.txt` to `run-d-lines.txt`, `selftests.txt`, `shots/`, `smoke-real-*`). PR in the fork: redplane/PrimeXT#349, tag `tf-base-349`.

- **Self-tests** (`evidence/selftests.txt`): `tf_zombie_selftest` 99 passed 0 failed (62 of P15ci.1 + 37 new); `tf_melee_selftest` 168; `tf_create_server_selftest` 111; `tf_map_vote_selftest` 82; `tf_mode_selftest` 267; `tf_handshake_selftest` 29; `tf_server_list_selftest` 39; `tf_team_choice_selftest` 30; `tf_ghost_selftest` 112; `tf_bot_selftest` 1300; `tf_vip_selftest` 72; `tf_hud_selftest` 239; `tf_nametags_selftest` 119; `tf_playermarks_selftest` 76; `tf_spectate_selftest` 43; `tf_intermission_selftest` 18; `tf_loadout_selftest` 355; `tf_locked_rules_selftest` 37; `tf_map_capacity_selftest` 27; `tf_version_selftest` 33; `tf_killcam_selftest` 307; `tf_shield_selftest` 79; `tf_armour_selftest` 47; `tf_damage_kind_selftest` 19; `tf_view_tilt_selftest` 28; `tf_scope_selftest` 166; `tf_accuracy_selftest` 413; `tf_grenade_selftest` 184; `tf_trigger_selftest` 996; navmesh 233, nav 184, nav danger 66: all 0 failed. `tf_weapons_selftest` 1301 passed, 4 failed: the same four P13l / P13p missing-file cases as the P15ci.1 baseline (unchanged). Two more selftests that P15ci.1 did not run each fail one M4A1 case that depends on the installed M4A1 model (`tf_weapon_anim_selftest` 198 / 1, `tf_viewmodel_style_selftest` 87 / 1); both lines are in the logs of P15ao, P15aq.1, P15ar and P15as (before this work).
- **Server** (`run-a-lines.txt`): `tf_test_zombie zombify` 24 passed 0 failed on the host and on a bot (a human with a rifle, a grenade and armour becomes the zombie in place within 1 u, holds only the knife, health 2500, key tfzm 1, model `zombie`, a give / armoury / weapon box / armour are refused, a loadout keeps only melee, `Humanize` reverses it); `tf_test_zombie speed` (every zombie exactly 250.00, every other player against the rule, `sv_maxspeed` at least 275); `tf_test_zombie heal arm|check`: `TFZOMBIE heal player=1 +300 health=2300` 3.35 s after he stood still and unhurt, then `+200 health=2500` (capped at his start health), 3 passed.
- **Speed** (`run-b-lines.txt`, `run-c-lines.txt`): the host as a zombie runs at 250.0 u/s (`TFSPEEDLOG v=250.0 max=250`), walks (the walk key) at 68.0 and crouches at 54.0 u/s; a second human client (player 2) as a zombie runs at 250.0 u/s with no prediction message in his log.
- **Screenshots** (`shots/`): `zombie-first-person-hands-hud-2500.jpg` (the HUD shows 2500, the hands are the knife's own: the fallback), `zombie-side-and-hud-2500.jpg`, `zombie-front.jpg` (the zombie model), `killed-zombie-on-the-floor.jpg` (a killed zombie lying on the floor, HUD 1500 of the host zombie), `next-round-human-again.jpg` (the next round: HUM 1, health 100, the human hands).
- **Next round** (`run-d-lines.txt`): `TFZOMBIE round-end winner=human why=time-up`, then `TFZOMBIE humanize player=1 reason=round` and `player=2` (the zombie that died too), keys back to 0, `tf_test_zombie look` 15 passed (every player a Human with his look model), `speed` 9 passed.
- **Real build** (`BUILD_KIND` game): `+maxplayers 8 +tf_mode zombie +tf_bot_quota_mode fill +tf_bot_quota 6 +map de_dust2_cz` for 150 s: quiet `engine.log` (58 lines), no Host_Error / Sys_Error / crash (`smoke-real-zombie-engine.log`); single-player `scripts\smoke-map.bat de_dust2_cz 40`: `logcheck: engine log OK (0 warnings)` (`smoke-real-sp.txt`).
- Not run: the real build has no zombie (P15ci.3 makes them); the hand model (not delivered); a human infecting another (P15ci.3).
