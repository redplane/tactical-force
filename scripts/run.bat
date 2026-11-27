@echo off
rem Launch Tactical Force.
rem Usage: scripts\run.bat [x86^|x64] [extra engine args, e.g. +map c1a0]
rem Half-Life data is read (read-only) from %HL_ROOT%\valve; default HL_ROOT is D:\Games.
setlocal
rem Resolve paths BEFORE any shift: shift also moves %0.
for %%I in ("%~dp0..") do set ROOT=%%~fI
if "%HL_ROOT%"=="" set HL_ROOT=D:\Games

set ARCH=x86
if /i "%~1"=="x86" (set ARCH=x86& shift)
if /i "%~1"=="x64" (set ARCH=x64& shift)

if not exist "%HL_ROOT%\valve\liblist.gam" (echo Half-Life data not found in "%HL_ROOT%\valve". Set HL_ROOT. & exit /b 1)
if not exist "%ROOT%\dist\%ARCH%\xash3d.exe" (echo Engine not built: run scripts\build-engine.bat %ARCH% & exit /b 1)

set ARGS=
:collect
if "%~1"=="" goto launch
set ARGS=%ARGS% %1
shift
goto collect

:launch
cd /d "%ROOT%\dist\%ARCH%" || exit /b 1
start "" xash3d.exe -rodir "%HL_ROOT%" -game tactical-force -dev 2 -console -windowed%ARGS%
