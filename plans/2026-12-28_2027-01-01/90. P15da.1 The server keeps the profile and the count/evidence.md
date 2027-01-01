# Evidence - 90. P15da.1 The server keeps the profile and the count

Build: PrimeXT `tf/p15da1-profile-lock` (from `tf-base-494`), x64, worktree `hl-p15da1` with its own dist. Test build for the stages, real build for the smoke.
`TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` = the worktree's `.tools\loadout`, `TF_NO_MOUSE=1`, run.bat 1600x900, map `de_dust2`. Scripted by `exec` configs (one SP run, one MP run, no repeats).

## Client self-test (`tf_loadout_selftest`)
`tf_loadout_selftest: 514 passed, 0 failed` in both runs; 44 new `PASS P15da.1 ...` checks (request parse, decide order incl. Same before Gun game, set compare,
set tag, identity / table / cap, note texts). No existing test changed.

## Multiplayer listen run (`+maxplayers 4`, `tf_mode classic`, 1 bot)
All 18 `profile-*` stages `TFLOADOUTTEST multiplayer <stage>: ok`: register, change, same, limit, invalid, malformed, lock-userinfo, lock-apply, now, next-spawn (dead, far,
weapon used, no spawn point), reconnect, clash, mapchange, gungame, legacy, bot (a real bot present), rounds, notes. Spot run of the older stages `change`, `twice`,
`budget-over-kick`, `packs-apply`: ok. Chat notes seen in the log (`TFCHAT note audience=one`): "You now use Loadout 1: AK-47, HK USP, M61, Knife",
"Profile changed (0 changes left on this map). Its Loadout 1 will be used at your next spawn", "No profile changes left on this map", "Same profile: nothing changed".
No `Host_Error`, no `Sys_Error`, no profile name in any `TFLOADOUT profile` line.

## Single-player run
The same stages in single-player: all ok (`profile-bot`: "bots are multiplayer only", ok); older stages ok. A `changelevel de_inferno` printed `TFLOADOUT profile reset map=de_inferno`
and `profile-register` on the new map was ok (a level transition is a new map load: 2 changes again).

## Real build
`scripts\build-game.bat x64` OK (kind game); `scripts\smoke-map.bat de_dust2 40`: `logcheck: engine log OK (0 warnings)`.

Not covered here (task 92 / 91): a second real game instance on one PC, the client sending the profile, the screen. Teammate notes of an applied change use the unchanged P15co.4 path.
