#!/bin/bash
# usage: runsp.sh <cfg> <map>
D=/d/big-projects/hl/.tools/p10a/dev-install/tactical-force/bin
cp $D/client_amd64.dll $D/server_amd64.dll /d/big-projects/hl/dist/x64/tactical-force/bin/
cp $D/client_amd64.dll $D/server_amd64.dll /d/big-projects/hl/.tools/p11o/client2/tactical-force/bin/
cd /d/big-projects/hl/dist/x64 && rm -f engine.log
powershell -NoProfile -Command "\$p=Start-Process -PassThru -FilePath 'D:\big-projects\hl\dist\x64\xash3d.exe' -WorkingDirectory 'D:\big-projects\hl\dist\x64' -ArgumentList '-rodir D:\Games -game tactical-force -dev 2 -log -console -windowed -width 960 -height 540 +map $2 +exec $1'; if(-not \$p.WaitForExit(300000)){Stop-Process -Id \$p.Id -Force; 'killed'} else {'exit '+\$p.ExitCode}"
