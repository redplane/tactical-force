#!/bin/sh
# the whole-round runs one after the other (each stops after its number of rounds)
cd "$(dirname "$0")"
./run_rounds.sh cs_office 6 log-rounds-cs_office.txt
./run_rounds.sh cs_italy 6 log-rounds-cs_italy.txt
