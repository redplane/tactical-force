# P11g — View model always mirrored (remove `cl_righthand`): architecture design

- **Task:** P11g (`plans/2026-11-30_2026-12-04/p11g-viewmodel-always-mirrored/`). **There is no
  `description.txt` yet.** The architect does not write it. The product-owner (or the human) must create it.
  The proposed content is in §12.
- **Feature ID:** proposed F11.7. It amends F11.5 (P11e): the "`cl_righthand` 0 and 1" clause is replaced by a
  single, always-mirrored case.
- **Depends on:** P11e (merged, `tf-base-14`) and P11f (merged, `tf-base-15`). The fork branch
  `tf/p11g-viewmodel-always-mirrored` starts from `tf-base-15`, and the result is tagged `tf-base-16`.
  **Blocks:** nothing.
- **Status:** **ready for human review.** **Existing tests that must change: none** (§7). It waits for the
  `description.txt` (§12) and for the human's answers to OQ-G1..G3 (§11). Each open question has a default the
  developer builds.
- **Requirement (the human, relayed by the coordinator, 2026-11-28):** "I want to remove cl_righthand, I want
  cl_righthand always be 1. That means this game will flip the v model from Counter-Strike."
- **Author:** architect agent, 2026-11-28. No production code was written. Sources: `game/primext` at
  `tf-base-15` and `engine/xash3d-fwgs` at the pinned gitlink, read only.

## 1. Goal

The first-person view model is always drawn mirrored (today's `cl_righthand > 0` path), and `cl_righthand` no
longer exists as a game cvar.

## 2. Findings

### 2.1 Where the hand is used in the game code (fork)

| Site | What it does today |
|---|---|
| `client/render/gl_studio_init.cpp:120` | `m_pCvarHand = CVAR_REGISTER( "cl_righthand", "0", FCVAR_ARCHIVE )`. It is the only registration in the whole tree, engine included. |
| `client/render/gl_studio_init.cpp:152` | `m_pCvarHand = NULL` (shutdown). |
| `client/render/gl_studio.h:550` | `cvar_t *m_pCvarHand;` member. |
| `client/render/gl_studio_draw.cpp:471` | `StudioSetUpTransform`: for `GET_VIEWMODEL()` only, it negates the right vector of `m_protationmatrix`. **This is the mirror.** |
| `client/render/gl_studio_draw.cpp:2658` and `:2693` | `DrawViewModel`: it swaps `GL_FrontFace` before and after drawing, so backface culling stays correct on the mirrored mesh. |
| `client/events/game_event_utils.cpp:121-122` | Tracer eye fallback: `EyeFallbackMuzzle( ..., isLocal && hand && hand->value != 0.0f )`, which puts the point 4 units to the left when the cvar is on. |

### 2.2 The muzzle, muzzle flash and tracer already follow the mirror

The rotation matrix is mirrored before the bones are built, so `StudioCalcAttachments`
(`gl_studio_draw.cpp:1467-1528`) computes attachment 0 from the mirrored bones. The P11e muzzle capture
(`m_vmMuzzleRel`) and the `EF_MUZZLEFLASH` effect (which uses attachment 0) are therefore on the side where the
barrel is drawn, with nothing more to do. Only the **eye fallback** (used when no muzzle was drawn in the last
2 frames) reads the cvar directly. It is the only tracer change.

### 2.3 Shell ejection

`client/events/hkusp_fire_event.cpp:38` uses a fixed origin, `up * -12 + forward * 20 + right * 4`. It does not
use attachment 1 and does not read the hand. The shell already comes out on the right, which matches a
mirrored CS model drawn on the right. Using attachment 1 (the convention from OQ-E4) is a separate improvement
and is **not** in this task (OQ-G3).

### 2.4 Engine behaviour (never edited)

- The engine (`engine/`) and mainui never register `cl_righthand`. The mainui option is commented out:
  `3rdparty/mainui/menus/GameOptions.cpp:117`.
- The FWGS refs (`ref/gl/gl_studio.c:3522`, `ref/soft/r_studio.c:3142`) read the pointer once, in
  `R_StudioFillAPI`. `cl_game.c:3980-3986` calls that **before** the client's `HUD_GetStudioModelInterface`,
  which is where PrimeXT registers the cvar. So the ref pointer is already `NULL` today, and the ref flip
  (`R_AllowFlipViewModel`) never fires.
  - The ref draws only when PrimeXT's `HUD_RenderFrame` returns 0: `gl_renderer 0`, or when
    `GL_BackendStartFrame` fails, for example in a menu preview.
  - Removing the registration therefore changes nothing on the engine path.
  - **Known limit:** with `gl_renderer 0` the view model is not mirrored, as it is not today. It is not
    fixable without an engine edit, and the cvar is not registered when the ref looks it up.
- **Config leftovers.**
  - `Host_WriteConfig` writes only `FCVAR_ARCHIVE` cvars, as `name "value"` (`cvar.c:1036`).
  - An existing `config.cfg` holds `cl_righthand "0"`. On the first start after the change, the
    `exec config.cfg` line is neither a command nor a cvar. `Cvar_CommandWithPrivilegeCheck` returns false for
    an unknown name and does **not** create it, so the engine prints `Unknown command "cl_righthand"` once.
  - The next config write drops the line, so it never appears again. No migration step is needed.
  - Only an explicit `set cl_righthand ...` creates a `FCVAR_USER_CREATED` cvar (`cvar.c:634`). Nothing in the
    game reads it.
- While connected, typing `cl_righthand 0` is forwarded to the server, which answers "unknown command". This
  is harmless.

### 2.5 Multiplayer

The mirror applies only to the entity returned by `GET_VIEWMODEL()`, and only on the local client. `p_` models
on other players (and the local player in third person) go through the normal entity path, which has no hand
check. The server never reads the hand. Nothing is networked. Every client draws its own view model mirrored,
and nothing changes for what other players see.

## 3. Options for forcing the hand

| Option | What it does | Verdict |
|---|---|---|
| **A. Remove the registration and hard-code the mirror** (recommended) | Delete `m_pCvarHand`. The three render sites use a compile-time constant `tf_viewmodel::kMirrored = true`. The tracer fallback no longer reads a cvar. | Matches "remove `cl_righthand`": nothing in `cvarlist`, no archive entry, no menu. There is no runtime cost, and the code stays a one-line switch if the option ever returns. |
| B. Keep it registered as `"1"` with `FCVAR_READ_ONLY` (no `FCVAR_ARCHIVE`) | It locks the value, and `cl_righthand 0` prints "is read-only." | The cvar stays visible, which goes against "remove". It does not help the engine ref either: the ref looked the pointer up earlier (§2.4). The code keeps reading a cvar that cannot change. Rejected. |
| C. Keep the cvar, default `"1"`, and force it back to 1 each frame | | It fights the user, keeps the archive entry and adds work every frame. Rejected. |

**Decision: option A.**

## 4. Design

### 4.1 `client/render/tf_viewmodel_hand.h` (new, header-only)

```cpp
namespace tf_viewmodel
{
// TF: the first-person view model is always mirrored (the former cl_righthand > 0 path). The CS v_ models
// used by the mod are authored for the other hand; the mirror draws them on the right. There is no cvar.
constexpr bool kMirrored = true;
}
```

### 4.2 Renderer (`client/render/`)

- `gl_studio.h`: remove the `cvar_t *m_pCvarHand;` member (`:550`).
- `gl_studio_init.cpp`: remove the `CVAR_REGISTER( "cl_righthand", ... )` line (`:120`) and the
  `m_pCvarHand = NULL;` line (`:152`). Keep the P11e lines next to them.
- `gl_studio_draw.cpp`: include `tf_viewmodel_hand.h` and change three conditions.
  - `:471`: `if( RI->currententity == GET_VIEWMODEL() && tf_viewmodel::kMirrored )`.
  - `:2658` and `:2693`: `if( tf_viewmodel::kMirrored )`. Both `GL_FrontFace` swaps stay paired.
  - Each site gets a `// TF (P11g)` comment.

### 4.3 Tracer fallback (`client/events/game_event_utils.cpp:119-124`)

- Remove the `pfnGetCvarPointer( "cl_righthand" )` lookup.
- The `default:` case becomes `EyeFallbackMuzzle( eye, forward, right, up, false )`, with a comment. After the
  mirror, the CS view model's barrel is on the right, so the fallback point is on the right (+4) for the local
  player, as it is for everyone else.
- **This is a behaviour change from P11e.** P11e assumed the unmirrored model is right-handed (the Half-Life
  convention). With CS models that is reversed. OQ-G1 covers the risk.
- `tracer_math.h` (`EyeFallbackMuzzle( ..., bool leftHanded )`) and its two self-test checks
  (`tf_weapons_selftest.cpp:373-374`) are **unchanged**. The pure function stays general. Only the call site
  changes.

### 4.4 Behaviour by case

| Case | Result |
|---|---|
| SP, first person, HK USP | The view model is mirrored (the barrel is on the right for the CS model), and culling is correct. Muzzle flash, tracer start (attachment 0) and shell (fixed, right side) are all on the same side. |
| Tracer eye fallback (no muzzle drawn within 2 frames) | eye + 4 right, -4 up, +16 forward for every shooter, the local player included. |
| Third person / other players (`p_` models) | Unchanged: no mirror, and the tracer starts from `p_` attachment 0 (P11e). |
| Listen server with a second client | Each client mirrors its own view model. Remote players are unchanged. |
| Old `config.cfg` with `cl_righthand "0"` | One `Unknown command "cl_righthand"` line at the first start; the line is gone after the next config write. The view model is mirrored anyway. |
| The user types `cl_righthand 0` or `set cl_righthand 0` | "Unknown command" (or a user-created cvar that nothing reads). The view model stays mirrored. |
| `gl_renderer 0` (engine ref fallback) | Not mirrored, as today (§2.4, known limit). |

## 5. Database / API / environment changes

- **Database changes:** none.
- **API changes:** none (no HTTP). Network or protocol changes: none.
- **Environment variables:** none.
- **Cvars:** `cl_righthand` is **removed** (client, was `FCVAR_ARCHIVE`, default `0`). No new cvars.

## 6. Files to create / change

Fork `redplane/PrimeXT`, branch `tf/p11g-viewmodel-always-mirrored` from `tf-base-15`:

| File | Change |
|---|---|
| `client/render/tf_viewmodel_hand.h` | **new**, §4.1 |
| `client/render/gl_studio.h` | remove `m_pCvarHand` |
| `client/render/gl_studio_init.cpp` | remove the registration and the reset |
| `client/render/gl_studio_draw.cpp` | 3 conditions use `tf_viewmodel::kMirrored`, plus the include |
| `client/events/game_event_utils.cpp` | fallback without the cvar, `leftHanded = false` |
| `client/tf_weapons_selftest.cpp` | **added** cases only (§7.1) |
| build files | no change: headers are not listed (`tracer_math.h` is not listed in any CMake or project file) |
| `TACTICAL_FORCE.md` | §4.4 wording: a new "View model" item ("always mirrored; `cl_righthand` removed; old config line is harmless; `gl_renderer 0` not mirrored"), and `:152` "it follows `cl_righthand` and `cl_viewmodel_fov`" becomes "it follows the mirrored view model and `cl_viewmodel_fov`". The `:154` fallback sentence becomes "for every shooter, the local player included". |

`hl` repo, branch `features/p11g-viewmodel-always-mirrored`:
- bump `game/primext` to `tf-base-16`;
- add `plans/.../p11g-viewmodel-always-mirrored/implementation-plan.md` and `evidence/` (developer).

The historical P11e files (`p11e-hkusp-tracer/description.txt`, `architecture-design.md`,
`implementation-plan.md`, `evidence/`) and `features.md:550` are **not edited**. They record what was
delivered. The product-owner should add a change-log line to F11.5 / F11.7 in `features.md` ("the
`cl_righthand` 0 and 1 clause of F11.5 criterion 1 is superseded by F11.7: one mirrored case"). The architect
added a P11g row to `architecture.md`.

## 7. Tests to define

**Existing tests that must change: none.**
- `TestEyeFallback` (`tf_weapons_selftest.cpp:367-379`) tests the pure function with both values of the flag.
  It stays valid and unchanged.
- The P11e smoke case E3 (`cl_righthand 1`) is historical evidence and is not re-run. P11g's G-cases below
  replace it for future regressions.

### 7.1 `tf_weapons_selftest` (added cases, `TF_DEV_TESTS`, in a new `TestViewModelHand()` called from the existing runner)

| Check | Expected |
|---|---|
| `static_assert( tf_viewmodel::kMirrored, ... )` | it compiles (it guards against an accidental flip back) |
| `gEngfuncs.pfnGetCvarPointer( "cl_righthand" ) == NULL` | "cl_righthand is not registered by the game". This holds on a clean start or one with an old `config.cfg`. It fails only after a manual `set cl_righthand`, and the failure message says so. |

The selftest cannot assert the GL mirror itself (it is render state). That is covered by the smoke cases.

### 7.2 Smoke evidence (logs and screenshots in `evidence/`; `developer 2`; `tf_tracer_debug 1` for the `TFTRACER` lines)

| # | Setup | Expected |
|---|---|---|
| G0 | Clean x64 build: `scripts\build-game.bat` | no errors; no warnings from the changed files |
| G1 | `scripts\run.bat x64 +map de_crossfire`, `tf_weapons_selftest` | all pass, the 2 new checks included |
| G2 | The same map, USP drawn: screenshot idle and while firing | the USP is drawn on the **right** of the screen; no inside-out or missing faces (culling correct); the muzzle flash is at the barrel |
| G3 | Fire 5 shots at a wall 512 units away | each `TFTRACER viewmodel` line's muzzle is on the drawn barrel's side (a positive right component); the screenshot streak points back to the barrel tip; the shells come out on the right |
| G4 | An existing `config.cfg` containing `cl_righthand "0"` (copy the pre-change one), start, then `quit` | log: one `Unknown command "cl_righthand"`; the view model is mirrored; after quitting, `config.cfg` no longer contains `cl_righthand` |
| G5 | Console: `cl_righthand 0`, then `cvarlist cl_right` | "Unknown command"; `cvarlist` lists no game cvar; the view model is still mirrored |
| G6 | `cl_viewmodel_fov 50`, then `120`; fire | the tracer still points back to the barrel (no regression of P11e criterion 1) |
| G7 | Listen server `+maxplayers 4` plus a second client; each fires at the other | both clients' own view models are mirrored; the remote player's `p_` model and its tracer (`TFTRACER weaponmodel`) are unchanged from P11e; no `Host_Error` |
| G8 | Fallback: `tf_tracer_debug 1`, `r_drawviewmodel 0`, fire | a `TFTRACER eye` line; the muzzle equals eye + 4 right, -4 up, +16 forward |

## 8. Risks

- **R1 (model handedness):** if a future v_ model is authored right-handed (the Half-Life convention), it will
  show on the left. All current TF weapons use CS models, so this is accepted. Every new weapon must use the
  CS handedness; this rule goes into the asset notes in `TACTICAL_FORCE.md` (OQ-G2).
- **R2:** `gl_renderer 0` is not mirrored (§2.4). It is a debug fallback only.

## 9. Extensibility

The hand is one `constexpr` in one header. To bring back a player option later, `kMirrored` is replaced by a
function reading a cvar, and the three render sites and the fallback do not change. No strategy or DI is
justified for one boolean.

## 10. Done when

- The clean x64 build succeeds, and `tf_weapons_selftest` passes the new checks.
- Smoke cases G1-G8 are logged in `evidence/`, with no `Host_Error`.
- `grep -rn cl_righthand game/primext` matches only comments and docs (none in code).
- `TACTICAL_FORCE.md` is updated.
- The fork PR is merged and tagged `tf-base-16`; the `hl` PR bumps the gitlink.

## 11. Open questions for the human (each has a default)

- **OQ-G1 — tracer fallback side.**
  - Default: the right (+4), for everyone.
  - This reverses the P11e choice (left when mirrored), because the mirrored CS model is drawn on the right.
  - If G2 shows the USP on the **left** after the mirror (meaning CS models are not authored left-handed),
    the developer stops and reports. In that case the fallback is `leftHanded = true`, and the human should
    re-check whether "always 1" is still what they want.
- **OQ-G2 — asset rule.** Default: add "v_ models must use Counter-Strike handedness (they are always mirrored)"
  to the weapon-asset notes in `TACTICAL_FORCE.md`. Should it also go into the CLAUDE.md "Weapon assets"
  convention? That change needs the human's approval.
- **OQ-G3 — shell ejection from attachment 1.** Default: out of scope; the fixed right-side origin is kept. It
  can be a later task if the human wants the shell to come from the model's ejection port.

## 12. Proposed `description.txt` (for the product-owner / human to create; the architect does not write it)

> **P11g — View model always mirrored; remove `cl_righthand`.** Depends on: P11e, P11f.
> Requirement (the human): remove `cl_righthand`; the first-person weapon model is always drawn as if
> `cl_righthand` were 1, mirroring the Counter-Strike `v_` models.
> Acceptance criteria:
>   1. In first person, the HK USP view model is always drawn mirrored (on the right of the screen), with
>      correct faces, in single-player and on a listen server.
>   2. `cl_righthand` is no longer a game setting: it is not registered, not saved to `config.cfg`, and not in
>      any menu. Typing it changes nothing.
>   3. An existing `config.cfg` that contains `cl_righthand` causes no error beyond one console warning, and
>      the line is dropped on the next save.
>   4. The muzzle flash, the tracer start and the shell ejection match the mirrored model: the tracer still
>      points back to the barrel tip, at `cl_viewmodel_fov` 50, 90 and 120.
>   5. Other players' weapon models (`p_`) and their tracers are unchanged.
>   6. `TACTICAL_FORCE.md` documents the fixed mirror.
> Out of scope: shell ejection from attachment 1; the `gl_renderer 0` engine fallback; x86.
