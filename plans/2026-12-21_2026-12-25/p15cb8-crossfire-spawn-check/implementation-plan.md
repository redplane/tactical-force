# P15cb.8: de_crossfire spawn check (developer, 2026-12-22)

## 1. Cause (measured)
The mesh is right; the **check** was wrong. `tf_test_navmesh` looked for an area under `origin.z - 36` (the spawn's feet if it stood on the floor) within 32 u of an
area floor. De_crossfire's spawn points **hover above the floor**: the standing hull dropped from the point comes to rest 40 to 76 u lower (the game drops the
player on spawn). Example: spawn (-368 368 -1776): hull rests at floor -1847, the area under it (area 220) has floor -1852; the check compared -1812 with -1852 = 40 u > 32 u.
All 15 failing spawns were such cases (`evidence/de_crossfire-before-the-fix.log`: each line shows the hull drop and the area under it a few units from the real floor).
The generator was never at fault (it drops its seeds 256 u, and the single connected part holds all 504 nodes).

## 2. Change (test build only, no decision needed)
Fork `server/nav/tf_navmesh_test.cpp`: the spawn list uses the feet where the standing hull rests under the point (`UTIL_TraceHull` 300 u down, fallback origin - 36 when it starts
in solid or finds nothing); the diagnostic for a spawn without an area stays (hull drop, nearest areas; up to 16 lines instead of 4). No generator, compiler, bot or real-build code changes.

## 3. Tests
`tf_test_navmesh` is the live test (no self-test covers the engine trace). Before: de_crossfire 6 passed / 2 failed. After: **8 / 8** (`spawn-area` 40 of 40, `spawn-connected` 40 of 40).
Regression on `fy_dust_c11` (36 / 36, 36 / 36), `de_dust2_cz` (40 / 40), `as_oilrig` (36 / 36, 34 of 36 connected = the 90 % rule), each 8 / 8. Real build: `smoke-map` `de_crossfire` clean.
Existing tests touched: none (the check itself is changed; it is not a test case with an expected number).

## 4. Outcome
Done; no human decision needed. Evidence in `evidence/`.
