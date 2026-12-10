# P15ax.1: the Tactical Force version (semantic version, accepted client range, main-menu corner): architecture design

- **Task:** P15ax.1 (`plans/2026-12-07_2026-12-11/p15ax1-tf-version/`). Feature: F15ax.1. Goal: `../goal.md` (approved 2026-12-10; D7, OQ28, OQ30).
- **Depends on:** none. P15ax.5 (handshake) and P15ax.6 (Join server) build on it; P15ax.2 edits the same mainui file (`menus/Main.cpp`): whichever
  merges second rebases.
- **Status: READY.** No existing test changes.
- **Branches:** mainui fork `redplane/mainui_cpp` `tf/p15ax1-version-corner` from the latest `tf-menu-base-N` (today `tf-menu-base-2`), PR into
  `tf-menu`, tag `tf-menu-base-N+1`; PrimeXT `tf/p15ax1-tf-version` from the latest `tf-base-N` (today `tf-base-189`), bumps `external/mainui_cpp`,
  PR, tag `tf-base-N+1`; hl `features/p15ax1-tf-version` bumps the gitlink and carries the doc changes.
- **Author:** architect agent, 2026-12-10. No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | The single source | One header, `game_shared/tf_version.h`: the build's version and its minimum accepted client version as `constexpr` numbers. It is compiled into the client DLL, the server DLL and the menu DLL (the PrimeXT `menu` target already includes `game_shared`). Nothing else holds a version number; every text is formatted from these numbers. | architect (OQ30: one place) |
| D2 | The accepted range | `[kMinClient, (kVersion.major + 1).0.0)`: the minimum is set by hand, the upper bound is computed and never stored. A `static_assert` refuses a build whose minimum is above its own version. | [human] OQ30 |
| D3 | Malformed versions | `Parse` accepts exactly three non-negative decimal integers separated by dots, each 0..65535, no sign, no spaces, no suffix (`1.0.0-beta`, `1.0`, `v1.0.0`, `01.0.0` is allowed and reads 1.0.0). Anything else is malformed: never accepted, never a crash. | architect (edge case) |
| D4 | Corner text and place | "Tactical Force 1.0.0", small font, bottom-right corner of the main menu, one line **above** the engine's own version line, right-aligned to the same margin; same text outside a game and in the in-game Esc menu; same in the test and the real build. | architect (UI proposal, approved) |
| D5 | How mainui shows a TF text | The mainui fork gets one generic hook, not a TF dependency: `ModHooks::SetMainCornerText( const char * )` / `MainCornerText()` (a fixed `char[64]` buffer in the fork, empty by default = nothing drawn). PrimeXT `menu/tf_menu_hooks.cpp` sets it once at menu init from `tf_version::Label()`. The fork still builds without PrimeXT. | architect |
| D6 | "Asked for its version" | Both DLLs log `TFVERSION <side> <version> accepts <min> to below <upper> kind=<test|game>` when they load (side `client` / `server`); a real-build client console command `tf_version` prints the same line. The menu logs `TFVERSION menu ...` once at init. (The network answer is P15ax.5.) | architect |
| D7 | Test-build override | Test-build only cvar `tf_dev_client_version` (string, default ""; registered by the client DLL under `TF_DEV_TESTS`): when it parses, it replaces the version the **client** claims (userinfo in P15ax.5, the list verdict in P15ax.6). It never changes the corner text or the build's own constants. Used by the evidence of P15ax.5 / P15ax.6. | architect |

## 1. Goal

Every build carries one semantic version (today 1.0.0) and one minimum client version (today 1.0.0), set in one place, with a pure compare rule
(accepted / too old / too new / malformed), and the main menu shows "Tactical Force 1.0.0" in a corner.

## 2. Database, API, environment

- **Database changes:** none. **API changes:** none (the network answer is P15ax.5).
- **Environment variables:** none. Test-build cvar `tf_dev_client_version` (D7).

## 3. Design

### 3.1 Pure module (new): `game_shared/tf_version.{h,cpp}`

```cpp
namespace tf_version
{
struct Version { int major, minor, patch; };
constexpr Version kVersion   = { 1, 0, 0 };	// the build; raised only when the human says so
constexpr Version kMinClient = { 1, 0, 0 };	// the oldest client this build accepts; set by the human when a release breaks older clients
constexpr Version UpperBound( Version v ) { return { v.major + 1, 0, 0 }; }	// exclusive
constexpr int Compare( Version a, Version b );	// <0, 0, >0 (numeric per field: 1.10.0 > 1.9.0)
static_assert( Compare( kMinClient, kVersion ) <= 0, "a build always accepts itself" );

enum class Verdict : unsigned char { Accepted = 0, TooOld, TooNew, Malformed };
struct Range { Version min, below; };			// [min, below)
Range BuildRange();						// { kMinClient, UpperBound( kVersion ) }
bool Parse( const char *text, Version &out );	// D3; false on nullptr / "" / malformed
Verdict Check( const char *clientVersion, const Range &r );	// Malformed when the text does not parse
Verdict Check( Version client, const Range &r );
int Format( Version v, char *out, int size );		// "1.0.0"; returns the length, 0 when it does not fit
const char *Label();					// "Tactical Force 1.0.0" (static buffer, built once)
const char *VerdictName( Verdict v );		// "accepted", "too-old", "too-new", "malformed"
}
```

### 3.2 Where it is compiled

- `server/CMakeLists.txt`, `client/CMakeLists.txt`: add `game_shared/tf_version.cpp` (like `tf_game_mode.cpp`).
- PrimeXT `CMakeLists.txt`, `target_sources( menu ... )`: add `game_shared/tf_version.cpp` and the new `menu/tf_menu_hooks.cpp`.

### 3.3 Log lines and command (both builds)

- Server DLL load (`GameDLLInit`): `TFVERSION server 1.0.0 accepts 1.0.0 to below 2.0.0 kind=test`.
- Client DLL init (`HUD_Init` path, beside `TF_Loadout_Init`): the same with `client`; register the command `tf_version` (real build too).
- Menu init (`menu/tf_menu_hooks.cpp`, a static registration object like `ADD_MENU`): `ModHooks::SetMainCornerText( tf_version::Label() )`, log
  `TFVERSION menu ...`.

### 3.4 mainui fork change (`redplane/mainui_cpp`, `tf-menu`)

- New `menus/ModHooks.h` / `ModHooks.cpp` (generic, no TF names): `namespace ModHooks { void SetMainCornerText( const char *text ); const char
  *MainCornerText(); }` (copies at most 63 bytes into a zero-initialised static buffer, so static-init order does not matter).
- `menus/Main.cpp` `CMenuMain::Draw` (or a `CMenuAction` text item added in `_Init`): when `MainCornerText()[0]`, draw it right-aligned, small font,
  one line above the engine version line, colour of the status text. Nothing else in `Main.cpp` changes in this task.

### 3.5 Docs

- `game/primext/TACTICAL_FORCE.md`: new section "Version (P15ax.1)": the two constants, the range rule, who raises them (the human), the log line.
- Proposed wiring line for CLAUDE.md and the three agent files (applied only after the human approves): "**Tactical Force version (P15ax.1):**
  `game_shared/tf_version.h` holds the build version and the minimum client version; agents never change them unless the human says so."

## 4. Tests to define

New test-build command `tf_version_selftest` in `client/tf_version_selftest.cpp` (`#ifdef TF_DEV_TESTS`, the `Check( ok, name )` / PASS / FAIL / summary
pattern of `tf_mode_selftest.cpp`). Cases:

1. Constants: `kVersion` is 1.0.0, `kMinClient` is 1.0.0, `BuildRange()` is [1.0.0, 2.0.0); `Compare( kMinClient, kVersion ) <= 0` (also enforced by the
   `static_assert`).
2. `Check` with today's range: 1.0.0, 1.0.1, 1.5.0, 1.99.99 Accepted; 0.9.9 TooOld; 2.0.0, 3.1.0 TooNew.
3. Numeric compare: 1.10.0 > 1.9.0; 1.0.10 > 1.0.9; equal versions compare 0.
4. Malformed (Check returns Malformed, Parse false): nullptr, "", "1.0", "1.0.0.0", "1.0.0-beta", "v1.0.0", "a.b.c", "-1.0.0", "1..0", " 1.0.0",
   "1.0.0 ", "70000.0.0" (over 65535), "1.0.x".
5. Parse accepts "01.0.0" as 1.0.0 and "0.0.0".
6. `Format` round trip for 1.0.0 and 12.34.56; a 3-byte buffer returns 0.
7. `UpperBound` of 1.4.2 is 2.0.0; a range built from min 1.5.0 and version 2.1.0 accepts 1.5.0 and 2.9.9, refuses 1.4.9 (TooOld) and 3.0.0 (TooNew).
8. `Label()` is "Tactical Force 1.0.0"; `VerdictName` for every value and an out-of-range value ("").

No existing test changes.

## 5. Evidence (test build, `TF_EXPECT_KIND=test`; a real-build smoke run too; `TF_LOADOUT_DIR` set to a scratch folder)

- `tf_version_selftest`: all PASS.
- Log of a listen-server start: `TFVERSION server ...`, `TFVERSION client ...`, `TFVERSION menu ...`, all "1.0.0 accepts 1.0.0 to below 2.0.0".
- Screenshots (1600x900, `run.bat`): the main menu outside a game and the Esc menu in a game, corner text visible, not covering the engine version
  line or a button; the same screenshot from the real build.

## 6. Files to create / change

| Repo | File | Change |
|---|---|---|
| PrimeXT | `game_shared/tf_version.h`, `game_shared/tf_version.cpp` | new (3.1) |
| PrimeXT | `client/tf_version_selftest.cpp` | new (4) |
| PrimeXT | `menu/tf_menu_hooks.cpp` | new: sets the corner text, logs `TFVERSION menu` |
| PrimeXT | `client/CMakeLists.txt`, `server/CMakeLists.txt`, `CMakeLists.txt` (menu target) | add the sources |
| PrimeXT | `server/game.cpp` (`GameDLLInit`), `client/hud.cpp` (init) | log line, `tf_version` command, `tf_dev_client_version` (test build) |
| PrimeXT | `TACTICAL_FORCE.md` | section "Version (P15ax.1)" |
| mainui fork | `menus/ModHooks.h`, `menus/ModHooks.cpp`, `menus/Main.cpp` | 3.4 |
| hl | gitlink `game/primext`; `plans/.../p15ax1-tf-version/implementation-plan.md`, `evidence/` | |

## 7. Done when

Clean x64 builds (test and real); `tf_version_selftest` all PASS; the three `TFVERSION` lines and the corner screenshots in both builds; the fork PR
merged and tagged, the PrimeXT PR merged and tagged, the hl PR bumps the gitlink.
