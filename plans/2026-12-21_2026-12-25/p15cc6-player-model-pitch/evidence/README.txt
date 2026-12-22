P15cc.6 evidence (test build, de_dust2_cz, TF_LOADOUT_DIR scratch)
mp-*.png: host looking at a second client (left, blue) and a bot (right, AK-47 in hand), both seen from the side, forced view pitch 89 / 0 / -89 / 45 / -45 (tf_test_pitch demo).
          engine log mp-engine.log: every TFPITCH line blend0 == want (the first samples after a change are logged 0.3 s late).
sp-zombie-*.png: single-player zombie NPC (tf_npc_force_pitch 70 / 0 / -70), the far zombie; dark map and awkward framing (tf_npc_camside).
real-mp-host-engine.log: real-build listen server + client smoke run (no Host_Error / Sys_Error). SP smoke: scripts\smoke-map.bat de_dust2_cz 60 -> logcheck OK.
Not captured: kill cam puppet, spectator view, SP own-body third person, crouch / ladder (see PR text).
Screenshots (1 MB each, not committed): D:\big-projects\hl-p15cc6\.tools\evidence-p15cc6\*.png

Follow-up evidence (human request, test build, r_fullbright 1 for light): followup-*.png in .tools\evidence-p15cc6\ (not committed): kill cam puppet down/up, spectator first person / chase / free camera, SP own body third person, crouched, on a ladder (as_oilrig), zombie, Black Ops (unchanged pose code).
Log lines: TFPITCH ... ok for the player, bot and zombie at 89 / 0 / -89 / 60 / -60 / 70 / -70 / 40 / -40; the Black Ops lines are 'info' only (its own aim blend, code untouched).
