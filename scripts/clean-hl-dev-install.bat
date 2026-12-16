@echo off
rem Tactical Force P11k/P11l: list, quarantine and restore the Half-Life assets the mod no longer uses (a minimal valve folder).
rem Usage: scripts\clean-hl-dev-install.bat [--list [group]]              (default; changes nothing; a group lists only that group, P15by.1)
rem        scripts\clean-hl-dev-install.bat --apply [group]               (MOVES the listed files; needs TF_CLEAN_CONFIRM; with a group it moves only
rem                                                                         that group and needs the token printed by "--list <group>")
rem        scripts\clean-hl-dev-install.bat --restore <manifest>          (puts every file of that manifest back)
rem        scripts\clean-hl-dev-install.bat --restore-group <group>       (brings one group back from every manifest, marks it kept)
rem        scripts\clean-hl-dev-install.bat --unkeep-group <group>        (clears the kept mark: the next --list proposes it again)
rem Groups: weapons, grenades, items, npcs, voice, world, retired (P15by.1: de_crossfire and its overview files; --list retired, --apply retired). Bringing npcs, items, grenades or voice back also needs the game setting:
rem   scripts\run.bat x64 +tf_hl_allow npcs +map <map>      (restore the files first)
rem Nothing is ever deleted: files are moved to the quarantine with a manifest. Emptying the quarantine is the human's own step.
rem --apply only runs after the human has read the --list output and set TF_CLEAN_CONFIRM to the "confirm token" printed at its end.
rem Any change in the install, the code or the kept groups changes the token, so a stale confirmation is refused.
rem Env (all optional unless noted):
rem   HL_ROOT               the Half-Life install to clean (its valve folder). Default D:\Games
rem   PYTHON                Python 3. Default %LOCALAPPDATA%\Programs\Python\Python314\python.exe
rem   TF_HL_QUARANTINE_DIR  where moved files go. Default %ROOT%\.tools\hl-quarantine (must not be inside HL_ROOT)
rem   TF_CLEAN_CONFIRM      the confirmation token (required for --apply only)
rem Exit codes: 0 ok; 1 usage or unknown group; 5 Python or HL_ROOT missing; 6 scope inconsistent (dead code not filtered);
rem             8 --apply without a matching confirm token; 9 a move or restore failed.
setlocal
for %%I in ("%~dp0..") do set ROOT=%%~fI
if "%HL_ROOT%"=="" set HL_ROOT=D:\Games
if "%PYTHON%"=="" set PYTHON=%LOCALAPPDATA%\Programs\Python\Python314\python.exe
if "%TF_HL_QUARANTINE_DIR%"=="" set TF_HL_QUARANTINE_DIR=%ROOT%\.tools\hl-quarantine

set MODE=%~1
if "%MODE%"=="" set MODE=--list
set ONLY=
if not "%~2"=="" if /i "%MODE%"=="--list" set ONLY=--only-group "%~2"
if not "%~2"=="" if /i "%MODE%"=="--apply" set ONLY=--only-group "%~2"
set TOOL="%ROOT%\scripts\assets\hl_unused_assets.py"
set RULES="%ROOT%\scripts\assets\hl-asset-scope.txt"
if /i "%MODE%"=="--restore" goto restore
if /i "%MODE%"=="--restore-group" goto group
if /i "%MODE%"=="--unkeep-group" goto group
if /i "%MODE%"=="--list" goto prepare
if /i "%MODE%"=="--apply" goto prepare
echo usage: %~nx0 [--list [group] ^| --apply [group] ^| --restore ^<manifest^> ^| --restore-group ^<group^> ^| --unkeep-group ^<group^>] & exit /b 1

:prepare
"%PYTHON%" --version >nul 2>&1 || (echo Python 3 not found: set PYTHON & exit /b 5)
if not exist "%HL_ROOT%\valve\liblist.gam" (echo Half-Life not found in "%HL_ROOT%\valve". Set HL_ROOT. & exit /b 5)
set COMMON=--hl-root "%HL_ROOT%" --tf-dir "%ROOT%\dist\x64\tactical-force" --fork "%ROOT%\game\primext" --import-script "%ROOT%\scripts\import-dev-assets.bat" --rules %RULES% --kept-groups "%TF_HL_QUARANTINE_DIR%\kept-groups.txt" --filter-header "%ROOT%\game\primext\game_shared\weapons\tf_map_filter.h"
if /i "%MODE%"=="--apply" goto apply
"%PYTHON%" -I %TOOL% %COMMON% %ONLY% --list
exit /b %ERRORLEVEL%

:apply
"%PYTHON%" -I %TOOL% %COMMON% %ONLY% --apply --quarantine "%TF_HL_QUARANTINE_DIR%" --confirm "%TF_CLEAN_CONFIRM%"
exit /b %ERRORLEVEL%

:restore
if "%~2"=="" (echo usage: %~nx0 --restore ^<manifest^> & exit /b 1)
"%PYTHON%" --version >nul 2>&1 || (echo Python 3 not found: set PYTHON & exit /b 5)
"%PYTHON%" -I %TOOL% --restore "%~2"
exit /b %ERRORLEVEL%

:group
if "%~2"=="" (echo usage: %~nx0 %MODE% ^<group^> & exit /b 1)
"%PYTHON%" --version >nul 2>&1 || (echo Python 3 not found: set PYTHON & exit /b 5)
"%PYTHON%" -I %TOOL% --rules %RULES% --quarantine "%TF_HL_QUARANTINE_DIR%" %MODE% "%~2"
exit /b %ERRORLEVEL%
