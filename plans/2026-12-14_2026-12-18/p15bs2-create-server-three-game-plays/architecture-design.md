# P15bs.2: Create server: only three game plays: architecture design

- **Task:** P15bs.2 (`plans/2026-12-14_2026-12-18/p15bs2-create-server-three-game-plays/`). Feature: F15bs.1 (correction).
- **Depends on:** P15bs.1 (done, fork `tf-base-255`, hl PR #295).
- **Branches:** fork `tf/p15bs2-create-server-three-game-plays` from `tf-base-255` (or the latest `tf-base-N`), PR into `master`, tag `tf-base-N+1`; hl `features/p15bs2-create-server-three-game-plays` (gitlink, plan, evidence, README). No mainui, engine, server or content change. No new cvar (server or menu).
- **Status: READY.** The P15bs.1 self-tests listed in section 5.2 change; the human's correction itself requires it (the coordinator's brief states that editing P15bs.1's own tests is part of this correction), so no extra confirmation is needed.
- **Author:** architect agent, 2026-12-16. No production code.

## 1. Goal

The Game play list becomes Default / Team Deathmatch / Free For All, where Default is today's round play with the mission found from the map prefix, and its map list is every round-supported map.

## 2. Decisions

| # | Point | Decision |
|---|---|---|
| D1 | Enum | `enum class GamePlay : unsigned char { Default = 0, TeamDeathmatch, FreeForAll, Count }`. Labels "Default", "Team Deathmatch", "Free For All". `kDefaultGamePlay = GamePlay::Default`. Bomb Defuse, Team Rounds and VIP Assassination are removed as values. |
| D2 | Default = round play | `IsRoundBased( g )` is `g == Default`; `ModeFor( Default )` = `Mode::Default` (writes `tf_mode ""`, the server detects the mission by prefix, as P15bs.1 already did for its three round plays). `PlanGame`'s round branch (`tf_rounds_target`, `mp_roundtime`) is unchanged, only its condition. |
| D3 | Default map list | `MapFits( Default, map )` = `DefaultPlayFor( map ) != DefaultPlay::Deathmatch` (de_, as_, cs_, fy_, aim_, letter case ignored; the same rule as `RoundsActive( Mode::Default, map )`). TDM / FFA: every non-empty map (unchanged). nullptr / "" fit nothing. A map with no round prefix (crossfire) is not under Default: it would play deathmatch, not a round game. |
| D4 | Migration | `GamePlayFromSaved( saved, out )`: a current label (case-insensitive) -> true; one of the P15bs.1 labels "Bomb Defuse", "Team Rounds", "VIP Assassination" (case-insensitive) -> true and `Default` (so a P15bs.1 host is migrated without a second cvar); anything else -> false and `Default`. `GamePlayFromOld( savedMode )` (the map parameter is dropped: Default no longer depends on the map): "Team Deathmatch" -> TDM, "Free for all" -> FFA, anything else (incl. "Default", "", nullptr) -> Default. The menu's load path stays: `GamePlayFromSaved( ui_tf_cs_play )`, else `GamePlayFromOld( ui_tf_cs_mode )`. OK writes the new label, so a migrated value is rewritten on the first start. |
| D5 | Menu | The drop-down is filled by the existing loop over `GamePlay::Count` (3 items now). Every `cs::GamePlay::TeamDeathmatch` / `FreeForAll` branch stays; `CurrentPlay()` and the row swap work unchanged (round rows = Default). The row label set, layout and draw order of P15bs.1 are unchanged. Header comment (line 4) names the three game plays. `TFCREATESTATE` / `TFCREATE start` print `play="Default"` (format unchanged). |
| D6 | Dev command | `tf_dev_createserver play <label>` accepts the three labels and, through D4, the old P15bs.1 labels (-> Default). `mode <old mode>` alias: `GamePlayFromOld( v )` (one argument). Help comment in `menu/tf_menu_entry.cpp` updated: `play Default|Team Deathmatch|Free For All` (old labels map to Default), `mode` alias (Default -> Default). |

## 3. Contract changes (`game_shared/tf_create_server.h`; everything not listed is unchanged)

```
enum class GamePlay : unsigned char { Default = 0, TeamDeathmatch, FreeForAll, Count };
const char *GamePlayName( GamePlay g );	// "Default", "Team Deathmatch", "Free For All"; "" out of range
bool GamePlayFromSaved( const char *saved, GamePlay &out );	// D4: current label or a P15bs.1 round label (-> Default) true; else false and Default
GamePlay GamePlayFromOld( const char *savedMode );	// D4: the P15ax.4 ui_tf_cs_mode (signature changed: map dropped)
constexpr GamePlay kDefaultGamePlay = GamePlay::Default;
bool IsRoundBased( GamePlay g );	// Default only
Mode ModeFor( GamePlay g );	// Default -> Mode::Default, TDM, FFA
bool MapFits( GamePlay g, const char *map );	// D3
```

`PlanGame`, `GameForm`, `GamePlan`, `StartCheck` (incl. `MapNotForPlay`: now Default on a non-round map), round time, limits and bots: unchanged.

## 4. Files to change

Fork:
- `game_shared/tf_create_server.h`: section 3.
- `game_shared/tf_create_server.cpp`: `GamePlayName`, `GamePlayFromSaved` (old-label migration), `GamePlayFromOld` (one argument), `IsRoundBased`, `ModeFor`, `MapFits`. `PlanGame` body unchanged (it calls `IsRoundBased` / compares TDM).
- `menu/tf_create_server_menu.cpp`: line 4 header comment; the load path call `GamePlayFromOld( ui_tf_cs_mode )` (line ~338, map argument removed); the `mode` alias (line ~612). No layout change.
- `menu/tf_menu_entry.cpp`: the `tf_dev_createserver` help comment (line 96).
- `client/tf_create_server_selftest.cpp`: section 5.
- `TACTICAL_FORCE.md` "Create server" section (line ~1911 rows: Game play = Default / Team Deathmatch / Free For All, default Default; Map under Default = de_ / as_ / cs_ / fy_ / aim_ maps; ~1913 migration text).

hl: gitlink, `README.md` line 243 (game play list, Default meaning), this plan, `implementation-plan.md`, `evidence/`.

## 5. Tests (`client/tf_create_server_selftest.cpp`, test build)

### 5.1 Unchanged
`TestModes`, `TestDefaultPlay`, `TestSaved`, `TestRoomName`, `TestPassword`, `TestPlan`, `TestRoundTime`, `TestLimitsAndBots`.

### 5.2 P15bs.1 tests that change (part of this correction)

| Function | Change |
|---|---|
| `TestGamePlays` | Three labels ("Default", "Team Deathmatch", "Free For All"), "" for `Count` and 9; round trip of each label; "free for all" upper/lower case; old labels "Bomb Defuse", "TEAM ROUNDS", "VIP Assassination" -> true and Default; "", nullptr, "junk" -> false and Default; `IsRoundBased` only Default; `ModeFor` Default/TDM/FFA; `kDefaultGamePlay == Default`. |
| `TestGamePlayFromOld` | One argument: "Team Deathmatch" -> TDM, "Free for all" -> FFA, "Default" / "" / nullptr / "junk" -> Default. |
| `TestMapFits` | Columns Default / TDM / FFA: de_dust2_cz, DE_Nuke, cs_office, fy_dust_c11, AIM_map, as_oilrig -> true/true/true; crossfire, es_x -> false/true/true; "" and nullptr none; `Count` fits nothing. |
| `TestPlanGame` | `GamePlay::BombDefuse` -> `Default` in the first case and the refusal block; the "Bomb Defuse on cs_office is MapNotForPlay" case becomes "Default on crossfire is MapNotForPlay"; the VIP cases become Default on `as_oilrig` (9:01 BadRoundTime, 9:00 Ok, `mp_roundtime 9`); add Default on `cs_office` and `fy_x` Ok with `tf_mode ""` and the round settings. TDM / FFA cases unchanged. |

### 5.3 Evidence (test build, worktree `dist`, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, `TF_EXPECT_KIND=test`, menu driven by `tf_dev_createserver`)
1. `tf_create_server_selftest`: 0 failures.
2. Screenshot with the Game play drop-down open: exactly Default, Team Deathmatch, Free For All. Screenshot of the Default form: de_ / as_ / cs_ / fy_ / aim_ maps together, names only, Round time 2:30 and Rounds shown; `TFCREATESTATE play="Default" rows=round`.
3. Starts from Default: `de_dust2_cz` (log `TFCREATE start ... play="Default" mode=default`, server `TFMODE` bomb defuse) and `as_oilrig` (VIP assassination); one TDM start with bots (unchanged path).
4. Migration: `config.cfg` with `ui_tf_cs_play "VIP Assassination"` opens on Default; with only `ui_tf_cs_mode "Default"` opens on Default.
5. Real-build smoke: the form opens with three game plays, a Default start, no `Host_Error`, `tf_dev_*` absent.

SP / MP: unchanged from P15bs.1 (the form starts multiplayer only; the server rules it sets are the existing shared ones; bots MP only by the human's 2026-12-03 rule).

## 6. Database / API / Environment variables

None.

## 7. Done when

The drop-down holds exactly the three game plays; Default lists every round-prefix map and starts the prefix-detected mission; old saved values open on Default (or their TDM / FFA); `tf_create_server_selftest` passes with the section 5.2 tests; x64 test and real builds succeed; evidence in `evidence/`.
