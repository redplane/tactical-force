# P15b — Game-mode parameter and rules selection by map prefix: implementation plan

- **Phase:** plan only (awaiting human approval). Design: `architecture-design.md` (READY, human-approved 2026-12-03). Feature F15.2.
- **Code read at:** fork `tf-base-112` (latest tag at planning time). Sections 2 to 7 of the design are binding; this plan does not change them.
- **Branches:** fork `tf/p15b-game-mode-selection` from the latest `tf-base-N`; hl `features/p15b-game-mode-selection` (base `main`).
- **Where I work:** my own git worktree with its own `dist` (never the user's `dist\x64`, never kill the user's game). Dev assets (`de_dust2_cz`, `fy_dust_c11`) come from the dev install via `scripts\import-dev-assets.bat`; no Valve/CS map is committed; `fy_dust_c11` (user-modified) is never overwritten.

## 1. Changes (fork `game/primext`)

New files
1. `game_shared/tf_game_mode.h`, `game_shared/tf_game_mode.cpp`: `Mode`, `Source`, `Missing`, `FromSetting`, `FromMapName`, `KeepsBombSites`, `Resolution`, `Resolve`, `Name`, `SourceName`, `MissingName` exactly as the contract in design section 7. Pure, no engine calls; the prefix table (`de_` -> BombDefuse; `cs_`/`as_`/`es_` -> Classic + Missing; others -> Classic/default), case-insensitive, setting trimmed. Added to both `server/CMakeLists.txt` and `client/CMakeLists.txt` source lists (and whatever list the existing `game_shared/weapons/tf_map_filter.cpp` is in).
2. `server/gamerules/tf_mode.h`, `server/gamerules/tf_mode.cpp`: `ITfGameMode` (all hooks of design 3.2 / 7), `CClassicMode` (every hook "not handled", `KeepsBombSites()` false), `CBombDefuseMode` skeleton (`Kind`, `GetGameDescription` "Tactical Force - Bomb Defuse", `KeepsBombSites()` true; `InitHUD` sends `TFMode` via the base), `tf_mode::Create`, `RegisterCvars()` (cvar `tf_mode`, `FCVAR_SERVER`, default `""`, not archived), `Setting()`.
3. `client/tf_mode_selftest.cpp` (whole file under `#ifdef TF_DEV_TESTS`, added to `client/CMakeLists.txt` next to the other selftests): command `tf_mode_selftest` with the tests of section 3 below.

Changed files
4. `server/gamerules/gamerules.h/.cpp`: `CGameRules::m_pTfMode`, `Mode()`, virtual destructor deletes it. `InstallGameRules()` reads `tf_mode::Setting()` and `STRING( gpGlobals->mapname )`, calls `Resolve( setting, map, gpGlobals->deathmatch != 0 )`, creates the mode, logs `TFGAMERULES rules=... mode= source= map= setting=""` (extends today's line), the `TFMODE prefix=... not implemented, using classic` line and the `TFMODE singleplayer: bomb-defuse is multiplayer only, using classic map= source=` line (both builds). `IsTeamplay()`, `GetPlayerSpawnSpot`, `CanHavePlayerItem` delegate to the mode (Classic returns the old answer, so no behaviour change).
5. `server/gamerules/singleplay_gamerules.cpp`, `server/gamerules/multiplay_gamerules.cpp`: delegate Think, InitHUD, PlayerSpawn, PlayerKilled, ClientCommand, ClientDisconnected, FPlayerCanRespawn, FPlayerCanTakeDamage, PlayerRelationship, GetGameDescription to `Mode()` in **both** classes identically (SP/MP parity). Classic returns "not handled" so the rules' own code path runs unchanged.
6. `server/user_messages.h/.cpp`: `gmsgTFMode` (`REG_USER_MSG( "TFMode", 1 )`); `tf_mode::RegisterCvars()` called from `GameDLLInit`.
7. `client/hud.h`, `client/hud_msg.cpp` (and the message hook registration where the other `HOOK_MESSAGE`s live): `gHUD.m_tfMode` (int, 0 until received, reset in `VidInit` / `InitHUDData`), `MsgFunc_TFMode`, log `TFMODE client mode=<n>` at developer 1.
8. `game_shared/weapons/tf_map_filter.h/.cpp`: `IsBombSiteClass( cls, mapLoading )`, `ShouldRemove( cls, keepsBombSites, mapLoading )`, `LoadingMapEntities()` + setter, per-class counters (`func_bomb_target`, `info_bomb_target`, `weapon_c4`), and a "bomb site" check that is a separate list from the P11a tables (so the tombstone export is untouched; `func_bomb_target` / `info_bomb_target` are not exported by the tombstone class, they stay owned by P15e / the P9 marker). Reset with the existing `ResetCounters()`.
9. `server/world.cpp` (`CWorld::Precache`): after `InstallGameRules()` set the "loading map entities" flag. `server/client.cpp` (`ServerActivate`, near the existing `TF map filter:` summary at line ~773): clear the flag, emit `TF map filter: removed bomb sites mode=<name> func_bomb_target=<n> info_bomb_target=<n> weapon_c4=<n>` (developer 1, both builds; developer 2 adds one line per entity with origin). The `DispatchSpawn` filter at the top of `DispatchSpawn` additionally asks `ShouldRemove( cls, g_pGameRules->Mode()->KeepsBombSites(), LoadingMapEntities() )` (FL_KILLME, count, return -1, same mechanism as P11a). Run-time `give c4` (flag cleared) is not filtered. Because `worldspawn` is the first entity, the mode is always known before the first filtered entity; every map load re-resolves, so `tf_mode` change + `map` / `changelevel` / `restart` applies. Guard: if `g_pGameRules` is null (entities spawned before rules exist), do not remove (and assert in the test build).
10. `server/entities/tf_map_markers.cpp` (the P9 `CTFMapMarker`): on restore, a bomb-class marker removes itself when `!Mode()->KeepsBombSites()` (old SP saves).
11. `client/minimap_markers.h/.cpp`, `client/hud_minimap.cpp`: `MinimapMarker::isBombSite` (true for `func_bomb_target`, `info_bomb_target`); `Objectives()` / the draw list returns bomb sites only when `gHUD.m_tfMode == BombDefuse`; the filter is applied at read time (no re-bake, no re-parse); mode 0 counts as not bomb defuse. Log `TFMINIMAP bomb sites hidden mode=<n> count=<n>` / `shown` (developer 1, logged on change only).
12. `client/minimap_selftest.cpp`: add `TestObjectivesByMode` (an existing file, but only a new test is added; no existing test is changed).
13. `game_shared`-side test build gate: `tf_test_bombsites` server command (`#ifdef TF_DEV_TESTS`, in `server/` next to the other `tf_test_*` commands) prints counts of `func_bomb_target`, `info_bomb_target` and map-placed `weapon_c4` entities; a map-placed C4 is told apart by an edict flag set by the filter's "loading" window (or by `pev->spawnflags`/a marker bit set in `Spawn` during `LoadingMapEntities()`).
14. `TACTICAL_FORCE.md`: new section "Game modes (P15b)" (setting, resolution table, SP exception, logs, bomb-site rule with the entity table), "Map filter" and "Minimap" sections updated.

hl repo
15. `plans/2026-11-30_2026-12-04/p15b-game-mode-selection/implementation-plan.md` (this file), evidence under `evidence/`, `game/primext` gitlink bump.
16. FGD: **no change** (no weapon added). Back-weapon / ground JSON: **no change** (no weapon).

Left alone, as asked: `func_buyzone`, hostage / VIP / escape entities, `info_map_parameters`, `info_tf_objective` (listed in TACTICAL_FORCE.md only).

## 2. Branch, tag and gitlink sequencing (P15a in parallel)

Both P15a and P15b branch the fork from `tf-base-112` (or the latest tag when I start). Fork PRs are merged one at a time. Whoever merges second:
1. `git fetch`, rebase `tf/p15b-game-mode-selection` onto the new fork `master` (merge commit policy applies to PR merges; the rebase is of my unmerged branch only, never of `master`), resolve conflicts (likely `CMakeLists.txt`, `TACTICAL_FORCE.md`, `server/user_messages.*`, `world.cpp`), rebuild real + test, re-run `tf_mode_selftest`, `tf_minimap_selftest` and the bomb-site runs that touch the merged area.
2. Take the **next free tag** (if P15a is `tf-base-113`, mine is `tf-base-114`; if I merge first, mine is `tf-base-113` and P15a rebases). The tag is made only after my PR is merged, on the merge commit, and I check `git tag --list 'tf-base-*'` right before tagging.
3. The `hl` PR bumps the `game/primext` gitlink to the tag; if the other task's gitlink bump merged first, I rebase the `hl` branch and set the gitlink to my tag (which already contains the other task's commits). I never move a tag that exists.

## 3. Test cases

Self-tests (client DLL, test build only, `#ifdef TF_DEV_TESTS`) `client/tf_mode_selftest.cpp`, command `tf_mode_selftest`:
- `TestModeFromSetting`: `""`, `"  "`, `auto`, `AUTO`, nullptr -> undefined; `classic`/`dm`/`ffa` -> Classic known; `de`/`DE`/`defuse`/`bomb`/`bombdefuse` -> BombDefuse; `xyz` -> Classic, known=false.
- `TestModeFromMapName`: `de_dust2_cz`, `DE_Aztec` -> BombDefuse; `cs_office`/`as_oilrig`/`es_trinity` -> Classic + Missing Hostage/Vip/Escape; `fy_dust_c11`, `aim_map`, `awp_india`, `dm_x`, `ka_x` -> Classic; `de`, `dex_`, `""`, nullptr, `maps/de_x` -> Classic/None.
- `TestModeResolve`: setting beats prefix both ways; undefined -> prefix; unknown setting on `de_x` -> Classic/SettingUnknown; `Name` / `SourceName` / `MissingName` strings exact; out-of-range enum -> `""`; `KeepsBombSites` both values.
- `TestModeSingleplayer`: `Resolve("", "de_dust2_cz", false)` -> Classic, spDowngraded, Prefix; `("de","fy_x",false)` -> Classic, downgraded, Setting; `("classic","de_x",false)` -> not downgraded; every MP case unchanged and never downgraded.
- `TestBombSiteFilterList`: `IsBombSiteClass` for the two bomb classes (case-insensitive), `weapon_c4` only with `mapLoading`, and false for `func_buyzone`, hostage / VIP / escape classes, `info_map_parameters`, `info_tf_objective`, `""`, nullptr; `ShouldRemove` over the full truth table (class x keepsBombSites x mapLoading).
- `client/minimap_selftest.cpp` `TestObjectivesByMode` (via `tf_minimap_selftest`): lump with 2 `func_bomb_target`, 1 `info_bomb_target`, 1 `info_tf_objective`: mode 0 and Classic -> only the objective badge; BombDefuse -> 4; Classic -> BombDefuse -> Classic without re-parse flips the list each time; letters of the kept badges unchanged.
Branch coverage of `tf_game_mode.cpp`: 100 %; the filter functions: every branch of the truth table. The mode-factory / `Mode()` null guard is covered by the logged runs.

Logged runs (test build, `TF_EXPECT_KIND=test`, own worktree dist; logs and screenshots stored under `evidence/`):
- Matrix of 12: SP and listen server (`+maxplayers 4`, second client) x `de_dust2_cz` / `fy_dust_c11` x `tf_mode` unset / `classic` / `de`: check the `TFGAMERULES ... mode= source=` line; every SP run is classic; SP `de_dust2_cz` unset and SP `+tf_mode de` also log `TFMODE singleplayer ...`; the client logs `TFMODE client mode=`; the late joiner gets the message.
- Non-bomb-defuse with bomb targets, MP: `+tf_mode classic +map de_dust2_cz`: removal line with the real counts, `tf_test_bombsites` -> `0 0 0`, both clients `TFMINIMAP bomb sites hidden`, radar screenshot without A / B, `TFRadar` dump (developer 2) has no bomb entries.
- Same in SP (`run.bat x64 +map de_dust2_cz`), then save and load: still 0 and no badges.
- Bomb defuse keeps them, MP (`de_dust2_cz`, prefix): no removal, `tf_test_bombsites` prints the map's counts (2 `func_bomb_target` expected), badges A / B drawn (screenshot).
- Mode change + restart: `tf_mode classic` then `restart` -> removed, no badges; `tf_mode ""` then `restart` -> kept, badges back.
- `fy_dust_c11`: removal line with zeros, gameplay unchanged; `give c4` still works after start.
- Real-build smoke (`build-game.bat x64`): `de_dust2_cz` SP + listen server, no `Host_Error`; classic gameplay unchanged on `fy_dust_c11` (spawn, fire, drop); log lines present (they are in both builds), test commands absent.
Screenshots are checked against each other side by side before I report them (radar with and without badges).

## 4. Existing tests touched
None changed or deleted. `client/minimap_selftest.cpp` gets one new test added.

## 5. Other
- **Database / DB diagram:** no change (no database).
- **Environment variables:** none. New setting: server cvar `tf_mode` (documented in `TACTICAL_FORCE.md`; README build/run section gets a one-line example `scripts\run.bat x64 +tf_mode de +map de_dust2_cz`).
- **Build / lint:** `scripts\build-game.bat x64` and `scripts\build-game.bat x64 test`, no lint step.
- **PRs:** fork PR `tf/p15b-game-mode-selection` -> `master` (merged by me after tests pass, then tag), then hl PR `features/p15b-game-mode-selection` -> `main` with the gitlink bump; ready for review, with the evidence list.
- **SP/MP parity:** all hooks delegate identically from both rules classes; the only SP difference is the human-approved downgrade of bomb defuse to classic in SP, with its log line; the bomb-site removal and radar filter apply identically in SP and MP.

## 6. Points to confirm (small, none blocking)
1. Map-placed `weapon_c4` detection for `tf_test_bombsites`: I plan to mark the entity during the map-loading window (a bit in the C4 entity once P15d exists; until then the test counts by classname on entities that survive, which is 0 by construction). Acceptable?
2. The filter only removes `func_bomb_target` / `info_bomb_target` that reach `DispatchSpawn`; until P15e adds the real classes the engine finds no spawn function for them anyway. I will make the filter work by classname so it holds before and after P15e.

## 7. Implementation result (2026-12-03)

- Fork PR redplane/PrimeXT#115 merged (merge commit `7a8ca602`), tag **tf-base-114** (P15a had taken tf-base-113 first; I merged fork master into my branch, rebuilt both kinds and re-ran every test and run on the merged code).
- Both builds clean (`scripts\build-game.bat x64` and `x64 test` flags, built in a private build dir). `tf_mode_selftest`: 31 passed, 0 failed. `tf_minimap_selftest`: 110 passed, 0 failed (includes the new `TestObjectivesByMode`).
- Logged runs, test build: SP and MP, `de_dust2_cz` and `fy_dust_c11`, `tf_mode` unset / `classic` / `de` (12 runs), each matching the design table (every SP run classic, SP `de_dust2_cz` unset and SP `+tf_mode de` log `TFMODE singleplayer`); `tf_test_bombsites` 0 0 0 outside bomb defuse and 2 0 0 in bomb defuse on `de_dust2_cz`; both MP clients log `TFMODE client` and `TFMINIMAP bomb sites`; mode change + `restart` (defuse -> classic -> defuse) applies each time; real-build smoke runs (SP and MP, no Host_Error, test commands absent). MP runs used their own port (`-port 27215`, second client `-port 27216`).
- Evidence: `evidence/radar_mp_mode_change_side_by_side.jpg` (same position: bomb defuse A/B, classic none, defuse A/B back), `evidence/radar_mp_vs_sp_side_by_side.jpg`, `evidence/log-excerpts.txt`.
- Not exercised: a save made before this task (the `CTFMapMarker::Activate` backstop is code-only); a map-placed `weapon_c4` and run-time `give c4` (no C4 class until P15d, count is 0 by construction, as agreed); the SP save/load run (only SP start-up runs were captured).
- FGD, back-weapon and ground JSON: no change (no weapon added). No new environment variables, no database change.
