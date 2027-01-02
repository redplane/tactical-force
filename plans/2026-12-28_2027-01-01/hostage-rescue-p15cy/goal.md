# P15cy: Hostage rescue - hostages start at random points near Special Force; Special Force always start at the far spawn (goal, product owner)

- **Status:** **APPROVED by the human 2027-01-01. 4 of 4 human questions resolved** (Q1-Q4, relayed by the coordinator). The other points
  (Q5-Q14) were left to the product owner with the human's standing instruction for speed ("final results only"): they take the defaults
  below as decisions H163-H172, approved under that instruction 2027-01-01. Features: `features.md` section P15cy (F55, F56); tasks 74 and 75.
- **Sprint folder:** `plans/2026-12-28_2027-01-01/` (this goal in its own folder, like `hostage-rescue-p15cx/`). Task id **P15cy** is free (the
  last used is P15cx, checked 2027-01-01). Decision ids continue the hostage series at **H159** (H1-H158 are taken; the last is H158 in
  `hostage-rescue-p15cx/proposal.md`).
- **Order:** after P15cx (tasks 69-73, in progress in other sessions). Nothing in the P15cx folders, rows or proposal is edited; this batch is
  appended. Task 74 starts once task 73 is merged.
- **Current rules** this changes: `CLAUDE.md` "Hostage rescue" bullet, Spawns (P15cv.1, H121, H122); `game/primext/TACTICAL_FORCE.md` "Hostage
  rescue after P15cv". The later decision wins.

## Request (human, 2027-01-01, verbatim)

> "In addition, I don't want to use default hostage spawn point, same as Rebel, I want the hostages to spawn randomly, but near the Special
> Force."

and, on where Special Force start: "I mean the new spawn point of Special Force, not the old one".

## Goal

Every hostage round starts with the hostages at **new random places every round**, scattered (each on its own), a short walk from where Special
Force start, and far from the rescue zones. Special Force **always** start at the far spawn (the map's `info_player_deathmatch`, today's
"swapped" case); the Rebels keep their P15cv.1 band near the zones. The mapper's hostage spots are only a last fallback. Why: the hostage
positions are no longer a fixed, learnable place, the Rebels cannot camp a known spot, and Special Force begin the rescue at once instead of
walking across the map.

## Scope and assumptions

- **In:** where Special Force, the hostages and the Rebels start in a hostage round (Default and Ghost on `cs_` maps, `tf_mode hostage` on any
  map with at least one hostage); the order in which the three are decided each round; the candidate points (generated from the navigation
  source, saved in the map's spawn file); the fallback steps; logs and test-build tools; pure-rule self-tests; the places where the P15cx bot
  code read the old fixed hostage start positions (made to read this round's positions).
- **Unchanged:** the hostage count (the map's `hostage_entity` count, a `cs_` `monster_scientist` included), the trait and model draw per round,
  the mapper's `trait` key, the win rules (H124), control states (H125), strict follow, zone run (P15cx.1), the minimap and who learns the
  counts, weapon rules, the Rebel band rule itself (H122), the spectator rule (H134). Navigation: waypoints always win (`tf_nav_source::Choose`).
- **Out:** single-player (no hostages there, H3); maps with no hostage (they keep today's spawns, no swap); other game plays (they remove the
  hostages); bot tuning for a win rate (H52); any new bot behaviour beyond reading the new positions.

## Constraints

Multiplayer only. Windows x64. No engine change. The real game must behave the same as the test build (tools and dev cvars only in the test
build). Evidence short (human: "go faster").

## Questions and decisions

### Answered by the human (2027-01-01)

- [x] **Q1 (H159). How near Special Force?** **Answer:** each hostage starts **10 to 25 m by walking route** from the Special Force spawn in use
  (the nearest Special Force spawn point in use).
- [x] **Q2 (H160). One group or scattered?** **Answer:** **scattered**: each hostage at its own random point, not one group.
- [x] **Q3 (H161). Which Special Force spawn?** **Answer:** "I mean the new spawn point of Special Force, not the old one": Special Force
  **always** start at the far spawn beside the old hostage area (`info_player_deathmatch`, today's swapped case). **Replaces H121** (keep
  `info_player_start` unless the average route to the nearest hostage is over 60 m). The Rebels keep the H122 band near the zones; its limit
  "at least 20 m from every hostage" now refers to this round's random hostage positions.
- [x] **Q4 (H162). When?** **Answer:** a new batch **P15cy after P15cx** (tasks 69-73 untouched), task folders from 74.

### Left to the product owner (defaults, approved under the human's speed instruction, 2027-01-01)

- [x] **Q5 (H163). Spacing.** Two hostages start at least **5 m** apart (straight line); "scattered" means no two closer.
- [x] **Q6 (H164). Away from the zones.** A hostage never starts inside a zone; its hostage route to the nearest zone is at least **40 m** and its
  straight line at least **25 m**, so it does not start in or beside a zone (and does not zone-run in the first seconds by being close).
- [x] **Q7 (H165). Other place rules.** A hostage point stands on the floor with the hostage hull free (world, other hostages, every spawn point in
  use: at least 1.5 m from each), is on ground a hostage can walk (not a ladder, water or a `kNodeNoHostage` mark), and has a **hostage route to
  at least one rescue zone** (never a stranded start). It faces a random direction.
- [x] **Q8 (H166). Rebel spawns and line of sight; the order each round.** Each round: (1) Special Force spawn set is fixed (H161); (2) the hostages
  are drawn (they depend only on the Special Force spawns and the zones); (3) the Rebel points of the H122 band are filtered for this round:
  at least 20 m from every hostage (H122's measure) and **no line of sight to any hostage**. The hostage draw keeps the Rebels possible: a
  hostage candidate that would leave fewer than 8 Rebel band points is skipped while another candidate exists. If fewer than 8 Rebel points
  still remain, the line-of-sight limit is dropped first, then the H122 relax steps apply as today; the 20 m from every hostage is never
  relaxed (only the H122 last resort `info_player_start` remains, logged). Special Force spawns and hostages: no limit beyond the 10-25 m band.
- [x] **Q9 (H167). When not enough points fit (relax steps, logged).** Step 0: band 10-25 m, spacing 5 m, zone route 40 m. Step 1: spacing 3 m.
  Step 2: band 8-35 m. Step 3: band 5-50 m and zone route 30 m (straight line 20 m). Step 4: the remaining hostages stand at the **mapper's own
  hostage spots** (only those that are not used yet). A step is used only for the hostages the stricter steps could not place. Never inside a
  zone at any step.
- [x] **Q10 (H168). Where the candidates come from.** Candidate points are generated at map load from the navigation source
  `tf_nav_source::Choose` picks (waypoints win; else the saved or generated mesh) and saved in the map's spawn file
  `maps/<map>.hostage-spawns.cfg` as a hostage section; the file version goes to **3** (a v2 generated file is regenerated; stale also when the
  map, the zones, the Special Force spawn set or the navigation changed, as today). A hand-recorded file is never overwritten: its hostage
  points are used if it has any, else generated candidates are added in memory. The **positions are drawn anew every round** from the
  candidates (random every round, as for the Rebels).
- [x] **Q11 (H169). No navigation.** A map with a `hostage_entity` but no navigation source (or a mesh still being built) keeps the mapper's
  hostage spots that round (step 4, logged `why=no-nav`); the draw is used from the first round after the navigation is ready.
- [x] **Q12 (H170). Map without `info_player_deathmatch`.** Special Force use `info_player_start` (logged `why=no-far-spawn`) and the hostage band
  is measured from those points; zone limits still apply (so steps may relax further on such a map).
- [x] **Q13 (H171). Effect on the P15cx bots.** Everything the bot code knew as the "hostage start positions" (the Rebel hunters' map knowledge
  `KnownGroups`, the 15 m keep-away of Rebel and ghost ambush spots from a hostage start, the ghost "hostage spawn area", the H148 measure
  "within 15 m of the hostage spawn") means **this round's drawn start positions**, read at round start. The H158 route record is kept per
  **hostage area** (the Special Force spawn area, which is fixed now, to each zone), not per exact hostage position, so the experience carries
  over rounds although the hostages move. Scattered hostages may form several groups for the rescuers; the P15cx rescuer count (H135) is
  unchanged. H141's "on an unswapped map also spawn-to-hostage" routes no longer occur (Special Force are always at the far spawn).
- [x] **Q14 (H172). Logs, tools, evidence.** One `TFHOSTAGE place` line per hostage per round (index, position, step, route to the nearest
  Special Force spawn, route to the nearest zone), one `TFHOSTAGE place-summary` per round (count per step, Rebel points left after the
  hostage filter) and `TFHOSTAGE spawns swap=1 why=always|no-far-spawn` per map load; test-build tools to list, draw and re-draw the hostage
  places and to regenerate the candidates. Evidence: cs_office, cs_italy, cs_italy_cz, Default and Ghost, about 3 rounds each with bots, one
  real-build smoke (task 75).

## Decisions table (H159-H172, approved 2027-01-01)

| Id | Rule | Replaces |
|---|---|---|
| H159 | Each hostage starts 10-25 m by walking route from the nearest Special Force spawn in use. | the mapper's hostage spots as the start (they become the last fallback) |
| H160 | Each hostage at its own random point, drawn anew every round. | one fixed group per map |
| H161 | Special Force always start at `info_player_deathmatch` in a hostage round. | H121 (60 m swap rule) |
| H162 | Batch P15cy after P15cx, tasks 74-75. | - |
| H163 | Hostages at least 5 m apart. | - |
| H164 | Hostage route to the nearest zone at least 40 m, straight line at least 25 m, never in a zone. | - |
| H165 | Floor, free hull, 1.5 m from every spawn point in use, hostage-walkable, route to a zone exists, random facing. | - |
| H166 | Per round: Special Force fixed, hostages drawn, then the Rebel band filtered (20 m from every hostage, no line of sight to one); the draw keeps 8 Rebel points; relax order. | the H122 "20 m from every hostage" now reads the drawn positions |
| H167 | Relax steps 0-4, the mapper's spots last. | - |
| H168 | Candidates from the navigation source, saved in the spawn file v3; positions drawn every round. | spawn file v2 |
| H169 | No navigation: the mapper's spots (`why=no-nav`). | - |
| H170 | No `info_player_deathmatch`: `info_player_start`. | - |
| H171 | Bot "hostage start positions" = this round's positions; route record per hostage area. | P15cx references to fixed start positions |
| H172 | Logs, test-build tools, short evidence. | - |

No genuinely open question remains.
