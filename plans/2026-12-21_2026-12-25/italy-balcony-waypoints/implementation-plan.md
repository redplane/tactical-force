# cs_italy_cz west balcony: a route for the zombie bots (italy-balcony-waypoints)

Developer, 2026-12-25. Human: "I want bot to climb to reach to human. If needed, you edit waypoint for me, to make bot jump to balcony." Pre-approved, no plan gate.
Fork branch `tf/italy-balcony-waypoints` (PrimeXT #368, tag `tf-base-368`), hl branch `features/italy-balcony-waypoints`. The waypoint file is third-party data: never committed.

## The real route (BSP measured, `evidence/bsp.py`, `evidence/surv.py`; then proved in game)

The balcony is a wooden deck, floor z 160, x -1116 to -600 (and on east), y 606 to 830, with a 32 u railing (top z 192, a 4 u cap) on its north and west sides, 160 u above the canyon street (z 0) at its north face. The "tiers" of the previous task (z 40 / 69 / 105) are thin things the standing hull rests on, not stairs: a 4 u wall (z 40), **a barrel (octagon, top z 69, rim bevel from z 48)**, and **a 4 u wide moulding on the facade (top z 110, y 830 to 834)**. The route a player can take, every step proved in game by a zombie bot (`evidence/links-*.txt`):

1. street / kerb (z 8, a strip 8 u high east of the barrel) -> barrel top (z 69): rise 61, a crouch-jump (reach 62) onto the rim, then up its top;
2. barrel -> moulding (z 110): rise 41 along the facade (hull centre y 848, within 2 u of the wall line);
3. moulding -> deck lip (z 160, hull centres y 838 to 846 between the facade and the railing): rise 50, a crouch-jump from a standstill at the wall (the bots take it in 1 to 3 tries, 0.5 s);
4. deck lip -> over the 32 u railing -> deck.

The railing's top cannot be used as a step (a landing on a 4 u cap took 10 s and 5 to 13 takeoffs in the trials); the generated navigation mesh finds no route because it neither models the barrel rim nor the moulding. Spots (-1128,820,193) and (-816,832,192) are on the railing top, (-1128,712,160) is the 8 u lip outside the west railing; they are real standing places for the hull.

## Waypoint edit: `scripts/assets/italycz_balcony.py`

Deterministic; `python -I scripts\assets\italycz_balcony.py <original.pwf> <patched.pwf>`; checks the original (sha256 `2916c960...f35ae`, 481 nodes) and writes the file `scripts\assets\cz-maps.tsv` pins (sha256 `ebc5e945c8b195ecbcd9bf5a45ab0acd63c3ce04a9b6f0e9484d2cde645d6c00`, 491 nodes). Flag 1 = jump, 1|4 = crouch-jump (as the dust2 edit). New nodes (origin z = floor + 36):

| node | origin | what |
|---|---|---|
| 481 | -846 850 44 | the kerb (floor 8), walk links both ways to street nodes 261, 262, 287 |
| 482 | -884 848 105 | barrel top (69) |
| 483 | -858 838 146 | moulding (110), a node in the wall line: reached by standing on the moulding |
| 484 | -840 838 196 | deck lip (160) |
| 485 | -840 800 196 | deck, behind the railing |
| 486 | -1084 796 196 | deck NW |
| 487 | -1084 712 196 | deck W |
| 488 | -900 712 196 | deck centre |
| 489 | -648 712 196 | deck E |
| 490 | -1128 712 196 | the lip outside the west railing |

Links (up = jump flag, down = walk or drop): 481 -> 482 (1\|4, up 61), 482 -> 483 (1, up 41), 483 -> 484 (1\|4, up 50), 484 <-> 485 (1, over the railing), drops 482 -> 481, 483 -> 482, 483 -> 481, 484 -> 483, 484 -> 481; deck walk links 485-488, 488-489, 488-487, 487-486, 486-485, 489 <-> 401 (the island node, now on the graph); 487 <-> 490 (1). Node 283 gets the link back to 282 (a dead-end camp node). `like=262` copies the vis bytes. Backup of the source copy: `C:\Users\Techbank Software\Downloads\SyPB_Waypoint\cs_italy_cz.pwf.orig-2026-12-25` (the original); the edited file replaced `cs_italy_cz.pwf` there.

hl: `scripts/assets/cz-maps.tsv` pin updated; `scripts/assets/cz_maps.py` `fetch` now downloads the SyPB original (checks its hash) and applies the edit script before checking the pin (`PATCHED_PWF`, new test `test_fetch_patched_pwf_checks_original_then_patched`; 31 tests OK). `TestRealFile` pins only de_dust2_cz: nothing to change for cs_italy_cz. Waypoints still always win (`TestNavSourcePriority` unchanged, no mesh supplement).

## Bot code (PrimeXT #368, `tf-base-368`)

The links alone were not enough: zombie bots (250 u/s, a chase that goes straight at the human) fell off the route in six different ways, each found with `tf_test_zreach` / `tf_test_botreroute link` and fixed:

1. the follower counted a node as reached while the bot flew past it in the air under the ledge, and moved on: `FollowParams::landJumps` (zombies): the node at the end of a jump or crouch-jump link is reached only on the ground;
2. `MeleeFightStep`: the last-leg climb and ledge search straight at the human ran whenever the follower was momentarily cleared (every fight / hunt switch) and walked the zombie along the facade ledge over its end: now only when the waypoint path ends where the zombie stands (`pathEndsHere`);
3. the straight chase of a level human through a railing (a clear line, a blocked hull) pressed the zombie against it for ever: the straight chase also needs an open hull way;
4. at 250 u/s the zombie ran past the ledge before the crouch-jump: the last 120 u of a crouch-jump link walk at 90 u/s;
5. zombies queueing on the 4 u moulding strafed each other off it (`Avoid`): none on a jump link;
6. a hop series at a ledge hit the 1 s stuck window and closed the link map-wide: 4 s for a zombie on a jump link.

Tests: `tf_nav_selftest` `TestFollowerCrouchJumpLanding` (new, 9 checks). No existing test touched.

## Results (test build, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, own dist, `tf_mode zombie`; harness as in zombie-reach-high-ground: the host human frozen on a spot, 4 zombie bots from graph nodes 15 to 32 m below)

`tf_test_zreach` on the 14 cs_italy_cz spots (`evidence/it-before.txt` original file, `it-after2.txt` edited file, same build; 45 s / 60 s per spot):

| # | spot | before | after |
|---|---|---|---|
| 0 | -648 712 160 deck east | "yes" only as a harness artefact (a zombie hopping on the street under the slab: the 50 u reach to the human's box counts through the floor, its feet 2.7 m below him; the earlier run of the previous task: no) | yes, a zombie on the deck (best-dz 0.0 m, 45 s) |
| 1 | -1128 820 193 railing corner | no | yes (20 s) |
| 2 | -816 832 192 railing | no | yes (5 s, from the moulding / lip) |
| 3 | -1128 712 160 lip outside the west railing | no | yes in 7 of 9 runs, no in this run |
| 4 to 13 | tiers, crates, node 473 / 337 / 102 | yes | yes (10 of 10 both) |
| total | | 11 of 14 (10 honest) | 13 of 14 |

Repeats on the four balcony spots (`bal13.txt`, `rep1.txt`, `rep3.txt` and the runs in between, 60 to 90 s each): spots 0, 1, 2 reached in every run of the final code and file but two of the 90 s runs of earlier variants; spot 3 and spot 0 failed once each in the last variants: a crowd of four zombies on a 4 u ledge is not 100 %. de_dust2_cz control (`dust-ctl.txt`, same code): **8 of 8**. Self-tests on the final code (`it-after2.txt`): `tf_bot_selftest` 1507, `tf_zombie_selftest` 202, `tf_navmesh_selftest` 233, `tf_nav_selftest` 211 passed, **0 failed**. Real build (`scripts\build-game.bat x64`) + `scripts\smoke-map.bat cs_italy_cz 40`: `logcheck: engine log OK (0 warnings)` (`evidence/real-build-smoke.txt`). Screenshots of a zombie on the deck: `evidence/shots/`.

Not changed: engine, `tf_version.h`, the other maps' files (the other agent's de_dust2_cz change is merged, nothing of it touched), no weapon, no database, no environment variable, no new real-game cvar.

## For the human

Install the edited file into your game (the installer never overwrites a file that differs, so replace it once): `copy /Y "%USERPROFILE%\Downloads\SyPB_Waypoint\cs_italy_cz.pwf" "<your game>\tactical-force\maps\cs_italy_cz.pwf"` (the edited file is already in that Downloads folder; the original is `cs_italy_cz.pwf.orig-2026-12-25`). A fresh machine: `python -I scripts\assets\cz_maps.py fetch --manifest scripts\assets\cz-maps.tsv --dest %USERPROFILE%\Downloads\SyPB_Waypoint` now downloads the original and applies the edit, then `scripts\import-dev-assets.bat`.
