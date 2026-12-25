# P15ci.8 implementation plan (Phase 1, awaiting human approval)

Design: `architecture-design.md` (confirmed; Q1-Q9 resolved by the human 2026-12-25, every recommended default). No production code yet.

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15ci8-zombie-knockback-lowhp-blink` from tag `tf-base-379`; PR into `master`, merge, tag `tf-base-380`.
- hl: `features/p15ci8-zombie-knockback-lowhp-blink` (this worktree's branch is renamed/pushed under that name, base `main`); PR bumps the `game/primext` gitlink to `tf-base-380`, adds this folder, evidence, and the `CLAUDE.md` + three agent wiring blocks sentence (zombie knockback exception, blink, three healing conditions), kept identical. Not merged by me unless the human says so.
- No engine edit, no mainui edit, no new weapon (so no FGD, loadout, back-weapon, ground rows). DB: none. New environment variables: none.

## Changes (fork `game/primext`)
1. `game_shared/tf_knockback.{h,cpp}`: constants, `ZombieShoveSpeed`, `ShoveIn`/`ShoveOut`, `ZombieShove` (D8.2, D8.4). `PushSpeed`/`MaxPush` untouched.
2. `game_shared/weapons/tf_speed.{h,cpp}`: `kZombieStaggerPhysKey "tfzk"`, 3-arg `FactorsFromKeys` (2-arg stays; stagger honoured only with a zombie key).
3. `game_shared/tf_zombie_rules.{h,cpp}`: `HealInputs`, new `HealStep` overload (old one wraps it), `kLowHealthPercent`, `IsLowHealth`, `LowHealthBlinkShown`, `BlinkStrength`, `BodyTint`/`LowHealthTint`.
4. `game_shared/weapons/tf_occlusion.h`: `kRenderFxTfLowHealth = 75`.
5. `server/tf_zombie_server.{h,cpp}`: clocks (`g_lastHurt`, `g_lastAttack`, shove time, stagger), `Shove`, `NoteDamage`, `OnStrike`, `LowHealthFor`, `HealInputs` in `Frame`, `tfzk` sync (like `SyncPhysKey`), resets on match start/Zombify/Humanize/death, `TFZOMBIE` log lines (D8.15).
6. `server/combat.cpp`: for a player victim call `tf_zombie_server::Shove` before the P15cd.3 push; skip the push when handled.
7. `server/player.cpp`: `NoteDamage` after armour when final damage > 0; maxspeed factors and `SyncPhysKey` include `tfzk`.
8. `server/tf_player_melee.cpp`: two `OnStrike` calls beside `tf_ghost_server::OnStrike` (slash, stab start).
9. `server/client.cpp` (`AddToFullPack`): renderfx 75 only on the normal visible branch (not CameraOnly/ShadowOnly/unsent), per viewer.
10. Client: `client/weapon_predicting_context.cpp` and `game_shared/playermove.cpp` (if it reads the zombie keys) take the third key; `client/entity.cpp` keeps renderfx 75 as a normal draw; `client/render/gl_studio_draw.cpp` + `gl_shader.cpp` (+ `gl_local.h` if needed): uniform `u_TFBodyTint` = red tint x `kBlinkMaxMix` x `BlinkStrength(client time)` for renderfx 75 players, 0 otherwise; `game_dir/glsl/forward/scene_studio_fp.glsl` (tint before fog), `light_studio_fp.glsl` (scale added light by 1 - tint alpha).
11. `TACTICAL_FORCE.md`: P15ci.8 section.
Existing tests changed: none (old `HealStep`, `PushSpeed`, `FactorsFromKeys` 2-arg, `tf_zombie heal` keep expectations).

## Test cases
Client `client/tf_zombie_selftest.cpp` (test build; new tests, pure):
- `TestZombieShove`: bullet 40 -> 118.1, 20 -> 59.0, 5 -> 29.5 floor, 200 -> 118.1 cap; explosion 100 -> 157.5, 30 -> 47.2, 10 -> 39.4; concussion/other -> 0; damage 0, negative, NaN -> 0; standing zombie; running at attacker (toward part removed); sideways kept; moving away capped; inside interval (0.99) not shoved, at 1.0 shoved; zero direction not shoved; `staggerUntil = now + 0.15`; vz never in the result.
- `TestStaggerKey`: ("0","1","1") run 147.5x(250/147.5)x0.2, ("0","1s","1") 55, ("0","1","0") and 2-arg unchanged, ("0","0","1") human unchanged.
- `TestHealInputs`: the architecture's cases (still from 10 s -> +300 at 13; attack at 12 -> +300 at 15; hurt 12 + attack 13 -> 16; hurt every 2 s -> first heal 23; move restart; hurt between ticks; dead; NaN; old signature = lastAttack -1).
- `TestLowHealth`: 2500 (499 true, 500 false, 1 true, 0 false), 8000 (1599/1600), maxHealth 0, viewer Human/Zombie/no side/self, target not zombie, match off.
- `TestBlinkStrength`: edges, periodicity, negative, NaN, range [0,1].
- `TestLowHealthTintNight`: dark pixel after Night tint: red >= 2.5x green and >= 4x unblinked red.
Server `tf_test_zombie` stages (test build, Zombie match with bots; run in MP; SP is shown unchanged by the existing `tf_knockback_test` run in SP and MP):
- `knock`: still, running 250 and skill 275 zombie bots take a scripted bullet; velocity per `ZombieShove` +-0.5, vz unchanged, `tfzk` 1 for 0.15 s then 0, 8 to 30 u farther after 0.5 s; second hit at 0.5 s gets only the P15cd.3 push; frag at 3 m <= 157.5, vz unchanged; flashbang 0; world damage on a human and fall damage on a zombie keep P15cd.3 numbers; skill time not shortened by a stagger; a shove by a zombie hand on a human unchanged.
- `regen`: hurt every 2 s for 10 s no heal, first heal 3 s (+-0.1) after last hit; 0.4 damage still delays; side-gate-refused damage does not delay; swing with no target restarts 3 s; hit during skill delays; death/Zombify/Humanize clear clocks.
- `blink`: `AddToFullPack` 19 % + human host -> 75; zombie host -> not 75; 20 % not 75; heal across 20 % -> 75 then not; occlusion-hidden zombie -> ShadowOnly or unsent, never 75; dead -> not 75; spectator with no side -> 75.
Branch coverage: every branch of the new pure functions is in the cases above; the shader/render path is covered by the screenshots (cannot be unit-tested).

## Evidence (agent worktree dist only, never the human's `dist\x64`; `TF_LOADOUT_DIR=<worktree>\.tools\loadout`; no mouse capture / focus steal)
1. `scripts\build-game.bat x64 test`; self-tests and `tf_test_zombie knock|regen|blink` logs; `TFZOMBIE shove/stagger/heal-block/lowhp` lines.
2. `run.bat x64 +maxplayers 10 +map de_dust2` Zombie game play with bots: clip/screenshot sequence of a zombie shoved by rifle and shotgun, standing and running, with/without skill; none leaves the ground.
3. Blink screenshots (red and normal phase) from a human at weather Original, Night, Night + Light fog, Dusk + rain (`tf_weather` / `tf_weather_time` forced per shot); a zombie at 20 % (no red); zombie host view (no red); fog hides the red like the body. Side-by-side check against a reference before relaying; final look is for the human to approve.
4. Healing log: hit every 2 s no heal; first heal 3 s after last hit; swing and move restart.
5. Real build: `scripts\build-game.bat`, `scripts\smoke-map.bat` (`logcheck --quiet`) clean; single-player `+map` smoke unchanged.
6. After submodule work verify main checkout `game/primext` `core.worktree` = `../../../../game/primext` (checked now: intact).

## Needing human decision
Nothing blocking: Q1-Q9 are resolved. Notes: (a) Q8 final red look/constants (0.85 mix, red 1.0/0.10/0.06, gain 2.0, floor 0.55) are screenshot-tuned and need the human's approval on the evidence; (b) bot stuck thresholds will be checked for the 0.15 s stagger, with a change only if one is below 0.5 s; (c) `CLAUDE.md` and the three agent wiring blocks are edited only in the hl PR, identical text.

---
# Implementation notes and results (Phase 2, 2026-12-25)

PRs: fork `redplane/PrimeXT` #381 (merged, tag `tf-base-381`: `tf-base-380` was taken meanwhile by P15ci.5c, so this task is 381); hl PR bumps `game/primext` to `tf-base-381`. Plan approved by the human 2026-12-25.

## Deviations from the plan
- **Blink look (Q8, tuned on screenshots):** the first constants (floor 0.55 via `max`, red 1.0 / 0.10 / 0.06, mix 0.85) gave a flat salmon silhouette. Final: `mix( pixel, red * ( 0.30 + luma * 1.2 ), 0.90 * strength )`, red (1.0, 0.04, 0.02): the body keeps its shading, a dark body stays red at night. `TestLowHealthTintNight` pins the night rule (red >= 2.5 x green and >= 4 x the unblinked red after the Night tint). The human approves the final look on `evidence/shots/` (and the full-size frames named in the PR).
- **`regen` stage** runs the real `Frame` with a fake clock (`gpGlobals->time` stepped by 0.1 s and restored), a zombie held still on the ground; scenarios: hurt every 2 s (a 0.4 hit, shown health unchanged), a hit refused by the side gate, a swing, a move, no event, and the clocks cleared by Humanize and Zombify. The "hit while the skill runs" case is covered by the unchanged rule that the skill payment sets `g_lastHurt` (`tf_test_zombie skill`, `heal` stay green) and by `NoteDamage` being independent of the skill; it has no scripted case of its own.
- **`knock` stage** needs a Live round (the first zombies picked); `knock check [n]` reads the key off again. Extra stage `knocktrace` (speed and distance every frame for 1.2 s after one bullet on a running zombie bot) for the shove clip.
- `HealStep( ..., HealInputs ... )` takes the latest of hurt and attack and calls the old logic, so the old signature and `TestHealStep` are untouched. No existing test changed.
- Bot stuck thresholds were not touched (the 0.15 s stagger never produced a stuck report in the bot runs).

## Results (test build, `TF_LOADOUT_DIR` scratch, own dist, `TF_NO_MOUSE=1`)
- `tf_zombie_selftest` 263 passed 0 failed (6 new tests: shove, stagger key, heal inputs, low health, blink strength, night tint). `tf_bot_selftest` 1546, `tf_navmesh_selftest` 233 (keeps `TestNavSourcePriority`), `tf_weather_selftest` 92, `tf_damage_kind_selftest` 19, `tf_weapons_selftest` 1305, `tf_ghost_selftest` 125: 0 failed.
- `tf_test_zombie` (Zombie match, 6 bots, de_dust2_cz): `knock` 12, `regen` 8, `blink` 9, `knock check` 1, `damage`, `heal arm/check`, `speed`, `skill` all green (raw/ci8-a-host.log).
- `tf_test_knockback 1 all` P15cd.3 unchanged: single-player (human) 11/11 and multiplayer classic (human and bot) 11/11 each (raw/ci8-sp-host.log, raw/ci8-mp-host.log); the multiplayer human stages need the round freeze to be over.
- Natural bot run (raw/ci8-c-host.log): `TFZOMBIE shove` / `stagger on|off` / `heal-block why=hurt|attack|move` / `lowhp on|off` lines; the speed trace of a running zombie bot after one bullet (`TFZOMBIETEST trace`): shoved, the stagger is on for 0.15 s, he is back to 250 u/s about 0.57 s after the hit and has lost about 17 u (0.4 m).
- Blink screenshots (raw/ci8-b2-host.log, `evidence/shots/`): original, night, night + light fog, night + dense fog, dusk rain: red and normal phases; exactly 20 %: never red; the host as a zombie: never red.
- Real build (`scripts\build-game.bat x64`): `smoke-map.bat de_dust2_cz` single-player `logcheck` OK (evidence/smoke-real-sp.txt; two earlier launches right after a build / other run printed "the game exited before 40 seconds" with an empty clean log and passed on every repeat: not reproduced); real Zombie listen server with 6 bots, 60 s, quit: 0 Host_Error / Sys_Error / crash lines (raw/ci8-real-zombie-engine.log).
- The main checkout's `game/primext` `core.worktree` was verified as `../../../../game/primext`.

## Files
Fork: `game_shared/tf_knockback.{h,cpp}`, `game_shared/weapons/tf_speed.{h,cpp}`, `game_shared/tf_zombie_rules.{h,cpp}`, `game_shared/weapons/tf_occlusion.h`, `game_shared/playermove.cpp`, `server/{combat,player,client,tf_player_melee,tf_zombie_server,tf_zombie_test}.*`, `client/{weapon_predicting_context,tf_zombie_selftest}.cpp`, `client/render/{gl_studio_draw,gl_shader}.{cpp,h}`, `game_dir/glsl/forward/{scene,light}_studio_fp.glsl`, `TACTICAL_FORCE.md`. hl: `CLAUDE.md` and the three agent wiring blocks (identical zombie exception sentence), this folder. No FGD, loadout, back, ground or ballistics row (no weapon added); no database, no environment variable, `tf_version.h` untouched.
