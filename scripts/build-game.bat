@echo off
rem Build the Tactical Force game DLLs (PrimeXT fork, game\primext) into dist\<arch>\tactical-force
rem and copy the runtime data from game\primext\game_dir plus the mod content from content\tactical-force.
rem Usage: scripts\build-game.bat [x64]        (x86 is deferred, see the investigation P1 F3b)
rem Env (all optional):
rem   VCPKG_ROOT                  vcpkg to use. Default: the one set by vcvars (Visual Studio bundled),
rem                               else the game\primext\external\vcpkg submodule (bootstrapped here).
rem   VCPKG_DEFAULT_BINARY_CACHE  vcpkg binary cache. Default: %ROOT%\.tools\vcpkg-cache.
rem Exit codes: 1 usage/arch, 2 configure, 3 build, 4 content copy, 5 missing submodule or toolchain.
setlocal
set ARCH=%1
if "%ARCH%"=="" set ARCH=x64
if /i "%ARCH%"=="x86" goto deferred
if /i not "%ARCH%"=="x64" goto usage
for %%I in ("%~dp0..") do set ROOT=%%~fI
set GAMEDIR=tactical-force
set SRC=%ROOT%\game\primext
set BLD=%ROOT%\.tools\build\primext-%ARCH%
set VCVARS=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build

if not exist "%SRC%\CMakeLists.txt" goto nosubmodule
if not exist "%SRC%\external\vcpkg\bootstrap-vcpkg.bat" goto nosubmodule

call "%VCVARS%\vcvars64.bat" >nul || exit /b 5

rem vcpkg: prefer what the VS environment provides (works out of the box, no bootstrap download),
rem fall back to the pinned submodule.
if "%VCPKG_ROOT%"=="" set VCPKG_ROOT=%SRC%\external\vcpkg
if not exist "%VCPKG_ROOT%\vcpkg.exe" call "%VCPKG_ROOT%\bootstrap-vcpkg.bat" -disableMetrics || exit /b 5

if "%VCPKG_DEFAULT_BINARY_CACHE%"=="" set VCPKG_DEFAULT_BINARY_CACHE=%ROOT%\.tools\vcpkg-cache
if not exist "%VCPKG_DEFAULT_BINARY_CACHE%" mkdir "%VCPKG_DEFAULT_BINARY_CACHE%"
rem The physx overlay port is vendored in the fork (vcpkg-configuration.json): no VCPKG_OVERLAY_PORTS needed.
set VCPKG_OVERLAY_PORTS=

cmake -G Ninja -S "%SRC%" -B "%BLD%" -DCMAKE_BUILD_TYPE=RelWithDebInfo -DVCPKG_TARGET_TRIPLET=%ARCH%-windows-static -DGAMEDIR=%GAMEDIR% -DBUILD_GAME_LAUNCHER=OFF -DENABLE_PHYSX=ON -DBUILD_UTILS=OFF -DCMAKE_INSTALL_PREFIX="%ROOT%\dist\%ARCH%" || exit /b 2
cmake --build "%BLD%" --target install || exit /b 3

set DST=%ROOT%\dist\%ARCH%\%GAMEDIR%
rem Runtime data the renderer needs. WAD files are NOT copied (redistribution permission pending, Q3).
for %%D in (glsl gfx scripts sprites particles) do xcopy /e /i /y /q "%SRC%\game_dir\%%D" "%DST%\%%D" >nul || exit /b 4
copy /y "%SRC%\game_dir\delta.lst" "%DST%\" >nul || exit /b 4
copy /y "%SRC%\game_dir\*.fnt" "%DST%\" >nul || exit /b 4
rem Our content last, so it wins.
xcopy /e /i /y /q "%ROOT%\content\%GAMEDIR%" "%DST%" >nul || exit /b 4
rem Dev assets (HK USP models, sounds, HUD sprites) come from the developer's own copies; never committed. A failure only warns.
call "%~dp0import-dev-assets.bat" %ARCH%
if errorlevel 1 echo WARNING: dev assets not imported (see scripts\import-dev-assets.bat)
echo GAME %ARCH% OK
exit /b 0

:deferred
echo x86 is deferred: PrimeXT x86 has an intermittent startup hang (investigation P1 F3b). Use x64.
exit /b 1

:usage
echo usage: %~nx0 [x64]
exit /b 1

:nosubmodule
echo game\primext or its nested submodules are missing. Run: git submodule update --init --recursive
exit /b 5
