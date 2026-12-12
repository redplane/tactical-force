#!/bin/bash
# runs every evidence run of P15az.7 in the worktree dist (test build); runone.sh copies the cfgs, sets TF_NO_MOUSE=1, TF_EXPECT_KIND and TF_LOADOUT_DIR (a scratch folder)
R='C:\Users\TECHBA~1\AppData\Local\Temp\claude\20dfbc2e00a5f591\2e60c077-e0a9-471a-9b80-f77789e72ce8\scratchpad\az7\runone.sh'
bash $R st az7_st.cfg test +map de_dust2_cz
bash $R r1 az7_r1.cfg test +map fy_dust_c11 +maxplayers 6
bash $R r2 az7_r2.cfg test +map fy_dust_c11 +maxplayers 4
bash $R r3 az7_r3.cfg test +map fy_dust_c11 +maxplayers 6 +tf_rounds_target 5
bash $R cs az7_cs.cfg test +map cs_tftest +maxplayers 6
bash $R sp az7_sp.cfg test +map fy_dust_c11
bash $R de az7_de.cfg test +map de_dust2_cz +maxplayers 4
bash $R tdm az7_tdm.cfg test +map fy_dust_c11 +maxplayers 6 +tf_mode tdm
bash $R classic az7_classic.cfg test +map fy_dust_c11 +maxplayers 6 +tf_mode classic
