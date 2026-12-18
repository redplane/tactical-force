@echo off
rem Build the Xash3D FWGS engine (unmodified upstream) into dist\<arch>.
rem Usage: scripts\build-engine.bat x86^|x64
rem The default game is tactical-force (waf --gamedir; no engine source edit), so xash3d.exe started with no -game argument
rem runs Tactical Force; its gameinfo.txt basedir "valve" still mounts the Half-Life data. The same launcher is also installed as
rem tactical-force.exe (the player's exe); the dev scripts keep starting xash3d.exe. The engine then runs content\tactical-force\tactical-force.rc at start
rem (not valve.rc): its stuffcmds line is what applies the command line (+map, +exec ...); never remove it.
rem Run from a PLAIN cmd: do NOT run vcvars first, otherwise waf fails with
rem "Impossible to find a valid architecture for building ['msvc 17.0']".
setlocal
set ARCH=%1
if "%ARCH%"=="" set ARCH=x86
if not "%ARCH%"=="x86" if not "%ARCH%"=="x64" (echo usage: %~nx0 x86^|x64 & exit /b 1)
for %%I in ("%~dp0..") do set ROOT=%%~fI
if "%PYTHON%"=="" set PYTHON=%LOCALAPPDATA%\Programs\Python\Python314\python.exe
set EXTRA=
if "%ARCH%"=="x64" set EXTRA=-8

cd /d "%ROOT%\engine\xash3d-fwgs" || exit /b 1
"%PYTHON%" waf configure -o build\%ARCH% -s "%ROOT%\.tools\SDL2_VC" -T release --gamedir=tactical-force %EXTRA% || exit /b 2
"%PYTHON%" waf build || exit /b 3
"%PYTHON%" waf install --destdir="%ROOT%\dist\%ARCH%" || exit /b 4
copy /y "%ROOT%\.tools\SDL2_VC\lib\%ARCH%\SDL2.dll" "%ROOT%\dist\%ARCH%\" >nul || exit /b 5
copy /y "%ROOT%\dist\%ARCH%\xash3d.exe" "%ROOT%\dist\%ARCH%\tactical-force.exe" >nul || exit /b 5
echo ENGINE %ARCH% OK
