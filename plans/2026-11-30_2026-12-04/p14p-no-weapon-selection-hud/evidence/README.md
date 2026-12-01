# P14p evidence (test build `TF_EXPECT_KIND=test`, real build smoke, 2026-12-02)

Own worktree and dist (`hl-p14p`), never the user's `dist\x64`. Cfgs in `cfg/` are exec'd with `scripts\run.bat x64 +map fy_dust_c11 +exec <cfg>`
(MP: host `+maxplayers 4 +exec p14p_mpA.cfg`, second client started by hand with `+exec p14p_mpB.cfg`, which connects to 127.0.0.1).
Screenshots are 1600x900 PNGs shrunk to 1000 px JPGs (`shots/`). `TFSLOT` lines are the proof of every slot press (a `Con_DPrintf` in both builds).

| Criterion | Evidence |
| --- | --- |
| 1 no menu ever drawn | `shots/*` (after slot 1, slot 2, slots 3/4/5/6/10, an empty-weapon press): nothing top-left; the bucket menu code is deleted |
| 2 wheel inert, no error | `sp-test-build-log-summary.txt`: `invnext` / `invprev` / `invnext` produce no line and no change; `bind MWHEELUP` shows `invprev` in this profile because the HL install's `default.cfg` binds it (see implementation-plan "Findings") and it does nothing |
| 3 one press, no sound, fire not swallowed | `TFSLOT ... select` then `TFSHOT fire` right after (`P14P_FIRE_AFTER_SWITCH_MP7` block; the USP fired after `slot2`, the MP7 fired after `slot1`) |
| 4 cycling | self-test only (`TestSlotPressDecision`): the loadout allows one weapon per slot, so no two weapons share a slot in game (accepted by the human) |
| 5 nothing happens | `TFSLOT slot=2 action=none reason=already-active`, `slot=3/4/5 reason=empty`, `slot=6/10 reason=bad-slot`; blocked and cannot-holster by `TestSlotPressDecision` / `TestAllowSwitch` |
| 6 empty weapon selectable | `shots/sp_empty_mp7_selected_by_key_0_0.jpg`: MP7 with `0/0` in hand after `slot2`, `slot1` (log: `TFSLOT slot=1 action=select reason=select weapon=weapon_mp7`) |
| 7 text menu keeps number keys | unchanged code path (`SelectSlot` checks `m_fMenuDisplayed` first); not exercised in a run |
| 8 Q | `P14P_CASE_lastinv`: `TFSPREAD ... reset=holster/deploy` swap |
| 9 pick-up history | `shots/sp_ammo_pickup_history_still_draws.jpg` (ammo pick-up history at the right edge: `10` + icon) |
| 10 SP and listen server, cl_lw 1 and 0 | `mp-test-build-host-log-summary.txt`: the second client's switches (`p=2`) in a `cl_lw 1` pass and a `cl_lw 0` pass, `TFANIMSYNC` only after `give`, no `Host_Error`; `shots/mp_client_b_after_pass_no_menu.jpg` |
| 11 cvar gone | `Unknown command: hud_fastswitch` (SP log, test and real builds); `TestRemovedMenuCvar`; a search for the name in `game/primext` and `content` finds nothing |
| 12 Controls menu / default keys | `TestDefaultKeyLayout` (the installed `kb_act.lst` / `kb_def.lst` have no `invprev` / `invnext`, keep `slot1..5` and `lastinv`). No Controls-menu screenshot (the menu is the engine's mainui; not automatable here) |
| 13 builds, tests, real smoke | `selftest-final-p14p.txt` (`tf_weapons_selftest: 821 passed, 0 failed`, `tf_hud_selftest: 147 passed, 0 failed`); SP runs also `tf_accuracy` 312, `tf_crosshair` 202, `tf_scope` 127, `tf_player_anim` 126, all 0 failed; `real-build-sp-log-summary.txt`, `real-build-mp-host-log-summary.txt` (`TFBUILD kind=game`, no `Host_Error`) |
