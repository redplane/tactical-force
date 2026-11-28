@echo off
rem Build the PrimeXT map/model compilers (pxcsg, pxbsp, pxvis, pxrad, pxstudiomdl, ...) for x64 into
rem dist\x64\tactical-force\devkit. Optional: only needed to compile maps and models.
rem Usage: scripts\build-tools.bat
rem Env: VCPKG_ROOT, VCPKG_DEFAULT_BINARY_CACHE as in build-game.bat.
rem Exit codes: 2 configure, 3 build, 5 missing submodule or toolchain.
setlocal
for %%I in ("%~dp0..") do set ROOT=%%~fI
set ARCH=x64
set GAMEDIR=tactical-force
set SRC=%ROOT%\game\primext
set BLD=%ROOT%\.tools\build\primext-tools-%ARCH%
set VCVARS=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build

if not exist "%SRC%\external\vcpkg\bootstrap-vcpkg.bat" goto nosubmodule
call "%VCVARS%\vcvars64.bat" >nul || exit /b 5
if "%VCPKG_ROOT%"=="" set VCPKG_ROOT=%SRC%\external\vcpkg
if not exist "%VCPKG_ROOT%\vcpkg.exe" call "%VCPKG_ROOT%\bootstrap-vcpkg.bat" -disableMetrics || exit /b 5
if "%VCPKG_DEFAULT_BINARY_CACHE%"=="" set VCPKG_DEFAULT_BINARY_CACHE=%ROOT%\.tools\vcpkg-cache
if not exist "%VCPKG_DEFAULT_BINARY_CACHE%" mkdir "%VCPKG_DEFAULT_BINARY_CACHE%"
set VCPKG_OVERLAY_PORTS=

cmake -G Ninja -S "%SRC%" -B "%BLD%" -DCMAKE_BUILD_TYPE=RelWithDebInfo -DVCPKG_TARGET_TRIPLET=%ARCH%-windows-static -DGAMEDIR=%GAMEDIR% -DBUILD_CLIENT=OFF -DBUILD_SERVER=OFF -DBUILD_GAME_LAUNCHER=OFF -DBUILD_UTILS=ON -DCMAKE_INSTALL_PREFIX="%ROOT%\dist\%ARCH%" || exit /b 2
cmake --build "%BLD%" --target install || exit /b 3
echo TOOLS %ARCH% OK (dist\%ARCH%\%GAMEDIR%\devkit)
exit /b 0

:nosubmodule
echo game\primext or its nested submodules are missing. Run: git submodule update --init --recursive
exit /b 5
