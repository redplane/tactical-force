# P15e — Bomb sites, planting, the planted bomb, defusing, the explosion: implementation plan

- **Result:** fork PR https://github.com/redplane/PrimeXT/pull/118 merged, tag **`tf-base-117`** (fork master `e7e4a36c`); the hl PR bumps the `game/primext` gitlink to it.
- **Phase:** plan (pre-approved by the main session, the human's approver, because it follows `architecture-design.md`), then implemented in the same run. Feature F15.5.
- **Code read at:** fork `tf-base-116` (fork master `9aa2bb06`), hl `main` `ad13806`. Branches: fork `tf/p15e-bomb-plant-defuse` from `tf-base-116`; hl `features/p15e-bomb-plant-defuse` from `main` (not stacked: P15a to P15d are merged).
- **Where I work:** `D:\big-projects\hl\.tools\p15e\` (fork worktree `fork\`, hl worktree `hl\`, run dir `run\`, build dirs `.tools\build\primext-x64-p15e-<kind>`). Never the user's `dist\x64`. MP ports `-port 27515` (server) and `27516` (second client). The C4 sounds and the glow sprite were imported in P15d (`scripts\import-dev-assets.bat`, SHA-pinned, never committed); this task adds no import row.
- **Not touched:** `p14v-ak47/`, `p14w-mac10/`, `p14x-aug-a2-hold-check/`, `goal.md`.

## 1. Changes against the design (found while reading the code; none material)

Sections 3 to 7 of the design are binding. Details forced by the code at `tf-base-116`:

1. **The C4 is semi-only** (`kSemiOnly`), so `PrimaryAttack` runs once per click (the trigger latch). The arming is therefore driven per frame from the weapon's `ItemPostFrameBegin()` hook (server only): `PrimaryAttack` calls `tf_bomb::PlantStep` (the start), `ItemPostFrameBegin` calls it again every frame while arming (continue, drop animation, plant, cancel on release or leaving the zone). `WeaponIdle` is not needed for the release check. `Holster`, death and disconnect call `tf_bomb::PlantAbort`.
2. **Freeze:** the server sets `pev->maxspeed` to `tf_speed::kFrozenSpeed` (1 u/s) through the existing PostThink speed block (`EffectiveMaxSpeed` gets a `frozen` argument). The client prediction takes the frozen state from the server's `from->client.maxspeed` (a value in (0, 1.5]), so server and prediction agree one command later; no new client message.
3. **Zone:** a `func_bomb_target` touch sets `m_tfBombZoneUntil = now + 0.1`; the `info_bomb_target` 256 u test is done inside `tf_bomb::InZone` (a scan of the few entities), not in `PreThink`.
4. **Visibility** (`tf_bomb_vis`): the "last anti-wallhack decision was sent" (design B4) is kept by the module itself (`NoteSent( client, now )` called from `AddToFullPack` when the planted bomb is packed for a client), so it also holds with `tf_anti_wallhack 0` (then: the 3.9 rule and the PVS). No change in `tf_occlusion.cpp` is needed beyond the planted bomb's `TF_OcclusionClass`.
5. `CTFRadar::IsSpottedBy` becomes a free function `TFRadar_IsSpottedBy( viewer, target )` (the member calls it; no behaviour change).
6. **Explosion vs friendly fire:** the planter is the attacker (kill credit), but the mode's `FPlayerCanTakeDamage` lets the blast through (a `tf_bomb::BlastInProgress()` flag), as CS (the bomb hurts the planter's team).
7. The test-only commands (`tf_dev_bomb_plant`, `tf_test_bomb`) are client / server commands compiled only with `TF_DEV_TESTS`.

## 2. Changes (fork `game/primext`)

New files
- `game_shared/tf_bomb_rules.h/.cpp`: the pure rules of design 7 (`PlantDecide`, `ClampTimer`, `ClampBombRadius`, `BeepWaveAt`, `DefuseDuration`, `DefuseOnUse`, `DefuseTick`, `KnowsBomb`, `BlastDamageAt`, `InInfoTargetZone`). Server, client and test source lists.
- `server/entities/tf_bomb_target.h/.cpp`: `CBombTarget` (`func_bomb_target`), `CBombTargetPoint` (`info_bomb_target`), `CMapInfo` (`info_map_parameters`).
- `server/entities/tf_planted_c4.h/.cpp`: `CPlantedC4` (`tf_planted_c4`).
- `server/tf_bomb.h/.cpp`: `tf_bomb::PlantStep`, `PlantAbort`, `InZone`, `C4Timer`, `BombRadius`, `Planted()`, `IsFrozen`, `BlastInProgress`, cvar `mp_c4timer`, the `TFBomb` / `TFBarTime` / `TFBombSnd` senders, the dev commands.
- `server/tf_bomb_vis.h/.cpp`: design 3.9 (`Update` every 0.1 s, `Knows( team, kind )`, `AllowsClient`, `NoteSent`, `WasSent`, the `TFBOMBVIS` log).
- `client/hud_progress_bar.cpp` (class `CHudProgressBar`, message `TFBarTime`), `client/tf_bomb_selftest.cpp` (command `tf_bomb_selftest`, test build).

Changed files
- `server/entities/tf_map_markers.cpp`: the two bomb classes leave (`info_tf_objective` stays).
- `game_shared/weapons/c4.h/.cpp`, `server/weapons/weapon_c4.cpp`: `PrimaryAttack` -> `PlantStep`; `ItemPostFrameBegin`, `Holster` hooks; the P15e sounds and glow sprite are precached.
- `game_shared/weapons/tf_speed.h/.cpp`: `kFrozenSpeed`, the `frozen` input; `server/player.h/.cpp`: `m_tfPlant`, `m_tfBombZoneUntil`, `m_hTfBombSite`, the freeze in the speed block, `PlantAbort` on death / disconnect; `client/weapon_predicting_context.cpp`: frozen state from the server.
- `server/gamerules/tf_mode.h/.cpp`: `OnBombPlanted / Defused / Exploded` (log, `TFBomb`, center text), `OnLevelStart` (site count, `TFBOMB sites=`, `TFBomb` 0), `InitHUD` (late joiner), the blast exemption.
- `server/client.cpp` (`AddToFullPack`: the 3.9 check before the P13q decision; `tf_dev_bomb_plant`), `server/tf_radar.h/.cpp` (free function), `server/user_messages.h/.cpp` (`TFBarTime`, `TFBomb`, `TFBombSnd`), `server/game.cpp` (register `mp_c4timer`, `tf_test_bomb`), `server/CMakeLists.txt`, `client/CMakeLists.txt`.
- `client/hud.h`, `client/hud.cpp`, `client/hud_msg.cpp`: `TFBomb` state, `TFBombSnd` handler, progress bar element.
- `TACTICAL_FORCE.md`: "Bomb defuse: sites, plant, defuse, explosion (P15e)".

hl repo
- `plans/.../p15e-bomb-plant-defuse/implementation-plan.md` (this file) and `evidence/` (logs and small PNGs), the `game/primext` gitlink bump.
- **FGD: no change** (no weapon added). **Back-weapon / ground JSON: no change** (the planted bomb reuses `weapon_c4.json`'s ground row). No import row, no environment variable. Database: none.

## 3. Test cases

Self-tests (test build, `tf_bomb_selftest`): exactly the eight of design section 6 (`TestPlantDecide`, `TestTimerClamp`, `TestBeepWaves`, `TestDefuseTime` incl. `DefuseOnUse` / `DefuseTick`, `TestBlastDamage`, `TestKnowsBomb`, `TestInfoTargetZone`, `TestExplodeVsDefuse`). `tf_speed` frozen cases go into the same command. Server `tf_test_bomb`: the planted bomb is an occlusion item, the sites are classified, `TF_IsBomb`-style checks.

Logged runs (test build, `de_dust2_cz` listen server + second client, Rebel + Special Force; logs, small PNGs under `evidence/`): plant at A (bar, anims, `TFBOMB planted`), the four required screenshots (being planted, planted, being defused, defused) from the planter's and the other client's view, cancel cases (release, leave the site, jump, Use released), explosion seen and heard by both teams with damage by distance, bomb-visibility runs (SF behind a wall gets no entity, no `TFBombSnd`, no blink; steps into sight -> everything arrives; `tf_anti_wallhack 0`; a dropped C4), SP `de_dust2_cz` (classic: refused text, `tf_dev_bomb_plant` refused), `fy_dust_c11` classic, forced `+tf_mode de` on `fy_dust_c11` (no target), real-build smoke.

## 4. Existing tests touched
None changed or deleted (`tf_speed` gets a defaulted argument; its callers and tests compile unchanged).

## 5. Other
- SP/MP parity: bomb defuse is multiplayer only by the human's approved exception (P15f Q-F1); in SP the mode is classic, the sites are inert and the C4's Fire prints the refusal; covered by a logged SP run.
- Build: `scripts\build-game.bat x64` and `... x64 test`; no lint step.
- PRs: fork PR `tf/p15e-bomb-plant-defuse` -> `master` (merged by me after the tests pass), tag next `tf-base-N`, then the hl PR with the gitlink bump.

## 6. As implemented: deviations from the design and notes (none changes a decision; the human's answers all hold)

1. **Zone window 0.25 s (design S1: 0.1 s).** A usercmd batch or a stalled frame (a screenshot) was enough to lose the 0.1 s window and cancel an arming that was still inside the site (`TFBOMB plant cancel why=left-zone` with the player standing still). `CBombTarget::BombTouch` sets `m_tfBombZoneUntil = now + 0.25`; the leave-the-site cancel is still immediate for a player who really leaves.
2. **Blast through `TakeDamage`, not `RadiusDamage`.** The stock HL `RadiusDamage` goes through `TraceAttack`, so a blast hit applies the hit group multiplier (a head hit tripled it: a 442 damage blast killed a 1000 health player). `CPlantedC4::BlastDamage` follows [RGD] `basemonster.cpp:553-559`: `tf_bomb_rules::BlastDamageAt( distance, 500 )` straight through `TakeDamage( DMG_BLAST )`, the HL line-of-sight and water rules, everyone, friendly fire ignored (`BlastInProgress`).
3. **Dropped C4 and the planted bomb are tested at origin + 4 u** (`TFRadar_IsPointSpottedBy`, design 3.9): the weaponbox origin lies on the floor surface, so the radar's own "target centre" line (`TFRadar_IsSpottedBy`, kept for players and as the member `IsSpottedBy`) is blocked by the floor itself.
4. **The defused bomb obeys the same visibility rule** (the dead model is sent to a Special Force client only while a living Special Force player sees it); a blown bomb is no longer sent.
5. **Use search:** the stock `PlayerUse` finds the bomb only within 64 u and inside a 45 degree cone of the view (a flat look at a bomb 45 u away at your feet fails): the defuser looks at the bomb, as in Counter-Strike. The test scripts look down 55 degrees.
6. **Not built, noted:** the `SND_STOP` of the current beep at the defuse (the beep samples are shorter than 1.4 s); the "trace 8192 down and vertical speed 0" ground fix of ReGameDLL (`FL_ONGROUND` only); the carried-C4 position as radar data (P15i); `S1` zone signal from non-carriers is inert (the fields are only read by the plant step).
7. **Added test-build commands** (client console, `TF_DEV_TESTS` only): `tf_dev_bomb_plant`, `tf_dev_mark <text>` (server time, position and angles of the caller in the server log, to line two scripted clients up), `tf_dev_los`, `tf_dev_sethealth`, and an optional pitch argument of the existing `tf_dev_setpos`. Server `tf_test_bomb` (11 checks, incl. the `info_bomb_target` 256 u zone).
8. **Evidence scripts** run both clients at 30 fps (`fps_max 30` in both) so that frame counted waits line up; `tf_dev_mark` lines in the server log show the real alignment (about 1 to 2 s of jitter, every window in the scripts is wider than that).

## 7. Results (test build `TF_EXPECT_KIND=test`, own run dir, ports 27515 / 27516, `de_dust2_cz`; logs and small images in `evidence/`)

Builds: `scriptsuild-game.bat x64 test` and `x64` (real game) clean (the only warnings are the existing `BIT` macro redefinition). No lint step.

Self-tests (`logs/selftests.txt`): `tf_bomb_selftest` **77 / 0**, `tf_mode_selftest` 75 / 0, `tf_weapons_selftest` 904 / 0, `tf_trigger_selftest` 505 / 0, `tf_accuracy_selftest` 336 / 0, `tf_player_anim_selftest` 177 / 0, `tf_occlusion_selftest` 54 / 0, `tf_npc_selftest` 372 / 0, `tf_nav_selftest` 145 / 0, `tf_minimap_selftest` 110 / 0, `tf_crosshair_selftest` 211 / 0, `tf_hud_selftest` 163 / 0, `tf_scope_selftest` 127 / 0, `tf_studio_blend_selftest` 19 / 0, server `tf_test_bomb` 11 / 0. No existing test changed.

Logged runs (each has a server log and, where a second client matters, a client log in `evidence/logs/`):

| Run | What it shows |
|---|---|
| MP1 plant and defuse | Rebel plants at A (bar 3 s, `TFBOMB planted`), Special Force client defuses (`defuse start left=35.7`, `defused`), pictures 01 to 05 |
| MP2 planted-bomb visibility (`tf_anti_wallhack 1`, then `0`) | SF client in a pocket 200 u from the bomb behind crates: `TFBOMBVIS entity client=2 kind=planted withheld`, no `p_c4` in its `tf_dev_vis_dump`, no `TFBOMBSND`, the blink mask is `0x2` (the Rebel only); steps into sight: `seen`, `sent`, entity, beeps, blink mask `0x6`; back: all stop at once; the same with `tf_anti_wallhack 0` |
| MP3 dropped C4 | the same rule for a dropped C4 (`kind=dropped`) |
| MP4 explosion | `mp_c4timer 10`: both teams hurt by distance (`blast victim= dist= health=a->b`), seen and heard by both clients (sound overlay `explode_c4.wav` at `ATTN_NONE`, picture 07), a second blast with the SF behind a wall |
| MP5 cancel cases | refuse (no site), release Fire, leave the site, jump, switch weapon, then plant; defuse: Use released (> 0.5 s), jump (`refuse-ground` while airborne), restart, defused |
| SP1 / SP2 | single-player `de_dust2_cz` and `fy_dust_c11`: classic, Fire prints the refusal (`why=not-bomb-defuse`), `tf_dev_bomb_plant` refused |
| SP3 | listen server, forced `+tf_mode de` on `fy_dust_c11`: `TFBOMB map has no bomb target`, planting refused |
| SP4 | one-player listen server: plant, explosion (planter hurt), `jointeam 2`, defuse |
| Real build R1 / R2 / RSP (`TFBUILD kind=game`, no dev commands: noclip flights by timed keys) | R1 plant and explosion; R2 plant by the Rebel host and **defuse by the Special Force client**; RSP single-player refusal; no `Host_Error` |

Screenshots were checked side by side: the planted bomb against the P15d ground-row reference (`06_planted_vs_ground_row_compare.jpg`: same model, same flat pose on the floor, the red blink glow over it), and the planting, defusing and defused views against each other (bar fills 15 / 40 / 85 percent, bar gone after the defuse, bomb stays).
