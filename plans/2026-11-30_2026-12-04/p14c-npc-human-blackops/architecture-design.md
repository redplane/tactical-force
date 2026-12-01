# P14c — CNpcHuman (abilities) and the Black Ops NPC: spawn, weapon in hand, patrol by waypoints, death drop: architecture design

- **Task:** P14c (`plans/2026-11-30_2026-12-04/p14c-npc-human-blackops/`). Given directly by the human (relayed by the coordinator,
  2026-12-01). No product-owner pass; `description.txt` is a DRAFT.
- **Feature ID:** none yet (suggested F14.3).
- **Depends on:** P14b (`tf_nav` core, `tf_nav_world`), P14a (map, waypoint), P13m / P13p (`<W>_P_MODEL`, p_ model as world model),
  P11d / P12m (weaponbox, `TF_DropWeaponInBox`, clip-only drop), P12q (`WeaponClass` in the registry), P13q (`TF_OcclusionClass`),
  P11p (`tf_speed`). Fork branch `tf/p14c-npc-human-blackops` from P14b's tag (likely `tf-base-72`), tag `tf-base-N+1` (likely
  `tf-base-73`); hl branch `features/p14c-npc-human-blackops` (gitlink, import row, evidence). P14d builds on it.
- **Status:** **APPROVED 2026-12-01, READY for the developer** (after P14b). Every question is decided: Q2, Q3, Q4 (+ SMG chance),
  Q7, Q9 (+ max health), Q13 by the human; Q12 **changed** (NPCs are not culled by the anti-wallhack: the cost is not negligible, see
  the row); Q1 (with `CNpcBase`), Q5, Q6, Q8, Q10, Q11, Q14, Q15, Q16 approved at their defaults. No existing test changes.
- **Amended 2026-12-01 for the test-build rule (P14e)**: see the Amendment section; the fork tags shift by one; the amendment
  was **approved by the human on 2026-12-01** (with P14e).
- **Author:** architect agent, 2026-12-01. No production code. Sources (read only): the model
  `%USERPROFILE%\Downloads\cbg_s_male_assassins_hq_\[CBG]'s Male Assassins [HQ]\gearbox\models\massn.mdl` (parsed with a scratch
  reader), the fork at `tf-base-71` (`server/basemonster.h`, `monsters.cpp`, `player.cpp` `EntSelectSpawnPoint` and
  `TF_DropWeaponInBox`, `weapons.cpp` `CWeaponBox::PackWeapon`, `client/render/gl_studio_draw.cpp` weapon-model merge,
  `server/tf_occlusion.cpp`, `game_shared/weapons/tf_weapon_registry.*`, `tf_speed.h`, `tf_ballistics`).

## 0. Questions (all decided by the human on 2026-12-01; a row without a DECIDED / APPROVED / CHANGED note was approved at its default)

| # | Question | Default (used by this design) |
|---|---|---|
| Q1 | Class and entity names. | **Updated 2026-12-01** (the human wants the team property on the NPC base class because more NPC types will come): **`CNpcBase : CBaseMonster`** (every TF NPC: team, max health, death notice name), **`CNpcHuman : CNpcBase`** (human NPC: abilities, one weapon, navigation adapter, death drop), concrete **`CNpcBlackOps : CNpcHuman`**, classname **`npc_blackops`** (the `monster_*` names stay for the removed HL NPCs, P11a/P11l). Awaiting confirmation. |
| Q2 | Where the model goes. | Imported by `import-dev-assets.bat` from your download (SHA-256 `cbb8831c…850d617f`, 7 011 904 bytes, one file: textures inside, no `T.mdl`, no sequence groups) to **`models/npc/blackops/blackops.mdl`** (new `models/npc/<code>/` convention, like `models/weapons/<code>/`). Never committed. **DECIDED (human, 2026-12-01).** The convention line "NPC models in `models/npc/<code>/<code>.mdl`" goes into `CLAUDE.md` and the three agent wiring blocks in this task's hl PR. |
| Q3 | How many NPCs at map start, respawn? | **4** (`tf_npc_test_count`), at random distinct free points of the "other" spawn class; **no respawn** (`tf_npc_test_respawn 0`); `tf_npc_spawn [count] [weapon-code]` adds more. NPCs spawn **only when the map has waypoints** (else one `TFNPC` log line, none spawned). **DECIDED (human, 2026-12-01).** |
| Q4 | Which weapons: "random submachine weapon or any sniper weapon". | **DECIDED (human, 2026-12-01)**, with a new property: the **SMG chance** (`smg_chance`, percent 0 to 100, default **50**; the sniper chance is 100 minus it). The class is rolled with that chance, then the weapon is uniform inside the class, read from the registry by `WeaponClass` (SMG: MP7, P90; sniper: AWP, AR-10, Dragunov). If the rolled class has no NPC-usable weapon the other class is used. The AUG A2 (a **marksman rifle**) stays **excluded**. A future SMG or sniper is picked up automatically. Default per type row; map keyvalue `smg_chance`; `tf_npc_spawn` can force a weapon. |
| Q5 | Head. The model has 3 heads. | **Random** head per NPC. |
| Q6 | The model has a second "body" part `massn_glock` (a holstered pistol on the body) with one sub-model only. | **Kept**: a body part with one sub-model cannot be hidden without editing the model. Only the `weapons` part is set to `blank`. |
| Q7 | Speeds. The model's own `Run_New` sequence moves about 520 u/s and `Walk_Fixed` about 42 u/s (linear movement x fps / frames). | **DECIDED (human, 2026-12-01): the same as a player holding the same weapon.** Run = the player's top speed, `tf_speed::SpeedFromPenalty( <W>_SPEED_PENALTY )` (250 minus the penalty, floor 120; the NPC is never zoomed). Walk = the player's walk-key speed with that weapon, `min( cl_forwardspeed 400 x cl_movespeedkey 0.3 = 120, run speed )` (P11p: "the walk key gives 120"), so **120 u/s** for every current weapon. The sequence playback rate is scaled so the feet match; checked by eye on screenshots / a short video. |
| Q8 | Patrol behaviour (P14c has no combat). | Wait 2 to 5 s, pick a random waypoint in the NPC's reachable component at least 512 u away, **walk** there, repeat. |
| Q9 | Health and damage. | **DECIDED (human, 2026-12-01):** a **max-health property** on `CNpcBase` (`pev->max_health`, map keyvalue `max_health`, default **100** from the type row; the NPC spawns at full health, `TakeHealth` never exceeds it; kept for future use such as healing or tougher variants). No armour; hit-group multipliers **the same as a player** (`tf_ballistics::PlayerHitgroupMultiplier`). |
| Q10 | Corpse. | As HL monsters: stays in single-player; in multiplayer it fades (`ShouldFadeOnDeath`). |
| Q11 | Is the NPC hostile in P14c? | **No attack yet** (P14d). It is a valid target: players can shoot and kill it. |
| Q12 | Anti-wallhack culling of NPCs (P13q). | **CHANGED (human, 2026-12-01): only if it costs no meaningful CPU** ("If npc is hidden from wallhack and it affects CPU performance, no need to do that because it is only npc"). **Decision: NPCs are not culled; they are always sent** (as P13q already does for every non-player, non-item entity). Cost assessed from P13q's own budget model (its design 4.6; `tf_occlusion.h`): an NPC would be a player-class pair, rechecked every packet while hidden (`kRecheckHiddenPlayer` 0.05 s), up to 4 viewer x 10 target points = 40 traces per hidden pair. 4 NPCs x 4 players x 20 packets/s x 40 = **12.8 k traces/s worst case, about 2.6 % of a core** at 2 us per trace, i.e. **+50 %** on top of the 25.6 k/s P13q spends on 4 players and 20 items; at the allowed maximum of 16 NPCs it is 51 k/s (about 10 %). Worse, NPC pairs would draw on the **shared** 1 024-traces-per-frame budget, so under load the culling of **players** (the real wallhack target) would fail open sooner. The extra traces are new work, not a reuse of the per-player work. That is non-trivial for little gain (seeing an NPC through a wall helps a cheater very little), so NPC culling is dropped. The weapon an NPC drops is a normal `weaponbox` and stays culled as an item (P13q, unchanged). |
| Q13 | Frags for killing an NPC (multiplayer). | **None** (the score is players only); the death notice shows "npc_blackops". **DECIDED (human, 2026-12-01).** |
| Q14 | Sounds. Opposing Force voice lines are not available. | Footsteps `common/npc_step1-4.wav`, body drop `common/bodydrop*.wav` (both in the valve base); **no voice**. |
| Q15 | Level-editor entry for `npc_blackops`. | **Not now**: NPCs are spawned by code; the later NPC spawn-point entity task adds the FGD entry. (The FGD rule is for weapons; no weapon is added here.) |
| Q16 | The weapon in the NPC's hand is the p_ model merged on the bone `Bip01 R Hand` by the client (both rigs are Character Studio `Bip01`). If a gun sits wrong in his hand? | **Judge by screenshots** (each weapon, side and front). A per-weapon NPC hand offset is a follow-up only if needed. |

## Amendment 2026-12-01: test build vs real game (P14e)

P14c now stacks on P14b (likely `tf-base-74`). Following P14e (awaiting approval) and the human's rule:

| Item | Build |
|---|---|
| `CNpcBase`, `CNpcHuman`, `npc_blackops`, the loadout, the navigation adapter, death drop, the `TFNPC spawn / death` lines at level 0 | **both** |
| `tf_npc` (server on/off for NPCs) | **both** (a server setting) |
| `tf_npc_spawn`, `tf_npc_killall`, `tf_npc_info`, `tf_npc_debug` (levels 1-2 lines), `tf_npc_selftest` | **test only** |
| The player-spawn-swap source (`PlayerSpawnSwapSource`) with `tf_npc_test_count` / `tf_npc_test_respawn` | **both builds** for now (Q17, approved) |

| # | Question | Default |
|---|---|---|
| Q17 | **APPROVED at the default (human, 2026-12-01).** The human called NPC spawning on the unused player-spawn class "for testing purpose". In a real build, should NPCs still appear that way until the dedicated NPC spawn entity exists? | **Yes, in both builds for now** (otherwise the real game has no NPC at all until the spawn-entity task), with `tf_npc_test_count` / `tf_npc_test_respawn` as real server settings; the spawn-entity task later moves the swap source to the test build. Option: test build only (the real game shows NPCs only where a map places `npc_blackops`). |

Evidence runs on the test build (`TF_EXPECT_KIND=test`); before merge, one real-build run: NPCs spawn (per Q17), `tf_npc_spawn`
answers `Unknown command`.

## 1. Goal

A generic `CNpcHuman` with an `ability` bit mask that walks the map along P14b paths, and its first concrete type, the bare-handed
Black Ops soldier holding a random SMG or sniper p_ model, spawned for testing on the player spawn class the rules do not use, that
dies and drops its weapon.

## 2. Findings

### 2.1 The model (`massn.mdl`, CBG HQ edition)

- 27 bones `Bip01 …` (Character Studio), `Bip01 R Hand` = bone 22. Attachments: 0 on the right hand at (35, 2.5, 8.5) (the MP5
  muzzle), 1 on the right hand, 2 on the head. Eye position 73.
- Body parts: `body` (`massn_reference`), `body` (`massn_glock`, 1 sub-model), `backface`, `gloves`, `heads` (3: `massn_head01`,
  `massn_head02.2`, `massn_head03`), **`weapons` (3: `massn_MP5_reference`, `massn_CBG_M40A1_reference`, `blank`)**.
- 55 sequences. Usable: `idle1`, `idle2` (ACT_IDLE), `combatidle` (ACT_IDLE_ANGRY), `Walk_Fixed` (ACT_WALK, loop), `Run_New`
  (ACT_RUN, loop), `180L` / `180R` (turns), `smflinch` (ACT_SMALL_FLINCH), `standing_mp5` / `crouching_mp5`, `standing_m40a1` /
  `crouching_m40a1`, `reload_mp5` / `reload_m40a1`, deaths `dieback1`, `dieforward`, `diesimple`, `diebackwards`, `dieheadshot`,
  `diegutshot` (death activities), `crouch_idle_1`. **No jump, no swim, no crouch walk**, no ladder. The standing shoot sequences
  have activity 0, so they are chosen **by name**, not by activity.
- Every TF p_ model (MP7, P90, AWP, AR-10, Dragunov checked) has the bone `Bip01 R Hand`, so the PrimeXT renderer's weapon-model merge
  (`StudioMergeBones`, `gl_studio_draw.cpp:2797`, which runs for **any** studio entity with `curstate.weaponmodel`, not only players)
  attaches the gun to the NPC's hand. `AddToFullPack` already copies `pev->weaponmodel` for every entity (`client.cpp:1470`), and
  `weaponmodel` is a 12-bit field (P13n).

### 2.2 Spawning (`server/player.cpp:2591`, `gameinfo.txt`)

`EntSelectSpawnPoint`: deathmatch (every multiplayer game in TF, P13a) uses `info_player_deathmatch`; otherwise the first
`info_player_start` (or `startspot`). `gameinfo.txt` agrees (`sp_entity info_player_start`, `mp_entity info_player_deathmatch`). So
the NPC test class is `info_player_deathmatch` in single-player and `info_player_start` in multiplayer. de_dust2_cz has 20 of each
(CS: `info_player_start` = CT side, `info_player_deathmatch` = T side). Spawn origins are hull centres; a monster's origin is at its feet.

### 2.3 Route plumbing

`CBaseMonster::BuildRoute` and `FRefreshRoute` are not virtual and use the HL node graph (empty on CS maps). Making them `virtual`
in `basemonster.h` (two words, fork game code, no engine change) lets `CNpcHuman` supply P14b paths to **every** existing HL move
task (`TASK_GET_PATH_TO_*`, `TASK_RUN_PATH`, `MoveToLocation`, the chase in P14d) while keeping HL's locomotion (`Move`,
`MoveExecute`, `WALK_MOVE`, door and monster blocking).

## 3. Database / API / environment

- Database: none. HTTP API: none. Network: none new (the NPC is a normal entity; `weaponmodel`, `body`, `sequence` already travel).
- **Server cvars** (registered in `GameDLLInit`):

| Name | Purpose | Default | Values |
|---|---|---|---|
| `tf_npc` | NPCs allowed (0 removes them at the next spawn pass and blocks new ones) | `1` | 0, 1 |
| `tf_npc_test_count` | NPCs spawned at map start on the test spawn class | `4` | 0 .. 16 (clamped) |
| `tf_npc_test_respawn` | seconds before a dead test NPC is replaced (0 = never) | `0` | 0 .. 600 |
| `tf_npc_debug` | `TFNPC` log level: 1 spawn/death/pick, 2 path and stuck events | `0` | 0, 1, 2 |

  Server commands: `tf_npc_spawn [count] [weapon-code]`, `tf_npc_killall`, `tf_npc_info` (one line per NPC: index, type, weapon,
  abilities, state, current node, goal node).
- **Import (hl):** new optional env var `TF_BLACKOPS_MODEL_DIR` for `scripts\import-dev-assets.bat` (the folder holding
  `massn.mdl`; default `%USERPROFILE%\Downloads\cbg_s_male_assassins_hq_\[CBG]'s Male Assassins [HQ]\gearbox\models`). One row:
  `massn.mdl -> models\npc\blackops\blackops.mdl`, SHA-256 `cbb8831c211adb8f669524ddf0343aa29ce2ab1debf041257ea24bf0850d617f`
  (re-check with `certutil`). File count 172 -> 173 (after P14a, which now also imports the CS `decals.wad`).

## 4. Design

### 4.1 Classes and modules

| Module | Files | Role |
|---|---|---|
| pure NPC types | `game_shared/npc/tf_npc_types.{h,cpp}` | `NpcType` rows (one today: `blackops`): model, abilities, max health, default team, SMG chance, eye height, body groups, animation set per weapon class; `RunSpeed` / `WalkSpeed` from the weapon (Q7) |
| pure loadout | `game_shared/npc/tf_npc_loadout.{h,cpp}` | `PickWeapon( smgChance, classRoll, itemRoll )` from the registry (Q4); `NpcCanUse( WeaponEntry )` |
| pure spawn rule | `game_shared/npc/tf_npc_spawn_rule.{h,cpp}` | `TestSpawnClass( bool deathmatch )`; `PickDistinct( count, available, rng )` |
| NPC base (every type) | `server/npc/npc_base.{h,cpp}` | `CNpcBase`: team (used by P14d), max health, save/restore of both |
| human NPC | `server/npc/npc_human.{h,cpp}` | `CNpcHuman : CNpcBase`: ability, weapon, SMG chance, navigation adapter, patrol schedule, damage, death drop, save/restore |
| Black Ops | `server/npc/npc_blackops.cpp` | `CNpcBlackOps` (`npc_blackops`): type row `blackops` |
| spawner | `server/npc/tf_npc_spawner.{h,cpp}` | `INpcSpawnSource` strategy; `PlayerSpawnSwapSource` (today); population, cvars, commands |
| weapon drop helper | `server/weapons.cpp` / `weapons.h` | `TF_PackWeaponInBox(...)`, extracted from `CBasePlayer::TF_DropWeaponInBox` (which now calls it; behaviour unchanged) |
| base change | `server/basemonster.h` | `virtual` on `BuildRoute` and `FRefreshRoute` |

### 4.2 `CNpcBase` and `CNpcHuman`

- **`CNpcBase`** (every TF NPC type, now and later): **team** (`int m_iTfTeam`, map keyvalue `team`, default from the type row;
  `-1` = no team; the rules that use it are in P14d 4.0), **max health** (`pev->max_health`, keyvalue `max_health`, default from the
  type row, 100 for Black Ops; `pev->health = pev->max_health` at spawn; `TakeHealth` capped at it); no `TF_OcclusionClass()` override (Q12: NPCs are always sent),
  the death notice name (the classname, Q13), `DECLARE_DATADESC` of the team. P14c stores the team; P14d makes it decide who fights
  whom.

- **Ability:** member `tf_nav::AbilityMask m_ability` ("ability"), saved; `Ability()`, `HasAbility( tf_nav::Ability )`,
  `SetAbility( mask )`; keyvalue `ability` (decimal mask; invalid or 0 falls back to the type's default and logs). Everything that
  plans or follows a path passes `m_ability`; nothing else decides what the NPC can traverse.
- **Spawn:** type row -> `SET_MODEL`, `UTIL_SetSize( VEC_HUMAN_HULL_MIN, VEC_HUMAN_HULL_MAX )`, `MOVETYPE_STEP`, `SOLID_SLIDEBOX`,
  `m_bloodColor BLOOD_COLOR_RED`, health = `pev->max_health` (Q9), `view_ofs (0,0,64)`, `m_flFieldOfView 0.5`, `Classify() CLASS_HUMAN_MILITARY`
  (hostile to `CLASS_PLAYER` by the HL table; P14d uses it), `SetBodygroup( weapons, blank )`, random head (Q5), `DROP_TO_FLOOR`,
  `MonsterInit()`. Weapon: `tf_npc_loadout::PickWeapon( m_flTfSmgChance, RANDOM_FLOAT( 0, 1 ), RANDOM_FLOAT( 0, 1 ))` unless a
  `weapon` keyvalue / `tf_npc_spawn` code forces one; `m_iTfWeaponId`, `m_iTfClip` (full magazine), `pev->weaponmodel = MAKE_STRING( entry->playerModel )`
  (already precached by `W_Precache`). Log `TFNPC spawn idx=… type=blackops weapon=mp7 ability=walk|run node=…`.
- **Navigation adapter** (the only place the NPC meets P14b):
  - `BuildRoute( goal, flags, target )` override: start = `tf_nav_world::NearestReachableNode( feet, m_ability, edict() )`, goal node
    = the same for `goal`; `FindPath` with `m_ability` and the NPC's `EdgeBlacklist`; on `Found`, `m_navFollower.Start(...)` and
    fill `m_Route` from `RemainingWindow` (up to `ROUTE_SIZE - 1` floor points with `bits_MF_TO_LOCATION`, then the exact `goal` with
    `bits_MF_IS_GOAL | flags`); when start and goal are directly reachable (`CheckLocalMove`), keep HL's single-segment route. On
    `Busy`, return FALSE and set a 0.1 s retry (the schedule's fail path re-asks). No waypoints loaded: fall back to the base
    `BuildRoute` (local moves only).
  - `FRefreshRoute()` override: refills the window from the follower's cursor (called by HL when the window runs out or is blocked).
  - `Move( interval )` override: before `CBaseMonster::Move`, `m_navFollower.Update( graph, agentState, &HullProbe )`;
    `Stuck` -> `tf_nav_world::ReportStuck( m_ability, from, to )`, add to own blacklist, rebuild the route from here; `Failed` ->
    `TaskFail()`. The follower's `style` is always `Walk` or `Run` for this NPC (its mask allows nothing else).
  - Speed (Q7): `SetActivity( ACT_WALK / ACT_RUN )` picks the type's sequence; wanted = `tf_npc::WalkSpeed( penalty )` or
    `tf_npc::RunSpeed( penalty )` of the held weapon; `pev->framerate = wanted / m_flGroundSpeed` so HL's distance-per-think matches.
- **Patrol** (Q8): custom schedule `SCHED_TF_PATROL` = `TASK_STOP_MOVING`, `TASK_WAIT_RANDOM 2..5`, `TASK_TF_PICK_PATROL_GOAL`
  (`tf_nav::PickRandomNode( graph, startNode, m_ability, 512, roll )`, P14b: a random allowed node strongly connected with the
  start node, >= 512 u away), `TASK_GET_PATH_TO_LOCATION` (now P14b via `BuildRoute`), `TASK_WALK_PATH`,
  `TASK_WAIT_FOR_MOVEMENT`. `GetSchedule()` returns it in `MONSTERSTATE_IDLE` / `ALERT` (P14d adds combat).
- **Damage:** `TraceAttack` scales by `tf_ballistics::PlayerHitgroupMultiplier( ptr->iHitgroup )` (Q9) and spawns blood as HL;
  `TakeDamage` as `CBaseMonster`; small flinch (`smflinch`) at most once per 1 s.
- **Death:** `Killed()`: `TF_DropNpcWeapon()` first (creates `entry->classname` with `CBaseEntity::Create` at the gun position, sets
  its clip to `m_iTfClip` and its default give to 0, packs it with `TF_PackWeaponInBox` with a small forward toss; multiplayer stay
  time = `tf_weapon_staytime` as a player drop), clears `pev->weaponmodel`, then `CBaseMonster::Killed` (death activity picks the
  model's death sequences). Log `TFNPC death idx=… weapon=… clip=… box=…`.
- **Anti-wallhack** (Q12, changed 2026-12-01): **not applied to NPCs.** `CNpcBase` does not override `TF_OcclusionClass()`, so it
  stays 0 (never culled) alive or dead; no P13q trace is spent on NPCs. The dropped weaponbox is still culled as an item.
- **Save / restore** (single-player): `DECLARE_DATADESC` with `m_ability`, `m_flTfSmgChance`, `m_iTfWeaponId`, `m_iTfClip`, `m_iTfType`, the head; the
  follower and blacklist are not saved (re-plan after restore).

### 4.3 `CNpcBlackOps`

`Spawn()` / `Precache()` with type row `blackops`: model `models/npc/blackops/blackops.mdl`, default ability `kAbilityFootOnly`,
max health 100, default team 1 (all test NPCs on one team, see P14d Q1), SMG chance 50, body group `weapons` = 2 (`blank`), heads 3, animation set:

| Action | SMG | Sniper |
|---|---|---|
| idle | `idle1`, `idle2` | same |
| combat idle | `combatidle` | same |
| walk / run | `Walk_Fixed` / `Run_New` | same |
| aim / shoot standing | `standing_mp5` | `standing_m40a1` |
| aim / shoot crouched | `crouching_mp5` | `crouching_m40a1` |
| reload | `reload_mp5` | `reload_m40a1` |

(P14c uses idle, walk, run, deaths, flinch; P14d the rest.) Studio events 5001 (muzzle flash, options 50/51) and 4/5/6 (HL grunt
shoot events) in the shoot sequences are **ignored** by `HandleAnimEvent` (P14d fires by the weapon's own timer).

### 4.4 Spawner (test spawn points)

- `INpcSpawnSource { virtual int Collect( CBaseEntity **out, int max ) = 0; }`. Today `PlayerSpawnSwapSource`: the classname from
  `tf_npc_spawn_rule::TestSpawnClass( g_pGameRules->IsDeathmatch() )` (true -> `info_player_start`, false ->
  `info_player_deathmatch`). Later an `info_tf_npc_spawn` source replaces it (one line in the spawner's factory).
- A spot is free when `UTIL_TraceHull` of the human hull at the dropped-to-floor point is clear of players and monsters.
- Runs once, 1 s after `ServerActivate` (navigation loaded), from a server-only think entity `tf_npc_spawner` created at activation
  and saved in single-player with a "done" flag (no second wave after a load). `tf_npc_test_respawn > 0` replaces a dead NPC that
  long after its death.

### 4.5 Extensibility

A new NPC type = one `NpcType` row and a three-line subclass (or, later, a data file `data/npc/<type>.json`); a new ability set = a
different mask in the row. A new weapon joins the loadout through its registry `WeaponClass` only. A dedicated spawn entity = a new
`INpcSpawnSource`. The same `tf_nav` follower serves a future bot (P14b 4.7).

## 5. Contract (signatures only)

```cpp
// game_shared/npc/tf_npc_types.h
namespace tf_npc {
enum class AnimAction : uint8_t { Idle, CombatIdle, Walk, Run, AimStand, AimCrouch, Reload, Count };
enum class WeaponPose : uint8_t { Smg, Sniper, Count };                          // from tf_weapon_registry::WeaponClass
struct AnimSet { const char *seq[(int)WeaponPose::Count][(int)AnimAction::Count][2]; };   // up to 2 alternatives, nullptr = none
struct NpcType {
	const char *code;            // "blackops"
	const char *classname;       // "npc_blackops"
	const char *model;           // "models/npc/blackops/blackops.mdl"
	tf_nav::AbilityMask abilities;
	float maxHealth, eyeHeight;
	int defaultTeam;             // -1 = no team (P14d)
	float smgChance;             // percent 0..100 (Q4)
	int weaponsBodygroup, weaponsBlankValue, headBodygroup, headCount;
	AnimSet anims;
};
const NpcType *FindType( const char *code );
const NpcType *FindTypeByClassname( const char *classname );
WeaponPose PoseFor( tf_weapon_registry::WeaponClass c );    // SubmachineGun -> Smg; SniperRifle, MarksmanRifle -> Sniper; others -> Smg
constexpr float kWalkKeySpeed = 120.0f;                     // cl_forwardspeed 400 x cl_movespeedkey 0.3 (P11p)
float RunSpeed( float weaponSpeedPenalty );                  // tf_speed::SpeedFromPenalty( penalty )
float WalkSpeed( float weaponSpeedPenalty );                 // min( kWalkKeySpeed, RunSpeed( penalty ))
float ClampChance( float percent );                          // [0,100]; NaN -> 50
}

// game_shared/npc/tf_npc_loadout.h
namespace tf_npc_loadout {
bool NpcCanUse( const tf_weapon_registry::WeaponEntry &e );           // SubmachineGun or SniperRifle (Q4)
const tf_weapon_registry::WeaponEntry *PickWeapon( float smgChance, float classRoll, float itemRoll );   // SMG when classRoll*100 < smgChance; empty class -> the other; nullptr if none
const tf_weapon_registry::WeaponEntry *ForCode( const char *code );   // tf_npc_spawn's optional weapon, nullptr if not NPC-usable
}

// game_shared/npc/tf_npc_spawn_rule.h
namespace tf_npc_spawn_rule {
const char *TestSpawnClass( bool deathmatch );          // true -> "info_player_start", false -> "info_player_deathmatch"
int PickDistinct( int want, int available, unsigned seed, int *outIndices );   // returns min(want, available)
}

// server/npc/npc_base.h
constexpr int TF_NPC_NO_TEAM = -1;
class CNpcBase : public CBaseMonster {
	DECLARE_CLASS( CNpcBase, CBaseMonster );
public:
	int Team( void ) const;                  // -1 = no team
	void SetTeam( int team );
	float MaxHealth( void ) const;           // pev->max_health
	void SetMaxHealth( float value );        // > 0; clamps current health
	void KeyValue( KeyValueData *pkvd ) override;   // "team", "max_health"
	int TakeHealth( float flHealth, int bitsDamageType ) override;   // capped at MaxHealth
	// no TF_OcclusionClass override: NPCs are always sent (Q12)
	DECLARE_DATADESC();
protected:
	int m_iTfTeam;
};

// server/npc/npc_human.h
class CNpcHuman : public CNpcBase {
	DECLARE_CLASS( CNpcHuman, CNpcBase );
public:
	float SmgChance( void ) const; void SetSmgChance( float percent );
	tf_nav::AbilityMask Ability( void ) const;
	bool HasAbility( tf_nav::Ability a ) const;
	void SetAbility( tf_nav::AbilityMask m );
	int TfWeaponId( void ) const;
	void KeyValue( KeyValueData *pkvd ) override;              // "ability", "weapon" (code), "smg_chance"; else CNpcBase
	void Spawn( void ) override; void Precache( void ) override;
	int Classify( void ) override;
	void TraceAttack( entvars_t *pevAttacker, float flDamage, Vector vecDir, TraceResult *ptr, int bitsDamageType ) override;
	void Killed( entvars_t *pevAttacker, int iGib ) override;
	BOOL BuildRoute( const Vector &vecGoal, int iMoveFlag, CBaseEntity *pTarget ) override;
	BOOL FRefreshRoute( void ) override;
	void Move( float flInterval ) override;
	Schedule_t *GetSchedule( void ) override; Schedule_t *GetScheduleOfType( int Type ) override;
	void StartTask( Task_t *pTask ) override; void RunTask( Task_t *pTask ) override;
	void SetActivity( Activity NewActivity ) override;          // type AnimSet by name, framerate for speed
	void HandleAnimEvent( MonsterEvent_t *pEvent ) override;   // ignores 4/5/6/5001
	DECLARE_DATADESC();
	DEFINE_CUSTOM_SCHEDULES;
protected:
	virtual const tf_npc::NpcType &Type( void ) const = 0;
	void TF_DropNpcWeapon( void );
	tf_nav::AbilityMask m_ability;
	int m_iTfWeaponId, m_iTfClip, m_iTfHead;
	float m_flTfSmgChance;
	tf_nav::PathFollower m_navFollower;    // not saved
	tf_nav::EdgeBlacklist m_navBlacklist;  // not saved
};

// server/weapons.h (extracted helper; CBasePlayer::TF_DropWeaponInBox calls it)
CWeaponBox *TF_PackWeaponInBox( CBasePlayerItem *pItem, const Vector &origin, const Vector &angles, const Vector &velocity, edict_t *pOwner );

// server/npc/tf_npc_spawner.h
class INpcSpawnSource { public: virtual ~INpcSpawnSource() {} virtual int Collect( CBaseEntity **out, int max ) = 0; virtual const char *Name( void ) const = 0; };
namespace tf_npc_spawner { void RegisterCvars( void ); void LevelInit( void ); void LevelShutdown( void ); CNpcHuman *SpawnOne( const char *typeCode, CBaseEntity *spot, const char *weaponCode ); }
```

## 6. Files to create / change

| File | Change |
|---|---|
| fork `game_shared/npc/tf_npc_types.{h,cpp}`, `tf_npc_loadout.{h,cpp}`, `tf_npc_spawn_rule.{h,cpp}` | new, pure |
| fork `server/npc/npc_base.{h,cpp}`, `npc_human.{h,cpp}`, `npc_blackops.cpp`, `tf_npc_spawner.{h,cpp}` | new |
| fork `server/basemonster.h` | `virtual BOOL BuildRoute(...)`, `virtual BOOL FRefreshRoute( void )` |
| fork `server/weapons.{h,cpp}`, `server/player.cpp` | `TF_PackWeaponInBox` extracted; `TF_DropWeaponInBox` calls it |
| fork `server/CMakeLists.txt`, `client/CMakeLists.txt` | glob `game_shared/npc/*.cpp` (both), `server/npc/*.cpp` (server) |
| fork `server/game.cpp`, `server/client.cpp` | cvars; spawner `LevelInit` / `LevelShutdown` |
| fork `client/tf_npc_selftest.cpp` | new (`tf_npc_selftest`) |
| fork `TACTICAL_FORCE.md` | section "Human NPCs and the Black Ops soldier (P14c)" |
| hl `scripts/import-dev-assets.bat` | `TF_BLACKOPS_MODEL_DIR`, one row, count 172 -> 173 |
| hl `scripts/run.bat` | NOTE when `models\npc\blackops\blackops.mdl` is missing |
| hl `CLAUDE.md` + the three agent wiring blocks | asset convention: NPC models in `models/npc/<code>/<code>.mdl` (Q2 decided) |
| hl `plans/.../p14c-npc-human-blackops/evidence/` | logs, screenshots |

## 7. Tests

### 7.1 Pure self-test `client/tf_npc_selftest.cpp`, command `tf_npc_selftest`

- `TestNpcTypes`: `FindType("blackops")` / by classname, model path, abilities = walk | run (no jump, no swim, no crouch, no
  ladder, no drop), max health 100, default team 1, SMG chance 50, every SMG and sniper animation name non-null, unknown code -> nullptr.
- `TestNpcSpeeds`: `RunSpeed` / `WalkSpeed` for penalty 0 (250 / 120), the AWP penalty 40 (210 / 120), a penalty of 200 (floor
  120 / 120), NaN (250 / 120); `ClampChance` (-5 -> 0, 150 -> 100, NaN -> 50).
- `TestPoseFor`: each `WeaponClass` value.
- `TestLoadout`: `NpcCanUse` per registry row (MP7, P90, AWP, AR-10, Dragunov true; USP, Colt, M3, FAMAS, AUG false);
  `PickWeapon` with SMG chance 50 (class split at roll 0.5), 0 (always sniper), 100 (always SMG), 30 (split at 0.3), uniform within class at the boundaries (0, just below 1), every eligible weapon reachable;
  `ForCode("awp")` ok, `ForCode("m3")` nullptr; every eligible row has a non-empty `playerModel`.
- `TestSpawnRule`: both `TestSpawnClass` branches; `PickDistinct` (want > available, want 0, distinct indices, deterministic per seed).

### 7.2 In-game checks (logged evidence)

1. Import: `173 of 173`.
2. Single-player `+map de_dust2_cz`: player at CT spawn (`info_player_start`); 4 `TFNPC spawn` lines on `info_player_deathmatch`
   points; `tf_npc_info`; screenshots of NPCs holding each weapon (use `tf_npc_spawn 1 mp7`, `p90`, `awp`, `ar-10`, `dragunov`), side
   and front (Q16); `tf_nav_show 1` with an NPC walking a path to B site through the long route; no jump, no crouch node used
   (`tf_npc_debug 2` path lines list only foot-allowed nodes).
3. Shoot an NPC: flinch, death animation, a weaponbox with the gun's p_ model on the floor (P13p ground row), pick it up: the HUD
   shows the weapon with a full magazine and no reserve (P12m rule).
4. A map-placed or `tf_npc_spawn`-ed NPC with keyvalues `max_health 250`, `smg_chance 0`: spawns at 250 health with a sniper
   rifle; `team` is logged (used by P14d).
5. Listen server + second client: NPCs on `info_player_start` points; `tf_dev_vis_dump` (P13q) shows an NPC behind a wall **still
   in** the second client's packet (Q12: never culled) and the `TFVIS` trace count unchanged with and without NPCs; no `Host_Error`.
6. `+map fy_dust_c11` (no waypoints): `TFNPC spawn skipped: no waypoints`, no NPC, no error.
7. Single-player save and load with NPCs alive: no duplicates, NPCs resume patrol.

### 7.3 Existing tests that must change

None. (`BuildRoute` / `FRefreshRoute` become virtual: no behaviour change for existing monsters; `TF_DropWeaponInBox` keeps its
behaviour and log lines.)

## 8. Risks

- HL monster movement needs the window refill to be smooth; with 8 slots and the corner skip the NPC may stop briefly at window
  ends. Mitigation: refill when 2 slots remain (in `Move`), not only when empty.
- The model's own `Run_New` speed (about 520 u/s) needs a large playback-rate reduction (about 0.48 for 250 u/s); if the feet slide
  visibly, the walk speed (120 u/s vs the sequence's 42 u/s, rate about 2.8) is the harder case; the human decided the speeds
  (Q7), so a visible slide is reported with a screenshot / video and fixed by animation work, not by changing the speed.
- Weapon fit in the hand (Q16).
- Up to 16 NPCs each re-planning on stuck: bounded by the per-frame search budget (P14b).

## 9. Done when

`tf_npc_selftest` and `tf_nav_selftest` pass; clean x64 build; the 7.2 evidence logged with screenshots the human approves; fork PR
merged and tagged; hl PR (gitlink, import row, NOTE line, evidence) merged.
