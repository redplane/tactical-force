# N4 note (2026-11-29)

N4 without the opt-out exited 9: a stock CS map has no pxrad world-lights lump, so the required "N world lights" line never appears (N4-smoke.txt).
Human decision (option 1): `smoke-map.bat <map> [secs] --no-world-lights` / `logcheck.py engine ... --no-world-lights` skip only that requirement. Default unchanged.
This deliberately overrides description.txt's "no change to the smoke-check tools" for this one point.
- N4b: fy_dust_c11 with the opt-out: exit 0.
- N4c: tf_lighttest without the opt-out: exit 0 (5 world lights); the same log with that line removed fails with "missing required line [\d+ world lights]" (full check still enforced).
- Unit tests: scripts/maps/tests/test_logcheck_no_world_lights.py (new, 3 cases); the whole scripts/maps suite: 56 tests OK. No existing test changed.
