@echo off
rem Stage (or remove) the placeholder models of the P13n model-index smoke (dev only; dist is git-ignored, nothing is committed).
rem Usage: scripts\dev-model-pad.bat <N> [source.mdl]
rem   N > 0  copy one small studio model to dist\x64\tactical-force\models\tfpad\0000.mdl .. <N-1>.mdl (4 digits, N up to 3300).
rem          The server cvar tf_dev_model_pad N (TF_DEV_TESTS builds) precaches them before the weapons, so every weapon
rem          model gets an index above N and the network fields wider than 10 bits are exercised.
rem   N = 0  delete dist\x64\tactical-force\models\tfpad (only that folder).
rem   source default: dist\x64\tactical-force\models\ammo\12gauge\shell_12gauge.mdl (a dev asset, a few KB).
rem Run the game with: scripts\run.bat x64 +developer 2 +tf_netmodel_debug 1 +tf_dev_model_pad <N> +map <map>
rem Exit codes: 0 ok, 1 usage, 5 dist or source model missing.
setlocal enabledelayedexpansion
for %%I in ("%~dp0..") do set ROOT=%%~fI
set MODELS=%ROOT%\dist\x64\tactical-force\models
set PAD=%MODELS%\tfpad
set N=%~1
if "%N%"=="" goto usage
set /a COUNT=%N% 2>nul
if not "%COUNT%"=="%N%" goto usage
if %COUNT% lss 0 goto usage
if %COUNT% gtr 3300 goto usage
if not exist "%ROOT%\dist\x64\tactical-force" (echo dist\x64\tactical-force not found: run scripts\build-game.bat & exit /b 5)
if %COUNT% equ 0 (
  if exist "%PAD%" rmdir /s /q "%PAD%"
  echo PAD removed
  exit /b 0
)
set SRC=%~2
if "%SRC%"=="" set SRC=%MODELS%\ammo\12gauge\shell_12gauge.mdl
if not exist "%SRC%" (echo source model not found: %SRC% & exit /b 5)
if not exist "%PAD%" mkdir "%PAD%"
set /a LAST=%COUNT%-1
for /l %%i in (0,1,%LAST%) do (
  set /a V=10000+%%i
  copy /y "%SRC%" "%PAD%\!V:~1!.mdl" >nul
)
echo PAD %COUNT% models staged in %PAD%
echo run with: +tf_dev_model_pad %COUNT%
exit /b 0

:usage
echo usage: %~nx0 ^<N 0..3300^> [source.mdl]
exit /b 1
