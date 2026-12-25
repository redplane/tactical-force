#!/bin/bash
cd "$(dirname "$0")"
log() { echo "[$(date +%T)] $*" >> merged2_chain.log; }
log start
bash run_selftests.sh st-merged2 cs_italy_cz > st-merged2.out 2>&1; log selftests
bash run_approach.sh m2-four 10 4 > m2-four.out 2>&1; log four
SEQN=250 SLP=34 bash run_approach.sh m2-north 5 1 > m2-north.out 2>&1; log north
bash run_rounds.sh m2-rounds cs_italy_cz 6 > m2-rounds.out 2>&1; log rounds
log done
