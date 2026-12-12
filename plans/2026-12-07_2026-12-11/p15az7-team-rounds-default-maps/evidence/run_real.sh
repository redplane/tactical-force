#!/bin/bash
# the real-build smoke runs (after scripts\build-game.bat x64): log-real-*.txt
R='C:\Users\TECHBA~1\AppData\Local\Temp\claude\20dfbc2e00a5f591\2e60c077-e0a9-471a-9b80-f77789e72ce8\scratchpad\az7\runone.sh'
bash $R real-sp-fy az7_smoke.cfg game +map fy_dust_c11
bash $R real-mp-fy az7_smoke_mp.cfg game +map fy_dust_c11 +maxplayers 4
bash $R real-sp-de az7_smoke.cfg game +map de_dust2_cz
bash $R real-mp-de az7_smoke_mp.cfg game +map de_dust2_cz +maxplayers 4
