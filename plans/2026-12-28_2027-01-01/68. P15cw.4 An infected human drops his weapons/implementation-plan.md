# 68. P15cw.4 An infected human drops his weapons: implementation plan

Run mode: the human said "approve, I care about the final result": no stop for approval; plan written, then implemented.
Design: `architecture-design.md` (approved 2027-01-01, Q9-Q12 at the defaults). No departure from it.

## Changes (fork `redplane/PrimeXT`, branch `tf/infected-drops-weapons` from `tf-base-474`; then `hl` PR for the gitlink + plan)

- `server/player.h/.cpp`: new `int CBasePlayer::TF_DropLoadoutWeapons( const char *why )` = the body of the `GR_PLR_DROP_GUN_TF`
  branch of `PackDeadPlayerItems` (choose, split the reserve, drop the boxes, log `TFDROP <why>: <n> weapon(s) dropped`, return the
  count; no `RemoveAllItems`). `PackDeadPlayerItems` calls it with `"death"` then `RemoveAllItems( TRUE )`: a death is unchanged.
- `game_shared/tf_zombie_rules.h/.cpp`: `enum class ZombifyCause`, `DropsWeaponsOnZombify( RoundKind, ZombifyCause )`, `CauseFromWhy( why )`.
- `server/tf_zombie_server.cpp`: `Zombify` drops first (Classic + First / Infect), logs `TFZOMBIE infect-drop`, then `RemoveAllItems( FALSE )`
  as today (a pulled pin goes back in, nothing thrown: Q11).
- `client/tf_zombie_selftest.cpp`: `TestDropsOnZombify`. `server/tf_zombie_test.cpp`: live stage `tf_test_zombie infectdrop`.
- `TACTICAL_FORCE.md`: section "An infected human drops his weapons (P15cw.4)".
- No FGD, catalogue, ammo, weapon or asset change (no new weapon). No new cvar. No database. No env var.

## Test cases

- Selftest `TestDropsOnZombify` (pure): Classic + Infect / First true; Classic + Test / SurvivorRound / Nemesis false; Survivor and
  Nemesis rounds false for every cause; `CauseFromWhy` for the four texts, "test", "" and nullptr.
- Live `tf_test_zombie infectdrop`: M4A1 + USP + frag with the pin out, infected by `Infect`: two boxes near him (M4A1 with its clip and
  5.56 reserve, USP with its rounds and .45 reserve), he holds only the knife, armour 0, no ammunition, no live grenade, no grenade box;
  a zombie touching a box takes nothing; a second human touching it gets the M4A1; a `test`-cause conversion drops nothing.
- Existing tests touched: none (`TestZombify`, `tf_loadout_test`, `tf_dropped_items_test` keep passing; `Zombify( ..., "test" )` is not a drop cause).
- Evidence: the two stages in the test build, a natural Classic round with bots (the `first` drop at the countdown end) with screenshots
  of the boxes, one real-build smoke.

## Branch / PR plan

Fork PR `tf/infected-drops-weapons` -> `master`, merge, re-fetch tags, take the next free `tf-base-N` (task 65 runs in parallel), then
`hl` PR `features/p15cw4-infected-drops` bumping `game/primext` (rebase on conflict).

## Result (implemented)

- Fork PR redplane/PrimeXT#478 merged, tag `tf-base-477` (tf-base-475 and 476 were taken by tasks of the P15cx line while this ran; rebased once, only `TACTICAL_FORCE.md` conflicted).
- `tf_zombie_selftest` 292 passed / 0 failed (`TestDropsOnZombify`), `tf_loadout_selftest` 459 / 0, `tf_test_zombie infectdrop` 11 / 0 (rerun on the merged state), `tf_test_loadout packs-death` and `strip` ok (a death still logs `TFDROP death`), `tf_test_dropclean all` pass.
- Natural Classic round with bots: the first zombie dropped 2 boxes (`TFDROP first: 2`), three bots infected during the round dropped 2 each (`TFDROP infect: 2`); Survivor and Nemesis rounds: `Zombify` logs no `infect-drop`, no box.
- Real build: `scripts\smoke-map.bat de_dust2_cz 40` logcheck OK; a 2500-frame multiplayer Zombie match with 5 bots on the real build: logcheck --quiet OK.
- Existing stage `tf_test_zombie zombify` run out of phase (after a bot was already picked as first zombie) fails its old "another player is still a human" check: a precondition of that stage, not touched by this task.
- Evidence files in `evidence/` (screenshots of the dropped pistol box after an infection, logs).
