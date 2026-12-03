# P15i — The bomb on the radar, per team: implementation plan

- **Phase:** plan (pre-approved by the main session, the human's approver, because it follows `architecture-design.md`), implemented in the same run. Feature F15.9.
- **Code read at:** fork `tf-base-117` (fork master `e7e4a36c`, P15e merged), hl `main` `6751b4e`. Branches: fork `tf/p15i-bomb-radar-visibility` from `tf-base-117`; hl `features/p15i-bomb-radar-visibility` from `main` (not stacked: P15e is merged).
- **Where I work:** `D:\big-projects\hl\.tools\p15i\` (fork worktree `fork\`, hl worktree `hl\`, run dir `run\`, build dirs `.tools\build\primext-x64-p15i-<kind>`). Never the user's `dist\x64`. MP ports `-port 27715` (server) and `27716` (second client).
- **Parallel work:** P15f (rounds) is developed at the same time from the same base. Whoever merges second merges fork master in, re-runs the tests and takes the next free tag (`git ls-remote --tags` right before tagging).
- **Not touched:** `p14v-ak47/`, `p14w-mac10/`, `p14x-aug-a2-hold-check/`, `goal.md`.

## 1. Changes against the design (found while reading the code; none material)

Sections 3 to 7 of the design are binding. Details forced by the code at `tf-base-117`:

1. **The rule is reused, not copied.** `tf_bomb_vis::AllowsClient( client, kind )` (P15e 3.9: `KnowsBomb( team, SF sees, SF defusing )`) answers dropped and planted for a client; carried uses the radar's own `sideSpotted` list (the carrier is on the Special Force radar exactly when a living Special Force player spots him, the same `SpottedBy` test the vis module uses). `tf_bomb_vis::Current( ent, kind, carrier )` is new: planted (not yet blown) wins over dropped (weaponbox / map C4), dropped over carried; empty outside bomb defuse.
2. **No extra trace set** (design R6 allowed one): the dropped and planted answers come from the 0.1 s cache of `tf_bomb_vis::Update` (origin + 4 u, P15e 3.9), the carried one from the existing per-side spotting. The radar trace budget is unchanged.
3. **Client gate:** the design says the bomb bits are dropped unless the mode is bomb defuse. A fresh `CMinimapMarkers` shows bomb sites (P15b) but, so that the existing "unknown flag bits 0xF8 are ignored" test stays unchanged (0xF8 now contains the bomb bit), it makes **no Bomb markers until `SetBombSiteMode( 1 )`** (`m_showBombRadar`, default off). The HUD already calls `SetBombSiteMode` with the server's `TFMode`.
4. **`RadarBombFlags` returns the team bit too** for the carried cases (`TEAMMATE | BOMB | carried` for a Rebel, `SPOTTED | BOMB | carried` for a spotted carrier), so the caller ORs one value; dropped / planted return `BOMB | kind` only.
5. **Extra logs (both builds):** server `TFRADARBOMB client= team= alive= bomb= entry=sent|none` on every per-client change, client (developer 1) `TFRADARRX bomb= entries=` on every change; they are the "no bomb entry reached the Special Force client" evidence.
6. The test run uses two game processes (host Rebel, second client Special Force; a second run swaps the carrier to the client) instead of the three clients of the design table; every code path is exercised (Rebel and Special Force, carried by the local player, carried by a teammate, dropped, planted, with `tf_anti_wallhack` on and off).

## 2. Changes (fork `game/primext`)

New files
- `game_shared/tf_radar_order.h/.cpp`: pure `Order( items, maxEntries )` (bomb entries first, then nearest first, stable, cut at the limit). Server and client source lists.

Changed files
- `game_shared/tf_bomb_rules.h/.cpp`: `BombKind`, `kRadarFlag*`, `kRadarBombKindShift`, `RadarBombFlags`, `RadarBombKindOf`.
- `server/tf_bomb_vis.h/.cpp`: `Current()`, helper `CarriesBomb`.
- `server/tf_radar.h/.cpp`: `TFRADAR_FLAG_BOMB`, `TFRADAR_BOMB_KIND_SHIFT`, `BombNow`, `SendTo` builds the entry list through `tf_radar_order`, carrier marking, the carrier's own entry, the dropped / planted entry, `TFRADARBOMB` log, test command cases `bomb_carried`, `bomb_carried_enemy`, `bomb_dropped`, `bomb_planted`.
- `client/minimap_markers.h/.cpp`: `MinimapMarkerType::Bomb`, fields `bombKind`, `onEnemy`, `isLocal`; `Collect` makes the Bomb markers (local carrier included), `LogBombEntries`, the `m_showBombRadar` gate.
- `client/hud_minimap.cpp`: `Tri_BombSquare`, drawing and pinning of the Bomb marker.
- `client/tf_bomb_selftest.cpp`, `client/minimap_selftest.cpp`: tests; `client/CMakeLists.txt`, `server/CMakeLists.txt`: the new source.
- `TACTICAL_FORCE.md`: "The bomb on the radar (P15i)" in the bomb defuse section.

hl repo: this plan, `evidence/` (logs and small images), the `game/primext` gitlink bump. **FGD: no change** (no weapon added). **Back-weapon / ground JSON: no change.** No import row, no environment variable. Database: none.

## 3. Test cases

- `tf_bomb_selftest` (client): `TestRadarBombFlagsRebel` (carried, dropped, planted for every `knowsBomb` / `carrierSpotted` / self-carrier combination, dead client, no bomb), `TestRadarBombFlagsSpecialForce` (carried unspotted / spotted / self, dropped and planted with and without `knowsBomb`, dead, Unassigned and unknown teams, kind None, `RadarBombKindOf` incl. unknown high bits), `TestRadarOrder` (64 + 1 keeps the bomb, ties, empty, more bomb entries than the limit, negative limit).
- `tf_minimap_selftest`: `TestParseRadarBomb` (before bomb defuse and in classic no Bomb marker, teammate + carried, spotted carrier, planted, dropped, kind 0, unknown high bits, kind bits without the bomb bit, no linger, 64 + 1 from the server keeps the bomb, back to classic).
- Logged runs (test build, `de_dust2_cz`, listen server + second client): planted, dropped and carried states with the Special Force player hidden, seeing, hidden again, then `tf_anti_wallhack 0` hidden and seeing; a Rebel watching a carrier client; classic mode (`+tf_mode classic`) with a dropped C4; single-player; real-build smoke. Radar crops side by side per state; server `TFRADARBOMB` and client `TFRADARRX` lines.

## 4. Existing tests touched
None changed or deleted.

## 5. Other
SP/MP parity: bomb defuse is multiplayer only (approved exception, P15f Q-F1); single-player and classic send no bomb entries (logged runs). Build: `scripts\build-game.bat x64` and `x64 test`; no lint step. PRs: fork PR `tf/p15i-bomb-radar-visibility` -> `master` (merged by me after the tests pass), next free `tf-base-N` tag, then the hl PR with the gitlink bump.

## 6. Results (test build `TF_EXPECT_KIND=test`, own run dir, ports 27715 / 27716, `de_dust2_cz`; logs and small images in `evidence/`)

Builds: `build-game.bat x64 test` and `x64` (real game) clean. No lint step.

Self-tests (`evidence/logs/selftests.txt`): `tf_bomb_selftest` **102 / 0** (was 77: +25 radar flag / kind / order cases), `tf_minimap_selftest` **122 / 0** (was 110: +12 `TestParseRadarBomb`), `tf_mode_selftest` 75 / 0, `tf_weapons_selftest` 904 / 0, `tf_trigger_selftest` 505 / 0, `tf_accuracy_selftest` 336 / 0, `tf_player_anim_selftest` 177 / 0, `tf_occlusion_selftest` 54 / 0, `tf_npc_selftest` 372 / 0, `tf_nav_selftest` 145 / 0, `tf_crosshair_selftest` 211 / 0, `tf_hud_selftest` 163 / 0, `tf_scope_selftest` 127 / 0, `tf_studio_blend_selftest` 19 / 0, server `tf_test_bomb` 11 / 0. No existing test changed.

Logged runs (host = Rebel, second client = Special Force, five states each: SF without sight, SF sees it, sight lost, `tf_anti_wallhack 0` without sight, `tf_anti_wallhack 0` with sight):

| Run | Result |
|---|---|
| P planted | server `TFRADARBOMB client=2 ... bomb=planted entry=none` until the SF player sees it, then `entry=sent`, `none` again when sight is lost; the SF client log `TFRADARRX bomb=none` / `planted` / `none` / `planted` follows exactly (never a bomb entry while hidden). The Rebel radar shows the planted bomb (blinking) at all times, also beyond the radar range (pinned to the rim). Image `10_...` |
| D dropped | the same for the dropped C4 (`bomb=carried entry=sent/none` before the drop, `dropped` after). Image `11_...` |
| C carried (host carries) | Rebel radar: own mark at the disc centre in every state; SF radar: no carrier entry while hidden, the spotted carrier with the bomb mark while seen. Image `12_...` |
| R carried by another Rebel | a Rebel watching a Rebel carrier: dot with the bomb mark, in range and pinned to the rim; the carrier's own centre mark. Image `13_...` |
| K classic (`+tf_mode classic`, C4 given and dropped) | `TFRADARBOMB ... bomb=none` for both clients, client `TFRADARRX bomb=none`, no bomb markers |
| Real build (`TFBUILD kind=game`) | listen server + second client, no `Host_Error`; the carried bomb is sent to the Rebel always and to the SF client only while spotted (`RR2b_*.txt`). The scripted noclip flight did not reach the plant in two tries (the flight timing is fragile, as in P15e), so the planted and dropped states are covered by the test-build runs; the code is not under `TF_DEV_TESTS`. |

Screenshots were checked by eye: the Rebel and SF radar crops side by side per state (the SF radar has no bomb mark in states 1, 3 and 4, a mark in states 2 and 5; the Rebel radar always has it; the planted mark alternates bright and dim at 2 Hz, so a single frame may show the dim phase). The marker sits on the bomb-site badge when the bomb lies in the site (the letter stays readable). Not done: three simultaneous clients and SF defusing on the radar (the defuse path is `KnowsBomb( ..., defusing )`, tested in `TestKnowsBomb` of P15e and used unchanged).
