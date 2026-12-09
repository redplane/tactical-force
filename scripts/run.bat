@echo off
rem Launch Tactical Force (PrimeXT game code, stock FWGS engine).
rem Usage: scripts\run.bat [x64] [extra engine args, e.g. +map de_crossfire  or  +maxplayers 4 +map de_crossfire]
rem Half-Life data is read (read-only) from %HL_ROOT%\valve; default HL_ROOT is D:\Games.
rem x86 is deferred (investigation P1 F3b).
rem Env: TF_EXPECT_KIND=game|test  refuse to run (exit 1) when the installed build kind (bin\BUILD_KIND.txt, P14e) differs.
rem      TF_WINDOW_SIZE=WxH         the window size (default 1600x900, windowed; the engine flags -width / -height).
rem      TF_LOADOUT_DIR=<folder>    P15aq.1: the folder of the player's loadouts.json (default %APPDATA%\TacticalForce). Agents' evidence and smoke runs set it to a scratch folder; the variable passes through the environment (no logic here).
rem      TF_NO_MOUSE=1              opt-in (evidence and smoke runs): start with the stock engine cvar m_ignore 1 (and -nowriteconfig, so the setting is not saved), so the game neither grabs nor hides the mouse
rem                                 (the cursor stays free in the window), and starts the window without activating it (scripts\start-unfocused.ps1 hands the foreground back to the window that had it).
rem                                 The engine's crash handler stays on (P15at): on a crash start-unfocused.ps1 saves the Sys_Crash dialog text (crash-dialog.txt), dismisses it so the stack is written to engine.log, ends its own game process and exits 1.
rem                                 run.bat then waits until the game exits. Your own play is unchanged when it is unset.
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
cd /d "%ROOT%\dist\%ARCH%" || exit /b 1
set MOUSEARG=
if "%TF_NO_MOUSE%"=="1" set MOUSEARG= +m_ignore 1 -nowriteconfig
if not "%TF_NO_MOUSE%"=="1" goto normal
rem opt-in evidence run: no mouse grab and no focus (start-unfocused.ps1: SW_SHOWNOACTIVATE, the foreground is handed back); runs until the game exits
rem (not inside a parenthesised block: %ERRORLEVEL% there would be expanded before powershell ran, and a crash (exit 1) would read as 0)
powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%\scripts\start-unfocused.ps1" -Dir "%ROOT%\dist\%ARCH%" -ArgLine "-rodir \"%HL_ROOT%\" -game tactical-force -dev 2 -log -console -windowed -width %WINW% -height %WINH%%MOUSEARG%%ARGS%"
exit /b %ERRORLEVEL%
:normal
start "" xash3d.exe -rodir "%HL_ROOT%" -game tactical-force -dev 2 -log -console -windowed -width %WINW% -height %WINH%%MOUSEARG%%ARGS%
