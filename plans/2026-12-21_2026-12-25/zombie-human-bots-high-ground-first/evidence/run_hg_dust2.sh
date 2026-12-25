#!/bin/bash
exec bash "$(dirname "$0")/run_hg.sh" "${1:-after-dust2}" de_dust2_cz "${2:-8}"
