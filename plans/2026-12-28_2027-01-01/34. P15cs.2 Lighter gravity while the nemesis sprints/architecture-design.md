# P15cs.2: Lighter gravity while the nemesis sprints: architecture design

- **Task:** `34. P15cs.2 Lighter gravity while the nemesis sprints`, feature F17 (P15cs.2).
- **Depends on:** 33 (the Nemesis class row with `skillGravity` 0.8, the physics key values `2` / `2s`,
  `tf_zombie_class::GravityFactorFromPhysKey`, `tf_test_nemesis`). Fork branch `tf/p15cs2-nemesis-gravity` from the `tf-base-N` that contains 33;
  hl branch `features/p15cs2-nemesis-gravity`. Own worktree and own dist. Runs in parallel with 35, 36, 37.
- **Status: ready after 33.** Approved under the human's standing authorisation of 2026-12-29 (goal Q11 as changed by the human).
- **Author:** architect agent, 2026-12-29. Code read at fork `tf-base-440` (`9c6a8a25`). No production code.

## Goal

While a nemesis's sprint runs he falls with 0.8 x the server gravity, and only then, computed identically on the server and in his own client's
prediction, with no engine change.

## What exists

- Shared player movement `game_shared/playermove.cpp` (compiled into both DLLs): `PM_AddCorrectGravity` (line 549), `PM_FixupGravityVelocity`
  (571) and `PM_AddGravity` (2058) take `ent_gravity = pmove->gravity ? pmove->gravity : 1` times `pmove->movevars->gravity`. `PM_Jump` gives a
  fixed jump speed (so a lower gravity gives a higher jump: 1 / 0.8 = 1.25). `PM_Ladder` sets `pmove->gravity = 0` (movetype fly, no gravity
  step); water movement has no gravity step; `PM_WaterJump` and `PM_Physics_Toss` keep their own.
- The engine fills `pmove->gravity` from `pev->gravity` on the server and from the local player's entity state on the client: two different
  sources, which is why this design does **not** use them.
- The physics key `tfzm` is in the physics info string the engine gives to both pmoves (server: the player's own; client: the one in the last
  clientdata). It already switches to `1s` / `2s` at the moment the sprint starts and back when it ends (`tf_zombie_server::SyncClassKey`, also
  run by `SyncPhysKey` at `PostThink` and `Killed`), and the client already predicts the 275 u/s with it (`weapon_predicting_context.cpp`,
  `PM_Duck`).
- `tf_zombie_server::Frame` ends the skill at death (`ResetSkill( i, "gone" )`); a disconnect removes the player.

## Decisions

| # | Decision |
|---|---|
| D2.1 | **One factor, one place:** a static `PM_TfGravityScale()` in `playermove.cpp` returns `tf_zombie_class::GravityFactorFromPhysKey( pmove->PM_Info_ValueForKey( pmove->physinfo, tf_speed::kZombiePhysKey ))`, evaluated once at the start of `PM_PlayerMove` into a file-static (so every gravity step of the frame uses the same value). The three gravity steps (`PM_AddCorrectGravity`, `PM_FixupGravityVelocity`, `PM_AddGravity`) multiply `ent_gravity` by it. `PM_WaterJump`, `PM_Physics_Toss`, the ladder and water code are not touched. Every key value other than `2s` gives 1, so every other player and game play is bit-identical. |
| D2.2 | **Same on both sides:** the server's pmove and the client prediction read the same key; no `pev->gravity` and no entity-state field is used (the two would come from different sources and could disagree). The key changes on the server in the same frame the sprint starts or ends; the client gets it with the next clientdata, exactly like the 275 u/s speed today. At a switch the commands still in flight are replayed with the new key; the error is a few units at 200 ms ping (160 u/s^2 for at most 0.2 s), corrected by the engine's prediction smoothing; the evidence measures it with `fakelag`. |
| D2.3 | **Mid-air:** only the acceleration changes; the velocity is never touched at a switch (no hop, no jolt). |
| D2.4 | **End of the sprint:** time (the clock), death (`Frame` resets the skill and `SyncPhysKey` at `Killed` writes `0`), disconnect (the player is gone; the next player in the slot starts at `0`), and **the round end**: `CZombieMode::OnRoundEnded` calls the new `tf_zombie_server::EndNemesisSprints( "round-end" )`, which resets the skill of every living zombie whose class `skillGravity` is not 1 (only the nemesis; Classic and Survivor zombies unchanged) and syncs the key at once. `OnRoundPlayer` / `Humanize` at the next round start write `0` as today. |
| D2.5 | **Body and fall damage:** the body's key is `0` (normal gravity). Fall damage is the existing landing-speed rule (unchanged code; the lower gravity gives a lower landing speed by itself). |
| D2.6 | **Host gravity:** the factor multiplies the current `sv_gravity` (`movevars->gravity`) every frame, so a change during the round applies at once. |
| D2.7 | **Logs:** server `TFZOMBIE gravity player=<n> factor=<0.80\|1.00> why=<sprint\|end\|death\|round-end\|gone>` whenever the key's gravity factor changes (in `SyncClassKey`, next to the existing `speedkey` line); client (test build, `Con_DPrintf`) `TFZOMBIE gravity-pred factor=<f>` when the predicted factor changes. |
| D2.8 | A first-person spectator sees the server's positions (entity interpolation), so the same movement; nothing to do. |

## Database / API / Environment variables

None. No new cvar, no new key (the `tfzm` values come from task 33). `tf_version.h` untouched. **No engine change.**

## Contract

```cpp
// game_shared/tf_zombie_class.h (task 33 provides; used here)
float GravityFactorFromPhysKey( const char *value );	// "2s" -> 0.8; anything else 1

// game_shared/playermove.cpp (file-static)
static float s_tfGravityScale = 1.0f;			// set at the start of PM_PlayerMove
static float PM_TfGravityScale( void );			// reads tfzm through GravityFactorFromPhysKey
// PM_AddCorrectGravity / PM_FixupGravityVelocity / PM_AddGravity: ent_gravity *= s_tfGravityScale

// server/tf_zombie_server.h (addition, "// ---- P15cs.2 ----")
void EndNemesisSprints( const char *why );		// D2.4: resets the skill of every living zombie whose class skillGravity != 1, syncs tfzm, logs
```

## Files to create / change

Fork: `game_shared/playermove.cpp` (include `tf_zombie_class.h`; the helper and the three multiplications), `server/tf_zombie_server.{h,cpp}`
(`SyncClassKey` log, `EndNemesisSprints`), `server/gamerules/tf_zombie_mode.cpp` (one call in `OnRoundEnded`), `server/tf_nemesis_test.cpp`
(stages below), `client/tf_nemesis_selftest.cpp` (test below), `TACTICAL_FORCE.md` ("Nemesis round" gains "Gravity during the sprint
(P15cs.2)"). hl: the gitlink only.

**Shared with 33 (merged before):** the class row and the reader. **With 35-37:** `tf_nemesis_test.cpp` and `tf_nemesis_selftest.cpp` (each
task adds its own stages / tests in its own block), `tf_zombie_server.cpp` (35-37 do not edit it), `TACTICAL_FORCE.md` (own subsection).

## Tests to define

Client `tf_nemesis_selftest` `TestNemesisGravity` (new): `GravityFactorFromPhysKey`: "2s" 0.8; "2", "1", "1s", "0", "", nullptr, "x" 1; the
jump apex ratio computed from the fixed jump speed: `v^2 / ( 2 * 0.8 * g )` over `v^2 / ( 2 * g )` = 1.25 for g 800 and 600.

Server `tf_test_nemesis` (new stages, test build):
- `gravity`: a nemesis bot standing still jumps (scripted `IN_JUMP`) without the sprint and with it; the apex above the take-off is measured from
  `pev->origin` each frame: ratio 1.25 +- 0.04; a human jumps the same height with a nemesis sprinting beside him.
- `gravity-air`: the sprint starts in mid-air: the vertical speed is continuous at the switch (no step larger than one frame of gravity);
  the sprint ends in mid-air (`tf_dev_zombie_skill` timing): the same.
- `gravity-end`: death during the sprint -> key `0` and the log `why=death`; `tf_test_nemesis` forcing the round end -> `why=round-end`; the
  next round starts with `0`.
- `gravity-others`: a Classic zombie sprinting and a Survivor-round zombie keep factor 1 (key `1s`), a ghost (Ghost match) 1.
- `gravity-host`: `sv_gravity 600` during the sprint: the apex ratio stays 1.25 against the new gravity.

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `tf_mode zombie`, `tf_zombie_type nemesis`)

1. Self-tests 0 failed; every new stage ok.
2. The host as the nemesis (`tf_dev_nemesis_pick 1`) on `de_dust2_cz`: standing jumps without and with the sprint, side screenshots at the apex
   against a wall mark; the `TFZOMBIE gravity` lines.
3. Prediction: the host's `cl_showerror 1` (or the engine's prediction error print) during 20 sprint starts and ends, at `fakelag 0` and
   `fakelag 150`: the error stays within a few units at the switch and returns to 0 (log excerpt).
4. A second client spectating the nemesis in first person: a short frame sequence (`scripts\make-clip.py`) showing the same higher jump.
5. A ladder and a water jump during the sprint behave as before.
6. Single-player: no change. Real-build smoke (Zombie, `tf_zombie_type nemesis`).

## Done when

The tests pass; the evidence shows every acceptance item; fork PR merged and tagged; hl PR merged.
