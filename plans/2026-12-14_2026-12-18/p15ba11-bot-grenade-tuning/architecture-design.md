# P15ba.11 - Bots throw grenades often enough to notice: design

Developer, 2026-12-13 (a small tuning task: no architect pass; the human approved the description with "Allow to tune" and delegated the plan gate). Status: READY, no open questions.
Builds on P15ba.10 (`game_shared/bot/tf_bot_grenade.{h,cpp}`, `server/bot/tf_bot_grenade_run.cpp`, "Bot grenades (P15ba.10)" in `TACTICAL_FORCE.md`) and P15ba.8 (shield tactics reuse `PlanThrow` / `FragLandingAt`; untouched).

## What limits throws today (measured, not guessed)
Measurement: a test build, 8 bots, `de_dust2_cz` team rounds (`mp_roundtime 3`, default `tf_mode`), 5 rounds, the new per-bot counter line `TFBOT grenade-stats` (developer 2) summed over all bots. Result before any change: **0 throws** (0 flashbang, 0 M61), and an earlier 6-round run: 2 throws.

| stage | count (5 rounds, 8 bots) |
|---|---|
| 2 Hz checks with a grenade, a live round | 7676 |
| opportunities formed: hunt / route / duel / group | 220 / 46 / 16 / 313 |
| rolls won / lost (`ThrowWill`) | 72 / 53 |
| frag landing found / not | 0 / 99 (no-aim 75, team-blast 19, self-blast 5) |
| flash landing found / not | 0 / 60 |
| flash candidates dropped: **bot eye farther than the 560 u reach bound** / enemy cannot see it / a teammate sees it / bot sees it / valid before the flight | **645** / 69 / 119 / 5 / 22 (then the traced flight failed 20) |

The bottlenecks, in order:
1. **Distance.** The opportunity is at the enemy's last known position, which is typically 800 u or more from the bot, while a throw reaches 12 m (472 u; human-set, unchanged). The frag needs a landing at the enemy (no-aim) and a flash needs a landing within 300 u of him: both are out of reach. The search found nothing and the bot walked on; the position was forgotten after 6 s (4 s for a noise) before he came near, and a failed search waited 2 s.
2. **Few opportunities.** A hunt needed a known enemy within 300 u of the hunt point, a route only counted for mission roles, 600 u of look-ahead and a 400 u pass distance, a duel needed 6 s.
3. **The roll** (Normal 0.6) lost 42 % of the opportunities that did form.
4. Teammate safety (119 flash candidates seen by a teammate) is a P15ba.10 safety rule and stays.

## What changes (all in the bot's willingness and opportunity search; no safety rule, no human-set value)
First pass (measured again afterwards, see the evidence): longer memory, wider opportunities, flash landings farther out, a frag at a choke ahead, a higher willingness. The first pass alone gave about 1 throw per round on dust2; a second look at the counters (the arcs of the flash candidates were the next bottleneck: of 302 valid candidates 238 failed the traced flight, on a wall or a stair edge in the way) added the entry flash, the lob and the candidate prefilters.
- **Longer memory for a throw:** known positions are trusted 10 s (Heard 6 s) instead of 6 s (4 s), so a bot walking into reach still has the position when he arrives.
- **Wider opportunities:** hunt match 300 -> 500 u; route look-ahead 600 -> 1000 u, pass distance 400 -> 600 u, for every role that follows a path (not only mission roles); a duel of 3 s instead of 6 s; a failed landing search is repeated after 1 s instead of 2 s.
- **Entry flash (new opportunity `Entry`):** most of a round nobody is known, so there is nothing to hunt. A pushing role (Rush, Hunt, Search, Escort, Fetch) following a path with no enemy in view takes the first path node 150 to 500 u ahead that its eye cannot see (the room or choke it is about to enter, where the enemy is believed to be: the objective is where the enemy is) as a believed enemy position, rolls once per 4 s with `ThrowWill`, and uses the normal flash landing, throw and push. Flash only, never a blind frag. The position is on the bot's own path: no server-only knowledge.
- **Flash landings farther from the enemy:** candidate nodes within 400 u of his position instead of 300 u (the flash reaches 590 u and fades linearly; the nearest valid candidate still wins), up to 40 candidates instead of 16 (the 16 nearest to a far enemy are all beyond the throw reach), candidates beyond 560 u of the bot's eye and landings on a slope are skipped before any trace, up to 16 traced aims instead of 4.
- **The lob:** when the low arc does not reach a point (a crate or the corner of a choke in the way) the aim solver tries the high arc (`GrenadeViewPitch( ..., lob )`, the traced flight is 3 s: `GrenadeArcLong`); the landing tolerance, the flat-floor rule and the first-landing safety checks are unchanged, and `GrenadeArc` keeps its 41-point cap.
- **A frag at a choke or room ahead:** when the landing on the enemy's position fails, the frag search tries the waypoint nodes within 250 u of him (inside the 315 u blast, nearest to him first, at most 6 traced aims), with exactly the same checks as before: bot and team outside blast radius + 32 u, a traced flight that first lands on a flat floor at least 0.75 x radius away, a clear blast line from the first landing to his position, a clear roll. `FragLandingAt` (the shield tactics) is untouched.
- **Willingness (`ThrowWill`):** Easy 0.4, Normal 0.75, Hard 0.9, Expert 1.0 (was 0.3 / 0.6 / 0.85 / 1.0).
- **Diagnostics (both builds, developer 2):** `TFBOT grenade-stats slot= ...` once per bot per round give, with the reason counters; the evidence of this task.

## Unchanged (acceptance 3)
M61 throw range 12 m / 15 m running, blast 8 m, flashbang 15 m, the 8 s cooldown, the team spot table (one throw per 300 u spot), the self and team blast and flash checks (at the plan and again at the release), the abort on an enemy within 300 u, the server-knowledge rule (`NoteKnown` skips the Server source), the as_ ban (no M61 for non-VIP bots), fy_ / aim_ melee-only maps.

## Tests
`TestBotThrowWill` (new values, ordering), tuning-constant checks (frag candidates inside the blast radius, flash candidates inside the flash radius, windows no smaller than before), `EntryRole`, the `Entry` decision, the lob pitch (meets the target, steeper than the low arc); the P15ba.10 runtime stages stay (the flash stage threshold on the target's afterimage drops from 0.5 to 0.3 because a landing may now be 400 u from him), a new stage `place|scan <foe> ahead` (target beyond reach, the frag lands short of him) with `fragcheck`; P15ba.8 `tf_test_botshield` stages re-run.
