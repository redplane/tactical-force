# P15ca.6: kill mark effect: implementation plan

Developer: 2026-12-17. The human pre-approved the batch and the design's defaults for O1-O4 (hands-off: implemented straight away, no approval stop).
Design: `architecture-design.md` (read, followed). The `.sma` and the image folder were read as data only; nothing in them was run.

## Branches / PRs

- Fork `redplane/PrimeXT`: `tf/p15ca6-kill-mark-effect` from `tf-base-270`, rebased on the latest `tf-base-N` before the PR, merged (merge commit), tagged `tf-base-<latest+1>`.
- hl: `features/p15ca6-kill-mark-effect`, gitlink bump to that tag, stacked on the previous open hl PR's branch (or `main`).

## Changes

Fork (`game/primext`):
- new `game_shared/tf_kill_mark.{h,cpp}`: pure rules (mark enum / wire value, streak state and update, precedence, names and paths, `Alpha`, `Place`); compiled into server and client (CMake in both).
- new `server/tf_kill_mark_server.{h,cpp}`: per-kill glue, `Send` (human only, `TFKILLMARK` log), first-kill flag by the mode's round number, the test build's `tf_test_killmark` stages and sent-mark counters.
- new `client/hud_kill_mark.cpp` (`CHudKillMark`, `TFKillMark` handler, draw, `tf_dev_killmark`, `tf_dev_killmark_shot`), `client/tf_kill_mark_selftest.cpp` (`tf_killmark_selftest`).
- changed: `client/hud.h`, `client/hud.cpp`, `client/hud_spread_debug.cpp` (self-test registration), `client/CMakeLists.txt`, `server/CMakeLists.txt`, `server/user_messages.{h,cpp}` (`TFKillMark`, 1 byte), `server/player.h` (`m_tfKillMark`), `server/player.cpp` (spawn hook), `server/combat.cpp` (`CBaseMonster::Killed` hook, uses `g_pevLastInflictor`: no new member needed), `server/gamerules/multiplay_gamerules.cpp` (end of `PlayerKilled`), `server/gamerules/tf_mode.h` (`KillMarkEpoch`, `IsMatchWinningKill`), `tf_match_mode.h` (epoch = round), `tf_tdm_mode.cpp`, `tf_ffa_mode.cpp` (`IsMatchWinningKill`), `server/entities/tf_planted_c4.cpp` (plant / defuse), `server/client.cpp` (`OnLevelStart`), `server/game.cpp` (command registration), `TACTICAL_FORCE.md` (section "Kill marks (P15ca.6)").
- Deviation from the design (recorded): the inflictor of an NPC's fatal damage comes from the existing global `g_pevLastInflictor` (set around `Killed` in `CBaseMonster::TakeDamage`), so `CBaseMonster` gets no `m_hTfLastInflictor`; `OnNpcKilled` takes the inflictor as a third argument. The first-kill flag is a static epoch in `tf_kill_mark_server.cpp` (reset at level start) instead of a per-mode flag; the per-mode part is `ITfGameMode::KillMarkEpoch()`.

hl:
- `scripts/import-dev-assets.bat`: all-or-nothing block of 16 `:check` / `:row` from `%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\` to `gfx\icons\killmarks\<name>.tga`, skip line, header total 359 -> 375 (recounted after the rebase on P15ca.1).
- `README.md`: the kill mark images in the dev-asset list.
- gitlink `game/primext`; this folder (`description.txt`, `architecture-design.md`, this plan, `evidence/`).

No FGD change (no weapon), no loadout / ballistics / back-weapon row (no weapon). No database, no new environment variable (`TF_TFM_TGA_DIR` reused).

## Test cases

Client `tf_killmark_selftest` (`client/tf_kill_mark_selftest.cpp`): streak 1..8, 9th is kill_1 and level 0, 7.99 s continues, 8.0 s restarts, long gap, clock jump back, first kill at time 0; spawn / own death / suicide reset, spawn keeps `lastKilledBy`, team kill returns none and leaves level and clock; precedence chain first > last > revenge > headshot > knife > grenade; knife / grenade only as the first of a streak; headshot keeps the streak; ninth kill knife; revenge once, NPC victim never revenge, first-kill-plus-revenge uses the revenge up; names, paths (< 64 chars), `FromName` inverse and case, out of range; `Alpha` at -1, 0, 2.49, 2.5, 3.75, 3, 4.5, 5, 6, NaN; `Place` at 1920x1080 exact and six sizes (inside, 2:1, lower half), zero screen; installed images (SKIP when not imported).

Server `tf_test_killmark <client#> <stage> [victim#]` (SP and MP): streak (9 kills), headshot, knife (level 0, then kill_2), grenade, revenge (incl. a bot kill sends the human nothing), teamkill-none, bot-killer-none, npc-kill (SP and MP), bomb (plant, defuse, owner-less), spawn-reset, suicide-reset. Each prints `TFKILLMARKTEST <single-player|multiplayer> <stage>: ok|FAIL <why>`.

## Existing tests touched

None.

## Evidence (test build, own dist, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, `TF_EXPECT_KIND=test`)

Import of the 16 TGAs; placement screenshots (1600x900, 1280x1024, mid-fade); SP NPC kills; MP bomb / team rounds with bots, TDM and FFA low limits (last kill), host + second client; real-build smoke run (SP + MP). Listed in the PR.
