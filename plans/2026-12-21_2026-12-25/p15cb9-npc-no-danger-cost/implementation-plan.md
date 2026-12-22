# P15cb.9 NPCs ignore the learned danger (developer, 2026-12-22)

## Decision
Human, 2026-12-22: NPCs are left out of the danger cost; P15cb.5 section 2.8 ("single-player NPCs use it") is reversed. Recording is unchanged: single-player records the player's deaths and damage (`CBasePlayer::Killed` / `TakeDamage`), so a store exists in single-player; nothing reads it for NPCs. Bots (multiplayer) keep the cost; callers that pass nothing (the bot distance estimates, `-1`) still read every team's heat.

## Changes (fork)
- `tf_nav_danger.h`: `constexpr int kNoDanger = -2`; `Store::LinkExtraForTeam( team, length, risk )` returns 0 for -2, else `LinkExtra`.
- `tf_nav_world.cpp`: `FindPath` does not wrap the link cost for `dangerTeam == kNoDanger`; `tf_nav_learn::LinkExtra` returns 0 for it; `tf_nav_world.h` includes `tf_nav_danger.h` and documents the value.
- NPC callers pass `tf_nav_danger::kNoDanger`: `npc_base_ai.cpp` (1 search), `npc_base_nav.cpp` (2 searches). They are the only NPC searches.
- `tf_nav_danger_selftest`: two cases (-2 pays 0 even at heat 6 and 1; teams 0, 1, -1 still pay length x heat). `tf_test_learn`: `npc-ignores-danger` (team -2 on the hot map: same nodes and cost as the path before any heat and as the learning-off path; the bot's own route differs).
- `TACTICAL_FORCE.md`, `../architecture.md`, `../p15cb5-runtime-learning/implementation-plan.md` (2.8 marked reversed).

## Results
`tf_nav_danger_selftest` 66 / 0 (was 64), `tf_navmesh_selftest` 233 / 0, `tf_nav_selftest` 153 / 0, `tf_bot_selftest` 1 032 / 0. `tf_test_learn` 12 / 12 on a mesh graph (fy_dust_c11: NPC route 18 nodes, cost 1 424 = learning off; the bot route 19 nodes, cost 1 669) and on a waypoint graph (de_dust2_cz: NPC 17 nodes, cost 3 068 = learning off; the bot 3 679). Real build clean; `smoke-map` fy_dust_c11 and de_dust2_cz clean. No existing test changed. Evidence: `evidence/`.
