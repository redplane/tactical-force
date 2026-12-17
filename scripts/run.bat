@echo off
rem Launch Tactical Force (PrimeXT game code, stock FWGS engine).
rem Usage: scripts\run.bat [x64] [extra engine args, e.g. +map de_dust2  or  +maxplayers 4 +map de_dust2]
rem Half-Life data is read (read-only) from %HL_ROOT%\valve; default HL_ROOT is D:\Games.
rem x86 is deferred (investigation P1 F3b).
rem Env: TF_EXPECT_KIND=game|test  refuse to run (exit 1) when the installed build kind (bin\BUILD_KIND.txt, P14e) differs.
rem      TF_WINDOW_SIZE=WxH         the window size (default 1600x900, windowed; the engine flags -width / -height).
rem      TF_LOADOUT_DIR=<folder>    P15aq.1: the folder of the player's loadouts.json (default %APPDATA%\TacticalForce). Agents' evidence and smoke runs set it to a scratch folder; the variable passes through the environment (no logic here).
rem      TF_DEV_LOG=1|0             P15bz.1: the log level of the TEST build (and an unknown kind). 1 = verbose (-dev 2 -log -console +con_notifytime 3: engine developer messages, every TF... line, the console, engine.log), 0 = quiet (-log +con_notifytime 0: no -dev and no -console, so no debug text on screen; in multiplayer the engine switches its console on by itself, the lines the engine prints while the multiplayer loading screen is up stay, they cannot be hidden without editing the engine).
rem                                 P15bz.2: the real game (kind game) is ALWAYS quiet, whatever TF_DEV_LOG and TF_NO_MOUSE say (debug output only in the test build). The real game's client also forces the engine debug cvars (s_show, r_speeds, developer ...) off at start and every half second, so a value saved in config.cfg shows nothing.
rem                                 Unset (automatic): the test build or an unknown kind -> verbose (agents' evidence and smoke runs), the real game -> quiet.
rem                                 run.bat echoes "run: log=<level> (<reason>)". The quiet level keeps -log (engine.log holds the crash stack; without -console the engine prints no other text to it in single-player).
rem      TF_NO_MOUSE=1              opt-in (evidence and smoke runs): on the test build also selects the verbose log level (see TF_DEV_LOG); on the real game the log stays quiet (P15bz.2); start with the stock engine cvar m_ignore 1 (and -nowriteconfig, so the setting is not saved), so the game neither grabs nor hides the mouse
rem                                 (the cursor stays free in the window), and starts the window without activating it (scripts\start-unfocused.ps1 hands the foreground back to the window that had it).
rem                                 The engine's crash handler stays on (P15at): on a crash start-unfocused.ps1 saves the Sys_Crash dialog text (crash-dialog.txt), dismisses it so the stack is written to engine.log, ends its own game process and exits 1.
rem                                 run.bat then waits until the game exits. Your own play is unchanged when it is unset.
rem      TF_INSTANCE=<name>         opt-in (P15bi.2): a second (third...) game instance from this checkout's dist: run.bat prepares %ROOT%\.tools\instance\<name>\ (copies the *.exe and *.dll of dist\<arch>,
rem                                 junctions tactical-force and valve to dist\<arch>), launches from that folder (its own engine.log) with -port %TF_INSTANCE_PORT%. Letters, digits, - and _ only.
rem      TF_INSTANCE_PORT=<port>    the instance's own server port (default 27016; only used with TF_INSTANCE) so two instances do not share one. Unset TF_INSTANCE: run.bat behaves as before.
setlocal
rem Resolve paths BEFORE any shift: shift also moves %0.
for %%I in ("%~dp0..") do set ROOT=%%~fI
if "%HL_ROOT%"=="" set HL_ROOT=D:\Games

set ARCH=x64
if /i "%~1"=="x64" (set ARCH=x64& shift)
if /i "%~1"=="x86" (echo x86 is deferred: use x64. & exit /b 1)

if not exist "%HL_ROOT%\valve\liblist.gam" (echo Half-Life data not found in "%HL_ROOT%\valve". Set HL_ROOT. & exit /b 1)
if not exist "%ROOT%\dist\%ARCH%\xash3d.exe" (echo Engine not built: run scripts\build-engine.bat %ARCH% & exit /b 1)
if not exist "%ROOT%\dist\%ARCH%\tactical-force\bin\server_amd64.dll" (echo Game not built: run scripts\build-game.bat %ARCH% & exit /b 1)

rem P14e: which build is installed (game = the real game, test = the test game).
set KINDNOW=unknown
if exist "%ROOT%\dist\%ARCH%\tactical-force\bin\BUILD_KIND.txt" set /p KINDNOW=<"%ROOT%\dist\%ARCH%\tactical-force\bin\BUILD_KIND.txt"
echo run: build kind=%KINDNOW%
rem P15bz.1 / P15bz.2: the log level. The real game (kind game) is ALWAYS quiet: TF_DEV_LOG and TF_NO_MOUSE do not change it (debug output is allowed only in the test build).
rem Otherwise (test or unknown kind) first match wins: TF_DEV_LOG=1, TF_DEV_LOG=0, TF_NO_MOUSE=1, then verbose.
set LOGLEVEL=verbose
set LOGWHY=kind=%KINDNOW%
if /i "%KINDNOW%"=="game" (set LOGLEVEL=quiet& set LOGWHY=kind=game: always quiet& goto loglevelset)
if "%TF_DEV_LOG%"=="1" (set LOGWHY=TF_DEV_LOG=1& goto loglevelset)
if "%TF_DEV_LOG%"=="0" (set LOGLEVEL=quiet& set LOGWHY=TF_DEV_LOG=0& goto loglevelset)
if "%TF_NO_MOUSE%"=="1" set LOGWHY=TF_NO_MOUSE=1
:loglevelset
set LOGARGS= -dev 2 -log -console +con_notifytime 3
if "%LOGLEVEL%"=="quiet" set LOGARGS= -log +con_notifytime 0
echo run: log=%LOGLEVEL% (%LOGWHY%)
if /i "%KINDNOW%"=="game" if "%TF_NO_MOUSE%"=="1" echo run: NOTE the real game is always quiet - debug output only in the test build - engine.log holds errors and the crash stack only
if /i "%KINDNOW%"=="game" if "%TF_DEV_LOG%"=="1" echo run: NOTE the real game is always quiet - debug output only in the test build - engine.log holds errors and the crash stack only
if not "%TF_EXPECT_KIND%"=="" if /i not "%TF_EXPECT_KIND%"=="%KINDNOW%" (echo run: expected build kind "%TF_EXPECT_KIND%" but "%KINDNOW%" is installed. Run scripts\build-game.bat %ARCH% %TF_EXPECT_KIND% & exit /b 1)

if not exist "%ROOT%\dist\%ARCH%\tactical-force\models\weapons\hk-usp\v_hk-usp.mdl" echo WARNING: dev assets not imported (see scripts\import-dev-assets.bat). The HK USP will be invisible and silent.
if not exist "%ROOT%\dist\%ARCH%\tactical-force\models\weapons\colt-python\v_colt-python.mdl" echo WARNING: Colt Python dev assets not imported (see scripts\import-dev-assets.bat). The Colt Python will be invisible and silent.
if not exist "%ROOT%\dist\%ARCH%\tactical-force\models\weapons\awp\v_awp.mdl" echo WARNING: AWP dev assets not imported (see scripts\import-dev-assets.bat). The AWP will be invisible and silent.
if not exist "%ROOT%\dist\%ARCH%\tactical-force\models\weapons\m-3\v_m-3.mdl" echo WARNING: M3 dev assets not imported (see scripts\import-dev-assets.bat). The M3 will be invisible and silent.
if not exist "%ROOT%\dist\%ARCH%\tactical-force\models\weapons\xm-1014\v_xm-1014.mdl" echo WARNING: XM1014 dev assets not imported (see scripts\import-dev-assets.bat). The XM1014 will be invisible and silent.
if not exist "%ROOT%\dist\%ARCH%\tactical-force\models\weapons\mac-10\v_mac-10.mdl" echo WARNING: MAC-10 dev assets not imported (see scripts\import-dev-assets.bat). The MAC-10 will be invisible and silent.
if not exist "%ROOT%\dist\%ARCH%\tactical-force\models\weapons\m4a1\v_m4a1.mdl" echo WARNING: M4A1 dev assets not imported (see scripts\import-dev-assets.bat). The M4A1 will be invisible and silent.
if not exist "%ROOT%\dist\%ARCH%\tactical-force\models\weapons\scout\v_scout.mdl" echo WARNING: Scout dev assets not imported (see scripts\import-dev-assets.bat). The Scout will be invisible and silent.
if not exist "%ROOT%\dist\%ARCH%\tactical-force\maps\fy_dust_c11.bsp" echo NOTE: fy_dust_c11 not imported (see scripts\import-dev-assets.bat)
if not exist "%ROOT%\dist\%ARCH%\tactical-force\maps\de_dust2_cz.bsp" echo NOTE: de_dust2_cz not imported (see scripts\import-dev-assets.bat)
if not exist "%ROOT%\dist\%ARCH%\tactical-force\models\npc\blackops\blackops.mdl" echo NOTE: the Black Ops NPC model is not imported, NPCs will not spawn (see scripts\import-dev-assets.bat)
set RUNDIR=%ROOT%\dist\%ARCH%
set PORTARG=
if "%TF_INSTANCE%"=="" goto collectargs
echo %TF_INSTANCE%| findstr /r /c:"^[A-Za-z0-9_-][A-Za-z0-9_-]*$" >nul || (echo run: TF_INSTANCE must be a simple name & exit /b 1)
set RUNDIR=%ROOT%\.tools\instance\%TF_INSTANCE%
if not exist "%RUNDIR%" mkdir "%RUNDIR%"
xcopy /D /Y /Q "%ROOT%\dist\%ARCH%\*.exe" "%RUNDIR%\" >nul
xcopy /D /Y /Q "%ROOT%\dist\%ARCH%\*.dll" "%RUNDIR%\" >nul
if not exist "%RUNDIR%\tactical-force" mklink /J "%RUNDIR%\tactical-force" "%ROOT%\dist\%ARCH%\tactical-force" >nul
if exist "%ROOT%\dist\%ARCH%\valve" if not exist "%RUNDIR%\valve" mklink /J "%RUNDIR%\valve" "%ROOT%\dist\%ARCH%\valve" >nul
if "%TF_INSTANCE_PORT%"=="" set TF_INSTANCE_PORT=27016
set PORTARG= -port %TF_INSTANCE_PORT%
echo run: instance %TF_INSTANCE% in %RUNDIR% port %TF_INSTANCE_PORT%
:collectargs
set ARGS=
:collect
if "%~1"=="" goto launch
set ARGS=%ARGS% %1
shift
goto collect

:launch
if "%TF_WINDOW_SIZE%"=="" set TF_WINDOW_SIZE=1600x900
set WINW=
set WINH=
for /f "tokens=1,2 delims=xX" %%A in ("%TF_WINDOW_SIZE%") do (set WINW=%%A& set WINH=%%B)
if "%WINW%"=="" (echo run: TF_WINDOW_SIZE must be WxH, for example 1600x900 & exit /b 1)
if "%WINH%"=="" (echo run: TF_WINDOW_SIZE must be WxH, for example 1600x900 & exit /b 1)
cd /d "%RUNDIR%" || exit /b 1
set MOUSEARG=
if "%TF_NO_MOUSE%"=="1" set MOUSEARG= +m_ignore 1 -nowriteconfig
if not "%TF_NO_MOUSE%"=="1" goto normal
rem opt-in evidence run: no mouse grab and no focus (start-unfocused.ps1: SW_SHOWNOACTIVATE, the foreground is handed back); runs until the game exits
rem (not inside a parenthesised block: %ERRORLEVEL% there would be expanded before powershell ran, and a crash (exit 1) would read as 0)
powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%\scripts\start-unfocused.ps1" -Dir "%RUNDIR%" -ArgLine "-rodir \"%HL_ROOT%\" -game tactical-force%LOGARGS% -windowed -width %WINW% -height %WINH%%MOUSEARG%%PORTARG%%ARGS%"
exit /b %ERRORLEVEL%
:normal
start "" xash3d.exe -rodir "%HL_ROOT%" -game tactical-force%LOGARGS% -windowed -width %WINW% -height %WINH%%MOUSEARG%%PORTARG%%ARGS%
