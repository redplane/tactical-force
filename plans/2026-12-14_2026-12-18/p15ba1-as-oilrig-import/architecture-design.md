# P15ba.1: as_oilrig and VIP assets on a dev install, as_ maps play VIP-mode team rounds: architecture design

- **Task:** `p15ba1-as-oilrig-import/` (task 1 of 6). Feature **F15ba.1**.
- **Depends on:** none (builds on P15az.7 team rounds `CTeamRoundModeBase`, P15c teams, P15ax.3 / P15ax.4 best of N and Create server, P14a de_dust2_cz import pattern, P14b waypoints).
- **Branches:** fork `tf/p15ba1-as-oilrig` from `tf-base-211` (or the latest `tf-base-N`); hl `features/p15ba1-as-oilrig`.
- **Status: READY.** The existing self-test changes of section 8.2 were approved by the human on 2026-12-13; OQ-1.1 resolved the same day (default:
  the six ambient sounds stay out, follow-up task; `orange.mdl` is imported).
- **Author:** architect agent, 2026-12-13. No production code.

## 0. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | A mode of its own | New **`tf_game_mode::Mode::VipAssassination = 5`** (TFMode wire value 5, name `"vip-assassination"`, game description "Tactical Force - VIP Assassination"), class **`CVipMode : CTeamRoundModeBase`** in its own file. In this task it decides rounds like the elimination mode (`DecideElimination`); task 2 adds the VIP. | The VIP rules (pick, escape, ban, no drop) are many hooks; a flag inside `CEliminationMode` would scatter `if( vip )`. One base for rounds (P15az.7 D1) keeps every round rule shared. |
| D2 | Which maps | `FromMapName`: `as_` (any case) -> VipAssassination, `Missing::None`. `es_` keeps Classic + `Missing::Escape`. `Missing::Vip` stays in the enum (unused, `MissingName` keeps its text: no test churn). | Goal: as_ maps play VIP rounds; F15ba.1: "no longer reported as a missing mode". |
| D3 | Setting words | `tf_mode` `vip`, `as`, `assassination` -> VipAssassination (source `setting`), like `de` / `tdm`. | A host can force it; a map without a zone simply never escapes (logged). |
| D4 | Single-player | Downgraded to Classic in SP (`spDowngraded`, requested VipAssassination, the existing `TFMODE singleplayer: ... is multiplayer only` line). | Goal Q11 and the recorded MP-only exception for team rounds. |
| D5 | The zone and start entities | `func_vip_safetyzone` = a trigger brush entity (`SOLID_TRIGGER`, invisible, `MOVETYPE_NONE`); its touch calls `ITfGameMode::OnVipZoneTouch( player )` (a no-op in every mode until task 2). `info_vip_start` = a point entity (`CPointEntity`). Both are kept by the map filter (already the case, `tf_mode_selftest` line 416). | Without a class the engine frees them at load: the zone would not exist for task 2 and the bots. |
| D6 | Assets | One **all-or-nothing** unit "as_oilrig" (9 files: the BSP, `tswad.wad`, the six `gfx\env\blue*.tga`, `models\orange.mdl`) from a new optional `TF_CZ_ROOT` (default `C:\Games\Counter-Strike Condition Zero`); a separate plain row for the VIP model (`models\player\vip\vip.mdl`, CS layout as `terror` / `sas`: the engine draws `models/player/<key>/<key>.mdl`); a separate plain row for the waypoint `maps\as_oilrig.pwf` from `TF_NAV_WAYPOINT_DIR`. `halflife.wad`, `liquids.wad`, `xeno.wad` are read from the HL base (`-rodir`), like de_dust2_cz. Not imported: `as_oilrig.nav` (CZ bot data: SyPB waypoints are used), `as_oilrig.txt` (briefing). | The P14a pattern (a BSP without its WAD is worse than none); a missing VIP model or waypoint must not block the map (F15ba.1 criterion 2). |
| D7 | The six ambient sounds | Not imported (OQ-1.1, default approved by the human 2026-12-13): they are HL sounds quarantined by P11k; the human's rule is "restore, never re-import" and restoring groups `world` / `npcs` would undo the minimal valve folder. The map runs with those `ambient_generic` silent (engine "can't find sound" warnings, no error). The follow-up task decides. | F15ba.1 edge: missing assets become a follow-up, not blocking. `orange.mdl` is a CZ file (not HL) and a precached model, so it is imported (a missing precached model risks a load error). |
| D8 | Create server | `DefaultPlay` gains **`VipRounds = 4`**, label **"VIP assassination"**; `DefaultPlayFor( "as_..." )` -> VipRounds; `RoundsActive( Default, as_ map )` true; `MapEntry( "as_oilrig" )` = "as_oilrig: VIP assassination". | The form tells the truth about what Default plays (P15ax.4). |
| D9 | Bots in this task | `CVipMode::GetMissionFacts` = the elimination facts (`hasMission false`, real phase / round / clock): bots join both teams, hunt and roam on the waypoints. The VIP mission is task 6. | F15ba.1 only needs the map playable; F15ba.6 is the bot objective. |
| D10 | Client HUD for mode 5 | `tf_game_mode::PlaysTeamRounds` / `HasTeams` include it, so the round clock, the scoreboard team rows and the Create server rows follow; `tf_score_panel::PanelFor` gets an explicit `kVipAssassination = 5` case (Teams in Freeze / Live / Ended, like elimination). `KeepsBombSites` stays false (no bomb sites on the minimap). | Same frames as every team-round map. |
| D11 | Next map | Unchanged (P15ax.3): a random map of the same prefix kind; with one as_ map it is as_oilrig again. `MatchKind()` = `"vip-assassination"`. | |

## 1. Goal

`import-dev-assets` installs as_oilrig, the VIP model and the as_oilrig waypoint, and a multiplayer game on an as_ map loads and plays team rounds in
the new VIP-assassination mode (escape zone and VIP start present as entities), no longer reported as a missing mode.

## 2. Database / API / network

Database: none. HTTP API: none. Network: `TFMode` carries value 5 (byte; same-build handshake). No new user message in this task.

## 3. Environment variables

| Name | Purpose | Required | Default | Example | Read by | Binding |
|---|---|---|---|---|---|---|
| `TF_CZ_ROOT` | The Condition Zero install whose `cstrike` folder holds `maps\as_oilrig.bsp`, `tswad.wad`, `gfx\env\blue*.tga`, `models\orange.mdl`, `models\player\vip\vip.mdl` | optional | `C:\Games\Counter-Strike Condition Zero` | `E:\Games\CZ` | `scripts\import-dev-assets.bat` | `if "%TF_CZ_ROOT%"=="" set ...`, documented in the header `rem` list like `CS_ROOT`; existence and SHA-256 of every file checked by `:check` / `:row` |

`TF_NAV_WAYPOINT_DIR` (existing, default `%USERPROFILE%\Downloads`) now also supplies `as_oilrig.pwf`. No secret anywhere.

## 4. Contract

### 4.1 `game_shared/tf_game_mode.{h,cpp}`

```cpp
enum class Mode : unsigned char { Classic = 0, BombDefuse = 1, TeamDeathmatch = 2, FreeForAll = 3, Elimination = 4, VipAssassination = 5 };
// FromMapName: as_ -> VipAssassination (missing None); es_ -> Classic + Escape (unchanged)
// FromSetting: "vip", "as", "assassination" -> VipAssassination (case-insensitive)
// Resolve: VipAssassination -> Classic in single-player (spDowngraded, requested = VipAssassination)
bool HasTeams( Mode m );		// + VipAssassination
bool PlaysTeamRounds( Mode m );		// + VipAssassination
const char *Name( Mode m );		// + "vip-assassination"
```

### 4.2 `game_shared/tf_vip_rules.{h,cpp}` (new, pure; compiled into client, server and menu)

```cpp
namespace tf_vip_rules
{
bool IsVipMapName( const char *map );	// base name (after the last '/' or '\', without ".bsp") starts with "as_" in any case; nullptr / "" -> false
}
```
(Tasks 2 to 4 add to this namespace.)

### 4.3 Server

- `server/gamerules/tf_vip_mode.{h,cpp}` (new): `namespace tf_vip_mode { ITfGameMode *Create( void ); }` and

```cpp
class CVipMode : public CTeamRoundModeBase
{
public:
	tf_game_mode::Mode Kind() const override;		// VipAssassination
	const char *GetGameDescription() const override;	// "Tactical Force - VIP Assassination"
	void OnLevelStart() override;				// tf_map_reset::Seal(); count zones / starts, log TFVIP map
	void GetMissionFacts( tf_bot::MissionFacts &out ) const override;	// D9 (as CEliminationMode)
	void OnVipZoneTouch( CBasePlayer *pl ) override {}	// task 2
protected:
	tf_round_rules::Decision DecideRound( const tf_round_rules::Counts &c, bool clockExpired ) override;	// task 1: DecideElimination( c, clockExpired, true )
	const char *MatchKind( void ) const override;		// "vip-assassination"
};
```

- `server/gamerules/tf_mode.h`: `ITfGameMode` gains `virtual void OnVipZoneTouch( CBasePlayer *pl ) {}`; `tf_mode::Create( VipAssassination )` returns
  `tf_vip_mode::Create()`.
- `server/gamerules/gamerules.cpp` `InstallGameRules`: the `TFMODE prefix=... not implemented` line now only fires for cs_ / es_ (the as_ branch of the
  ternary goes; `Missing::Vip` is never produced).
- `server/entities/tf_vip_zone.cpp` (new): `LINK_ENTITY_TO_CLASS( func_vip_safetyzone, CVipSafetyZone )` (Spawn: `SOLID_TRIGGER`, `MOVETYPE_NONE`,
  `SET_MODEL` of its brush, `EF_NODRAW`; `Touch`: a living player -> `g_pGameRules->Mode()->OnVipZoneTouch( player )`), `LINK_ENTITY_TO_CLASS( info_vip_start, CPointEntity )`.
  `namespace tf_vip_zone { int Count(); bool Bounds( int i, Vector &mins, Vector &maxs ); CBaseEntity *Start(); }` (used by the log, the test and the bots).
- Log (both builds): `TFVIP map zones=<n> starts=<n> map=<name>` at level start; `TFVIP map has no escape zone` when 0.

### 4.4 Client / Create server

- `game_shared/tf_score_panel.cpp`: `case kVipAssassination:` with `kElimination` (Teams in Freeze / Live / Ended).
- `game_shared/tf_create_server.{h,cpp}`: `enum class DefaultPlay : unsigned char { BombDefuse = 0, Deathmatch, MeleeTeamRounds, TeamRounds, VipRounds };`
  `DefaultPlayLabel( VipRounds )` = `"VIP assassination"`; `RoundsActive( Default, as_ map )` true. `menu/tf_create_server_menu.cpp` needs no layout change.

### 4.5 Import script (hl `scripts\import-dev-assets.bat`)

```
rem ---- Test map as_oilrig (P15ba.1): the Condition Zero VIP assassination map. ALL-OR-NOTHING (9 files): the BSP, tswad.wad (27 textures; the other 28 are in the
rem HL base halflife.wad / liquids.wad), the blue sky (6 tga) and the helicopter model orange.mdl. Not imported: as_oilrig.nav (CZ bots; SyPB waypoints are used),
rem as_oilrig.txt (briefing), the six ambient sounds (HL sounds in the P11k quarantine, OQ-1.1).
set Z=%TF_CZ_ROOT%\cstrike
:check rows for: maps\as_oilrig.bsp 132f48a1cac7aba9e48fae2db24e5d810223bf13ae3bacabca76aa8e39d1638f
                 tswad.wad          4cb59442fd0310d4dc601c626a5dfdaf1995a0f89412989819911d7107b70c30
                 gfx\env\bluebk.tga 7010077572958f1dde891e9bc610b871ecaee03a61091efe7f76ea1b96403542
                 gfx\env\bluedn.tga 7ff8e3cefd6533b519f54647109b406cadb39488dfbd2ba0761223cb7eb15014
                 gfx\env\blueft.tga 28dcfda74548cd8483c74f0c1c89ebd0bdff71c90910d92f44a8ef8a80d7107e
                 gfx\env\bluelf.tga bebcbb243a31a4be1165c7279f2de6c0271c20d448a5f8bad8d9178f04ebd20c
                 gfx\env\bluert.tga 65011f382aba0b59a926bae42de4e287b84c7e015033bcd3e06e28a54681861a
                 gfx\env\blueup.tga 7feade919622dca601b48cf9f4ae22f22f17c8cbd5c3ab4784c56c98741a7c58
                 models\orange.mdl  a0d966a613a07719f3c16a16dc56e066e67a37f783004a6b98d0606a7d7b7c2e
then 9 :row lines to the same relative destinations (original names: the map's wad, skyname and entity keys require them); label :asoil_skipped prints
"as_oilrig skipped: a source is missing or differs (TF_CZ_ROOT=...); no as_oilrig map file installed".
rem the VIP player model (CS layout models\player\vip\vip.mdl, a documented exception like terror / sas), plain row:
call :row "%Z%\models\player\vip\vip.mdl" "models\player\vip\vip.mdl" bb32c89556f0dd19a178008d20046b288415a8c680c3b87d7e71ba178b09aff0
rem the SyPB waypoint (Apache-2.0, github.com/CCNHsK-Dev/SyPB_Waypoint, Waypoints/as_oilrig.pwf, 487 nodes), plain row next to its map:
call :row "%TF_NAV_WAYPOINT_DIR%\as_oilrig.pwf" "maps\as_oilrig.pwf" 190e134f2fe187fd7570da33cae2832a616630e1163087c62ea9173627041b17
```

The developer re-verifies every hash against the files on the machine before committing. Header: the `TF_CZ_ROOT` line, the file total (332 + 11 =
**343**: 9 + 1 + 1; the developer recounts), and the sentence listing the all-or-nothing units. When the waypoint row's source is missing, the existing
`:row` message names the file; add one `echo` with the download URL `https://raw.githubusercontent.com/CCNHsK-Dev/SyPB_Waypoint/main/Waypoints/as_oilrig.pwf`.
The bluebk row duplicates the fy_dust_c11 one (same destination, same hash): harmless, kept so the unit stands alone.

## 5. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/tf_game_mode.{h,cpp}` | 4.1 |
| fork | `game_shared/tf_vip_rules.{h,cpp}` (new) | 4.2 |
| fork | `server/gamerules/tf_vip_mode.{h,cpp}` (new), `server/gamerules/tf_mode.{h,cpp}`, `server/gamerules/gamerules.cpp` | 4.3 |
| fork | `server/entities/tf_vip_zone.cpp` (new) | 4.3 |
| fork | `game_shared/tf_score_panel.{h,cpp}`, `game_shared/tf_create_server.{h,cpp}` | 4.4 |
| fork | `server/CMakeLists.txt`, `client/CMakeLists.txt`, root `CMakeLists.txt` (menu target: `tf_vip_rules.cpp`) | new sources |
| fork | `client/tf_vip_selftest.cpp` (new), `client/hud.cpp` (register), `client/tf_mode_selftest.cpp`, `client/tf_create_server_selftest.cpp`, `client/hud_panels_selftest.cpp` | section 8 |
| fork | `server/tf_vip_test.cpp` (new), `server/game.cpp` (register) | `tf_test_vip status|zone|start`, `tf_dev_vip_draw` |
| fork | `TACTICAL_FORCE.md` | "Game modes" table row; new section "VIP assassination on as_ maps (P15ba)" (assets, entities, mode, log lines) |
| hl | `scripts\import-dev-assets.bat` | 4.5 |
| hl | `README.md` (dev assets list, if it lists maps) | one line for as_oilrig and `TF_CZ_ROOT` |

## 6. Edge cases

- CZ install missing or a file differs: the map unit is skipped with one message; the VIP model and the waypoint rows are independent (exit code 7 / 6
  as today); the rest of the import completes.
- Waypoint missing: the map loads; bots log `TFBOT nav=none` (existing) and still join and fight.
- VIP model missing: no effect in this task (task 2 logs it).
- `tf_mode classic` on as_oilrig: classic deathmatch as before (the zone entity exists and does nothing).
- `tf_mode vip` on a map without a zone: VIP rounds with no escape (`TFVIP map has no escape zone`).
- SP as_oilrig: Classic, spawn at an `info_player_start`; zone inert; no NPCs on the map (plays as an empty SP map).

## 7. Logs

`TFGAMERULES ... mode=vip-assassination source=prefix map=as_oilrig`; `TFVIP map zones=1 starts=1 map=as_oilrig`; the `TFROUND` lines of team rounds
(`why=time-up` draw in this task); SP: `TFMODE singleplayer: vip-assassination is multiplayer only, using classic map=as_oilrig source=prefix`.

## 8. Tests

### 8.1 New self-test cases (test build)

`client/tf_vip_selftest.cpp`, command `tf_vip_selftest`:
- `TestVipMapName`: `as_oilrig`, `AS_X`, `maps/as_oilrig.bsp`, `maps\As_y` true; `cs_office`, `das_x`, `as`, `""`, `nullptr` false.
- `TestVipModeResolve`: `FromMapName( "as_oilrig" )` -> VipAssassination / `Missing::None`; `FromSetting` `vip` / `AS` / `assassination` -> it (known);
  `Resolve( "", "as_x", true )` -> VipAssassination / Prefix / not downgraded; `Resolve( "", "as_x", false )` -> Classic, downgraded, requested
  VipAssassination; `Resolve( "vip", "de_x", false )` -> Classic downgraded; `Resolve( "classic", "as_x", true )` -> Classic; `Name( VipAssassination )`
  = "vip-assassination"; `HasTeams`, `PlaysTeamRounds` true, `KeepsBombSites` false.
- `TestVipCreateServer`: `DefaultPlayFor( "as_oilrig" )` / `"AS_x"` -> VipRounds; label; `MapEntry( "as_oilrig" )` = "as_oilrig: VIP assassination";
  `RoundsActive( Default, "as_x" )` true, `RoundsActive( TeamDeathmatch, "as_x" )` false.
- `hud_panels_selftest`: `PanelFor( 5, 1|2|3, true, false )` Teams, `PanelFor( 5, 0, true, false )` None, `PanelFor( 5, 2, false, false )` None.
- `TestVipAssetsInstalled` (skips with a `SKIP` line when the file is absent, like the sas check): `maps/as_oilrig.bsp`, `models/player/vip/vip.mdl`
  (111 sequences incl. `ref_aim_shielded`), `maps/as_oilrig.pwf` (parses with `tf_nav_pwf::Parse`, map name `as_oilrig`, at least one `kNodeGoal` node).

### 8.2 Existing tests that must change (approved by the human 2026-12-13)

| Test | Today | After | Why |
|---|---|---|---|
| `client/tf_mode_selftest.cpp:78` | `Map( "as_oilrig", Mode::Classic, Missing::Vip )` | `Map( "as_oilrig", Mode::VipAssassination, Missing::None )`; message text updated | as_ is now a mode (D2) |
| `client/tf_mode_selftest.cpp:118` | `Res( "", "as_x", false, Mode::Classic, Source::Prefix, Missing::Vip, false )` (SP, not downgraded) | `Res( "", "as_x", false, Mode::Classic, Source::Prefix, Missing::None, true )` (SP downgraded) | D4 |
| `client/tf_create_server_selftest.cpp:50-52` | `as_oilrig` in the deathmatch list | removed from the list (es_, awp_, no prefix, empty stay deathmatch); `as_` is checked by `TestVipCreateServer` | D8 |
| `client/tf_create_server_selftest.cpp:66` | `!RoundsActive( Mode::Default, "as_x" )` | `RoundsActive( Mode::Default, "as_x" )`; message "de_, fy_, aim_, cs_ or as_" | D8 |

The developer runs every self-test before the change and lists any other check that pins as_ = classic in the PR.

### 8.3 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat` 1600x900, no mouse capture)

1. `import-dev-assets.bat x64` into the worktree dist: the as_oilrig unit, the VIP model and the waypoint copied (log); then rename `TF_CZ_ROOT` to a bad
   path once: "as_oilrig skipped" + the VIP model row reported missing, the rest completes; a missing waypoint row prints the URL.
2. Self-tests green (`tf_vip_selftest`, `tf_mode_selftest`, `tf_create_server_selftest`, `hud_panels_selftest`).
3. MP `+maxplayers 6 +map as_oilrig`, `tf_bot_quota 4`: `TFGAMERULES mode=vip-assassination`, `TFVIP map zones=1 starts=1`, no `Can't init func_vip_safetyzone`,
   no `Host_Error`; `TFBOT` nav loaded (487 nodes); round 1 starts, a team wiped ends it; `tf_test_vip zone` prints the zone bounds.
4. Screenshots (judged by eye): a Rebel spawn, a Special Force spawn, the escape zone with `tf_dev_vip_draw 1` (box beams), the helicopter, the sky; list every
   missing texture / model / sound from the console in the PR (missing ones go to the follow-up task, OQ-1.1).
5. SP `+map as_oilrig`: the downgrade line, the player spawns, walks, no error.
6. Real-build smoke: SP and MP as_oilrig load, no `Host_Error`.

## 9. Done when

Section 8.2 confirmed by the human (done 2026-12-13); all self-tests pass; x64 test and real builds succeed; evidence of 8.3 in the plan; fork PR merged, tagged
`tf-base-N+1`; hl PR (import script, gitlink) merged; TACTICAL_FORCE.md updated; nothing third-party committed.
