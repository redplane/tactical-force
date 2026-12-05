# P15ad evidence (2026-12-05)

Screenshots are not committed (size); they are under `D:\big-projects\hl-p15ac\.tools\evidence\p15ad\`:
1. `1-floor-5m-stripe.png`: SP, AK-47 aiming at the floor stripe edge 25 m from the west wall: `927 Unit - 23.56 meter` (eye to hit; the 5 m stripes of `tf_grenadetest` are 197 u).
2. `2-end-wall.png`: SP, aiming at the end wall: `2550 Unit - 64.76 meter`.
3. `3-mp-client-aims-at-host-player.png`: MP client (800x450) aiming at the host player: `784 Unit - 19.91 meter`, hit=player.

Log lines (test build, `tf_dev_aimdist_print`):
```
TFAIMDIST eye=927.4 u (23.56 m) barrel=915.8 u (23.26 m) src=muzzle hit=world w=ak-47
TFAIMDIST eye=2549.6 u (64.76 m) barrel=2538.0 u (64.46 m) src=muzzle hit=world w=ak-47
TFAIMDIST eye=784.0 u (19.91 m) barrel=772.3 u (19.62 m) src=muzzle hit=player w=ak-47     (MP client)
tf_aimdist_selftest: 20 passed, 0 failed
```
Real build smoke: `Unknown command: tf_dev_aimdist`, `tf_dev_aimdist_toggle`, `tf_dev_aimdist_print`, `tf_aimdist_selftest`; no `Host_Error`.
Existing 20 self-test suites: 0 failed.
