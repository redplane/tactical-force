# Evidence - 92. P15da.3 Acceptance and documents

Final source: PrimeXT `tf-base-498` (= task 91's `tf-base-497` + PR #499: HUD hidden behind the loadout screen, documents). Test build (`TF_EXPECT_KIND=test`), run.bat 1600x900, `TF_NO_MOUSE=1`,
a scratch `TF_LOADOUT_DIR` per instance (`.tools\loadout-host`, `.tools\loadout-b`) with 5 profiles of unusual names (Zorbax, Quillon, Snarfle, Wimbold = Loadout 2 over budget, Quillon twin),
worktree dist only. Screenshots: `.tools\p15da3-shots\` (git-ignored, never committed); raw logs and all shots `.tools\evidence92\run*`. Scripts `dist\x64\tactical-force\p15da3_*.cfg`.

## A. Two instances on one LAN listen server (`run4`: host + instance `b`, port 27017, de_dust2, team rounds, 2 bots, `+maxplayers 6`)
- Both register separately: host `id=ID_LOOPB entry=0 left=2`, instance B `id=ID_b237c entry=1 left=2` (two entries, two counts).
- Counts independent: host change 1 `left=1 applied=now`; B change `left=1`; host second change (far from the spawn) `left=0 applied=next-spawn verdict=too-far`, his note only
  ("Profile changed (0 changes left on this map). Its Loadout 1 will be used at your next spawn"); B second change `left=0` (`B2b`).
- Teammate note of an applied-now change (both on the Rebels): host change -> `TFCHAT note audience=team subject=1 to=1 slots=4 text="... changed loadout: Galil"` (B gets it, the host gets
  "You now use Loadout 2: Galil, Knife" `audience=one`); B change -> `audience=team ... slots=1` to the host. An earlier run with the players on opposite teams gave `audience=team to=0 slots=`
  (the enemy got nothing; `run2`). Never a name in a note (the speaker's own in-game name only).
- Console lock: instance B `tf_dev_loadout_wire 3.m4a1.glock18.knife.....` -> `TFLOADOUT profile lock player=4 src=userinfo why=not-in-profile`; `cmd tf_loadout_apply "3,m4a1,glock18,knife,,,,," 1` -> `src=apply
  why=not-in-profile`, status re-sent, loadout unchanged, no `TFLOADOUT kick`.
- Reconnect keeps the count: B with 0 left selects another profile in its file (`tf_dev_loadout_profile Zorbax`), `disconnect`, `connect`: server `attach player=4 id=ID_b237c entry=1 restored=1`,
  client `send why=map sel=1 tag=15171` -> `refuse reason=no-changes-left left=0` (`TFLOADOUT profile refuse player=4 left=0 why=no-changes-left`), status `left=0`, the registered profile (Snarfle)
  still equipped and shown ("Profile: Snarfle", "Change (0 left)" greyed, hint "No profile changes left on this map": `mp-B-far-0-left-instance-b.png`).
  An earlier run (`run3`, B with 1 change left, another profile selected) showed the other branch of L5: the different profile counts as a change (`left=0 applied=now`).
- Edited profile: Snarfle's loadout 1 edited in B's file after the registration -> "Previous profile (locked on this map)" with the registered P90 / Five Seven loadouts on the tabs, "Change (0 left)" greyed
  (`mp-previous-profile-locked.png`, re-shot on the final build: the label is complete).
- Map change: host `changelevel de_inferno` -> `TFLOADOUT profile reset map=de_inferno entries=2`, host `register left=2`, B `register left=2 tag=28` (the edited profile sent free).
- Top bar at 2, 1 and 0 left (host, at the spawn, `run6`): `mp-topbar-2-left.png`, `mp-topbar-1-left.png` (profile Quillon, Loadout 2 in use), `mp-topbar-0-left-hint.png` ("Profile: Snarfle", Change greyed, hint).
  The third request is refused at the client (greyed, `change-open refused`); the server side refusal is `refuse why=no-changes-left` above and the stage `profile-limit`.
- Confirm box with the 3-loadout preview: `mp-confirm-preview.png` and, for a dead player, `mp-dead-confirm-preview-no-scoreboard.png` ("Change to Quillon? 2 changes left on this map", three loadouts x two lines, the
  selected one amber, Yes / No). No then Cancel: no `client profile send` and no server `TFLOADOUT profile` line (`tf_dev_loadout_profile_state` unchanged before / after).
- B opens the screen anywhere: `TFLOADOUT client B decision=open verdict=too-far` (B instance, away from the spawn) and `verdict=not-playing` (dead): the screen shows "Locked: ..." and Use now greyed; Use now
  while dead keeps "The chosen loadout will be used at your next spawn".

## Coordinator's two visual issues (task 91 screenshots) - both real, fixed
1. The HUD scoreboard (Player / frags / deaths / ping) of a dead player was drawn over the top bar, on top of the profile name. Fixed: while the screen is open the scoreboard is not drawn
   (`mp-dead-confirm-preview-no-scoreboard.png`, dead, clean top bar). The round clock / score strip (SF 1 | 9 | REB 0) also lay behind the profile label in the next screenshots; hidden too.
2. The chat / notify lines at the bottom left lay over the Use now button area. Fixed: the floating chat lines are not drawn while the screen is open (a join note that was visible 3 s later in the
   same run is absent in the screenshot taken with the screen open). Mechanism: cvar `tf_loadout_screen_open`. Checked by eye on `run7`, `run8-dead` and the final-build shots.

## Single-player (`run9-sp`, `+map de_dust2`)
register `left=2`; change 1 `left=1 applied=now`; change 2 `left=0`; third greyed ("No profile changes left on this map", `sp-0-left.png`); `changelevel de_inferno` -> `profile reset map=de_inferno`,
`register left=2 tag=46004` (the accepted profile, `sp-newmap-2-left.png`). Centre prints only, no chat.

## Gun game (`run10-gg`, `tf_mode tdm`, `tf_deathmatch_type gungame`)
`TFGUNGAME type=gungame ... match=on`; `register left=2 flags=3` (Gun game bit, nothing counted); the button greyed with "Loadouts are not used in Gun game" (`mp-gungame-greyed.png`),
`change-open refused`; a typed `tf_loadout_profile_change 1 64467` -> `client profile change-ignored why=gungame`, count unchanged (server `why=mode` is the stage `profile-gungame`).

## Old client and bots, self-tests (`run11-stages`, MP classic + 1 bot, final source)
`tf_loadout_selftest: 549 passed, 0 failed`. Stages `TFLOADOUTTEST multiplayer ...: ok`: profile-register, -change, -same, -limit, -invalid, -malformed, -lock-userinfo, -lock-apply, -now, -next-spawn,
-reconnect, -clash, -mapchange, -gungame, -legacy (today's behaviour, the one `legacy` line), -bot (a real bot present, equip lines unchanged), -rounds, -notes; spot run of `change`, `twice`,
`budget-over-kick`, `packs-apply`: ok. **Existing self-tests changed in tasks 90 + 91: one, `TestLoadoutBKey` -> `TestBOpensScreen`** (confirmed by the human in task 91); none in this task.

## Logs
Every engine log of the runs scanned: no `Host_Error` / `Sys_Error`; no profile name in any `TFLOADOUT` or `TFCHAT` line. The test-build developer dumps `TFMENUSTATE` (the screen's own state,
`tf_dev_loadoutmenu`) and `tf_dev_loadout_show` print the local profile name / file contents by design (client only, test build, never sent or logged by the server).

## Real build
`scripts\build-game.bat x64` (kind game) on `tf-base-498`, `scripts\smoke-map.bat de_dust2 40`: `logcheck: engine log OK (0 warnings)`.

## Notes
- A run where B could not reconnect (first run: `+maxplayers 4` with 2 bots, the freed slot was taken by a bot) was my script's fault; repeated once with `+maxplayers 6`.
- A command queued by a DLL (`tf_loadout_menu` -> `menu_tfloadout_ingame`) runs only after the whole `+exec` script, so the scripts open the screen with `tf_dev_loadoutmenu open` (the B decision is still
  logged by `tf_loadout_menu`).
