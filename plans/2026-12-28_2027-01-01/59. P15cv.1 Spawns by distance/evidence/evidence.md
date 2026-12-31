# P15cv.1 evidence

Test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` a scratch folder, `run.bat` 1600x900, no mouse capture, 8 bots + the human host as Special Force, `mp_roundtime 0.5`, `p15cv1_natural.cfg` (natural rounds, then `tf_dev_hostage_spawn_keep 5000` and more rounds for the kept case). Log excerpts: `cs_office_log_excerpt.txt`, `cs_italy_log_excerpt.txt`.

- `tf_mode_selftest: 377 passed, 0 failed` on both maps (includes the new `TestHostageSpawnBand`, the changed `TestSpawnClassFor` and `TestHostageSpawnGenerate`).
- **cs_office, natural:** `TFHOSTAGE spawns swap=1 route=117.2 keep=60 sf=info_player_deathmatch sf-spawns=10 rebel=zone-gen band=default points=12` (generated in 1.9 ms from 139 navigation candidates, file written, waypoints). Special Force start at `rebel-spawn` points (9 of 9). Every Rebel start (14 `spawn-band` lines over 2 natural rounds and the kept rounds) is inside band step 0: zone route 19.6 to 38.7 m (limit 15-40), 31.7 m or more from every Special Force spawn by route and straight line, never in sight, 44 m or more from a hostage (limit 20), `step-fit=0`.
- **cs_office, kept case** (`tf_dev_hostage_spawn_keep 5000`): `swap=0 route=117.2 keep=5000 sf=info_player_start`, the old file is regenerated (`why=stale-swap`), Special Force start at `ct-spawn` points (5 of 5), the Rebels again in band step 0.
- **cs_italy, natural:** `swap=1 route=140.6`, band `default`, 12 points; Rebel starts all `step-fit=0` (zone route in 15-40 m, 94-120 m from hostages).
- **cs_italy, kept case:** `swap=0`, Special Force at `ct-spawn`; their own spawns lie in the rescue zone, so band step 0 has too few points and the build relaxed: `band=wide-band` (step 2, zone band 10-60 m), `why=stale-swap`; the Rebel starts show `step-fit=2` (zone route 10-60 m), still 20 m or more from Special Force and out of sight.
- No Rebel inside a zone or within 20 m of a hostage; no `Host_Error`; two natural rounds per map ended `hostages-not-rescued` by the clock (bot behaviour is task 63).
- Real-build smoke: see the PR (`scripts\smoke-map.bat cs_office 45`).
- Real-build smoke (scripts/smoke-map.bat cs_office 45, kind=game): logcheck: engine log OK (0 warnings).
- PrimeXT PR 471 merged, tag tf-base-470.
