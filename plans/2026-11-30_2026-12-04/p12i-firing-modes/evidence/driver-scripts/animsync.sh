#!/bin/bash
# usage: animsync.sh <clientB log> : for every E* window, the TFANIMSYNC lines before the first shot (deploy) and after it
awk '/^E[0-9]+[A-Z]?_[a-z0-9]*_?BEGIN|^E[0-9]+[A-Z]_BEGIN|^E[0-9]_[a-z0-9]+_BEGIN/ {w=$1; shot=0; next}
     /^E[0-9A-Z_a-z]*_END/ {if(w!=""){printf "%-18s before-shot=%d after-shot=%d (to-values after shot: %s)\n", w, pre, post, tos}; w=""; pre=0; post=0; tos=""; next}
     /TFANIM shoot/ && w!="" {shot=1}
     /TFANIMSYNC/ && w!="" {split($3,a,"="); if(shot){post++; tos=tos a[2] " "} else pre++}
     BEGIN{pre=0;post=0;tos=""}' "$1"
