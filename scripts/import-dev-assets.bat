@echo off
rem Import the third-party / Valve-derived dev assets (HK USP, Colt Python, Glock 18, Beretta M9, P228, SG 552, AK-47, MAC-10, TMP, Desert Eagle, Galil, UMP-45, Five-seveN, Serbu Super-Shorty, C4, AWP, M3, FAMAS G2, AUG A3, AR-10, HK MP7, FN P90, Dragunov, Scout, the CS player model, test maps fy_dust_c11, de_dust2_cz and as_oilrig with their SyPB waypoint files, the CZ VIP player model, the CSDM spawn point files maps\*.spawns.cfg: de_dust2_cz's pinned, the others a bulk copy) into a dev install. Nothing here is committed.
rem Usage: scripts\import-dev-assets.bat [x64]
rem Reads (read-only) from your own copies, writes ONLY under dist\<arch>\tactical-force\, renaming to the weapon-code convention
rem (models\weapons\<code>\{v,p}_<code>.mdl, sound\weapons\<code>\<code>.wav, ...). Each file is copied only if its SHA-256 matches
rem the pinned value below. It never writes to, renames in or deletes from the source folders and runs nothing from them.
rem Rule: no two rows may have the same destination (a later row would silently overwrite the earlier file).
rem Env (all optional):
rem   TF_USP_ADDON_DIR  the addon's czero_addon folder (the unsilenced version). Default: %USERPROFILE%\Downloads\01_usp_compact\czero_addon
rem   TF_COLT_ADDON_DIR the Colt Python download's cstrike folder. Default: %USERPROFILE%\Downloads\colt_python_-_updated_2\Colt Python .357\cstrike
rem   TF_AWP_ADDON_DIR  the AWP download folder (holds models and sound subfolders). Default: %USERPROFILE%\Downloads\cso2_awp_on_unkn0wn_animation
rem   TF_M3_ADDON_DIR   the M3 download folder (holds v_m3.mdl, p_m3.mdl and the sounds subfolder). Default: %USERPROFILE%\Downloads\benelli_super_90
rem   TF_SCOPE_ADDON_DIR the high resolution scopes pack, its 1main\sprites folder (scope_awp.spr). Default: %USERPROFILE%\Downloads\high_resolution_scopes_f1905\High resolution scopes\1main\sprites
rem   CS_ROOT           a Counter-Strike install (its cstrike folder is read). Default: C:\Games\Counter-Strike Half-Life Edition
rem   TF_CZ_ROOT        a Condition Zero install (its cstrike folder holds maps\as_oilrig.bsp, tswad.wad, gfx\env\blue*.tga, models\orange.mdl, models\orangeT.mdl and models\player\vip\vip.mdl; P15ba.1). Default: C:\Games\Counter-Strike Condition Zero
rem   HL_ROOT           the Half-Life install (its valve\models is read for the ammo model; falls back to %CS_ROOT%\valve\models). Default: D:\Games
rem   TF_HOSTAGE_EP1_DIR the folder of the Half-Life 2 EP1 hostage models (hostageA.mdl, hostageC.mdl; P15cq.2; read as data only). Default: %USERPROFILE%\Downloads\hostages_ep1_ca\hostages
rem   TF_HOSTAGE_CSO_DIR the folder of the CSO hostage models (hostageA.mdl mechanic, hostageB.mdl salesman; P15cq.2; read as data only). Default: %USERPROFILE%\Downloads\cso_hostages_cz\models
rem   TF_HOSTAGE_SOUND_DIR the CS RED cstrike\sound\hostage folder (holds the hwavect, hseenbyct, hseenbyt, hpain, hdie, hflash, hgrenade, huse, hunuse, hrescued, hseezone, hretreat sub-folders of .wav files; the .ztmp twins are never copied; P15cm.2; read as data only). Default: %USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\sound\hostage
rem   TF_FIREMODE_SOUND_DIR the folder holding Hecate_boltup.wav (the switch_fire_mode click, P12o). Default: %USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\sound
rem   TF_FAMAS_ADDON_DIR the FAMAS G2 download folder (holds v_famas.mdl, p_famas.mdl and the sound subfolder). Default: %USERPROFILE%\Downloads\famasrel
rem   TF_AUGA3_SOUND_DIR  the AUG A3 download's sound\weapons\aug folder (holds aug-1.wav and the six aug_*.wav; P15ca.1, replaces TF_AUGA1_SOUND_DIR; read as data only). Default: %USERPROFILE%\Downloads\csgo_aug\GO_AUG\cstrike\sound\weapons\aug
rem   TF_AR10_ADDON_DIR the AR-10 Ultra Pack's cstrike folder (holds models and sound\weapons). Default: %USERPROFILE%\Downloads\ar_-10_ultra_pack\AR -10 Ultra Pack\cstrike
rem   TF_MP7_ADDON_DIR  the HK MP7 download's folder (holds models and sound). Default: %USERPROFILE%\Downloads\cz_mp5_darkelfas_navy_seal_tactica\[CZ MP5] DarkElfa's Navy Seal Tactical HK MP-7 PDW
rem   TF_P90_ADDON_DIR  the FN P90 download folder (holds models and sound\weapons). Default: %USERPROFILE%\Downloads\short_fuse_s_p90_on_iiopn_anims
rem   TF_XM1014_ADDON_DIR the XM1014 download folder (holds models and sound\weapons). Default: %USERPROFILE%\Downloads\xm1014_iiopn_xaxaxaxa
rem   TF_GLOCK18_SOUND_DIR the CSO2 Glock download's sound\weapons\glock folder (holds glock18-1.wav, glock_magout.wav, glock_magin.wav, glock_maghit.wav, glock_sliderelease.wav; P15bw.1, replaces the Glock 17 download; read as data only). Default: %USERPROFILE%\Downloads\cso2_glock_v1\sound\weapons\glock
rem   TF_BERETTAM9_SOUND_DIR the Glock sound download folder sound\weapons\glock folder, used for the Beretta M9 (holds glock18-1.wav, magin.wav, magout.wav, slideback.wav, slideforward.wav, sliderelease.wav; P15ca.8; read as data only). Default: %USERPROFILE%\Downloads\335_glock_2\sound\weapons\glock
rem   TF_AK47_ADDON_DIR   the AK-47 download's Avto_Kalash_47 folder (holds models\v_ak47.mdl and p_ak47.mdl; the pack has no sounds, those come from CS_ROOT). Default: %USERPROFILE%\Downloads\avto_kalash_47\Avto_Kalash_47
rem   TF_MAC10_ADDON_DIR  the MAC-10 download's normal-sling\V_models folder (holds 1_CSCZ\czero_addon\models and SOUNDS\czero_addon\sound\weapons). Default: %USERPROFILE%\Downloads\m10new2\normal-sling\V_models
rem   TF_C4_ADDON_DIR   the C4 download folder "this_cannot_be_god_until_you_relea" (holds "original drop" with v_c4.mdl and p_c4.mdl, and sounder with c4_click.wav; P15d). Default: %USERPROFILE%\Downloads\this_cannot_be_god_until_you_relea
rem   TF_SVD_SOUND_DIR the "svd_40923" download's SVD\sound\weapons\svd folder (cloth.wav, clipout.wav, cliptap.wav, clipin1.wav, back.wav, forward.wav; P15df.3, the new Dragunov model's six sounds). Default: %USERPROFILE%\Downloads\svd_40923 (1)\SVD\sound\weapons\svd
rem   TF_DRAGUNOV_ADDON_DIR the Dragunov download's DRAGUNOV folder (holds Model-1, Sounds). Default: %USERPROFILE%\Downloads\_3860-\DRAGUNOV
rem   TF_MP7_SOUND_DIR  the Counter Strike RED cstrike\sound\weapons\TFM_WPN folder (holds MP7-1.wav, the MP7 fire sound, P13f). Default: %USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\sound\weapons\TFM_WPN
rem   TF_PLAYER_MODEL_DIR the folder holding terror.mdl (the Counter-Strike player model, P12z). Default: %USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\models\player\terror
rem   TF_PLAYER_MODEL_SAS_DIR the folder holding sas.mdl (the Counter-Strike Special Force player model, P15c; sasT.mdl is not needed: sas.mdl holds its 4 textures). Default: %USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\models\player\sas
rem   TF_TFM_TGA_DIR   the Counter Strike RED cstrike\TFM_TGA folder (holds MISSION_MESSAGE\MISSION_SUCCESS.tga and MISSION_FAILED.tga, the mission-result images, P15h; P15g's bomb notification images are there too; KILL_MARK\NORMAL holds the 16 kill mark images, P15ca.6). Default: %USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\TFM_TGA
rem   TF_MAP_FY_DUST_DIR the folder holding the downloaded fy_dust_c11.bsp. Default: %USERPROFILE%\Downloads\fy_dust_c11
rem   TF_MAP_DUST2CZ_DIR the Counter Strike RED cstrike folder holding maps\de_dust2_cz.bsp, the WADs, gfx\env and models\props (P14a). Default: %USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike
rem   TF_CSDM_SPAWNS_DIR the CSDM 2.1.2 download's addons\amxmodx\configs\csdm folder holding <map>.spawns.cfg files (P15bk.1). Default: %USERPROFILE%\Downloads\csdm-2.1.2\addons\amxmodx\configs\csdm
rem   TF_NAV_WAYPOINT_DIR the folder holding downloaded SyPB .pwf waypoint files (de_dust2_cz.pwf, P14a; as_oilrig.pwf, P15ba.1). Default: %USERPROFILE%\Downloads
rem   TF_SYPB_WAYPOINT_DIR the folder holding the downloaded SyPB .pwf files of the CZ maps (P15by.1; one command downloads them: python -I scripts\assets\cz_maps.py fetch --manifest scripts\assets\cz-maps.tsv --dest <that folder>; this script never uses the network). Default: %USERPROFILE%\Downloads\SyPB_Waypoint
rem   TF_SKY_PACK_DIR the human sky pack folder (holds skies\<n>\*.tga and "high resolution skies\0n\0n.rar"; P15ck.3). Default: %USERPROFILE%\Downloads\counter_strike_sky. A missing folder: the sky block prints one line and is skipped (exit code unchanged).
rem   TF_7ZIP           7-Zip, which unpacks the three 1024 px skies (P15ck.3). Default: C:\Program Files\7-Zip\7z.exe. Missing: only those three skies are skipped, with a line each.
rem   PYTHON            Python 3 for the CZ map block (P15by.1). Default: %LOCALAPPDATA%\Programs\Python\Python314\python.exe. Missing: the CZ maps are skipped with one line and the exit code is 7.
rem   TF_BLACKOPS_MODEL_DIR the folder holding massn.mdl, the CBG Male Assassins HQ model (P14c). Default: %USERPROFILE%\Downloads\cbg_s_male_assassins_hq_\[CBG]'s Male Assassins [HQ]\gearbox\models
rem   TF_ZOMBIE_DIR    the Zombie Plague download folder (holds models\player\zombie\zombie.mdl and sound\zombie_plague; P14r). Default: %USERPROFILE%\Downloads\ZP-Special-Final-main\ZP-Special-Final-main
rem   TF_M61_EXPLOSION_WAV the M61 explosion sound (16-bit PCM stereo WAVE, sha256 2e4a5bca...; converted to 16-bit PCM mono by scripts\convert-wav-pcm16.ps1). Default: %USERPROFILE%\Downloads\m-61_explosion.wav
rem   TF_M4A1_SOUND_DIR the M4A1 sound pack's sound\weapons folder (holds m4a1_unsil-1.wav and m4a1\m4a1_*.wav; P15ao, the pack the human's v_ model came from; read as data only). Default: %USERPROFILE%\Downloads\_3895-\sound\weapons
rem   TF_SCOUT_SOUND_DIR the Scout sound pack's sound\weapons folder (holds scout_fire-1.wav and scout_*.wav; P15ap, "By: Ritual Ent., Ja_To_On_098/Ja_Exe/Gaben_WT", no licence: personal dev install only; read as data only). Default: %USERPROFILE%\Downloads\scoutnew11\V_models\czero_addon\sound\weapons
rem   TF_DEAGLE_SOUND_DIR the Desert Eagle sound download's sound\weapons folder (holds deagle-1.wav, Draw.wav, slideforward.wav, clipout.wav, Clipthrow.wav, clipin.wav; P15ay.1; read as data only). Default: %USERPROFILE%\Downloads\mills_deagle_iiopn_anims\sound\weapons
rem   TF_UMP45_SOUND_DIR the UMP-45 sound download's sound\weapons\ump45 folder (holds ump45-1.wav, ump45_clipout.wav, ump45_clipin.wav, ump45_boltpull.wav, ump45_boltslap.wav; P15bf.1; read as data only). Default: %USERPROFILE%\Downloads\acogump\sound\weapons\ump45
rem   TF_FIVESEVEN_SOUND_DIR the Five-seveN sound download's sound\weapons\fiveseven folder (holds fiveseven-1.wav, fiveseven_magout.wav, fiveseven_magin.wav, fiveseven_maghit.wav, fiveseven_sliderelease.wav; P15bl.1; read as data only). Default: %USERPROFILE%\Downloads\cso2_fiveseven\cso2_fiveseven\sound\weapons\fiveseven
rem   TF_AR10T_SOUND_DIR the "New AR10(T) animations" download's sound\weapons\AR10 folder (cloth.wav, clipout.wav, cliptap.wav, clipin1.wav, back.wav, forward.wav; P15df.2, the new AR-10 model's six sounds). Default: %USERPROFILE%\Downloads\new_ar10_t_animations\New AR10(T) animations\sound\weapons\AR10
rem   TF_GALIL_SOUND_DIR the ACE 23 Galil download's sound\weapons\galil folder (holds galil-1.wav, Boltpull.wav, Clipout.wav, Clipin.wav; P15br.1, supersedes the P15ay.2 z7_galil_mar_1 sounds; read as data only). Default: %USERPROFILE%\Downloads\ace23-galil_mrdfps\custom\Galil\sound\weapons\galil
rem   TF_MP5_PACKAGE_DIR the MP5 sound download folder (holds sound\weapons\mp5-1.wav, mp5_boltpull.wav, mp5_boltslap.wav, mp5_clipin.wav, mp5_clipout.wav, mp5_safety.wav; P15au.2; read as data only). Default: %USERPROFILE%\Downloads\mp5package
rem   TF_SKINS_DIR    the human's re-authored weapon models: build_<code>\v_<code>.mdl and p_<code>.mdl (P15p), and the sounds named by "call :skinsound" lines (raw\<code>\sound\...), and the pinned P228 sounds of build_p228\sound\weapons\p228 (P15ca.13). Default: D:\big-projects\tactical-force\skins. Read-only for us.
rem   TF_REBUILT_DIR  the models this project rebuilt from the human's read-only skins folder (P15db.4): mp-7\p_mp-7.mdl with the scope_mount bone the ACOG is drawn on (the Galil models carry their own since P15db.7), made by scripts\assets\p15db4_mount_bones.py. Default: %ROOT%\.tools\p15db4-models (git-ignored; never committed). A missing file prints SKIP and the plain model stays.
rem The Condition Zero maps with a SyPB waypoint (P15by.1, 41 maps: every CZ map of %TF_CZ_ROOT%\cstrike\maps that has Waypoints\<map>.pwf in SyPB_Waypoint at the commit pinned in scripts\assets\cz-maps.tsv, except as_oilrig and de_dust2_cz, which keep their blocks) are a MANIFEST block, not counted in the total: scripts\assets\cz_maps.py installs each map all-or-nothing (bsp, pwf, WADs, sky, models, sprites, sounds), never over an existing file, and prints its own totals. Its exit codes 6 / 7 / 5 / 8 set the mismatch / missing flags here.
rem Exit codes: 0 all 523 files copied; 1 usage; 6 a file had a hash mismatch (skipped); 7 a source file is missing (skipped). The CSDM spawn file of de_dust2_cz (1 file, P15bk.1) is a plain row; the other CSDM spawn files are a bulk copy (never overwriting, at most 64 KiB each), not pinned and not counted in 377 (P15bk.1, D14). The bomb notification (1 file, P15g) is a plain row. The kill mark images (16, P15ca.6, NORMAL set of the TFM_EffectKiller plugin) are all-or-nothing. The zombie files (22: the model, 13 ZP sounds, 8 knife sounds) are plain rows, each on its own. The Zombie round files (23, P15ci.3: 10 countdown sounds, 4 infected cries, 5 appear sounds, 2 win sounds, 2 winner images) are plain rows too. The knife files (11: 9 Counter-Strike sounds and 2 HUD cells, P15as) are plain rows too; its models come from the skins folder ("call :skin knife"). The ballistic shield files (2 HUD cells of the Counter-Strike shield, P15az.5, and the metal ricochet of a stopped hit, P15az.6) are plain rows too; its models come from the skins folder ("call :skin ballistic-shield"). The M3 files (12), the FAMAS files (13) the AUG A2 files (13) the AR-10 files (11) the MP7 files (13) the MP5 files (10) the TMP files (7, P15aw) the Desert Eagle files (13, P15ay.1) the Galil files (7, P15ay.2) the UMP-45 files (8, P15bf.1), the Five-seveN files (8, P15bl.1) the P90 files (14) the XM1014 files (9), the Serbu files (6, P15ca.9), the 9 mm ammo files (4, P15bw.1) the Glock 18 files (8, P15bw.1), the Beretta M9 files (9, P15ca.8), the P228 files (13, P15ca.13: 9 weapon files and 4 .357 SIG ammo files), the SG 552 files (7), the M4A1 files (10), the Scout files (12), the AK-47 files (13), the Dragunov files (15) and the C4 files (15) are each all-or-nothing, as are the de_dust2_cz map files (13; the waypoint and decals.wad are separate units) and the as_oilrig map files (10, P15ba.1; the VIP model and the waypoint are separate plain rows).
setlocal EnableDelayedExpansion
set ARCH=%1
if "%ARCH%"=="" set ARCH=x64
if /i "%ARCH%"=="x86" (echo x86 is deferred: use x64. & exit /b 1)
if /i not "%ARCH%"=="x64" (echo usage: %~nx0 [x64] & exit /b 1)
for %%I in ("%~dp0..") do set ROOT=%%~fI
set DST=%ROOT%\dist\%ARCH%\tactical-force
if "%TF_USP_ADDON_DIR%"=="" set TF_USP_ADDON_DIR=%USERPROFILE%\Downloads\01_usp_compact\czero_addon
if "%TF_M61_EXPLOSION_WAV%"=="" set "TF_M61_EXPLOSION_WAV=%USERPROFILE%\Downloads\m-61_explosion.wav"
if "%TF_SKINS_DIR%"=="" set "TF_SKINS_DIR=D:\big-projects\tactical-force\skins"
if "%TF_REBUILT_DIR%"=="" set "TF_REBUILT_DIR=%ROOT%\.tools\p15db4-models"
if "%TF_MP5_PACKAGE_DIR%"=="" set "TF_MP5_PACKAGE_DIR=%USERPROFILE%\Downloads\mp5package"
if "%TF_DEAGLE_SOUND_DIR%"=="" set "TF_DEAGLE_SOUND_DIR=%USERPROFILE%\Downloads\mills_deagle_iiopn_anims\sound\weapons"
if "%TF_UMP45_SOUND_DIR%"=="" set "TF_UMP45_SOUND_DIR=%USERPROFILE%\Downloads\acogump\sound\weapons\ump45"
if "%TF_FIVESEVEN_SOUND_DIR%"=="" set "TF_FIVESEVEN_SOUND_DIR=%USERPROFILE%\Downloads\cso2_fiveseven\cso2_fiveseven\sound\weapons\fiveseven"
if "%TF_AR10T_SOUND_DIR%"=="" set "TF_AR10T_SOUND_DIR=%USERPROFILE%\Downloads\new_ar10_t_animations\New AR10(T) animations\sound\weapons\AR10"
if "%TF_GALIL_SOUND_DIR%"=="" set "TF_GALIL_SOUND_DIR=%USERPROFILE%\Downloads\ace23-galil_mrdfps\custom\Galil\sound\weapons\galil"
if "%TF_COLT_ADDON_DIR%"=="" set TF_COLT_ADDON_DIR=%USERPROFILE%\Downloads\colt_python_-_updated_2\Colt Python .357\cstrike
if "%TF_AWP_ADDON_DIR%"=="" set TF_AWP_ADDON_DIR=%USERPROFILE%\Downloads\cso2_awp_on_unkn0wn_animation
if "%TF_M3_ADDON_DIR%"=="" set TF_M3_ADDON_DIR=%USERPROFILE%\Downloads\benelli_super_90
if "%TF_SCOPE_ADDON_DIR%"=="" set TF_SCOPE_ADDON_DIR=%USERPROFILE%\Downloads\high_resolution_scopes_f1905\High resolution scopes\1main\sprites
if "%TF_MAP_FY_DUST_DIR%"=="" set TF_MAP_FY_DUST_DIR=%USERPROFILE%\Downloads\fy_dust_c11
if "%TF_MAP_DUST2CZ_DIR%"=="" set "TF_MAP_DUST2CZ_DIR=%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike"
if "%TF_NAV_WAYPOINT_DIR%"=="" set TF_NAV_WAYPOINT_DIR=%USERPROFILE%\Downloads
if "%TF_SYPB_WAYPOINT_DIR%"=="" set "TF_SYPB_WAYPOINT_DIR=%USERPROFILE%\Downloads\SyPB_Waypoint"
if "%PYTHON%"=="" set "PYTHON=%LOCALAPPDATA%\Programs\Python\Python314\python.exe"
if "%TF_SKY_PACK_DIR%"=="" set "TF_SKY_PACK_DIR=%USERPROFILE%\Downloads\counter_strike_sky"
if "%TF_7ZIP%"=="" set "TF_7ZIP=C:\Program Files\7-Zip\7z.exe"
if "%TF_CSDM_SPAWNS_DIR%"=="" set "TF_CSDM_SPAWNS_DIR=%USERPROFILE%\Downloads\csdm-2.1.2\addons\amxmodx\configs\csdm"
if "%TF_BLACKOPS_MODEL_DIR%"=="" set "TF_BLACKOPS_MODEL_DIR=%USERPROFILE%\Downloads\cbg_s_male_assassins_hq_\[CBG]'s Male Assassins [HQ]\gearbox\models"
if "%TF_ZOMBIE_DIR%"=="" set "TF_ZOMBIE_DIR=%USERPROFILE%\Downloads\ZP-Special-Final-main\ZP-Special-Final-main"
if "%CS_ROOT%"=="" set CS_ROOT=C:\Games\Counter-Strike Half-Life Edition
if "%TF_CZ_ROOT%"=="" set "TF_CZ_ROOT=C:\Games\Counter-Strike Condition Zero"
if "%HL_ROOT%"=="" set HL_ROOT=D:\Games
if "%TF_FAMAS_ADDON_DIR%"=="" set TF_FAMAS_ADDON_DIR=%USERPROFILE%\Downloads\famasrel
if "%TF_AUGA3_SOUND_DIR%"=="" set "TF_AUGA3_SOUND_DIR=%USERPROFILE%\Downloads\csgo_aug\GO_AUG\cstrike\sound\weapons\aug"
if "%TF_MP7_ADDON_DIR%"=="" set "TF_MP7_ADDON_DIR=%USERPROFILE%\Downloads\cz_mp5_darkelfas_navy_seal_tactica\[CZ MP5] DarkElfa's Navy Seal Tactical HK MP-7 PDW"
if "%TF_P90_ADDON_DIR%"=="" set TF_P90_ADDON_DIR=%USERPROFILE%\Downloads\short_fuse_s_p90_on_iiopn_anims
if "%TF_XM1014_ADDON_DIR%"=="" set TF_XM1014_ADDON_DIR=%USERPROFILE%\Downloads\xm1014_iiopn_xaxaxaxa
if "%TF_BERETTAM9_SOUND_DIR%"=="" set "TF_BERETTAM9_SOUND_DIR=%USERPROFILE%\Downloads\335_glock_2\sound\weapons\glock"
if "%TF_GLOCK18_SOUND_DIR%"=="" set "TF_GLOCK18_SOUND_DIR=%USERPROFILE%\Downloads\cso2_glock_v1\sound\weapons\glock"
if "%TF_AK47_ADDON_DIR%"=="" set "TF_AK47_ADDON_DIR=%USERPROFILE%\Downloads\avto_kalash_47\Avto_Kalash_47"
if "%TF_M4A1_SOUND_DIR%"=="" set "TF_M4A1_SOUND_DIR=%USERPROFILE%\Downloads\_3895-\sound\weapons"
if "%TF_SCOUT_SOUND_DIR%"=="" set "TF_SCOUT_SOUND_DIR=%USERPROFILE%\Downloads\scoutnew11\V_models\czero_addon\sound\weapons"
if "%TF_MAC10_ADDON_DIR%"=="" set "TF_MAC10_ADDON_DIR=%USERPROFILE%\Downloads\m10new2\normal-sling\V_models"
if "%TF_C4_ADDON_DIR%"=="" set "TF_C4_ADDON_DIR=%USERPROFILE%\Downloads\this_cannot_be_god_until_you_relea"
if "%TF_SVD_SOUND_DIR%"=="" set "TF_SVD_SOUND_DIR=%USERPROFILE%\Downloads\svd_40923 (1)\SVD\sound\weapons\svd"
if "%TF_DRAGUNOV_ADDON_DIR%"=="" set TF_DRAGUNOV_ADDON_DIR=%USERPROFILE%\Downloads\_3860-\DRAGUNOV
if "%TF_MP7_SOUND_DIR%"=="" set "TF_MP7_SOUND_DIR=%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\sound\weapons\TFM_WPN"
if "%TF_AR10_ADDON_DIR%"=="" set TF_AR10_ADDON_DIR=%USERPROFILE%\Downloads\ar_-10_ultra_pack\AR -10 Ultra Pack\cstrike
if "%TF_FIREMODE_SOUND_DIR%"=="" set TF_FIREMODE_SOUND_DIR=%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\sound
if "%TF_HOSTAGE_SOUND_DIR%"=="" set TF_HOSTAGE_SOUND_DIR=%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\sound\hostage
if "%TF_HOSTAGE_EP1_DIR%"=="" set TF_HOSTAGE_EP1_DIR=%USERPROFILE%\Downloads\hostages_ep1_ca\hostages
if "%TF_HOSTAGE_CSO_DIR%"=="" set TF_HOSTAGE_CSO_DIR=%USERPROFILE%\Downloads\cso_hostages_cz\models
if "%TF_PLAYER_MODEL_SAS_DIR%"=="" set TF_PLAYER_MODEL_SAS_DIR=%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\models\player\sas
if "%TF_PLAYER_MODEL_DIR%"=="" set TF_PLAYER_MODEL_DIR=%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\models\player\terror
if "%TF_TFM_TGA_DIR%"=="" set "TF_TFM_TGA_DIR=%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\TFM_TGA"

set COPIED=0
set MISMATCH=0
set MISSING=0
set A=%TF_USP_ADDON_DIR%
set U=%A%\Sound\Weapons\CustomOffensive\usp_compact
set CS=%CS_ROOT%\cstrike
set AMMO=%HL_ROOT%\valve\models
if not exist "%AMMO%\w_9mmclip.mdl" set AMMO=%CS_ROOT%\valve\models

rem P15de.1 (2027-01-02): the addon's HK USP models (v_p228.mdl / p_p228.mdl) are no longer installed: the skins folder supplies both ("call :skin hk-usp" below),
rem so a run that stops early or reads another TF_SKINS_DIR can no longer leave the old addon v_hk-usp.mdl. The addon's sounds and the Counter-Strike sprites stay.
rem the five sounds were played by the addon model itself, from this baked path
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
rem P15av: its v_ and p_ models are replaced by the human's (the "call :skin colt-python" line at the end); the sounds, icons and the 357mag files are still used.
set C=%TF_COLT_ADDON_DIR%
set HLV=%HL_ROOT%\valve
if not exist "%HLV%\models\w_357ammobox.mdl" set HLV=%CS_ROOT%\valve
call :row "%C%\models\v_deagle.mdl" "models\weapons\colt-python\v_colt-python.mdl" c8d3bc1583b99d2012a0c57d3de763e3218c050c2fc7389b254f6cc4169732b1
call :row "%C%\models\p_deagle.mdl" "models\weapons\colt-python\p_colt-python.mdl" b41bae4f3ed616f13b6eccc829a4defb6ba7c960809b970592a596542f859d00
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
rem ---- AWP (P11o). The download is a CSO2 AWP model set; the files are renamed to the weapon-code convention. Its v_ model is replaced by the human's (the "call :skin awp" line at the end).
set W=%TF_AWP_ADDON_DIR%
set CSV=%CS_ROOT%\valve\models
call :row "%W%\models\v_awp.mdl" "models\weapons\awp\v_awp.mdl" aaf25ce44c9d4af02c5cc0341a12f6312e15623397ba8869b0f32429c21ff6d2
call :row "%W%\models\p_awp.mdl" "models\weapons\awp\p_awp.mdl" 66a2080a38c1325a0acf70c0d8f7056672ec0ad50db48c6b012dc2f05a52d754
rem the main fire sound (the model does not play it; the fire event does)
call :row "%W%\sound\weapons\awp1.wav" "sound\weapons\awp\awp.wav" 2aad2f733c842847e1c723734e72d77e285178304000620507267897d9eae2f1
rem the five sounds the v_ model plays itself, from this baked path (kept under their original names, OQ-W12)
call :row "%W%\sound\weapons\awp\boltback.wav" "sound\weapons\awp\boltback.wav" 2ad002146da67fca4b407c571caa27f11be938644f111d3dfd0a0887a516e16b
call :row "%W%\sound\weapons\awp\boltforward.wav" "sound\weapons\awp\boltforward.wav" 5a3b0d1a2a2acdfd152c75d7de6dc2b9d51cde54294e43be8720d90362d34280
call :row "%W%\sound\weapons\awp\draw.wav" "sound\weapons\awp\draw.wav" c2ad179461ee39a23847c6f779c0c0efd1d9e3b1c180132729d5aa8bc86a7de6
call :row "%W%\sound\weapons\awp\magin.wav" "sound\weapons\awp\magin.wav" 0cafe63e3418f530a551ebaf703fdb712180bd8571776879c6df94de4a9deb06
call :row "%W%\sound\weapons\awp\magout.wav" "sound\weapons\awp\magout.wav" cb7e27f0bc1e9d1e6163260d51f9370774ed431c0a22d8f2c9309730bfd226e1
rem Counter-Strike: the zoom click and the rifle dry-fire click
call :row "%CS%\sound\weapons\zoom.wav" "sound\weapons\awp\zoom_awp.wav" 15bc0611f8e78fb5cfa360cf1b821973cf025ea2d32db90171420804be3fd9ef
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\awp\dryfire_awp.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
rem Counter-Strike HUD sheets (AWP selection icons) and the .338 ammo icon (the same sheet as the 45acp icon, a different destination)
call :row "%CS%\sprites\640hud2.spr" "sprites\weapons\awp\select_awp.spr" 465187f66fa38d4fcc93a2026968af85baff09887255843126e428c02aca61d4
call :row "%CS%\sprites\640hud5.spr" "sprites\weapons\awp\select-active_awp.spr" 80d03d13bedf261bbe20753e26540746dc4c59addd2cce1273bf14b0d15a321c
call :row "%CS%\sprites\640hud7.spr" "sprites\ammo\338mag\hud_338mag.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
rem the scope reticle (P11o, human change 2026-11-29): scope_awp.spr of the third-party "High resolution scopes" pack, folder 1main\sprites (a 556x556 cross reticle with a worn look)
call :row "%TF_SCOPE_ADDON_DIR%\scope_awp.spr" "sprites\weapons\awp\scope_awp.spr" 065577cb795fbe55eb6b04f7ef4158b90cfbcc53eb2e1be57692d0228b46bbea
rem the muzzle flash sprites (P13t): the Counter-Strike muzzleflash1..3.spr (the CS engine loads only these three; muzzleflash4.spr is never used), shared by every weapon
call :row "%CS%\sprites\muzzleflash1.spr" "sprites\weapons\muzzleflash1.spr" 401813604b4888956b880658e22466be9837697b19d635ed0d150e9e0ffb0371
call :row "%CS%\sprites\muzzleflash2.spr" "sprites\weapons\muzzleflash2.spr" 8d5de8592cd691bd4d228f2922208acfe33d20870406a48863dbb1a3c1bc9693
call :row "%CS%\sprites\muzzleflash3.spr" "sprites\weapons\muzzleflash3.spr" 1240366a4701811cd63eaaa6f4cfadf6619408a9d77995c382f5ae8ae0bd7be5
rem the big rifle shell (belongs to the ammo type) and the ammo pick-up model pair (the HL rifle magazine from CS own valve folder, renamed together)
call :row "%CS%\models\rshell_big.mdl" "models\ammo\338mag\shell_338mag.mdl" 280daa1089d1a2740cc7f250da7b0628bafd2710a14ae060956fd43406a99510
call :row "%CSV%\w_9mmarclip.mdl" "models\ammo\338mag\w_338mag.mdl" 85fb3214e606d12781f88847c116e59e9a3fe291ad33d744126cee97cbddf7d2
call :row "%CSV%\w_9mmarclipt.mdl" "models\ammo\338mag\w_338magT.mdl" 9781029e78629e80ebdde1b61a34813fcdf551a337d158bd583d5513aef44016
rem ---- Test map fy_dust_c11 (P11n). Original names kept: the skyname and wad keys of the map require them. cstrike.wad and the author .log note are not imported.
call :row "%TF_MAP_FY_DUST_DIR%\fy_dust_c11.bsp" "maps\fy_dust_c11.bsp" fe851c5ce394084cb30449a6bbc8aa2740db1a2d8d26fc66bc8d0b5fe66998ab
call :row "%CS%\cs_dust.wad" "cs_dust.wad" f6f5b83318d5445a0c44b1c783dfcb04dba568e5670c9271cf1f93071787fa19
call :row "%CS%\gfx\env\bluebk.tga" "gfx\env\bluebk.tga" 7010077572958f1dde891e9bc610b871ecaee03a61091efe7f76ea1b96403542
call :row "%CS%\gfx\env\bluedn.tga" "gfx\env\bluedn.tga" 7ff8e3cefd6533b519f54647109b406cadb39488dfbd2ba0761223cb7eb15014
call :row "%CS%\gfx\env\blueft.tga" "gfx\env\blueft.tga" 28dcfda74548cd8483c74f0c1c89ebd0bdff71c90910d92f44a8ef8a80d7107e
call :row "%CS%\gfx\env\bluelf.tga" "gfx\env\bluelf.tga" bebcbb243a31a4be1165c7279f2de6c0271c20d448a5f8bad8d9178f04ebd20c
call :row "%CS%\gfx\env\bluert.tga" "gfx\env\bluert.tga" 65011f382aba0b59a926bae42de4e287b84c7e015033bcd3e06e28a54681861a
call :row "%CS%\gfx\env\blueup.tga" "gfx\env\blueup.tga" 7feade919622dca601b48cf9f4ae22f22f17c8cbd5c3ab4784c56c98741a7c58

rem ---- M3 (P12d, P15ai: the code is m-3). The download is a third-party Benelli Super 90 set; the files are renamed to the weapon-code convention (the v_ model is replaced by the human's, the "call :skin m-3 m3" line at the end; the download's p_ stays as p_m-3.mdl). ALL-OR-NOTHING:
rem every one of the 12 sources is checked (existence and SHA-256) first, and only if all pass are the 12 files copied, so a half-complete M3 is never installed.
set M=%TF_M3_ADDON_DIR%
set M3OK=1
call :check "%M%\v_m3.mdl" e52ad80809d6768e18d1649cfeba920e542d41b669b12c3bf48c2083cdbaf42c
call :check "%M%\p_m3.mdl" 610c4e58215388913d1b739a2f1c7c3283b73dd2a87e9904a950cd912b0f7eff
call :check "%M%\sounds\m3-1.wav" 33160dcb316c2a80d07cea149127c540dcb9295bd8ae22085d54b94365b77f6f
call :check "%M%\sounds\m3_pump.wav" f4411831a4a94c6c251d0447fa452fcceb2f04f02d232855dafd121a025fff43
call :check "%CS%\sound\weapons\m3_insertshell.wav" 590e719162eaa306bbfad5862ef7b31d38da098e9626ccc44266f5494f0e7c7d
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sprites\640hud1.spr" 1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed
call :check "%CS%\sprites\640hud4.spr" 17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d
call :check "%CS%\sprites\640hud7.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :check "%CSV%\shotgunshell.mdl" 24a299315ccff74b2ea9c83ce6db74ad9089c26c5464a83277a7728c72f79bbe
call :check "%CSV%\w_shotbox.mdl" 06ffc29848ee4532dda6a33ae348087a6e55ac5ae4379ecfb6115ffbd707edd6
call :check "%CSV%\w_shotboxt.mdl" 4b0fd668234ffc79e9a5681008bf841f050c2fb816145fdcfa2f8eed4306d996
if not "!M3OK!"=="1" goto m3_skipped
call :row "%M%\v_m3.mdl" "models\weapons\m-3\v_m-3.mdl" e52ad80809d6768e18d1649cfeba920e542d41b669b12c3bf48c2083cdbaf42c
call :row "%M%\p_m3.mdl" "models\weapons\m-3\p_m-3.mdl" 610c4e58215388913d1b739a2f1c7c3283b73dd2a87e9904a950cd912b0f7eff
rem the main fire sound (the model does not play it; the fire event does)
call :row "%M%\sounds\m3-1.wav" "sound\weapons\m-3\m-3.wav" 33160dcb316c2a80d07cea149127c540dcb9295bd8ae22085d54b94365b77f6f
rem the two sounds the v_ model plays itself, from this baked path (kept under their original names, OQ-M2); m3_insertshell.wav is not in the download
call :row "%M%\sounds\m3_pump.wav" "sound\weapons\m3_pump.wav" f4411831a4a94c6c251d0447fa452fcceb2f04f02d232855dafd121a025fff43
call :row "%CS%\sound\weapons\m3_insertshell.wav" "sound\weapons\m3_insertshell.wav" 590e719162eaa306bbfad5862ef7b31d38da098e9626ccc44266f5494f0e7c7d
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\m-3\dryfire_m-3.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
rem Counter-Strike HUD sheets (M3 selection icons; the same sheets as the USP rows, a different destination) and the 12-gauge icon
call :row "%CS%\sprites\640hud1.spr" "sprites\weapons\m-3\select_m-3.spr" 1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed
call :row "%CS%\sprites\640hud4.spr" "sprites\weapons\m-3\select-active_m-3.spr" 17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d
call :row "%CS%\sprites\640hud7.spr" "sprites\ammo\12gauge\hud_12gauge.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
rem the shotgun shell (belongs to the ammo type) and the ammo pick-up model pair (CS own valve folder, renamed together)
call :row "%CSV%\shotgunshell.mdl" "models\ammo\12gauge\shell_12gauge.mdl" 24a299315ccff74b2ea9c83ce6db74ad9089c26c5464a83277a7728c72f79bbe
call :row "%CSV%\w_shotbox.mdl" "models\ammo\12gauge\w_12gauge.mdl" 06ffc29848ee4532dda6a33ae348087a6e55ac5ae4379ecfb6115ffbd707edd6
call :row "%CSV%\w_shotboxt.mdl" "models\ammo\12gauge\w_12gaugeT.mdl" 4b0fd668234ffc79e9a5681008bf841f050c2fb816145fdcfa2f8eed4306d996
goto m3_done
:m3_skipped
echo M3 skipped: a source is missing or differs; no M3 file installed
:m3_done

rem ---- Serbu Super-Shorty (P15ca.9: the code is serbu-shorty). The models come from the human's skins folder ("call :skin serbu-shorty" at the end); there is no download and no sound of its own: the M3's sounds are copied under the
rem Serbu's file names (human 2026-12-18: "reuse the M3's"). The v_ model plays two sounds from baked paths (weapons\serbu-shorty\serbu_pump.wav, serbu_insertshell.wav). The 12-gauge shell and HUD icon come from the M3 block (install the M3 files too).
rem ALL-OR-NOTHING like the other weapon blocks: all 6 sources (the same files and pins as the M3 block) are checked (existence and SHA-256) first, only if all pass are the 6 files copied.
set M=%TF_M3_ADDON_DIR%
set M3OK=1
call :check "%M%\sounds\m3-1.wav" 33160dcb316c2a80d07cea149127c540dcb9295bd8ae22085d54b94365b77f6f
call :check "%M%\sounds\m3_pump.wav" f4411831a4a94c6c251d0447fa452fcceb2f04f02d232855dafd121a025fff43
call :check "%CS%\sound\weapons\m3_insertshell.wav" 590e719162eaa306bbfad5862ef7b31d38da098e9626ccc44266f5494f0e7c7d
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sprites\640hud1.spr" 1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed
call :check "%CS%\sprites\640hud4.spr" 17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d
if not "!M3OK!"=="1" goto serbu_skipped
call :row "%M%\sounds\m3-1.wav" "sound\weapons\serbu-shorty\serbu-shorty.wav" 33160dcb316c2a80d07cea149127c540dcb9295bd8ae22085d54b94365b77f6f
call :row "%M%\sounds\m3_pump.wav" "sound\weapons\serbu-shorty\serbu_pump.wav" f4411831a4a94c6c251d0447fa452fcceb2f04f02d232855dafd121a025fff43
call :row "%CS%\sound\weapons\m3_insertshell.wav" "sound\weapons\serbu-shorty\serbu_insertshell.wav" 590e719162eaa306bbfad5862ef7b31d38da098e9626ccc44266f5494f0e7c7d
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\serbu-shorty\dryfire_serbu-shorty.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sprites\640hud1.spr" "sprites\weapons\serbu-shorty\select_serbu-shorty.spr" 1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed
call :row "%CS%\sprites\640hud4.spr" "sprites\weapons\serbu-shorty\select-active_serbu-shorty.spr" 17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d
goto serbu_done
:serbu_skipped
echo Serbu skipped: a source is missing or differs; no Serbu file installed
:serbu_done

rem ---- P12o: the switch_fire_mode click. The source WAV declares a data chunk 77 bytes longer than the file (6631 vs 6554): the stock loader would read past the buffer.
rem So the import writes a REPAIRED COPY: identical bytes except the 4-byte data length (offset 54) = file size - 58. Both hashes are pinned. The source is only read.
call :repair "%TF_FIREMODE_SOUND_DIR%\Hecate_boltup.wav" "sound\weapons\select-fire-mode.wav" 757f3fb19c29d559dc4e4dc6e9ad2d8108e245b5d97f297e8d2c1c2be6d17a74 f14f639f3c8f2654db97bc3d743748fd8d253631b87f513d95ac36344fe42849

rem ---- FAMAS G2 (P12o-B). The download is a third-party FA-MAS G2 set (Credits.txt: model The Spork, skin Millenia, animations Ghost Ops, sounds Vunsunta, compile The End). P15am: its v_ model is replaced by the human's (the "call :skin famas-g2" line at the end).
rem ALL-OR-NOTHING like the M3: all 13 sources are checked (existence and SHA-256) first (the :check subroutine shares the M3OK flag), and only if all pass are the 13 files copied.
rem The three reload sounds are played by the v_ model itself from its baked path (weapons\famas_*.wav), kept under their original names. Credits.txt is never copied.
set F=%TF_FAMAS_ADDON_DIR%
set M3OK=1
call :check "%F%\v_famas.mdl" aa66dce2f56d01e774d57bde44798a10a4c713517e0e650d7ce7bed35f40a343
call :check "%F%\p_famas.mdl" b385fd0956fbc9b33265a51f04aaf12a5021957c2775cf9dc3ffde1818da7e05
call :check "%F%\sound\famas-1.wav" 526cc4d5583449152cde56446e6b34db4e7d6ee6586370533db0c7144273bcaf
call :check "%F%\sound\famas_magout.wav" 12f580d32fd26a6e3629697c5d307537eee1ae4588a433ad948390cd86fb9a25
call :check "%F%\sound\famas_magin.wav" a2eaa5d9490f703e8be4192282cc014abd9972f818b6071fbd75dd955bdf1128
call :check "%F%\sound\famas_boltpull.wav" 66f7290cb043829618597bb7cc3957c0ef2a770f76dcdd8065f382da67aed0f2
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sprites\640hud17.spr" 02e09b29df1e6f0b2c2173673a5393080cd62065bb94e3f411c82f95eb2e4aaa
call :check "%CS%\sprites\640hud18.spr" d6cad1936c57d16063fc1e0dfe85f543f46ec20209b6ccafa787c8ca260e60ee
call :check "%CS%\sprites\640hud7.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :check "%CS%\models\rshell.mdl" 6775dfe6c227b66d7f3f171b1066c6c0dbd7d6f64878021d7d68da2b62ed2e61
call :check "%CSV%\w_9mmarclip.mdl" 85fb3214e606d12781f88847c116e59e9a3fe291ad33d744126cee97cbddf7d2
call :check "%CSV%\w_9mmarclipt.mdl" 9781029e78629e80ebdde1b61a34813fcdf551a337d158bd583d5513aef44016
if not "!M3OK!"=="1" goto famas_skipped
call :row "%F%\v_famas.mdl" "models\weapons\famas-g2\v_famas-g2.mdl" aa66dce2f56d01e774d57bde44798a10a4c713517e0e650d7ce7bed35f40a343
call :row "%F%\p_famas.mdl" "models\weapons\famas-g2\p_famas-g2.mdl" b385fd0956fbc9b33265a51f04aaf12a5021957c2775cf9dc3ffde1818da7e05
call :row "%F%\sound\famas-1.wav" "sound\weapons\famas-g2\famas-g2.wav" 526cc4d5583449152cde56446e6b34db4e7d6ee6586370533db0c7144273bcaf
call :row "%F%\sound\famas_magout.wav" "sound\weapons\famas_magout.wav" 12f580d32fd26a6e3629697c5d307537eee1ae4588a433ad948390cd86fb9a25
call :row "%F%\sound\famas_magin.wav" "sound\weapons\famas_magin.wav" a2eaa5d9490f703e8be4192282cc014abd9972f818b6071fbd75dd955bdf1128
call :row "%F%\sound\famas_boltpull.wav" "sound\weapons\famas_boltpull.wav" 66f7290cb043829618597bb7cc3957c0ef2a770f76dcdd8065f382da67aed0f2
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\famas-g2\dryfire_famas-g2.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sprites\640hud17.spr" "sprites\weapons\famas-g2\select_famas-g2.spr" 02e09b29df1e6f0b2c2173673a5393080cd62065bb94e3f411c82f95eb2e4aaa
call :row "%CS%\sprites\640hud18.spr" "sprites\weapons\famas-g2\select-active_famas-g2.spr" d6cad1936c57d16063fc1e0dfe85f543f46ec20209b6ccafa787c8ca260e60ee
call :row "%CS%\sprites\640hud7.spr" "sprites\ammo\556nato\hud_556nato.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :row "%CS%\models\rshell.mdl" "models\ammo\556nato\shell_556nato.mdl" 6775dfe6c227b66d7f3f171b1066c6c0dbd7d6f64878021d7d68da2b62ed2e61
call :row "%CSV%\w_9mmarclip.mdl" "models\ammo\556nato\w_556nato.mdl" 85fb3214e606d12781f88847c116e59e9a3fe291ad33d744126cee97cbddf7d2
call :row "%CSV%\w_9mmarclipt.mdl" "models\ammo\556nato\w_556natoT.mdl" 9781029e78629e80ebdde1b61a34813fcdf551a337d158bd583d5513aef44016
goto famas_done
:famas_skipped
echo FAMAS G2 skipped: a source is missing or differs; no FAMAS file installed
:famas_done

rem ---- AUG A3 (P15ca.1; replaces the AUG A1 of P15w). The models are the human's own (call :skin aug-a3 at the end: build_aug-a3\{v,p}_aug-a3.mdl, right-handed, the named 11-animation set,
rem the P15bu.1 view-model block fov 74).
rem The sounds are from the third-party CS:GO AUG download "csgo_aug" (TF_AUGA3_SOUND_DIR; personal use, dev install only, never committed): aug-1.wav is the main fire sound, 16-bit stereo, installed
rem as 16-bit PCM mono through :convert (a 3D sound is attenuated by distance only when it is mono); the v_ model plays the other six from its baked paths weapons\aug-a3\aug_draw, aug_boltpull,
rem aug_boltslap, aug_clipout, aug_clipin and aug_cliptap .wav (all mono, copied under those names). The dry-fire click, zoom click and select icons are from the Counter-Strike install, the reticle
rem from the high resolution scopes pack. The 5.56 NATO shell, pick-up pair and HUD icon belong to the FAMAS block (no two rows share a destination).
rem ALL-OR-NOTHING like the other weapon blocks: all 12 sources are checked (existence and SHA-256) first, only if all pass are the 12 files installed (1 converted, 11 copied).
set R=%TF_AUGA3_SOUND_DIR%
set M3OK=1
call :check "%R%\aug-1.wav" 3a452f4a25891019fad39ac5389683cf8d503c011127c67a1a4b22817ff3732a
call :check "%R%\aug_draw.wav" 1a8bf18c3171df1d2c2a62f1f8b1935717acf5d2149abce1beb5d2dba9649897
call :check "%R%\aug_boltpull.wav" fe68427213992d10f5cd99d65e3ff948dd7767d3787b5492d72931ef91ffd67e
call :check "%R%\aug_boltslap.wav" 1c2224f7c27d43e19a382d6ef376702c1ff08832864ebbf523b413bfbd5b740a
call :check "%R%\aug_clipout.wav" 1861dd0a5edc7d386a2332b0888f6bcf3168414df99de8116e7963231f3e33c6
call :check "%R%\aug_clipin.wav" 8720924da2bb5c85eb9e022c8f7cd71afcee3d5ad64da64dcd31c5fb27e2d2b7
call :check "%R%\aug_cliptap.wav" 098347124316ca5d821e4d0e8865223598331c0b48d74cf1b3babb6e1c55d01c
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sound\weapons\zoom.wav" 15bc0611f8e78fb5cfa360cf1b821973cf025ea2d32db90171420804be3fd9ef
call :check "%CS%\sprites\640hud14.spr" 553e8bbc844f30b0452336a939f122c83396cae24d194ae11c2e2c12f898a41d
call :check "%CS%\sprites\640hud15.spr" 50844dc10cb16960ddf734515b5357fd410cb10b79bc803987702b14c9ad8d66
call :check "%TF_SCOPE_ADDON_DIR%\scope_aug.spr" 70af7b63a45c0bbefbebdd6dee2d4e135c93c82291d9ad3d0aa0feb56d6e2441
if not "!M3OK!"=="1" goto aug_skipped
call :convert "%R%\aug-1.wav" "sound\weapons\aug-a3\aug-a3.wav" 3a452f4a25891019fad39ac5389683cf8d503c011127c67a1a4b22817ff3732a d25d6582c45763fefc969941231d8ea7f8210011d1d4a2052640dde2cfc3d3c6
call :row "%R%\aug_draw.wav" "sound\weapons\aug-a3\aug_draw.wav" 1a8bf18c3171df1d2c2a62f1f8b1935717acf5d2149abce1beb5d2dba9649897
call :row "%R%\aug_boltpull.wav" "sound\weapons\aug-a3\aug_boltpull.wav" fe68427213992d10f5cd99d65e3ff948dd7767d3787b5492d72931ef91ffd67e
call :row "%R%\aug_boltslap.wav" "sound\weapons\aug-a3\aug_boltslap.wav" 1c2224f7c27d43e19a382d6ef376702c1ff08832864ebbf523b413bfbd5b740a
call :row "%R%\aug_clipout.wav" "sound\weapons\aug-a3\aug_clipout.wav" 1861dd0a5edc7d386a2332b0888f6bcf3168414df99de8116e7963231f3e33c6
call :row "%R%\aug_clipin.wav" "sound\weapons\aug-a3\aug_clipin.wav" 8720924da2bb5c85eb9e022c8f7cd71afcee3d5ad64da64dcd31c5fb27e2d2b7
call :row "%R%\aug_cliptap.wav" "sound\weapons\aug-a3\aug_cliptap.wav" 098347124316ca5d821e4d0e8865223598331c0b48d74cf1b3babb6e1c55d01c
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\aug-a3\dryfire_aug-a3.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sound\weapons\zoom.wav" "sound\weapons\aug-a3\zoom_aug-a3.wav" 15bc0611f8e78fb5cfa360cf1b821973cf025ea2d32db90171420804be3fd9ef
call :row "%CS%\sprites\640hud14.spr" "sprites\weapons\aug-a3\select_aug-a3.spr" 553e8bbc844f30b0452336a939f122c83396cae24d194ae11c2e2c12f898a41d
call :row "%CS%\sprites\640hud15.spr" "sprites\weapons\aug-a3\select-active_aug-a3.spr" 50844dc10cb16960ddf734515b5357fd410cb10b79bc803987702b14c9ad8d66
call :row "%TF_SCOPE_ADDON_DIR%\scope_aug.spr" "sprites\weapons\aug-a3\scope_aug-a3.spr" 70af7b63a45c0bbefbebdd6dee2d4e135c93c82291d9ad3d0aa0feb56d6e2441
goto aug_done
:aug_skipped
echo AUG A3 skipped: a source is missing or differs; no AUG A3 sound or sprite installed
:aug_done

rem ---- AR-10 (P12s). Its v_ and p_ models are replaced by the human's (the "call :skin ar-10" line at the end, P15ab).
rem ---- AR-10 (P12s). The model download is the third-party "AR-10 Ultra Pack" (SG550 replacement; Creidts.txt names its authors; no licence: personal use, dev install only, never committed
rem or copied); the dry-fire click, zoom click and select icons are from the Counter-Strike install, the reticle from the high resolution scopes pack.
rem ALL-OR-NOTHING like the M3, the FAMAS and the AUG: all 11 sources are checked (existence and SHA-256) first, only if all pass are the 11 files copied.
rem The three reload sounds are played by the v_ model itself from its baked path (weapons\sbr_*.wav), kept under their original names. sg550-2.wav (identical to sg550-1.wav) and the
rem pack's weapons\sbr_forearm.wav (the draw sound, not in the pack) are not installed. The 5.56 NATO shell, pick-up pair and HUD icon belong to the FAMAS block.
set G=%TF_AR10_ADDON_DIR%
set M3OK=1
call :check "%G%\models\v_sg550.mdl" 8ec4913fb34932c9c26b24a9ebe80f5d3a27e9202daec67ba92e52ebac3f3377
call :check "%G%\models\p_sg550.mdl" aae8b7f327ac9811be24d1f26600d824b6b5ae7a7f435cfcf8a019f23ad5fb6a
call :check "%G%\sound\weapons\sg550-1.wav" 4517881096a4465d06a3ea1a13ee5d2f197482fc84367393046e8d78d00f8d86
call :check "%G%\sound\weapons\sbr_clipout.wav" c52e73afdbf5394cfe9ecb8863715baa56832f2818996b5fc202cef0889d8045
call :check "%G%\sound\weapons\sbr_clipin.wav" 018ae7ba36527e1dc60cdf3497f1e76e360c093c15523235a9e4b9499f5f0c70
call :check "%G%\sound\weapons\sbr_boltpull.wav" f6ae3110c41173bd383fe7a41f140d5191e3f5ca60da8d631949307f5d064868
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sound\weapons\zoom.wav" 15bc0611f8e78fb5cfa360cf1b821973cf025ea2d32db90171420804be3fd9ef
call :check "%CS%\sprites\640hud14.spr" 553e8bbc844f30b0452336a939f122c83396cae24d194ae11c2e2c12f898a41d
call :check "%CS%\sprites\640hud15.spr" 50844dc10cb16960ddf734515b5357fd410cb10b79bc803987702b14c9ad8d66
call :check "%TF_SCOPE_ADDON_DIR%\scope_sg550.spr" 3e07b69da23643b4693988473d89f4f69f8f80654e1e29e07014c4432f8a8c3b
if not "!M3OK!"=="1" goto ar10_skipped
call :row "%G%\models\v_sg550.mdl" "models\weapons\ar-10\v_ar-10.mdl" 8ec4913fb34932c9c26b24a9ebe80f5d3a27e9202daec67ba92e52ebac3f3377
call :row "%G%\models\p_sg550.mdl" "models\weapons\ar-10\p_ar-10.mdl" aae8b7f327ac9811be24d1f26600d824b6b5ae7a7f435cfcf8a019f23ad5fb6a
call :row "%G%\sound\weapons\sg550-1.wav" "sound\weapons\ar-10\ar-10.wav" 4517881096a4465d06a3ea1a13ee5d2f197482fc84367393046e8d78d00f8d86
call :row "%G%\sound\weapons\sbr_clipout.wav" "sound\weapons\sbr_clipout.wav" c52e73afdbf5394cfe9ecb8863715baa56832f2818996b5fc202cef0889d8045
call :row "%G%\sound\weapons\sbr_clipin.wav" "sound\weapons\sbr_clipin.wav" 018ae7ba36527e1dc60cdf3497f1e76e360c093c15523235a9e4b9499f5f0c70
call :row "%G%\sound\weapons\sbr_boltpull.wav" "sound\weapons\sbr_boltpull.wav" f6ae3110c41173bd383fe7a41f140d5191e3f5ca60da8d631949307f5d064868
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\ar-10\dryfire_ar-10.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sound\weapons\zoom.wav" "sound\weapons\ar-10\zoom_ar-10.wav" 15bc0611f8e78fb5cfa360cf1b821973cf025ea2d32db90171420804be3fd9ef
call :row "%CS%\sprites\640hud14.spr" "sprites\weapons\ar-10\select_ar-10.spr" 553e8bbc844f30b0452336a939f122c83396cae24d194ae11c2e2c12f898a41d
call :row "%CS%\sprites\640hud15.spr" "sprites\weapons\ar-10\select-active_ar-10.spr" 50844dc10cb16960ddf734515b5357fd410cb10b79bc803987702b14c9ad8d66
call :row "%TF_SCOPE_ADDON_DIR%\scope_sg550.spr" "sprites\weapons\ar-10\scope_ar-10.spr" 3e07b69da23643b4693988473d89f4f69f8f80654e1e29e07014c4432f8a8c3b
goto ar10_done
:ar10_skipped
echo AR-10 skipped: a source is missing or differs; no AR-10 file installed
:ar10_done

rem ---- AR-10 (T) sounds (P15df.2). The new AR-10 v_ model (the human's CS:S conversion of the "New AR10(T) animations" pack, "call :skin ar-10" at the end) plays six sounds from its sequence events under
rem weapons/ar-10/<role>_ar-10.wav: cloth, clipout, cliptap, clipin, boltpull, boltrelease. cloth.wav and cliptap.wav are 16-bit stereo and are installed as 16-bit PCM mono through :convert (a 3D sound is attenuated by distance
rem only when it is mono; the output pins are this script's converter, which keeps the loudness, not the designer's plain average); clipout, clipin1, back and forward are plain rows. ALL-OR-NOTHING like the Galil: the 6 sources are checked (existence and SHA-256) first, only if all pass are the 6 files installed (2 converted, 4 copied).
rem The pack's folder name holds parentheses, which break the echo lines of :check / :row inside their if-blocks: the six files are first copied (single-line commands, no block) to a plain temporary folder and read from there.
set "D=%TEMP%\tf-ar10t-src"
if not exist "%D%" mkdir "%D%"
if exist "%TF_AR10T_SOUND_DIR%\cloth.wav" xcopy /y /q "%TF_AR10T_SOUND_DIR%\*.wav" "%D%\" >nul
set M3OK=1
call :check "%D%\cloth.wav" 3797740cb7d31295e76c1a3155591528d8b533db67b2dd0912d01562d187d3d4
call :check "%D%\clipout.wav" c2f9c421955e1687029e370852a31bc67b450e82f8f76fa14ba05699047df6ab
call :check "%D%\cliptap.wav" f393f25ea73174fbd8f468ad13f44cd20a681ad079b0dd9b1cb3819dfb7e47c7
call :check "%D%\clipin1.wav" d58cd2715e42216952ea8f202ebc328112ded56e75df86d6748eba881272f5c9
call :check "%D%\back.wav" ee2597ce3a0edf8a2a4bb3e940a24784ee82b72ba5c7f6409390d263dade3bd3
call :check "%D%\forward.wav" 3a9baa8893076cf9d57be95560562a65c84d0b5392fa864068de45e8d4a1d08b
if not "!M3OK!"=="1" goto ar10t_skipped
call :convert "%D%\cloth.wav" "sound\weapons\ar-10\cloth_ar-10.wav" 3797740cb7d31295e76c1a3155591528d8b533db67b2dd0912d01562d187d3d4 927d62a9034adaa480ab56380115a73132bddc2ebe74ff825b4f224e8e16edeb
call :row "%D%\clipout.wav" "sound\weapons\ar-10\clipout_ar-10.wav" c2f9c421955e1687029e370852a31bc67b450e82f8f76fa14ba05699047df6ab
call :convert "%D%\cliptap.wav" "sound\weapons\ar-10\cliptap_ar-10.wav" f393f25ea73174fbd8f468ad13f44cd20a681ad079b0dd9b1cb3819dfb7e47c7 28348a5738f54dcc51fed07b049056bd5eb151bb89a2472a988197180f40af1c
call :row "%D%\clipin1.wav" "sound\weapons\ar-10\clipin_ar-10.wav" d58cd2715e42216952ea8f202ebc328112ded56e75df86d6748eba881272f5c9
call :row "%D%\back.wav" "sound\weapons\ar-10\boltpull_ar-10.wav" ee2597ce3a0edf8a2a4bb3e940a24784ee82b72ba5c7f6409390d263dade3bd3
call :row "%D%\forward.wav" "sound\weapons\ar-10\boltrelease_ar-10.wav" 3a9baa8893076cf9d57be95560562a65c84d0b5392fa864068de45e8d4a1d08b
goto ar10t_done
:ar10t_skipped
echo AR-10 ^(T^) sounds skipped: a source is missing or differs; no new AR-10 sound installed
:ar10t_done

rem ---- HK MP7 (P13b). The model download is the third-party "[CZ MP5] DarkElfa's Navy Seal Tactical HK MP-7 PDW" (a TMP-based MP-7 compiled to replace the Condition Zero MP5;
rem credits.txt names its authors; no licence: personal use, dev install only, never committed or copied). The fire sound (MP7-1.wav from Counter Strike RED TFM_WPN, P13f), the dry-fire click, the select
rem icons, the 4.6x30 HUD icon and the pistol shell are from the Counter-Strike install, the pick-up pair is the Half-Life 9 mm clip (as the .45 ACP and the 5.56 NATO blocks).
rem ALL-OR-NOTHING like the M3, the FAMAS, the AUG and the AR-10: all 13 sources are checked (existence and SHA-256) first, only if all pass are the 13 files copied.
rem The three reload sounds are played by the v_ model itself from its baked path (weapons\mp5_*.wav), so the pack's tmp_*.wav are installed under those names (OQ-M7).
set G=%TF_MP7_ADDON_DIR%
set M3OK=1
call :check "%G%\models\v_mp5.mdl" f5b48d5e8806a636a77d9c3a50eebc3ae0741353709cde62d386e8b9596163eb
call :check "%G%\models\p_mp5.mdl" abbc962ddd329651101657ddc9d0cbaa0366a5ef39764ba3e6b6d40b1c131dd5
call :check "%G%\sound\tmp_clipout.wav" a7a7628f320cea685bd10295b3d57ba732a92faf34226671c951f110146b9483
call :check "%G%\sound\tmp_clipin.wav" c1f583aee36d8f994ea7b7a82e744426899b273381139546bb66bc86faeeaaa2
call :check "%G%\sound\tmp_slideback.wav" 6da35f8b1caf35da7654598995aea1541e20e3225fc1a8b988e247aa092aa575
call :check "%TF_MP7_SOUND_DIR%\MP7-1.wav" 5d79edb13ce4a7039d1b0a09acf3f29116f9ba84d3720f6dd2184ee28f12aa88
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sprites\640hud1.spr" 1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed
call :check "%CS%\sprites\640hud4.spr" 17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d
call :check "%CS%\sprites\640hud7.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :check "%CS%\models\pshell.mdl" 5cff2c288600c5861e1fd84b64b7c9964327a4aa796ed1a578bf965d0f7691cc
call :check "%CSV%\w_9mmarclip.mdl" 85fb3214e606d12781f88847c116e59e9a3fe291ad33d744126cee97cbddf7d2
call :check "%CSV%\w_9mmarclipt.mdl" 9781029e78629e80ebdde1b61a34813fcdf551a337d158bd583d5513aef44016
if not "!M3OK!"=="1" goto mp7_skipped
call :row "%G%\models\v_mp5.mdl" "models\weapons\mp-7\v_mp-7.mdl" f5b48d5e8806a636a77d9c3a50eebc3ae0741353709cde62d386e8b9596163eb
call :row "%G%\models\p_mp5.mdl" "models\weapons\mp-7\p_mp-7.mdl" abbc962ddd329651101657ddc9d0cbaa0366a5ef39764ba3e6b6d40b1c131dd5
call :row "%G%\sound\tmp_clipout.wav" "sound\weapons\mp5_clipout.wav" a7a7628f320cea685bd10295b3d57ba732a92faf34226671c951f110146b9483
call :row "%G%\sound\tmp_clipin.wav" "sound\weapons\mp5_clipin.wav" c1f583aee36d8f994ea7b7a82e744426899b273381139546bb66bc86faeeaaa2
call :row "%G%\sound\tmp_slideback.wav" "sound\weapons\mp5_slideback.wav" 6da35f8b1caf35da7654598995aea1541e20e3225fc1a8b988e247aa092aa575
call :row "%TF_MP7_SOUND_DIR%\MP7-1.wav" "sound\weapons\mp-7\mp-7.wav" 5d79edb13ce4a7039d1b0a09acf3f29116f9ba84d3720f6dd2184ee28f12aa88
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\mp-7\dryfire_mp-7.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sprites\640hud1.spr" "sprites\weapons\mp-7\select_mp-7.spr" 1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed
call :row "%CS%\sprites\640hud4.spr" "sprites\weapons\mp-7\select-active_mp-7.spr" 17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d
call :row "%CS%\sprites\640hud7.spr" "sprites\ammo\46x30\hud_46x30.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :row "%CS%\models\pshell.mdl" "models\ammo\46x30\shell_46x30.mdl" 5cff2c288600c5861e1fd84b64b7c9964327a4aa796ed1a578bf965d0f7691cc
call :row "%CSV%\w_9mmarclip.mdl" "models\ammo\46x30\w_46x30.mdl" 85fb3214e606d12781f88847c116e59e9a3fe291ad33d744126cee97cbddf7d2
call :row "%CSV%\w_9mmarclipt.mdl" "models\ammo\46x30\w_46x30T.mdl" 9781029e78629e80ebdde1b61a34813fcdf551a337d158bd583d5513aef44016
goto mp7_done
:mp7_skipped
echo HK MP7 skipped: a source is missing or differs; no MP7 file installed
:mp7_done

rem ---- MP5 (P15au.2). The v_ and p_ models are the human's own (the "call :skin mp5-navy mp5" line at the end: build_mp5\v_mp5.mdl and p_mp5.mdl installed as models\weapons\mp5-navy\{v,p}_mp5-navy.mdl, right-handed, the named 11-animation set).
rem The sounds: the fire sound and the mechanical clicks are the human's "mp5package" download (TF_MP5_PACKAGE_DIR\sound\weapons; mp5-2.wav is byte-identical to mp5-1.wav and unused); the draw sound is
rem Counter-Strike's generic de_deploy.wav; the dry-fire click and the select icons are from the Counter-Strike install. The 9 mm HUD icon and shell come from the 9 mm ammo block (install it too).
rem The v_ model plays its sounds from baked paths weapons/mp5/mp5_<role>.wav (mp5_draw, mp5_retract, mp5_boltpull, mp5_boltrelease, mp5_clipout, mp5_clipin), so those six files stay in sound\weapons\mp5\ (NOT mp5-navy, unless the model is recompiled) and follow the model, not the
rem <role>_mp5.wav convention (accepted deviation, design D12). Stand-ins the human may replace: draw <- de_deploy.wav, retract <- mp5_safety.wav, bolt release <- mp5_boltslap.wav.
rem ALL-OR-NOTHING like the MP7: all 12 sources are checked (existence and SHA-256) first, only if all pass are the 10 files copied. A missing sound only prints a console warning in the game.
set P=%TF_MP5_PACKAGE_DIR%\sound\weapons
set M3OK=1
call :check "%P%\mp5-1.wav" f2ee7ff08b05aefe0906834b0ab7666f39404da8da2ec1bf0746c1fb7655e233
call :check "%P%\mp5_boltpull.wav" 074849452fdfac9c59b9fbf0172d1b033903f42b2736f5155c4b0babc8af6671
call :check "%P%\mp5_boltslap.wav" 48dc0c888572f5fe170f9cf3aaa9f21eaf283a7d8b9f42e94faa36de023b55ce
call :check "%P%\mp5_clipout.wav" 761fdb5d17037a10ed6ba20e77545d2301d9731eb2fc9300fcac7eb328ed4ce6
call :check "%P%\mp5_clipin.wav" 389834d96ca2ba9463ecb736e089c51b0097bfd1ec3ca8c2f6933e8d9ec1d5e8
call :check "%P%\mp5_safety.wav" a75692ac253de5e73a80041df152b326fa60b875503fe2d38888ab1196651e0e
call :check "%CS%\sound\weapons\de_deploy.wav" ee25642d00d071694c0ef8a89e75eb524ec90a79df8908df76911435571b6884
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sprites\640hud1.spr" 1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed
call :check "%CS%\sprites\640hud4.spr" 17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d
if not "!M3OK!"=="1" goto mp5_skipped
call :row "%P%\mp5-1.wav" "sound\weapons\mp5-navy\mp5-navy.wav" f2ee7ff08b05aefe0906834b0ab7666f39404da8da2ec1bf0746c1fb7655e233
call :row "%P%\mp5_boltpull.wav" "sound\weapons\mp5\mp5_boltpull.wav" 074849452fdfac9c59b9fbf0172d1b033903f42b2736f5155c4b0babc8af6671
call :row "%P%\mp5_boltslap.wav" "sound\weapons\mp5\mp5_boltrelease.wav" 48dc0c888572f5fe170f9cf3aaa9f21eaf283a7d8b9f42e94faa36de023b55ce
call :row "%P%\mp5_clipout.wav" "sound\weapons\mp5\mp5_clipout.wav" 761fdb5d17037a10ed6ba20e77545d2301d9731eb2fc9300fcac7eb328ed4ce6
call :row "%P%\mp5_clipin.wav" "sound\weapons\mp5\mp5_clipin.wav" 389834d96ca2ba9463ecb736e089c51b0097bfd1ec3ca8c2f6933e8d9ec1d5e8
call :row "%P%\mp5_safety.wav" "sound\weapons\mp5\mp5_retract.wav" a75692ac253de5e73a80041df152b326fa60b875503fe2d38888ab1196651e0e
call :row "%CS%\sound\weapons\de_deploy.wav" "sound\weapons\mp5\mp5_draw.wav" ee25642d00d071694c0ef8a89e75eb524ec90a79df8908df76911435571b6884
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\mp5-navy\dryfire_mp5-navy.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sprites\640hud1.spr" "sprites\weapons\mp5-navy\select_mp5-navy.spr" 1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed
call :row "%CS%\sprites\640hud4.spr" "sprites\weapons\mp5-navy\select-active_mp5-navy.spr" 17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d
goto mp5_done
:mp5_skipped
echo MP5 skipped: a source is missing or differs; no MP5 file installed
:mp5_done

rem ---- TMP (P15aw). The v_ and p_ models are the human's own (the "call :skin tmp" line at the end: build_tmp\v_tmp.mdl and p_tmp.mdl installed as models\weapons\tmp\{v,p}_tmp.mdl, right-handed, the named 11-animation set).
rem Every sound and icon comes from the installed Counter-Strike (human, 2026-12-10: "get the tmp sound from my installed Counter-Strike game, but the gun shoot sound will be taken from mp5-1, rename it"): the fire sound is the CS
rem mp5-1.wav renamed to sound\weapons\tmp\tmp.wav. The installed Counter-Strike has NO TMP reload sounds (its tmp-1.wav / tmp-2.wav are the suppressed fire sound the human replaced by mp5-1), so the sounds the v_ model plays from its
rem baked flat paths (weapons/tmp_clipout.wav, tmp_clipin.wav, tmp_slideback.wav) are the CS MP5's mp5_clipout / mp5_clipin / mp5_slideback under the TMP names (design D12; the MP7 download holds genuine TMP ones, in the MP7 block).
rem The dry-fire click is the CS rifle click; the select icons are the CS TMP cell of 640hud2 / 640hud5 (0 0 170 45). The 9 mm HUD icon and shell come from the 9 mm ammo block (install it too).
rem ALL-OR-NOTHING like the MP5: all 7 sources are checked (existence and SHA-256) first, only if all pass are the 7 files copied. A missing sound only prints a console warning in the game.
set M3OK=1
call :check "%CS%\sound\weapons\mp5-1.wav" f448c5ede6b657e8e54a0dc95cf4df9335e59d81c67fe623ef7849d298fac87f
call :check "%CS%\sound\weapons\mp5_clipout.wav" f357d3fd26da3ccaee2583b4b9bdb24f268d023a94863efbec034da1a8dd7d09
call :check "%CS%\sound\weapons\mp5_clipin.wav" 0dbe2052f70ee80f6f3815dc9eabb13a934caee0c3f5bdc31d107557307ae8ca
call :check "%CS%\sound\weapons\mp5_slideback.wav" d7639d5cfc915f37f723c52a1557e2be9fd6a869153740d336572d012ed99a7d
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sprites\640hud2.spr" 465187f66fa38d4fcc93a2026968af85baff09887255843126e428c02aca61d4
call :check "%CS%\sprites\640hud5.spr" 80d03d13bedf261bbe20753e26540746dc4c59addd2cce1273bf14b0d15a321c
if not "!M3OK!"=="1" goto tmp_skipped
call :row "%CS%\sound\weapons\mp5-1.wav" "sound\weapons\tmp\tmp.wav" f448c5ede6b657e8e54a0dc95cf4df9335e59d81c67fe623ef7849d298fac87f
call :row "%CS%\sound\weapons\mp5_clipout.wav" "sound\weapons\tmp_clipout.wav" f357d3fd26da3ccaee2583b4b9bdb24f268d023a94863efbec034da1a8dd7d09
call :row "%CS%\sound\weapons\mp5_clipin.wav" "sound\weapons\tmp_clipin.wav" 0dbe2052f70ee80f6f3815dc9eabb13a934caee0c3f5bdc31d107557307ae8ca
call :row "%CS%\sound\weapons\mp5_slideback.wav" "sound\weapons\tmp_slideback.wav" d7639d5cfc915f37f723c52a1557e2be9fd6a869153740d336572d012ed99a7d
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\tmp\dryfire_tmp.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sprites\640hud2.spr" "sprites\weapons\tmp\select_tmp.spr" 465187f66fa38d4fcc93a2026968af85baff09887255843126e428c02aca61d4
call :row "%CS%\sprites\640hud5.spr" "sprites\weapons\tmp\select-active_tmp.spr" 80d03d13bedf261bbe20753e26540746dc4c59addd2cce1273bf14b0d15a321c
goto tmp_done
:tmp_skipped
echo TMP skipped: a source is missing or differs; no TMP file installed
:tmp_done

rem ---- Desert Eagle (P15ay.1). The v_ and p_ models are the human's own (the "call :skin deagle" line at the end: build_deagle\v_deagle.mdl and p_deagle.mdl installed as models\weapons\deagle\{v,p}_deagle.mdl, right-handed, the named 11-animation set).
rem The v_ model was recompiled so its events play Desert-Eagle-named flat paths (weapons/deagle_draw.wav, deagle_slideforward.wav, deagle_clipout.wav, deagle_clipthrow.wav, deagle_clipin.wav; the Clipinsert event was dropped: the download has no such sound).
rem Sounds (human, 2026-12-10: "Deagle sound could be found in ...\mills_deagle_iiopn_anims\sound"): the download's deagle-1.wav is the fire sound (deagle-2.wav is byte-identical, not installed), Draw / slideforward / clipout / Clipthrow / clipin are installed under the model's names (read as data only).
rem The dry-fire click is the CS pistol click; the select icons are the CS Desert Eagle cell of 640hud10 / 640hud11 (0 90 170 45, as the Colt Python); the .50 AE HUD icon, the shell and the pick-up pair are the CS 9 mm ones under the 50ae names (CS uses pshell and the HL clip for every pistol box).
rem ALL-OR-NOTHING like the TMP: all 13 sources are checked (existence and SHA-256) first, only if all pass are the 13 files copied. A missing sound only prints a console warning in the game.
set D=%TF_DEAGLE_SOUND_DIR%
set M3OK=1
call :check "%D%\deagle-1.wav" c87c91a3862181fcfec4a19884f6ebe6481f2de78eb015ff44ccc70463cff86e
call :check "%D%\Draw.wav" 40e8037f36e4ce642d2b7825a97fa64acd1b9df051f3000bbe2518437d71850b
call :check "%D%\slideforward.wav" 12c1abe2783c3511a398a2a4b9b6c772b0aaecf12ed07fa0d9a3349befd007ed
call :check "%D%\clipout.wav" 3d2ab4009f90e3a8d46b7a0e84cfa7d997cee18762308fdb1cd51f73531a1d3e
call :check "%D%\Clipthrow.wav" 13aa19493f48bc299004333f16300029e47b234bba27f8bb3c76f0946daaa435
call :check "%D%\clipin.wav" 3e0724a38444597bab79c40fb81c1ee388d0edc3fe1ddaead4fdedf6da9bc2a6
call :check "%CS%\sound\weapons\dryfire_pistol.wav" 343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d
call :check "%CS%\sprites\640hud10.spr" 65c570f7c51618557569f4f11624744ae83cd9230fb7c80d229da2f81c55b843
call :check "%CS%\sprites\640hud11.spr" c37897eea6139c7ee0ae98fe064fb689d34c0eb2a9c42baf8aeb6d5710f2ebc7
call :check "%CS%\sprites\640hud7.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :check "%CS%\models\pshell.mdl" 5cff2c288600c5861e1fd84b64b7c9964327a4aa796ed1a578bf965d0f7691cc
call :check "%AMMO%\w_9mmclip.mdl" 2afde7ef1e3d987d203f517715dedc482768cc666c964a617990326734ee00e1
call :check "%AMMO%\w_9mmclipt.mdl" 18ce87d7f1e23f69f479a99a2e5c49ee5ea95e2712ade3b4c6496fbc172bae3d
if not "!M3OK!"=="1" goto deagle_skipped
call :row "%D%\deagle-1.wav" "sound\weapons\deagle\deagle.wav" c87c91a3862181fcfec4a19884f6ebe6481f2de78eb015ff44ccc70463cff86e
call :row "%D%\Draw.wav" "sound\weapons\deagle_draw.wav" 40e8037f36e4ce642d2b7825a97fa64acd1b9df051f3000bbe2518437d71850b
call :row "%D%\slideforward.wav" "sound\weapons\deagle_slideforward.wav" 12c1abe2783c3511a398a2a4b9b6c772b0aaecf12ed07fa0d9a3349befd007ed
call :row "%D%\clipout.wav" "sound\weapons\deagle_clipout.wav" 3d2ab4009f90e3a8d46b7a0e84cfa7d997cee18762308fdb1cd51f73531a1d3e
call :row "%D%\Clipthrow.wav" "sound\weapons\deagle_clipthrow.wav" 13aa19493f48bc299004333f16300029e47b234bba27f8bb3c76f0946daaa435
call :row "%D%\clipin.wav" "sound\weapons\deagle_clipin.wav" 3e0724a38444597bab79c40fb81c1ee388d0edc3fe1ddaead4fdedf6da9bc2a6
call :row "%CS%\sound\weapons\dryfire_pistol.wav" "sound\weapons\deagle\dryfire_deagle.wav" 343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d
call :row "%CS%\sprites\640hud10.spr" "sprites\weapons\deagle\select_deagle.spr" 65c570f7c51618557569f4f11624744ae83cd9230fb7c80d229da2f81c55b843
call :row "%CS%\sprites\640hud11.spr" "sprites\weapons\deagle\select-active_deagle.spr" c37897eea6139c7ee0ae98fe064fb689d34c0eb2a9c42baf8aeb6d5710f2ebc7
call :row "%CS%\sprites\640hud7.spr" "sprites\ammo\50ae\hud_50ae.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :row "%CS%\models\pshell.mdl" "models\ammo\50ae\shell_50ae.mdl" 5cff2c288600c5861e1fd84b64b7c9964327a4aa796ed1a578bf965d0f7691cc
call :row "%AMMO%\w_9mmclip.mdl" "models\ammo\50ae\w_50ae.mdl" 2afde7ef1e3d987d203f517715dedc482768cc666c964a617990326734ee00e1
call :row "%AMMO%\w_9mmclipt.mdl" "models\ammo\50ae\w_50aeT.mdl" 18ce87d7f1e23f69f479a99a2e5c49ee5ea95e2712ade3b4c6496fbc172bae3d
goto deagle_done
:deagle_skipped
echo Desert Eagle skipped: a source is missing or differs; no Desert Eagle file installed
:deagle_done

rem ---- Galil (P15ay.2). The v_ and p_ models are the human's own (the "call :skin galil" line at the end: build_galil\v_galil.mdl and p_galil.mdl installed as models\weapons\galil\{v,p}_galil.mdl, right-handed, the named 11-animation set).
rem The v_ model was recompiled so its events play Galil-named flat paths (weapons/galil_boltpull.wav, galil_clipout.wav, galil_clipin.wav, instead of the AK-47's ak47_* ones, which stay installed for the AK-47).
rem Sounds (human, 2026-12-16, P15br.1: the ACE 23 download "...\Downloads\ace23-galil_mrdfps\custom\Galil\sound\weapons\galil"): galil-1.wav is the fire sound, Clipout / Clipin / Boltpull are installed under the model's names (weapons/galil_clipout.wav, galil_clipin.wav, galil_boltpull.wav). galil-1, Clipout and Clipin are 16-bit stereo and are installed as 16-bit PCM mono through :convert (a 3D sound is attenuated by distance only when it is mono); Boltpull is mono and is copied. Boltforward.wav, cloth.wav and safety.wav are not played by the model and are not installed (read as data only).
rem ALL-OR-NOTHING like the Desert Eagle: all 7 sources are checked (existence and SHA-256) first, only if all pass are the 7 files installed (3 converted, 4 copied).
rem ALL-OR-NOTHING like the Desert Eagle: all 7 sources are checked (existence and SHA-256) first, only if all pass are the 7 files copied. A missing sound only prints a console warning in the game.
set D=%TF_GALIL_SOUND_DIR%
set M3OK=1
call :check "%D%\galil-1.wav" 753fbc3aebf21b52f5beaa5334bcaaf30646fd09b7a4c1cfd4fdb929af9e7598
call :check "%D%\Boltpull.wav" e740ff9229ed38d73ce57395420abb16fd12235a5f849452b16f30b80f3c655e
call :check "%D%\Clipout.wav" 242419daf79faacbce04f949debf87c1ef4250fdefe26701b5f7ee4bc3f869b9
call :check "%D%\Clipin.wav" 928b761b25eb0464eb207b2f72ba13ccbe3b153eee6880d51264f05fa4289d44
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sprites\640hud17.spr" 02e09b29df1e6f0b2c2173673a5393080cd62065bb94e3f411c82f95eb2e4aaa
call :check "%CS%\sprites\640hud18.spr" d6cad1936c57d16063fc1e0dfe85f543f46ec20209b6ccafa787c8ca260e60ee
if not "!M3OK!"=="1" goto galil_skipped
call :convert "%D%\galil-1.wav" "sound\weapons\galil\galil.wav" 753fbc3aebf21b52f5beaa5334bcaaf30646fd09b7a4c1cfd4fdb929af9e7598 f013f7e87c569bc9015e94505e89fa7e7a89e6110d5c38dd23421d86f213f9f1
call :row "%D%\Boltpull.wav" "sound\weapons\galil_boltpull.wav" e740ff9229ed38d73ce57395420abb16fd12235a5f849452b16f30b80f3c655e
call :convert "%D%\Clipout.wav" "sound\weapons\galil_clipout.wav" 242419daf79faacbce04f949debf87c1ef4250fdefe26701b5f7ee4bc3f869b9 0ad3cddd62aa17a3419f79273fdcf26715928763f0646044934f57d75579d3a5
call :convert "%D%\Clipin.wav" "sound\weapons\galil_clipin.wav" 928b761b25eb0464eb207b2f72ba13ccbe3b153eee6880d51264f05fa4289d44 dc7def1bd597585ddbe4810942f8e7daed2f141705ca6d7d0daf12e73268c11e
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\galil\dryfire_galil.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sprites\640hud17.spr" "sprites\weapons\galil\select_galil.spr" 02e09b29df1e6f0b2c2173673a5393080cd62065bb94e3f411c82f95eb2e4aaa
call :row "%CS%\sprites\640hud18.spr" "sprites\weapons\galil\select-active_galil.spr" d6cad1936c57d16063fc1e0dfe85f543f46ec20209b6ccafa787c8ca260e60ee
goto galil_done
:galil_skipped
echo Galil skipped: a source is missing or differs; no Galil file installed
:galil_done

rem ---- UMP-45 (P15bf.1). The v_ and p_ models are the human's own (the "call :skin ump-45 ump45" line at the end: build_ump45\v_ump45.mdl and p_ump45.mdl installed as models\weapons\ump-45\{v,p}_ump-45.mdl, right-handed, the named 11-animation set).
rem The v_ model plays flat sound paths of its own (weapons/ump45_boltpull.wav, ump45_boltslap.wav, ump45_clipout.wav, ump45_clipin.wav), installed under those names.
rem Sounds (human, 2026-12-15: "...\Downloads\acogump\sound\weapons\ump45"): ump45-1.wav is the fire sound; ump45_clipout, ump45_clipin and ump45-1 are 16-bit stereo and are installed as 16-bit PCM mono through :convert (a 3D sound is attenuated by distance only when it is mono);
rem ump45_boltpull and ump45_boltslap are already mono (plain rows). Not installed (the model does not play them): ump45_boltback.wav, boltpull.wav, boltrelease.wav.
rem The dry-fire click is the CS rifle click; the select and select-active icons are the same CS UMP45 cell of 640hud16 (0 0 170 45: CS uses one cell for both states); the .45 ACP HUD icon and shell come from the HK USP block (install it too).
rem ALL-OR-NOTHING like the Galil: the 7 distinct sources are checked (existence and SHA-256) first, only if all pass are the 8 files installed (3 converted, 5 copied). A missing sound only prints a console warning in the game.
set D=%TF_UMP45_SOUND_DIR%
set M3OK=1
call :check "%D%\ump45-1.wav" bca742bb3200b545b56c3dadb1e608234f1a11b806c3da80c0faae9274be5c92
call :check "%D%\ump45_clipout.wav" 356ce285f83ceb1216d95856d5985c163594c03de802a05c54dd8c342f15ac73
call :check "%D%\ump45_clipin.wav" 9327ceff96c4bb95108c3864940d4715446caef27f38af5312a76004d20c23ba
call :check "%D%\ump45_boltpull.wav" c069fa18e203b972387e24638e9ba3d49f0de45096c7f3c408ebad6347b37b9c
call :check "%D%\ump45_boltslap.wav" 095bfa8202f4cf8a968ff390d7ef9e8031d2fa6f04083900bf38e9e58700f279
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sprites\640hud16.spr" 13589fd915af580aba377f2a364de9829a39f2ea059f739967a8a5703937e549
if not "!M3OK!"=="1" goto ump45_skipped
call :convert "%D%\ump45-1.wav" "sound\weapons\ump-45\ump-45.wav" bca742bb3200b545b56c3dadb1e608234f1a11b806c3da80c0faae9274be5c92 ec384256d130ec27fb643683d9bf9cbb3d49a18538357100b714e2fe12f755b8
call :convert "%D%\ump45_clipout.wav" "sound\weapons\ump45_clipout.wav" 356ce285f83ceb1216d95856d5985c163594c03de802a05c54dd8c342f15ac73 d75208097e5529dab42ca8099841fa296abfd26c15243011bd3ef6ad54c84b00
call :convert "%D%\ump45_clipin.wav" "sound\weapons\ump45_clipin.wav" 9327ceff96c4bb95108c3864940d4715446caef27f38af5312a76004d20c23ba f3808702ef352d7e787e9af5c0be540c1683157675d4aba1d993565779183006
call :row "%D%\ump45_boltpull.wav" "sound\weapons\ump45_boltpull.wav" c069fa18e203b972387e24638e9ba3d49f0de45096c7f3c408ebad6347b37b9c
call :row "%D%\ump45_boltslap.wav" "sound\weapons\ump45_boltslap.wav" 095bfa8202f4cf8a968ff390d7ef9e8031d2fa6f04083900bf38e9e58700f279
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\ump-45\dryfire_ump-45.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sprites\640hud16.spr" "sprites\weapons\ump-45\select_ump-45.spr" 13589fd915af580aba377f2a364de9829a39f2ea059f739967a8a5703937e549
call :row "%CS%\sprites\640hud16.spr" "sprites\weapons\ump-45\select-active_ump-45.spr" 13589fd915af580aba377f2a364de9829a39f2ea059f739967a8a5703937e549
goto ump45_done
:ump45_skipped
echo UMP-45 skipped: a source is missing or differs; no UMP-45 file installed
:ump45_done
rem ---- Five-seveN (P15bl.1). The v_ and p_ models are the human's own (the "call :skin five-seven" line at the end: build_five-seven\v_five-seven.mdl and p_five-seven.mdl installed as models\weapons\five-seven\{v,p}_five-seven.mdl; since P15bx.1 the v_ is a CS:S conversion that carries the P15bu.1 viewmodel block).
rem The v_ model plays flat-folder sound paths of its own (weapons/fiveseven/fiveseven_magout.wav, fiveseven_magin.wav, fiveseven_maghit.wav, fiveseven_sliderelease.wav), installed under those names (human, 2026-12-16: the model is used as built).
rem Sounds (human, 2026-12-16: "...\Downloads\cso2_fiveseven\cso2_fiveseven\sound\weapons"): fiveseven-1.wav is the fire sound, 16-bit stereo, installed as 16-bit PCM mono; the four model sounds are already 16-bit 44.1 kHz mono (plain rows).
rem The dry-fire click is the CS pistol click; the select and select-active icons are the CS Five-SeveN cells of 640hud14 and 640hud15 (0 135 170 45); the 5.7x28 mm HUD icon and shell come from the P90 block (install it too).
rem ALL-OR-NOTHING like the UMP-45: the 7 distinct sources are checked (existence and SHA-256) first, only if all pass are the 8 files installed (1 converted, 7 copied).
set D=%TF_FIVESEVEN_SOUND_DIR%
set M3OK=1
call :check "%D%\fiveseven-1.wav" cf1b76f2ef957be55dc516bc7eb59d0e22b3479db23a95589aa3f5e6738d2a78
call :check "%D%\fiveseven_magout.wav" 9c47acde058f92352f610ae11b032a20af1fdb300d8f22aefb8823d146c6ae79
call :check "%D%\fiveseven_magin.wav" a6bfaff49d6a07134499781b32846c98b9afba0e8bc6744db29055835ccc3968
call :check "%D%\fiveseven_maghit.wav" 42ebd8387a00527089f7f3ce696c7dc5063ba65ad3571c1c878c8511926bf054
call :check "%D%\fiveseven_sliderelease.wav" 26706e57be63e5a20ef1015d8b2ce6ca74b784d69570d411f8914166d4ee2bdb
call :check "%CS%\sound\weapons\dryfire_pistol.wav" 343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d
call :check "%CS%\sprites\640hud14.spr" 553e8bbc844f30b0452336a939f122c83396cae24d194ae11c2e2c12f898a41d
call :check "%CS%\sprites\640hud15.spr" 50844dc10cb16960ddf734515b5357fd410cb10b79bc803987702b14c9ad8d66
if not "!M3OK!"=="1" goto fiveseven_skipped
call :convert "%D%\fiveseven-1.wav" "sound\weapons\five-seven\five-seven.wav" cf1b76f2ef957be55dc516bc7eb59d0e22b3479db23a95589aa3f5e6738d2a78 fd91359cfb9ac64ab1bea99b2f9511745fc42ff48578d313ab617e7303cf1a60
call :row "%D%\fiveseven_magout.wav" "sound\weapons\fiveseven\fiveseven_magout.wav" 9c47acde058f92352f610ae11b032a20af1fdb300d8f22aefb8823d146c6ae79
call :row "%D%\fiveseven_magin.wav" "sound\weapons\fiveseven\fiveseven_magin.wav" a6bfaff49d6a07134499781b32846c98b9afba0e8bc6744db29055835ccc3968
call :row "%D%\fiveseven_maghit.wav" "sound\weapons\fiveseven\fiveseven_maghit.wav" 42ebd8387a00527089f7f3ce696c7dc5063ba65ad3571c1c878c8511926bf054
call :row "%D%\fiveseven_sliderelease.wav" "sound\weapons\fiveseven\fiveseven_sliderelease.wav" 26706e57be63e5a20ef1015d8b2ce6ca74b784d69570d411f8914166d4ee2bdb
call :row "%CS%\sound\weapons\dryfire_pistol.wav" "sound\weapons\five-seven\dryfire_five-seven.wav" 343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d
call :row "%CS%\sprites\640hud14.spr" "sprites\weapons\five-seven\select_five-seven.spr" 553e8bbc844f30b0452336a939f122c83396cae24d194ae11c2e2c12f898a41d
call :row "%CS%\sprites\640hud15.spr" "sprites\weapons\five-seven\select-active_five-seven.spr" 50844dc10cb16960ddf734515b5357fd410cb10b79bc803987702b14c9ad8d66
goto fiveseven_done
:fiveseven_skipped
echo Five-seveN skipped: a source is missing or differs; no Five-seveN file installed
:fiveseven_done

rem ---- FN P90 (P13c, P15aj: the code is p-90; the v_ model is replaced by the human's, the "call :skin p-90 p90" line at the end; the download's p_ stays as p_p-90.mdl). The model download is the third-party "Short Fuse's P90 on IIopn anims" (no credits or licence file: personal use, dev install only, never committed or copied).
rem The dry-fire click, the select icons, the 5.7x28 HUD icon and the shell are from the Counter-Strike install, the pick-up pair is the Half-Life 9 mm clip (as the MP7 block).
rem ALL-OR-NOTHING like the other weapon blocks: all 14 sources are checked (existence and SHA-256) first, only if all pass are the 14 files copied.
rem The four reload / draw sounds are played by the v_ model itself from its baked path (weapons\p90_*.wav), so they keep their names. The pack's p90-1.wav (4.7 s) is the fire sound (OQ-P3).
set G=%TF_P90_ADDON_DIR%
set M3OK=1
call :check "%G%\models\v_p90.mdl" bb273dbadfcc0be33d3a008dff14c2b24cc2e8ff4f922ba718d519fa963b4926
call :check "%G%\models\p_p90.mdl" 401a14f8ff4da981f132bf12da8c992c0fad035888eb99cef7326aa80703cecc
call :check "%G%\sound\weapons\p90-1.wav" 95c114efafc82ccfba59998988e6f16625cf40e534f371130477a43be2ef77a5
call :check "%G%\sound\weapons\p90_cliprelease.wav" 33603d5d2b7bf90eb9da0d4b2b3ae76c84661739af995c7192c27b2817f98808
call :check "%G%\sound\weapons\p90_clipout.wav" a5b90befd039c7d0aae9c1f54d348bc0881facb56fdbe69b2b7471f8aae8f34d
call :check "%G%\sound\weapons\p90_clipin.wav" 504e374f257fa846c35759161db39962c5c8170ac2929696ff081466a1d76615
call :check "%G%\sound\weapons\p90_boltpull.wav" aec6a857ef5ff8d5f9fd1dba425514d7cd41f8b7a3b34dc497a910c6011b0d18
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sprites\640hud12.spr" 0439f6755839efd2dd2048f1a747a2da38bf805e167de198fc76b7332e5bf2a5
call :check "%CS%\sprites\640hud13.spr" 185f6b23b6a69bf744498bacff8752a2b0726fcc6ed3af4e7ecc13a893637d6a
call :check "%CS%\sprites\640hud7.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :check "%CS%\models\rshell.mdl" 6775dfe6c227b66d7f3f171b1066c6c0dbd7d6f64878021d7d68da2b62ed2e61
call :check "%CSV%\w_9mmarclip.mdl" 85fb3214e606d12781f88847c116e59e9a3fe291ad33d744126cee97cbddf7d2
call :check "%CSV%\w_9mmarclipt.mdl" 9781029e78629e80ebdde1b61a34813fcdf551a337d158bd583d5513aef44016
if not "!M3OK!"=="1" goto p90_skipped
call :row "%G%\models\v_p90.mdl" "models\weapons\p-90\v_p-90.mdl" bb273dbadfcc0be33d3a008dff14c2b24cc2e8ff4f922ba718d519fa963b4926
call :row "%G%\models\p_p90.mdl" "models\weapons\p-90\p_p-90.mdl" 401a14f8ff4da981f132bf12da8c992c0fad035888eb99cef7326aa80703cecc
call :row "%G%\sound\weapons\p90-1.wav" "sound\weapons\p-90\p-90.wav" 95c114efafc82ccfba59998988e6f16625cf40e534f371130477a43be2ef77a5
call :row "%G%\sound\weapons\p90_cliprelease.wav" "sound\weapons\p90_cliprelease.wav" 33603d5d2b7bf90eb9da0d4b2b3ae76c84661739af995c7192c27b2817f98808
call :row "%G%\sound\weapons\p90_clipout.wav" "sound\weapons\p90_clipout.wav" a5b90befd039c7d0aae9c1f54d348bc0881facb56fdbe69b2b7471f8aae8f34d
call :row "%G%\sound\weapons\p90_clipin.wav" "sound\weapons\p90_clipin.wav" 504e374f257fa846c35759161db39962c5c8170ac2929696ff081466a1d76615
call :row "%G%\sound\weapons\p90_boltpull.wav" "sound\weapons\p90_boltpull.wav" aec6a857ef5ff8d5f9fd1dba425514d7cd41f8b7a3b34dc497a910c6011b0d18
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\p-90\dryfire_p-90.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sprites\640hud12.spr" "sprites\weapons\p-90\select_p-90.spr" 0439f6755839efd2dd2048f1a747a2da38bf805e167de198fc76b7332e5bf2a5
call :row "%CS%\sprites\640hud13.spr" "sprites\weapons\p-90\select-active_p-90.spr" 185f6b23b6a69bf744498bacff8752a2b0726fcc6ed3af4e7ecc13a893637d6a
call :row "%CS%\sprites\640hud7.spr" "sprites\ammo\57mm\hud_57mm.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :row "%CS%\models\rshell.mdl" "models\ammo\57mm\shell_57mm.mdl" 6775dfe6c227b66d7f3f171b1066c6c0dbd7d6f64878021d7d68da2b62ed2e61
call :row "%CSV%\w_9mmarclip.mdl" "models\ammo\57mm\w_57mm.mdl" 85fb3214e606d12781f88847c116e59e9a3fe291ad33d744126cee97cbddf7d2
call :row "%CSV%\w_9mmarclipt.mdl" "models\ammo\57mm\w_57mmT.mdl" 9781029e78629e80ebdde1b61a34813fcdf551a337d158bd583d5513aef44016
goto p90_done
:p90_skipped
echo FN P90 skipped: a source is missing or differs; no P90 file installed
:p90_done

rem ---- XM1014 (P14l, P15ak: the code is xm-1014; the v_ model is replaced by the human's, the "call :skin xm-1014" line at the end; the download's p_ stays as p_xm-1014.mdl). The download is the third-party "xm1014_iiopn_xaxaxaxa" pack (no credits or licence file: personal use, dev install only, never committed or copied). Its w_xm1014.mdl and the second fire sound xm1014-2.wav are not used.
rem The draw sound de_deploy.wav, the dry-fire click and the select icons are from the Counter-Strike install; the 12-gauge HUD icon, shell and pick-up model come from the M3 block (install the M3 files too).
rem ALL-OR-NOTHING like the other weapon blocks: all 9 sources are checked (existence and SHA-256) first, only if all pass are the 9 files copied.
rem The v_ model plays three sounds from baked paths (weapons\xm1014_insertshell.wav, weapons\xm_cock.wav, weapons\de_deploy.wav), so they keep their names.
set G=%TF_XM1014_ADDON_DIR%
set M3OK=1
call :check "%G%\models\v_xm1014.mdl" 624b5b53e041e5d52decb591e9426a248b55ec3c87bff9f103f8872b0884c144
call :check "%G%\models\p_xm1014.mdl" 3315470bc5af815adf05d7baab9357649a1c006e60800047cae496047be90ded
call :check "%G%\sound\weapons\xm1014-1.wav" ca2f11e22f89108ae79b3f4b13081662132f3d48b7e2a49ff9cec76a53f79d35
call :check "%G%\sound\weapons\xm1014_insertshell.wav" 590e719162eaa306bbfad5862ef7b31d38da098e9626ccc44266f5494f0e7c7d
call :check "%G%\sound\weapons\xm_cock.wav" 60e367b2407c7649a1b0b4ac2e54f5c469e97800c92857f78b9a5c783c4e7951
call :check "%CS%\sound\weapons\de_deploy.wav" ee25642d00d071694c0ef8a89e75eb524ec90a79df8908df76911435571b6884
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sprites\640hud12.spr" 0439f6755839efd2dd2048f1a747a2da38bf805e167de198fc76b7332e5bf2a5
call :check "%CS%\sprites\640hud13.spr" 185f6b23b6a69bf744498bacff8752a2b0726fcc6ed3af4e7ecc13a893637d6a
if not "!M3OK!"=="1" goto xm1014_skipped
call :row "%G%\models\v_xm1014.mdl" "models\weapons\xm-1014\v_xm-1014.mdl" 624b5b53e041e5d52decb591e9426a248b55ec3c87bff9f103f8872b0884c144
call :row "%G%\models\p_xm1014.mdl" "models\weapons\xm-1014\p_xm-1014.mdl" 3315470bc5af815adf05d7baab9357649a1c006e60800047cae496047be90ded
call :row "%G%\sound\weapons\xm1014-1.wav" "sound\weapons\xm-1014\xm-1014.wav" ca2f11e22f89108ae79b3f4b13081662132f3d48b7e2a49ff9cec76a53f79d35
call :row "%G%\sound\weapons\xm1014_insertshell.wav" "sound\weapons\xm1014_insertshell.wav" 590e719162eaa306bbfad5862ef7b31d38da098e9626ccc44266f5494f0e7c7d
call :row "%G%\sound\weapons\xm_cock.wav" "sound\weapons\xm_cock.wav" 60e367b2407c7649a1b0b4ac2e54f5c469e97800c92857f78b9a5c783c4e7951
call :row "%CS%\sound\weapons\de_deploy.wav" "sound\weapons\de_deploy.wav" ee25642d00d071694c0ef8a89e75eb524ec90a79df8908df76911435571b6884
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\xm-1014\dryfire_xm-1014.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sprites\640hud12.spr" "sprites\weapons\xm-1014\select_xm-1014.spr" 0439f6755839efd2dd2048f1a747a2da38bf805e167de198fc76b7332e5bf2a5
call :row "%CS%\sprites\640hud13.spr" "sprites\weapons\xm-1014\select-active_xm-1014.spr" 185f6b23b6a69bf744498bacff8752a2b0726fcc6ed3af4e7ecc13a893637d6a
goto xm1014_done
:xm1014_skipped
echo XM1014 skipped: a source is missing or differs; no XM1014 file installed
:xm1014_done

rem ---- 9 mm ammo files (P14m, moved out of the Glock block by P15bw.1): the HUD icon, the shell and the pick-up pair shared by the Glock 18, MP5 and TMP. All-or-nothing, 4 plain files from the Counter-Strike install.
set M3OK=1
call :check "%CS%\sprites\640hud7.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :check "%CS%\models\pshell.mdl" 5cff2c288600c5861e1fd84b64b7c9964327a4aa796ed1a578bf965d0f7691cc
call :check "%AMMO%\w_9mmclip.mdl" 2afde7ef1e3d987d203f517715dedc482768cc666c964a617990326734ee00e1
call :check "%AMMO%\w_9mmclipt.mdl" 18ce87d7f1e23f69f479a99a2e5c49ee5ea95e2712ade3b4c6496fbc172bae3d
if not "!M3OK!"=="1" goto ninemm_skipped
call :row "%CS%\sprites\640hud7.spr" "sprites\ammo\9mm\hud_9mm.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :row "%CS%\models\pshell.mdl" "models\ammo\9mm\shell_9mm.mdl" 5cff2c288600c5861e1fd84b64b7c9964327a4aa796ed1a578bf965d0f7691cc
call :row "%AMMO%\w_9mmclip.mdl" "models\ammo\9mm\w_9mm.mdl" 2afde7ef1e3d987d203f517715dedc482768cc666c964a617990326734ee00e1
call :row "%AMMO%\w_9mmclipt.mdl" "models\ammo\9mm\w_9mmT.mdl" 18ce87d7f1e23f69f479a99a2e5c49ee5ea95e2712ade3b4c6496fbc172bae3d
goto ninemm_done
:ninemm_skipped
echo 9 mm ammo files skipped: a source is missing or differs; no 9 mm ammo file installed
:ninemm_done

rem ---- Beretta M9 (P15ca.8, human 2026-12-18; class weapon_elite, code beretta-m9). The v_ and p_ models are the human's own (the "call :skin beretta-m9" line at the end: build_beretta-m9\v_beretta-m9.mdl and p_beretta-m9.mdl installed as models\weapons\beretta-m9\{v,p}_beretta-m9.mdl; a CS:S model that carries the P15bu.1 viewmodel block).
rem The v_ model plays five sounds from baked paths (weapons/beretta-m9/beretta-m9_slideback.wav, _slideforward, _magout, _magin, _sliderelease), installed under those names. The sources are the Glock sound download: glock18-1.wav is the fire sound (16-bit mono, a plain copy), magin.wav is 16-bit 44.1 kHz stereo (installed as 16-bit PCM mono), the other four are 16-bit mono plain rows.
rem The dry-fire click is the CS pistol click; the select icons are the CS P228 cells of 640hud12 and 640hud13 (0 90 170 45, one pistol); the 9 mm HUD icon, shell and pick-up pair are the 9 mm ammo block above (install it too).
rem ALL-OR-NOTHING: the 9 distinct sources are checked (existence and SHA-256) first, only if all pass are the 9 files installed (1 converted, 8 copied).
set D=%TF_BERETTAM9_SOUND_DIR%
set M3OK=1
call :check "%D%\glock18-1.wav" 783769f6dd8cd610ff43e9295854e91a4f043dca6305151f0262b14fa60aa253
call :check "%D%\magin.wav" ca267919dc62e0e4a56a5cbea900cf81e1857962485c9cecd18b309658edd5c2
call :check "%D%\magout.wav" 1cb13196fb2352dccecbf52e922642024420000dd19e94a8fdec892b7c026699
call :check "%D%\slideback.wav" 14a99887522853140e686b04c0b1ba2e62ede3b1e4aab216bec9064bf74f647e
call :check "%D%\slideforward.wav" 01da890fc5fa9c5ffd85b4e17fddda0a0a0ea1fb71fbf807f01082c7b8030c69
call :check "%D%\sliderelease.wav" 7b538c237269018fc3fd6dcd5744c02282f863bd66ebc0f34b9b294ccd92d540
call :check "%CS%\sound\weapons\dryfire_pistol.wav" 343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d
call :check "%CS%\sprites\640hud12.spr" 0439f6755839efd2dd2048f1a747a2da38bf805e167de198fc76b7332e5bf2a5
call :check "%CS%\sprites\640hud13.spr" 185f6b23b6a69bf744498bacff8752a2b0726fcc6ed3af4e7ecc13a893637d6a
if not "!M3OK!"=="1" goto berettam9_skipped
call :row "%D%\glock18-1.wav" "sound\weapons\beretta-m9\beretta-m9.wav" 783769f6dd8cd610ff43e9295854e91a4f043dca6305151f0262b14fa60aa253
call :convert "%D%\magin.wav" "sound\weapons\beretta-m9\beretta-m9_magin.wav" ca267919dc62e0e4a56a5cbea900cf81e1857962485c9cecd18b309658edd5c2 de7326086bea92b8597ecadac67326106306e7b41e7d6e29c6fd01480e3afec1
call :row "%D%\magout.wav" "sound\weapons\beretta-m9\beretta-m9_magout.wav" 1cb13196fb2352dccecbf52e922642024420000dd19e94a8fdec892b7c026699
call :row "%D%\slideback.wav" "sound\weapons\beretta-m9\beretta-m9_slideback.wav" 14a99887522853140e686b04c0b1ba2e62ede3b1e4aab216bec9064bf74f647e
call :row "%D%\slideforward.wav" "sound\weapons\beretta-m9\beretta-m9_slideforward.wav" 01da890fc5fa9c5ffd85b4e17fddda0a0a0ea1fb71fbf807f01082c7b8030c69
call :row "%D%\sliderelease.wav" "sound\weapons\beretta-m9\beretta-m9_sliderelease.wav" 7b538c237269018fc3fd6dcd5744c02282f863bd66ebc0f34b9b294ccd92d540
call :row "%CS%\sound\weapons\dryfire_pistol.wav" "sound\weapons\beretta-m9\dryfire_beretta-m9.wav" 343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d
call :row "%CS%\sprites\640hud12.spr" "sprites\weapons\beretta-m9\select_beretta-m9.spr" 0439f6755839efd2dd2048f1a747a2da38bf805e167de198fc76b7332e5bf2a5
call :row "%CS%\sprites\640hud13.spr" "sprites\weapons\beretta-m9\select-active_beretta-m9.spr" 185f6b23b6a69bf744498bacff8752a2b0726fcc6ed3af4e7ecc13a893637d6a
goto berettam9_done
:berettam9_skipped
echo Beretta M9 skipped: a source is missing or differs; no Beretta M9 file installed
:berettam9_done

rem ---- SIG P228 (P15ca.13, human 2026-12-19; class weapon_p228, code p228). The v_ and p_ models are the human's own (the "call :skin p228" line at the end: build_p228\v_p228.mdl and p_p228.mdl installed as models\weapons\p228\{v,p}_p228.mdl; a CS:S model that carries the P15bu.1 viewmodel block).
rem The sounds are the human's PREPARED files (his copy_sounds.py output, mono 16-bit 22050 Hz) in %TF_SKINS_DIR%\build_p228\sound\weapons\p228: a second documented exception to "the build folder is read for the two .mdl files only" (every file here is a pinned row; his raw\ folder and copy_sounds.py are never read or run).
rem p228.wav is the fire sound; the v_ model plays five sounds from baked paths (weapons/p228/p228_slideback.wav, _slideforward, _clipout, _clipin, _sliderelease). p228_slidepull.wav is NOT installed: nothing plays it. The dry-fire click is the CS pistol click; the select icons are the CS P228 cells of 640hud12 and 640hud13 (0 90 170 45, the same cell the Beretta M9 uses: one secondary at a time).
rem The .357 SIG ammo files (HUD icon 640hud7, the pshell shell and the 9 mm clip pick-up pair under models\ammo\357sig) belong to this block, as the .50 AE files do to the Desert Eagle block.
rem ALL-OR-NOTHING: the 13 sources are checked (existence and SHA-256) first, only if all pass are the 13 files copied (9 weapon files and 4 .357 SIG ammo files).
set P=%TF_SKINS_DIR%\build_p228\sound\weapons\p228
set M3OK=1
call :check "%P%\p228.wav" f1b535022f3ec5ba0a72e6e7978cb8a13ba5a504b1903db8f4fbf426a295b33e
call :check "%P%\p228_slideback.wav" 3b9d1bb3652d3be08f80a2bebdce9fbaa86e34c7e9687b5b4ae5789289bb2024
call :check "%P%\p228_slideforward.wav" da8b43817d54f5995f30df4e02c62dcf4e6be10d582ffcdad3364f2ead95994c
call :check "%P%\p228_clipout.wav" cc6440b7eb2a5882a1182b93fddbc07e2d5b559149bf8ee531ee48e4445274b9
call :check "%P%\p228_clipin.wav" cd31f494b5bb6bda3c1d32701587873e13d13374d3ea8b62a5a0bfdeda061805
call :check "%P%\p228_sliderelease.wav" b22ce0997af90bfa5b11041f5c9244a059d94e12800d4d7c9e6c7daf79e145fa
call :check "%CS%\sound\weapons\dryfire_pistol.wav" 343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d
call :check "%CS%\sprites\640hud12.spr" 0439f6755839efd2dd2048f1a747a2da38bf805e167de198fc76b7332e5bf2a5
call :check "%CS%\sprites\640hud13.spr" 185f6b23b6a69bf744498bacff8752a2b0726fcc6ed3af4e7ecc13a893637d6a
call :check "%CS%\sprites\640hud7.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :check "%CS%\models\pshell.mdl" 5cff2c288600c5861e1fd84b64b7c9964327a4aa796ed1a578bf965d0f7691cc
call :check "%AMMO%\w_9mmclip.mdl" 2afde7ef1e3d987d203f517715dedc482768cc666c964a617990326734ee00e1
call :check "%AMMO%\w_9mmclipt.mdl" 18ce87d7f1e23f69f479a99a2e5c49ee5ea95e2712ade3b4c6496fbc172bae3d
if not "!M3OK!"=="1" goto p228_skipped
call :row "%P%\p228.wav" "sound\weapons\p228\p228.wav" f1b535022f3ec5ba0a72e6e7978cb8a13ba5a504b1903db8f4fbf426a295b33e
call :row "%P%\p228_slideback.wav" "sound\weapons\p228\p228_slideback.wav" 3b9d1bb3652d3be08f80a2bebdce9fbaa86e34c7e9687b5b4ae5789289bb2024
call :row "%P%\p228_slideforward.wav" "sound\weapons\p228\p228_slideforward.wav" da8b43817d54f5995f30df4e02c62dcf4e6be10d582ffcdad3364f2ead95994c
call :row "%P%\p228_clipout.wav" "sound\weapons\p228\p228_clipout.wav" cc6440b7eb2a5882a1182b93fddbc07e2d5b559149bf8ee531ee48e4445274b9
call :row "%P%\p228_clipin.wav" "sound\weapons\p228\p228_clipin.wav" cd31f494b5bb6bda3c1d32701587873e13d13374d3ea8b62a5a0bfdeda061805
call :row "%P%\p228_sliderelease.wav" "sound\weapons\p228\p228_sliderelease.wav" b22ce0997af90bfa5b11041f5c9244a059d94e12800d4d7c9e6c7daf79e145fa
call :row "%CS%\sound\weapons\dryfire_pistol.wav" "sound\weapons\p228\dryfire_p228.wav" 343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d
call :row "%CS%\sprites\640hud12.spr" "sprites\weapons\p228\select_p228.spr" 0439f6755839efd2dd2048f1a747a2da38bf805e167de198fc76b7332e5bf2a5
call :row "%CS%\sprites\640hud13.spr" "sprites\weapons\p228\select-active_p228.spr" 185f6b23b6a69bf744498bacff8752a2b0726fcc6ed3af4e7ecc13a893637d6a
call :row "%CS%\sprites\640hud7.spr" "sprites\ammo\357sig\hud_357sig.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :row "%CS%\models\pshell.mdl" "models\ammo\357sig\shell_357sig.mdl" 5cff2c288600c5861e1fd84b64b7c9964327a4aa796ed1a578bf965d0f7691cc
call :row "%AMMO%\w_9mmclip.mdl" "models\ammo\357sig\w_357sig.mdl" 2afde7ef1e3d987d203f517715dedc482768cc666c964a617990326734ee00e1
call :row "%AMMO%\w_9mmclipt.mdl" "models\ammo\357sig\w_357sigT.mdl" 18ce87d7f1e23f69f479a99a2e5c49ee5ea95e2712ade3b4c6496fbc172bae3d
goto p228_done
:p228_skipped
echo P228 skipped: a source is missing or differs; no P228 file installed
:p228_done

rem ---- Glock 18 (P15bw.1, replaces the Glock 17 of P14m / P15q). The v_ and p_ models are the human's own (the "call :skin glock-18 glock18" line at the end: build_glock18\v_glock18.mdl and p_glock18.mdl installed as models\weapons\glock-18\{v,p}_glock-18.mdl; a CS:S conversion that carries the P15bu.1 viewmodel block).
rem The v_ model plays four sounds from baked paths (weapons/glock/glock_magout.wav, glock_magin.wav, glock_maghit.wav, glock_sliderelease.wav), installed under those names (human, 2026-12-16: the model is used as built).
rem Sounds (human, 2026-12-16: "...\Downloads\cso2_glock_v1\sound"): glock18-1.wav is the fire sound, 16-bit stereo, installed as 16-bit PCM mono; the four model sounds are 16-bit 44.1 kHz mono (plain rows). glock_slideback.wav is named in the pack's sound script but not shipped and not played by the model.
rem The dry-fire click is the CS pistol click; the select icons are the CS Glock cells of 640hud1 and 640hud4 (0 45 170 45); the 9 mm HUD icon, shell and pick-up pair are the 9 mm ammo block above. The old Glock 17 files are never deleted by this script (an install of an older build keeps its glock-17 folders, unused).
rem ALL-OR-NOTHING: the 7 distinct sources are checked (existence and SHA-256) first, only if all pass are the 8 files installed (1 converted, 7 copied).
set D=%TF_GLOCK18_SOUND_DIR%
set M3OK=1
call :check "%D%\glock18-1.wav" 7706384d6c04dcf13fd91336ae2ce3165447f618a4ccb7bd11856b0f89b7dbb0
call :check "%D%\glock_magout.wav" 52e00f93d45eb75944acaa2dfaf332c21847b34a1c0601e408d78ff269540841
call :check "%D%\glock_magin.wav" d05867b1de6e1dbf9a596b5e83843a4bd6c58d3bd7accf49127abc1e77cd2214
call :check "%D%\glock_maghit.wav" 2f8f7df4fb88a61ac60338934455222b06933c8c0e7dfce81d7e85b45a551f98
call :check "%D%\glock_sliderelease.wav" 799feb762ea160cb8579d7c726d4d8086d986646fac244bc9b9c5ef4313597ff
call :check "%CS%\sound\weapons\dryfire_pistol.wav" 343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d
call :check "%CS%\sprites\640hud1.spr" 1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed
call :check "%CS%\sprites\640hud4.spr" 17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d
if not "!M3OK!"=="1" goto glock18_skipped
call :convert "%D%\glock18-1.wav" "sound\weapons\glock-18\glock-18.wav" 7706384d6c04dcf13fd91336ae2ce3165447f618a4ccb7bd11856b0f89b7dbb0 b882aef797ebe3e6b3b417ce5f1dcbea7d61b70c4dcad5157c0229db285bc14c
call :row "%D%\glock_magout.wav" "sound\weapons\glock\glock_magout.wav" 52e00f93d45eb75944acaa2dfaf332c21847b34a1c0601e408d78ff269540841
call :row "%D%\glock_magin.wav" "sound\weapons\glock\glock_magin.wav" d05867b1de6e1dbf9a596b5e83843a4bd6c58d3bd7accf49127abc1e77cd2214
call :row "%D%\glock_maghit.wav" "sound\weapons\glock\glock_maghit.wav" 2f8f7df4fb88a61ac60338934455222b06933c8c0e7dfce81d7e85b45a551f98
call :row "%D%\glock_sliderelease.wav" "sound\weapons\glock\glock_sliderelease.wav" 799feb762ea160cb8579d7c726d4d8086d986646fac244bc9b9c5ef4313597ff
call :row "%CS%\sound\weapons\dryfire_pistol.wav" "sound\weapons\glock-18\dryfire_glock-18.wav" 343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d
call :row "%CS%\sprites\640hud1.spr" "sprites\weapons\glock-18\select_glock-18.spr" 1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed
call :row "%CS%\sprites\640hud4.spr" "sprites\weapons\glock-18\select-active_glock-18.spr" 17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d
goto glock18_done
:glock18_skipped
echo Glock 18 skipped: a source is missing or differs; no Glock 18 file installed
:glock18_done

rem ---- SG 552 (P15q). The models are the human's own right-handed v_ and p_ models (no scope), copied ONLY by the "call :skin sg-552 sg552" line at the end.
rem The fire sound sg552-1.wav, the three sounds the v_ model plays from baked paths (Weapons\sg552_clipout, sg552_clipin, sg552_boltpull .wav, kept under their names),
rem the dry-fire click and the select icons are from the Counter-Strike install. The 5.56 NATO shell, HUD icon and pick-up pair come from the FAMAS block.
rem ALL-OR-NOTHING like the other weapon blocks: all 7 sources are checked (existence and SHA-256) first, only if all pass are the 7 files copied.
set M3OK=1
call :check "%CS%\sound\weapons\sg552-1.wav" a76cda6db4ebd1ab66422ad470ca1fe493bcd378ffda2f5a8463ab1af687f4a7
call :check "%CS%\sound\weapons\sg552_clipout.wav" 7250af928cb4560fc62ab8861ebad80aa11b863af5492e50107fce02204be8ce
call :check "%CS%\sound\weapons\sg552_clipin.wav" f718db26192690331bfd45945f14b9a564ffe607c6a65fadd053389c6b628571
call :check "%CS%\sound\weapons\sg552_boltpull.wav" c70e22ca226a20bd68ab974b56e2a91f91bc751c89376c83d1284fa3a17b9192
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sprites\640hud10.spr" 65c570f7c51618557569f4f11624744ae83cd9230fb7c80d229da2f81c55b843
call :check "%CS%\sprites\640hud11.spr" c37897eea6139c7ee0ae98fe064fb689d34c0eb2a9c42baf8aeb6d5710f2ebc7
if not "!M3OK!"=="1" goto sg552_skipped
call :row "%CS%\sound\weapons\sg552-1.wav" "sound\weapons\sg-552\sg-552.wav" a76cda6db4ebd1ab66422ad470ca1fe493bcd378ffda2f5a8463ab1af687f4a7
call :row "%CS%\sound\weapons\sg552_clipout.wav" "sound\weapons\sg552_clipout.wav" 7250af928cb4560fc62ab8861ebad80aa11b863af5492e50107fce02204be8ce
call :row "%CS%\sound\weapons\sg552_clipin.wav" "sound\weapons\sg552_clipin.wav" f718db26192690331bfd45945f14b9a564ffe607c6a65fadd053389c6b628571
call :row "%CS%\sound\weapons\sg552_boltpull.wav" "sound\weapons\sg552_boltpull.wav" c70e22ca226a20bd68ab974b56e2a91f91bc751c89376c83d1284fa3a17b9192
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\sg-552\dryfire_sg-552.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sprites\640hud10.spr" "sprites\weapons\sg-552\select_sg-552.spr" 65c570f7c51618557569f4f11624744ae83cd9230fb7c80d229da2f81c55b843
call :row "%CS%\sprites\640hud11.spr" "sprites\weapons\sg-552\select-active_sg-552.spr" c37897eea6139c7ee0ae98fe064fb689d34c0eb2a9c42baf8aeb6d5710f2ebc7
goto sg552_done
:sg552_skipped
echo SG 552 skipped: a source is missing or differs; no SG 552 sound or icon installed
:sg552_done

rem ---- M4A1 (P15ao). The models are the human's own right-handed v_ and p_ models (no silencer), copied ONLY by the "call :skin m4a1" line at the end.
rem The sounds come from the human's sound pack (TF_M4A1_SOUND_DIR, the pack the v_ model came from; read as data, nothing in it is run): the unsilenced shot m4a1_unsil-1.wav, and the six sounds the v_ model plays
rem from baked paths (weapons/m4a1/m4a1_Deploy, _Boltpull, _Clipout, _Magtap, _Clipin, _Boltforward .wav, kept under the model's names). The pack has no Magtap and no Boltforward file: m4a1_magin.wav plays as
rem Magtap and m4a1_boltrelease.wav as Boltforward (the human's choice, 2026-12-08). The dry-fire click and the select icons are from the Counter-Strike install. The 5.56 NATO shell, HUD icon and pick-up pair come from the FAMAS block.
rem ALL-OR-NOTHING like the other weapon blocks: all 12 sources are checked (existence and SHA-256) first, only if all pass are the 10 files copied.
set M3OK=1
call :check "%TF_M4A1_SOUND_DIR%\m4a1_unsil-1.wav" 4572a6c631f3ce0308c9ad8e21fbe48ba5b75f2a3fbb42c2d10209cf246f3a4b
call :check "%TF_M4A1_SOUND_DIR%\m4a1\m4a1_deploy.wav" 675f0d511733196c8571a58f2a9f940d6a64b0af5d24ab7297c80f5ccbddb707
call :check "%TF_M4A1_SOUND_DIR%\m4a1\m4a1_boltpull.wav" 1af502f80faca31013453627db642ae12276f6a00bfceba05780e46ccc1d6b30
call :check "%TF_M4A1_SOUND_DIR%\m4a1\m4a1_clipout.wav" 663cb048007a888e448e9c5bd21fbce231030517b3957686cd60ea9b78f1a3fe
call :check "%TF_M4A1_SOUND_DIR%\m4a1\m4a1_clipin.wav" 070856d4260075f97b210087f5dc194031242a15e8f45c5c5530590f52bcee7f
call :check "%TF_M4A1_SOUND_DIR%\m4a1\m4a1_magin.wav" 36ed160819b3c98c6387f240ed9b2cb24e480a9b7905c8173d9a79965920301c
call :check "%TF_M4A1_SOUND_DIR%\m4a1\m4a1_boltrelease.wav" 32032f7b96eb35e3a4e202f7a8b592915f55d48faec8d0e4d4e01750bbc5f986
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sprites\640hud2.spr" 465187f66fa38d4fcc93a2026968af85baff09887255843126e428c02aca61d4
call :check "%CS%\sprites\640hud5.spr" 80d03d13bedf261bbe20753e26540746dc4c59addd2cce1273bf14b0d15a321c
if not "!M3OK!"=="1" goto m4a1_skipped
call :row "%TF_M4A1_SOUND_DIR%\m4a1_unsil-1.wav" "sound\weapons\m4a1\m4a1.wav" 4572a6c631f3ce0308c9ad8e21fbe48ba5b75f2a3fbb42c2d10209cf246f3a4b
call :row "%TF_M4A1_SOUND_DIR%\m4a1\m4a1_deploy.wav" "sound\weapons\m4a1\m4a1_Deploy.wav" 675f0d511733196c8571a58f2a9f940d6a64b0af5d24ab7297c80f5ccbddb707
call :row "%TF_M4A1_SOUND_DIR%\m4a1\m4a1_boltpull.wav" "sound\weapons\m4a1\m4a1_Boltpull.wav" 1af502f80faca31013453627db642ae12276f6a00bfceba05780e46ccc1d6b30
call :row "%TF_M4A1_SOUND_DIR%\m4a1\m4a1_clipout.wav" "sound\weapons\m4a1\m4a1_Clipout.wav" 663cb048007a888e448e9c5bd21fbce231030517b3957686cd60ea9b78f1a3fe
call :row "%TF_M4A1_SOUND_DIR%\m4a1\m4a1_clipin.wav" "sound\weapons\m4a1\m4a1_Clipin.wav" 070856d4260075f97b210087f5dc194031242a15e8f45c5c5530590f52bcee7f
call :row "%TF_M4A1_SOUND_DIR%\m4a1\m4a1_magin.wav" "sound\weapons\m4a1\m4a1_Magtap.wav" 36ed160819b3c98c6387f240ed9b2cb24e480a9b7905c8173d9a79965920301c
call :row "%TF_M4A1_SOUND_DIR%\m4a1\m4a1_boltrelease.wav" "sound\weapons\m4a1\m4a1_Boltforward.wav" 32032f7b96eb35e3a4e202f7a8b592915f55d48faec8d0e4d4e01750bbc5f986
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\m4a1\dryfire_m4a1.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sprites\640hud2.spr" "sprites\weapons\m4a1\select_m4a1.spr" 465187f66fa38d4fcc93a2026968af85baff09887255843126e428c02aca61d4
call :row "%CS%\sprites\640hud5.spr" "sprites\weapons\m4a1\select-active_m4a1.spr" 80d03d13bedf261bbe20753e26540746dc4c59addd2cce1273bf14b0d15a321c
goto m4a1_done
:m4a1_skipped
echo M4A1 skipped: a source is missing or differs; no M4A1 sound or icon installed
:m4a1_done

rem ---- Scout (P15ap). The models are the human's own right-handed v_ and p_ models, copied ONLY by the "call :skin scout" line at the end (skins folder build_scout).
rem The sounds come from the pack the human named (TF_SCOUT_SOUND_DIR, "By: Ritual Ent., Ja_To_On_098/Ja_Exe/Gaben_WT", no licence: personal dev install only, never committed; read as data, nothing in it is run):
rem the shot scout_fire-1.wav, and the six sounds the v_ model plays from baked flat paths (weapons\scout_boltopen, _boltpull, _boltpush, _boltclose, _clipout, _clipin .wav, kept under the model's names).
rem The model also plays weapons\holster-1.wav and weapons\dryfire_pistol.wav on the draw: the MAC-10 block installs those (byte-identical files), so they are NOT rowed here (no two rows share a destination): install the MAC-10 files too.
rem scout_bolt.wav is not used. The dry-fire click, zoom click and select icons are from the Counter-Strike install, the scope reticle from the scopes pack; the 7.62 NATO shell, HUD icon and pick-up pair come from the Dragunov block.
rem ALL-OR-NOTHING like the other weapon blocks: all 12 sources are checked (existence and SHA-256) first, only if all pass are the 12 files copied.
set M3OK=1
call :check "%TF_SCOUT_SOUND_DIR%\scout_fire-1.wav" 37e584955664f8615ead13acc4075a4a684258d09ef6e0c6a36b2af876511e7a
call :check "%TF_SCOUT_SOUND_DIR%\scout_boltopen.wav" 34bb2010be1067368e580a8819a2f3a79380aaf183574fb8f2a5c2b4b1eddd59
call :check "%TF_SCOUT_SOUND_DIR%\scout_boltpull.wav" 69ab560d3df7de9ad4eb6cfd96c1f872351369185dbdcce117177b5b8ae100ca
call :check "%TF_SCOUT_SOUND_DIR%\scout_boltpush.wav" 8391633bb3d15df958cc49c295bc0e7fc4b653f8f3bed41d6d1db9e898619e07
call :check "%TF_SCOUT_SOUND_DIR%\scout_boltclose.wav" 02e4e20e840d4bd52e2712d2a0f313e7ae27ae8ad357d4d04a5f5febcb67e21d
call :check "%TF_SCOUT_SOUND_DIR%\scout_clipout.wav" dcada755fd6518d91925273016d9aadd32945b694ca0483267f96b281d440329
call :check "%TF_SCOUT_SOUND_DIR%\scout_clipin.wav" e5058c49dd0d2967d94b68c5bf6f502d0d273488634d66b6abaf51cd79905d13
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sound\weapons\zoom.wav" 15bc0611f8e78fb5cfa360cf1b821973cf025ea2d32db90171420804be3fd9ef
call :check "%CS%\sprites\640hud12.spr" 0439f6755839efd2dd2048f1a747a2da38bf805e167de198fc76b7332e5bf2a5
call :check "%CS%\sprites\640hud13.spr" 185f6b23b6a69bf744498bacff8752a2b0726fcc6ed3af4e7ecc13a893637d6a
call :check "%TF_SCOPE_ADDON_DIR%\scope_scout.spr" 7b5754a888497ad8900fb25fb3aba79a79349fd08534a4fdd9efb9d31614032e
if not "!M3OK!"=="1" goto scout_skipped
call :row "%TF_SCOUT_SOUND_DIR%\scout_fire-1.wav" "sound\weapons\scout\scout.wav" 37e584955664f8615ead13acc4075a4a684258d09ef6e0c6a36b2af876511e7a
call :row "%TF_SCOUT_SOUND_DIR%\scout_boltopen.wav" "sound\weapons\scout_boltopen.wav" 34bb2010be1067368e580a8819a2f3a79380aaf183574fb8f2a5c2b4b1eddd59
call :row "%TF_SCOUT_SOUND_DIR%\scout_boltpull.wav" "sound\weapons\scout_boltpull.wav" 69ab560d3df7de9ad4eb6cfd96c1f872351369185dbdcce117177b5b8ae100ca
call :row "%TF_SCOUT_SOUND_DIR%\scout_boltpush.wav" "sound\weapons\scout_boltpush.wav" 8391633bb3d15df958cc49c295bc0e7fc4b653f8f3bed41d6d1db9e898619e07
call :row "%TF_SCOUT_SOUND_DIR%\scout_boltclose.wav" "sound\weapons\scout_boltclose.wav" 02e4e20e840d4bd52e2712d2a0f313e7ae27ae8ad357d4d04a5f5febcb67e21d
call :row "%TF_SCOUT_SOUND_DIR%\scout_clipout.wav" "sound\weapons\scout_clipout.wav" dcada755fd6518d91925273016d9aadd32945b694ca0483267f96b281d440329
call :row "%TF_SCOUT_SOUND_DIR%\scout_clipin.wav" "sound\weapons\scout_clipin.wav" e5058c49dd0d2967d94b68c5bf6f502d0d273488634d66b6abaf51cd79905d13
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\scout\dryfire_scout.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sound\weapons\zoom.wav" "sound\weapons\scout\zoom_scout.wav" 15bc0611f8e78fb5cfa360cf1b821973cf025ea2d32db90171420804be3fd9ef
call :row "%CS%\sprites\640hud12.spr" "sprites\weapons\scout\select_scout.spr" 0439f6755839efd2dd2048f1a747a2da38bf805e167de198fc76b7332e5bf2a5
call :row "%CS%\sprites\640hud13.spr" "sprites\weapons\scout\select-active_scout.spr" 185f6b23b6a69bf744498bacff8752a2b0726fcc6ed3af4e7ecc13a893637d6a
call :row "%TF_SCOPE_ADDON_DIR%\scope_scout.spr" "sprites\weapons\scout\scope_scout.spr" 7b5754a888497ad8900fb25fb3aba79a79349fd08534a4fdd9efb9d31614032e
goto scout_done
:scout_skipped
echo Scout skipped: a source is missing or differs; no Scout sound, icon or reticle installed
:scout_done

rem ---- AK-47 (P14v). The download is the third-party "avto_kalash_47" pack, its "Avto_Kalash_47" folder (readme.txt: Avtomat Kalashnikova 1947, skin: wannabe, redistributed by: Zhadow!;
rem no licence: personal use, dev install only, never committed or copied). Only models\v_ak47.mdl and p_ak47.mdl are used (a reskin of the CS v_ak47: same skeleton, attachments and sequences; the w_ak47.mdl is not used, no w_ models).
rem The pack has NO sounds: the fire sound ak47-1.wav, the three sounds the v_ model plays from baked paths (weapons\ak47_clipout, ak47_clipin, ak47_boltpull .wav, kept under their names), the dry-fire click, the select icons,
rem the 7.62 HUD icon, the shell and the 7.62x39 pick-up pair are from the Counter-Strike install (as the AWP block).
rem ALL-OR-NOTHING like the other weapon blocks: all 13 sources are checked (existence and SHA-256) first, only if all pass are the 13 files copied.
rem P15u (human, 2026-12-04): the weapon code is "ak-47" (models\weapons\ak-47\{v,p}_ak-47.mdl, sound\weapons\ak-47\, sprites\weapons\ak-47\); the pack models copied
rem here are replaced by the human's right-handed models on the named 11-animation set (the "call :skin ak-47" line at the end). An install of an older build keeps its ak47\ folders, unused.
set A47=%TF_AK47_ADDON_DIR%
set M3OK=1
call :check "%A47%\models\v_ak47.mdl" 69d49b44e2a634e0e985f062a89650779748c95d4947539f4e82c6cb927fb478
call :check "%A47%\models\p_ak47.mdl" 8354eff2bf0f54c6baaa5ae24c66aec71a84d7bb2a170bb277410a1b0957e508
call :check "%CS%\sound\weapons\ak47-1.wav" 76f1f571d72c1a0c30a682b7767db1d32a8282fd555498740cdadd1b7385c61e
call :check "%CS%\sound\weapons\ak47_clipout.wav" 59870ffa5e0c1b1df7e8a5c6ab40c61dfbabe385b06877db74ae46924b55cbe1
call :check "%CS%\sound\weapons\ak47_clipin.wav" 1869420d5f9ca659f4c94e965c231e9c718ea800c2ffbf3dfe5f5f2df05ce847
call :check "%CS%\sound\weapons\ak47_boltpull.wav" 51b6133babf6ebb5b1fba00272f05e6a54fd3cc3572874558492d2d9edfdeda4
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sprites\640hud10.spr" 65c570f7c51618557569f4f11624744ae83cd9230fb7c80d229da2f81c55b843
call :check "%CS%\sprites\640hud11.spr" c37897eea6139c7ee0ae98fe064fb689d34c0eb2a9c42baf8aeb6d5710f2ebc7
call :check "%CS%\sprites\640hud7.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :check "%CS%\models\rshell.mdl" 6775dfe6c227b66d7f3f171b1066c6c0dbd7d6f64878021d7d68da2b62ed2e61
call :check "%CSV%\w_9mmarclip.mdl" 85fb3214e606d12781f88847c116e59e9a3fe291ad33d744126cee97cbddf7d2
call :check "%CSV%\w_9mmarclipt.mdl" 9781029e78629e80ebdde1b61a34813fcdf551a337d158bd583d5513aef44016
if not "!M3OK!"=="1" goto ak47_skipped
call :row "%A47%\models\v_ak47.mdl" "models\weapons\ak-47\v_ak-47.mdl" 69d49b44e2a634e0e985f062a89650779748c95d4947539f4e82c6cb927fb478
call :row "%A47%\models\p_ak47.mdl" "models\weapons\ak-47\p_ak-47.mdl" 8354eff2bf0f54c6baaa5ae24c66aec71a84d7bb2a170bb277410a1b0957e508
call :row "%CS%\sound\weapons\ak47-1.wav" "sound\weapons\ak-47\ak-47.wav" 76f1f571d72c1a0c30a682b7767db1d32a8282fd555498740cdadd1b7385c61e
call :row "%CS%\sound\weapons\ak47_clipout.wav" "sound\weapons\ak47_clipout.wav" 59870ffa5e0c1b1df7e8a5c6ab40c61dfbabe385b06877db74ae46924b55cbe1
call :row "%CS%\sound\weapons\ak47_clipin.wav" "sound\weapons\ak47_clipin.wav" 1869420d5f9ca659f4c94e965c231e9c718ea800c2ffbf3dfe5f5f2df05ce847
call :row "%CS%\sound\weapons\ak47_boltpull.wav" "sound\weapons\ak47_boltpull.wav" 51b6133babf6ebb5b1fba00272f05e6a54fd3cc3572874558492d2d9edfdeda4
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\ak-47\dryfire_ak-47.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sprites\640hud10.spr" "sprites\weapons\ak-47\select_ak-47.spr" 65c570f7c51618557569f4f11624744ae83cd9230fb7c80d229da2f81c55b843
call :row "%CS%\sprites\640hud11.spr" "sprites\weapons\ak-47\select-active_ak-47.spr" c37897eea6139c7ee0ae98fe064fb689d34c0eb2a9c42baf8aeb6d5710f2ebc7
call :row "%CS%\sprites\640hud7.spr" "sprites\ammo\762x39\hud_762x39.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :row "%CS%\models\rshell.mdl" "models\ammo\762x39\shell_762x39.mdl" 6775dfe6c227b66d7f3f171b1066c6c0dbd7d6f64878021d7d68da2b62ed2e61
call :row "%CSV%\w_9mmarclip.mdl" "models\ammo\762x39\w_762x39.mdl" 85fb3214e606d12781f88847c116e59e9a3fe291ad33d744126cee97cbddf7d2
call :row "%CSV%\w_9mmarclipt.mdl" "models\ammo\762x39\w_762x39T.mdl" 9781029e78629e80ebdde1b61a34813fcdf551a337d158bd583d5513aef44016
goto ak47_done
:ak47_skipped
echo AK-47 skipped: a source is missing or differs; no AK-47 file installed
:ak47_done

rem ---- MAC-10 (P14w; P15an: the code is mac-10, and the v_ and p_ models are replaced by the human's, the "call :skin mac-10 mac10" line at the end). The download is the third-party "m10new2" pack, its normal-sling\V_models folder (INFO.txt: Ritual Ent., Valve Soft., Ja_To_On_098 / Ja_Exe / Gaben_WT; no licence: personal use, dev install only,
rem never committed or copied). Only the 1_CSCZ (Condition Zero) textures are used, the human's choice; the other texture folders, addon_P_and_W_models, w_mac10.mdl and the whole suppresor-stock tree are not (the v_ model also holds the
rem suppressor-stock sequences 6-11, never played). The v_ model plays four sounds from baked paths (weapons\mac10_clipout, mac10_clipin, holster-1 and dryfire_pistol .wav, kept under their names). It also plays weapons\mac10_boltpull.wav,
rem the Counter Strike RED file (TF_FIREMODE_SOUND_DIR\weapons; installed by the AUG A2 block until P15w removed that block, now a row here).
rem The dry-fire click (the CS dryfire_rifle), the select icons (640hud14 / 640hud15) and the .45 ACP shell (the CS pshell) are from the Counter-Strike install; the .45 ACP HUD icon and the pick-up pair belong to the USP block.
rem ALL-OR-NOTHING like the other weapon blocks: all 12 sources are checked (existence and SHA-256) first, only if all pass are the 12 files copied.
set G=%TF_MAC10_ADDON_DIR%
set M3OK=1
call :check "%G%\1_CSCZ\czero_addon\models\v_mac10.mdl" a17e2b75de9be121b9b4ae72a5cb0d5a797bc2dc9f274adc5274e01c79b9537b
call :check "%G%\1_CSCZ\czero_addon\models\p_mac10.mdl" f75b49c43fa93d9d5f688ee709882fbb06c57bf35b211f712948728b4bd580c0
call :check "%G%\SOUNDS\czero_addon\sound\weapons\mac10-1.wav" d88d12d396385668937544afed913c55a80596753613e3b18f0b1dd193a10781
call :check "%G%\SOUNDS\czero_addon\sound\weapons\mac10_clipout.wav" b9610f261cc26c9d68c26d62c153e28a5ae24dbcade42639287678b70135ddcc
call :check "%G%\SOUNDS\czero_addon\sound\weapons\mac10_clipin.wav" c9b471955b103458f7b49c05fd922edcf6378c34dcf53a2d75b34f3c3b8b9cdf
call :check "%G%\SOUNDS\czero_addon\sound\weapons\holster-1.wav" 87cdde62dc5222308bde6a653f72ce6c2755be15baeb334c9276ee759a86e98e
call :check "%G%\SOUNDS\czero_addon\sound\weapons\dryfire_pistol.wav" 4654d350ab73509d5cb61c0065cdab18aa6095aba9a6369fe88c6f51e342d827
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sprites\640hud14.spr" 553e8bbc844f30b0452336a939f122c83396cae24d194ae11c2e2c12f898a41d
call :check "%CS%\sprites\640hud15.spr" 50844dc10cb16960ddf734515b5357fd410cb10b79bc803987702b14c9ad8d66
call :check "%CS%\models\pshell.mdl" 5cff2c288600c5861e1fd84b64b7c9964327a4aa796ed1a578bf965d0f7691cc
call :check "%TF_FIREMODE_SOUND_DIR%\weapons\mac10_boltpull.wav" 0494e2a44787f7127c29e0010fba3e2fcc3bcbdbf599887e6d95f058d8bd4d5f
if not "!M3OK!"=="1" goto mac10_skipped
call :row "%TF_FIREMODE_SOUND_DIR%\weapons\mac10_boltpull.wav" "sound\weapons\mac10_boltpull.wav" 0494e2a44787f7127c29e0010fba3e2fcc3bcbdbf599887e6d95f058d8bd4d5f
call :row "%G%\1_CSCZ\czero_addon\models\v_mac10.mdl" "models\weapons\mac-10\v_mac-10.mdl" a17e2b75de9be121b9b4ae72a5cb0d5a797bc2dc9f274adc5274e01c79b9537b
call :row "%G%\1_CSCZ\czero_addon\models\p_mac10.mdl" "models\weapons\mac-10\p_mac-10.mdl" f75b49c43fa93d9d5f688ee709882fbb06c57bf35b211f712948728b4bd580c0
call :row "%G%\SOUNDS\czero_addon\sound\weapons\mac10-1.wav" "sound\weapons\mac-10\mac-10.wav" d88d12d396385668937544afed913c55a80596753613e3b18f0b1dd193a10781
call :row "%G%\SOUNDS\czero_addon\sound\weapons\mac10_clipout.wav" "sound\weapons\mac10_clipout.wav" b9610f261cc26c9d68c26d62c153e28a5ae24dbcade42639287678b70135ddcc
call :row "%G%\SOUNDS\czero_addon\sound\weapons\mac10_clipin.wav" "sound\weapons\mac10_clipin.wav" c9b471955b103458f7b49c05fd922edcf6378c34dcf53a2d75b34f3c3b8b9cdf
call :row "%G%\SOUNDS\czero_addon\sound\weapons\holster-1.wav" "sound\weapons\holster-1.wav" 87cdde62dc5222308bde6a653f72ce6c2755be15baeb334c9276ee759a86e98e
call :row "%G%\SOUNDS\czero_addon\sound\weapons\dryfire_pistol.wav" "sound\weapons\dryfire_pistol.wav" 4654d350ab73509d5cb61c0065cdab18aa6095aba9a6369fe88c6f51e342d827
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\mac-10\dryfire_mac-10.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sprites\640hud14.spr" "sprites\weapons\mac-10\select_mac-10.spr" 553e8bbc844f30b0452336a939f122c83396cae24d194ae11c2e2c12f898a41d
call :row "%CS%\sprites\640hud15.spr" "sprites\weapons\mac-10\select-active_mac-10.spr" 50844dc10cb16960ddf734515b5357fd410cb10b79bc803987702b14c9ad8d66
call :row "%CS%\models\pshell.mdl" "models\ammo\45acp\shell_45acp.mdl" 5cff2c288600c5861e1fd84b64b7c9964327a4aa796ed1a578bf965d0f7691cc
goto mac10_done
:mac10_skipped
echo MAC-10 skipped: a source is missing or differs; no MAC-10 file installed
:mac10_done

rem ---- C4 (P15d). The v_ and p_ models are the third-party "this_cannot_be_god_until_you_relea" pack's ORIGINAL DROP (credits.txt: model "se", smoothed by mullet, skin chimp / prodigy, animations mullet edited by fub;
rem no modification, redistribution only as the original package: personal use, dev install only, never committed or copied elsewhere). w_c4.mdl, "edited drop" and "alternate textures" are not used (the human 2026-12-03:
rem the planted bomb draws p_c4 with its ground row, no w_ model). The keypad click is the pack's sounder\c4_click.wav, installed where the v_ model's events ask for it (sound\weapons\c4_click.wav, not renamed).
rem The plant, beep, disarm and explode sounds, the two HUD select sprites and the glow sprite are from the Counter-Strike install; P15e plays the sounds and the glow (imported here so the block is one unit).
rem ALL-OR-NOTHING like the other weapon blocks: all 15 sources are checked (existence and SHA-256) first, only if all pass are the 15 files copied.
set G=%TF_C4_ADDON_DIR%
set M3OK=1
call :check "%G%\original drop\v_c4.mdl" f054d00cd6c48c148765409b91e2a51a2f327e46a6dd9991b31776031fd1ae89
call :check "%G%\original drop\p_c4.mdl" f136be5df367c299048deef50aff270a51e865964606a28ca6b3c4c74e3350d6
call :check "%G%\sounder\c4_click.wav" 35696b8eb458ffb92170859659614160b30de1f4b16b9bfcd4f4620e917dfbe9
call :check "%CS%\sound\weapons\c4_plant.wav" 982c6c1d931cf26c7eed1b0129cfa35cae0384d6f875f1b89519557093bbfe1b
call :check "%CS%\sound\weapons\c4_beep1.wav" afce45457f73331e116e6b1b6596d57e59d3bd40352c1b99284aec0166eacaa5
call :check "%CS%\sound\weapons\c4_beep2.wav" 6a6d5a7b9eca859811e4917acb000a4a501c05611bd718f811a341f749fc63aa
call :check "%CS%\sound\weapons\c4_beep3.wav" 15b482ced6391b0e369b14656cacf937a74cb345060d4376175a57bdb2bfaf0a
call :check "%CS%\sound\weapons\c4_beep4.wav" e1c253472c98c811978a7703c2f2dc9065ef7f9cdd8c43ff1fdd702435fbc480
call :check "%CS%\sound\weapons\c4_beep5.wav" d0081aac58745a11b809bc64bfd066a82bca10f9c98b882b739a3b0d60808de0
call :check "%CS%\sound\weapons\c4_disarm.wav" beec0d6971c4f266218e1839d87c63065b7fd6cbdc94846a1944dfee924e75bf
call :check "%CS%\sound\weapons\c4_disarmed.wav" fc9ddd991c9bd10043d519d8d9a0d09c735183e06f4d8e654618dc0b4f3cdaad
call :check "%CS%\sound\weapons\c4_explode1.wav" 2eae6ca69fb20ee96a729ab481f2c45d926ad568f7398d4dbe8f28c1bc29b474
call :check "%CS%\sprites\640hud1.spr" 1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed
call :check "%CS%\sprites\640hud4.spr" 17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d
call :check "%CS%\sprites\ledglow.spr" 3ad8e2e3e1299f087d0fe244aa2e638f32d1bfad5445da0686ac5a55b010834e
if not "!M3OK!"=="1" goto c4_skipped
call :row "%G%\original drop\v_c4.mdl" "models\weapons\c4\v_c4.mdl" f054d00cd6c48c148765409b91e2a51a2f327e46a6dd9991b31776031fd1ae89
call :row "%G%\original drop\p_c4.mdl" "models\weapons\c4\p_c4.mdl" f136be5df367c299048deef50aff270a51e865964606a28ca6b3c4c74e3350d6
call :row "%G%\sounder\c4_click.wav" "sound\weapons\c4_click.wav" 35696b8eb458ffb92170859659614160b30de1f4b16b9bfcd4f4620e917dfbe9
call :row "%CS%\sound\weapons\c4_plant.wav" "sound\weapons\c4\plant_c4.wav" 982c6c1d931cf26c7eed1b0129cfa35cae0384d6f875f1b89519557093bbfe1b
call :row "%CS%\sound\weapons\c4_beep1.wav" "sound\weapons\c4\beep1_c4.wav" afce45457f73331e116e6b1b6596d57e59d3bd40352c1b99284aec0166eacaa5
call :row "%CS%\sound\weapons\c4_beep2.wav" "sound\weapons\c4\beep2_c4.wav" 6a6d5a7b9eca859811e4917acb000a4a501c05611bd718f811a341f749fc63aa
call :row "%CS%\sound\weapons\c4_beep3.wav" "sound\weapons\c4\beep3_c4.wav" 15b482ced6391b0e369b14656cacf937a74cb345060d4376175a57bdb2bfaf0a
call :row "%CS%\sound\weapons\c4_beep4.wav" "sound\weapons\c4\beep4_c4.wav" e1c253472c98c811978a7703c2f2dc9065ef7f9cdd8c43ff1fdd702435fbc480
call :row "%CS%\sound\weapons\c4_beep5.wav" "sound\weapons\c4\beep5_c4.wav" d0081aac58745a11b809bc64bfd066a82bca10f9c98b882b739a3b0d60808de0
call :row "%CS%\sound\weapons\c4_disarm.wav" "sound\weapons\c4\disarm_c4.wav" beec0d6971c4f266218e1839d87c63065b7fd6cbdc94846a1944dfee924e75bf
call :row "%CS%\sound\weapons\c4_disarmed.wav" "sound\weapons\c4\disarmed_c4.wav" fc9ddd991c9bd10043d519d8d9a0d09c735183e06f4d8e654618dc0b4f3cdaad
call :row "%CS%\sound\weapons\c4_explode1.wav" "sound\weapons\c4\explode_c4.wav" 2eae6ca69fb20ee96a729ab481f2c45d926ad568f7398d4dbe8f28c1bc29b474
call :row "%CS%\sprites\640hud1.spr" "sprites\weapons\c4\select_c4.spr" 1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed
call :row "%CS%\sprites\640hud4.spr" "sprites\weapons\c4\select-active_c4.spr" 17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d
call :row "%CS%\sprites\ledglow.spr" "sprites\weapons\c4\glow_c4.spr" 3ad8e2e3e1299f087d0fe244aa2e638f32d1bfad5445da0686ac5a55b010834e
goto c4_done
:c4_skipped
echo C4 skipped: a source is missing or differs; no C4 file installed
:c4_done

rem ---- Dragunov (P13d). The model download is the third-party "Sovet Dragunov" pack (the human chose Model-1; no credits or licence file, the p_ / w_ names are www.csexe.ru: personal use, dev install only,
rem never committed or copied). Its 8-bit fire sound is used (OQ-R2 alternative: the CS g3sg1-1.wav). The reload sounds, the dry-fire and zoom clicks, the select icons, the 7.62 HUD icon and the shell are from the
rem Counter-Strike install, the reticle from the high resolution scopes pack, the pick-up pair is the Half-Life 9 mm clip (as the MP7 and P90 blocks).
rem ALL-OR-NOTHING like the other weapon blocks: all 14 sources are checked (existence and SHA-256) first, only if all pass are the 14 files copied (P15df.3: the download's p_g3sg1.mdl is no longer installed: the designer's p_dragunov.mdl comes from the skins folder only).
rem The model plays three sounds from baked paths (weapons\g3sg1_clipout/clipin/boltpull.wav): the CS g3sg1_slide.wav is installed as g3sg1_boltpull.wav, the pack has none of them (OQ-D6).
rem P15ar: the v_ model installed here is replaced by the human's (the "call :skin dragunov" line at the end); the human's model plays the same three baked weapons\g3sg1_*.wav paths.
set G=%TF_DRAGUNOV_ADDON_DIR%
set M3OK=1
call :check "%G%\Model-1\v_g3sg1.mdl" 94aeb0d1986a0674032066c46a066b5ee92cc0d430ea93a4da70f7f2e2491fab
call :check "%G%\Sounds\g3sg1-1.wav" 348e66206513cc03d5ea4fe03acf94a12d2b3832408666336b32d0c2d5f09e44
call :check "%CS%\sound\weapons\g3sg1_clipout.wav" 523128273afaa928c151f46fe3f9f8d36d01bdb1fbc4118a7d80b64dea1ad1db
call :check "%CS%\sound\weapons\g3sg1_clipin.wav" 17fa44af450550c7d4a530c93c727559f99ba328d49c7e86fe7c4872460f1aa0
call :check "%CS%\sound\weapons\g3sg1_slide.wav" d392bce4d2df7a5ea644669568fa3a140519d9da7daf2b438125204d4b4cb55a
call :check "%CS%\sound\weapons\dryfire_rifle.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :check "%CS%\sound\weapons\zoom.wav" 15bc0611f8e78fb5cfa360cf1b821973cf025ea2d32db90171420804be3fd9ef
call :check "%CS%\sprites\640hud2.spr" 465187f66fa38d4fcc93a2026968af85baff09887255843126e428c02aca61d4
call :check "%CS%\sprites\640hud5.spr" 80d03d13bedf261bbe20753e26540746dc4c59addd2cce1273bf14b0d15a321c
call :check "%TF_SCOPE_ADDON_DIR%\scope_g3sg1.spr" 555f4705886b73fbe6dc6ebd2990237c8bbab3c202fc5e66181b8104b2e94c48
call :check "%CS%\sprites\640hud7.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :check "%CS%\models\rshell.mdl" 6775dfe6c227b66d7f3f171b1066c6c0dbd7d6f64878021d7d68da2b62ed2e61
call :check "%CSV%\w_9mmarclip.mdl" 85fb3214e606d12781f88847c116e59e9a3fe291ad33d744126cee97cbddf7d2
call :check "%CSV%\w_9mmarclipt.mdl" 9781029e78629e80ebdde1b61a34813fcdf551a337d158bd583d5513aef44016
if not "!M3OK!"=="1" goto dragunov_skipped
call :row "%G%\Model-1\v_g3sg1.mdl" "models\weapons\dragunov\v_dragunov.mdl" 94aeb0d1986a0674032066c46a066b5ee92cc0d430ea93a4da70f7f2e2491fab
call :row "%G%\Sounds\g3sg1-1.wav" "sound\weapons\dragunov\dragunov.wav" 348e66206513cc03d5ea4fe03acf94a12d2b3832408666336b32d0c2d5f09e44
call :row "%CS%\sound\weapons\g3sg1_clipout.wav" "sound\weapons\g3sg1_clipout.wav" 523128273afaa928c151f46fe3f9f8d36d01bdb1fbc4118a7d80b64dea1ad1db
call :row "%CS%\sound\weapons\g3sg1_clipin.wav" "sound\weapons\g3sg1_clipin.wav" 17fa44af450550c7d4a530c93c727559f99ba328d49c7e86fe7c4872460f1aa0
call :row "%CS%\sound\weapons\g3sg1_slide.wav" "sound\weapons\g3sg1_boltpull.wav" d392bce4d2df7a5ea644669568fa3a140519d9da7daf2b438125204d4b4cb55a
call :row "%CS%\sound\weapons\dryfire_rifle.wav" "sound\weapons\dragunov\dryfire_dragunov.wav" c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6
call :row "%CS%\sound\weapons\zoom.wav" "sound\weapons\dragunov\zoom_dragunov.wav" 15bc0611f8e78fb5cfa360cf1b821973cf025ea2d32db90171420804be3fd9ef
call :row "%CS%\sprites\640hud2.spr" "sprites\weapons\dragunov\select_dragunov.spr" 465187f66fa38d4fcc93a2026968af85baff09887255843126e428c02aca61d4
call :row "%CS%\sprites\640hud5.spr" "sprites\weapons\dragunov\select-active_dragunov.spr" 80d03d13bedf261bbe20753e26540746dc4c59addd2cce1273bf14b0d15a321c
call :row "%TF_SCOPE_ADDON_DIR%\scope_g3sg1.spr" "sprites\weapons\dragunov\scope_dragunov.spr" 555f4705886b73fbe6dc6ebd2990237c8bbab3c202fc5e66181b8104b2e94c48
call :row "%CS%\sprites\640hud7.spr" "sprites\ammo\762nato\hud_762nato.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :row "%CS%\models\rshell.mdl" "models\ammo\762nato\shell_762nato.mdl" 6775dfe6c227b66d7f3f171b1066c6c0dbd7d6f64878021d7d68da2b62ed2e61
call :row "%CSV%\w_9mmarclip.mdl" "models\ammo\762nato\w_762nato.mdl" 85fb3214e606d12781f88847c116e59e9a3fe291ad33d744126cee97cbddf7d2
call :row "%CSV%\w_9mmarclipt.mdl" "models\ammo\762nato\w_762natoT.mdl" 9781029e78629e80ebdde1b61a34813fcdf551a337d158bd583d5513aef44016
goto dragunov_done
:dragunov_skipped
echo Dragunov skipped: a source is missing or differs; no Dragunov file installed
:dragunov_done

rem ---- Dragunov (SVD) sounds (P15df.3). The designer's new SVD v_ model (the CS:S conversion of the "svd_40923" pack, "call :skin dragunov" at the end) plays six sounds from its sequence events under
rem weapons/dragunov/<role>_dragunov.wav: cloth, clipout, cliptap, clipin, boltpull, boltrelease (the old g3sg1_* sounds are no longer played by the model). The pack's folder name holds parentheses, which break the echo lines
rem of :check / :row inside their if-blocks: the files are first copied to a plain temporary folder (single-line commands) and read from there. The five converted files go through :convert (16-bit PCM mono, the importer's own converter,
rem whose output pins are below; cloth and clipin are byte-identical to the designer's copies); forward.wav is a plain row. ALL-OR-NOTHING like the Galil: the 6 sources are checked first, only if all pass are the 6 files installed.
set "D=%TEMP%\tf-svd-src"
if not exist "%D%" mkdir "%D%"
if exist "%TF_SVD_SOUND_DIR%\cloth.wav" xcopy /y /q "%TF_SVD_SOUND_DIR%\*.wav" "%D%\" >nul
set M3OK=1
call :check "%D%\cloth.wav" 04c1ab3b10baafdaabf7d79f4053494d041f9e6297c3d3e9d39e6191fc95c76c
call :check "%D%\clipout.wav" a42015d0735c3f667bcd672b612ea00d152d8abdeb2515109c504f1e6bb88da3
call :check "%D%\cliptap.wav" 21f6c3763bd43ed389e3b119319119326e8dfda9fd93fa3d87ad277d4a23d8b0
call :check "%D%\clipin1.wav" d67d46c3db2b02619984408204bcee1199f45ce33054d427992d37b1d6c4e0c0
call :check "%D%\back.wav" 9596b901bb43240c5b4eac5ff3e322b48b3f8344fb9b4fb4a8b267da2dab2a10
call :check "%D%\forward.wav" 77834e6637c15006ecfa9c69ba218501665e9470d46031486a1ed979a4dd0cdd
if not "!M3OK!"=="1" goto svd_skipped
call :convert "%D%\cloth.wav" "sound\weapons\dragunov\cloth_dragunov.wav" 04c1ab3b10baafdaabf7d79f4053494d041f9e6297c3d3e9d39e6191fc95c76c 4848b9cedcfc46a07397dd7130ea0e6bf336b9c6d98187c63c465196d4d14a77
call :convert "%D%\clipout.wav" "sound\weapons\dragunov\clipout_dragunov.wav" a42015d0735c3f667bcd672b612ea00d152d8abdeb2515109c504f1e6bb88da3 77639aaeb2da65837fd45d5cc9821c442301c01faa89b1aa41525e9a4323026a
call :convert "%D%\cliptap.wav" "sound\weapons\dragunov\cliptap_dragunov.wav" 21f6c3763bd43ed389e3b119319119326e8dfda9fd93fa3d87ad277d4a23d8b0 fc9fac6528e944df4d85fd8c995a100e3d8488e0574250c1b24f1ee889ee2981
call :convert "%D%\clipin1.wav" "sound\weapons\dragunov\clipin_dragunov.wav" d67d46c3db2b02619984408204bcee1199f45ce33054d427992d37b1d6c4e0c0 33769587cf7f2e476563075c8a27a38d93c071da4e872a9ca83dd6b56a237b33
call :convert "%D%\back.wav" "sound\weapons\dragunov\boltpull_dragunov.wav" 9596b901bb43240c5b4eac5ff3e322b48b3f8344fb9b4fb4a8b267da2dab2a10 89ef4891fd25de5df199666137d716a99d9b88f24d52d26e9301139146802624
call :row "%D%\forward.wav" "sound\weapons\dragunov\boltrelease_dragunov.wav" 77834e6637c15006ecfa9c69ba218501665e9470d46031486a1ed979a4dd0cdd
goto svd_done
:svd_skipped
echo Dragunov ^(SVD^) sounds skipped: a source is missing or differs; no new Dragunov sound installed
:svd_done

rem ---- The Counter-Strike player model (P12z): a single file, so no all-or-nothing group. Third-party (personal use, dev install only, never committed).
rem The destination keeps CS's layout (models\player\terror\terror.mdl) because the engine's multiplayer rule draws models\player\<model key>\<model key>.mdl: a documented exception
rem to the weapon-asset naming rule (it is not a weapon).
call :row "%TF_PLAYER_MODEL_DIR%\terror.mdl" "models\player\terror\terror.mdl" 77429810fbee2efa2fa796871832ddfcbebf0eb7b6e9846f030309f1a8235fa0

rem ---- The Counter-Strike Special Force (sas) player model (P15c): a single file in the same CS layout (models\player\sas\sas.mdl, the engine's models\player\<key>\<key>.mdl rule).
rem sas.mdl holds its 4 textures, so the texture-only sasT.mdl is not imported (the engine loads a T file only for a model with no textures). Third-party, dev install only, never committed.
call :row "%TF_PLAYER_MODEL_SAS_DIR%\sas.mdl" "models\player\sas\sas.mdl" bc6a196a22a5cd3f3924dffff620d287794984c044dcf7a0c8388a93b38a9942

rem ---- The mission-result images (P15h): the human's TFM plugin images shown at the end of a bomb-defuse round (winners mission_success, losers mission_failed), 512 x 256 32-bit TGAs with alpha.
rem ALL-OR-NOTHING: both sources are checked (existence and SHA-256) first, only if both pass are the 2 files copied (an image of one outcome only would be worse than none). The other TFM images
rem in that folder (escape, game over, team change, soldier / zombie win) belong to other TFM modes and are not imported. Third-party, dev install only, never committed.
set M3OK=1
call :check "%TF_TFM_TGA_DIR%\MISSION_MESSAGE\MISSION_SUCCESS.tga" 99e9ae81abeb00c3a4e774f6c202c4225bb5f08dda7dd1ae3610f4d35deab0d9
call :check "%TF_TFM_TGA_DIR%\MISSION_MESSAGE\MISSION_FAILED.tga" 3ab2afaab5660f200fb4e1cc1d872b69b074997c24254673f63f6b8a09f0e909
if not "!M3OK!"=="1" goto mission_skipped
call :row "%TF_TFM_TGA_DIR%\MISSION_MESSAGE\MISSION_SUCCESS.tga" "gfx\icons\missions\mission_success.tga" 99e9ae81abeb00c3a4e774f6c202c4225bb5f08dda7dd1ae3610f4d35deab0d9
call :row "%TF_TFM_TGA_DIR%\MISSION_MESSAGE\MISSION_FAILED.tga" "gfx\icons\missions\mission_failed.tga" 3ab2afaab5660f200fb4e1cc1d872b69b074997c24254673f63f6b8a09f0e909
goto mission_done
:mission_skipped
echo mission-result images skipped: a source is missing or differs; no mission image installed
:mission_done

rem ---- The kill mark images (P15ca.6): the human's TFM_EffectKiller plugin images (Counter Strike RED, personal use, dev install only, never committed), the NORMAL set only, 512 x 256 32-bit TGAs with alpha.
rem Shown for a kill (kill_1 .. kill_8 streak, headshot, knife_kill, grenade_kill, first_kill, last_kill, revenge) and for a bomb plant / defuse (set_c4, defused_c4), as gfx\icons\killmarks\<name>.tga in lower case. GRENADE_KILL1.tga (an unused variant) and the rank folders are not imported.
rem ALL-OR-NOTHING: the 16 sources are checked (existence and SHA-256) first, only if all pass are the 16 files copied (a mark of one kind missing would be worse than none).
set M3OK=1
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_1.tga" 24466953c600757c55e13360bf260a9874aa2065e155436fa734d0acff665b58
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_2.tga" 4a7b907c7d7aa36e631edc163b3e7e5850727d5807a632d48c32f414b0c4582f
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_3.tga" 6af56d78dad6fde2ff83c57c81f7cc6c6990e5b57149038a9661d49e57436632
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_4.tga" d275663ee299754bec71d3e39083970d205038840aa01a2a867d2d030df02da6
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_5.tga" 210cfa8db51b7ea007bf537beddf3543ed32d644c3069559087ec258abe839dd
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_6.tga" c4d4b6e3d8084d21ab49b068877cc9d1b9709faf7a1545a71b5a77655f856d6f
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_7.tga" ff489d0775144623388862b3289ecc0c679b8abad36c4f75be9e366535b84495
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_8.tga" 5dc7fce5f4757a20ebe694eb0466c5c13454990cfbe211c7876d590ffec8fde4
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\HEADSHOT.tga" e6c273532fec1b8e036a205302ffa23bee0d64e64614bca9ae6ab26c045572d1
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KNIFE_KILL.tga" 777fdb2c325dc8f36165de0f22aa40ed73e1aa2ebed094a0f4120583ec215e8b
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\GRENADE_KILL.tga" c34226db48520a93770c6a4a668f4c05b5f54c8c9ff3a1cdde49c4b8926c9ad5
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\FIRST_KILL.tga" dc1aa2705ea839d8a2c3bb783a8f930ac347e4de577b2004b1c7a47958dbd6f5
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\LAST_KILL.tga" 872edf9b5892a063b9873f7d530e9e76ab255232bb22a2fc99dedab413a712ba
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\REVENGE.tga" 9547b5bd6c4c61dc66d1dcade26e0c1bb065c56077d63a069f11967076e27706
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\SET_C4.tga" 7d9f946b57d1c84751344dd8d859c9354301327239cd79513401f16b8f045310
call :check "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\DEFUSED_C4.tga" 06b79acfae935b09516600c2706bb8b3f514dff12101f801ff64981eb0839a07
if not "!M3OK!"=="1" goto killmark_skipped
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_1.tga" "gfx\icons\killmarks\kill_1.tga" 24466953c600757c55e13360bf260a9874aa2065e155436fa734d0acff665b58
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_2.tga" "gfx\icons\killmarks\kill_2.tga" 4a7b907c7d7aa36e631edc163b3e7e5850727d5807a632d48c32f414b0c4582f
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_3.tga" "gfx\icons\killmarks\kill_3.tga" 6af56d78dad6fde2ff83c57c81f7cc6c6990e5b57149038a9661d49e57436632
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_4.tga" "gfx\icons\killmarks\kill_4.tga" d275663ee299754bec71d3e39083970d205038840aa01a2a867d2d030df02da6
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_5.tga" "gfx\icons\killmarks\kill_5.tga" 210cfa8db51b7ea007bf537beddf3543ed32d644c3069559087ec258abe839dd
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_6.tga" "gfx\icons\killmarks\kill_6.tga" c4d4b6e3d8084d21ab49b068877cc9d1b9709faf7a1545a71b5a77655f856d6f
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_7.tga" "gfx\icons\killmarks\kill_7.tga" ff489d0775144623388862b3289ecc0c679b8abad36c4f75be9e366535b84495
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KILL_8.tga" "gfx\icons\killmarks\kill_8.tga" 5dc7fce5f4757a20ebe694eb0466c5c13454990cfbe211c7876d590ffec8fde4
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\HEADSHOT.tga" "gfx\icons\killmarks\headshot.tga" e6c273532fec1b8e036a205302ffa23bee0d64e64614bca9ae6ab26c045572d1
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\KNIFE_KILL.tga" "gfx\icons\killmarks\knife_kill.tga" 777fdb2c325dc8f36165de0f22aa40ed73e1aa2ebed094a0f4120583ec215e8b
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\GRENADE_KILL.tga" "gfx\icons\killmarks\grenade_kill.tga" c34226db48520a93770c6a4a668f4c05b5f54c8c9ff3a1cdde49c4b8926c9ad5
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\FIRST_KILL.tga" "gfx\icons\killmarks\first_kill.tga" dc1aa2705ea839d8a2c3bb783a8f930ac347e4de577b2004b1c7a47958dbd6f5
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\LAST_KILL.tga" "gfx\icons\killmarks\last_kill.tga" 872edf9b5892a063b9873f7d530e9e76ab255232bb22a2fc99dedab413a712ba
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\REVENGE.tga" "gfx\icons\killmarks\revenge.tga" 9547b5bd6c4c61dc66d1dcade26e0c1bb065c56077d63a069f11967076e27706
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\SET_C4.tga" "gfx\icons\killmarks\set_c4.tga" 7d9f946b57d1c84751344dd8d859c9354301327239cd79513401f16b8f045310
call :row "%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\DEFUSED_C4.tga" "gfx\icons\killmarks\defused_c4.tga" 06b79acfae935b09516600c2706bb8b3f514dff12101f801ff64981eb0839a07
goto killmark_done
:killmark_skipped
echo kill-mark images skipped: a source is missing or differs; no kill mark installed
:killmark_done

rem ---- Test map de_dust2_cz (P14a): the Condition Zero Dust II. Original names kept (the map's wad and skyname keys and the props' entity keys require them).
rem ALL-OR-NOTHING like the weapon blocks: all 13 sources are checked (existence and SHA-256) first, only if all pass are the 13 files copied (a BSP without its WAD is worse than none).
rem Not imported (P14a Q4): the detail textures (not in the download), the CZ bot file de_dust2_cz.nav (SyPB waypoints are used), the overview and the briefing (the minimap is built from the BSP).
rem czritual_standard.wad supplies no texture but is named in the map's wad key, so it is imported to match the map. halflife.wad (3 textures) is read from the Half-Life base.
set D=%TF_MAP_DUST2CZ_DIR%
set M3OK=1
call :check "%D%\maps\de_dust2_cz.bsp" 06e1246e6481387fa996630c294fd2598986c5de832361081c4fc703b00f2f0c
call :check "%D%\czde_dust.wad" 998663bb87745509fdad6b3351d5d826f4014035190f1b5b7e7aaeb6ed48cccb
call :check "%D%\czritual_standard.wad" 9b9f86fea7d4a533c17c0b36989150c266d0b61f1e543eded3cf420aa8a9a0f1
call :check "%D%\gfx\env\dustUP.tga" c5d1a0fb396d0ffc25ac4952d4edca54804b6391bb599a2b399dffefc9eb95df
call :check "%D%\gfx\env\dustDN.tga" fbeea2b37b440aa44a8a000416067ec25c40f3382f858a6b2ae8625a98e8e4da
call :check "%D%\gfx\env\dustLF.tga" 37907cc65755c0400fb1a9a1bf7613a57bb42fe52544295ce0de6b38c0a0de0c
call :check "%D%\gfx\env\dustRT.tga" af83aecc911d9828c447a444e4f542f62f74705f470d2c140b3044985b4f82df
call :check "%D%\gfx\env\dustFT.tga" a4472e9d849f67c9703baa146c2617583a476a38c434673ff2d2fbbba4eeb851
call :check "%D%\gfx\env\dustBK.tga" 9fd47eac51e4c41dfaf7a4b40cdfc45724325a8ca424e5020f952d128aee1be7
call :check "%D%\models\props\du_awn128x208.mdl" d47bcdcc5198cc1c8426ec107671d768f288d64eb84489c143891a1e21180f1c
call :check "%D%\models\props\du_awn212x208.mdl" c658b9186f1b04de7f5eefbef46eaec8c27659db8d7c7715d838d01397f1ee7b
call :check "%D%\models\props\du_awn236x208.mdl" e125ab86dd2e3e35da130836e46232c0f30fd3ab30766de7c5344b4e2421d951
call :check "%D%\models\props\du_barl2.mdl" 31ba8066a868966bde9959b5be4bd79170147761445da5ff4a6ccd2d19d39f59
if not "!M3OK!"=="1" goto d2cz_skipped
call :row "%D%\maps\de_dust2_cz.bsp" "maps\de_dust2_cz.bsp" 06e1246e6481387fa996630c294fd2598986c5de832361081c4fc703b00f2f0c
call :row "%D%\czde_dust.wad" "czde_dust.wad" 998663bb87745509fdad6b3351d5d826f4014035190f1b5b7e7aaeb6ed48cccb
call :row "%D%\czritual_standard.wad" "czritual_standard.wad" 9b9f86fea7d4a533c17c0b36989150c266d0b61f1e543eded3cf420aa8a9a0f1
call :row "%D%\gfx\env\dustUP.tga" "gfx\env\dustUP.tga" c5d1a0fb396d0ffc25ac4952d4edca54804b6391bb599a2b399dffefc9eb95df
call :row "%D%\gfx\env\dustDN.tga" "gfx\env\dustDN.tga" fbeea2b37b440aa44a8a000416067ec25c40f3382f858a6b2ae8625a98e8e4da
call :row "%D%\gfx\env\dustLF.tga" "gfx\env\dustLF.tga" 37907cc65755c0400fb1a9a1bf7613a57bb42fe52544295ce0de6b38c0a0de0c
call :row "%D%\gfx\env\dustRT.tga" "gfx\env\dustRT.tga" af83aecc911d9828c447a444e4f542f62f74705f470d2c140b3044985b4f82df
call :row "%D%\gfx\env\dustFT.tga" "gfx\env\dustFT.tga" a4472e9d849f67c9703baa146c2617583a476a38c434673ff2d2fbbba4eeb851
call :row "%D%\gfx\env\dustBK.tga" "gfx\env\dustBK.tga" 9fd47eac51e4c41dfaf7a4b40cdfc45724325a8ca424e5020f952d128aee1be7
call :row "%D%\models\props\du_awn128x208.mdl" "models\props\du_awn128x208.mdl" d47bcdcc5198cc1c8426ec107671d768f288d64eb84489c143891a1e21180f1c
call :row "%D%\models\props\du_awn212x208.mdl" "models\props\du_awn212x208.mdl" c658b9186f1b04de7f5eefbef46eaec8c27659db8d7c7715d838d01397f1ee7b
call :row "%D%\models\props\du_awn236x208.mdl" "models\props\du_awn236x208.mdl" e125ab86dd2e3e35da130836e46232c0f30fd3ab30766de7c5344b4e2421d951
call :row "%D%\models\props\du_barl2.mdl" "models\props\du_barl2.mdl" 31ba8066a868966bde9959b5be4bd79170147761445da5ff4a6ccd2d19d39f59
goto d2cz_done
:d2cz_skipped
echo de_dust2_cz skipped: a source is missing or differs; no de_dust2_cz map file installed
:d2cz_done
rem The SyPB waypoint file (Apache-2.0, github.com/CCNHsK-Dev/SyPB_Waypoint, Waypoints/de_dust2_cz.pwf) sits next to its map; its own unit so a missing download does not block the map.
rem 2026-12-24 (plan dust2cz-waypoint-climbs): the pinned file is the SyPB original edited by scripts\assets\dust2cz_climbs.py (2 climbs edited, +4 nodes: 481 nodes). The original (sha256 67888927203d89357ffddae28f33507b508a0aff5abc68c30d2052c5957bcb70) is kept next to it as de_dust2_cz.pwf.orig-2026-12-24. To rebuild the pinned file: python -I scripts\assets\dust2cz_climbs.py ORIGINAL.pwf PATCHED.pwf
call :row "%TF_NAV_WAYPOINT_DIR%\de_dust2_cz.pwf" "maps\de_dust2_cz.pwf" 3490458829af256a46159fde6944cf9d2476994efb8106e4a7bedcb9c6865eec
rem P15bk.1: the CSDM 2.1.2 spawn point files (data read by the game in team deathmatch and free-for-all). The evidence map's file is a pinned row, the rest a bounded bulk copy.
call :row "%TF_CSDM_SPAWNS_DIR%\de_dust2_cz.spawns.cfg" "maps\de_dust2_cz.spawns.cfg" 8960de46e8d82273b833a6054498296978211a29735224547fede15fb224a6b4
call :csdmspawns

rem ---- Test map as_oilrig (P15ba.1): the Condition Zero VIP assassination map. ALL-OR-NOTHING (10 files): the BSP, tswad.wad (27 textures; the other 28 are in the
rem HL base halflife.wad / liquids.wad), the blue sky (6 tga) and the helicopter model orange.mdl with its texture file orangeT.mdl (the engine appends T to the name; without it the renderer crashes on the model). Not imported: as_oilrig.nav (CZ bots; SyPB waypoints are used),
rem as_oilrig.txt (briefing), the six ambient sounds (HL sounds in the P11k quarantine, OQ-1.1). The bluebk row has the same destination and hash as the fy_dust_c11 one (harmless, kept so the unit stands alone).
set Z=%TF_CZ_ROOT%\cstrike
set M3OK=1
call :check "%Z%\maps\as_oilrig.bsp" 132f48a1cac7aba9e48fae2db24e5d810223bf13ae3bacabca76aa8e39d1638f
call :check "%Z%\tswad.wad" 4cb59442fd0310d4dc601c626a5dfdaf1995a0f89412989819911d7107b70c30
call :check "%Z%\gfx\env\bluebk.tga" 7010077572958f1dde891e9bc610b871ecaee03a61091efe7f76ea1b96403542
call :check "%Z%\gfx\env\bluedn.tga" 7ff8e3cefd6533b519f54647109b406cadb39488dfbd2ba0761223cb7eb15014
call :check "%Z%\gfx\env\blueft.tga" 28dcfda74548cd8483c74f0c1c89ebd0bdff71c90910d92f44a8ef8a80d7107e
call :check "%Z%\gfx\env\bluelf.tga" bebcbb243a31a4be1165c7279f2de6c0271c20d448a5f8bad8d9178f04ebd20c
call :check "%Z%\gfx\env\bluert.tga" 65011f382aba0b59a926bae42de4e287b84c7e015033bcd3e06e28a54681861a
call :check "%Z%\gfx\env\blueup.tga" 7feade919622dca601b48cf9f4ae22f22f17c8cbd5c3ab4784c56c98741a7c58
call :check "%Z%\models\orange.mdl" a0d966a613a07719f3c16a16dc56e066e67a37f783004a6b98d0606a7d7b7c2e
call :check "%Z%\models\orangeT.mdl" 1af4daafab2661cea253dd1c5f5cce5d7144d56cb76706820773c678cac8ee35
if not "!M3OK!"=="1" goto asoil_skipped
call :row "%Z%\maps\as_oilrig.bsp" "maps\as_oilrig.bsp" 132f48a1cac7aba9e48fae2db24e5d810223bf13ae3bacabca76aa8e39d1638f
call :row "%Z%\tswad.wad" "tswad.wad" 4cb59442fd0310d4dc601c626a5dfdaf1995a0f89412989819911d7107b70c30
call :row "%Z%\gfx\env\bluebk.tga" "gfx\env\bluebk.tga" 7010077572958f1dde891e9bc610b871ecaee03a61091efe7f76ea1b96403542
call :row "%Z%\gfx\env\bluedn.tga" "gfx\env\bluedn.tga" 7ff8e3cefd6533b519f54647109b406cadb39488dfbd2ba0761223cb7eb15014
call :row "%Z%\gfx\env\blueft.tga" "gfx\env\blueft.tga" 28dcfda74548cd8483c74f0c1c89ebd0bdff71c90910d92f44a8ef8a80d7107e
call :row "%Z%\gfx\env\bluelf.tga" "gfx\env\bluelf.tga" bebcbb243a31a4be1165c7279f2de6c0271c20d448a5f8bad8d9178f04ebd20c
call :row "%Z%\gfx\env\bluert.tga" "gfx\env\bluert.tga" 65011f382aba0b59a926bae42de4e287b84c7e015033bcd3e06e28a54681861a
call :row "%Z%\gfx\env\blueup.tga" "gfx\env\blueup.tga" 7feade919622dca601b48cf9f4ae22f22f17c8cbd5c3ab4784c56c98741a7c58
call :row "%Z%\models\orange.mdl" "models\orange.mdl" a0d966a613a07719f3c16a16dc56e066e67a37f783004a6b98d0606a7d7b7c2e
call :row "%Z%\models\orangeT.mdl" "models\orangeT.mdl" 1af4daafab2661cea253dd1c5f5cce5d7144d56cb76706820773c678cac8ee35
goto asoil_done
:asoil_skipped
echo as_oilrig skipped: a source is missing or differs (TF_CZ_ROOT=%TF_CZ_ROOT%); no as_oilrig map file installed
:asoil_done
rem the VIP player model (CS layout models\player\vip\vip.mdl, a documented exception like terror / sas; the engine draws models/player/<key>/<key>.mdl), a plain row: a missing model does not block the map
call :row "%Z%\models\player\vip\vip.mdl" "models\player\vip\vip.mdl" bb32c89556f0dd19a178008d20046b288415a8c680c3b87d7e71ba178b09aff0
rem the SyPB waypoint (Apache-2.0, github.com/CCNHsK-Dev/SyPB_Waypoint, Waypoints/as_oilrig.pwf, 487 nodes), a plain row next to its map
if not exist "%TF_NAV_WAYPOINT_DIR%\as_oilrig.pwf" echo as_oilrig.pwf is missing: download https://raw.githubusercontent.com/CCNHsK-Dev/SyPB_Waypoint/main/Waypoints/as_oilrig.pwf into %TF_NAV_WAYPOINT_DIR%
call :row "%TF_NAV_WAYPOINT_DIR%\as_oilrig.pwf" "maps\as_oilrig.pwf" 190e134f2fe187fd7570da33cae2832a616630e1163087c62ea9173627041b17
rem The Counter-Strike decals.wad (Q2, decided by the human): it carries the bombsite decals {siteA / {siteB and all 222 Half-Life decal names. A game-folder decals.wad replaces the Half-Life one on EVERY map.
call :row "%CS%\decals.wad" "decals.wad" c9e852b60197177f1e6f54992c3f0e886425ab6e6cafe9f1b1e5e6b3bf80850c
rem P15by.1: the CZ maps with a SyPB waypoint (after the blocks above, whose files they depend on: cs_dust.wad, the dust sky, czde_dust.wad, czritual_standard.wad).
call :czmaps
rem P15ck.3: the dynamic-weather skies (14 slots, gfx\env\tf_<slot><side>.tga) from scripts\assets\tf-skies.tsv: a manifest block like the CZ maps, not counted in the total; its exit codes 6 / 7 set the mismatch / missing flags
call :skies
rem P15ck.5: the weather sounds (Counter Strike RED ambience, read as data only): the rain and wind loops (cue-looped wavs) and the three thunder sounds P15ck.7 plays; plain rows, each on its own (a missing file means silence in game)
call :row "%TF_MAP_DUST2CZ_DIR%\sound\ambience\rain.wav" "sound\weather\rain.wav" d7331bc0182ee4dbbcba2e194fe61b97c9c328a2535ea0efd4a877cd443bd59d
call :row "%TF_MAP_DUST2CZ_DIR%\sound\ambience\wind.wav" "sound\weather\wind.wav" 33ff939566a1f1898f07d1769c2c1453fd684c4520f07f510fc78904e04671a5
call :row "%TF_MAP_DUST2CZ_DIR%\sound\ambience\coldwind_1.wav" "sound\weather\coldwind.wav" 417ab4f3203835a5c96631a3194ddae06010ac017a98e3d95b9ad360efa7adb2
call :row "%TF_MAP_DUST2CZ_DIR%\sound\ambience\thunder1.wav" "sound\weather\thunder1.wav" b8caa1f5f67bbb74585134a34ac01e81876d39ce3f0daba88216b30c8d0717b6
call :row "%TF_MAP_DUST2CZ_DIR%\sound\ambience\thunder2.wav" "sound\weather\thunder2.wav" 5977bc3a0fee708bdfa92749e64fea6e81b8f9c3f3a7408e5195e1f3a58851ad
call :row "%TF_MAP_DUST2CZ_DIR%\sound\ambience\thunder_clap.wav" "sound\weather\thunder_clap.wav" 859977b51bbda6e28f111a5b030e27d969f86d56c0f621a5a0f488067f31a469
rem P14c: the Opposing Force Male Black Ops Assassin (CBG HQ edition, one file, textures inside), new models\npc\<code>\<code>.mdl convention
call :row "%TF_BLACKOPS_MODEL_DIR%\massn.mdl" "models\npc\blackops\blackops.mdl" cbb8831c211adb8f669524ddf0343aa29ce2ab1debf041257ea24bf0850d617f
rem P14r: the zombie (P14r, Zombie Plague download: the player model and the pain / death / idle sounds; the knife swing and hit sounds come from the Counter-Strike install), models\npc\zombie and sound\npc\zombie. Plain rows: each file on its own.
set "ZS=%TF_ZOMBIE_DIR%\sound\zombie_plague"
call :row "%TF_ZOMBIE_DIR%\models\player\zombie\zombie.mdl" "models\npc\zombie\zombie.mdl" e1b2a27420db72c6b37f23f699544c69f032c14d2e8eb05fd56f2544d37c43c4
rem P15ci.7: the same file is the Zombie game play's player model (tactical-force\models\player\zombie): without it the engine finds the stock Half-Life player zombie in the valve folder
call :row "%TF_ZOMBIE_DIR%\models\player\zombie\zombie.mdl" "models\player\zombie\zombie.mdl" e1b2a27420db72c6b37f23f699544c69f032c14d2e8eb05fd56f2544d37c43c4
call :row "%ZS%\zombie_pain1.wav" "sound\npc\zombie\zombie_pain1.wav" e435d2b9904c0b05d680609b40e9ed5f69aa4e67005630dcb5fbba558e6f5ac7
call :row "%ZS%\zombie_pain2.wav" "sound\npc\zombie\zombie_pain2.wav" 516d0e26d6f9efc3cd160337557483dd8ce89e75cfb85900f518d723aac1f357
call :row "%ZS%\zombie_pain3.wav" "sound\npc\zombie\zombie_pain3.wav" e09eb401433d17498b0b7055ccdf4f265f26d39457a93e5ecadb6bfc43a56e10
call :row "%ZS%\zombie_pain4.wav" "sound\npc\zombie\zombie_pain4.wav" 29baf330a22c25aa5523d9132ee46e77ece7868616d05daac91686d88c81c570
call :row "%ZS%\zombie_pain5.wav" "sound\npc\zombie\zombie_pain5.wav" ea469ae74d92dafe6f4da1c19be86994f8e3360882d102c4086dfb6ee477b7d4
call :row "%ZS%\zombie_die1.wav" "sound\npc\zombie\zombie_die1.wav" 318ccc618231f6792a3513d80b83c55aa0d3292b9e6fc2020964a1950303da44
call :row "%ZS%\zombie_die2.wav" "sound\npc\zombie\zombie_die2.wav" a72845f93a0fdfb7b0eafddbd2e6fca98b09582a099c83f177dcc5162b8c4c46
call :row "%ZS%\zombie_die3.wav" "sound\npc\zombie\zombie_die3.wav" 1b2ae085f497b7e801a4bfc18d2b61ab7afa6a5e44530d25b5f1793bc55b734d
call :row "%ZS%\zombie_die4.wav" "sound\npc\zombie\zombie_die4.wav" 60cd1690f269e5f1536a08bbe2d282a39f33441a5edf00c84e58939254fe4df9
call :row "%ZS%\zombie_die5.wav" "sound\npc\zombie\zombie_die5.wav" 88ec9be5e12f559a176b83508a97587c52494fa5752a5bac17ed33ca1a4430b3
call :row "%ZS%\zombie_brains1.wav" "sound\npc\zombie\zombie_brains1.wav" 109a5ab0bae94081e29dcbe580b8b1784ce41f1b7b0aeeb1ce7051448817f2a7
call :row "%ZS%\zombie_brains2.wav" "sound\npc\zombie\zombie_brains2.wav" 95e459ab23f802259fc237c73fed6aa2da66578d14374b728f80bb5a16c4c9e8
call :row "%ZS%\zombie_madness1.wav" "sound\npc\zombie\zombie_madness1.wav" b9bd5367dd76b175e3848622378d30f2b3c41ee8565d9c26f82689e73e31ca43
call :row "%CS%\sound\weapons\knife_slash1.wav" "sound\npc\zombie\knife_slash1.wav" 40b8adb712883d3895890578b249d5e2334f3d5816cd958f2933c36a454f7149
call :row "%CS%\sound\weapons\knife_slash2.wav" "sound\npc\zombie\knife_slash2.wav" d757123a07a381749034c03d305e946a129e8acac315210babbd1271e8d36818
call :row "%CS%\sound\weapons\knife_hit1.wav" "sound\npc\zombie\knife_hit1.wav" b719152bff78b8a13ae12110308be3c2747d1f836fe18de64c34945126c722fa
call :row "%CS%\sound\weapons\knife_hit2.wav" "sound\npc\zombie\knife_hit2.wav" 7c61fe404910abbc2a007865606fb34ee265deb1c7391c00ad9c5291acc10c0c
call :row "%CS%\sound\weapons\knife_hit3.wav" "sound\npc\zombie\knife_hit3.wav" 16cef29b959affed7f56a69ce09306d17638d36a96d2e1f0e6fe66c9a17376ec
call :row "%CS%\sound\weapons\knife_hit4.wav" "sound\npc\zombie\knife_hit4.wav" 49aab2b56de7e926bb6a4312fbfc94ff2479bdfe216eb1187c1f7693614e73ec
call :row "%CS%\sound\weapons\knife_stab.wav" "sound\npc\zombie\knife_stab.wav" 84b8e8acd0e311a59c526bd41f6948139a8922c0d5a3e4eaf10a6ecd29ccb562
call :row "%CS%\sound\weapons\knife_hitwall1.wav" "sound\npc\zombie\knife_hitwall1.wav" 8f04f1a580f13c21b02b8beaa8de9894ba69d9ee70e87fbb1197f011d556d82a

rem P15ci.2 (the Classic zombie of the Zombie game play): the same Zombie Plague model also as the PLAYER model (the engine draws models\player\<key>\<key>.mdl, the terror / sas exception), plain row, same SHA-256 as the NPC row above;
rem the TFM (Counter Strike RED) hand and regain sounds under sound\zombie\classic\ (the code-based layout sound\zombie\<class>\<role>.wav; the pain and death sounds are the ZP files above). Plain rows. The hand model v_zombie-classic.mdl
rem (v_NANO_KNIFE re-sequenced by the human to the six melee sequences) comes from the skins folder by "call :skin zombie-classic" at the end. Third-party, dev install only, never committed.
call :row "%TF_ZOMBIE_DIR%\models\player\zombie\zombie.mdl" "models\player\zombie\zombie.mdl" e1b2a27420db72c6b37f23f699544c69f032c14d2e8eb05fd56f2544d37c43c4
set "TFZ=%TF_TFM_TGA_DIR%\..\sound\TFM_Zombie"
call :row "%TFZ%\default_zombie\Hand_Slash.wav" "sound\zombie\classic\hand_slash.wav" 6bf27d007a2b5798593b8da66489acb0f458ada8535f276cb3fd0272a43caef2
call :row "%TFZ%\default_zombie\Hand_HitBody.wav" "sound\zombie\classic\hand_hitbody.wav" fcee49297f976e21bc5cea114737490a2a004cad9cd426ac3d8a6ac6b304e352
call :row "%TFZ%\default_zombie\Hand_HitWall.wav" "sound\zombie\classic\hand_hitwall.wav" 2bf234b696153a36b52c0b50dae60fa02dd1e3cb0348f6e298362e37890f1dd8
call :row "%TFZ%\default_zombie\Hand_Stab.wav" "sound\zombie\classic\hand_stab.wav" 4c94101632fdd7898dc824ca4a583d0a7c937e5d60c8017f8f7c66e5aad0d263
call :row "%TFZ%\default_zombie\HandDraw.wav" "sound\zombie\classic\hand_draw.wav" 0148ce5933f0b025b3367ffe13555cdc5f89c2872c8ba8eb6a6fccd21ffc6a02
call :row "%TFZ%\HealthRegain\RegainHealthMale-1.wav" "sound\zombie\classic\regain.wav" a162c6e11d05c158bd13da6f8a14d3563c8fbf97878c85bc77e0cc5b5180dc25

rem P15ci.3 (the Zombie round): the TFM (Counter Strike RED) round sounds under sound\zombie\ and the two winner images. The countdown 1 to 10 (sound\zombie\countdown\<n>.wav), the infected cries (male / female, 2 each),
rem the appear sounds (ZB_APPEAR_1 to 5) and the win sounds (SoldierWin = the humans, ZombieWin = the zombies); SOLDIER_WIN.tga / ZOMBIE_WIN.tga (512 x 256 TGAs like the mission images) as gfx\icons\missions\human_win.tga /
rem zombie_win.tga. Plain rows, each on its own (a missing one is not played / not shown). Third-party, dev install only, never committed.
call :row "%TFZ%\CountDown\1.wav" "sound\zombie\countdown\1.wav" 2ae83b2cc084b53e0ba51014e3d6d71165bf0091881cac84c09e1f83bffef45b
call :row "%TFZ%\CountDown\2.wav" "sound\zombie\countdown\2.wav" 57077e3c541656e7f64742522dd487a2b9ce8a6c26d77ce7a945003470edd593
call :row "%TFZ%\CountDown\3.wav" "sound\zombie\countdown\3.wav" ce0b2d1ebb4c48c78391c2a49613a76c6c05df57c8daa9b1461b5203c490ca22
call :row "%TFZ%\CountDown\4.wav" "sound\zombie\countdown\4.wav" ed2e1f48e8b6b066d0ea6cc29560c80c4f04466d7e269c4edd72112527d33a44
call :row "%TFZ%\CountDown\5.wav" "sound\zombie\countdown\5.wav" 033874befcd80a5598486c3c125516043f99f66d1560bff8081988863a640baf
call :row "%TFZ%\CountDown\6.wav" "sound\zombie\countdown\6.wav" 31d5dbd457476d1988e9defbbfbb17e2b8d7b7460fac29998b04232ee228527e
call :row "%TFZ%\CountDown\7.wav" "sound\zombie\countdown\7.wav" 261693546162f7c38f7a032023985d26d86b8dd326918cdf1f03fb6b5b792c1d
call :row "%TFZ%\CountDown\8.wav" "sound\zombie\countdown\8.wav" 022aece7bffa23bff8a25e20d474abad18867dc9507a7fabf687ac2116b64224
call :row "%TFZ%\CountDown\9.wav" "sound\zombie\countdown\9.wav" 9ba61a61fb2340f50124d812effbe287939668d2426a7a410602ee582b1527f0
call :row "%TFZ%\CountDown\10.wav" "sound\zombie\countdown\10.wav" 44ceeaa5d6ffd571058884853679f88cf4feb5cc1278cdfde6a31b837b5fbd0f
call :row "%TFZ%\INFECTED_MALE_1.wav" "sound\zombie\infected_male_1.wav" b874d1ad3cb465709a2bbe30c858cbc1a1ea633e73db66073bcd6df9805a3bcd
call :row "%TFZ%\INFECTED_MALE_2.wav" "sound\zombie\infected_male_2.wav" 3e3d276f6ccd59c06c5b23d7cf4ebb48cc70d17b3da75e22af034134e6462d3a
call :row "%TFZ%\INFECTED_FEMALE_1.wav" "sound\zombie\infected_female_1.wav" 56e2f69acbaf5183570a615946d5ba6774b65593d9dc7d7ddcc2d54582b47318
call :row "%TFZ%\INFECTED_FEMALE_2.wav" "sound\zombie\infected_female_2.wav" a562e43a5a49d869cb9688d96f5108360dbe1a5a9d8523c9fcbb55a1d1aec065
call :row "%TFZ%\ZB_APPEAR_1.wav" "sound\zombie\appear_1.wav" 109a5ab0bae94081e29dcbe580b8b1784ce41f1b7b0aeeb1ce7051448817f2a7
call :row "%TFZ%\ZB_APPEAR_2.wav" "sound\zombie\appear_2.wav" c09438e94e7226c65ef7039e66fc1265203657d997688b198ab847e41c00dfc8
call :row "%TFZ%\ZB_APPEAR_3.wav" "sound\zombie\appear_3.wav" 95e459ab23f802259fc237c73fed6aa2da66578d14374b728f80bb5a16c4c9e8
call :row "%TFZ%\ZB_APPEAR_4.wav" "sound\zombie\appear_4.wav" 105f437a64eea4bbe76ddf448f8d90e5e73095e7c45b5f3ccd5c609df767ed8a
call :row "%TFZ%\ZB_APPEAR_5.wav" "sound\zombie\appear_5.wav" 75f59eea5dbc9ffd868134cebe18d1cdb0d2d1daf648d21c63a902926ceff137
call :row "%TFZ%\SoldierWin.wav" "sound\zombie\win_human.wav" e6cada928fa7b072794543b5d34aad23d3bee32841a4d5dc30e401883ba85623
call :row "%TFZ%\ZombieWin.wav" "sound\zombie\win_zombie.wav" 5b2be8e1c91ce16011bddc9f672af3a289e57a41121b0adfeeed5d33a44b03fc
call :row "%TF_TFM_TGA_DIR%\MISSION_MESSAGE\SOLDIER_WIN.tga" "gfx\icons\missions\human_win.tga" 8995805b90d009867c796d37fafd04c24d9d4d183d112b626ee297404994e553
call :row "%TF_TFM_TGA_DIR%\MISSION_MESSAGE\ZOMBIE_WIN.tga" "gfx\icons\missions\zombie_win.tga" 7bc4977057f7914edf6945341249b3b3eb6ffea5da9b4ee0d4eb5391ad83daef
rem P15ci.4 (the Classic zombie skill): the TFM (Counter Strike RED) sprint sound, one plain row of its own (a missing file is not played). Third-party, dev install only, never committed.
call :row "%TFZ%\speed_up_skill.wav" "sound\zombie\classic\skill.wav" f925c8584fac87d46d0c15569dc2f77912ba99de450b54bca5b7dca5800de535

rem P15g: the bomb-planted notification (NOTIFY_BOMB.tga renamed to gfx\icons\bomb_notification.tga). Plain row.
call :row "%TF_TFM_TGA_DIR%\NOTIFY_BOMB.tga" "gfx\icons\bomb_notification.tga" e29048c3c85bf3633a44b26a6b6a1305a30e53a1032a8033dca72428d6452401

rem ---- M61 grenade (P15ac). The v_ and p_ models are the human's own (the "call :skin m-61" line at the end: build_m-61\v_m-61.mdl and p_m-61.mdl, the 5-animation grenade set).
rem The pin pull, bounce and explosion sounds and the HUD select / ammo sprites are from the Counter-Strike install (plain rows, each on its own). The v_ model also asks for weapons\g_pinpull1.wav
rem at the start of the throw: no such file exists, so the CS pin pull sound is installed under that name too (the second row below).
call :row "%CS%\sound\weapons\pinpull.wav" "sound\weapons\pinpull.wav" 39e4e79d8b52ef0ea1a3f04b81b944fceaebb0de377df41faf4ecac51b437fb5
call :row "%CS%\sound\weapons\pinpull.wav" "sound\weapons\g_pinpull1.wav" 39e4e79d8b52ef0ea1a3f04b81b944fceaebb0de377df41faf4ecac51b437fb5
call :row "%CS%\sound\weapons\he_bounce-1.wav" "sound\weapons\he_bounce-1.wav" bdb1182d370d12814250df15cb97f38d67d422c4ce66858f5d6dd71a91f423ec
rem The explosion is the human's own sound, not a CS one (2026-12-05): 16-bit PCM stereo, 5 s: the engine plays stereo with the same volume on both sides (no panning), so the :convert row below installs it as mono (a positional world sound).
call :convert "%TF_M61_EXPLOSION_WAV%" "sound\weapons\m-61\explosion_m-61.wav" 2e4a5bca1e2c5dae0f620d59aba28d11d9468497f2ef870eef56e6bf07acf274 48e2b696cb4a0b86ddcdf44bfe62383fbcdf15ccee4ef7dc03361c72628c31b0
call :row "%CS%\sprites\640hud3.spr" "sprites\weapons\m-61\select_m-61.spr" bc84cf45f5a024656d55d9bab18ed94371479533766a053f23f5acadbb03e281
call :row "%CS%\sprites\640hud6.spr" "sprites\weapons\m-61\select-active_m-61.spr" bc84cf45f5a024656d55d9bab18ed94371479533766a053f23f5acadbb03e281
call :row "%CS%\sprites\640hud7.spr" "sprites\ammo\m61\hud_m61.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916

rem ---- Flashbang (P15ag). The explosion is the Counter-Strike flashbang-1.wav (8-bit mono, plain row, never committed). The ring (tinnitus) is OUR OWN sound: scripts\gen-flash-ring.ps1 writes a
rem 3.8 kHz sine with a slow fade as 16-bit mono PCM, so no third-party audio is involved. The HUD cells are the CS flashbang cells of the same 640hud sprites (weapon_flashbang.txt). The bounce sound and the pin sounds are the M61's.
call :row "%CS%\sound\weapons\flashbang-1.wav" "sound\weapons\flashbang\explosion_flashbang.wav" 2896c9cee195a7bbbe50b8193b53ba8fbd251e5a938389075f6d8aee186a06b6
call :row "%CS%\sprites\640hud3.spr" "sprites\weapons\flashbang\select_flashbang.spr" bc84cf45f5a024656d55d9bab18ed94371479533766a053f23f5acadbb03e281
call :row "%CS%\sprites\640hud6.spr" "sprites\weapons\flashbang\select-active_flashbang.spr" bc84cf45f5a024656d55d9bab18ed94371479533766a053f23f5acadbb03e281
call :row "%CS%\sprites\640hud7.spr" "sprites\ammo\flashbang\hud_flashbang.spr" 41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916
call :genring "sound\weapons\flashbang\ring_flashbang.wav"

rem ---- Knife (P15as). The v_ and p_ models are the human's own (the "call :skin knife" line at the end: build_knife\v_knife.mdl and p_knife.mdl, the 6-animation melee set).
rem The sounds are the Counter-Strike knife sounds, installed under the knife's own sound folder (the zombie keeps its own copies, above); the two HUD cells are the CS knife cells of 640hud10 / 640hud11 (weapon_knife.txt). Plain rows, each on its own.
call :row "%CS%\sound\weapons\knife_slash1.wav" "sound\weapons\knife\slash1_knife.wav" 40b8adb712883d3895890578b249d5e2334f3d5816cd958f2933c36a454f7149
call :row "%CS%\sound\weapons\knife_slash2.wav" "sound\weapons\knife\slash2_knife.wav" d757123a07a381749034c03d305e946a129e8acac315210babbd1271e8d36818
call :row "%CS%\sound\weapons\knife_hit1.wav" "sound\weapons\knife\hit1_knife.wav" b719152bff78b8a13ae12110308be3c2747d1f836fe18de64c34945126c722fa
call :row "%CS%\sound\weapons\knife_hit2.wav" "sound\weapons\knife\hit2_knife.wav" 7c61fe404910abbc2a007865606fb34ee265deb1c7391c00ad9c5291acc10c0c
call :row "%CS%\sound\weapons\knife_hit3.wav" "sound\weapons\knife\hit3_knife.wav" 16cef29b959affed7f56a69ce09306d17638d36a96d2e1f0e6fe66c9a17376ec
call :row "%CS%\sound\weapons\knife_hit4.wav" "sound\weapons\knife\hit4_knife.wav" 49aab2b56de7e926bb6a4312fbfc94ff2479bdfe216eb1187c1f7693614e73ec
call :row "%CS%\sound\weapons\knife_stab.wav" "sound\weapons\knife\stab_knife.wav" 84b8e8acd0e311a59c526bd41f6948139a8922c0d5a3e4eaf10a6ecd29ccb562
call :row "%CS%\sound\weapons\knife_hitwall1.wav" "sound\weapons\knife\hitwall_knife.wav" 8f04f1a580f13c21b02b8beaa8de9894ba69d9ee70e87fbb1197f011d556d82a
call :row "%CS%\sound\weapons\knife_deploy1.wav" "sound\weapons\knife\deploy_knife.wav" a04167a1c9f4a54aa99423d5ae1876bc2ca7113fd9cbe53328fe480471895b08
call :row "%CS%\sprites\640hud10.spr" "sprites\weapons\knife\select_knife.spr" 65c570f7c51618557569f4f11624744ae83cd9230fb7c80d229da2f81c55b843
call :row "%CS%\sprites\640hud11.spr" "sprites\weapons\knife\select-active_knife.spr" c37897eea6139c7ee0ae98fe064fb689d34c0eb2a9c42baf8aeb6d5710f2ebc7

rem ---- Ballistic shield (P15az.5). The v_ and p_ models are the human's own (the "call :skin ballistic-shield" line at the end: build_ballistic-shield\v_ballistic-shield.mdl, idle / draw / bash / holster, and p_ballistic-shield.mdl, idle and a shield bone with one hitbox).
rem No sounds (the model has no events). The two HUD cells are the Counter-Strike shield cells of 640hud10 / 640hud11 (sprites\weapon_shield.txt, y 90): the same sheets as the knife's, each copied under the shield's own name (the active cell is active_ballistic-shield: the HUD path limit is 63 characters, select-active_ would make it 67). Plain rows.
call :row "%CS%\sprites\640hud10.spr" "sprites\weapons\ballistic-shield\select_ballistic-shield.spr" 65c570f7c51618557569f4f11624744ae83cd9230fb7c80d229da2f81c55b843
call :row "%CS%\sprites\640hud11.spr" "sprites\weapons\ballistic-shield\active_ballistic-shield.spr" c37897eea6139c7ee0ae98fe064fb689d34c0eb2a9c42baf8aeb6d5710f2ebc7
rem P15az.6: the metal ricochet played where the shield stops a hit (the Counter-Strike ric_metal-1, a plain row; the shield entity precaches it as weapons/ballistic-shield/hit_ballistic-shield.wav)
call :row "%CS%\sound\weapons\ric_metal-1.wav" "sound\weapons\ballistic-shield\hit_ballistic-shield.wav" e1fb440e88fac0680be54c5a8e82feaadeebbccdfaa3691f58bc454160093593

rem P15p: the human's new right-handed models (the skins folder), AFTER every pinned row so they replace the old downloads' models. One line per weapon.
rem P15de.1: the HK USP's only model source (no addon model row any more)
call :skin hk-usp
rem P15q, P15bw.1: the Glock 18 (replaces the Glock 17) and the SG 552; the skins folder keeps its own names (build_glock18\v_glock18.mdl, build_sg552\v_sg552.mdl), the install uses the codes glock-18 and sg-552
call :skin glock-18 glock18
call :skin sg-552 sg552
rem P15ao: the M4A1; the skins folder uses the code itself (build_m4a1\v_m4a1.mdl)
call :skin m4a1
rem P15ap: the Scout; the skins folder uses the code itself (build_scout\v_scout.mdl)
call :skin scout
rem P15u: the AK-47; the skins folder uses the code itself (build_ak-47\v_ak-47.mdl)
call :skin ak-47
rem P15ca.1: the AUG A3 v_ and p_ models (build_aug-a3, the skins folder uses the code itself; the v_ carries the P15bu.1 view-model block)
call :skin aug-a3
rem 2026-12-05: the AWP v_ model on the named 11-animation set (build_awp\v_awp.mdl); the skins folder has no p_awp.mdl yet, so that line prints SKIP and the CSO2 p_ model above stays
call :skin awp
rem 2026-12-05 (P15ab): the AR-10 v_ and p_ models on the named 11-animation set (build_ar-10), over the AR-10 Ultra Pack models above; the pack's sounds stay
call :skin ar-10
rem 2026-12-05 (P15ac): the M61 grenade v_ and p_ models (build_m-61), the grenade 5-animation set
call :skin m-61
rem 2026-12-07 (P15ah): the MP7 v_ model on the named 11-animation set (build_mp7\v_mp7.mdl installed as v_mp-7.mdl, P15au.2: the asset code is mp-7), over the CZ MP7 model above; the skins folder has no p_mp7.mdl yet, so that line prints SKIP and the CZ p_ model stays
call :skin mp-7 mp7
rem 2026-12-10 (P15au.2): the MP5 v_ and p_ models on the named 11-animation set (build_mp5\v_mp5.mdl and p_mp5.mdl, installed as mp5-navy); the p_ model is also the world model
call :skin mp5-navy mp5
rem 2026-12-07 (P15ai): the M3 v_ model on the 14-animation shotgun set (build_m3\v_m3.mdl installed as v_m-3.mdl), over the download's model above; the skins folder has no p_m3.mdl, so that line prints SKIP and the download's p_ stays at p_m-3.mdl
call :skin m-3 m3
rem 2026-12-08 (P15aj): the P90 v_ model on the named 11-animation set (build_p90\v_p90.mdl installed as v_p-90.mdl), over the download's model above; the skins folder has no p_p90.mdl, so that line prints SKIP and the download's p_ stays at p_p-90.mdl
call :skin p-90 p90
rem 2026-12-08 (P15ag model): the flashbang v_ and p_ models (build_flashbang), the grenade 6-animation set; the p_ model is also the world model
call :skin flashbang
rem 2026-12-08 (P15ak): the XM1014 v_ model on the 14-animation shotgun set (build_xm-1014\v_xm-1014.mdl), over the download's model above; the skins folder has no p_xm-1014.mdl, so that line prints SKIP and the download's p_ stays at p_xm-1014.mdl
call :skin xm-1014
rem 2026-12-08 (P15am): the FAMAS G2 v_ model on the named 11-animation set (build_famas-g2\v_famas-g2.mdl), over the download's model above; the skins folder has no p_famas-g2.mdl, so that line prints SKIP and the download's p_ stays
call :skin famas-g2
rem 2026-12-08 (P15an): the MAC-10 v_ and p_ models on the named 11-animation set (build_mac10\{v,p}_mac10.mdl installed as {v,p}_mac-10.mdl, right-handed, no suppressor), over the download's models above.
rem An install of an older build keeps its mac10\ folders, unused. The model plays weapons\mac10_clipout, mac10_clipin, mac10_boltpull, holster-1 and dryfire_pistol from baked paths (installed above).
call :skin mac-10 mac10
rem 2026-12-09 (P15ar): the Dragunov v_ model on the named 11-animation set (build_dragunov_dragunov.mdl), over the download's Model-1 v_ model above; P15df.3: the skins folder now holds v_ and p_ dragunov (the designer's new models, no scope, the bolt locked back when empty), both installed by that line
call :skin dragunov
rem 2026-12-09 (P15as): the knife v_ and p_ models on the 6-animation melee set (build_knife\{v,p}_knife.mdl); a knife has no old model, so a missing skins folder prints SKIP and no knife model is installed
call :skin knife
rem P15ci.2: the Classic zombie's hand (the human's v_NANO_KNIFE, re-sequenced to the melee set): build_zombie-classic\v_zombie-classic.mdl; until it exists the knife's own v_ model is the logged fallback
call :skin zombie-classic knife_zombie
rem P15ci.7: the zombie has no p_ model (Z21: no model in the third-person hand), so the p_ line prints one SKIP. The human's file is build_knife_zombie\v_knife_zombie.mdl.
rem 2026-12-10 (P15av): the Colt Python v_ and p_ models on the named 11-animation set (build_colt-python\{v,p}_colt-python.mdl, right-handed), over the P11i download's Deagle-reskin models above; the models play weaponsull_draw.wav and bull_reload.wav (installed above)
call :skin colt-python
rem 2026-12-10 (P15aw): the TMP v_ and p_ models on the named 11-animation set (build_tmp\{v,p}_tmp.mdl, right-handed; the skins folder uses the code itself); a TMP has no old model, so a missing skins folder prints SKIP and no TMP model is installed
call :skin tmp
rem 2026-12-10 (P15ay.1): the Desert Eagle v_ and p_ models on the named 11-animation set (build_deagle\{v,p}_deagle.mdl, right-handed; the v_ model was recompiled with the Desert-Eagle-named sound paths)
call :skin deagle
rem 2026-12-11 (P15ay.2; the ACE 23 models of 2026-12-16, P15br.1, are the same two files): the Galil v_ and p_ models on the named 11-animation set (build_galil\{v,p}_galil.mdl, right-handed; the v_ model was recompiled with the Galil-named sound paths, the p_ model was built by make_p_galil.py)
call :skin galil
rem 2026-12-12 (P15az.5): the ballistic shield v_ and p_ models on the shield set (build_ballistic-shield\{v,p}_ballistic-shield.mdl); a shield has no old model, so a missing skins folder prints SKIP and no shield model is installed
call :skin ballistic-shield
rem 2026-12-15 (P15bf.1): the UMP-45 v_ and p_ models on the named 11-animation set (build_ump45\{v,p}_ump45.mdl, right-handed; the skins folder name has no hyphen, so the second argument)
call :skin ump-45 ump45
rem 2026-12-16 (P15bl.1): the Five-seveN v_ and p_ models on the named 11-animation set (build_five-seven\{v,p}_five-seven.mdl, right-handed; the folder name is the code, so no second argument)
call :skin five-seven
rem 2026-12-18 (P15ca.8): the Beretta M9 v_ and p_ models on the named 11-animation set (build_beretta-m9\{v,p}_beretta-m9.mdl, CS:S position, fov 74; the folder name is the code)
call :skin beretta-m9
rem 2026-12-18 (P15ca.9): the Serbu Super-Shorty v_ and p_ models on the 14-animation shotgun set (build_serbu-shorty\{v,p}_serbu-shorty.mdl, the CS:S view block fov 74; the folder name is the code, so no second argument)
call :skin serbu-shorty
rem 2026-12-19 (P15ca.13): the SIG P228 v_ and p_ models on the named 11-animation set (build_p228\{v,p}_p228.mdl, CS:S position, fov 74; the folder name is the code, so no second argument)
call :skin p228
rem 2027-01-02 (P15db.4, V13): the ACOG models (build_acog\acog.mdl is the view model, p_acog.mdl the player model; read-only for us) are installed as models\weapons\acog\{v,p}_acog.mdl and the
rem hand-copied models\weapons\attachments\ folder of the first ACOG trials is removed. The one model that lacks the scope_mount bone (the p_ MP7; the Galil models carry theirs on the rail top since P15db.7, installed by the plain "call :skin galil" row) comes from TF_REBUILT_DIR (rebuilt by
rem scripts\assets\p15db4_mount_bones.py from copies of the sources; nothing is written into the skins folder), AFTER the skin rows above so they replace the plain models.
call :skinas "%TF_SKINS_DIR%\build_acog\acog.mdl" "models\weapons\acog\v_acog.mdl"
call :skinas "%TF_SKINS_DIR%\build_acog\p_acog.mdl" "models\weapons\acog\p_acog.mdl"
rem 2027-01-02 (P15de.1): the 8x scope, the Scout's old scope taken off its models by the designer (build_8x_scope\8x_scope.mdl is the view model, v_scout size; p_8x_scope.mdl the
rem player model, x0.5406; read-only for us), installed as models\weapons\8x_scope\{v,p}_8x_scope.mdl. The AUG A3 and Scout models without their scopes come from the plain skin rows above.
call :skinas "%TF_SKINS_DIR%\build_8x_scope\8x_scope.mdl" "models\weapons\8x_scope\v_8x_scope.mdl"
call :skinas "%TF_SKINS_DIR%\build_8x_scope\p_8x_scope.mdl" "models\weapons\8x_scope\p_8x_scope.mdl"
rem 2027-01-02 (P15df.1): the 16x scope, made by the designer from the old AR-10 scope (build_16x_scope\16x_scope.mdl is the view model, p_16x_scope.mdl the player model, true scale, root bone scope_mount),
rem installed as models\weapons\16x_scope\{v,p}_16x_scope.mdl. Its reticle and click are the AR-10 block's scope_ar-10.spr and zoom_ar-10.wav.
call :skinas "%TF_SKINS_DIR%\build_16x_scope\16x_scope.mdl" "models\weapons\16x_scope\v_16x_scope.mdl"
call :skinas "%TF_SKINS_DIR%\build_16x_scope\p_16x_scope.mdl" "models\weapons\16x_scope\p_16x_scope.mdl"
if exist "%DST%\models\weapons\attachments" rd /s /q "%DST%\models\weapons\attachments"
call :skinas "%TF_REBUILT_DIR%\mp-7\p_mp-7.mdl" "models\weapons\mp-7\p_mp-7.mdl"
rem The human's HK USP sounds (TF_SKINS_DIR\raw\hk-usp\sound\weapons): the fire sound replaces the Counter-Strike usp_unsil-1 row above, and the five sounds
rem the new v_hk-usp.mdl plays from its baked paths (weapons\usp_*.wav). No hash pin, as the skin models.
call :skinsound "hk-usp\sound\weapons\usp_unsil-1.wav" "sound\weapons\hk-usp\hk-usp.wav"
call :skinsound "hk-usp\sound\weapons\usp_cloth.wav" "sound\weapons\usp_cloth.wav"
call :skinsound "hk-usp\sound\weapons\usp_slideback.wav" "sound\weapons\usp_slideback.wav"
call :skinsound "hk-usp\sound\weapons\usp_sliderelease.wav" "sound\weapons\usp_sliderelease.wav"
call :skinsound "hk-usp\sound\weapons\usp_clipout.wav" "sound\weapons\usp_clipout.wav"
call :skinsound "hk-usp\sound\weapons\usp_clipin.wav" "sound\weapons\usp_clipin.wav"

rem 2026-12-28 (P15cq.2, H66): the four hostage models of models\npc\hostage: the EP1 workers hostageA / hostageC (coward_a, coward_c, from %TF_HOSTAGE_EP1_DIR%) and the CSO mechanic / salesman hostageA / hostageB (calm_a, calm_b, from %TF_HOSTAGE_CSO_DIR%); read as data only, never committed. All sequences sit in group 0 (the EP1 hostageA01 / hostageC01 stubs are not needed); the Condition Zero hostage rows of P15cm.1 are gone
call :row "%TF_HOSTAGE_EP1_DIR%\hostageA.mdl" "models\npc\hostage\coward_a.mdl" f760c29301e051c771d13f0299cf03ce17ae054777e84292d984b5eef0e44533
call :row "%TF_HOSTAGE_EP1_DIR%\hostageC.mdl" "models\npc\hostage\coward_c.mdl" 3c3ef45af243258668b019ac8280208a12a568b37393e78b759c9177af0ff34f
call :row "%TF_HOSTAGE_CSO_DIR%\hostageA.mdl" "models\npc\hostage\calm_a.mdl" b7e303aa8fa64ad77ed3f16a6217f9095d871c6b10224ada13681c4f402b3f84
call :row "%TF_HOSTAGE_CSO_DIR%\hostageB.mdl" "models\npc\hostage\calm_b.mdl" 371e769e7f3932d46fe674504dbfabad46d75bc95c472fa448ac14a31b5bf62d

rem 2026-12-26 (P15cm.2): the Counter-Strike hostage voices: every <group>\*.wav of %TF_HOSTAGE_SOUND_DIR% (the CS RED cstrike\sound\hostage folder, no .ztmp twins), 69 rows, the same relative paths under sound\hostage\; a missing file is silence in the game
set "HS=%TF_HOSTAGE_SOUND_DIR%"
call :row "%HS%\hwavect\helpme1.wav" "sound\hostage\hwavect\helpme1.wav" a55442d7fef2781a788aae5f1567a815d9245737dadb60abe7957601f21dce6a
call :row "%HS%\hwavect\helpme2.wav" "sound\hostage\hwavect\helpme2.wav" 0055c22123198f01aae893cda2de64869f43d7e7bd042cde8c998ab2ac7a5ffe
call :row "%HS%\hwavect\hey1.wav" "sound\hostage\hwavect\hey1.wav" 202955976fcfc79d95493a363b9f51698306b4b793bbba2c6e9b97cb14e320fe
call :row "%HS%\hwavect\hey2.wav" "sound\hostage\hwavect\hey2.wav" f0d81c1738b0f7453bb53b8c1a08d06f835468585167fcebe33dd0f768fa9044
call :row "%HS%\hwavect\overhere1.wav" "sound\hostage\hwavect\overhere1.wav" b0321e2fbd91df2a238d303f0c0098d23e62f7f55f99715597c267e311143dbd
call :row "%HS%\hwavect\overhere2.wav" "sound\hostage\hwavect\overhere2.wav" 281307754421b1fc036702f0382de992d0ad78f5e876186dcdaea26890a4a78f
call :row "%HS%\hseenbyct\areyousave.wav" "sound\hostage\hseenbyct\areyousave.wav" 1f68f08db4af73372e8988c9a794b575bb3f00749a2b56f45ec61d33cd287ddf
call :row "%HS%\hseenbyct\finallyhere.wav" "sound\hostage\hseenbyct\finallyhere.wav" 3300a1e2b75d937201d5cb04794a8d1e71c02ff13ae0b4d236abb6fffc6773d9
call :row "%HS%\hseenbyct\getmeoutta1.wav" "sound\hostage\hseenbyct\getmeoutta1.wav" d885f91a7f96fae117f8290b9a7599ef90597af954804fc705be8444242b8cee
call :row "%HS%\hseenbyct\getmeoutta2.wav" "sound\hostage\hseenbyct\getmeoutta2.wav" e62bca69a08d772214b2d3307bbb50e0e24aaa653b612134cdf29116cffce0d3
call :row "%HS%\hseenbyct\imahostage.wav" "sound\hostage\hseenbyct\imahostage.wav" c7118cc3300d214bcac331485ecc77799b3c7d32f998b96eb2e94e1354970b8a
call :row "%HS%\hseenbyct\rescueme1.wav" "sound\hostage\hseenbyct\rescueme1.wav" 286faa267648bd7bb2a561bd0fb49c5fef885fa71fe57f23e1c7af9bfe333a5e
call :row "%HS%\hseenbyct\rescueme2.wav" "sound\hostage\hseenbyct\rescueme2.wav" d45fdfd19367cb8f376a5f5f935969cddf9c90e147946da043778be2eeb46c51
call :row "%HS%\hseenbyct\theyregonna.wav" "sound\hostage\hseenbyct\theyregonna.wav" 19bd2b5eaf8bfc629e7d437914730d35ce1c50b39c9ec4f68434d88276f93066
call :row "%HS%\hseenbyt\donthurtme1.wav" "sound\hostage\hseenbyt\donthurtme1.wav" baa3ed9f39f091a3b277e970b0a4d06c5f8d24913d8df13309a6986f760e248c
call :row "%HS%\hseenbyt\donthurtme2.wav" "sound\hostage\hseenbyt\donthurtme2.wav" 7c68f1d7513915ca106d3b142b944da8aab5d9fc35f736a177fa706c88eb522a
call :row "%HS%\hseenbyt\dontkill.wav" "sound\hostage\hseenbyt\dontkill.wav" 86d0e43b1166a818733fde869e1677285ef221d0953b50dd182b667e2200759e
call :row "%HS%\hseenbyt\endpeace.wav" "sound\hostage\hseenbyt\endpeace.wav" 8843291443a009dc0d229435c9f8e7d1f1fe862f87ecbe11dd909026041c5f00
call :row "%HS%\hseenbyt\nevernegotiate.wav" "sound\hostage\hseenbyt\nevernegotiate.wav" 7bf8145da221ccbfa8bee57f916582936de915ddd076291cba9feec36320e282
call :row "%HS%\hseenbyt\nottellanything.wav" "sound\hostage\hseenbyt\nottellanything.wav" 29845aedbd95283e3c8ea7f02564af753d8a665700697ade5f0e2f38ee7722c1
call :row "%HS%\hseenbyt\surrender.wav" "sound\hostage\hseenbyt\surrender.wav" 63dfa96171c60d568dc24e6ee33b17e7390b30b81fae3cc95d469fb881e7b878
call :row "%HS%\hseenbyt\whatdoyou.wav" "sound\hostage\hseenbyt\whatdoyou.wav" 2faae4d871a14c3cb3d93a886fb80e46e8a05f1ad8713bdddaf9aa36fdcf16cc
call :row "%HS%\hseenbyt\whyareyou.wav" "sound\hostage\hseenbyt\whyareyou.wav" 4af1b2c32c46d7219224dce5bc3682efeaecc349dee2d44cbbc5c085d22322a2
call :row "%HS%\hpain\hpain1.wav" "sound\hostage\hpain\hpain1.wav" c91c123af3252bf569a5327e56fa4ba173d0c038f460954b5bf17b254e8283a8
call :row "%HS%\hpain\hpain2.wav" "sound\hostage\hpain\hpain2.wav" cef6be8343d87cb4c3a8bde1bc40372b5150b3207bfe8b37da506f030d464896
call :row "%HS%\hpain\hpain3.wav" "sound\hostage\hpain\hpain3.wav" 80c02374766a4ba1f82e942e2ede0bc93a63968fe2131eb753f6623f99397b16
call :row "%HS%\hpain\hpain4.wav" "sound\hostage\hpain\hpain4.wav" 938c7f7eb5115b4416b9335f2fcf80e1ee8687bd79a11342dd41b1da4ed440be
call :row "%HS%\hpain\hpain5.wav" "sound\hostage\hpain\hpain5.wav" cd49ec5a3a00e5af75007f8d60a65bdc2ea472acbedce78a3695d98236232486
call :row "%HS%\hpain\hpain6.wav" "sound\hostage\hpain\hpain6.wav" bf788ecdae544da5df6b57bf943b3f19f164b8b3ecb08f34cf57203bac55c00e
call :row "%HS%\hdie\hdeath1.wav" "sound\hostage\hdie\hdeath1.wav" edb816c836554dfb73eb91743034f9009a904a04eab7dcf20eb5b1f54865c11c
call :row "%HS%\hdie\hdeath2.wav" "sound\hostage\hdie\hdeath2.wav" fa9500b5257e223f6ec2f6c956691a8d72c762ee7eb8d5af5e9e2ad98844c059
call :row "%HS%\hdie\hdeath3.wav" "sound\hostage\hdie\hdeath3.wav" d087977c6df4ec6c714d84e3bfff47eb61c6ba5bd3095c94be5a4ca9fb4d4d77
call :row "%HS%\hflash\cantsee.wav" "sound\hostage\hflash\cantsee.wav" 8dd4c237f379002d93705cf420ee3de82f5e733bc923944692ab2b89b0791a04
call :row "%HS%\hflash\myeyes.wav" "sound\hostage\hflash\myeyes.wav" a615cec57157264b08046ce048ac9d4ae9ec0b6b4e0b7c56fd7bc61425e9831e
call :row "%HS%\hgrenade\grenade1.wav" "sound\hostage\hgrenade\grenade1.wav" aefeb33244e1ce8fddff7b870eed58d3be727daab55739c00857c410f90f232e
call :row "%HS%\hgrenade\grenade2.wav" "sound\hostage\hgrenade\grenade2.wav" bf4638d1c951c06aa9588a6d7602a5826e53db7260f8c8d297a1acdbd1ac40a6
call :row "%HS%\hgrenade\run.wav" "sound\hostage\hgrenade\run.wav" 2e5c52d5ee70307f1534c36de79cc1cadfce6667ffdc2e19398bc01987afc3c1
call :row "%HS%\hgrenade\watchout.wav" "sound\hostage\hgrenade\watchout.wav" 0e279d8aba71eded4b92badfca59a04c21dc3333f9df58ae57f431e3173abe98
call :row "%HS%\huse\getouttahere.wav" "sound\hostage\huse\getouttahere.wav" 8f2dffbfd7cd737c5995fa11eed28faa66c0ee9325c18d2c7a732e465b52f9e3
call :row "%HS%\huse\illfollow.wav" "sound\hostage\huse\illfollow.wav" b1b1c1553cc58a6e5c28b8655a029fc369c12d58b226866c9d34229492e30860
call :row "%HS%\huse\letsdoit.wav" "sound\hostage\huse\letsdoit.wav" 228a50f7728ec1387ad726741c5afa4fe7fc334e4e34c14f548e1ace18766142
call :row "%HS%\huse\letsgo.wav" "sound\hostage\huse\letsgo.wav" deb0b7c50c1dfac2e499155c6c1311c1811bc10532eb5b407644b3a4fdf034f1
call :row "%HS%\huse\letshurry.wav" "sound\hostage\huse\letshurry.wav" c93541867d2f6d4c0c4ae8633f5d5e992fec6c9e3ca3a17d22e9c78331686056
call :row "%HS%\huse\letsmove.wav" "sound\hostage\huse\letsmove.wav" 39ec22a56873b2d3cf4ec72279da6893aec5df094b308bc3842078f389e4ab8b
call :row "%HS%\huse\okletsgo.wav" "sound\hostage\huse\okletsgo.wav" 57180233b123de106637175782c370a2d495bab82c5c544111052509826de6b1
call :row "%HS%\huse\youlead.wav" "sound\hostage\huse\youlead.wav" 7307afefe4a9d38844dddfde6f6e62494ff376921ffaa8d03f3ad558367abcb9
call :row "%HS%\hunuse\comeback.wav" "sound\hostage\hunuse\comeback.wav" 453f9c6f9a4d53bcce6af1f6af45261962bc97bc305f0327fdf449c4ea6301e4
call :row "%HS%\hunuse\dontleaveme.wav" "sound\hostage\hunuse\dontleaveme.wav" 17fef7904facd3d1541e0056a1668e25de71bbe6eb70825b191f82c2ffb7f474
call :row "%HS%\hunuse\illstayhere.wav" "sound\hostage\hunuse\illstayhere.wav" 3ee375c413fcb4606d24bea2641578ef6a470c1c40578ea28ae140cb6e79c503
call :row "%HS%\hunuse\notleaveme.wav" "sound\hostage\hunuse\notleaveme.wav" 9acd7418e7c839ab2d6116187ff75628025c883d4822950b78332ab858d790f0
call :row "%HS%\hunuse\yeahillstay.wav" "sound\hostage\hunuse\yeahillstay.wav" 23afde53eeecba0c7424234b626144d9ffb275405cc2beee6c03b53870a7516a
call :row "%HS%\hrescued\finally.wav" "sound\hostage\hrescued\finally.wav" f1f792f035b494bab703ab91dabdb314a6aa00a70e20799fb2ebc1920995632b
call :row "%HS%\hrescued\finallysafe.wav" "sound\hostage\hrescued\finallysafe.wav" d0a338d70d9a438cc41c1f68a2c4a91215246573024fad6693c97dc38fc0c45d
call :row "%HS%\hrescued\thankyou.wav" "sound\hostage\hrescued\thankyou.wav" 16d86074d235f150083f5b54554eec3fac8effe52de3551edbda7250ee3a0762
call :row "%HS%\hrescued\wemadeit1.wav" "sound\hostage\hrescued\wemadeit1.wav" 758aa984664571f2894edd99f8ff0c53ed50d99e45fd6aa7008dde0f33a3be25
call :row "%HS%\hrescued\wemadeit2.wav" "sound\hostage\hrescued\wemadeit2.wav" 72960e8138fe45b40f36f074ddec796cc8906a1b0f6225be39ae5c9aa1e002c2
call :row "%HS%\hrescued\wemadeit3.wav" "sound\hostage\hrescued\wemadeit3.wav" 9f3e96c7fcd977224b455a67ba702674efa2889610639a62db3f58709621c44b
call :row "%HS%\hseezone\almostouttahere.wav" "sound\hostage\hseezone\almostouttahere.wav" 9b37ed01ca019d53e6f667cf85478bb829701c7b791f115f5042bba022220ffc
call :row "%HS%\hseezone\almostthere.wav" "sound\hostage\hseezone\almostthere.wav" 9908b822babe4002ed81ced6730a27a761661190df3b2520743ae77308dd8bec
call :row "%HS%\hseezone\keepgoing.wav" "sound\hostage\hseezone\keepgoing.wav" ec79431abc8f1a432016d8e8cc5e078d4dc88f6c6f9ddb072dda81df8ba80003
call :row "%HS%\hseezone\notfar.wav" "sound\hostage\hseezone\notfar.wav" b11f01937bc40441e3ed8012f0403ccb5023527fb8e08536a8b0a65143644ab1
call :row "%HS%\hseezone\thereitis.wav" "sound\hostage\hseezone\thereitis.wav" 0baa1413c4607b437d24636332a658bb2911623123e36c170bec143164368d9a
call :row "%HS%\hretreat\illgoback1.wav" "sound\hostage\hretreat\illgoback1.wav" 835b7ef47887fdc5d794ce841aadfba45841fc93e34cc0fdf1b6a04f4c55be62
call :row "%HS%\hretreat\illgoback2.wav" "sound\hostage\hretreat\illgoback2.wav" 7dc348a67da5104771727a6bfa4b5f29e9e1d825d72944ab0191edecca3ffb0a
call :row "%HS%\hretreat\okokgoing.wav" "sound\hostage\hretreat\okokgoing.wav" 85736202976093b9800a8b7fb8ef88432aa1b85f9b8964c45a4a22e0d66bf3bf
call :row "%HS%\hretreat\okokgoing2.wav" "sound\hostage\hretreat\okokgoing2.wav" f5734f74db90382e85f325f9cd4b2ad3dd21f65fa3e651e617ec515bbc414b99
call :row "%HS%\hretreat\sorry1.wav" "sound\hostage\hretreat\sorry1.wav" 50be6c248bc47c974d6593a650eb5ca7a7d49578ced9757c6a2e5a9e73b36fb6
call :row "%HS%\hretreat\sorry2.wav" "sound\hostage\hretreat\sorry2.wav" a5ae9d6a4bc54454fa3c7f2c8f4920f2b71ff3b3441f30430cfaad493bb43c42
call :row "%HS%\hretreat\sorry3.wav" "sound\hostage\hretreat\sorry3.wav" b505fd1508a7b55bdea8800ab891f0f46bd2c84f5007fd4698e2a0f8c2de16ed

echo import-dev-assets: %COPIED% of 523 files copied to %DST% ^(the CZ maps above are counted on their own lines^)
if %MISSING% neq 0 exit /b 7
if %MISMATCH% neq 0 exit /b 6
exit /b 0

rem P15ck.3: the sky block. python -I (nothing from the current folder is imported), paths as arguments, never the network; each sky is all-or-nothing and an installed file is never overwritten.
:skies
if not exist "%TF_SKY_PACK_DIR%\skies" (echo Sky pack skipped: %TF_SKY_PACK_DIR% not found, set TF_SKY_PACK_DIR & exit /b 0)
"%PYTHON%" --version >nul 2>&1 || (echo Skies skipped: Python 3 not found, set PYTHON & set MISSING=1 & exit /b 0)
"%PYTHON%" -I "%~dp0assets\tf_skies.py" install --manifest "%~dp0assets\tf-skies.tsv" --pack "%TF_SKY_PACK_DIR%" --dest "%DST%" --sevenzip "%TF_7ZIP%" --unpack "%ROOT%\.tools\skies-unpack"
set SKYRC=!ERRORLEVEL!
if "!SKYRC!"=="0" exit /b 0
if "!SKYRC!"=="6" (set MISMATCH=1& exit /b 0)
echo Skies: tf_skies.py exited with !SKYRC! ^(7 a source file is missing, 5 a folder is missing, 8 manifest invalid^)
set MISSING=1
exit /b 0

rem P15by.1: the CZ map manifest block. python -I (nothing from the current folder is imported), paths as arguments, never the network.
:czmaps
"%PYTHON%" --version >nul 2>&1 || (echo CZ maps skipped: Python 3 not found, set PYTHON & set MISSING=1 & exit /b 0)
"%PYTHON%" -I "%~dp0assets\cz_maps.py" install --manifest "%~dp0assets\cz-maps.tsv" --cz "%TF_CZ_ROOT%\cstrike" --waypoints "%TF_SYPB_WAYPOINT_DIR%" --dest "%DST%"
set CZRC=!ERRORLEVEL!
if "!CZRC!"=="0" exit /b 0
if "!CZRC!"=="6" (set MISMATCH=1& exit /b 0)
echo CZ maps: cz_maps.py exited with !CZRC! ^(7 a source or waypoint file is missing, 5 a folder is missing, 8 manifest invalid^)
set MISSING=1
exit /b 0

rem P15bk.1 (D14): the bulk copy of the other CSDM spawn files. Only *.spawns.cfg of TF_CSDM_SPAWNS_DIR, only files of at most 65536 bytes (a larger one is reported and skipped: the game
rem rejects it anyway), a plain copy (nothing is opened or run), an existing maps\<name> is kept (a hand-edited file survives a re-import), writes only under %DST%\maps\.
rem De_dust2_cz's file is the pinned row above and is skipped here. The documented exception to "every file is pinned": small text files read as data by a bounded parser.
:csdmspawns
set CSD_COPIED=0
set CSD_KEPT=0
set CSD_SKIPPED=0
if not exist "%TF_CSDM_SPAWNS_DIR%\" (
  echo MISSING source: %TF_CSDM_SPAWNS_DIR%
  set MISSING=1
  exit /b 0
)
if not exist "%DST%\maps\" mkdir "%DST%\maps"
for %%F in ("%TF_CSDM_SPAWNS_DIR%\*.spawns.cfg") do (
  if /i not "%%~nxF"=="de_dust2_cz.spawns.cfg" (
    if %%~zF gtr 65536 (
      echo SKIPPED ^(over 64 KiB^): %%~nxF
      set /a CSD_SKIPPED+=1
    ) else if exist "%DST%\maps\%%~nxF" (
      set /a CSD_KEPT+=1
    ) else (
      copy "%%F" "%DST%\maps\" >nul && (set /a CSD_COPIED+=1) || (echo COPY FAILED: %%~nxF & set MISSING=1)
    )
  )
)
echo CSDM spawn files: copied !CSD_COPIED!, kept !CSD_KEPT!, skipped !CSD_SKIPPED!
exit /b 0

:skin
rem P15p: %1 = weapon code. Copies exactly build_%1\v_%1.mdl and build_%1\p_%1.mdl (the one exception is the pinned P228 sound block, P15ca.13) from the human's skins folder (TF_SKINS_DIR, read-only for us) to
rem models\weapons\%1\ in the install, replacing the model an older row put there. P15q: an optional %2 = the name in the skins folder when it differs from the code
rem (call :skin glock-18 glock18 copies build_glock18\v_glock18.mdl to models\weapons\glock-18\v_glock-18.mdl). No hash pin: the human updates these files and a re-run picks up the
rem new one. Nothing else in that folder is read (never .bak or output\; from raw\ only the files named by a "call :skinsound" line). A missing folder or file prints a SKIP line and the old model stays.
rem A later weapon is one "call :skin <code>" line.
set "SKNAME=%~2"
if "%SKNAME%"=="" set "SKNAME=%~1"
call :skinfile %1 v %SKNAME%
call :skinfile %1 p %SKNAME%
exit /b 0

:skinfile
rem %1 = weapon code (destination), %2 = v or p, %3 = the name in the skins folder
set "SKSRC=%TF_SKINS_DIR%\build_%~3\%~2_%~3.mdl"
if not exist "!SKSRC!" (
  echo SKIP skin %~1: %~2_%~3.mdl not found in "%TF_SKINS_DIR%\build_%~3", the old model stays
  exit /b 0
)
set "SKDST=%DST%\models\weapons\%~1\%~2_%~1.mdl"
for %%D in ("!SKDST!") do if not exist "%%~dpD" mkdir "%%~dpD"
copy /y "!SKSRC!" "!SKDST!" >nul || (echo COPY FAILED: skin %~1 %~2_%~1.mdl & set MISSING=1 & exit /b 0)
set SKH=
for /f "skip=1 tokens=* delims=" %%H in ('certutil -hashfile "!SKSRC!" SHA256 ^| findstr /v "CertUtil"') do if not defined SKH set SKH=%%H
set SKH=!SKH: =!
echo skin %~1: %~2_%~1.mdl copied (sha256 !SKH:~0,16!)
exit /b 0

:skinas
rem P15db.4: %1 = a source .mdl (full path), %2 = its destination under %DST%. Like :skinfile without the build_<code> naming; no hash pin; a missing source prints SKIP and the old model stays.
set "SASRC=%~1"
if not exist "!SASRC!" (
  echo SKIP model: "!SASRC!" not found, the old model stays
  exit /b 0
)
set "SADST=%DST%\%~2"
for %%D in ("!SADST!") do if not exist "%%~dpD" mkdir "%%~dpD"
copy /y "!SASRC!" "!SADST!" >nul || (echo COPY FAILED: model %~2 & set MISSING=1 & exit /b 0)
set SAH=
for /f "skip=1 tokens=* delims=" %%H in ('certutil -hashfile "!SASRC!" SHA256 ^| findstr /v "CertUtil"') do if not defined SAH set SAH=%%H
set SAH=!SAH: =!
echo model %~2 copied (sha256 !SAH:~0,16!)
exit /b 0

:skinsound
rem %1 = a file under TF_SKINS_DIR\raw\, %2 = its destination under %DST%. The human's own sounds (raw\<code>\sound\...): no hash pin; a missing file prints a SKIP line
rem and the installed sound stays. Only the files named in a "call :skinsound" line are read from raw\.
set "SSSRC=%TF_SKINS_DIR%\raw\%~1"
if not exist "!SSSRC!" (
  echo SKIP skin sound: "!SSSRC!" not found, the old sound stays
  exit /b 0
)
set "SSDST=%DST%\%~2"
for %%D in ("!SSDST!") do if not exist "%%~dpD" mkdir "%%~dpD"
copy /y "!SSSRC!" "!SSDST!" >nul || (echo COPY FAILED: skin sound %~2 & set MISSING=1 & exit /b 0)
echo skin sound: %~2 copied
exit /b 0

:genring
rem P15ag: %1 = destination under %DST%. Generates the flashbang ringing (our own sound, nothing third-party): scripts\gen-flash-ring.ps1, destination through the environment (TF_RING_DST).
set "T=%DST%\%~1"
for %%D in ("!T!") do set "DDIR=%%~dpD"
if not exist "!DDIR!" mkdir "!DDIR!"
set "TF_RING_DST=!T!"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0gen-flash-ring.ps1"
if errorlevel 1 (
  echo GENERATE FAILED: %~1
  set MISSING=1
  exit /b 0
)
set /a COPIED+=1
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

:check
rem %1 = source file, %2 = pinned SHA-256. Verifies existence and hash WITHOUT copying; any failure sets M3OK=0 (and MISSING / MISMATCH for the exit code).
if not exist %1 (
  echo MISSING source: %~1
  set MISSING=1
  set M3OK=0
  exit /b 0
)
set H=
for /f "skip=1 tokens=* delims=" %%H in ('certutil -hashfile %1 SHA256 ^| findstr /v "CertUtil"') do if not defined H set H=%%H
set H=!H: =!
if /i not "!H!"=="%~2" (
  echo HASH MISMATCH: %~1
  set MISMATCH=1
  set M3OK=0
)
exit /b 0

:convert
rem %1 = source WAV (float or 16-bit PCM, any channel count), %2 = destination under %DST%, %3 = pinned SHA-256 of the source, %4 = pinned SHA-256 of the converted copy (16-bit PCM mono, same rate).
rem Paths go to scripts\convert-wav-pcm16.ps1 through environment variables (never on its command line). Nothing from the source folder is run.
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
set "TF_CONV_SRC=%~1"
set "TF_CONV_DST=!T!"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0convert-wav-pcm16.ps1"
if errorlevel 1 (
  echo CONVERT FAILED: %~1
  set MISSING=1
  exit /b 0
)
set H=
for /f "skip=1 tokens=* delims=" %%H in ('certutil -hashfile "!T!" SHA256 ^| findstr /v "CertUtil"') do if not defined H set H=%%H
set H=!H: =!
if /i not "!H!"=="%~4" (
  echo HASH MISMATCH after the conversion, removed: !T!
  del "!T!"
  set MISMATCH=1
  exit /b 0
)
echo converted %~nx1 into %~2 ^(16-bit PCM mono; source and output hashes match the pins^)
set /a COPIED+=1
exit /b 0

:repair
rem %1 = source WAV, %2 = destination under %DST%, %3 = pinned SHA-256 of the source, %4 = pinned SHA-256 of the repaired copy.
rem Paths go to PowerShell through environment variables (never on its command line). Nothing from the source folder is run.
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
set "TF_REPAIR_SRC=%~1"
set "TF_REPAIR_DST=!T!"
powershell -NoProfile -Command "$b=[IO.File]::ReadAllBytes($env:TF_REPAIR_SRC); if([Text.Encoding]::ASCII.GetString($b,50,4) -ne 'data'){exit 3}; $n=$b.Length-58; $b[54]=$n -band 255; $b[55]=($n -shr 8) -band 255; $b[56]=($n -shr 16) -band 255; $b[57]=($n -shr 24) -band 255; [IO.File]::WriteAllBytes($env:TF_REPAIR_DST,$b)"
if errorlevel 1 (
  echo REPAIR FAILED: %~1
  set MISSING=1
  exit /b 0
)
set H=
for /f "skip=1 tokens=* delims=" %%H in ('certutil -hashfile "!T!" SHA256 ^| findstr /v "CertUtil"') do if not defined H set H=%%H
set H=!H: =!
if /i not "!H!"=="%~4" (
  echo HASH MISMATCH after the repair, removed: !T!
  del "!T!"
  set MISMATCH=1
  exit /b 0
)
echo repaired the data length of %~nx1 into %~2 ^(source and output hashes match the pins^)
set /a COPIED+=1
exit /b 0
