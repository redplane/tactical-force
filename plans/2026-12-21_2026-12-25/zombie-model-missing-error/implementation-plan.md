# A missing zombie model is an error (task B)

Developer, 2026-12-25. Pre-approved by the human ("I only care about the final result"); decision: "Missing zombie model -> error". Zombie is multiplayer only.

## Behaviour chosen

Before: a missing `models/player/zombie/zombie.mdl` only logged `TFZOMBIE warning: player model ... is missing (the zombie keeps the look model)` and the match ran with a stand-in model; a missing hand model fell back to the knife's own v_ model.

Now (**the server refuses the Zombie match, the map still loads**): `InstallGameRules` (the once-per-map-load point where the game play is resolved) checks the required files before `tf_game_mode::Resolve`. When one is missing, `Resolve` returns the map's own game play instead of Zombie (`Resolution::zombieAssetsMissing`, source `setting`; the same fallback an unfitting map gets). So:

- no Zombie match starts (`TFZOMBIE match=off`, `sv_tf_zombie 0`, no countdown, no infection), nothing crashes: no `Sys_Error`, no `Host_Error`, no disconnect;
- the host (and any player) sees the error: the engine log gets `TFZOMBIE error: Zombie mode is off on <map>: the zombie player model models/player/zombie/zombie.mdl is not installed. Run scripts\import-dev-assets.bat, then restart the server. This match plays the map's own game play instead.` (`at_error` in the test build, `pfnServerPrint` to the server console; the real game's quiet `engine.log` keeps the chat lines the players see), and every human player gets two chat lines and a centre-of-screen line 4 s after he is first seen (his HUD is up) and again every 60 s while the map runs;
- the zombie hand model of every zombie class is checked the same way (`models/weapons/zombie-classic/v_zombie-classic.mdl`); sounds stay warnings (the stock sound plays).

Why not "return to the menu": a refusal that unloads the map from inside the map-load precache needs a changelevel / disconnect from inside game DLL init and a message channel to the menu (the engine shows only `Host_Error` text, which the human excluded). Why not only the Create Server menu: the menu does not cover a dedicated server, a `tf_mode zombie` set by a config or the console, or a map vote that picks Zombie. The server rule covers all of them; a menu hint can be added later without changing it.

The file must be in the mod folder (`tactical-force/<path>`), not only on the engine's search path: the Half-Life base folder holds a stock `models/player/zombie/zombie.mdl` (292 KB) that would answer for a missing mod model (the mod's is 1.4 MB). `InstalledInMod` opens `<gamedir>/<path>`.

## Changes (fork, branch `tf/zombie-model-missing-error` from `tf-base-377`)

- New `game_shared/tf_zombie_assets.{h,cpp}` (pure, both DLLs, added to both CMake lists): `RequiredFiles` (the Classic player model, then each class's hand model, from `tf_zombie_class`), `FirstMissing`, `KindName`, `ErrorText`, `ChatLine`, `ShortText`.
- `game_shared/tf_game_mode.{h,cpp}`: `Resolve( setting, map, multiplayer, zombieAssetsPresent = true )`, `Resolution::zombieAssetsMissing`; `zombieRefused` stays "refused for the map" only. Every existing caller keeps working (default argument).
- `server/tf_zombie_server.{h,cpp}`: `CheckAssets`, `AssetsPresent`, `AssetsError`, `NoticeFrame` (from `Frame`, which runs when no match is on too).
- `server/gamerules/gamerules.cpp`: `CheckAssets` before `Resolve`; log line `TFMODE zombie refused map=<map> reason=assets`.
- Tests: `client/tf_zombie_selftest.cpp` new `TestZombieAssets` (pure rule + `Resolve`); `server/tf_zombie_test.cpp` (test build) `TestMatch`: the `wantOn` expectation also needs the files present (existing test touched, behaviour with files present unchanged) and two new checks.
- `TACTICAL_FORCE.md`: "A missing zombie model is an error".

No weapon, no FGD, no database, no environment variable, no new cvar, `tf_version.h` untouched, no menu change.

## Tests

`TestZombieAssets`: required list (model first, one hand per class, table order, the paths), cut and empty lists, `FirstMissing` (none, model, hand, both, no list, n <= 0), the error text (map, kind, path, the fix, no map, empty map, cut to the buffer, null buffer, zero size), the chat lines (short enough for a user message), the centre text, kind names, `Resolve` (present -> Zombie; missing -> bomb-defuse with `zombieAssetsMissing`; default argument; unfitting map -> `zombieRefused`; single-player never reports it; classic and ghost ignore it).

## Evidence

`evidence/run_missing.sh <name> none|model|hand`: a scratch dist (`D:\big-projects\hl-botstuck`), files hidden by renaming and restored. Present: match on, `tf_zombie_selftest` 227 passed. Model hidden and hand hidden: the error, `match=off`, bomb-defuse, `error-shown`, a screenshot of the chat and centre text. Real build (`run_real.sh`): the same two runs and the single-player smoke run.

## Results (2026-12-25)

Test build, scratch dist `D:\big-projects\hl-botstuck`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `+tf_mode zombie`, `de_dust2_cz`, 6 bots; filtered logs `evidence/present.txt`, `model-missing.txt`, `hand-missing.txt`, screenshot `evidence/model-missing-chat.jpg`.

- **Files present** (`present.txt`): `TFZOMBIE match=on`, `mode=zombie`, `precache model=1 hand=1`, the countdown starts; `tf_test_zombie match` ok; `tf_zombie_selftest: 227 passed, 0 failed`.
- **Zombie player model hidden** (`model-missing.txt`): `TFZOMBIE error: Zombie mode is off on de_dust2_cz: the zombie player model models/player/zombie/zombie.mdl is not installed. Run scripts\import-dev-assets.bat, then restart the server. This match plays the map's own game play instead.`, `TFZOMBIE match=off`, `TFGAMERULES ... mode=bomb-defuse`, `TFMODE zombie refused map=de_dust2_cz reason=assets`, `TFZOMBIE error-shown player=1`; no countdown, no zombie; the map plays normally as bomb-defuse; no `Host_Error` / `Sys_Error` / crash. The screenshot shows the two chat lines (bottom left) and the centre line "Zombie mode is off: zombie player model missing". The stock `valve/models/player/zombie/zombie.mdl` in the dist's base folder did not hide the error (the mod folder is checked).
- **Hand model hidden** (`hand-missing.txt`): the same with `the zombie hand model (v_ knife) models/weapons/zombie-classic/v_zombie-classic.mdl`; the notice repeats after 60 s (`error-shown` twice).
- **Self-tests** (`evidence/selftests.txt`): `tf_zombie_selftest` 227 passed (25 new), `tf_bot_selftest` 1517, `tf_navmesh_selftest` 233, `tf_nav_selftest` 211, `tf_create_server_selftest` 135, `tf_mode_selftest` 270, all 0 failed; every suite 0 failed.
- **Real build** (`engine-real-present.log`, `engine-real-hidden.log`, `smoke-real-sp.txt`): a Zombie match with 8 bots for 100 s with the files present and with the model hidden: no Host_Error / Sys_Error / crash in either; the hidden run's quiet `engine.log` holds the two chat lines (`Zombie mode is off: the zombie player model is not installed (models/player/zombie/zombie.mdl).`); `smoke-map.bat de_dust2_cz 40`: `logcheck: engine log OK (0 warnings)`.

## Gaps

- The Create Server menu does not warn before the host starts a Zombie server (it would need the same file rule in `menu_amd64.dll` and a menu build); the server refusal covers every way a Zombie match can be started.
- `SERVER_PRINT` of the error did not reach the real game's `engine.log` (the chat lines do); the test build's log has the `TFZOMBIE error` line.
