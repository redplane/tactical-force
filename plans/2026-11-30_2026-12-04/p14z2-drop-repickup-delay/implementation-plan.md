# P14z2 - implementation plan (gates waived by the human, 2026-12-02)

## Root cause
`CWeaponBox::Touch` had no dropper rule. `TF_PackWeaponInBox` creates the box at the player's origin + 10 units, thrown forward at 400 u/s,
with `pev->owner` = the dropper. When the throw ends inside the dropper's hull (standing against a wall, a ledge, a crate, or after a short
throw the player walks onto) the box lands touching the dropper, the engine runs `Touch`, and the slot rule is satisfied (the dropper just
freed the slot), so the weapon goes straight back. Reproduced before the fix on de_dust2_cz, walking into a wall and dropping (SP): `box
taken: weapon_ak47` 0.1 s after the drop, then the USP the same way, the player kept both. Not a spawn position, velocity, box-to-box or
slot-rule fault: the slot rule is correct, nothing stops the dropper from re-taking.

## Fix (the likely one, confirmed)
The dropper cannot take its own box back for `tf_loadout::kDropRepickDelay` = **1.0 s**; others at once. Why 1 s: the throw plus settling is
about 0.4 s, so 1 s covers it with a margin (the box has landed and the player has seen the weapon go) and is still short enough that
stepping back to a weapon you dropped feels CS-like. One funnel: `TF_PackWeaponInBox` is the body of the G drop, the give-replace swap drop
(both via `TF_DropItem`) and the death drop (`TF_DropWeaponInBox`), so every path gets it. No SP/MP branch.

## Changes (fork `redplane/PrimeXT`, branch `tf/p14z2-drop-repickup-delay`, PR #113, tag `tf-base-112`)
- `game_shared/weapons/tf_loadout.h/.cpp`: `kDropRepickDelay`, pure `MayTakeDroppedBox( isDropper, now, untilTime )`.
- `server/weapons.h/.cpp`: `CWeaponBox::m_flDropperNoTakeUntil` (saved, `FIELD_TIME`), `m_bDropperRefusedLogged` (log once per box);
  `Touch` refuses the owner until the time (log `TFDROP box refused: ...`); `TF_PackWeaponInBox` stamps the time.
- `server/game.cpp` (test build only): `tf_test_droprepick <client#> [setup|tobox|strip|report|touch]`.
- `TACTICAL_FORCE.md`: the rule and the test command.
- `hl`: gitlink `game/primext` to `tf-base-112`; this folder.
- No FGD change (no weapon), no back-weapon or ground data file, no new cvar, no database, no environment variable.

## Tests (test build, `TF_EXPECT_KIND=test`)
`tf_test_droprepick 1` (run on the active rules, SP and listen server): two drops in a row make two boxes and leave the player empty-handed;
both boxes put at the dropper's feet and touched stay; `MayTakeDroppedBox` boundaries (dropper before / at / after the end, other player);
after the delay the dropper takes both back; in MP a second client takes both at once and the boxes are gone (SP prints the skip line).
Live stages with the real `drop` command and the engine touch: SP and MP (listen server, 2nd client). Existing tests touched: none; the 12
self-tests were re-run unchanged.

## Results
- Before the fix (wall drop, SP): both weapons re-taken within 0.1 s. After: `TFDROP box refused: ... cannot take it back for 0.55 s more`,
  the player stays empty-handed, and takes the box by itself once the second is over.
- `tf_test_droprepick 1`: PASS single-player and PASS multiplayer (client 2 present).
- Live SP: AK-47 then USP dropped 0.7 s apart, player on the boxes: USP box refused (0.55 s left), both taken after the delay.
- Live MP: client 2 stepped onto the host's AK-47 box at once and took it; host stepped onto its own USP box 0.7 s after the drop: refused
  (0.32 s left), empty-handed, took it after the delay.
- 12 self-tests: weapons 882, accuracy 333, crosshair 211, hud 163, minimap 101, nav 145, npc 377, occlusion 54, player_anim 156, scope 127,
  studio_blend 19, trigger 504, all 0 failed; `tf_test_nextweapon` PASS.
- Real build smoke (SP and listen server with a second client, de_dust2_cz): `drop` ran, no Host_Error / Sys_Error.
- Screenshots (not committed): dist\x64\tactical-force\scrshots of the evidence run (empty-handed after the two drops, SP and MP).
