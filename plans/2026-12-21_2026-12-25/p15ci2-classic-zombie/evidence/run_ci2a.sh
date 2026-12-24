#!/bin/bash
# P15ci.2 run a: selftests, server tests (zombify, speed, heal), humanize
source /d/big-projects/hl-p15cg6/.tools/drv.sh
newrun ci2-a; MAXP=6
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 10
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 15
send host "echo ===SELFTESTS" "tf_zombie_selftest" "tf_melee_selftest" "tf_weapon_anim_selftest" "tf_hud_selftest" "tf_create_server_selftest" "tf_map_vote_selftest" "tf_mode_selftest" "tf_handshake_selftest" "tf_server_list_selftest" "tf_team_choice_selftest" "tf_ghost_selftest" "tf_bot_selftest" "tf_vip_selftest" "tf_nametags_selftest" "tf_playermarks_selftest" "tf_spectate_selftest" "tf_intermission_selftest" "tf_loadout_selftest" "tf_locked_rules_selftest" "tf_map_capacity_selftest" "tf_version_selftest" "tf_killcam_selftest" "tf_shield_selftest" "tf_armour_selftest" "tf_damage_kind_selftest" "tf_viewmodel_style_selftest" "tf_view_tilt_selftest" "tf_scope_selftest" "tf_accuracy_selftest" "tf_grenade_selftest" "tf_trigger_selftest" "tf_weapons_selftest" "tf_navmesh_selftest" "tf_nav_selftest" "tf_nav_danger_selftest" "echo ===SELFTESTS-DONE"
waitlog host "===SELFTESTS-DONE" 240 || exit 1
sleep 3
send host "echo ===MATCH" "tf_test_zombie match" "echo ===ZOMBIFY-HOST" "tf_test_zombie zombify 1" "echo ===ZOMBIFY-BOT" "tf_test_zombie zombify 2" "echo ===SPEED-PLAIN" "tf_test_zombie speed" "echo ===MAKE" "tf_dev_zombie_make 1" "tf_test_zombie speed" "tf_dev_zombie_human 1" "tf_test_zombie speed" "echo ===MAKE-DONE"
waitlog host "===MAKE-DONE" 60 || exit 1
sleep 2
send host "echo ===HEAL" "tf_dev_zombie_make 1" "tf_test_zombie heal arm 1"
sleep 8
send host "tf_test_zombie heal check 1" "echo ===HEAL-DONE"
waitlog host "===HEAL-DONE" 30 || exit 1
sleep 2
send host "quit"
waitstop host 40
collect
