# P15bp.1: no blood and no gibs: implementation plan

Phase: PLAN (awaiting human approval). Design: `architecture-design.md` (APPROVED 2026-12-16, Q1-Q4 all (a)). Feature F15bp.1 is not yet in `features.md`: follow-up for the product-owner (I do not edit it).

## 1. Branches and PRs

1. Fork `redplane/PrimeXT`: branch `tf/p15bp1-remove-blood-gibs` from tag `tf-base-251`, PR into the fork's `master`, merge, tag `tf-base-252`.
2. `hl`: branch `features/p15bp1-remove-blood-gibs` from `main`: gitlink `game/primext` -> `tf-base-252`, this plan, `evidence/`. PR into `main`, ready for review.
3. Builds, runs and evidence in a worktree with its own `dist` (never the user's `dist\x64`; never kill the user's game). `TF_LOADOUT_DIR` = scratch folder in the worktree `.tools\loadout`, `TF_NO_MOUSE=1` (no mouse grab, no focus steal), `TF_EXPECT_KIND=test`, `run.bat` 1600x900.
4. No engine, mainui, FGD, content, data-file, `tf_version.h` change. No new cvar, env var, DB change (no DB diagram).

## 2. Changes (fork paths under `game/primext/`)

New:
- `game_shared/tf_gore.h`, `game_shared/tf_gore.cpp`: contract of design section 4 (`kBlood`, `kGibs`, `ShowBlood`, `AllowGib`, `StockWouldGib`, `IsBloodDecal`, `IsGoreModel`, `GoreModelCount/At`, `Kind`, `KindName`, counters test-build only).
- `client/tf_gore_selftest.cpp` (`tf_gore_selftest`, registered in `client/hud.cpp` next to `TF_Corpse_RegisterSelfTest`).
- `server/tf_gore_test.cpp` (`tf_test_gore [check]`, registered in `server/game.cpp` next to `TF_Corpse_RegisterTest`). Both test files wholly `#ifdef TF_DEV_TESTS`.

Changed (design sections 3, 4, 7):
- `server/util.cpp`: `UTIL_ShouldShowBlood` -> `tf_gore::ShowBlood(...)`; `NoteRefused` in the four `UTIL_Blood*` early returns.
- `server/weapons.cpp`: `DecalGunshot` body branch returns (BodyDecal); drop the two blood sprite precaches.
- `server/combat.cpp`: `ShouldGibMonster` (+ `TFGORE gib refused` log), `DamageDecal` never `bodyhurt_*`, `CGib::SpawnRandomGibs/SpawnHeadGib/SpawnStickyGibs` early return, `CGib::Spawn` gore-model backstop before `SET_MODEL`, base `GibMonster` guard, `static_assert` of the GIB_* values.
- `server/player.cpp`: `Killed` gib branch needs `AllowGib()`; log.
- `server/world.cpp`: drop `hgibs/agibs/germangibs` precache; log `TFGORE rule blood=off gibs=off`.
- `server/npc/npc_base.cpp`: comment only.
- `server/entities/gibshooter.cpp`, `env_shooter.cpp` (D6), `func_break.cpp`, `env_physbox.cpp` (D10).
- `client/render/gl_decals.cpp` (both `CreateDecal` overloads), `client/render/gl_studiodecal_new.cpp` (both `StudioDecalShoot` overloads): `IsBloodDecal` guard.
- `TACTICAL_FORCE.md`: section "No blood, no gibs (P15bp.1)".

Order of work: tf_gore module + pure test first (builds green alone), then server choke points, then precache removal (last, so each step stays runnable), then client guards, then server test command.

## 3. Test cases

Exactly as design 6.1; in the test build only. Case list:

`tf_gore_selftest` (client, pure + loaded map):
- constants false; `ShowBlood(true/false)` false; `AllowGib()` false.
- `StockWouldGib`: normal at -31 true, -30 false, -29 false (gibHealth -30); never at -1000 false; always at 100 true; iGib 7 false; NaN false.
- `IsBloodDecal`: 4 groups, `redblood@blood1`, `{blood3`, `yblood6`, `REDBLOOD` true; `shot`, `shot_glass`, `bodyhurt`, `blood`, NULL, "" false.
- `IsGoreModel`: each listed path and `MODELS\HGIBS.MDL` true; `woodgibs`, `metalplategibs`, `glassgibs`, a p_ model, NULL, "" false.
- `KindName` of each kind and `Count` ("?").
- loaded map: no `GoreModelAt(i)` in the client model list; `CreateDecal("redblood")` and `StudioDecalShoot("bodyhurt_red")` add no decal and `Refused(ClientDecal)` +2; `"shot"` on the world still adds one.

`tf_test_gore` (server, SP and MP): blood (cvars forced to 1, restored; bullet and knife on NPC and bot; DecalGunshot) -> refused counters; NPC gib death (`npc_blackops`, `npc_zombie`, 500 DMG_BULLET|DMG_ALWAYSGIB) -> corpse, `m_iTfCorpse == 1`, no `gib`, then DMG_BLAST on the corpse -> still there; player (bot) gib death in MP -> not NODRAW, `PlayerDeathThink`, body copy after `check`; spawn helpers and a `gibshooter` -> no `gib`; corpse bottom within 2 u of floor.

Additional cases I add (small, within the same two files): `CGib::Spawn` with `models/hgibs.mdl` -> `FL_KILLME`, no model, `GibSpawn` refused; `env_shooter` with a gore model creates nothing; Flesh `func_break` break sends no chunk (counter via the same `GibSpawn` kind, or a log line if no counter fits). A brief `IsGoreModel` list/precache consistency check (each listed model absent from `world.cpp` precaches is covered by the loaded-map client check).

Branch coverage: every guard in the new module is exercised by the pure test; each changed choke point has an on/off pair only where the off path is reachable (the "gibs allowed" branch is dead code behind a `constexpr false`: noted, not testable).

## 4. Existing tests touched

None expected (design 6.2). Full suites re-run: `tf_weapons_selftest`, `tf_npc_selftest`, `tf_melee_selftest`, `tf_mode_selftest`, `tf_corpse_selftest`, `tf_test_corpse`, `tf_test_melee`, `tf_test_shield`, `tf_bomb_selftest`. If one must change, I stop and report.

## 5. Verification and evidence

- `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64`, both green; no lint step.
- Evidence (design 6.3) in `evidence/`: SP and MP screenshots (hits near a wall, corpse side view), logs with `TFGORE` lines and counters, grep for `Host_Error` / "no precache", real-build smoke run SP and MP. Second MP client only if available, otherwise stated as not done.

## 6. Notes, disagreements, findings (also in the report)

See the handback. Follow-up: product-owner adds F15bp.1 to `features.md`.

## 7. Implemented (2026-12-16)

Fork PR: redplane/PrimeXT#253 (merged, tag `tf-base-252`, merge commit c4c3a2ed). hl gitlink bumped to it.

Changed versus the plan:
- The CMake source lists are explicit (not GLOBs): `client/CMakeLists.txt` and `server/CMakeLists.txt` got the four new files.
- `CNpcBase::Killed` no longer calls `ShouldGibMonster` (`tf_gore::kGibs &&` short-circuit), so `CBaseMonster::Killed` logs the refusal once per death.
- Also removed: the lethal-fall `bodysplat.wav` in `player.cpp` (the stock "splat" belongs to the gib death), and the remaining `violence_*` reads in `GibMonster` / `CallGibMonster`.
- Test additions: `tf_test_gore` sub-commands `stage`, `spawn`, `bot`, `aim`, `cam`, `blast`, `gib` (evidence scenes); the check also verifies the NPCs are not stuck in a wall and removes the test bodies. Not tested separately: the flesh `func_breakable` / `env_physbox` break (a code-level guard, `noChunks`) and an `env_shooter` with a gore model (guarded in `Precache` / `CreateGib`).
- Client check: the loaded-map decal test counts the refusals (`CreateDecal` x2, `StudioDecalShoot` both overloads, a plain `shot` decal is not refused); it does not count placed decals.

Results (test build, own worktree dist, `de_dust2_cz`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`):
- `tf_gore_selftest` 39 passed / 0 failed. `tf_test_gore`: SP 20 passed + check 5 passed, MP (2 bots, `tf_mode classic`) 23 + 5, 0 failed (`evidence/*_gore_lines.txt`).
- Existing suites in an MP session (`evidence/suite_lines.txt`): crosshair, hud, minimap, scope, accuracy, bomb, bot (970), corpse, create_server, eye, grenade, handshake, intermission, loadout, locked_rules, melee, meter, mode, nav, npc (372), occlusion, player_anim, server_list, shield, studio_blend, version, view_tilt, vip, weapons (1213): all 0 failed; `tf_test_corpse` 4 + 3 passed. Two failures (`tf_trigger_selftest` 1, `tf_weapon_anim_selftest` 1) are the P15ay.2 Galil model timing check: this worktree's dev install has `p_galil.mdl` but no `v_galil.mdl` (a dev asset that did not import), not a gore change. `tf_test_melee` / `tf_test_shield` (server, scripted stages) were not run; their client self-tests passed.
- Screenshots in `evidence/` (SP and MP, shooting near a wall, corpse on the floor, an explosion on a corpse, gib-level damage): no blood spray, no wall / floor splat, no mark on a body, no gib, corpses lie on the floor. The zombie model's own skin has a red torso texture (model art, not an effect).
- Real build (`kind=game`) smoke: SP (`impulse 102` gibbage, shooting, `kill`) and MP with 2 bots (bots and host killed by gunfire), no `Host_Error` / `Sys_Error`. One MP start crashed inside the NVIDIA GL driver while uploading textures (a driver stack, no game code); the repeat run was clean.

Follow-up for the product-owner: add F15bp.1 to `features.md`.
