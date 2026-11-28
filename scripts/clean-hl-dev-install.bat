@echo off
rem Tactical Force P11k: list, quarantine and restore the Half-Life weapon/ammo/HEV files the mod no longer uses.
rem Usage: scripts\clean-hl-dev-install.bat [--list]                      (default; changes nothing)
rem        scripts\clean-hl-dev-install.bat --apply                       (MOVES the listed files; needs TF_CLEAN_CONFIRM)
rem        scripts\clean-hl-dev-install.bat --restore <manifest>          (puts every moved file back)
rem Nothing is ever deleted: files are moved to the quarantine with a manifest. Emptying the quarantine is the human's own step.
rem --apply only runs after the human has read the --list output and set TF_CLEAN_CONFIRM to the "confirm token" printed at its end.
rem Any change in the install or the code changes the token, so a stale confirmation is refused.
rem Env (all optional unless noted):
rem   HL_ROOT               the Half-Life install to clean (its valve folder). Default D:\Games
rem   PYTHON                Python 3. Default %LOCALAPPDATA%\Programs\Python\Python314\python.exe
rem   TF_HL_QUARANTINE_DIR  where moved files go. Default %ROOT%\.tools\hl-quarantine (must not be inside HL_ROOT)
rem   TF_CLEAN_CONFIRM      the confirmation token (required for --apply only)
rem Exit codes: 0 ok; 1 usage; 5 Python or HL_ROOT missing; 8 --apply without a matching confirm token; 9 a move or restore failed.
setlocal
for %%I in ("%~dp0..") do set ROOT=%%~fI
if "%HL_ROOT%"=="" set HL_ROOT=D:\Games
if "%PYTHON%"=="" set PYTHON=%LOCALAPPDATA%\Programs\Python\Python314\python.exe
if "%TF_HL_QUARANTINE_DIR%"=="" set TF_HL_QUARANTINE_DIR=%ROOT%\.tools\hl-quarantine

set MODE=%~1
if "%MODE%"=="" set MODE=--list
if /i "%MODE%"=="--restore" goto restore
if /i "%MODE%"=="--list" goto prepare
if /i "%MODE%"=="--apply" goto prepare
echo usage: %~nx0 [--list ^| --apply ^| --restore ^<manifest^>] & exit /b 1

:prepare
"%PYTHON%" --version >nul 2>&1 || (echo Python 3 not found: set PYTHON & exit /b 5)
if not exist "%HL_ROOT%\valve\liblist.gam" (echo Half-Life not found in "%HL_ROOT%\valve". Set HL_ROOT. & exit /b 5)
set COMMON=--hl-root "%HL_ROOT%" --tf-dir "%ROOT%\dist\x64\tactical-force" --fork "%ROOT%\game\primext" --import-script "%ROOT%\scripts\import-dev-assets.bat" --rules "%ROOT%\scripts\assets\hl-asset-scope.txt"
if /i "%MODE%"=="--apply" goto apply
"%PYTHON%" -I "%ROOT%\scripts\assets\hl_unused_assets.py" %COMMON% --list
exit /b %ERRORLEVEL%

:apply
"%PYTHON%" -I "%ROOT%\scripts\assets\hl_unused_assets.py" %COMMON% --apply --quarantine "%TF_HL_QUARANTINE_DIR%" --confirm "%TF_CLEAN_CONFIRM%"
exit /b %ERRORLEVEL%

:restore
if "%~2"=="" (echo usage: %~nx0 --restore ^<manifest^> & exit /b 1)
"%PYTHON%" --version >nul 2>&1 || (echo Python 3 not found: set PYTHON & exit /b 5)
"%PYTHON%" -I "%ROOT%\scripts\assets\hl_unused_assets.py" --restore "%~2"
exit /b %ERRORLEVEL%
