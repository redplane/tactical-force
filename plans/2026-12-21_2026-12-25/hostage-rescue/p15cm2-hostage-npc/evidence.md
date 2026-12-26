# P15cm.2 evidence (2026-12-26)

Own worktree and `dist\x64` (engine `bc1b451`, fork branch `tf/p15cm2-hostage-npc`), scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, `cs_office`, listen server, 6 bots. Configs, logs and screenshots are in `evidence/`
(`run_evidence.sh <cfg> <log> +maxplayers 8 +map cs_office`).

## Models used

Only the Condition Zero `hostage.mdl` (installed as `models\npc\hostage\hostage.mdl`, 129 sequences, every Seq role present). `hostage01..08.mdl` are **not** loadable models: they are IDSQ
sequence-group files of `hostage.mdl` (9 groups; `wave` is in group 4, `cowering_in_corner` in group 3; the engine loads them from the model's folder as `<name>NN.mdl`). They are installed next to the
model, so every hostage uses `hostage.mdl` (no variety). `TestHostageModelComplete` checks the roles and the group files.

## 1. Self-tests (`evidence/extract-selftests.txt`)

`tf_hostage_selftest` 89 passed, 0 failed, 0 skipped (28 new: traits, sees, aim, voice, sequences, the installed model); `tf_mode_selftest` 270, `tf_npc_selftest` 372, `tf_ghost_selftest` 125,
`tf_zombie_selftest` 263, `tf_bomb_selftest` 339, `tf_create_server_selftest` 135: all 0 failed.

## 2. Live stages on cs_office (`evidence/extract-stages.txt`, `extract-death.txt`)

```
react   ok  sf: state=yielding voice=hostage/hwavect/overhere1.wav; rebel: state=scared voice=hostage/hseenbyt/dontkill.wav
aim     ok  pistol: state=scared; knife: state=yielding          (the knife pointed: no scare)
damage  ok  bullet / explosion / concussion / melee / other, 10 each, Rebel and Special Force attackers (mp_friendlyfire 0): hp 100->50, failures=0
voice   ok  two hits 0.1 s apart: 1 voice line (3 s gap)
frag    ok  a real M61: hp 100->37, alive
flash   ok  a real flashbang: blinded=1 left=4.4 s, hp 100->89, hflash/myeyes.wav; after the effect time not blinded
death-floor air / stairs / ledge: ok, rest-clearance 0.00, body 1.6 to 4.8 u above the floor point (TFNPC corpse settled lines)
```
A hostage placed in the air 60 u up, on a raised step / stair spot and at a ledge edge is killed: the body ends on the floor (`rest-clearance=0.00`).
The crouched case of the design does not exist in this task (a hostage never crouches; the cowering is P15cm.3).

## 3. Screenshots (`evidence/shots/`, JPEG 1280 px, host as an invisible camera: `tf_dev_hostage_camera 1`)

- `reaction-00..05`: a Special Force bot with the knife 5 m away: the hostages turn and wave (arm raised, `reaction-00`, `-03`, `-07`), then a Rebel: scared pose, hands up (`reaction-06`, `-09`).
- `reaction-06..11`: a pistol pointed from 8 m: the scared pose; the knife afterwards: back to the yield / idle.
- `reaction-12..25`: the five damage kinds, 1.5 s apart (`damage-step` lines in `extract-stages.txt`); the concussion gives the eye-rubbing pose (`reaction-18`, `-31`).
- `reaction-26..33`: the flashbang: the host is flashed too (`reaction-26` white), the blinded hostage rubs its eyes (`reaction-31`).
- `death-00, -01`: killed in the air: the body lies flat on the floor, side views. `death-02..04`: the step spot (far, dark). `death-05..07`: the ledge spot. `death-12..16`: the second "stairs" spot of
  another hostage on the lower level, near a railing (body flat on the floor; one view shows it against the rail, rest clearance 0.0).
Not every frame shows the pose the name suggests (the screenshots are taken on a timer, not on a state); the state lines in the logs give the exact states.

## 4. Real-build smoke (`scripts\build-game.bat x64`, kind game)

`scripts\smoke-map.bat cs_office 45` (single-player): `logcheck: engine log OK (0 warnings)` (`smoke-real-sp.txt`); a listen server on `cs_office` with 4 bots and a Special Force host for about 1.5 minutes
(`log-real-mp-engine.txt`): `logcheck --quiet` OK, no `Host_Error` / `Sys_Error`.

## Deviations

1. No `tf_hostage` test map (the human limited the evidence to `cs_office`).
2. No `hostage` row in `tf_npc_types` (P15cm.1's deviation stands).
3. `hostage01..08` are sequence-group files, not variants.
4. The "stairs" case of `death-floor` is a spot search (steps in the floor within 12 m of a hostage); on `cs_office` it finds a raised step and a railing edge, not a long staircase.
