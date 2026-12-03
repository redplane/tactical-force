param([string]$HostLog, [string]$C2Log)
$root = 'D:\big-projects\hl-wt-p15k\dist\x64'
Remove-Item "$root\engine.log" -ErrorAction SilentlyContinue
$base = "-rodir D:\Games -game tactical-force -dev 2 -windowed -width 1600 -height 900 "
$h = Start-Process -FilePath "$root\xash3d.exe" -WorkingDirectory $root -PassThru -ArgumentList ($base + "-log -console -port 27128 -clientport 27127 +tf_mode classic +maxplayers 4 +map de_dust2_cz +exec p15k_mp_host.cfg")
# wait for the map to be up
$t = 0
while ($t -lt 120) { Start-Sleep 2; $t += 2; if ((Test-Path "$root\engine.log") -and (Select-String -Path "$root\engine.log" -Pattern "client connected at" -Quiet)) { break } }
Start-Sleep 5
$c = Start-Process -FilePath "$root\xash3d.exe" -WorkingDirectory $root -PassThru -ArgumentList ($base + "-port 27129 -clientport 27130 -width 800 -height 450 +exec p15k_mp_c2.cfg")
$h.WaitForExit(1500000) | Out-Null
foreach ($p in @($h,$c)) { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force; "TIMEOUT/kill $($p.Id)" } }
Copy-Item "$root\engine.log" $HostLog
"done"
