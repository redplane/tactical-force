@echo off
rem Import the third-party / Valve-derived dev assets of the HK USP into a dev install. Nothing here is committed.
rem Usage: scripts\import-dev-assets.bat [x64]
rem Reads (read-only) from your own copies, writes ONLY under dist\<arch>\tactical-force\, renaming to the weapon-code convention
rem (models\weapons\<code>\{v,p,w}_<code>.mdl, sound\weapons\<code>\<code>.wav, ...). Each file is copied only if its SHA-256 matches
rem the pinned value below. It never writes to, renames in or deletes from the source folders and runs nothing from them.
rem Env (all optional):
rem   TF_USP_ADDON_DIR  the addon's czero_addon folder (the unsilenced version). Default: %USERPROFILE%\Downloads\01_usp_compact\czero_addon
rem   CS_ROOT           a Counter-Strike install (its cstrike folder is read). Default: C:\Games\Counter-Strike Half-Life Edition
rem   HL_ROOT           the Half-Life install (its valve\models is read for the ammo model; falls back to %CS_ROOT%\valve\models). Default: D:\Games
rem Exit codes: 0 all 15 files copied; 1 usage; 6 a file had a hash mismatch (skipped); 7 a source file is missing (skipped).
setlocal EnableDelayedExpansion
set ARCH=%1
if "%ARCH%"=="" set ARCH=x64
if /i "%ARCH%"=="x86" (echo x86 is deferred: use x64. & exit /b 1)
if /i not "%ARCH%"=="x64" (echo usage: %~nx0 [x64] & exit /b 1)
for %%I in ("%~dp0..") do set ROOT=%%~fI
set DST=%ROOT%\dist\%ARCH%\tactical-force
if "%TF_USP_ADDON_DIR%"=="" set TF_USP_ADDON_DIR=%USERPROFILE%\Downloads\01_usp_compact\czero_addon
if "%CS_ROOT%"=="" set CS_ROOT=C:\Games\Counter-Strike Half-Life Edition
if "%HL_ROOT%"=="" set HL_ROOT=D:\Games

set COPIED=0
set MISMATCH=0
set MISSING=0
set A=%TF_USP_ADDON_DIR%
set U=%A%\Sound\Weapons\CustomOffensive\usp_compact
set CS=%CS_ROOT%\cstrike
set AMMO=%HL_ROOT%\valve\models
if not exist "%AMMO%\w_9mmclip.mdl" set AMMO=%CS_ROOT%\valve\models

call :row "%A%\Models\v_p228.mdl" "models\weapons\hk-usp\v_hk-usp.mdl" e6733ec53ed5e5ff1c7d926ffabaab783e867295c72a7782d1149a00895b8f68
call :row "%A%\Models\p_p228.mdl" "models\weapons\hk-usp\p_hk-usp.mdl" 17860df959a08b88d23ab5f7453214a8b0e5ec9c35b4b9c69e6b51f781186a13
call :row "%A%\Models\w_p228.mdl" "models\weapons\hk-usp\w_hk-usp.mdl" a91164faf458d2b57ae787b0b6a8e8ad82ff4b8eaa47cb61cb77826f7de5d476
rem the five sounds are played by the addon model itself, from this baked path
call :row "%U%\clipin.wav" "sound\weapons\CustomOffensive\usp_compact\clipin.wav" 1ac308714470746ccaee9010701c4f9dddfc3466d34498c3b5779dc83e48b732
call :row "%U%\clipout.wav" "sound\weapons\CustomOffensive\usp_compact\clipout.wav" 867bca580935fe1f66e785a70c7ae94471dbfef07b79db20148234f7585eca67
call :row "%U%\draw.wav" "sound\weapons\CustomOffensive\usp_compact\draw.wav" 1c275ebae5b11433df78cbbaedf5c4b274bb0a66be4261395317b2ec67c6ab0a
call :row "%U%\slideback.wav" "sound\weapons\CustomOffensive\usp_compact\slideback.wav" 138a1df61ea10625ec0657c8d620a0294c61172fa939cd19ecaa306fd4f9e3fa
call :row "%U%\sliderelease.wav" "sound\weapons\CustomOffensive\usp_compact\sliderelease.wav" 664ba8a12e2994f13ff0c00fef0208feb87811338195e83f013b0c0c7f7de01d
rem Counter-Strike: the unsilenced USP fire sound (OQ-P2) and the pistol dry-fire click
call :row "%CS%\sound\weapons\usp_unsil-1.wav" "sound\weapons\hk-usp\hk-usp.wav" c749fc16506ab7ccc14440a684950d294bd8b5600b177c0e38d045bf9359b1a8
call :row "%CS%\sound\weapons\dryfire_pistol.wav" "sound\weapons\hk-usp\dryfire_hk-usp.wav" 343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d
rem Counter-Strike HUD sprites (cstrike\sprites, NOT valve\sprites: those differ)
call :row "%CS%\sprites\640hud1.spr" "sprites\weapons\hk-usp\select_hk-usp.spr" 1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed
call :row "%CS%\sprites\640hud4.spr" "sprites\weapons\hk-usp\select-active_hk-usp.spr" 17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d
call :row "%CS%\sprites\640hud7.spr" "sprites\ammo\45acp\hud_45acp.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
rem The clip model pair: CS uses the Half-Life w_9mmclip for its .45 pickup. The pair is renamed together (the engine appends T.mdl).
call :row "%AMMO%\w_9mmclip.mdl" "models\ammo\45acp\w_45acp.mdl" 2afde7ef1e3d987d203f517715dedc482768cc666c964a617990326734ee00e1
call :row "%AMMO%\w_9mmclipt.mdl" "models\ammo\45acp\w_45acpT.mdl" 18ce87d7f1e23f69f479a99a2e5c49ee5ea95e2712ade3b4c6496fbc172bae3d

echo import-dev-assets: %COPIED% of 15 files copied to %DST%
if %MISSING% neq 0 exit /b 7
if %MISMATCH% neq 0 exit /b 6
exit /b 0

:row
rem %1 = source file, %2 = destination under %DST%, %3 = pinned SHA-256
if not exist %1 (
  echo MISSING source: %~1
  set MISSING=1
  exit /b 0
)
set H=
for /f "skip=1 tokens=* delims=" %%H in ('certutil -hashfile %1 SHA256 ^| findstr /v "CertUtil"') do if not defined H set H=%%H
set H=!H: =!
if /i not "!H!"=="%~3" (
  echo HASH MISMATCH, skipped: %~1
  set MISMATCH=1
  exit /b 0
)
set "T=%DST%\%~2"
for %%D in ("!T!") do set "DDIR=%%~dpD"
if not exist "!DDIR!" mkdir "!DDIR!"
copy /y %1 "!T!" >nul || (echo COPY FAILED: %~2 & set MISSING=1 & exit /b 0)
set /a COPIED+=1
exit /b 0
