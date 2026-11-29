#!/bin/bash
# usage: ex.sh <name> [extra egrep pattern]  : the P12i lines of a run
grep -a -E "TFANIM |TFRELOADQ|TFRELOAD |TFSHOT fire|TFSHOT dry|TFSCOPE|TFANIMSYNC|TFTRIGGER|E[0-9A-Z_]+_(BEGIN|END|DONE|AFTER|SWITCHED|FIRE|FRESH|HELD|FASTCLICKS|DRAIN|QUEUED)|Host_Error|Sys_Error${2:+|$2}" /d/big-projects/hl/.tools/p12i/logs/p12i_$1.log
