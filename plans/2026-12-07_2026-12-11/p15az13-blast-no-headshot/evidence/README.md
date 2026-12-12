# P15az.13 evidence

Test build, own dist, `TF_NO_MOUSE=1`, scratch `TF_LOADOUT_DIR`, `TF_EXPECT_KIND=test`, `fy_dust_c11`; single-player (`blast-sp-*.txt`) and multiplayer listen server (`blast-mp-*.txt`). "Before" is the same build with the blast rule off (`EffectiveHitgroup` returning the trace group); "after" is the shipped code. The holder has 1000 health; the stages are in `server/tf_shield_test.cpp` (`tf_test_shield <n> blastdirect | blastradius`, config `cfg/az13_blast.cfg`).

`blastdirect <group> <blast|bullet>`: one hit with the trace hit group the engine would hand to `TraceAttack` (1 head, 2 chest, 3 stomach, 6 leg), as `RadiusDamage` does for a blast. `blastradius <elevation> 60`: 60 real `RadiusDamage` blasts of 120, radius 300, from 100 u at that elevation (the player's body target is random, so the traces meet the head, chest...).

| case | before (SP = MP) | after (SP = MP) |
|---|---|---|
| blast 120, head trace, no shield | 480 (x4), m_LastHitGroup 1 | **120**, m_LastHitGroup 0 |
| blast 120, chest / stomach / leg trace | 120 / 150 / 90 | **120 / 120 / 120** |
| blast 120, head trace, shield holds it (box in line) | before 480, after 400 | **before 120, after 40** (120 - 80) |
| blast 120, chest / stomach / leg trace, shield | after 40 / 70 / 10 | **40 / 40 / 40** |
| bullet 30, head / chest / stomach / leg | 120 / 30 / 37 / 22 | 120 / 30 / 37 / 22 (x4 head kept) |
| 60 real blasts at 45 degrees (all head traces) | 351..358 | **87..89** |
| 60 real blasts at 60 degrees | 87..363, hit group set 57 times | **87..90**, never a hit group |
| 25 degrees / level (against a wall: start-solid, full 120) | up to 480 / 120 | 120 / 120 |

The real blasts' damage is the blast's own distance falloff (about 87 at 85 u); a blast never does more than its 120 and never records a hit group (`m_LastHitGroup` generic), so it never plays the head death animation. There is no kill feed or headshot icon in the game that reads a hit group (grep), nothing else to change. `log-selftests`: see the P15az.12 evidence (`tf_weapons_selftest` 1147 passed, 0 failed: 4 new checks for the blast rule).
