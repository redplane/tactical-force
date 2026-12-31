# 63. P15cv.5 Rebel bots hunt the hostages - evidence (short, measured, honest; the human said "Go faster")

Test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` a scratch folder, `run.bat` 1600x900, no mouse capture, the worktree's own dist (a copy of the main dist, never `dist\x64` of the main checkout).
The cfgs and extracts are in `evidence/` (`p15cv5_stages.cfg`, `p15cv5_natural.cfg`, `stage_results.txt`, `natural_default_cs_office.txt`, `natural_ghost_cs_office.txt`).

## Self-tests

`tf_bot_selftest`: 2367 passed, 0 failed (2376 at tf-base-471: the removed cases of `TestAmbushIndex`, `HunterRoute`, `HunterPhaseFor`, `HuntersFor`, `HunterPick`, `HostageGuardCount`, `GhostHuntsHostage`, `MayStrikeHostage`
and the changed Rebel hold-fire cases, plus the new `TestRebelHunterGoal`, `TestRebelShootsHostage`, `TestKnownGroups`).

## Stages (`tf_test_bot_hostage`, cs_italy, 4 Rebel bots: 2 holders + 2 hunters)

- `hunt`: ok, every hunter walks to a known group (start place), `wall=0`.
- `hunt-move` + `hunt-check` 5 s later: the 4 hostages of the group are put 118 m away; the hunter keeps going to the last known place, never to the new one: `lastknown=1 wall=0` ok.
- `holdershot`: a hostage Escaping alone put 8 m in front of a holder (frozen, looking at it): the holder shot it, dead in 5 s. ok.
- `huntsf`: the hostages are out of hearing and every known place is marked searched: both hunters' goal becomes `hunt-sf`. ok.
- `holdfire-rebel` (a Rebel holds for no hostage) could not be placed: "no hostage with 200 u of open floor on both sides" on cs_office and cs_italy (even with a 100 u fallback added); the rule is pinned by `TestHostageLineOfFire` instead
  and the natural rounds below show Rebels shooting with hostages near.

## Natural rounds (9 bots + the host as Special Force, god and notarget, `mp_roundtime 1.0`, split 4 Rebels: 2 holders, 2 hunters)

cs_office, Default (4 rounds): R1 Rebels, `hostages-killed` at 31 s (hunter slot 7 killed both led hostages: `TFHOSTAGE killed ... by=7 team=rebel`); R2 Special Force `hostages-rescued` (42 s); R3 Special Force `hostages-rescued` (51 s);
R4 Rebels `hostages-not-rescued` (clock). The split line (`TFBOTH split holders=2 hunters=2 zones=0:1,1:1 groups=0:1,1:1 ghosts=0`), the `hunt-target ... source=start`, the `intel ... source=seen|heard` and
`hunter ... goal=shoot-hostage` lines are in `natural_default_cs_office.txt`. The Special Force bots usually rescue before the hunters walk the 60-90 m (H52 stands: no win-rate target).

cs_office, Ghost (`+tf_mode ghost`, 4 rounds): the ghosts joined the split (`ghosts=1`, 2 holders 2 hunters); R1 Rebels `hostages-not-rescued`, R2 SF `hostages-rescued`, R3 Rebels `hostages-killed` at 17 s
(ghost hunter slot 3 swung its knife at a hostage and killed it, `TFBOT ghost-hostage ... action=swing`, the second hostage killed by a Special Force bot), R4 Rebels `hostages-not-rescued`.

The `hunt-lastknown` line (a hunter heads for a place it saw or heard) appears in the stage run (`hunt-target ... source=seen` then `hunt-lastknown ... age=0.4`).

## Builds

x64 test build clean (`scripts\build-game.bat x64 test`); real build clean (`scripts\build-game.bat x64`) and `scripts\smoke-map.bat cs_office 45`: "logcheck: engine log OK (0 warnings)".
