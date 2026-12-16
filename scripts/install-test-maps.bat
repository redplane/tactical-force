@echo off
rem P15by.1: the tf_ test maps (tf_lighttest, tf_flashtest, ...) belong to the TEST build only.
rem Usage: scripts\install-test-maps.bat [x64] game|test
rem   game  the real game: MOVE every dist\<arch>\tactical-force\maps\tf_*.* into the test-map store, so the real game offers no tf_ map.
rem         A map built before this rule is not lost: it waits in the store and comes back with the next test build. A file with the
rem         same name already in the store is replaced by the newer one from the install.
rem   test  the test game: COPY every tf_*.* of the store into dist\<arch>\tactical-force\maps.
rem The store is %ROOT%\.tools\testmaps\<arch>\maps (outside dist, git-ignored). scripts\build-maps.bat puts every compiled tf_ map there.
rem A tf_ map is a map whose name starts with tf_ (any letter case). Generated textures and gfx\env are not gated, they are not maps.
rem Exit codes: 0 ok; 1 usage; 4 a move or copy failed.
setlocal EnableDelayedExpansion
set ARCH=%1
set KIND=%2
if /i "%ARCH%"=="game" (set KIND=game& set ARCH=x64)
if /i "%ARCH%"=="test" (set KIND=test& set ARCH=x64)
if "%ARCH%"=="" set ARCH=x64
if /i not "%ARCH%"=="x64" goto usage
if /i "%KIND%"=="game" goto kindok
if /i "%KIND%"=="test" goto kindok
goto usage
:kindok
for %%I in ("%~dp0..") do set ROOT=%%~fI
set STORE=%ROOT%\.tools\testmaps\%ARCH%\maps
set MAPS=%ROOT%\dist\%ARCH%\tactical-force\maps
set N=0

if /i "%KIND%"=="test" goto installtest

rem game: move the tf_ maps out of the install
if not exist "%MAPS%" goto movedone
if not exist "%STORE%" mkdir "%STORE%" || exit /b 4
for %%F in ("%MAPS%\tf_*.*") do (
  move /y "%%~fF" "%STORE%\" >nul || (echo test maps: could not move %%~nxF & exit /b 4)
  set /a N+=1
)
:movedone
echo test maps: !N! moved out of the real game
exit /b 0

:installtest
if not exist "%STORE%\" goto none
dir /b "%STORE%\tf_*.*" >nul 2>&1 || goto none
if not exist "%MAPS%" mkdir "%MAPS%" || exit /b 4
for %%F in ("%STORE%\tf_*.*") do (
  copy /y "%%~fF" "%MAPS%\" >nul || (echo test maps: could not copy %%~nxF & exit /b 4)
  set /a N+=1
)
echo test maps: !N! installed
exit /b 0

:none
echo test maps: none built yet ^(scripts\build-maps.bat^)
exit /b 0

:usage
echo usage: %~nx0 [x64] game^|test
exit /b 1
