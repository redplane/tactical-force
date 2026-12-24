# P15ci.7 - zombies wore a bomb backpack (bug fix) and the zombie hand model

Human report: "in de_dust2_cz, I saw some zombies wearing bomb backpack, why?"

## Root cause (reproduced, test build, Zombie match on de_dust2_cz with bots)
- Server side is clean: `tf_dev_zombie_dump` shows every zombie with `body=0`, only `weapon_knife`, no C4 (TF_UpdateCarrierBody, Zombify/RemoveAllItems and the round code are right; no C4 is given in a Zombie match).
- The client is the cause: `CStudioModelRenderer::StudioSetEntity` (`client/render/gl_studio_init.cpp`) keeps the stock Half-Life "helmet hack" (`curstate.body = 1` on every player model) and exempted only terror, sas and vip.
  `models/player/zombie/zombie.mdl` (the Zombie Plague model, bodypart `backpack`: model 0 `blank`, model 1 `bomb`, texture Backpack1.BMP) is not exempted, so it was always drawn with body 1 = the bomb backpack.
- Proof: with the server body forced to 1 and to 0 the screenshots are identical (backpack in both); after the fix the same zombies show no backpack, from behind.
- The missing-install guess did not hold: the stock Half-Life `valve\models\player\zombie\zombie.mdl` (no backpack part) is found by the engine when `tactical-force\models\player\zombie` is absent, so the model counts as installed.
  The import script had no row for the player copy (only `models\npc\zombie`); P15ci.7 adds one.

## Fix
- `game_shared/tf_player_body.h`: `ForcesHelmet( modelName )`, true only for the stock `models/player.mdl`. The client hack calls it, so every Tactical Force player model (terror, sas, vip, zombie, a future one) keeps the body the server sent.
- `client/tf_player_body_selftest.cpp`: `tf_player_body_selftest` (7 checks). Server: `tf_test_zombie body` (6 checks: a human with a C4 out of hand wears the pack, a zombie carries no C4 and no gun, body 0, every living zombie body 0). `tf_dev_zombie_dump [player body]` prints side, body, model, items.
- Fallback look model (missing zombie model): the existing `TFZOMBIE warning: player model ... is missing (the zombie keeps the look model)` stays; the look is a Rebel or Special Force soldier. Whether to refuse or tint is a design decision, not taken here (reported).

## Zombie hand model (extra scope)
- `scripts/import-dev-assets.bat`: `call :skin zombie-classic knife_zombie` (the human's `build_knife_zombie\v_knife_zombie.mdl`, no rename, nothing committed), a plain row for `models\player\zombie\zombie.mdl` (same hash as the npc copy); counts 429 -> 430.
- `TFZOMBIE warning: hand model ... is missing` is gone (`precache ... hand=1`); `tf_melee_selftest` checks the Classic hand for real (`PASS P15ci.2 hand model: the Classic hand has all 6 melee animations`).

## Files
game/primext: `game_shared/tf_player_body.h`, `client/render/gl_studio_init.cpp`, `client/tf_player_body_selftest.cpp`, `client/CMakeLists.txt`, `client/hud_spread_debug.cpp`, `server/tf_zombie_test.cpp`.
hl: `scripts/import-dev-assets.bat`, `plans/.../p15ci2-classic-zombie/implementation-plan.md` (path note), this folder, gitlink. No FGD, weapon, version or env-var change; no database.

## Evidence
Test build run (`bp-fixed`, `bp-fixed2`): tf_test_zombie match 6/look 25/zombify 26/body 6/speed 15, tf_zombie_selftest 177, tf_player_body_selftest 7, tf_melee_selftest 169, tf_weapon_anim_selftest 199, tf_hud_selftest 239, tf_mode_selftest 270, tf_ghost_selftest 112, tf_bot_selftest 1346, tf_vip_selftest 72, tf_viewmodel_style_selftest 88, tf_view_tilt_selftest 28, tf_weapons_selftest 1305: 0 failed.
Real build: Zombie match on de_dust2_cz with bots, `logcheck --quiet` OK. Scratch dist and `TF_LOADOUT_DIR` in the worktree only.
