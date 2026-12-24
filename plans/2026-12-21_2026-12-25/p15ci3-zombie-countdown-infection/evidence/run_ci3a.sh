#!/bin/bash
# P15ci.3 run a: every selftest (the same list as P15ci.2) and the match / look checks
source /d/big-projects/hl-p15cg6/.tools/drv.sh
newrun ci3-a; MAXP=6
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 12
send host "echo ===SELFTESTS" "tf_zombie_selftest" "tf_melee_selftest" "tf_weapon_anim_selftest" "tf_hud_selftest" "tf_create_server_selftest" "tf_map_vote_selftest" "tf_mode_selftest" "tf_handshake_selftest" "tf_server_list_selftest" "tf_team_choice_selftest" "tf_ghost_selftest" "tf_bot_selftest" "tf_vip_selftest" "tf_nametags_selftest" "tf_playermarks_selftest" "tf_spectate_selftest" "tf_intermission_selftest" "tf_loadout_selftest" "tf_locked_rules_selftest" "tf_map_capacity_selftest" "tf_version_selftest" "tf_killcam_selftest" "tf_shield_selftest" "tf_armour_selftest" "tf_damage_kind_selftest" "tf_viewmodel_style_selftest" "tf_view_tilt_selftest" "tf_scope_selftest" "tf_accuracy_selftest" "tf_grenade_selftest" "tf_trigger_selftest" "tf_weapons_selftest" "tf_navmesh_selftest" "tf_nav_selftest" "tf_nav_danger_selftest" "tf_bomb_selftest" "echo ===SELFTESTS-DONE"
waitlog host "===SELFTESTS-DONE" 300 || exit 1
sleep 3
send host "echo ===MATCH" "tf_test_zombie match" "tf_test_zombie look" "tf_test_zombie round" "echo ===DONE"
waitlog host "===DONE" 60 || exit 1
sleep 2
send host "quit"
waitstop host 40
collect
