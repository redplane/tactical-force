# P14o implementation plan and result: a dead human NPC lies on the floor

STATUS: IMPLEMENTED (human 2026-12-01: "Make sure when npc is dead, the body needs to be dropped on the ground. This behavior must be the same for every human npc. Check and give me evidence."; no approval gates). Fork PR redplane/PrimeXT#88 merged, tag `tf-base-87` (from `tf-base-86`).

## Changes
Fork (`tf/p14o-npc-corpse-on-ground`): `game_shared/npc/tf_npc_corpse.h` (`CorpseGrounded`, `CorpseFallStep`, `kCorpseGroundTol` 0.5, `kCorpseFallAccel` 800, `kCorpseMaxDrop` 2048), `server/npc/npc_base.{h,cpp}` (`CNpcBase::SettleCorpse`, called from `MonsterThink` while `DEAD_DYING` and from `RunTask` when `TASK_DIE` ends, before the P14h timer is armed; saved fields), `server/npc/tf_npc_spawner.{h,cpp}` (test build: `tf_npc_corpse_ground`, `tf_npc_setpos`), `client/tf_npc_selftest.cpp` (`TestNpcCorpseGrounded`), `TACTICAL_FORCE.md`. hl: gitlink -> tf-base-87, the convention line in `CLAUDE.md` and `.claude/agents/{architect,developer,product-owner}.md` (CRLF, after the "NPC assets" line, the human's text), this plan, evidence.

## Rule
While dying, a body that rests on its box (`FL_ONGROUND`) falls with gravity to the floor under its centre; at the end of the death animation one final settle puts the box on the floor (also raising a sunk body). It lives in `CNpcBase`, so every human NPC type (all inherit it) gets it; the type row has no field to turn it off. P14h: the removal count still starts when the death animation ends; the client P14n snap sees gap 0 for a settled corpse.

## Check on tf-base-86 (before = `tf_npc_corpse_ground 0`; gap = server origin minus the trace-down floor, lowbone = lowest bone above the floor; log `TFNPC corpse settled`)
See `evidence/p14o-log-summary.txt`. Bodies killed mid-stair, on the top edge of the stairs (two spots) hung **16 u** (lowbone 19.6) and on a ramp **2.4 u**; flat ground, running, kneeling sniper and the two falls (40 u, 120 u with the engine's gravity) were already at 0. With `FL_ONGROUND` stuck on a box in the air the body stayed **132 u** up, and one placed 10 u into the floor stayed sunk (-10). After the fix every case ends at gap 0 / lowbone 3.7 (the dead pose's body thickness).

## Tests
`TestNpcCorpseGrounded`: grounded tolerance both ways and NaN; a grounded body does not move; a sunk body is raised at once; a 16 u hang falls 8 u in the first 0.1 s and reaches the floor exactly within 3 steps; one long step never passes the floor; NaN gap, NaN or non-positive dt -> 0; every NPC type row is a registered `npc_` class (the one base path). **Existing tests touched: none.** All 12 self-test groups pass (tf_npc_selftest 282 passed, 0 failed). Both x64 builds clean; real-build smoke (no Host_Error). P14h: 9 timers armed, 8 corpses removed in the run (the last one cut by the quit).

## Evidence (screenshots from a low side camera, before / after, `evidence/shots/`)
`c1_stairs_mid`, `c2_stairs_top_edge`, `c3_ramp`, `c4_drop_40`, `c5_flat`, `c6_sniper_kneel`, `c7_drop_120`, `c8_running` (the run case is a host view). Not photographed: the two artificial cases of the log table (box stuck in the air, sunk), numbers only. The stair cameras sit inside the stairwell, so those views are rough; the numbers are the proof. Run configs in `evidence/cfg/`.
