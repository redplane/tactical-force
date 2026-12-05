# P15ae evidence (2026-12-06)

Screenshots are not committed (size); they are under `D:\big-projects\hl-p15ac\.tools\evidence\p15ae\` (test build, `tf_grenadetest`, SP, 1600x900):
1. `1-live-line-readout.png`: the meter in hand, the green line from the AR-10 barrel tip to the crosshair, `204 Unit - 5.17 meter` under the crosshair.
2. `2-dot-A-preview.png`: dot A placed on a 5 m stripe edge, the preview line A -> aim, `197 Unit - 5.00 meter` (A to the aim point) under the crosshair.
3. `3-A-B-label-on-line.png`: A and B placed across two 5 m stripes (A x = 787.9, B x = 984.8): the label `197 Unit - 5.00 meter` on the A-B line, nothing under the crosshair.
4. `4-zoomed-A-B-label.png`: zoomed (Fire2, the AR-10 reticle), A and B on the floor ~52 m away, the label `187 Unit - 4.76 meter` on the line, readable.

A-B measured: 196.9 u = 5.00 m (3). Log lines:
```
TFMETER dot=A pos=(787.9 0.0 0.0) barrel=203.7 u (5.17 m)
TFMETER dot=B pos=(984.8 0.0 0.0) ab=196.9 u (5.00 m)
TFMETER clear
TFMETER dot=A pos=(2207.3 75.0 0.0) barrel=2059.3 u (52.31 m)      (zoomed)
TFMETER dot=B pos=(2192.6 261.8 0.0) ab=187.4 u (4.76 m)
```
Self-tests: 20 suites in SP (one known asset failure, see below), `tf_meter_selftest` 61 passed, `tf_test_meter` PASS in SP and MP (both clients). MP: a remote client's three real clicks (host-driven input) are counted once each on the server (`TFMETER click side=server` n=11..13) and on the client (A, B, clear).
Real build: `give meter` -> "Attempted to create unknown entity type meter", `tf_dev_meter_print`, `tf_dev_meter_clear`, `tf_meter_selftest`, `tf_test_meter`, `tf_dev_aimdist` unknown; no Host_Error.
Known, unrelated: `tf_grenade_selftest` "P15ac anims" pins the holster length 2.733 s; the human's newer installed v_m-61.mdl has `holster` 0.8 s and a new `holster_pulledpin` 2.733 s.
