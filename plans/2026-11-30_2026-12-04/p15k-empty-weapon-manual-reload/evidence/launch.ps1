param([string]$Args2, [string]$LogOut)
$root = 'D:\big-projects\hl-wt-p15k\dist\x64'
Remove-Item "$root\engine.log" -ErrorAction SilentlyContinue
$p = Start-Process -FilePath "$root\xash3d.exe" -WorkingDirectory $root -PassThru -ArgumentList ("-rodir D:\Games -game tactical-force -dev 2 -log -console -port 27128 -clientport 27127 -windowed -width 1600 -height 900 " + $Args2)
$p.Id | Out-File 'D:\big-projects\hl-wt-p15k\last.pid'
$p.WaitForExit(560000) | Out-Null
if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force; "TIMEOUT" }
Copy-Item "$root\engine.log" $LogOut -ErrorAction SilentlyContinue
"exit"
