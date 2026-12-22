# P15ce.3: The final kill cam shows the victim the spectator was watching: architecture design

- **Task:** P15ce.3 (`plans/2026-12-21_2026-12-25/p15ce3-final-killcam-spectated-victim/`). No `description.txt`; the requirement is the human's words.
- **Depends on:** none. Touches `client/entity.cpp` and the kill cam / spectate client code; no overlap with the other P15ce tasks.
- **Branches:** fork `tf/p15ce3-final-killcam-spectated-victim` from the latest `tf-base-N`; hl `features/p15ce3-final-killcam-spectated-victim`.
- **Status: APPROVED** by the human 2026-12-22. No existing test changes. Build order: 2nd.
- **Author:** architect agent, 2026-12-22. Code read at fork `e7d6e1b6` (tf-base-318).

## Requirement (the human's words)

> When I spectate a bot fights a bot, and the final bot was killed, for now, at the end of round, the kill cam will be played, I don't see the killed
> bot in the kill cam, seems that we miss it.

## Goal

In the final kill cam the victim's body is always drawn, whoever the watcher was spectating when the round ended.

## Findings (code)

- The server does put the victim in every replay: `Advance` adds the killer's and the victim's tracks first, unconditionally
  (`server/tf_killcam_server.cpp:690-701`); the anti-wallhack selection only applies to the other slots (`:705-760`). So the data reaches the client.
- The client poses every recorded slot except the killer (the camera) as a puppet and hands it to the engine with
  `gEngfuncs.CL_CreateVisibleEntity( ET_PLAYER, e )` (`client/tf_killcam_client.cpp:664-731`), with `g_puppetAdd = true` so that the kill cam's own
  filter lets it through (`SuppressEntity`, `:740-742`).
- `CL_CreateVisibleEntity` runs the entity through `HUD_AddEntity` (`client/entity.cpp:53`). Its second filter, added by P15ca.15, drops **any**
  `ET_PLAYER` whose index is the player the local client watches in first person: `if( type == ET_PLAYER && tf_spectate_client::WatchesInEye(
  ent->index )) return 0;` (`client/entity.cpp:58-59`, rule in `client/tf_spectate_client.cpp:39-43`). It does not know about the kill cam.
- A dead human watches the last bot of his team in first person (the default view). When that bot is killed, the spectator view stays on him for
  `tf_spectate_rules::kDeadTargetHold` 2 s (`game_shared/tf_spectate_rules.h:28`), while the round-winning kill starts the final kill cam at once
  (`CTeamRoundModeBase::EndRound` -> `tf_killcam_server::OnRoundEnd`, `server/gamerules/tf_team_round_mode.cpp:219`). During the whole replay the
  watched slot is the victim's, so the victim's puppet is filtered out by line 58: **the reported bug**. (Watching the killer instead does no harm:
  the killer is the camera, never a puppet.)
- Secondary risk, not the reported case: a puppet is also skipped when the live `cl_entity_t` has no model (`tf_killcam_client.cpp:677`), which can
  happen only for a slot this client was never sent (anti-wallhack) since he connected. The victim of the reported case is always known to the
  spectator (he was watching him), so this design only adds a test-build log line for it (D3.3).

## Decisions

| # | Decision |
|---|---|
| D3.1 | New pure rule `tf_spectate_rules::HideWatchedBody( bool watchesInEye, bool killcamActive )` = `watchesInEye && !killcamActive`: the first-person spectator hides the body he looks through only in the live game; while any kill cam (personal or final) plays, the replay owns the picture and the watched slot is just another puppet. |
| D3.2 | `client/entity.cpp:58` uses it: `if( type == ET_PLAYER && tf_spectate_rules::HideWatchedBody( tf_spectate_client::WatchesInEye( ent->index ), tf_killcam_client::Active()))`. The other `WatchesInEye` readers (first-person shot events `client/events/base_game_event.cpp:33`, name tags `client/tf_name_tags_client.cpp:138`) are unchanged: live events are muted and the HUD is hidden during a replay (`HidesHud`). |
| D3.3 | Test build only: `TFKILLCAM client puppet-skip slot=<n> why=no-model` once per replay and slot when line 677 skips a recorded slot (it is today silent). |
| D3.4 | SP: no kill cam in single-player (P15ca.14 K10); nothing to mirror. Bots: unaffected (they have no client). |

## Contract

```cpp
// game_shared/tf_spectate_rules.h (P15ce.3)
bool HideWatchedBody( bool watchesInEye, bool killcamActive );	// watchesInEye && !killcamActive
```

## Tests to define

- `client/tf_spectate_selftest.cpp` new `TestHideWatchedBody()`: (true, false) -> true; (true, true) -> false; (false, false) and (false, true) -> false.
- `server/tf_killcam_server.cpp` (test build) new stage `finalspec`: needs one human (dead or made dead), two bots of opposite teams alive and nobody
  else alive; puts the human in first-person spectate on bot V of his own team (`tf_spectate` server API), then bot K kills V (the round-winning kill
  of a Default round). `checkfinal` as today plus a new client counter: the client logs `TFKILLCAM client puppet slot=<V> drawn=<frames>` at the end
  of the replay (test build), and the stage expects drawn > 0. Run on `de_dust2` with `tf_bot_quota` 2 and on a `cs_` map.
- Evidence (test build, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900): the staged run above, plus a natural one (die early, spectate the last bot
  of the team in first person until the round ends): screenshots of the final kill cam with the victim drawn and the victim marker on him. Also a
  personal kill cam screenshot (unchanged). Real-build smoke run.

## Existing tests that must change

None.

## Files to create / change (fork)

`game_shared/tf_spectate_rules.h`, `.cpp`; `client/entity.cpp`; `client/tf_killcam_client.cpp` (D3.3 log, drawn counter); `client/tf_spectate_selftest.cpp`;
`server/tf_killcam_server.cpp` (`finalspec` stage); `TACTICAL_FORCE.md` (kill cam section: the watched body is drawn in a replay).

## Open questions

None.

## Done when

Self-test and the `finalspec` stage pass; the screenshots show the victim in the final kill cam while spectating him; clean builds.
