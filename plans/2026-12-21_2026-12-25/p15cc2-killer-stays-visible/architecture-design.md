# P15cc.2: The killer stays visible during the death hold: architecture design

- **Task:** P15cc.2 (`plans/2026-12-21_2026-12-25/p15cc2-killer-stays-visible/`). Feature F15cc.2. Multiplayer only (human 2026-12-22).
- **Depends on:** none. Second in the build order. Touches the kill cam server module, so it merges before P15cc.5 / .4 / .1 (they rebase on it).
- **Branches:** fork `tf/p15cc2-killer-stays-visible` from the latest `tf-base-N`; hl `features/p15cc2-killer-stays-visible`.
- **Status: READY.** No open question.
- **Author:** architect agent, 2026-12-22. Code read at fork `d77b0fa7` (tf-base-307). No production code.

## Goal

A dead player keeps receiving the live players (and the live entities) he can see until his replay really starts playing; the "nothing of the live
game" filter starts with the replay, not with the death.

## 1. Root cause (verified in the code)

- `tf_killcam_server::OnKilled` (`server/tf_killcam_server.cpp:707`) calls `StartViewer( vi, vi )` at the moment of the kill, so `g_view[vi].build` is
  set during the whole 1.5 s death hold (and the stream).
- `tf_killcam_server::InKillcam` (`server/tf_killcam_server.cpp:765-770`) returns true as soon as `g_view[i].build >= 0`: it does not look at
  `playing`.
- `AddToFullPack` (`server/client.cpp:1450`) returns 0 for every cull-class entity (players, items, bomb) while `InKillcam( host )`, and
  `tf_killcam_gate::DropsEntity` (`server/tf_killcam_gate.cpp:355`, P15ca.18.3) drops every live NPC, grenade and effect entity on the same test.
- So at the kill, the killer (and everybody else) stops being sent to the victim, while the client still shows the live view (the client's own replay
  switch `tf_killcam_client::Active()` waits for `Play`). That is the human's report: the killer vanishes, then the replay starts.
- The rest of the "only the past" gate already waits for playback: `Watching()` / `GateOnFor()` use `tf_killcam::GateOn( playing, skipped, grace )`
  (sounds, temp entities, user messages, voice). Only the entity culling uses the wider `InKillcam`. The PVS move (`CameraOrigin`) also waits for
  `playing`.
- A death with no kill cam (tf_killcam 0, suicide, fall, world, NPC, bomb) never sets a viewer, so it never hides anybody today; P13q decides what a
  dead player sees from his own (corpse) eye. Nothing to change there; the evidence shows it.

## 2. Change

The entity filter follows the playback, with one pure rule:

```cpp
// game_shared/tf_killcam.h (namespace tf_killcam)
// P15cc.2: does the server hold the live entities back from this client now? A personal killcam: only while it plays (not skipped), then in the
// grace after it (P15ca.18.4). A final killcam viewer: from his play start to his stop, a skip included (F7: after a skip he still gets no live entity
// until the common end). Never during the death hold or the final killcam's pre-roll (kFinalDelay).
bool HidesLiveEntities( bool hasView, bool final, bool playing, bool skipped, bool graceOn, float graceUntil, float now );
```

- `tf_killcam_server::InKillcam( host )` returns `HidesLiveEntities( v.build >= 0 && g_build[v.build].used, v.build == 0, v.playing, v.skipped,
  g_grace[i].on, g_grace[i].until, gpGlobals->time )`. Its two callers (`AddToFullPack`, `DropsEntity`) are unchanged.
- `Holds`, `PlayerDeathThink`, the stream, `CameraOrigin`, `Watching`, the grace and the client are unchanged. The client hides live players itself
  only while `tf_killcam_client::Active()` (it already does), so the switch is clean: the server stops sending live players in the frame it switches
  to `Playing` and sends `Play`; the client's puppets take over on `Play`.
- Final kill cam: today every viewer stopped receiving live entities as soon as the final build started (1 s before playback). With this rule a viewer
  keeps the live view through the 1 s pre-roll (the players are frozen then, `FreezesPlayers`) and loses it at his play start; after a skip he still
  gets none until his stop (F7 unchanged). This is the same "a death never hides a visible player" rule applied to the final kill cam's victim; the
  F rules ("while it plays, no live entity is sent") are kept as written.
- Anti-wallhack: during the hold the normal P13q filter applies as for any live client (`TF_Occlusion_Decide` runs right after); nobody unseen is sent.
- Edge: the killer dies or disconnects during the hold: he is sent (or not) as the live game does for any player; no kill cam state reads him then.

## 3. Database, API, environment variables

None. Log lines: `TFKILLCAM hold-live victim=<i> sent=<list of player indices sent this frame> culled=<list>` once per 0.25 s while a viewer is in the
hold (both builds, `at_console`, only with `tf_killcam` on), so the evidence shows the killer sent until the `play` line and no unseen player sent.

## 4. Tests to define

New:
- `client/tf_killcam_selftest.cpp`, `TestHidesLive`: every branch of `HidesLiveEntities`: no view -> false; personal, not playing (the hold and the
  stream) -> false; personal playing -> true; personal playing and skipped -> false unless the grace is on and `now < graceUntil`; personal in grace
  after the stop (no view) -> true until `graceUntil`, false at and after it; final not playing (pre-roll) -> false; final playing -> true; final
  playing and skipped -> true (F7); final with no view in grace -> true until it runs out.
- `tf_test_killcam hold` (server, test build, `server/tf_killcam_server.cpp` `Cmd_Test_f`): with the staged scene (`scene` stage: the bot facing the
  host), kills the host and, every server frame until `play`, records whether the bot's edict was in the host's last packet (a flag set in
  `AddToFullPack` by the test build only) and whether `InKillcam( host )` was true; `check` prints `TFKILLCAMTEST hold: ok` when the bot was sent in
  every frame of the hold, `InKillcam` was false until play and true from play, else `FAIL <what>`. A second stage `hold hidden` puts a second bot behind
  a wall (the existing scene positions) and asserts it was never sent during the hold.

Existing tests that must change: **none** (no test pins the old hold behaviour; `GateOn` and its tests are unchanged).

Evidence (test build, `run.bat`, `TF_LOADOUT_DIR` scratch, `+maxplayers 4`):
- The human's repro: Team Deathmatch (`tf_mode tdm` or the Create Server TDM play), a bot killer the host is looking at: a frame series (one screenshot
  each 0.25 s) from the kill to the replay start, the killer visible in each; the `hold-live` and `TFKILLCAM play` lines.
- A human killer (second client) the same way.
- FFA and a round mode (one each, the log lines are enough) and `tf_killcam 0` (the killer stays visible, no `TFKILLCAM start`).
- A bot behind a wall during the hold: absent from `sent`.
- Real-build smoke run.

## 5. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `game_shared/tf_killcam.{h,cpp}` | `HidesLiveEntities` |
| `server/tf_killcam_server.cpp` | `InKillcam` uses it; the `hold-live` log; the `hold` test stage |
| `server/client.cpp` | test build only: the "sent this frame" flag for the `hold` stage (inside `#ifdef TF_DEV_TESTS`) |
| `client/tf_killcam_selftest.cpp` | `TestHidesLive` |
| `TACTICAL_FORCE.md` | the kill cam section: live entities are held back from the play start (P15cc.2), not from the death |
| hl `plans/.../p15cc2-killer-stays-visible/` | this design, `implementation-plan.md`, `evidence/` |

## 6. Contract

`bool tf_killcam::HidesLiveEntities( bool hasView, bool final, bool playing, bool skipped, bool graceOn, float graceUntil, float now )` (section 2);
`tf_killcam_server::InKillcam` keeps its signature.

## 7. Done when

`tf_killcam_selftest` and `tf_test_killcam hold` pass; the frame series shows the killer through the hold in TDM with a bot and with a human killer;
no unseen player is sent; the existing `tf_test_killcam` stages (`check`, `checkfinal`, `skip`, `live`, `voice`) still pass; x64 real and test
builds clean; real-build smoke run clean.
