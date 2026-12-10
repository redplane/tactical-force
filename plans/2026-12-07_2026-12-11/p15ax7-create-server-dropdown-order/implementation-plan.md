# P15ax.7: Create server dropdown draw order (developer, 2026-12-10)

Bug (human, screenshot): on Multiplayer > Create server the open Mode list is painted behind the Map row.

Root cause: mainui draws items in the order they were added. `_Init` added `... password, mode, map`, so `map` (the row below `mode`) was painted after, and over, the open Mode list. The Map list had the same issue only against controls added after it (none), so it was fine.

Fix (PrimeXT `menu/tf_create_server_menu.cpp`): add order is now `room, type, target, players, password, map, mode`: every dropdown comes after every control its list can cover (mode last/topmost, map before it). Test build only: `tf_dev_createserver opendrop mode` opens the Mode list (default still Map).

Other screens: Join server has one dropdown (`modeFilter`), already added last; Loadouts has no dropdown. No change.

Tests: no automated suite; test-build screenshots (Mode open, Map open) and a real-build smoke run of the form. Fork: branch `tf/p15ax7-dropdown-order` from `tf-base-195`, tag `tf-base-196`. No FGD, env var, DB change.

Evidence: `evidence/mode-open.png`, `evidence/map-open.png` (test build), `evidence/real-form.png` (real build).
