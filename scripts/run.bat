@echo off
rem Launch Tactical Force (PrimeXT game code, stock FWGS engine).
rem Usage: scripts\run.bat [x64] [extra engine args, e.g. +map de_crossfire  or  +maxplayers 4 +map de_crossfire]
rem Half-Life data is read (read-only) from %HL_ROOT%\valve; default HL_ROOT is D:\Games.
rem x86 is deferred (investigation P1 F3b).
rem Env: TF_EXPECT_KIND=game|test  refuse to run (exit 1) when the installed build kind (bin\BUILD_KIND.txt, P14e) differs.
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
if not exist "%ROOT%\dist\%ARCH%\tactical-force\models\weapons\m3\v_m3.mdl" echo WARNING: M3 dev assets not imported (see scripts\import-dev-assets.bat). The M3 will be invisible and silent.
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
cd /d "%ROOT%\dist\%ARCH%" || exit /b 1
start "" xash3d.exe -rodir "%HL_ROOT%" -game tactical-force -dev 2 -log -console -windowed%ARGS%
