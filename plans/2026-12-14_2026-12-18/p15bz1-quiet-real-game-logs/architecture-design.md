# P15bz.1 - Quiet real game, verbose agent runs: architecture design

## Task

- **Folder:** `plans/2026-12-14_2026-12-18/p15bz1-quiet-real-game-logs/`
- **Feature:** F15bz.1 (added to `features.md` by the architect; `description.txt` is an architect draft, flagged for the product-owner).
- **Depends on:** none open. Builds on done work: **P14e** (`bin\BUILD_KIND.txt`, real vs test build), **P15at** (`start-unfocused.ps1` crash capture reads `engine.log`), **P15bi.2** (`TF_INSTANCE`), **P12f / P12k** (HUD panel boxes and their `TFHUD box` line).
- **Repositories:** **PrimeXT fork** (`tf/p15bz1-quiet-logs` from `tf-base-268`, tag `tf-base-269`) for the client and menu lines, then **hl** (`features/p15bz1-quiet-real-game-logs`): `scripts\run.bat`, README, gitlink bump. No mainui fork change (the menu lines are in PrimeXT `menu/`), no engine change.
- **Status:** **READY once the human answers OQ-1 to OQ-4** (each has a default). No existing test changes.

## Goal

A plain `scripts\run.bat x64` of the real game shows and prints no debug output, while evidence runs, smoke runs and the test build keep today's full logs.

## Findings (read-only, 2026-12-17)

Source: the human's own run, `dist\x64\engine.log` (Dec 17 08:04, `BUILD_KIND.txt` = `game`, args `-rodir D:\Games -game tactical-force -dev 2 -log -console -windowed -width 1600 -height 900`, Create server -> `de_dust2_cz`, TDM, bots): **11 935 lines**.

| What prints | How much | Why (engine source, read only) |
|---|---|---|
| `TFHUD box tdm ...` / `TFHUD box health ...` | **10 392 lines (87 % of the log)**, every frame while playing | `client/hud_panels_draw.cpp` `HUD_DrawPanelBox` caches the last rect in 4 slots keyed by the name's first letter. `"tdm"` (3 boxes per frame: score, SF, Rebel) and `"health"` both land in slot 0, so the cache never matches and the line is printed 3-4 times per frame through `Con_DPrintf` (developer >= 1). **A bug, and the main thing the human saw.** |
| Engine developer messages (`GL_CheckExtension`, `GL_LoadGPUBinaryShader`, `loading models/...`, `Adding WAD`, `execing`, `EXT:`, `SDL: [Error] Unknown sensor type` ...) | ~600 lines, mostly at start-up and map load | `-dev 2`: `Con_DPrintf` (dev >= 1) and `Con_Reportf` (dev >= 2) print only when `developer` > 0. |
| Server `TF...` lines (`TFBOT`, `TFSHOT`, `TFWANIM`, `TFANIM`, `TFPICKUP`, `TF ammo registry`, `TFGAMERULES` ...) | ~900 lines, at map load and on events | `ALERT( at_console / at_aiconsole )` -> engine `pfnAlertMessage` returns at once when `developer` <= 0 (`sv_game.c` 2865). Already silent without `-dev`. |
| Client and menu `TF...` lines (`TFLOADENT`, `TFLOADOUT`, `TFEYE ... side=client`, `TFHANDSHAKE`, `TFMENU`, `TFCREATE`, `TFBUILD ... side=client` ...) | ~130 lines | `gEngfuncs.Con_Printf` (client) and `Con_Printf` (menu) are **not** gated by `developer`: engine `Con_Printf` prints whenever `host.allow_console` is set. 102 call sites (`Con_Printf( "TF` in `client/`, `game_shared/`, `menu/`), 29 files. |

What the engine does with each switch (`engine/xash3d-fwgs`, read only):

- `-dev N` sets `developer` = N **and** `host.allow_console` (host.c 1062).
- `-console` sets `host.allow_console` only (host.c 1080): the `~` console opens; `Con_Printf` text goes to the console and engine.log.
- `-log` writes `engine.log`. A crash stack is written with `Sys_PrintLog` directly (crash_win.c 208), so it reaches engine.log with or without `-dev`.
- **The overlay the human sees:** while playing, `Con_DrawNotify` draws the last console lines over the top-left for `con_notifytime` (3 s) whenever `host.allow_console` is set (console.c 2221). With `-dev 2` that is the TFHUD flood plus every TF line.
- **In a multiplayer game the engine forces `host.allow_console = true`** (cl_parse.c 904), whatever the command line. So in MP, even without `-dev` and `-console`, every `Con_Printf` line (the client and menu TF lines, and engine `Con_Printf` lines) still reaches the console and the top-left overlay. **Removing `-dev` alone is not enough for MP**: the client-side TF lines must also be gated (part B).
- `start-unfocused.ps1` and `smoke-map.bat` (agents) need the verbose engine.log (TFBUILD, TFVERSION, `Host_Error`, TF lines).

Other `developer`-dependent behaviour (stock PrimeXT / mainui, unchanged by this task, noted for the reviewer): mainui's Game options hide the network `rate` item at developer < 1 and `cmdrate` / `updaterate` at < 2; `gl_studio_init.cpp` 204 forces the HL helmet body on non-TF player models in SP only when developer > 0 (TF's terror / sas / vip models are excluded); the minimap log (`Minimap_LogEnabled`) follows developer. None is a TF gameplay rule.

## Decisions

| # | Decision | Why |
|---|---|---|
| D1 | `run.bat` picks a **log level**: `verbose` (today's `-dev 2 -log -console`) or `quiet` (`-log -console`, no `-dev`; see OQ-1 / OQ-2). | The engine cannot be edited; the command line is the only switch for engine developer messages and server ALERT lines. |
| D2 | Level choice, first match wins: `TF_DEV_LOG=1` -> verbose; `TF_DEV_LOG=0` -> quiet; `TF_NO_MOUSE=1` -> verbose; installed kind `test` or `unknown` -> verbose; otherwise (kind `game`) -> **quiet**. `run.bat` echoes `run: log=<level> (<reason>)`. | Every agent run already sets `TF_NO_MOUSE=1` (rule "agent runs never grab the mouse"), so evidence and real-build smoke runs stay verbose with no change to any agent procedure; the test game is a developer tool. The human's plain run of the real game becomes quiet. `TF_DEV_LOG=1` lets him turn the logs on when he wants them. |
| D3 | `scripts\smoke-map.bat` keeps `-dev 2 -log -console` unchanged. | Agent-only tool; its header says "same arguments as run.bat": update that comment to "as run.bat's verbose level". |
| D4 | **Client and menu TF diagnostic lines print only at developer >= 1**, the same as the server's `ALERT( at_console )` lines already do: each spontaneous `Con_Printf( "TF..." )` in the real-build client and menu code becomes `Con_DPrintf( "TF..." )` (`gEngfuncs.Con_DPrintf` in the client, mainui's `Con_DPrintf` macro in `menu/`). The text of every line is unchanged. | Needed for MP (the engine forces the console on). `Con_DPrintf` is the stock gate (engine `sys_con.c` 414); no new helper. The CLAUDE.md rule "the TF... log lines exist in both builds" stays true: they are compiled in both and printed when developer >= 1, as the server lines are. |
| D5 | Sites **not** changed by D4: (a) lines inside `#ifdef TF_DEV_TESTS` (test build only, always verbose); (b) a line that is the answer to a console command the player typed (its output is what he asked for); (c) `Con_Printf` lines that do not start with `TF` (stock PrimeXT) unless the quiet evidence run (E2 / E3) shows one printed during normal play, in which case it gets the same treatment and is listed in the PR. | Keeps the change to what the player can see; the evidence run finds anything left. |
| D6 | **Fix the TFHUD box flood:** `HUD_DrawPanelBox` logs a `TFHUD box` line once per distinct (name, rect), and again only after the screen size changes. A small pure helper `hud_box_log::ShouldLog` holds a table of up to 16 (name, rect) entries (cleared when the screen size changes; when full, the oldest entry is replaced). | Verbose logs drop from ~12 000 to ~1 500 lines per session; the line keeps its format, so the P12a/P12f/P12j evidence use of it still works. |
| D7 | Engine `Con_Printf` lines that still print during MP play in the quiet level (engine code, not editable) are listed by the evidence run; the human decides in OQ-4. | Not controllable from game code. |

## Database changes

None.

## API changes

None (no endpoints). Console behaviour only.

## Environment variables

| Name | Purpose | Required | Default | Example | Read by | Binding / validation |
|---|---|---|---|---|---|---|
| `TF_DEV_LOG` | Force the log level of `run.bat`: `1` verbose (`-dev 2 -log -console`), `0` quiet. | optional | unset (automatic, D2) | `1` | `scripts\run.bat` | `1` and `0` are the only meaningful values; anything else is treated as unset. Documented in `run.bat`'s header and the README environment table. |

`TF_NO_MOUSE=1` gains one effect (verbose logs when `TF_DEV_LOG` is unset): its README row and `run.bat` header line say so.

## Contracts

### `scripts\run.bat` (changed)

- After `KINDNOW` is read, compute `LOGLEVEL` and `LOGWHY` by D2, then `LOGARGS`:
  - verbose: ` -dev 2 -log -console`
  - quiet: ` -log -console` (default answers of OQ-1 and OQ-2; drop `-console` if OQ-1 says no, drop `-log` if OQ-2 says no)
- Echo `run: log=%LOGLEVEL% (%LOGWHY%)`, `LOGWHY` one of `TF_DEV_LOG=1`, `TF_DEV_LOG=0`, `TF_NO_MOUSE=1`, `kind=test`, `kind=unknown`, `kind=game`.
- Both launch lines (the `start-unfocused.ps1` `-ArgLine` and the `:normal` `start`) use `%LOGARGS%` in place of the literal ` -dev 2 -log -console`. No other argument changes; `TF_EXPECT_KIND`, `TF_INSTANCE`, `TF_WINDOW_SIZE`, `TF_NO_MOUSE` behave as today.
- When `TF_NO_MOUSE=1` and `TF_DEV_LOG=0` both apply, echo `run: WARNING quiet log in an agent run: not evidence` (crash detection still works through the crash stack, but `Host_Error` lines in SP do not reach engine.log without the console).

### PrimeXT client / menu (changed): D4 rule

- `gEngfuncs.Con_Printf( "TF<...>", ... )` -> `gEngfuncs.Con_DPrintf( "TF<...>", ... )` (identical arguments) for every real-build, spontaneous site under `client/`, `game_shared/` (client-side code paths), and `Con_Printf( "TF<...>" )` -> `Con_DPrintf( "TF<...>" )` under `menu/`. An indirect TF line (text built with `snprintf` then printed with `"%s"`, e.g. `TFCREATESTATE` in `menu/tf_create_server_menu.cpp`) is the same rule.
- No new function, header or cvar.

### `client/hud_box_log.h` (new, pure, both builds)

```cpp
namespace hud_box_log
{
constexpr int kMaxEntries = 16;
struct Rect4 { int x, y, w, h; };
// true when ( name, rect ) has not been logged at this screen size; records it. A new screen size clears the table.
bool ShouldLog( const char *name, const Rect4 &rect, int screenW, int screenH );
void Reset( void );	// for the self-test
}
```

`HUD_DrawPanelBox` replaces its `s_last[4]` cache with `hud_box_log::ShouldLog( name, { box.x, box.y, box.w, box.h }, RealParm( PARM_SCREEN_WIDTH, ScreenWidth ), RealParm( PARM_SCREEN_HEIGHT, ScreenHeight ))` and keeps the `Con_DPrintf` line text unchanged. Implementation in `client/hud_box_log.cpp` (or inline in the header), names compared by content (`strcmp`), not by pointer.

## Tests to define

### New self-test case in `client/hud_panels_selftest.cpp` (`tf_hud_selftest`, test build): `TestBoxLogOnce`

- First call for (`"tdm"`, A) at 1600x900 -> true; second identical call -> false.
- (`"tdm"`, B) and (`"tdm"`, C) after A -> true once each (three boxes under one name).
- Alternating (`"health"`, H) and (`"tdm"`, A/B/C) for 10 rounds after the first round -> never true again (the P15bz bug: today slot 0 thrashes).
- Same name, changed rect (`"health"`, H moved 1 px) -> true.
- Screen size changes to 1920x1080 -> the same (`"tdm"`, A) -> true again.
- 17 distinct entries -> the 17th is logged and the table does not overflow (the oldest is replaced; a re-query of the 17th -> false).
- `Reset()` then any entry -> true.

### Batch script and log gating (no unit harness): covered by the evidence runs below, each branch named.

### Existing tests that must change

None. (`TestHudBox*` cases do not read the log cache; no self-test greps a TF client line from a quiet run.)

## Evidence plan (developer, worktree dist only; `TF_LOADOUT_DIR=<worktree>\.tools\loadout`; never the human's `dist\x64`)

| # | Run | Expect |
|---|---|---|
| E1 | Test build, `TF_NO_MOUSE=1 TF_EXPECT_KIND=test`, `tf_hud_selftest` | `run: log=verbose (TF_NO_MOUSE=1)`; `TestBoxLogOnce` PASS; all other cases still PASS. |
| E2 | **Real build**, quiet level, `+map <SP map>`. Agents never grab the mouse, so the run uses `TF_NO_MOUSE=1 TF_DEV_LOG=0` (the same engine arguments as the human's plain run apart from `+m_ignore 1 -nowriteconfig`); one extra check: a plain `run.bat x64` with nothing set prints `run: log=quiet (kind=game)` (read the echo, close the game at once) | `run: log=quiet (TF_DEV_LOG=0)` plus the warning line; screenshots after spawn, after firing, after picking up a weapon: no text top-left; engine.log after `Spawn Server` holds no `TF` line and no engine developer line. |
| E3 | Real build, quiet, Create-server-equivalent listen server with bots (`+maxplayers 8`, a de_ / cs_ map, 2 min of play incl. a death and a respawn) | Same as E2 for MP (the engine forces the console on in MP: this is the run that proves D4). Every remaining line printed after the map is active is listed in the evidence README (expected: engine-only lines, for OQ-4). |
| E4 | Real build, `TF_DEV_LOG=1` plain run | `run: log=verbose (TF_DEV_LOG=1)`; `TFBUILD kind=game side=server` and `side=client`, `TFVERSION` lines present. |
| E5 | Real-build smoke run as agents do it (`TF_NO_MOUSE=1 TF_EXPECT_KIND=game`), SP and MP | `run: log=verbose (TF_NO_MOUSE=1)`; TFBUILD / TFVERSION lines present; no `Host_Error`. |
| E6 | Test build, plain `run.bat` | `run: log=verbose (kind=test)`. |
| E7 | Verbose MP run (as E5), 2 min of play | `TFHUD box` lines: a handful (one per box and screen size), not thousands; total log size compared with the human's 11 935-line log in the README. |
| E8 | Crash path: test build, `TF_NO_MOUSE=1`, the existing P15at crash trigger | `start-unfocused.ps1` still reports CRASH and the stack is in engine.log (unchanged path, regression check). |

## Files to create / change

PrimeXT (`tf/p15bz1-quiet-logs`):
- `client/hud_box_log.h` (new), `client/hud_box_log.cpp` (new, if not inline) and the client CMake source list.
- `client/hud_panels_draw.cpp` (D6).
- `client/hud_panels_selftest.cpp` (`TestBoxLogOnce`).
- The client / game_shared / menu files with real-build spontaneous `Con_Printf( "TF` lines (D4; about 29 files, 102 sites before excluding test-only and command-answer sites; the PR lists each file).
- `TACTICAL_FORCE.md`: one paragraph "Log lines (P15bz.1)": TF lines print at developer >= 1 on every side; `run.bat` levels.

hl (`features/p15bz1-quiet-real-game-logs`):
- `scripts\run.bat` (D1, D2, header doc of `TF_DEV_LOG` and the `TF_NO_MOUSE` addition).
- `scripts\smoke-map.bat` (header comment only, D3).
- `README.md` (environment table: `TF_DEV_LOG` row; `TF_NO_MOUSE` row; the run section says the real game runs quiet).
- `game/primext` gitlink -> `tf-base-269`.
- `plans/2026-12-14_2026-12-18/p15bz1-quiet-real-game-logs/` (implementation plan, evidence README, screenshots kept small).
- **Only after the human approves:** one sentence in the three agent wiring blocks and `CLAUDE.md` ("Test build vs real game" bullet): "`run.bat` is quiet for the real game unless `TF_DEV_LOG=1`, `TF_NO_MOUSE=1` or the test build is installed; client and menu TF lines print at developer >= 1 (`Con_DPrintf`)."

## Done when

Both builds compile clean (real and test); E1 to E8 pass with their logs and screenshots in the evidence folder; the human's plain command shows no debug text in SP and MP; agent runs are as verbose as before; PrimeXT PR merged and tagged `tf-base-269`; hl PR merged.

## Open questions for the human

| # | Question | Proposed default |
|---|---|---|
| OQ-1 | In the real game, should the `~` developer console still open in **single-player**? (In multiplayer the engine always allows it; that cannot change without editing the engine.) | **Yes, keep it** (`-console` stays in the quiet level): SP and MP then behave the same, and you can still type commands. With D4 no TF line reaches it. |
| OQ-2 | Should the real game still write `engine.log`? | **Yes** (`-log` stays): it costs nothing on screen and holds the crash stack if the game crashes, which is what we need to fix it. |
| OQ-3 | When you start the **test** build yourself with plain `run.bat`, should it stay verbose? | **Yes** (the test game is a developer tool). `TF_DEV_LOG=0` makes it quiet. |
| OQ-4 | If the quiet MP run (E3) still shows a few **engine** lines top-left during play (engine text the game code cannot stop), what then? | Report them in the PR first. If any appears in normal play, add `+con_notifytime 0` to the quiet level, which hides the top-left overlay entirely (side effect: the engine saves that setting in `config.cfg`; the verbose level then passes `+con_notifytime 3`). |


## Decisions by the human (2026-12-17), recorded by the developer

The human's answer: "Approve, make sure we only log what needed, do not print redundant information on screen. Once done, capture evidence then tell me." Read as:

- OQ-1: yes (`-console` stays in the quiet level). OQ-2: yes (`-log` stays). OQ-3: yes (the test build stays verbose with plain `run.bat`).
- OQ-4: strict. The quiet real game shows no engine or stock line on screen during normal play. If the quiet MP evidence run still shows any, `+con_notifytime 0` goes into the quiet level and `+con_notifytime 3` into the verbose level (D7 stays: engine lines that remain are listed).
- Beyond the `TF...` lines: any unprompted non-TF line of our game code (client, menu, server) that shows on screen in a quiet real-game run becomes developer-only, unless it is an error the player needs to see. The logs agents need stay (verbose level, `engine.log`, crash capture).
- The human pre-approved the implementation plan and the wiring sentence in `CLAUDE.md` and the three agent blocks; no separate approval step.
- **Outcome of the evidence (developer):** OQ-1 and OQ-4 collided. With `-console` the engine draws its console over the single-player loading screen (about 30 engine lines: `execing`, `Warning: Unknown command`, `Adding directory`), which is exactly the redundant screen text the human refused. The quiet level is therefore `-log +con_notifytime 0`: no `-dev`, **no `-console`** (the `~` console does not open in single-player; `TF_DEV_LOG=1` or the test build bring it back), and the notify time 0 hides the top-left lines in multiplayer, where the engine forces its console on. `engine.log` is kept (`-log`). Multiplayer still shows a few engine lines on the loading screen (engine code, listed in `evidence/README.md`). The console copy of death notices (`client/death.cpp`) became developer-only as well.
