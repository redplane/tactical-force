@echo off
rem Import the third-party / Valve-derived dev assets (HK USP, Colt Python, test map fy_dust_c11) into a dev install. Nothing here is committed.
rem Usage: scripts\import-dev-assets.bat [x64]
rem Reads (read-only) from your own copies, writes ONLY under dist\<arch>\tactical-force\, renaming to the weapon-code convention
rem (models\weapons\<code>\{v,p,w}_<code>.mdl, sound\weapons\<code>\<code>.wav, ...). Each file is copied only if its SHA-256 matches
rem the pinned value below. It never writes to, renames in or deletes from the source folders and runs nothing from them.
rem Rule: no two rows may have the same destination (a later row would silently overwrite the earlier file).
rem Env (all optional):
rem   TF_USP_ADDON_DIR  the addon's czero_addon folder (the unsilenced version). Default: %USERPROFILE%\Downloads\01_usp_compact\czero_addon
rem   TF_COLT_ADDON_DIR the Colt Python download's cstrike folder. Default: %USERPROFILE%\Downloads\colt_python_-_updated_2\Colt Python .357\cstrike
rem   CS_ROOT           a Counter-Strike install (its cstrike folder is read). Default: C:\Games\Counter-Strike Half-Life Edition
rem   HL_ROOT           the Half-Life install (its valve\models is read for the ammo model; falls back to %CS_ROOT%\valve\models). Default: D:\Games
rem   TF_MAP_FY_DUST_DIR the folder holding the downloaded fy_dust_c11.bsp. Default: %USERPROFILE%\Downloads\fy_dust_c11
rem Exit codes: 0 all 36 files copied; 1 usage; 6 a file had a hash mismatch (skipped); 7 a source file is missing (skipped).
setlocal EnableDelayedExpansion
set ARCH=%1
if "%ARCH%"=="" set ARCH=x64
if /i "%ARCH%"=="x86" (echo x86 is deferred: use x64. & exit /b 1)
if /i not "%ARCH%"=="x64" (echo usage: %~nx0 [x64] & exit /b 1)
for %%I in ("%~dp0..") do set ROOT=%%~fI
set DST=%ROOT%\dist\%ARCH%\tactical-force
if "%TF_USP_ADDON_DIR%"=="" set TF_USP_ADDON_DIR=%USERPROFILE%\Downloads\01_usp_compact\czero_addon
if "%TF_COLT_ADDON_DIR%"=="" set TF_COLT_ADDON_DIR=%USERPROFILE%\Downloads\colt_python_-_updated_2\Colt Python .357\cstrike
if "%TF_MAP_FY_DUST_DIR%"=="" set TF_MAP_FY_DUST_DIR=%USERPROFILE%\Downloads\fy_dust_c11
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

rem ---- Colt Python (P11i). The download is a CS Desert Eagle reskin; the files are renamed to the weapon-code convention.
set C=%TF_COLT_ADDON_DIR%
set HLV=%HL_ROOT%\valve
if not exist "%HLV%\models\w_357ammobox.mdl" set HLV=%CS_ROOT%\valve
call :row "%C%\models\v_deagle.mdl" "models\weapons\colt-python\v_colt-python.mdl" c8d3bc1583b99d2012a0c57d3de763e3218c050c2fc7389b254f6cc4169732b1
call :row "%C%\models\p_deagle.mdl" "models\weapons\colt-python\p_colt-python.mdl" b41bae4f3ed616f13b6eccc829a4defb6ba7c960809b970592a596542f859d00
call :row "%C%\models\w_deagle.mdl" "models\weapons\colt-python\w_colt-python.mdl" de63c437c3c68d1cfa609904feb7a3759c73f4e51371d274c080532a13777e98
rem the two fire sounds (the event picks one at random); in this download the two files are byte-identical
call :row "%C%\sound\weapons\deagle-1.wav" "sound\weapons\colt-python\colt-python.wav" 43f6c57f694fd332c4e83da11d40f9201ab0cdaf794b8a74ace3e4ac9bead1f7
call :row "%C%\sound\weapons\deagle-2.wav" "sound\weapons\colt-python\fire2_colt-python.wav" 43f6c57f694fd332c4e83da11d40f9201ab0cdaf794b8a74ace3e4ac9bead1f7
rem the two sounds the v_ model plays itself, from this baked path (kept under their original names)
call :row "%C%\sound\weapons\bull_draw.wav" "sound\weapons\bull_draw.wav" d282b1667abd7918278e6aa4668a3060541786d7072f1efc5985e47e8a2c36e0
call :row "%C%\sound\weapons\bull_reload.wav" "sound\weapons\bull_reload.wav" 6456657f98eca2ac32add6e3f38ce4671de46d78ed0b706355ac981d3e263635
call :row "%CS%\sound\weapons\dryfire_pistol.wav" "sound\weapons\colt-python\dryfire_colt-python.wav" 343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d
rem Counter-Strike HUD sheets (Desert Eagle selection icons)
call :row "%CS%\sprites\640hud10.spr" "sprites\weapons\colt-python\select_colt-python.spr" 65c570f7c51618557569f4f11624744ae83cd9230fb7c80d229da2f81c55b843
call :row "%CS%\sprites\640hud11.spr" "sprites\weapons\colt-python\select-active_colt-python.spr" c37897eea6139c7ee0ae98fe064fb689d34c0eb2a9c42baf8aeb6d5710f2ebc7
rem Half-Life: the .357 icon sheet and the .357 ammo box pair (P11k must keep these three files)
call :row "%HLV%\sprites\640hud7.spr" "sprites\ammo\357mag\hud_357mag.spr" eb71320c50499a45566d24e36c322183b1888c557cb363d03371b2f9e6448d18
call :row "%HLV%\models\w_357ammobox.mdl" "models\ammo\357mag\w_357mag.mdl" 6e6d8fa5e868d9bdf740d6aa39d58c495661ecedabc519522e60d2abcc58de63
call :row "%HLV%\models\w_357ammoboxt.mdl" "models\ammo\357mag\w_357magT.mdl" f8a950e28d16fa920fd0071374f7ba5322a0d6a4ddb2f7f358ed5e8c652426c3
rem ---- Test map fy_dust_c11 (P11n). Original names kept: the skyname and wad keys of the map require them. cstrike.wad and the author .log note are not imported.
call :row "%TF_MAP_FY_DUST_DIR%\fy_dust_c11.bsp" "maps\fy_dust_c11.bsp" fe851c5ce394084cb30449a6bbc8aa2740db1a2d8d26fc66bc8d0b5fe66998ab
call :row "%CS%\cs_dust.wad" "cs_dust.wad" f6f5b83318d5445a0c44b1c783dfcb04dba568e5670c9271cf1f93071787fa19
call :row "%CS%\gfx\env\bluebk.tga" "gfx\env\bluebk.tga" 7010077572958f1dde891e9bc610b871ecaee03a61091efe7f76ea1b96403542
call :row "%CS%\gfx\env\bluedn.tga" "gfx\env\bluedn.tga" 7ff8e3cefd6533b519f54647109b406cadb39488dfbd2ba0761223cb7eb15014
call :row "%CS%\gfx\env\blueft.tga" "gfx\env\blueft.tga" 28dcfda74548cd8483c74f0c1c89ebd0bdff71c90910d92f44a8ef8a80d7107e
call :row "%CS%\gfx\env\bluelf.tga" "gfx\env\bluelf.tga" bebcbb243a31a4be1165c7279f2de6c0271c20d448a5f8bad8d9178f04ebd20c
call :row "%CS%\gfx\env\bluert.tga" "gfx\env\bluert.tga" 65011f382aba0b59a926bae42de4e287b84c7e015033bcd3e06e28a54681861a
call :row "%CS%\gfx\env\blueup.tga" "gfx\env\blueup.tga" 7feade919622dca601b48cf9f4ae22f22f17c8cbd5c3ab4784c56c98741a7c58

echo import-dev-assets: %COPIED% of 36 files copied to %DST%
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
