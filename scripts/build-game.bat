@echo off
rem Build the Tactical Force game DLLs (game\hlsdk-portable) into dist\<arch>\tactical-force
rem and copy the mod content from content\tactical-force.
rem Usage: scripts\build-game.bat x86^|x64
setlocal
set ARCH=%1
if "%ARCH%"=="" set ARCH=x86
if not "%ARCH%"=="x86" if not "%ARCH%"=="x64" (echo usage: %~nx0 x86^|x64 & exit /b 1)
for %%I in ("%~dp0..") do set ROOT=%%~fI
set GAMEDIR=tactical-force
set VCVARS=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build
set EXTRA=
if "%ARCH%"=="x86" call "%VCVARS%\vcvars32.bat" >nul || exit /b 1
if "%ARCH%"=="x64" call "%VCVARS%\vcvars64.bat" >nul || exit /b 1
if "%ARCH%"=="x64" set EXTRA=-D64BIT=ON

cd /d "%ROOT%\game\hlsdk-portable" || exit /b 1
cmake -G Ninja -DCMAKE_BUILD_TYPE=Release -B build\%ARCH% -S . -DCMAKE_INSTALL_PREFIX="%ROOT%\dist\%ARCH%" -DGAMEDIR=%GAMEDIR% %EXTRA% || exit /b 2
cmake --build build\%ARCH% --target install || exit /b 3
xcopy /e /i /y /q "%ROOT%\content\%GAMEDIR%" "%ROOT%\dist\%ARCH%\%GAMEDIR%" >nul || exit /b 4
echo GAME %ARCH% OK
