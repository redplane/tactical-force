# P15cc.6: A player's body looks up and down the right way: architecture design

- **Task:** P15cc.6 (`plans/2026-12-21_2026-12-25/p15cc6-player-model-pitch/`). Feature F15cc.6.
- **Depends on:** none. First in the human's build order (P15cc.6, .2, .3, .5, .4, .1). No file overlap with the kill cam tasks.
- **Branches:** fork `tf/p15cc6-player-model-pitch` from the latest `tf-base-N` (today `tf-base-307`); hl `features/p15cc6-player-model-pitch`.
- **Status: READY.** Q6.1 resolved by the human 2026-12-22 ("Fix it"): the zombie is fixed too.
- **Author:** architect agent, 2026-12-22. Code read at fork `d77b0fa7` (tf-base-307). No production code.

## Goal

The aim-pitch blend of every player body is computed with the convention of the Counter-Strike player models we ship, so looking down is drawn looking down,
in every view, from one shared rule.

## 1. Root cause (verified in the code and in the installed models)

- `server/animating.cpp:168`, `CBaseAnimating::StudioGaitFrameAdvance` (runs for every player, bots included, from `CBasePlayer::PostThink`,
  `server/player.cpp:2664`): `SetBlending( 0, pev->angles[PITCH] * 3.0f )`.
- The engine sets `pev->angles[PITCH] = -v_angle[PITCH] / 3` (`engine/server/sv_pmove.c:663`), so the value is `-v_angle.x`: **positive when looking
  up** (GoldSrc view pitch is positive down).
- `::SetBlending` (`server/animation.cpp:537`) maps that value linearly over the sequence's declared blend range. Every aim / shoot sequence of the
  installed player models (`models/player/terror`, `sas`, `vip`, and `models/npc/zombie`) declares blend axis 0 as `XR -90 .. 90` (read from the files:
  `ref_aim_carbine`, `crouch_aim_onehanded`, ... all `blendtype 8, -90, 90`). So looking up gives a blend above 127, looking down below 127.
- These are Counter-Strike models. Counter-Strike's client does not use the Half-Life mapping: its `StudioPlayerBlend` gives **255 when looking down
  and 0 when looking up** (`blend = 255 * ( 45 - angles.x * 3 ) / 90`, clamped). The models are authored for that: blend 255 is the down pose.
  PrimeXT kept Half-Life's generic mapping (made for `player.mdl`, where 0 is down), so on our models the pose is mirrored: the human's report.
- The value is networked in `pev->blending[0]` and drawn as is by the client (`client/render/gl_studio_draw.cpp:685`, pose parameter 0), so every view
  that draws a player body shows it mirrored: other clients, bots, the spectator view, the kill cam puppets (they replay the recorded `blending[0]`,
  P15ca.18.5) and the player's own body in third person. Server hit boxes and the shield's server pose (`server/tf_shield_server.cpp:215`) read the same
  value, so they are mirrored today too and are corrected by the same change.
- NPCs: `CNpcHuman::UpdateAimPitch` (`server/npc/npc_human.cpp:675`, the Black Ops model) sets its own blend and is correct (human Q6): untouched.
  `CBaseNpcPlayer` (`server/npc/npc_player.cpp:339`, the zombie and the test-only `npc_dev_player`) calls `SetBlending( 0, -pitch )` on a model with the
  same CS rig: it has the same mirror (Q6.1).

## 2. Change

One pure rule in the shared player-animation module, used by the player path:

```cpp
// game_shared/weapons/tf_player_anim.h (namespace tf_player_anim)
constexpr float kAimPitchRangeDeg = 45.0f;		// the CS player models reach their full up / down aim pose at 45 degrees of view pitch (CS client StudioPlayerBlend)
// viewPitch = v_angle.x in degrees, positive = looking DOWN (GoldSrc). Returns pev->blending[0] for the CS player models:
// 0 = full up, 255 = full down, 127/128 level; clamped at +-kAimPitchRangeDeg; NaN -> the level value
unsigned char AimPitchBlend( float viewPitch );
```

- `CBaseAnimating::StudioGaitFrameAdvance`: for a player (`IsPlayer()`), `pev->blending[0] = tf_player_anim::AimPitchBlend( pev->v_angle.x )` replaces
  the `SetBlending( 0, ... )` call (the same place where `blending[1]` is already written for players, P12z). A non-player keeps `SetBlending` (no
  change for anything else that runs this function).
- The early-return branch of the same function (no gait sequence, or `fixangle`) is left as it is: it does not write `blending[0]` today and keeps the
  last value.
- `kAimPitchRangeDeg` 45 is the Counter-Strike value for these models. The developer judges the result on screenshots (memory: visual tuning by
  screenshot): the gun and the head must point where the player's crosshair points at -89, -45, 0, 45 and 89 degrees. If they visibly do not, he
  reports it with the screenshots before changing the constant (no silent tuning).
- Dead bodies, the ladder and crouching use the same value (it is read where the aim sequence is drawn); nothing else changes.
- Single-player and multiplayer run the same `PostThink` path: identical by construction.

## 3. Database, API, environment variables

None. No new cvar, no new message, no wire change (`blending[0]` keeps its meaning "pose parameter 0", only its value changes).

## 4. Tests to define

New (test build, `client/tf_player_anim_selftest.cpp`, command `tf_player_anim_selftest`, a new function `TestAimPitchBlend`):
- `AimPitchBlend( -89 )` and `( -45 )` = 0; `( 89 )` and `( 45 )` = 255; `( 0 )` is 127 or 128; `( 22.5 )` is 191 +- 1; `( -22.5 )` 64 +- 1.
- Monotonic: for every whole degree from -90 to 90 the value never decreases (looking further down never draws further up).
- NaN and +-inf: NaN gives the level value; +inf 255, -inf 0.
- Model guard (reads the installed models, as the other model tests do): blend axis 0 of `ref_aim_carbine` in `terror.mdl`, `sas.mdl` and `vip.mdl`
  is `XR` and spans -90 .. 90. If a future model changes its rig, the test says so instead of the pose silently mirroring again.

Live check (test build, server, `tf_test_pitch <stage>` in a new `server/tf_player_pitch_test.cpp` or inside an existing player test file):
- `tf_test_pitch set <index> <pitch>`: forces a player's (a bot's) `v_angle.x` and `fixangle` for 3 s and logs `TFPITCH idx=<i> view=<pitch>
  blend0=<value>` each 0.5 s, so the screenshots can be taken at a known pitch. The check asserts `blend0 == AimPitchBlend( pitch )`.

Existing tests that must change: **none** (no existing test pins `blending[0]` of a player; the kill cam tests only pass recorded values through).

Evidence (test build, `run.bat`, `TF_LOADOUT_DIR` scratch):
- MP: a listen server with a second client and a bot; the host looks at each from the side while they look fully down, level and fully up
  (`tf_test_pitch`): 3 x 2 screenshots. The same in a kill cam (a puppet looking down) and in the spectator view (first and third person).
- SP: the player's own body in third person (`thirdperson`) at the three pitches; a Black Ops NPC aiming at a target above and below: unchanged
  (before / after screenshots).
- A crouched player and a player on a ladder looking down: drawn looking down.
- Real-build smoke run (quiet `engine.log`, no Host_Error).

## 5. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `game_shared/weapons/tf_player_anim.{h,cpp}` | `kAimPitchRangeDeg`, `AimPitchBlend` |
| `server/animating.cpp` | `StudioGaitFrameAdvance`: a player's `blending[0]` from `AimPitchBlend( v_angle.x )` |
| `client/tf_player_anim_selftest.cpp` | `TestAimPitchBlend` (and the model guard) |
| `server/tf_player_pitch_test.cpp` (new, `#ifdef TF_DEV_TESTS`) + `server/CMakeLists.txt`, `server/game.cpp` (register) | `tf_test_pitch` |
| `server/npc/npc_player.cpp` | Q6.1 (resolved: fix): `pev->blending[0] = AimPitchBlend( pitch )` (pitch is already positive down) |
| `TACTICAL_FORCE.md` | the "CS's 9-way aim/shoot blends" line (today "`blending[0]` is the pitch (`angles.x * 3`)") rewritten: `AimPitchBlend( v_angle.x )`, CS convention, 255 = down |
| hl `plans/.../p15cc6-player-model-pitch/` | this design, `implementation-plan.md`, `evidence/` |

## 6. Contract

`unsigned char tf_player_anim::AimPitchBlend( float viewPitch )` as in section 2. No class or entity signature changes.

## 7. Question (resolved)

- **Q6.1 (the zombie, a player-model NPC).** `npc_zombie` uses the same CS rig and sets its blend with the Half-Life sign, so a zombie looking at a
  player below it is drawn looking up. It is not a "human NPC" (the Black Ops, which the story keeps unchanged), but the criterion "human NPCs:
  unchanged" could be read to cover it. Default proposed: fix it too with the same function (one line), since it is the same model rig.
  - **Answer (human, 2026-12-22): "Fix it".** The zombie's pitch is fixed in this task; its evidence adds a zombie looking at a player below and above it.

## 8. Done when

`tf_player_anim_selftest` and `tf_test_pitch` pass; the screenshots show down as down for a second client, a bot, a kill cam puppet, the spectator
view and the own body in single-player third person; the Black Ops NPC is unchanged; x64 real and test builds are clean; the real-build smoke run is
clean; conventions met (`TACTICAL_FORCE.md` updated).
