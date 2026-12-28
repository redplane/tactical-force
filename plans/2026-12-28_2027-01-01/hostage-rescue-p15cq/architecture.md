# P15cq: hostage rescue, second pass: architecture (architect)

Author: architect agent, 2026-12-28. Source: `proposal.md` (this folder), decisions H54-H80 approved by the human 2026-12-28 (nothing pending). Code read at fork `tf-base-416` (main checkout `game/primext`). This file is the sprint-level design of the P15cq series; it lives
here rather than in the sprint `architecture.md` because that file has uncommitted P15cp edits in the main checkout (it is merged into it when
both land). Per-task designs: tasks 15 to 25 of this sprint folder.

## 1. Stack, data, API, configuration

- Stack unchanged (PrimeXT fork on stock Xash3D FWGS, x64, multiplayer for every P15cq rule: hostage rescue is multiplayer only, H3).
- **Database:** none (no persistent data; the hostage memory is per map, in memory, H31). No ER diagram.
- **HTTP API:** none. **Network:** one new radar entry flag (P15cq.7) and one new kill cam message type (P15cq.8), both inside existing user
  messages; the hostage's characteristic is never sent (H14).
- **Environment variables:** two new optional variables read only by `scripts\import-dev-assets.bat` (P15cq.2): `TF_HOSTAGE_EP1_DIR` and
  `TF_HOSTAGE_CSO_DIR`. No game-side variable, no new real-game cvar. `tf_version.h` untouched.

## 2. Module map (fork `redplane/PrimeXT`; `game_shared` is pure and checked by the client self-tests)

| Module | P15cq change | Task |
|---|---|---|
| `game_shared/tf_hostage_ban.h` | loadout verdict per team (Rebel: + frag, - flashbang; Special Force: - frag) and the pick-up verdict (Rebel: nothing; Special Force: frag) | cq.1 |
| `server/gamerules/tf_mode.h`, `tf_hostage_mode.cpp`, `server/tf_vip_server.*` | `ITfGameMode::PickupBanned` (default `WeaponBanned`), used by the pick-up refusal and the bots' pick-up targets | cq.1 |
| `game_shared/bot/tf_bot_pickup.h` (new) | which visible weapon a bot goes for: the strongest reachable one (`PickBestItem`) | cq.1 |
| `server/bot/tf_bot_perception.cpp`, `tf_bot_brain.cpp` | the Rebel hostage-round pick-up (no cvar gate, guard role allowed, strongest within a 15 m route) | cq.1 |
| `game_shared/tf_hostage_rules.*` | `ModelFor( Trait, variant )`, `ModelVariants`, the new `Seq` roles and names, `DeathRoleFor`, `FlinchRoleFor` | cq.2 |
| `game_shared/tf_hostage_control.*` (new) | `Control` state, `Transition`, `BeingRescued`, `RadarTeam`, `RescuableInZone`, `DecideRebelUse` | cq.3 |
| `game_shared/tf_hostage_memory.*` | the penalty list (`Punish`, `IsPenalised`, `TakePenalised`), `PunishmentsFor`; H34 removed | cq.4 |
| `game_shared/tf_round_rules.*` | `HostageCounts::lastKilledLed`; `DecideHostage` row (a) (H60) | cq.4 |
| `game_shared/tf_hostage_lost.*` (new) | what a Lost hostage does per trait (`LostPlanFor`, `GoesHome`) and the zone seeking (`SeesZoneFor`, `ZoneRunReaction`, `CowardPick`) | cq.5, cq.6 |
| `server/npc/npc_hostage.*` | the model per trait, the new poses, the control state, the Rebel's Use, Lost / going-home / zone-run services | cq.2, 3, 5, 6 |
| `server/tf_hostage_server.*` | hold spots, control snapshot, punishments, round facts, radar list | cq.3, 4, 7 |
| `game_shared/tf_radar_rules.h`, `server/tf_radar.cpp`, `client/minimap_markers.*` | `kFlagHostage` (bit 7), per-team hostage entries, the marker | cq.7 |
| `game_shared/tf_killcam.*`, `server/tf_killcam_server.cpp`, `client/tf_killcam_client.cpp` | `MsgType::Npc` (12), `NpcSample`, the NPC track and its puppets | cq.8 |
| `game_shared/bot/tf_bot_hostage.*`, `server/bot/tf_bot_hostage_run.cpp`, `tf_bot_team.cpp`, `tf_bot_mission_run.cpp` | guard share 100 %, 15 m, the leash, hunters (`HunterPick`), strays home, protected hostages (hold fire, frag care) | cq.9 |
| `game_shared/bot/tf_bot_flank.*`, `server/bot/tf_bot_flank_run.cpp` | up to 3 routes (`RoutesDistinct`, `DealRoutes`), group holds and the joint push | cq.10 |
| `scripts/import-dev-assets.bat` (hl) | the four model rows, the CZ hostage rows removed | cq.2 |

## 3. Cross-cutting

- **Same rules for humans and bots** (bots go through the same `Call` / `Use`, the same punishments and the same pick-up verdict).
- **Single-player:** hostages are removed there (H3); no P15cq rule runs. The weapon rules apply only in `Mode::HostageRescue`.
- **Ghost on cs_ maps:** the Ghost weapon rule (P15cf.6) is checked first and wins; ghost Rebel bots keep their P15cf behaviour (no guard /
  hunter change); the hostage behaviour and the punishments apply as in Default.
- **Anti-wallhack:** hostage radar entries go only to the controlling team; the H24 culling of a following hostage is unchanged; the kill cam
  gates hostages by the killer's view like players.
- **Waypoints always win:** every new route (Lost runs, zone runs, Rebel leads, Special Force routes) uses `tf_nav_world` on the source
  `tf_nav_source::Choose` picked; nothing is added to a graph; `TestNavSourcePriority` kept.
- **NPC death on the floor:** every new death sequence goes through the shared NPC corpse rule; P15cq.2 shows it.
- **Logs:** `TFHOSTAGE` (control, penalty, lost, zone-run), `TFLOADOUT hostage-ban` (loadout and pick-up), `TFBOTH` (guard, leash, hunt,
  stray, pickup), `TFBOTFLANK` (routes), `TFRADARHOSTAGE`, `TFKILLCAM npcs`.
- **Build / evidence:** test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, own dist; one real-build smoke per PR.
- **Self-tests that change** are approved by the human (H80); each design lists them.

## 4. Task order and status

| # | Task | Depends on | Status |
|---|---|---|---|
| 15 | P15cq.1 Weapon rules of a hostage round | - | ready |
| 16 | P15cq.2 New hostage models per characteristic | - | ready |
| 17 | P15cq.3 Hostage control | 16 | ready after 16 |
| 18 | P15cq.4 Killing a hostage: punishments and the round result | 17 | ready after 17 |
| 19 | P15cq.5 When its leader is killed | 16, 17 | ready after 17 |
| 20 | P15cq.6 Hostages run to a rescue zone they see | 19 | ready after 19 |
| 21 | P15cq.7 Hostages on the minimap | 17 | ready after 17 |
| 22 | P15cq.8 Hostages in the kill cam | 16 | ready after 16 |
| 23 | P15cq.9 Rebel bots defend the hostages | 15, 17, 18, 19 | ready after its dependencies |
| 24 | P15cq.10 Special Force bots attack by different routes | 23 | ready after 23 |
| 25 | P15cq.11 Acceptance and documents | all | last |

Start with **P15cq.1** and **P15cq.2** (independent; either order, or in parallel worktrees).
