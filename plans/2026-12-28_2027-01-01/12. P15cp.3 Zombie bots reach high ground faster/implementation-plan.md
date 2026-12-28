# P15cp.3 implementation plan: Zombie bots reach high ground faster

Phase: PLAN (no code yet). Design: `architecture-design.md` (approved by the human 2026-12-28, Q3.1 = b). Multiplayer only (Zombie match).

## Branch / PR plan

- Fork `redplane/PrimeXT`: branch `tf/p15cp3-zombie-high-ground` from the latest tag, **`tf-base-420`** (P15cp.2; P15cp.4 is in 418). The `game/primext` submodule sits at tf-base-416 in the main checkout, so fetch tags first. PR into fork `master`, merge. P15cp.5 is planned in parallel: whoever merges second merges fork `master` into the branch first and takes the next free `tf-base-N` (421 or later).
- `hl`: branch `features/p15cp3-zombie-high-ground` from `main`; PR bumps the `game/primext` gitlink and edits CLAUDE.md plus the three agent wiring blocks (clause below). No `tf_version.h` change.
- Worktree build: copy `vcpkg_installed` from the main build dirs, configure with `-DVCPKG_MANIFEST_INSTALL=OFF` (as `D:\big-projects\hl-p15cp4\.tools\cfg.bat`). Own dist, `TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, `tf_mode zombie`. I stop only my own xash3d.exe processes.

## Order of work (D3.1: measure first)

1. **Step 1, tool + baseline.** Add `holder=bot` to `tf_test_zreach` and the counters; run the **before** table on tf-base-420 code (this is the "after P15cp.2 / P15cp.4 only" column). The true "before" column (tf-base-416 legacy) is taken with the P15cp.2/.4 legacy switches if they still exist; if they were removed I build a tf-base-416 worktree dist once for the before runs (reported if so).
2. Implement D3.2 to D3.4, re-run, fill the table.

## Changes (fork `game/primext/`)

1. `game_shared/bot/tf_bot_climb.{h,cpp}` (pure): `kZombieClimbRetryS` 3, `kZombieClimbFailWindowS` 60, `kZombieClimbLongAvoidS` 20, `kUnderFireS` 1.0, `kZombieClimbMaxFails` 6; `ZombieLinkAvoidS( jumpLink, failsInWindow, todayS )`, `ZombieReportsLink( jumpLink )`, `TryCounts( sinceHurtS, sinceShoveS )` (NaN = long ago; NaN/negative `todayS` returned unchanged).
2. `server/bot/tf_bot.h`: small per-link fail ring `{ from, to, at }` (8 entries) on `CTfBot`, plus helper to count fails of a link inside 60 s.
3. `server/bot/tf_bot_climb_run.cpp`: the giveup `m_blacklist.Add( from, to, now + kAvoidLinkS )` uses `ZombieLinkAvoidS` for a zombie bot (`m_za.on`) on a jump / crouch-jump link; D3.3: a failed try within 1.0 s after the zombie was hurt or shoved does not call `AddTry( ..., false )` and does not do `tries++`; log `result=<r> under-fire=1 counted=0`; new `TFCLIMB fell` line at the "below the near floor" end (also used by the measurement). Human bots and walk links unchanged.
4. `server/bot/tf_bot.cpp`: stuck avoid (30 s) -> `ZombieLinkAvoidS` for a zombie bot on a jump link; `ReportStuck` skipped when `!ZombieReportsLink`.
5. `server/bot/tf_bot_reroute_run.cpp`: no-progress avoid (round) -> same for a zombie jump link; `ReportNoProgress` gated the same way. Walk links keep today's avoids.
6. `game_shared/tf_knockback.{h,cpp}` (pure): `kClimbAirRiseU` 16, `kClimbAirWindowS` 1.0, `kNarrowLedgeU` 16, `kLedgeDropU` 32; `InAirOnClimb`, `OnNarrowLedge`, `ShoveAllowedClimbing`.
7. `server/tf_zombie_server.{h,cpp}`: per zombie, the take-off height and time (set when `FL_ONGROUND` goes off, in the existing per-frame zombie update), a 4 Hz ledge probe (two short hull traces left / right of the facing, one down trace each); in `Shove`, after the zombie / human checks and before `ZombieShove`, `if( !ShoveAllowedClimbing(...) ) { log; return false; }` (health loss untouched, `g_lastShove` not started). Log `TFZOMBIE shove-skip player=<n> why=<air-climb|ledge>`. Uses only the player's movement state, so bots and human zombie players alike.
8. `server/bot/tf_bot_zreach_test.cpp` (test build): `holder=bot` (godded human bot holding the spot and shooting normally), the per-zombie counters of D3.1 (falls, giveups, stuck / no-progress avoids on route links, learned closes, shoves on a jump link or in the air, seconds walking), `TFZREACH` lines and `TFZREACH summary reached= of= median=`.
9. `server/tf_zombie_test.cpp` (test build): new `tf_test_zombie knock climb` scene.
10. `client/tf_bot_selftest.cpp`, `client/tf_zombie_selftest.cpp`: new functions only (below).
11. `game/primext/TACTICAL_FORCE.md`: "Zombies reach high ground (P15cj)" (retry, under-fire rule, the new logs) and the knockback paragraph (climb-aware shove).
12. hl: this plan; CLAUDE.md and `.claude/agents/*` wiring blocks: in the Zombie exception sentence (P15ci.8 / P15cp.4 as rewritten), after "concussion none," insert: "no shove and no stagger while the zombie is in the air on a climb or stands on a narrow climb ledge (P15cp.3, human 2026-12-28: a shot from a balcony never knocks a climbing zombie off the route; `tf_knockback::ShoveAllowedClimbing`),". I will read the post-P15cp.4 wording in the blocks first and keep all four copies identical. Gitlink bump.

No FGD, loadout, data file, script, content or waypoint-file change (no weapon added; the `.pwf` and its pin in `cz-maps.tsv` untouched; waypoints still always win).

## Test cases

- `tf_bot_selftest` `TestZombieLinkAvoid`: jump link 1 fail -> 3 s; 5 fails -> 3 s, 6 fails -> 20 s; walk link -> today's value (30, 60, round); NaN / negative today -> unchanged; `ZombieReportsLink` jump false / walk true; `TryCounts` 0.9 s false, 1.1 s true, either argument within window false, NaN true.
- `tf_zombie_selftest` `TestShoveAllowedClimbing`: the four combinations; `InAirOnClimb` rise 15.9 / 16 u, since 1.0 / 1.1 s, on ground, NaN; `OnNarrowLedge` floor 15.9 / 16 u, drop 31.9 / 32 u, in the air, NaN.
- Server `tf_test_zombie knock climb` (cs_italy_cz): zombie on the facade moulding (node 483) and one in a crouch-jump from the barrel take a 30-damage bullet: no shove, `shove-skip` logged, health lowered; same zombie on the street is shoved; a human zombie player case (bot data absent) behaves the same.
- Server `tf_test_zreach run spots_italy.txt 60 4 0 holder=bot` and the old frozen-host form (unchanged meaning).
- Both SP/MP note: Zombie match is multiplayer only (named exception); nothing to run in SP.
- `TestNavSourcePriority` kept passing; all self-tests 0 failed.

## Existing tests touched

None. (`TestFollowerCrouchJumpLanding`, `TestClimbRule` untouched.)

## Evidence

1. Table, cs_italy_cz west balcony, deck spots 0-3, `holder=bot` (godded, shooting), 4 zombie bots from street nodes 15-32 m away, 60 s, 10 trials each: reached, median time, R3.x counters, **before** (tf-base-416 behaviour), **after P15cp.2 / .4 only** (tf-base-420), **after this task**. Targets: at least 9 of 10 per spot; median at most 60 % of the before. A shortfall is reported with its counters; if the D3.5 turn-taking share exceeds a third, I report it as the follow-up, not fix it here.
2. Controls: cs_italy_cz spots 4-13 and de_dust2_cz 8 spots (8 of 8 reached, no slower).
3. Natural Zombie round on cs_italy_cz with human bots on the balcony, time from first zombie under the balcony to first on the deck, 5 rounds before / after; right-side screenshots of zombies on the moulding and the deck.
4. `TFNAV source=waypoints` on both maps.
5. Real-build smoke: `scripts\smoke-map.bat cs_italy_cz 40` and a 120 s Zombie match with 8 bots, quiet `engine.log` clean.

## Other impact

Database none. Environment variables none. No new real-game cvar. README unchanged.

## Deviations from the approved design

None in behaviour. Notes: (a) the design said branch from tf-base-416; per the task the base is tf-base-420. (b) the "before" column needs tf-base-416 behaviour: legacy switches if still present, otherwise a one-off tf-base-416 build. (c) D3.5 stays deferred.

## As built (2026-12-29) - results and deviations

Fork branch `tf/p15cp3-zombie-high-ground` from `tf-base-421` (the latest tag when work began; P15cp.2 is in 420, P15cp.4 in 418). Evidence: `evidence/` (tables, trial lists, contact sheets, the scripts).

**Result (cs_italy_cz west balcony, godded shooting human bot on the deck, 4 zombie bots from the street, 60 s, 10 trials per deck spot, `tf_test_zreach p3legacy 1` = before, 0 = after, same build):**

| deck spot | before reached | before median s | after reached | after median s |
|---|---|---|---|---|
| (-1128 712 160) | 6 / 10 | 43.9 | 9 / 10 | 35.8 |
| (-1128 820 193) | 7 / 10 | 36.3 | 10 / 10 | 26.1 |
| (-648 712 160) | 3 / 10 | 35.0 | 8 / 10 | 17.6 |
| (-816 832 192) | 9 / 10 | 9.8 | 10 / 10 | 8.6 |
| all 40 | 25 / 40 | 33.6 | 37 / 40 | 19.0 (57 %) |

Counters over the 40 trials (before -> after): barrel crouch-jump tries 154 -> 74 (landed 22 -> 68, overrun 131 -> 2), climb give-ups 43 -> 5, stuck re-plans 103 -> 66, no-progress 59 -> 29, `TFCLIMB fell` 5 -> 0, shoves 42 -> 3 (plus 2 `shove-skip`). Controls (holder=bot): cs_italy_cz spots 4-13 10/10 -> 10/10 (median 8.9 -> 9.8 s), de_dust2_cz 8/8 -> 8/8 (7.4 -> 8.4 s; the settle step costs about a second per crouch-jump link). **D3.5 blocking share:** falls from the barrel / moulding with another zombie within 60 u on it: before 3 of 10 (30 %), after 0 of 14, below the one-third bar: no turn-taking follow-up needed.

**Target check:** overall median 57 % of before (target at most 60 %): met; reached 9 of 10 or better on 3 of 4 deck spots (target on every spot): **spot (-648 712 160) reached 8 of 10**, and the per-spot medians of spots 1 and 4 are 82 % and 88 % of before (they are dominated by the zombies' own 20 to 30 s route from the street). The three unreached trials ended with zombies standing on the barrel and falling back from the 41 u standing jump barrel -> moulding (`482 -> 483`, a follower jump, not in the climb executor's reach); not changed in this task.

**Deviations from the approved design (found by the measurement of D3.1; flagged for the human):**
1. **Root cause R3.7, not in the design:** 131 of the 154 tries of the barrel crouch-jump `481 -> 482` were `overrun` (missed take-off window), not shoves or avoids. The run-up started from the approach's momentum (100 to 160 u/s sideways, 10 to 19 u off a line the window needs within 4 u) and the far window edge wedged the jump. Fix, zombie bots only (`m_za.on`; a human bot of a Zombie match keeps the old executor): state 2 of `ClimbStep` waits until the bot stands (below 20 u/s) within 3 u of the line, creeping onto it at 40 u/s; a zombie takes off in the nearer 60 % of the window. Without it D3.2 to D3.4 alone gave 6 of 11 trials (partial run).
2. D3.4 ledge probe is four down traces on demand in `Shove` (front, back, left, right at 16 u from his centre), not two traces at 4 Hz: the moulding drops behind a zombie that faces the facade.
3. The same-build `before` is the test-build switch `tf_test_zreach p3legacy 1` (a new `tf_bot_climb::P3Legacy`), not a tf-base-416 build; it covers D3.2 to D3.4 and the executor fix.
4. Harness additions (test build only): the host is made a zombie in `holder=bot` runs; every trial starts with cleared avoids and a reset climb learning; a zombie stuck at its start (not moved 40 u in 6 s) is moved to another start node; the holder moves a little when he fights (he is a normal bot, `TestZombieHoldHere` only seats him).
5. Not done: the 5-round natural-round timing before / after (the harness trials replace it); the real-build smoke ran `smoke-map.bat cs_italy_cz 40` (OK) and a 125 s Zombie match with 8 bots (quiet log, no Host_Error / crash).

**Repeat after merging fork master (tf-base-429, P15cp.5 and the hostage tasks):** the same 40 trials reached 35 of 40, median 18.7 s (spots: 10/10, 9/10, 6/10, 10/10): the hard spot (-648 712 160) varies between 6 and 8 of 10 from run to run, so the 9-of-10 target is **not reliably met on that spot**. An experiment that let the climb executor also run the tight standing jump `482 -> 483` (zombie bots) made it worse (3 of 9) and was reverted.

Self-tests: `tf_bot_selftest` 2016 / 0 failed (2041 after merging master), `tf_zombie_selftest` 270 / 0, `tf_nav_selftest` 350 / 0, `tf_navmesh_selftest` 233 / 0 (includes `TestNavSourcePriority`); `tf_test_zombie knock climb` 6 checks ok and the old `knock` stage unchanged; `TFNAV source=waypoints` on both maps.
