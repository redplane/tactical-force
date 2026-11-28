# P12b evidence

Dev build (`-DTF_DEV_TESTS`), x64, fork branch `tf/p12b-minimap-no-rim-labels` from `tf-base-23`, `de_crossfire`, 1280x720 SP and 960x540 listen server + second client.
Crops are the top-left 210x210 px of the screenshots; full screenshots are in git-ignored `.tools/p12b/`.

| ID | Result | File |
|---|---|---|
| E1 | `tf_minimap_selftest` 48/0, `tf_weapons_selftest` 219/0; clean x64 build (normal and dev) | `E1-selftests.txt` |
| E3 | after: no N/E/S/W letters and no dark discs in rotating and north-up modes; rim, ticks, arrow, frame, A badge present | `E3-after-rotating.png`, `E3-after-northup.png` |
| E5 | listen server with a second client connected, host minimap in both modes shows no letters; no `Host_Error`/`Sys_Error` on host or B | `E5-host-after.png`, `E5-host-filtered.log`, `E5-clientB-filtered.log` |
| E6 | nothing is drawn under the minimap (visible in the crops/screens) | |
| E2 (before shots) | NOT captured: no rebuild of `tf-base-23`; the diff removes exactly the two letter/disc draw blocks | |
| E4 (badge pinned at the former letter position), teammate dot / B walking out of range, B's own minimap screenshot | NOT run (B's screenshot only caught its console) | |
