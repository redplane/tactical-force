@echo off
rem Compile Tactical Force maps with the PrimeXT tools (pxcsg, pxbsp, pxvis, pxrad) and publish them to dist\x64.
rem P15by.1: a map whose name starts with tf_ is a TEST map. It is always kept in the test-map store %ROOT%\.tools\testmaps\x64\maps and is
rem   published to dist\x64\tactical-force\maps only when bin\BUILD_KIND.txt of that install says "test" (scripts\build-game.bat x64 test installs
rem   the store, the real build removes the tf_ maps). Every other map is published as before.
rem Usage: scripts\build-maps.bat [-fast] [map ...]
rem   map    base name(s) under content\tactical-force-src\maps\ (no extension). Default: every *.map there.
rem          A <map>.pwf (SyPB waypoints) next to the source is copied next to the .bsp (P14g).
rem   -fast  iteration quality: pxvis -fast, pxrad without -extra. Default: final quality.
rem Env (optional): PYTHON  Python 3 (default %LOCALAPPDATA%\Programs\Python\Python314\python.exe).
rem Needs the compilers: run scripts\build-tools.bat first. x64 only.
rem Exit codes: 1 usage/unsafe path/unknown map, 4 copy failed, 5 missing tools or Python,
rem   6 texture generation failed, 7 a compiler failed, 8 leak, 9 validation failed.
setlocal enabledelayedexpansion
for %%I in ("%~dp0..") do set ROOT=%%~fI
if "%PYTHON%"=="" set PYTHON=%LOCALAPPDATA%\Programs\Python\Python314\python.exe
set GAMEDIR=tactical-force
set DEV=%ROOT%\dist\x64\%GAMEDIR%\devkit
set STG=%ROOT%\.tools\build\bsp-x64\%GAMEDIR%
set SRCMAPS=%ROOT%\content\%GAMEDIR%-src\maps
set FAST=0
set MAPS=
set COUNT=0

:args
if "%~1"=="" goto argsdone
if /i "%~1"=="-fast" (set FAST=1& shift & goto args)
set MAPS=%MAPS% %~1
shift
goto args
:argsdone

rem 0. checks
for %%T in (pxcsg pxbsp pxvis pxrad) do if not exist "%DEV%\%%T.exe" (echo %%T.exe not found in "%DEV%". Run scripts\build-tools.bat & exit /b 5)
"%PYTHON%" --version >nul 2>&1 || (echo Python 3 not found: set PYTHON & exit /b 5)
rem F1: the compilers locate the game dir by the first "maps" in the path; nothing before the staging maps dir may contain it.
echo %STG%| findstr /i "maps" >nul && (echo Unsafe path: "%STG%" contains "maps". Move the repository. & exit /b 1)
if "%MAPS%"=="" for %%F in ("%SRCMAPS%\*.map") do set MAPS=!MAPS! %%~nF
if "%MAPS%"=="" (echo No maps found in "%SRCMAPS%". & exit /b 1)
for %%N in (%MAPS%) do if not exist "%SRCMAPS%\%%N.map" (echo Unknown map "%%N": "%SRCMAPS%\%%N.map" not found. & exit /b 1)

rem 1. stage
if not exist "%STG%\maps" mkdir "%STG%\maps" || exit /b 4
copy /y "%ROOT%\content\%GAMEDIR%\gameinfo.txt" "%STG%\" >nul || exit /b 4

rem 2. generated textures, then authored ones (authored win)
"%PYTHON%" "%ROOT%\scripts\maps\gen_textures.py" --recipes "%ROOT%\content\%GAMEDIR%-src\texgen" --out "%STG%" || exit /b 6
for %%D in (textures gfx\env models) do if exist "%ROOT%\content\%GAMEDIR%\%%D" xcopy /e /i /y /q "%ROOT%\content\%GAMEDIR%\%%D" "%STG%\%%D" >nul || exit /b 4

for %%N in (%MAPS%) do (
  call :one %%N
  set RC=!ERRORLEVEL!
  if not "!RC!"=="0" exit /b !RC!
  set /a COUNT+=1
)
echo MAPS x64 OK (%COUNT% maps)
exit /b 0

:one
set M=%STG%\maps\%1
echo === %1
del /q "%M%.*" >nul 2>&1
copy /y "%SRCMAPS%\%1.map" "%M%.map" >nul || exit /b 4
"%DEV%\pxcsg.exe" -dev 2 "%M%" || exit /b 7
"%DEV%\pxbsp.exe" -dev 2 "%M%" || exit /b 7
if exist "%M%.lin" (echo LEAK: see %M%.lin & exit /b 8)
"%PYTHON%" "%ROOT%\scripts\maps\logcheck.py" compile "%M%.log" >nul || (echo LEAK or compile error in %M%.log & exit /b 8)
if "%FAST%"=="1" ("%DEV%\pxvis.exe" -dev 2 -fast "%M%" || exit /b 7) else ("%DEV%\pxvis.exe" -dev 2 "%M%" || exit /b 7)
if "%FAST%"=="1" ("%DEV%\pxrad.exe" -dev 2 "%M%" || exit /b 7) else ("%DEV%\pxrad.exe" -dev 2 -extra "%M%" || exit /b 7)
"%PYTHON%" "%ROOT%\scripts\maps\bspcheck.py" "%M%.bsp" --require-deluxe --min-cubemaps 1 --require-worldlights || exit /b 9
"%PYTHON%" "%ROOT%\scripts\maps\logcheck.py" compile "%M%.log" || exit /b 9
set TFMAP=0
echo %1| findstr /b /i /c:"tf_" >nul && set TFMAP=1
if not "!TFMAP!"=="1" goto publishdist
rem P15by.1: a tf_ map goes to the test-map store; dist only when the installed game is the test build
set STORE=%ROOT%\.tools\testmaps\x64\maps
if not exist "!STORE!" mkdir "!STORE!" || exit /b 4
copy /y "%M%.bsp" "!STORE!\" >nul || exit /b 4
if exist "%SRCMAPS%\%1.pwf" copy /y "%SRCMAPS%\%1.pwf" "!STORE!\" >nul || exit /b 4
set INSTKIND=
if exist "%ROOT%\dist\x64\%GAMEDIR%\bin\BUILD_KIND.txt" set /p INSTKIND=<"%ROOT%\dist\x64\%GAMEDIR%\bin\BUILD_KIND.txt"
if /i "!INSTKIND!"=="test" goto publishdist
echo test map %1 kept in !STORE! ^(not published: the installed game is not the test build; scripts\build-game.bat x64 test installs it^)
goto publishtex
:publishdist
if not exist "%ROOT%\dist\x64\%GAMEDIR%\maps" mkdir "%ROOT%\dist\x64\%GAMEDIR%\maps"
copy /y "%M%.bsp" "%ROOT%\dist\x64\%GAMEDIR%\maps\" >nul || exit /b 4
rem P14g: a waypoint file (SyPB .pwf) next to the map source is published next to the .bsp
if exist "%SRCMAPS%\%1.pwf" copy /y "%SRCMAPS%\%1.pwf" "%ROOT%\dist\x64\%GAMEDIR%\maps\" >nul || exit /b 4
:publishtex
xcopy /e /i /y /q "%STG%\textures" "%ROOT%\dist\x64\%GAMEDIR%\textures" >nul || exit /b 4
if exist "%STG%\gfx\env" xcopy /e /i /y /q "%STG%\gfx\env" "%ROOT%\dist\x64\%GAMEDIR%\gfx\env" >nul || exit /b 4
echo log: %M%.log
exit /b 0
