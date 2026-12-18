@echo off
rem Make the install self-contained: copy the Half-Life data (%HL_ROOT%\valve) into dist\<arch>\valve and write the one-click
rem launcher dist\<arch>\TacticalForce.bat, so the game starts without run.bat and without -rodir (the engine needs a valve
rem folder with liblist.gam next to xash3d.exe). scripts\build-game.bat runs it for the REAL game only.
rem Only what the game needs is copied (the human, 2026-12-18): %HL_ROOT%\valve is the minimal base kept by
rem scripts\clean-hl-dev-install.bat (models, sound, sprites the mod uses), and this copy also leaves out what Tactical Force never reads:
rem   folders  cl_dlls, dlls (GoldSrc DLLs), hw (GoldSrc video-card configs), overviews (Half-Life deathmatch minimaps), maps (de_crossfire, retired P15by.1)
rem   files    config.cfg (the player's own Half-Life settings), the Steam files (steam.inf, steam_appid.txt, *comm.lst, GameServerConfig.vdf,
rem            next_client.*), game.icns (macOS icon)
rem dist\<arch>\valve MIRRORS the source: a file removed from %HL_ROOT%\valve (or newly excluded) is removed here too; unchanged files are
rem skipped. The engine's own extras.pk3 (build-engine.bat) is kept. dist is git-ignored: the Half-Life data is never committed.
rem Usage: scripts\install-valve-data.bat [x64] [<dist folder>]   (default dist folder: %ROOT%\dist\<arch>)
rem Env: HL_ROOT  the folder that holds the Half-Life valve folder. Default: D:\Games
rem Exit codes: 0 ok; 1 usage; 4 Half-Life data not found, or the copy or the launcher failed.
setlocal
set ARCH=%1
if "%ARCH%"=="" set ARCH=x64
if /i not "%ARCH%"=="x64" goto usage
for %%I in ("%~dp0..") do set ROOT=%%~fI
set DIST=%~2
if "%DIST%"=="" set DIST=%ROOT%\dist\%ARCH%
if "%HL_ROOT%"=="" set HL_ROOT=D:\Games
set SRCV=%HL_ROOT%\valve

if not exist "%SRCV%\liblist.gam" (echo valve data: Half-Life not found in "%SRCV%". Set HL_ROOT. & exit /b 4)
if not exist "%DIST%" mkdir "%DIST%" || exit /b 4
robocopy "%SRCV%" "%DIST%\valve" /MIR /R:1 /W:1 /NFL /NDL /NJH /NJS /NP /XD cl_dlls dlls hw overviews maps /XF extras.pk3 config.cfg steam.inf steam_appid.txt steamcomm.lst valvecomm.lst GameServerConfig.vdf next_client.* game.icns >nul
if errorlevel 8 (echo valve data: copy from "%SRCV%" to "%DIST%\valve" failed & exit /b 4)

rem The launcher: starts Tactical Force from the folder it sits in; extra arguments go to the engine (e.g. +map de_dust2).
> "%DIST%\TacticalForce.bat" (
  echo @echo off
  echo rem Start Tactical Force. Written by scripts\install-valve-data.bat; extra arguments go to the engine, e.g. TacticalForce.bat +map de_dust2
  echo cd /d "%%~dp0"
  echo start "" tactical-force.exe -game tactical-force %%*
) || (echo valve data: could not write "%DIST%\TacticalForce.bat" & exit /b 4)
echo valve data: "%SRCV%" copied to "%DIST%\valve", launcher "%DIST%\TacticalForce.bat"
exit /b 0

:usage
echo usage: %~nx0 [x64] [^<dist folder^>]
exit /b 1
