@echo off
rem Timed smoke run of a map with the PrimeXT renderer, then an engine-log check.
rem Usage: scripts\smoke-map.bat <map> [seconds=60] [--no-world-lights]
rem   --no-world-lights: skip the "N world lights" requirement; only for third-party maps built without pxrad data (fy_dust_c11, P11n).
rem Starts dist\x64\xash3d.exe with the same arguments as run.bat's log level for the installed build kind (keep both in sync; P15bz.2: the test build is verbose,
rem the real game (BUILD_KIND.txt = game) is always quiet: -log +con_notifytime 0, and its client forces developer 0) plus +r_sun_allowed 2 +map <map>,
rem waits, closes only the instance it started, then runs scripts\maps\logcheck.py engine on dist\x64\engine.log
rem (real game: logcheck --quiet: the log must show the game started and hold no Host_Error / Sys_Error / crash line; the map-load and world-lights lines exist only in the test build's verbose log).
rem Env: HL_ROOT (default D:\Games), PYTHON (default %LOCALAPPDATA%\Programs\Python\Python314\python.exe),
rem      SMOKE_DIST (optional: run from this copy of dist\x64, default the repo's dist\x64).
rem Exit: logcheck's code (0 pass, 9 errors, 2 log missing); 1 usage; 5 engine/game/map not built.
setlocal
for %%I in ("%~dp0..") do set ROOT=%%~fI
if "%HL_ROOT%"=="" set HL_ROOT=D:\Games
if "%PYTHON%"=="" set PYTHON=%LOCALAPPDATA%\Programs\Python\Python314\python.exe
set DIST=%SMOKE_DIST%
if "%DIST%"=="" set DIST=%ROOT%\dist\x64
set MAP=%~1
set SECS=%~2
set OPTS=%~3
if "%MAP%"=="" (echo usage: %~nx0 ^<map^> [seconds] & exit /b 1)
if "%SECS%"=="" set SECS=60

if not exist "%HL_ROOT%\valve\liblist.gam" (echo Half-Life data not found in "%HL_ROOT%\valve". Set HL_ROOT. & exit /b 5)
if not exist "%DIST%\xash3d.exe" (echo Engine not built: run scripts\build-engine.bat x64 & exit /b 5)
if not exist "%DIST%\tactical-force\bin\server_amd64.dll" (echo Game not built: run scripts\build-game.bat & exit /b 5)
if not exist "%DIST%\tactical-force\maps\%MAP%.bsp" (echo Map not built: run scripts\build-maps.bat %MAP% ^(a tf_ map is installed only by scripts\build-game.bat x64 test^) & exit /b 5)

cd /d "%DIST%" || exit /b 1
if exist engine.log del /q engine.log
set KINDNOW=unknown
if exist "%DIST%\tactical-force\bin\BUILD_KIND.txt" set /p KINDNOW=<"%DIST%\tactical-force\bin\BUILD_KIND.txt"
set LOGLIST='-dev','2','-log','-console'
set QUIETARG=
if /i "%KINDNOW%"=="game" (set LOGLIST='-log','+con_notifytime','0'& set QUIETARG=--quiet)
echo smoke-map: build kind=%KINDNOW%
for /f %%P in ('powershell -NoProfile -Command "(Start-Process -PassThru -FilePath .\xash3d.exe -ArgumentList '-rodir','%HL_ROOT%','-game','tactical-force',%LOGLIST%,'-windowed','+r_sun_allowed','2','+map','%MAP%').Id"') do set PID=%%P
if "%PID%"=="" (echo Could not start xash3d.exe & exit /b 1)
powershell -NoProfile -Command "Start-Sleep -Seconds %SECS%"
set DIED=0
tasklist /fi "PID eq %PID%" | findstr /b /c:"xash3d.exe" >nul || (echo ERROR: the game exited before %SECS% seconds& set DIED=1)
taskkill /pid %PID% /f >nul 2>&1
powershell -NoProfile -Command "Start-Sleep -Seconds 2"
"%PYTHON%" "%ROOT%\scripts\maps\logcheck.py" engine "%DIST%\engine.log" --map %MAP% %OPTS% %QUIETARG%
set RC=%ERRORLEVEL%
if "%DIED%"=="1" exit /b 9
exit /b %RC%
