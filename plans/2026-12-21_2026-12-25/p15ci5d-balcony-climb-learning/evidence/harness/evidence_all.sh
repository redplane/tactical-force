#!/bin/bash
# P15ci.5d evidence, one after the other (each run launches and quits the game by itself)
cd "$(dirname "$0")"
OFF="tf_dev_bot_climb_plan 0;tf_dev_climblearn 0"
log() { echo "[$(date +%T)] $*" >> evidence_all.log; }
log start



SEQN=250 SLP=34 bash run_approach.sh e-north-after 20 1 > e-north-after.out 2>&1; log north-after

bash run_approach.sh e-four-after2 10 4 > e-four-after2.out 2>&1; log four-after2
rm -f ../dist/x64/tactical-force/maps/cs_italy_cz.tfclimb ../dist/x64/tactical-force/maps/de_dust2_cz.tfclimb; RESET=1 bash run_rounds.sh e-learn1 cs_italy_cz 8 > e-learn1.out 2>&1; log learn1
bash run_rounds.sh e-learn2 cs_italy_cz 8 > e-learn2.out 2>&1; log learn2
bash run_rounds.sh e-learn3 cs_italy_cz 8 > e-learn3.out 2>&1; log learn3
CFGX="tf_dev_climblearn 0" bash run_rounds.sh e-control0 cs_italy_cz 8 > e-control0.out 2>&1; log control0
CFGX="$OFF" bash run_rounds.sh e-dust-before de_dust2_cz 8 > e-dust-before.out 2>&1; log dust-before
bash run_rounds.sh e-dust-after de_dust2_cz 8 > e-dust-after.out 2>&1; log dust-after
log done
