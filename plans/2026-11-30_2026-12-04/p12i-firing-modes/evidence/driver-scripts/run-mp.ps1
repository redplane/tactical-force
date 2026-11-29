param([string]$Name, [int]$Sleep = 30, [int]$MaxSec = 600)
$a='D:/big-projects/hl/dist/x64'; $b='D:/big-projects/hl/.tools/p11o/client2'
foreach($d in $a,$b){ if(Test-Path "$d/engine.log"){Remove-Item "$d/engine.log" -Force} }
$args0='-rodir D:/Games -game tactical-force -dev 2 -log -console -windowed -width 960 -height 540'
$pa=Start-Process -PassThru -FilePath "$a/xash3d.exe" -WorkingDirectory $a -ArgumentList "$args0 +maxplayers 4 +map fy_dust_c11 +exec p12i_${Name}A.cfg"
Start-Sleep -Seconds $Sleep
$pb=Start-Process -PassThru -FilePath "$b/xash3d.exe" -WorkingDirectory $b -ArgumentList "$args0 +exec p12i_${Name}B.cfg"
$null = $pb.WaitForExit($MaxSec * 1000)
Start-Sleep -Seconds 3
foreach($p in $pa,$pb){ if(-not $p.HasExited){ Stop-Process -Id $p.Id -Force; "killed $($p.Id)" } else { "exited $($p.ExitCode)" } }
