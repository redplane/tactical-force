# P15at: a multiplayer map change no longer crashes the client; agent runs keep the crash handler: architecture design

- **Task:** P15at (`plans/2026-12-07_2026-12-11/p15at-mp-mapchange-crash/`). Feature: F15at (bug fix). Decided by the human 2026-12-09 ("Fix all").
- **Depends on:** none (built on the latest `tf-base` tag, `tf-base-184` today, after P15as.5).
- **Branches:** fork `tf/p15at-mapchange-load-entity` from the latest `tf-base-N` (tag `tf-base-N+1` after the merge); hl
  `features/p15at-mp-mapchange-crash` (bumps `game/primext`, changes `scripts\run.bat`, `scripts\start-unfocused.ps1`, `README.md`, adds the plan
  and evidence). The engine (`engine/xash3d-fwgs`) is not touched.
- **Status: READY.** No existing test changes (one self-test command gains new checks; nothing existing is edited or removed).
- **Author:** architect agent, 2026-12-09. The human delegated design approval ("I only care about the final result"). No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Fix shape | One small helper, `tf_load_entity`, gives the renderer "client entity 0, or a static zeroed fallback entity when the engine has no client entities". The **load-time** readers of entity 0 use it (studio `ProcessUserData`, world `Mod_ShaderSceneForward`); `ShaderSceneForward` itself also resolves a null `RI->currententity` through it (defence in depth). Two **menu-reachable** writers of entity 0 (`R_ClearScene`, `GL_BackendStartFrame`) skip the write when there is no entity. In-game-only render readers are left as they are (section 3.4). | architect |
| D2 | Why a fallback entity and not only a null check | Upstream semantics are "use *some* valid entity while loading" (comment "to get something valid here"); the readers need a render mode and effects, not an identity. A zeroed `cl_entity_t` gives exactly the values the world entity has (render mode `kRenderNormal` 0, effects 0, `iuser1` 0), so the shader options built from it are the same as the ones built from a live entity 0. A null check alone would need a "what if null" branch in every reader (3 in `ShaderSceneForward`, 6 in `Mod_ShaderSceneForward`); the fallback keeps those functions unchanged in logic. | architect |
| D3 | Rendering on the new map | Unchanged by construction: (a) the options from the fallback equal the options from worldspawn; (b) `LoadStudioMaterials` already calls `forwardScene.Invalidate()` after its precache (upstream line "don't keep shadernum"), so the first real draw rebuilds every studio shader with the real entity; (c) a world surface's cached `forwardScene` is checked against `lastRenderMode` (0 from the fallback, 0 for worldspawn) and `Mod_ResortFaces` rebuilds the world shaders when params change. A test-build cvar forces the fallback on a normal load (D5) so this is shown on screenshots, not only argued. | architect |
| D4 | `run.bat` agent mode keeps the crash handler | Drop `-noch` from the `TF_NO_MOUSE` path. The engine's Windows crash handler (`engine/platform/win32/crash_win.c`, read-only) shows a **modal SDL message box titled `Sys_Crash` before** it writes the stack to `engine.log` (`SDL_ShowSimpleMessageBox` then `Sys_PrintLog`), and with `-dev 2` it does not quit afterwards. So `start-unfocused.ps1` gains a crash-dialog watcher: it reads the dialog's text (UI Automation), saves it, dismisses the dialog so the engine logs the stack, then ends its own child process after a short grace and reports `CRASH`. The foreground hand-back loop stays. Normal (human) runs are unchanged. | architect |
| D5 | Test hook | Test-build cvar `tf_dev_load_fallback` (client, default 0; 1 = every load-time lookup returns the fallback even when entity 0 exists). Used to prove D3 in SP and on a direct map start. Real game: no setting. | architect |
| D6 | Why the bug shows only now (the human's question) | The engine's multiplayer `map` path disconnects the local client first (`CL_Disconnect` -> `CL_ClearState` -> `CL_FreeEdicts`), and the client entity array stays NULL until the new `svc_serverdata` (`CL_ParseServerData` -> `CL_InitEdicts`). The listen server spawns the new map's entities in between, and a studio model that is **not already loaded** goes through the client's `ProcessUserData` then. `fy_dust_c11` -> `de_dust2_cz` loads new props (`du_barl2.mdl` and friends); the reverse needs no new studio model, and SP takes no disconnect. The evidence answers it with: the tf-base-179 confirmation run, the probe line (entity 0 NULL at the first new studio model), and a note of which earlier evidence runs changed map in MP (expected: none with this pair, P15as.5 was the first MP `map` between them). | developer (evidence) |

## 1. Goal

A multiplayer (and single-player) map change never dereferences a missing client entity 0 while models load, rendering on the new map is the same
as on a direct start, and an agent run of `run.bat` leaves the engine's crash stack in the log without capturing the mouse or taking the focus.

## 2. Database, API, environment

- **Database changes:** none. **API changes:** none.
- **Environment variables:** none new. `TF_NO_MOUSE` (existing, `scripts\run.bat`) changes meaning only in that it no longer passes `-noch`.
- **Console variable (test build only, not an environment variable):** `tf_dev_load_fallback` (client DLL, float, default `0`; `1` forces the
  fallback entity at every load-time lookup; any other value reads as 0). Registered under `TF_DEV_TESTS` only.

## 3. Design: bug 1 (fork `redplane/PrimeXT`)

### 3.1 Helper (new, `client/render/tf_load_entity.h` / `client/render/tf_load_entity.cpp`; `render/*.cpp` is globbed by `client/CMakeLists.txt`)

```cpp
// P15at: client entity 0 for code that runs while models load. During a multiplayer map change the engine frees the client entity array
// (CL_Disconnect -> CL_ClearState -> CL_FreeEdicts) before the new serverdata, while the listen server already precaches the new map's models.
namespace tf_load_entity
{
enum class Site : unsigned char { Studio = 0, World };

cl_entity_t *Fallback( void );                                // a static cl_entity_t, re-zeroed on every call (index 0, model nullptr,
                                                              // rendermode kRenderNormal, effects 0); never null
cl_entity_t *WorldOrFallback( cl_entity_t *world );           // pure: world != nullptr -> world, else Fallback()
bool IsFallback( const cl_entity_t *e );                      // e == the static entity
cl_entity_t *ForLoad( Site site, const char *what );          // WorldOrFallback( GET_ENTITY( 0 )); in the test build, tf_dev_load_fallback 1
                                                              // forces Fallback(). When the fallback is returned it logs (both builds, see 3.5)
const char *SiteName( Site s );                               // "studio", "world"; "" out of range
#ifdef TF_DEV_TESTS
void RegisterDevCvar( void );                                 // tf_dev_load_fallback; called from the client init next to the other tf_dev_ cvars
#endif
}
```

Re-zeroing on every `Fallback()` call guarantees no caller can leave state in it for the next one (no caller writes to it today; the cost is a
memset of one `cl_entity_t` per model load). The fallback is never registered with the engine and never drawn.

### 3.2 Load-time readers (changed)

| Site | Today | Change |
|---|---|---|
| `client/render/gl_studio_init.cpp` `CStudioModelRenderer::ProcessUserData` (line ~2132) | `RI->currententity = GET_ENTITY( 0 );` | `RI->currententity = tf_load_entity::ForLoad( Site::Studio, mod->name );`. The rest unchanged. `RI->currententity` is left on that entity on return, as upstream leaves it on entity 0 (the next frame sets it per entity; after `CL_FreeEdicts` the previous value would dangle, so restoring it is worse). |
| `client/render/gl_studio_draw.cpp` `CStudioModelRenderer::ShaderSceneForward` (lines 3322, 3345, 3349-3353, 3444, 3491) | reads `RI->currententity->curstate.rendermode / .effects` | At the top: `const cl_entity_t *e = RI->currententity ? RI->currententity : tf_load_entity::Fallback();` and the five reads use `e`. Behaviour with a non-null current entity is identical. This covers `PrecacheStudioShaders` too (vertex-lit cache, `CreateStudioCacheVL`). |
| `client/render/gl_world_new.cpp` `Mod_ShaderSceneForward` (line 797) | `es->parent ? es->parent : GET_ENTITY( 0 )` | `es->parent ? es->parent : tf_load_entity::ForLoad( Site::World, worldmodel->name )`. Reached at load by `Mod_LoadWorld` -> `Mod_PrecacheShaders`, and by `Mod_ResortFaces` and the draw. With entity 0 present the result is the same pointer as today. |

`ShaderLightForward` (studio) and `Mod_ShaderLightForward` (world) were checked: they do not read the current entity. `R_GrassShaderSceneForward`
only asserts it. `CreateStudioCache` -> `LoadStudioMaterials` uses `LIGHTSTATIC_NONE`, so `ShaderSceneForward` does not touch `m_pModelInstance`
on the load path.

### 3.3 Menu-reachable writers (changed: skip when there is no entity)

After a multiplayer `disconnect` (no `CL_ClearEdicts` on that path) or during a reconnect, the menu's player-model preview calls the engine's
`pfnClearScene` -> `R_ClearScene`, and `pfnRenderScene` -> `GL_RenderFrame` -> `GL_BackendStartFrame`.

| Site | Today | Change |
|---|---|---|
| `client/render/gl_scene.cpp` `R_ClearScene` (line 231) | `GET_ENTITY( 0 )->hCachedMatrix = GL_CacheState(...)` | `if( cl_entity_t *w = GET_ENTITY( 0 )) w->hCachedMatrix = ...;` (no fallback: it is a per-frame cache write to the real entity) |
| `client/render/gl_backend.cpp` `GL_BackendStartFrame` (line 297) | `GET_ENTITY( 0 )->curstate.messagenum = r_currentMessageNum;` | the same null check. It sits after the `RP_DRAW_WORLD` early return, so today it is reached only with a world; the check is a guard, not a behaviour change. |

### 3.4 Audit of the other `GET_ENTITY( 0 )` / `RI->currententity` uses (unchanged, recorded in the plan)

| Site | Why it stays |
|---|---|
| `gl_rmain.cpp:647` (`R_MarkWorldVisibleFaces`), `gl_shadows.cpp:430`, `gl_sky.cpp:439`, `gl_world_new.cpp:2958` (`R_BuildFaceListsForLight`), `gl_grass.cpp:1408` (`R_PrecacheGrass`, called from `R_MarkWorldVisibleFaces`) | Run only inside a world render (`RP_DRAW_WORLD`), which the engine issues from `V_RenderView` in the active state, after `CL_InitEdicts`. |
| `gl_rmisc.cpp:727` (`GL_InitModelLightCache`, from `GL_MapChanged` -> `R_NewMap`) | The engine calls it after the new serverdata, when entities exist. |
| `gl_cull.cpp:160`, `gl_studio_draw.cpp:976/1047`, `gl_subview.cpp:100` | Pointer comparisons only; a NULL compares unequal, no dereference. |
| `gl_studio_init.cpp:179-417` (`StudioSetEntity`, `StudioSetupInstance`) | Draw-time, entity passed in. |

The developer re-runs `grep -rn "GET_ENTITY( *0 *)" client` and the `RI->currententity` reads in `client/render/gl_studio_init.cpp`,
`gl_studio_draw.cpp`, `gl_world_new.cpp` before the PR and records any new site in the plan with its class (load / menu / in-game / compare).

### 3.5 Log line (both builds)

When `ForLoad` returns the fallback: `TFLOADENT fallback site=<studio|world> model=<name> reason=<no-entities|dev>` (`reason=dev` only in the test
build with `tf_dev_load_fallback 1`). Printed with `gEngfuncs.Con_Printf`, deduplicated: not printed again when `(site, model)` equals the last
printed pair (the world site calls once per surface). Expect one line per new studio model on the fy -> de MP change, none on SP or direct starts.

### 3.6 Documentation

`game/primext/TACTICAL_FORCE.md`: a short P15at section: the engine frees client entities during an MP reconnect while the listen server precaches;
load-time render code must use `tf_load_entity::ForLoad`, never `GET_ENTITY( 0 )` directly; the `TFLOADENT` line; `tf_dev_load_fallback`.

## 4. Design: bug 2 (hl, `scripts\`)

### 4.1 Why `-noch` was added

hl commit `82863df` (P15o phase D, 2026-12-03, "background runs: no crash dialogs"): `run.bat` (TF_NO_MOUSE path) passes `-noch` and
`start-unfocused.ps1` sets `SetErrorMode( 3 )`, so that a crash in an agent run never pops a dialog that steals the human's focus or blocks the run.
The README row claims "the stack is still in `engine.log`"; that is not true: with `-noch` the engine installs no exception filter, so no stack is
written at all. This task corrects it.

### 4.2 Engine behaviour with the handler on (read-only facts, FWGS `engine/platform/win32/crash_win.c`, `engine/common/host.c`)

1. `Sys_SetupCrashHandler` calls `SetErrorMode( SEM_FAILCRITICALERRORS )`, which **replaces** the inherited mode (drops our
   `SEM_NOGPFAULTERRORBOX`), then installs `Sys_Crash`.
2. `Sys_Crash` -> `Sys_StackTrace`: builds the text (`Ver: ...`, `Crash: address 0x..., code 0x...`, `Exception: file:line`, up to 25 frames),
   shows `SDL_ShowSimpleMessageBox( ERROR, "Sys_Crash", text, NULL )` (modal, no parent window, blocks the crashing thread), **then**
   `Sys_PrintLog( text )` (unbuffered write to `engine.log`).
3. With `-dev 2` (`host_developer > 0`) it does not `Sys_Quit`: it destroys the console and returns the previous filter's result or
   `EXCEPTION_CONTINUE_EXECUTION`, so the process either re-faults in a loop or reaches Windows Error Reporting.

So without help the agent run blocks forever on the dialog and the stack never reaches the log.

### 4.3 `scripts\run.bat`

- TF_NO_MOUSE path: remove ` -noch` from `-ArgLine`; nothing else changes (`+m_ignore 1 -nowriteconfig`, `-dev 2 -log -console -windowed`,
  `start-unfocused.ps1`, `exit /b %ERRORLEVEL%`).
- The header comment for `TF_NO_MOUSE` says the crash handler stays on and the watcher records and dismisses its dialog.
- Normal path (`start "" xash3d.exe ...`): unchanged byte for byte.

### 4.4 `scripts\start-unfocused.ps1`

Keep: `SetErrorMode( 3 )` before `CreateProcess` (covers loader errors before the engine resets the mode), `SW_SHOWNOACTIVATE`, the 100 ms
foreground hand-back loop, the exit code / log check. Add, inside the same loop:

1. **Crash dialog watcher.** Every sample, look for a top-level window of the child process (`GetWindowThreadProcessId` == child pid) whose title
   is `Sys_Crash` (UI Automation: `AutomationElement.RootElement.FindFirst( Children, And( ProcessId == pid, Name == "Sys_Crash" ))`,
   `Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes`; works on both the classic dialog and the TaskDialog SDL2 may use). When found:
   a. collect the text of every descendant `Text` / `Document` element, write it to `<Dir>\crash-dialog.txt` (UTF-8, overwritten) and print it
      to the run output under `start-unfocused: CRASH DIALOG (Sys_Crash):`;
   b. dismiss it: `InvokePattern.Invoke()` on its first `Button` descendant; if there is none, or the window is still there after 1 s, post
      `WM_CLOSE` to its handle (SDL's OK button is the escape default, so close is allowed); record which way worked;
   c. remember the time of the dismissal.
2. **Stack in the log.** After a dismissal, wait up to 5 s for a line matching `^.*Crash: address` in `<Dir>\engine.log` (the engine writes it right
   after the dialog closes); then wait up to 5 s more for the process to exit by itself; if it has not, call `TerminateProcess` on **its own
   child handle** (`$pi.hProcess`, exit code 3; never by name, never another process).
3. **WER.** If a `WerFault.exe` process appears whose command line contains `-p <child pid>` while the child is crashing, post `WM_CLOSE` to its
   top-level windows (it is the report for our own child). The developer records in the evidence whether it ever appeared; normally step 2 ends
   the child before.
4. **Final check.** The crash pattern for `engine.log` becomes `Sys_Crash|Crash: address|Sys_Error|Host_Error`. A run that saw the dialog, or
   ended by step 2, reports `start-unfocused: CRASH: ... stack in engine.log (and crash-dialog.txt)` and exits 1. The old hint "rerun without
   TF_NO_MOUSE" is removed (the stack is now there).
5. **Focus.** The dialog is created by the game process, so the existing hand-back loop already returns the foreground within one sample; the
   dialog is dismissed within about 100-200 ms of appearing. UI Automation `Invoke` and `WM_CLOSE` need no focus, and nothing sends keystrokes.
   This is the same at-most-a-sample exposure the run already accepts at startup.

### 4.5 `README.md`

Rewrite the `TF_NO_MOUSE` row's last column: no `-noch`; the engine's crash handler stays on; the watcher saves the `Sys_Crash` dialog text to
`crash-dialog.txt`, dismisses it, lets the engine write the stack to `engine.log`, ends its own child and reports `CRASH`; `Sys_Error` /
`Sys_Warn` boxes are still not dismissed (unchanged); a human run is unchanged.

## 5. Tests to define

### 5.1 Self-test (test build; added checks, nothing existing changes)

File `client/tf_studio_blend_selftest.cpp` (command `tf_studio_blend_selftest`, the client render self-test, already in every self-test run):
new function `TestLoadEntityFallback()` called from the command, checks:

- `WorldOrFallback( p )` returns `p` for a non-null pointer (a local `cl_entity_t`).
- `WorldOrFallback( nullptr )` returns non-null, `IsFallback` true, `index` 0, `model` nullptr, `curstate.rendermode == kRenderNormal`,
  `curstate.effects == 0`, `curstate.iuser1 == 0`.
- Re-zero: write `rendermode = kRenderTransAdd` and `effects = EF_FULLBRIGHT` into `Fallback()`, call `Fallback()` again, both are 0.
- `IsFallback` false for a local entity and for `nullptr`.
- `SiteName` for both sites and `""` for an out-of-range value.
- `ForLoad`: with `tf_dev_load_fallback 1` it returns the fallback (saved and restored around the check); with 0 and a running map it returns
  `GET_ENTITY( 0 )`; with no map it returns the fallback (SKIP the live half when no map is running, counted as a skip).
- Shader equality (live, needs a map with a studio model loaded, else SKIP): for the first loaded studio model's first material, build
  `ShaderSceneForward` with `RI->currententity` = entity 0 and again with the fallback (material `forwardScene` invalidated before each, restored
  after), and check the two shader handles are equal. Needs a test-build accessor on `CStudioModelRenderer` (`#ifdef TF_DEV_TESTS`), or the check
  may be replaced by the D5 screenshot proof if the accessor is invasive; the plan says which.

All other self-test commands stay green (the usual full self-test run, test build).

### 5.2 Evidence runs (agent runs: `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_EXPECT_KIND=test` / `game`)

Each case: the log shows the new map loaded (`Mod_LoadWorld: <map>` / `TFGAMERULES ... map=<map>`), frames after it (an `echo ===AFTER` and a
screenshot), no `Crash: address` / `Sys_Error` / `Host_Error`, and the run exits 0. Copy the needed investigation logs from
`D:\big-projects\hl-crash\.tools\crash-logs\` into `evidence/` (that worktree will be removed).

| # | Case | Build |
|---|---|---|
| E1 | MP listen (`+maxplayers 4`), `fy_dust_c11` -> `map de_dust2_cz` (the original crash): no crash, `TFLOADENT fallback site=studio model=models/props/du_barl2.mdl reason=no-entities` present | test and real |
| E2 | MP `de_dust2_cz` -> `map fy_dust_c11` | test and real |
| E3 | MP repeated in one session: fy -> de -> fy -> de | test and real |
| E4 | MP with bots (`bot_quota 3`, or `bot_add t` / `bot_add ct`), both directions: bots present and moving on the new map (bot log lines after the change) | test and real |
| E5 | MP `changelevel de_dust2_cz` from fy (and back): no crash; record whether the changelevel path frees entities (expect no `TFLOADENT` lines: `CL_ParseServerData` frees and re-creates them in one call) | test and real |
| E6 | SP (`+maxplayers 1`): fy -> `map de_dust2_cz`, de -> `map fy_dust_c11`, and `changelevel` both ways (the closest changelevel case: no map pair here has a `trigger_changelevel`; the plan says so) | test and real |
| E7 | No-new-precache case: MP `map fy_dust_c11` from `fy_dust_c11` (and SP the same): works, no `TFLOADENT` line | test |
| E8 | D5 proof: `tf_dev_load_fallback 1`, start `de_dust2_cz` directly (SP and MP) and do E1: `TFLOADENT ... reason=dev` lines, and the props look the same | test |
| E9 | Screenshots of the `du_barl2` barrels (same `setpos` / `setang`, 1600x900): de_dust2_cz started directly vs after fy -> de, SP and MP, and the E8 run; side by side in the evidence, judged by eye | test (real for E1 only) |
| E10 | Confirmation on `tf-base-179` (P15ar, before the knife work): build that tag (hl commit `ed68275` for matching content) in a scratch worktree, run E1 in MP: crashes; with the new `run.bat` the stack (`ShaderSceneForward` ... `ProcessUserData`) is in `engine.log` and `crash-dialog.txt` | test |
| E11 | Crash stack in agent runs: E10 (or the unfixed `tf-base-184` build in `D:\big-projects\hl-crash`) shows the stack in the log, the watcher's `CRASH DIALOG` output, the dismissal method, the run exiting 1 within ~15 s of the crash, no `WerFault` window (or it was closed, recorded); the mouse was never captured and the focus stayed with the caller's window (one foreground sample log line from the watcher, or a note) | test |
| E12 | A normal `run.bat` launch (no `TF_NO_MOUSE`) still starts the game as before (command line printed or captured; no `-noch` was ever there) | real |
| E13 | Dedicated server, if the FWGS build runs `xash3d.exe -dedicated +maxplayers 4 +map fy_dust_c11`: a client `connect 127.0.0.1`, server `map de_dust2_cz`: no crash. If `-dedicated` does not run with our build, the plan says so (the task does not require it). | real |
| E14 | Full self-test run (test build): 0 FAIL, including `TestLoadEntityFallback` | test |
| E15 | Real-build smoke (SP map, MP listen with a second client), no `Host_Error` | real |

Answer for the human (D6) in the plan and PR: the tf-base-179 result, the reason, and which earlier MP evidence changed map between these two maps.

## 6. Files to create / change

Fork `redplane/PrimeXT` (branch `tf/p15at-mapchange-load-entity`):

- create `client/render/tf_load_entity.h`, `client/render/tf_load_entity.cpp`
- change `client/render/gl_studio_init.cpp` (`ProcessUserData`)
- change `client/render/gl_studio_draw.cpp` (`ShaderSceneForward`)
- change `client/render/gl_world_new.cpp` (`Mod_ShaderSceneForward`)
- change `client/render/gl_scene.cpp` (`R_ClearScene`), `client/render/gl_backend.cpp` (`GL_BackendStartFrame`)
- change the client init that registers the other `tf_dev_` client cvars (call `tf_load_entity::RegisterDevCvar` under `TF_DEV_TESTS`)
- change `client/tf_studio_blend_selftest.cpp` (`TestLoadEntityFallback`), and `client/render/gl_studio.h` only if the test accessor is used
- change `TACTICAL_FORCE.md` (P15at section)

hl (branch `features/p15at-mp-mapchange-crash`): `game/primext` gitlink -> `tf-base-N+1`; `scripts/run.bat`; `scripts/start-unfocused.ps1`;
`README.md` (TF_NO_MOUSE row); `plans/2026-12-07_2026-12-11/p15at-mp-mapchange-crash/implementation-plan.md` and `evidence/` (cfgs, log excerpts,
small screenshots or crops only; no large images, no game content).

No weapon is added: no FGD, loadout catalogue, back or ground data file change.

## 7. Contract summary

```cpp
namespace tf_load_entity {
enum class Site : unsigned char { Studio = 0, World };
cl_entity_t *Fallback( void );
cl_entity_t *WorldOrFallback( cl_entity_t *world );
bool IsFallback( const cl_entity_t *e );
cl_entity_t *ForLoad( Site site, const char *what );
const char *SiteName( Site s );
#ifdef TF_DEV_TESTS
void RegisterDevCvar( void );
#endif
}
```

Log: `TFLOADENT fallback site=<studio|world> model=<name> reason=<no-entities|dev>`. Test cvar: `tf_dev_load_fallback` (0 / 1).
`start-unfocused.ps1` outputs: `start-unfocused: CRASH DIALOG (Sys_Crash):` + text, `start-unfocused: dismissed by <invoke|wm_close>`,
`start-unfocused: CRASH: ...`; file `<dist>\crash-dialog.txt`.

## 8. Done when

- Fork PR merged and tagged `tf-base-N+1`; hl PR merged with the gitlink bump, the script and README changes, the plan and evidence.
- Clean x64 builds (test and real); E1-E15 shown (E13 as feasible); self-tests 0 FAIL; screenshots judged equal by eye.
- The engine submodule is unchanged; no Valve/CS content committed.
