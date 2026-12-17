@echo off
rem Build the Tactical Force game DLLs (PrimeXT fork, game\primext) into dist\<arch>\tactical-force
rem and copy the runtime data from game\primext\game_dir plus the mod content from content\tactical-force.
rem Usage: scripts\build-game.bat [x64] [game|test]   (x86 is deferred, see the investigation P1 F3b)
rem   game (default) = the real game: no self-test, tf_test_*, tf_dev_* or debug command (P14e).
rem   test           = the test game: CMake TF_TEST_BUILD=ON, macro TF_DEV_TESTS. Own CMake build folder, same install;
rem                    the kind installed last is recorded in dist\<arch>\tactical-force\bin\BUILD_KIND.txt.
rem Env (all optional):
rem   TF_BUILD_KIND               game or test, used when no kind argument is given (the argument wins). Default: game.
rem   VCPKG_ROOT                  vcpkg to use. Default: the one set by vcvars (Visual Studio bundled),
rem                               else the game\primext\external\vcpkg submodule (bootstrapped here).
rem   VCPKG_DEFAULT_BINARY_CACHE  vcpkg binary cache. Default: %ROOT%\.tools\vcpkg-cache.
rem   tf_ test maps (P15by.1): game moves dist\<arch>\tactical-force\maps\tf_*.* into .tools\testmaps\<arch>\maps; test copies them back (scripts\install-test-maps.bat).
rem   valve data: game also copies %HL_ROOT%\valve into dist\<arch>\valve and writes dist\<arch>\TacticalForce.bat (scripts\install-valve-data.bat).
rem Exit codes: 1 usage/arch/unknown kind, 2 configure, 3 build, 4 content copy (or the test-map move/copy, or the valve data), 5 missing submodule or toolchain.
setlocal
set ARCH=%1
if "%ARCH%"=="" set ARCH=x64
if /i "%ARCH%"=="x86" goto deferred
if /i not "%ARCH%"=="x64" goto usage
set KIND=%2
if "%KIND%"=="" set KIND=%TF_BUILD_KIND%
if "%KIND%"=="" set KIND=game
set TESTFLAG=
if /i "%KIND%"=="game" (set KIND=game& set TESTFLAG=OFF& set BLDSUFFIX=)
if /i "%KIND%"=="test" (set KIND=test& set TESTFLAG=ON& set BLDSUFFIX=-test)
if "%TESTFLAG%"=="" goto usage
for %%I in ("%~dp0..") do set ROOT=%%~fI
set GAMEDIR=tactical-force
set SRC=%ROOT%\game\primext
set BLD=%ROOT%\.tools\build\primext-%ARCH%%BLDSUFFIX%
set VCVARS=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build

if not exist "%SRC%\CMakeLists.txt" goto nosubmodule
if not exist "%SRC%\external\vcpkg\bootstrap-vcpkg.bat" goto nosubmodule
if not exist "%SRC%\external\mainui_cpp\CMakeLists.txt" goto nosubmodule

call "%VCVARS%\vcvars64.bat" >nul || exit /b 5

rem vcpkg: prefer what the VS environment provides (works out of the box, no bootstrap download),
rem fall back to the pinned submodule.
if "%VCPKG_ROOT%"=="" set VCPKG_ROOT=%SRC%\external\vcpkg
if not exist "%VCPKG_ROOT%\vcpkg.exe" call "%VCPKG_ROOT%\bootstrap-vcpkg.bat" -disableMetrics || exit /b 5

if "%VCPKG_DEFAULT_BINARY_CACHE%"=="" set VCPKG_DEFAULT_BINARY_CACHE=%ROOT%\.tools\vcpkg-cache
if not exist "%VCPKG_DEFAULT_BINARY_CACHE%" mkdir "%VCPKG_DEFAULT_BINARY_CACHE%"
rem The physx overlay port is vendored in the fork (vcpkg-configuration.json): no VCPKG_OVERLAY_PORTS needed.
set VCPKG_OVERLAY_PORTS=

cmake -G Ninja -S "%SRC%" -B "%BLD%" -DCMAKE_BUILD_TYPE=RelWithDebInfo -DVCPKG_TARGET_TRIPLET=%ARCH%-windows-static -DGAMEDIR=%GAMEDIR% -DBUILD_GAME_LAUNCHER=OFF -DENABLE_PHYSX=ON -DBUILD_UTILS=OFF -DTF_TEST_BUILD=%TESTFLAG% -DCMAKE_INSTALL_PREFIX="%ROOT%\dist\%ARCH%" || exit /b 2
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
rem P15by.1: tf_ test maps are test-build only: the real game moves them out of the install, the test game installs them from the store.
call "%~dp0install-test-maps.bat" %ARCH% %KIND% || exit /b 4
rem The real game is self-contained: the Half-Life data goes into dist\<arch>\valve and TacticalForce.bat starts it (install-valve-data.bat).
if /i "%KIND%"=="game" call "%~dp0install-valve-data.bat" %ARCH% || exit /b 4
rem P14e: record which kind is installed (run.bat prints it, TF_EXPECT_KIND checks it).
if not exist "%DST%\bin" mkdir "%DST%\bin"
<nul set /p "=%KIND%" > "%DST%\bin\BUILD_KIND.txt"
echo build-game: kind=%KIND%
echo GAME %ARCH% OK
exit /b 0

:deferred
echo x86 is deferred: PrimeXT x86 has an intermittent startup hang (investigation P1 F3b). Use x64.
exit /b 1

:usage
echo usage: %~nx0 [x64] [game^|test]   (or env TF_BUILD_KIND=game^|test)
exit /b 1

:nosubmodule
echo game\primext or its nested submodules are missing. Run: git submodule update --init --recursive
exit /b 5
