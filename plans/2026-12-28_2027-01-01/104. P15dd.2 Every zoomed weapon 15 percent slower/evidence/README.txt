P15dd.2 evidence (test build, de_dust2, TF_LOADOUT_DIR scratch):
- tf_weapons_selftest: 1273 passed, 2 failed; tf_attach_selftest: 123 passed, 1 failed. Every P15dd.2 check passes. The 3 failures are unrelated and pre-existing in this dev install
  (Serbu context, HUD slot uniqueness, scope_mount bone of the ACOG v_/p_ models: dev assets not installed in the worktree dist).
- Scout, single-player: TFATTACHTEST weight maxspeed 134.014 -> 113.912 zoomed -> 134.014 (tf_test_attach 1 weight).
- M4A1 + ACOG, single-player: 133.078 -> 113.116 -> 133.078 (evidence-m4a1-acog.txt).
- AUG A3, multiplayer (+maxplayers 4): 132.516 -> 112.638 -> 132.516 (evidence-aug-mp.txt).
- Real build: scripts\smoke-map.bat de_dust2 30 -> logcheck OK.
