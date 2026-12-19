# P15ca.20 implementation plan: teammate names above their heads, bars, no crosshair readout

Status: **APPROVED by the human 2026-12-20** (relayed by the coordinator: plan approved as written; pure Spectator = test-build switch only inside `tf_test_nametags spectator`, a real "join as Spectator" choice is a later task; nocrosshair check = a test-build-only hook counting StatusText / StatusValue, to be said in the PR). IMPLEMENTED, see "Outcome" at the end. Design: `architecture-design.md` (READY, D1-D15, section 5 contract).

## Branches and PRs
- Fork `redplane/PrimeXT`: `tf/p15ca20-overhead-player-names` from tag `tf-base-294`; PR into `master`; merge; tag `tf-base-295`.
- `hl`: `features/p15ca20-overhead-player-names` from `main`, worktree under `.claude/worktrees/`, own dist (never the user's `dist\x64`). After the fork merge: gitlink bump to `tf-base-295`, this folder (`implementation-plan.md` outcome, `evidence/`), PR into `main`.
- Commits end with the Co-Authored-By line; PR bodies with the generated-with line.

## Changes (fork, `game/primext`)
Create:
- `game_shared/tf_name_tags.h/.cpp`: pure rules of the contract (`ViewerOf`, `SubjectOf`, `HealthPercent`, `ArmourPercent`, `Compare`, `SendDue`, `Encode`, `Decode`, `Skip`/`Classify`/`SkipName`, `HudAllows`, `AnchorHeight`/`HeadHeight`, `Place`, `FilledPx`, `CleanName`). Added to `client/CMakeLists.txt` and `server/CMakeLists.txt` next to `tf_tdm_rules.cpp`.
- `server/tf_name_tags_server.h/.cpp`: `Reset`, `OnPutInServer`, `OnDisconnect`, `Frame` (per-receiver subject list from `SubjectOf`, set change sent at once, value change at most every 0.1 s, `TFTAGS send ...` log line, bots receive nothing); test build: `RegisterDevCommands` (`tf_test_nametags`).
- `client/tf_name_tags_client.h/.cpp`: `MsgTFTags`, `Reset`, `Draw` (D5 checks, one head-point trace per candidate as in `hud_meter.cpp`, layout D8, two bars, name drawn twice, farthest first, `TFTAGS client n=` log via `Con_DPrintf`), `HasSubject`.
- `client/tf_name_tags_selftest.cpp` (test build; command `tf_nametags_selftest`), registered in `client/hud_spread_debug.cpp` like `TF_KillMark_RegisterSelfTest`.
Change:
- `server/user_messages.h/.cpp`: `gmsgTFTags` (`REG_USER_MSG( "TFTags", -1 )`).
- `server/client.cpp`: `Reset` in `ServerActivate`, `OnPutInServer` in `ClientPutInServer`, `OnDisconnect` in `ClientDisconnect`, `Frame` in `StartFrame`. `server/game.cpp`: `RegisterDevCommands` (test build).
- `server/player.h/.cpp`: delete `UpdateStatusBar`, its call in `UpdateClientData`, `MAX_ID_RANGE`, `sbar_data`; `InitStatusBar` only if nothing else calls it (grep first). Client `CHudStatusBar` left as is.
- `client/hud_msg.cpp` (hook `TFTags`, `Reset` in InitHUD/ResetHUD), `client/hud.cpp` (`Reset` in VidInit), `client/hud_redraw.cpp` (`Draw` after the killcam return, before `m_SniperScope.DrawOverlay`, inside the `hud_draw` check), `client/hud_sniper_scope.cpp` + `client/hud.h` (`HUD_SniperScopeActive`).
- `TACTICAL_FORCE.md`: new section "Overhead teammate names (P15ca.20)"; drop "and the status bar name" from the P15ca.4 paragraph.
No FGD, loadout, weapon, back-weapon or ground files (no weapon is added). No version change. No delta.lst change (D3).

## Test cases
`tf_nametags_selftest` (client, test build), exactly the cases of design 8.1:
- `ViewerOf` (SP all modes, MP classic/FFA -> None; team modes team 1/2 -> Teammates, team 0 -> Everyone); `SubjectOf` (None, self, dead, observer, team 0, same/other team, Everyone).
- `HealthPercent` / `ArmourPercent` (ceil/round, clamps, NaN, VIP cap 200, cap 0).
- `Compare` / `SendDue` (same, reordered, value change at 0.1 s boundary, added/removed/replaced index, empty).
- `Encode`/`Decode` round trip 0, 1, 31 entries; every reject case (size 0, short, n > 32, index 0/33, health 0/101, armour 101).
- `Classify`: one case per `Skip` in D5 order; boundary 2048.0 shows, 2048.01 TooFar.
- `HudAllows`: each D10 condition alone; flash white 0 vs 0.01.
- `Place`, `FilledPx`, `CleanName` (ASCII, `^1` codes, control bytes, 200 px cut with `...`, 2- and 3-byte UTF-8 never split, null/empty).
- Client store via `MsgTFTags`: two entries, n = 0, `Reset`, malformed buffer.
Server `tf_test_nametags <case>` (test build, prints `TFTAGSTEST <case> PASS|FAIL`): `list` (teammates only, kill drops one with a Set send), `spectator` (test-only switch makes the receiver team-less; every living player of both teams), `modes` (classic and FFA: empty list, n = 0 sent once), `nocrosshair` (SP and MP; I will use the cheaper check: a test counter on `MESSAGE_BEGIN` of StatusText/StatusValue, stated in the PR).
Branch coverage: every `if`/`switch` of the pure functions is hit by the above; the client trace and drawing code are covered by evidence screenshots (cannot be unit tested).

## Existing tests touched
None.

## Evidence (test build, `run.bat` 1600x900, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_EXPECT_KIND=test`, `tf_mode` set per run, `tf_dev_melee_only 0` where weapons are needed)
Design section 9 items 1-11 into `evidence/`: both team colours with bars and no enemy tag; wall (`tf_anti_wallhack 0`), closed door, glass; just inside/beyond 52 m; 0 armour bar empty but drawn; scope, killcam, flashbang, `hud_draw 0`; dead player watching (eye and chase); pure Spectator via the test switch; MP FFA and classic; SP and MP crosshair on NPC/player shows no text; long and non-ASCII name; self-test and server cases PASS, no `Host_Error`; real-build smoke run (`scripts\smoke-map.bat`, quiet log) on a team map with bots. Bar sizes and the 200 px cut are tuned on screenshots and shown to the human (design N2). SP and MP both covered per the parity rule (SP: no tags, no readout; MP: tags).

## Database / environment variables
No database. No new environment variables, no new cvars.

## Order of work
1. Worktree + both branches. 2. Pure module + self-test (red then green). 3. Server module + message + hooks + status-bar removal. 4. Client module + hooks. 5. Test build, tests, screenshots, tune. 6. Real build + smoke. 7. Docs. 8. Fork PR, merge, tag `tf-base-295`; hl PR with gitlink bump and evidence.

## Outcome (2026-12-20)

**Fork:** `tf/p15ca20-overhead-player-names` from `tf-base-294`, one commit (24 files), PR #296 merged, tag **`tf-base-296`** (tf-base-295 was taken by P15ca.18.5 meanwhile: rebased on it, rebuilt, self-test and smoke rerun). **hl:** `features/p15ca20-overhead-player-names`.

### What was built (as planned, with these differences)
- **D13 change:** the client list is cleared on `VidInit` (a new map) and replaced by every `TFTags`; it is **not** cleared on `ResetHUD` / `InitHUD`: the server only resends on a change, so a client clear at a respawn would lose the tags for good (and `InitHUD` can arrive after the first `TFTags`). Stale tags are still impossible: a death, leave, team change or mode change is a set change sent at once, and the client re-checks packet, team colour and visibility every frame.
- **Look (starting values tuned on screenshots, for the human to judge):** bars 64 px wide (health 5 px, armour 3 px), gaps 4 / 2 / 3 px, 1 px dark outline round each bar, empty part dark grey. The bars are drawn with `pfnFillRGBABlend` (alpha blended): the plain `FillRGBA` adds, so the dark empty part vanished and the team colour washed out on a bright wall. Two bars (health on top) as designed.
- Extra log lines (both builds, `Con_DPrintf`): `TFTAGS draw drawn=<n> <skip reason>=<count>...` and `TFTAGS hud <reason|on>` (why nothing is drawn: hud_draw, hide-all, intermission, scope, flash, single-player, no-teams).
- Test-build helpers added to `tf_test_nametags`: `place` (a subject in front of a viewer on free floor), `view` (the viewer goes to a spot at a given eye-to-head distance with a clear or blocked line), `aim`, `set` (exact health / armour), besides the planned `list`, `spectator`, `modes`, `nocrosshair`. `nocrosshair` counts `StatusText` / `StatusValue` sends through a test-build-only hook inside `MESSAGE_BEGIN` (`server/enginecallback.h`, `server/util.h`) and prints which player or NPC is under the crosshair.
- Removed (D14): `CBasePlayer::UpdateStatusBar`, `InitStatusBar`, their members, `MAX_ID_RANGE`, `sbar_data`. The `StatusText` / `StatusValue` messages stay registered (the client status bar is left as is) but nothing sends them.
- Files: as listed under Changes, plus `client/tf_name_tags_selftest.cpp` (79 cases) and the `TACTICAL_FORCE.md` section. No FGD, loadout, weapon, back-weapon or ground files; no version change; no new cvar or environment variable; no database.

### Tests
- `tf_nametags_selftest`: **79 passed, 0 failed** (`evidence/01-selftest.log`); `tf_mode_selftest` 246 and `tf_killmark_selftest` 79 still pass (regression sample).
- Server `tf_test_nametags`: `list` PASS (7 times), `modes` PASS (classic, FFA), `spectator` PASS, `nocrosshair` PASS (4 runs, 0 status messages, a player 291 to 311 u straight ahead) , no FAIL anywhere in the logs.
- `scriptsuild-game.bat x64 test` and `scriptsuild-game.bat x64`: clean builds, no warning check beyond the compiler's errors (none).
- Real-build smoke: `scripts\smoke-map.bat de_dust2_cz 45` (SP) and a listen server `+maxplayers 8` with 4 bots (`TF_EXPECT_KIND=game`): `logcheck --quiet` "engine log OK (0 warnings)", no `Host_Error`.

### Evidence (`evidence/`, test build, own dist, `TF_LOADOUT_DIR` scratch, 1600x900; logs `NN-*.log`, screenshots `NN-*-k.jpg`)
| Folder item | Shows |
|---|---|
| `02-tdm-teams-and-distance-1..4` | host Rebel: red names + bars on teammates (enemies none); host Special Force: blue names; a teammate 2040 u away shows, the same teammate at 2060 u does not (log `too-far`) |
| `03-bars-and-wall-1..2` | health 35 / armour 0: health bar part filled, armour bar empty but drawn; a teammate behind a wall (`tf_anti_wallhack 0`, entity received) has no tag (log `blocked=1`) |
| `04-scope-and-flash` | scoped AWP: no tags with teammates in the scope; flash: log `TFFLASH` white above 0 (hidden by rule, checked by the self-test) |
| `05-killcam` | killcam: no tags |
| `06-pure-spectator-1..2` | a team-less viewer (test switch): Rebel red and Special Force blue tags with bars |
| `07-dead-watching` | a dead Rebel after his killcam watches a Rebel teammate: the other Rebel teammate has a tag, an enemy none, the watched one none |
| `08-classic`, `09-ffa` | no tags, `viewer=none n=0` |
| `10-tdm-crosshair`, `08-classic`, `11-sp-crosshair` | crosshair on a bot (MP) and on an NPC (SP): no text; 0 status messages |
| `12-long-names-kill` | a 40-letter name cut with `...` (colour code removed, team colour holds); a non-ASCII name; killing a teammate sends the Set change at once (`n=3 -> 2`) |
| `13-hud-draw` | `hud_draw 0`: tags and HUD gone; back on: tags return |

### Not shown / limits (honest)
- A teammate behind a **closed door** and behind **glass** were not staged (no map spot found quickly); both are decided by the same one trace (`PM_STUDIO_IGNORE | PM_GLASS_IGNORE`, brush entities block, glass does not) and the wall case proves the trace.
- The flash case is shown by the log and the `HudAllows` self-test (the dev flash puts white 0.14 on screen but the teammates were off screen when it was captured).
- A teammate **disconnect** was tried with `tf_bot_kick`; the bot quota refilled the slot at once, so the log shows no change; the code path (`OnDisconnect`, `g_gone`) is reasoned, not shown. A **team change** of a teammate was not staged (the host's own team change was).
- The non-ASCII bot name reached the game as `?` (the cfg / console path), so the evidence shows the `?` drawing; the UTF-8 cut is covered by the self-test.
- Bots were frozen (`tf_dev_bot_pause 1`) and placed by the test commands; the host was noclip / god.
