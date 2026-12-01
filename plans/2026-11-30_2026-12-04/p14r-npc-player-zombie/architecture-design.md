# P14r — CBaseNpcPlayer and the zombie NPC (CBaseNpcPlayerZombie, `npc_zombie`): architecture design

- **Task:** P14r (`plans/2026-11-30_2026-12-04/p14r-npc-player-zombie/`). Feature **F14.18**.
- **Depends on:** **P14q** (`tf-base-91`: the shared `CNpcBase`, its hooks, the Idle mission). Through it P14b to P14o; P12z (player
  animation sets, `tf_player_anim`), P13m / P13p (p_ model = server model index), P13s / P13t (third-person muzzle flash from the
  model's event 5001), P13q (NPCs never culled).
- **Branches:** fork `tf/p14r-npc-player-zombie` from `tf-base-91`, tag **`tf-base-92`**; hl branch `features/p14r-npc-player-zombie`
  (gitlink bump, `scripts/import-dev-assets.bat`, the FGD, evidence).
- **Status:** READY (gates waived by the human on 2026-12-02; decisions in section 0). **No existing test changes** (7.3).
- **Author:** architect agent, 2026-12-02. No production code. Inspected (read-only, scratch copy of the header parse only):
  `zombie.mdl` of the ZP download: Counter-Strike player model, version 10, **24 bones** (`Bip01` ... `Bip01 R Toe0`, `Bomb` 23),
  **no bone controllers**, 21 hit boxes, 2 attachments, textures inside (no `zombieT.mdl`), 111 sequences: gaits `idle1` (ACT 1),
  `crouch_idle` (18), `walk` (3), `run` (4), `crouchrun` (17), `jump` (7), `longjump` (8), `swim` (6), `treadwater` (50); knife set
  `ref_aim_knife`, `crouch_aim_knife`, `ref_shoot_knife` (41 frames, 30 fps, no 5001 event), `crouch_shoot_knife`; every gun set with
  5001 events in its shoot sequences; deaths `death1` (67), `death2` (36), `death3` (69), `head` (66), `gutshot` (68), `left` / `right`
  (36), `back` (37), `forward` (38) with event 2001, `crouch_die` (**no activity**), `gut_flinch` / `head_flinch` (**no activity**).

## 0. Decisions taken by the architect (gates waived)

| # | Point | Decision |
|---|---|---|
| D1 | Origin of a player-model NPC | **Centred, like a player** (`VEC_HULL_MIN/MAX` -16 -16 -36 .. 16 16 36; ducked -18 .. 18). A CS player model is drawn with its origin at the hull centre; with the Black Ops' feet origin the zombie would be drawn 36 u into the floor. All shared code already speaks in `FeetPos()` (P14q). |
| D2 | Corpse with a centred origin | `CNpcBase` records the **feet depth** (`-pev->mins.z` of the living hull: 0 for the Black Ops, 36 standing / 18 crouched for the zombie) at death and settles the origin to `floor + feetDepth` (the Half-Life dead box `-4 -4 0 .. 4 4 1` would otherwise put a centred origin on the floor). The bone scan covers `min( 27, model bone count )` bones. Both are identical for the Black Ops (feet depth 0; `massn.mdl` bone count checked >= 27 by the developer, logged once). |
| D3 | Client draw-only grounding (P14n) | The client measures the gap from the **feet** (`origin.z + curstate.mins[2]`), not from the origin; identical for the Black Ops (`mins.z == 0`), and it stops a crouched zombie (origin 18 u up) from being snapped 18 u into the floor. |
| D4 | Animation | Server-driven, like a player: `pev->sequence` = upper body (`ref_aim_knife` / `crouch_aim_knife`, `*_shoot_*` on an attack), `pev->gaitsequence` = legs picked by `tf_player_anim::PickGaitHysteresis` from the measured speed, `fuser1` = gait frame advanced by distance (`CalcGaitFrame`), `blending[0]` = aim pitch, `blending[1]` = `TorsoYawBlend( 0 )`. The client already draws gait + upper body for any entity (P14n path, root weight 1 = the player's). No client renderer change. |
| D5 | Movement styles | Walk / run / crouch-walk through the monster route; **jump and drop by velocity** (MOVETYPE_STEP flies with gravity once `FL_ONGROUND` is cleared), swim by velocity with `FL_SWIM`; ladders never (no ladder bit). A hook in `CNpcBase::Move` (`ExecuteStyle`), no-op for the Black Ops (foot-only: its steer style is only Walk / Run). |
| D6 | Who is a zombie for the team rule | A **faction** next to the team: `tf_npc_team::Party { team, faction }`; same non-zero faction -> ally whatever the team. Zombie faction 1; every other NPC 0 (P14d rule unchanged). |
| D7 | Zombie mission names | Per-type name table: `idle` -> `kIdle`, `hunt` -> `kHunt`, `patrol` -> **`kDefend`** (Q11). Numbers keep the global bit values. `tf_npc_info` prints the type's names (`patrol` for Defend); a known bit outside the table is printed as its number. The Black Ops keeps the default table (output unchanged). Keyvalue `patrol_radius` = `defend_radius`. |
| D8 | Sounds and paths (Q6 "rename if needed") | Renamed into the NPC folder, file names kept: `sound/npc/zombie/<file>.wav` (pain 1-5, die 1-5, brains 1-2, madness1 from the download; `knife_slash1/2`, `knife_hit1-4`, `knife_stab`, `knife_hitwall1` from the CS install). Keeps NPC assets together (`models/npc/zombie/`, `sound/npc/zombie/`) and avoids a bare `sound/weapons/knife_*.wav` that a later knife weapon would want. |
| D9 | Product-owner edge-case proposals | **Adopted:** a model keyvalue pointing at a missing file -> the default model and one `TFNPC` log line naming the file; a map without waypoints -> the test spawner spawns no zombie, a map-placed zombie stands and fights where it is (its path requests fail; it faces and strikes what comes in reach); Idle combined with other bits as defined in P14q D1. |
| D10 | Sight, reaction (Q8 "as the Black Ops") | The SMG combat style values (`tf_npc_weapon::StyleFor( WeaponPose::Smg )`: sight range, reaction min / max x `tf_npc_reaction`), field of view 0.5 (the Black Ops `m_flFieldOfView`). |
| D11 | Weapon in hand (criterion 3) | `CBaseNpcPlayer` supports one hand weapon (`pev->weaponmodel` = the registry `playerModel`, the server's model index; upper sets from `tf_player_anim`). Shown with a **test-build-only** type `npc_dev_player` (`CDevNpcPlayer`) that holds a weapon and plays aim / shoot / reload on command; it never deals damage. The zombie never holds one. |
| D12 | Flinch | The model's flinch sequences have no activity: the zombie skips the flinch schedule (`FlinchSchedule()` -> `nullptr`) and only plays a pain sound. |
| D13 | Zombie mission in the test spawner | Spawner zombies take the type default (Hunt) unless `tf_npc_spawn ... mission=` says otherwise (`tf_npc_test_mission` stays the Black Ops setting). |

## 1. Goal

A player-model NPC base `CBaseNpcPlayer` (derives `CNpcBase`) that looks and moves like a player along the P14b waypoints, and on top
of it `CBaseNpcPlayerZombie` (`npc_zombie`): bare-handed melee (primary / secondary), team default -1, missions idle / hunt / patrol,
not a client, corpse on the floor, assets only in a dev install.

## 2. Findings

- The renderer draws a gait layer for **any** entity with a non-zero `gaitsequence` (`gl_studio_draw.cpp` StudioSetupBones; P14n),
  with the gait frame from `curstate.fuser1` and the NPC root weight `tf_npc_ground::kGaitRootWeight == 1.0` (same as a player).
  `entity_state_t` carries `gaitsequence`, `fuser1`, `blending[0..1]`, `mins` / `maxs`, `weaponmodel` (`delta.lst`, `client.cpp`).
- `CBaseAnimating::StudioGaitFrameAdvance` uses `pev->velocity`, which is zero for a walking `MOVETYPE_STEP` monster: the NPC advances
  `fuser1` itself from its measured movement (`CalcGaitFrame` in `animation.cpp` is reusable).
- `CBaseMonster::Move` moves by `m_flGroundSpeed`, which `ResetSequenceInfo` takes from `pev->sequence`; the upper-body sequences have
  no linear movement (speed 0). The NPC must set `m_flGroundSpeed` itself every think.
- `CBaseMonster` walking refuses ledges higher than a step; the P14b follower already gives `Steer.style` (Jump with the link's
  velocity, Drop, Crouch, Swim); nothing executes those styles today (the Black Ops is foot-only).
- Engine step physics (`SV_Physics_Step`): with `FL_ONGROUND` clear and a velocity it applies gravity and flies; in water no gravity
  with `FL_SWIM`; on the ground friction stops it. Late precache is allowed by FWGS (a warning), as for the Black Ops today.
- `CNpcBase::SettleCorpse` / `BodyRestClearance` scan bones 0..26 (`massn.mdl`); `zombie.mdl` has 24: bones 24..26 would read stale
  engine bone data (`Mod_GetBonePosition` has no bound check).
- Monster events 2001 (body drop) are in the CS death sequences: `common/bodydrop1..4.wav` must be precached (the Black Ops does).
- `tf_npc::kTypes` is asserted to have one row (`TestNpcTypes: TypeCount() == 1`): the zombie gets its own table.
- The FGD has no NPC entity yet; `PlayerClass` base gives the player-sized box.
- Assets (SHA-256 computed 2026-12-02): see 4.9.

## 3. Database / API / environment

- **Database / API:** none.
- **Environment variables (script only, `scripts/import-dev-assets.bat`):** `TF_ZOMBIE_DIR` — optional; the ZP download root; default
  `%USERPROFILE%\Downloads\ZP-Special-Final-main\ZP-Special-Final-main`; read by `import-dev-assets.bat` only; a missing file is
  reported like every other row (exit code 7). The CS knife sounds come from the existing `CS_ROOT` (`%CS%\sound\weapons`).
- **Server settings:** `tf_npc_test_zombies` (test build only, default `0`, clamped 0 .. `kMaxNpcs`): how many zombies the test
  spawner adds after the Black Ops. Registered only under `TF_DEV_TESTS` (an unregistered `cvar_t` keeps 0 in the real build).

## 4. Design

### 4.1 Class tree and files

```
CBaseMonster
  CNpcBase                         (P14q: team, mission, abilities, paths, missions, hearing, breaking pipeline, corpse)
    CNpcHuman -> CNpcBlackOps      (unchanged: npc_blackops)
    CBaseNpcPlayer                 (new, abstract: server/npc/npc_player.{h,cpp})
      CBaseNpcPlayerZombie         (new: server/npc/npc_zombie.{h,cpp}, LINK_ENTITY_TO_CLASS( npc_zombie ))
      CDevNpcPlayer                (new, #ifdef TF_DEV_TESTS: server/npc/npc_dev_player.cpp, npc_dev_player)
```

Pure modules (both DLLs): `game_shared/npc/tf_npc_player.{h,cpp}` (player-NPC type table, speeds, upper sequence names, weapon
extension), `game_shared/npc/tf_npc_melee.{h,cpp}` (attack rules). Extended: `tf_npc_team` (Party / faction), `tf_npc_mission`
(name tables).

### 4.2 `CBaseNpcPlayer` (player-model base)

- **Spawn** (row from `tf_npc_player::FindByClassname( classname )`): model = the keyvalue override when the file exists (checked with
  the spawner's `ModelPresent` trick **before** `PRECACHE_MODEL`), else the row model; a missing override logs once
  `TFNPC model missing idx=<n> file=<path>, using <default>` (both builds). `UTIL_SetSize( VEC_HULL_MIN, VEC_HULL_MAX )`,
  `MOVETYPE_STEP`, `SOLID_SLIDEBOX`, `view_ofs = VEC_VIEW` (0 0 28), red blood, max health (row 100, keyvalue override), team / mission
  / defend radius / hunt-after / anchor / contact defaults exactly as `CNpcHuman::Spawn` does today (P14q may share that block as a
  protected `ApplyMissionDefaults( defaultTeam, defaultMission )` in `CNpcBase`), abilities = row (`DefaultAbilities()`),
  `m_flFieldOfView = 0.5`, sight per D10, `MonsterInit()`. No `bits_CAP_TURN_HEAD` (no bone controller).
  One line: `TFNPC spawn idx=.. type=zombie model=.. ability=walk|run|crouch|jump|swim|drop health=100 team=-1 mission=hunt node=..`.
- **Animation, every think (`TypeThink`)**: (1) ducked / airborne / in water state; (2) gait: in water (`waterlevel >= 2`) the whole
  body plays `swim` (moving) or `treadwater` (still) with `gaitsequence = 0` (as `CBasePlayer::SetAnimation`); otherwise
  `gaitsequence = LookupActivity( GaitActivity( PickGaitHysteresis( ducked, m_flTfSpeed, airborne, m_tfLastGait )))` and
  `fuser1` advanced with `CalcGaitFrame( model, gaitsequence, fuser1, movedDistanceThisThink, numframes )`; (3) upper body: if an upper
  action is playing and its sequence has not finished, keep it; else the aim pose `UpperSequence( Aim, ducked, ext )`; (4)
  `SetBlending( 0, -pitch )` with `pitch = tf_npc_aim::PitchToward(...)` toward the enemy's centre while it has one, else 0;
  `blending[1] = TorsoYawBlend( 0 )`; (5) `m_flGroundSpeed = MoveSpeed()` (run 250 / walk 120 / crouch `CrouchSpeed` / swim
  `SwimSpeed` per the current `m_movementActivity` and state). `ext` = `ExtensionFor( hand weapon )` (`knife` with none).
- **`SetActivity` override:** death activities (`ACT_DIESIMPLE`, `ACT_DIEBACKWARD`, `ACT_DIEFORWARD`, `ACT_DIEVIOLENT`, 66 .. 69) play
  whole-body: `gaitsequence = 0` and `CBaseMonster::SetActivity`; ducked at death -> the sequence `crouch_die` by name instead.
  Every other activity only records `m_Activity = m_IdealActivity = act` and leaves `pev->sequence` to the animation step (so the
  monster schedule code keeps working while the model shows the player layers).
- **`PlayUpper( UpperAction a )`** (public): looks up `UpperSequence( a, ducked, ext )`, `pev->sequence = seq`, `frame 0`,
  `ResetSequenceInfo()`, `framerate 1`, then re-applies `m_flGroundSpeed` (the legs never stop). Missing sequence -> keeps the pose and
  logs once `TFPANIM missing seq=<name>` (the player's wording).
- **Movement (`ExecuteStyle( const tf_nav::Steer &s, float interval )`, called by `CNpcBase::Move` after the follower update; returns
  true when it moved the NPC itself):**
  - airborne (`!FL_ONGROUND`, after a jump or drop, or falling): face the steer target, return true (physics flies it). On landing:
    `m_bTfAir = 0`, `RouteNew` + `FillRouteFromFollower` to resync the monster route.
  - `Jump` on the ground: velocity = `s.jumpVelocity` when non-zero, else the ballistic default (horizontal toward `s.target` at the
    run speed, vertical 270 u/s); clear `FL_ONGROUND`; gait hop; `TFNPC jump idx= from= to= vel=` (debug 1). Return true.
  - `Drop` on the ground: velocity = horizontal unit toward `s.target` x run speed; clear `FL_ONGROUND`. Return true.
  - `Crouch` (or the next node has `kNodeCrouch`): duck (`UTIL_SetSize` duck hull, origin z -18 so the feet stay); otherwise when ducked
    and a standing hull fits at origin + 18: stand. Return false (the monster route walks it at the crouch speed).
  - `Swim` or `waterlevel >= 2`: set `FL_SWIM`, velocity = unit 3D toward `s.target` x swim speed; return true. Leaving the water
    clears `FL_SWIM`.
  - `Walk` / `Run`: return false (the monster route, `CheckLocalMove`, steps).
  The P14b learned-walkability still marks a link this hull cannot do (stuck -> re-plan). `tf_dev_npc_crouch 1` (test build cvar) forces
  the duck for screenshots.
- **Killed:** `gaitsequence = 0`, the follower cleared, the hand weapon is **not** dropped (Q16; the dev type drops nothing either),
  `pev->weaponmodel = 0`; then `CNpcBase::Killed` (corpse timer, P14o settle with the feet depth, D2).
- **Hit groups:** `CNpcBase::TraceAttack` (moved in P14q): the player multipliers on the model's hit boxes.
- **Not a client:** nothing sets `FL_CLIENT` / `FL_FAKECLIENT`; no player slot, scoreboard, count, browser entry, join / leave message
  or frag (the Black Ops path, P14c Q13). `TF_OcclusionClass` not overridden: never culled, nor its weapon model (P13q / Q18).

### 4.3 `CBaseNpcPlayerZombie` (`npc_zombie`)

- **Keyvalues:** `team`, `mission` (zombie names, D7), `health` and `max_health` (both set max health), `patrol_radius` and
  `defend_radius`, `hunt_after`, `model`, `ability` (P14q). Unknown keys to the base.
- **Sounds (precache):** `sound/npc/zombie/zombie_pain1..5`, `zombie_die1..5`, `zombie_brains1..2`, `zombie_madness1`,
  `knife_slash1..2`, `knife_hit1..4`, `knife_stab`, `knife_hitwall1`, plus `common/bodydrop1..4` (event 2001). `PainSound()` (at most
  every 0.6 s, CHAN_VOICE), `DeathSound()`, `IdleSound()` (brains 1-2, the Idle mission's 1-in-3 per look), `AlertSound()` (madness1,
  when it acquires a new enemy, at most every 5 s). A missing sound file is a precache warning, never an error (dev install only).
- **Melee (Q7), `TypeThink` after the animation step**, while alive, `CanFight()` (the test-build `tf_npc_attack` honoured), an enemy
  that is alive, in sight, `IRelationship == R_HT`, in front (`dot >= 0.7` on the 2D facing), the reaction time since first sight
  elapsed (D10): `d = tf_npc_melee::ReachDistance( EyePosition(), enemy absmin, absmax )`; `a = Choose( d, primaryReady,
  secondaryReady, RANDOM_FLOAT( 0, 1 ))`; `None` -> nothing. Otherwise a line trace eye -> enemy `BodyTarget` (`dont_ignore_monsters`)
  must hit the enemy (no wall between); then `PlayUpper( Shoot )`, the swing sound (`knife_slash1/2`), and the damage **at once**:
  `enemy->TakeDamage( pev, pev, Spec( a ).damage, DMG_SLASH )` (direct, no `TraceAttack`: flat, no hit-group multiplier), a hit sound
  (`knife_hit1..4`, secondary `knife_stab`), `NoteContact()`, next-ready time `now + Spec( a ).interval` for that attack. Log (debug 1):
  `TFNPC melee t=.. idx=.. target=.. attack=primary|secondary dmg=15|65 dist=.. hp=<before>-><after>`. A target that died before the
  strike is not a target (alive check), so a dead player takes no further damage; the next think picks the next goal.
- **Combat (`CombatSchedule`):** enemy seen and `d <= kStandDist` (28 u) -> `SCHED_TF_MELEE` (new, zombie): stop, face the enemy, hold
  (`TASK_TF_MELEE_HOLD`: turn toward the enemy; complete when it leaves 40 u, is occluded or dies; at most 1 s, then the schedule is
  chosen again); enemy seen and farther -> `SCHED_TF_CHASE` at the run speed (strikes still happen during the chase: legs keep going);
  `ChaseBlocked()` (P14q 4.4; `FacesUnreachable()` is true for the zombie) -> `SCHED_TF_GUARD_TURN`; not seen -> `SCHED_TF_SEARCH`.
  `CanHitFromHere()` = an enemy in sight within the primary reach. `CheckMeleeAttack1( dot, dist )` returns true only within
  `kStandDist` and `dot >= 0.7` (`bits_CAP_MELEE_ATTACK1` set), and P14q's chase interrupt mask gains `bits_COND_CAN_MELEE_ATTACK1`
  (the Black Ops never sets it). While chasing a visible enemy the route is refreshed toward its current position when it moved more
  than 48 u from the route goal, at most every 0.5 s (`ChaseRefresh()`, a P14q-style hook called from `PrescheduleThink`; base no-op).
- **Obstacles (Q9):** `BreakDps() = 15 / 0.4 = 37.5`, `BreakReach() = 40`, `BreakAttackStep`: face the aim point, strike it with the
  primary when ready (`TakeDamage( pev, pev, 15, DMG_SLASH )`, `knife_hitwall1`), counting strikes for the log; the P14q base does the
  "gone" and give-up checks (`tf_npc_break_giveup`, 15 s), so it re-plans around it after the limit.
- **Team (Q10):** `Faction()` = `tf_npc_team::kFactionZombie`; `CNpcBase::IRelationship` uses `Relationship( Party self, Party other,
  ... )`. Default team -1 (row).
- **Missions (Q11 to Q13):** `MissionNames()` = the zombie table; default `kHunt`; Hunt / Defend / Idle are the shared P14f / P14q
  rules unchanged (hunt: lowest path cost, 384 u blur, re-plan 5 s, 15 s hold, roams with nothing reachable; patrol = Defend 512 u,
  leash +128, walk back).
- **No weapon ever:** no pickup code exists for NPCs; `GiveHandWeapon` refuses on a zombie (`HoldsWeapon()` false on its row);
  `tf_npc_spawn type=zombie <weapon>` is refused with a log line.

### 4.4 `CDevNpcPlayer` (`npc_dev_player`, test build only)

Row `devplayer` (test build only), model `zombie.mdl` (the only player model allowed by Q19), mission Idle, `IRelationship` -> `R_NO`
(never fights), `CanFight()` false. Spawned by `tf_npc_spawn type=devplayer <weapon-code>` holding that weapon. Command
`tf_dev_npcplayer <fire|reload|crouch|stand> [index|all]`: `fire` plays `PlayUpper( Shoot )` + the weapon's fire sound (the 5001 event
of the CS shoot sequence makes the client muzzle flash at the p_ model, `FlashWeaponId` from `weaponmodel`); `reload` plays the reload
set; `crouch` / `stand` toggle the duck for the crouched set. No bullets, no damage.

### 4.5 Changes in shared code

- **`CNpcBase`** (on top of P14q): `virtual int Faction() const` (0); `virtual const tf_npc_mission::NameTable &MissionNames() const`
  (the default table); `virtual bool ExecuteStyle( const tf_nav::Steer &s, float interval )` (false); `virtual void ChaseRefresh()`
  (nothing); `IRelationship` with `Party`; `KeyValue( "mission" )` and `LogInfo` use `MissionNames()`; corpse: `m_flTfFeetDepth`
  captured in `Killed` (first call, before the base) and used by `SettleCorpse` (`floorZ = floor + feetDepth` instead of
  `floor - mins.z`; the falling step measures the gap the same way) and the bone loops use `min( kCorpseBoneScan (27), bone count )`.
  New saved field `m_flTfFeetDepth` (FIELD_FLOAT; an old save restores 0 = today's behaviour).
- **`tf_npc_spawner`:** `CNpcBase *SpawnPlayerNpcAt( const char *code, const Vector &feet, const Vector &angles, const char
  *weaponCode, int team = -2, int mission = -1 )` (origin = feet + 36; refuses an unknown code, `tf_npc 0`, a missing model with the
  P14c line); `PopulateAll` adds `tf_npc_test_zombies` zombies on the remaining free spots after the Black Ops (none on a map without
  waypoints, as today); `tf_npc_spawn` gains `type=<blackops|zombie|devplayer>` (default blackops; the rest of the arguments as today;
  `mission=` parsed with the type's names); `Info_f` / `Mission_f` / `Goto_f` / `KillAll_f` / `SetPos_f` / `Place_f` / `CamSide_f`
  work on every `CNpcBase` (P14q). New test-build command `tf_npc_server_selftest` (7.1.2).
- **Client `tf_npc_ground_draw.cpp`:** the trace starts at and the gap is measured from `z + curstate.mins[2]` (D3).

### 4.6 Map entity and FGD

`content/tactical-force/tactical-force-cs.fgd` (CRLF kept), a new `@PointClass` in the file's alphabetical order of point
entities (with the other `n...` classes):

```
@PointClass base(Targetname, Angles) size(-16 -16 -36, 16 16 36) color(200 40 40) studio("models/npc/zombie/zombie.mdl") = npc_zombie : "Zombie NPC [TF]"
[
	team(integer) : "Team (-1 = none)" : -1
	mission(string) : "Mission (idle, hunt, patrol)" : "hunt"
	health(integer) : "Health" : 100
	patrol_radius(integer) : "Patrol radius (128-4096)" : 512
	model(studio) : "Model override" : ""
]
```

and one header-comment line: `// Tactical Force adds npc_zombie (P14r, models/npc/zombie/zombie.mdl from a dev install).`

### 4.7 Relationship table (pure, `tf_npc_team`)

| self \ other | living player | zombie (faction 1), any team | non-zombie NPC, same team >= 0 | non-zombie NPC, other team or -1 | dead / spectator |
|---|---|---|---|---|---|
| zombie | Enemy | **Ally** | Ally | Enemy | Ignore |
| Black Ops (faction 0) | Enemy | Enemy (team -1 zombie) / Ally (same team >= 0) | Ally | Enemy | Ignore |

The 4-argument `Relationship( selfTeam, otherTeam, otherIsNpc, alive )` stays and equals the Party version with both factions 0.

### 4.8 Evidence-oriented logs (both builds unless noted)

`TFNPC spawn ... type=zombie ...`, `TFNPC model missing ...`, `TFNPC idle ... return failed` (P14q); debug 1 (test build):
`TFNPC melee`, `TFNPC jump`, `TFNPC drop`, `TFNPC crouch idx= on|off`, `TFNPC swim`; debug 2: `TFNPC panim idx= seq= gait= gaitframe=
speed= blend0=`.

### 4.9 Assets (`scripts/import-dev-assets.bat`, hl repo; never committed)

New block after the Black Ops row, with the variable `TF_ZOMBIE_DIR` (default 3), set `ZS=%TF_ZOMBIE_DIR%\sound\zombie_plague`:

| Source | Destination | SHA-256 |
|---|---|---|
| `%TF_ZOMBIE_DIR%\models\player\zombie\zombie.mdl` | `models\npc\zombie\zombie.mdl` | `e1b2a27420db72c6b37f23f699544c69f032c14d2e8eb05fd56f2544d37c43c4` |
| `%ZS%\zombie_pain1.wav` .. `5` | `sound\npc\zombie\zombie_pain1.wav` .. `5` | `e435d2b9…f5ac7`, `516d0e26…1f357`, `e09eb401…56e10`, `29baf330…81c570`, `ea469ae7…7b7d4` |
| `%ZS%\zombie_die1.wav` .. `5` | `sound\npc\zombie\zombie_die1.wav` .. `5` | `318ccc61…03da44`, `a72845f9…4c46`, `1b2ae085…734d`, `60cd1690…4df9`, `88ec9be5…30b3` |
| `%ZS%\zombie_brains1.wav`, `2`, `zombie_madness1.wav` | `sound\npc\zombie\…` (same names) | `109a5ab0…f2a7`, `95e459ab…c4c9e8`, `b9bd5367…31ca43` |
| `%CS%\sound\weapons\knife_slash1.wav`, `2`, `knife_hit1..4`, `knife_stab`, `knife_hitwall1` | `sound\npc\zombie\…` (same names) | `40b8adb7…7f149`, `d757123a…36818`, `b719152b…722fa`, `7c61fe40…10c0c`, `16cef29b…376ec`, `49aab2b5…3ec`, `84b8e8ac…62b`, `8f04f1a5…82a` |

(Full hashes for the developer, in the same order: zombie_pain1..5 `e435d2b9904c0b05d680609b40e9ed5f69aa4e67005630dcb5fbba558e6f5ac7`,
`516d0e26d6f9efc3cd160337557483dd8ce89e75cfb85900f518d723aac1f357`, `e09eb401433d17498b0b7055ccdf4f265f26d39457a93e5ecadb6bfc43a56e10`,
`29baf330a22c25aa5523d9132ee46e77ece7868616d05daac91686d88c81c570`, `ea469ae74d92dafe6f4da1c19be86994f8e3360882d102c4086dfb6ee477b7d4`;
zombie_die1..5 `318ccc618231f6792a3513d80b83c55aa0d3292b9e6fc2020964a1950303da44`, `a72845f93a0fdfb7b0eafddbd2e6fca98b09582a099c83f177dcc5162b8c4c46`,
`1b2ae085f497b7e801a4bfc18d2b61ab7afa6a5e44530d25b5f1793bc55b734d`, `60cd1690f269e5f1536a08bbe2d282a39f33441a5edf00c84e58939254fe4df9`,
`88ec9be5e12f559a176b83508a97587c52494fa5752a5bac17ed33ca1a4430b3`; brains1 `109a5ab0bae94081e29dcbe580b8b1784ce41f1b7b0aeeb1ce7051448817f2a7`,
brains2 `95e459ab23f802259fc237c73fed6aa2da66578d14374b728f80bb5a16c4c9e8`, madness1 `b9bd5367dd76b175e3848622378d30f2b3c41ee8565d9c26f82689e73e31ca43`;
knife_slash1 `40b8adb712883d3895890578b249d5e2334f3d5816cd958f2933c36a454f7149`, knife_slash2 `d757123a07a381749034c03d305e946a129e8acac315210babbd1271e8d36818`,
knife_hit1 `b719152bff78b8a13ae12110308be3c2747d1f836fe18de64c34945126c722fa`, knife_hit2 `7c61fe404910abbc2a007865606fb34ee265deb1c7391c00ad9c5291acc10c0c`,
knife_hit3 `16cef29b959affed7f56a69ce09306d17638d36a96d2e1f0e6fe66c9a17376ec`, knife_hit4 `49aab2b56de7e926bb6a4312fbfc94ff2479bdfe216eb1187c1f7693614e73ec`,
knife_stab `84b8e8acd0e311a59c526bd41f6948139a8922c0d5a3e4eaf10a6ecd29ccb562`, knife_hitwall1 `8f04f1a580f13c21b02b8beaa8de9894ba69d9ee70e87fbb1197f011d556d82a`.)

22 rows: the header comment's totals become 208 files (`echo ... of 208 files`), and the exit-code comment lists "the zombie files (22)".
Plain `:row` calls (each file on its own; the zombie still spawns without a sound). Document `TF_ZOMBIE_DIR` in the script's header.

## 5. Contract (signatures only)

### 5.1 `game_shared/npc/tf_npc_player.h`

```cpp
namespace tf_npc_player {
struct PlayerNpcType {
	const char *code, *classname, *model;		// "zombie", "npc_zombie", "models/npc/zombie/zombie.mdl"
	tf_nav::AbilityMask abilities;			// walk|run|crouch|jump|swim|drop (0x5F): no ladder
	float maxHealth; int defaultTeam; unsigned int defaultMission;	// 100, -1, kHunt
	float runSpeed, walkSpeed;				// 250, 120
	int faction;					// tf_npc_team::kFactionZombie
	bool holdsWeapon;				// false for the zombie, true for devplayer
};
const PlayerNpcType *FindByCode( const char *code );		// case-insensitive; null / "" -> nullptr
const PlayerNpcType *FindByClassname( const char *classname );
int Count(); const PlayerNpcType &At( int index );		// zombie (+ devplayer in the test build); At clamps
constexpr float kCrouchFactor = 0.333f, kSwimFactor = 0.8f;	// the player's PLAYER_DUCKING_MULTIPLIER and water speed
float CrouchSpeed( float runSpeed ); float SwimSpeed( float runSpeed );	// NaN / < 0 -> 0
enum class UpperAction : unsigned char { Aim, Shoot, Reload };
// "ref_aim_knife", "crouch_shoot_mp5", "ref_reload_ak47"; false (out = "") for a null / empty ext, null out or a too-small buffer
bool UpperSequence( UpperAction a, bool ducking, const char *ext, char *out, int outSize );
// the player animation extension for a hand weapon, the same rule as a player (tf_player_anim::Resolve( ForClass( class ), false, deployExt ));
// deployExt from the class: pistol "onehanded", shotgun "shotgun", submachine gun "mp5" (code "p90": "carbine"); nullptr entry -> "knife"
const char *ExtensionFor( const tf_weapon_registry::WeaponEntry *e );
}
```

### 5.2 `game_shared/npc/tf_npc_melee.h`

```cpp
namespace tf_npc_melee {
enum class Attack : unsigned char { None, Primary, Secondary };
struct Spec { float damage, reach, interval; };
constexpr Spec kPrimary = { 15.0f, 48.0f, 0.4f }, kSecondary = { 65.0f, 32.0f, 1.1f };
constexpr float kSecondaryChance = 1.0f / 3.0f, kStandDist = 28.0f;
const Spec &SpecOf( Attack a );					// None -> a zero spec
// secondary when d <= 32 && secondaryReady && roll < 1/3; else primary when d <= 48 && primaryReady; else None. NaN d or roll -> None / no secondary
Attack Choose( float reachDist, bool primaryReady, bool secondaryReady, float roll );
bool Ready( float now, float nextAt );				// now >= nextAt (NaN -> false)
float ReachDistance( const tf_nav::Vec3 &eye, const tf_nav::Vec3 &boxMin, const tf_nav::Vec3 &boxMax );	// eye to the closest box point; 0 inside
const char *AttackName( Attack a );				// "none", "primary", "secondary"
}
```

### 5.3 `tf_npc_team.h` and `tf_npc_mission.h` (additions)

```cpp
namespace tf_npc_team {
constexpr int kFactionNone = 0, kFactionZombie = 1;
struct Party { int team; int faction; };
Relation Relationship( const Party &self, const Party &other, bool otherIsNpc, bool otherAliveTarget );	// same faction != 0 -> Ally, else the P14d rule
}
namespace tf_npc_mission {
struct NameBit { const char *name; MissionMask bit; };
struct NameTable { const NameBit *rows; int count; };
const NameTable &DefaultNames();			// hunt, patrol, defend, idle (P14q)
const NameTable &ZombieNames();				// idle -> kIdle, hunt -> kHunt, patrol -> kDefend
bool Parse( const char *text, MissionMask &out, const NameTable &names, bool *sawUnknown = nullptr );	// existing Parse = Parse( ..., DefaultNames() )
int Format( MissionMask m, const NameTable &names, char *out, int size );	// table order; kAllKnown bits not named -> their decimal value; existing Format = DefaultNames()
}
```

### 5.4 Server classes

```cpp
class CBaseNpcPlayer : public CNpcBase {			// server/npc/npc_player.h
	DECLARE_CLASS( CBaseNpcPlayer, CNpcBase );
public:
	void Spawn() override; void Precache() override; void KeyValue( KeyValueData *pkvd ) override;	// "model", "health"
	void SetActivity( Activity act ) override; void Killed( entvars_t *pevAttacker, int iGib ) override;
	void HandleAnimEvent( MonsterEvent_t *pEvent ) override;	// ignores 5001 / 5011 (client-side flash)
	bool GiveHandWeapon( const tf_weapon_registry::WeaponEntry *e );	// before or after Spawn; false when the row does not hold weapons
	int HandWeaponId() const; bool Ducked() const;
	void PlayUpper( tf_npc_player::UpperAction a );
	void SetDucked( bool duck );				// test aid and crouch links; stand only when the standing hull fits
	DECLARE_DATADESC();					// m_iszTfModel (FIELD_STRING), m_iTfHandWeaponId, m_bTfDucked, m_flTfNextPain, m_flTfNextAlert
protected:
	const tf_npc_player::PlayerNpcType &Row() const;
	tf_nav::AbilityMask DefaultAbilities() const override; float WantedSpeed( bool run ) const override;
	bool ExecuteStyle( const tf_nav::Steer &s, float interval ) override; void TypeThink( float dt ) override;
	int Faction() const override; void InfoGun( const char *&weapon, int &clip, int &reserve ) const override;
	float MoveSpeed() const;
	// not saved: m_tfLastGait, m_bTfAir, upper action end time, last pitch
};

class CBaseNpcPlayerZombie : public CBaseNpcPlayer {	// server/npc/npc_zombie.h, LINK_ENTITY_TO_CLASS( npc_zombie, ... )
	DECLARE_CLASS( CBaseNpcPlayerZombie, CBaseNpcPlayer );
public:
	void Precache() override; void KeyValue( KeyValueData *pkvd ) override;	// "patrol_radius"
	int Classify() override;				// CLASS_ALIEN_MONSTER (only the Half-Life class table reads it)
	BOOL CheckMeleeAttack1( float flDot, float flDist ) override;
	void PainSound() override; void DeathSound() override; void IdleSound() override; void AlertSound() override;
	Schedule_t *GetScheduleOfType( int Type ) override; void StartTask( Task_t *pTask ) override; void RunTask( Task_t *pTask ) override;
	CUSTOM_SCHEDULES;					// SCHED_TF_MELEE, TASK_TF_MELEE_HOLD (numbered after LAST_TF_NPC_*)
	DECLARE_DATADESC();					// m_flTfNextPrimary, m_flTfNextSecondary (FIELD_TIME), m_flTfReactUntil
protected:
	bool CanFight() const override; bool CanHitFromHere() override; Schedule_t *CombatSchedule( CBaseEntity *pEnemy ) override;
	Schedule_t *FlinchSchedule() override;			// nullptr (D12)
	bool FacesUnreachable() const override;			// true
	float BreakDps() const override; float BreakReach() const override; void BreakAttackStep( CBaseEntity *target, float now ) override;
	void ChaseRefresh() override; const tf_npc_mission::NameTable &MissionNames() const override;
	void TypeThink( float dt ) override;			// base animation, then TryStrike()
	bool TryStrike();					// the melee decision of 4.3; true when it struck
};
```

## 6. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/npc/tf_npc_player.{h,cpp}` (new) | 5.1 |
| fork | `game_shared/npc/tf_npc_melee.{h,cpp}` (new) | 5.2 |
| fork | `game_shared/npc/tf_npc_team.{h,cpp}`, `tf_npc_mission.{h,cpp}` | 5.3 |
| fork | `server/npc/npc_player.{h,cpp}`, `npc_zombie.{h,cpp}`, `npc_dev_player.cpp` (new) | 5.4, 4.4 |
| fork | `server/npc/npc_base.{h,cpp}`, `npc_base_nav.cpp`, `npc_base_ai.cpp` | 4.5 (hooks, Party, names, feet depth, bone scan) |
| fork | `server/npc/tf_npc_spawner.{h,cpp}` | 4.5 spawner, `tf_npc_test_zombies`, `type=`, `tf_npc_server_selftest`, `tf_dev_npcplayer`, `tf_dev_npc_crouch` |
| fork | `client/tf_npc_ground_draw.cpp` | D3 |
| fork | `client/tf_npc_selftest.cpp` | new groups (7.1.1); no existing check edited |
| fork | `TACTICAL_FORCE.md` | new section "Player-model NPCs and the zombie (P14r)": class tree, centred origin, animation layers, movement styles, melee rule and values, faction table, missions and names, keyvalues, settings and test commands, assets; P14o section: the feet depth and bone count note |
| hl | `scripts/import-dev-assets.bat` | 4.9 |
| hl | `content/tactical-force/tactical-force-cs.fgd` | 4.6 (CRLF) |
| hl | `game/primext` gitlink | `tf-base-92` |

No back-weapon data file and no `ground` row: the task adds no weapon (the zombie has none; `npc_dev_player` uses existing weapons).

## 7. Tests

### 7.1 Self-tests (test build only)

1. Client `tf_npc_selftest`, new groups:
   - `TestNpcPlayerTypes`: zombie row by code / classname (any case), model path, abilities `== 0x5F` with jump, swim, crouch, drop and
     without ladder, health 100, team -1, mission `kHunt`, run 250, walk 120, faction zombie, `holdsWeapon` false; devplayer row holds
     weapons; unknown / empty / null -> nullptr; `At` clamps; `CrouchSpeed( 250 ) ~ 83.25`, `SwimSpeed( 250 ) == 200`, NaN and
     negative -> 0. `tf_npc::TypeCount()` still 1 (the Black Ops table is untouched).
   - `TestNpcPlayerAnim`: `UpperSequence` for every action x stance with `knife`, `mp5`, `ak47`; null / empty ext, null out, buffer too
     small -> false and `""`; `ExtensionFor` for **every registry row** against the literal list (hk-usp, colt-python, glock17
     `onehanded`; m3, xm1014 `shotgun`; mp7 `mp5`; p90 `carbine`; famas-g2, aug-a2, ar-10, awp, dragunov `ak47`) and `nullptr` ->
     `knife`; this keeps the table in step with the weapons' `DefaultDeploy` extensions.
   - `TestNpcMelee`: `Choose` every branch: in 32 with both ready and roll 0.2 -> Secondary; roll 0.34 -> Primary; secondary not ready
     -> Primary; d 40 -> Primary even with roll 0; d 48 -> Primary, 48.01 -> None; primary not ready and roll fails -> None; neither
     ready -> None; NaN d -> None; NaN roll -> Primary at d 30. `SpecOf`: 15 / 48 / 0.4 and 65 / 32 / 1.1, None -> zeros.
     `Ready` at, before, NaN. `ReachDistance`: inside the box 0, along each axis, a corner (3D), NaN-free for a degenerate box.
     Rates: simulated 10 s of `Ready` + `nextAt += interval` gives 25 primaries and 9 or 10 secondaries.
   - `TestNpcFaction`: every cell of the 4.7 table through the Party overload; the 4-argument overload equals the Party one with
     faction 0 for the P14d cases.
   - `TestMissionNames`: zombie `Parse` of `idle`, `hunt`, `patrol` (= `kDefend`), `"hunt|patrol"`, `"4"`, `"defend"` (unknown name for
     the zombie table -> reported); `Format` of `kDefend` with the zombie table -> `"patrol"`, of `kPatrol` -> `"2"`, of
     `kHunt | kDefend` -> `"hunt|patrol"`; the default-table calls give exactly the P14f / P14q strings.
2. Server `tf_npc_server_selftest` (test build only; `PASS` / `FAIL` lines and a summary in the `tf_npc_selftest` format): the class
   tree (`CreateEntityByName( "npc_zombie" )` -> non-null `CBaseNpcPlayerZombie`, `CBaseNpcPlayer`, `CNpcBase`; `dynamic_cast` to
   `CNpcHuman` null; classname `npc_zombie`; removed without `DispatchSpawn`), `npc_blackops` still a `CNpcHuman`, plus compile-time
   `static_assert( std::is_base_of<CNpcBase, CBaseNpcPlayer>::value && !std::is_base_of<CNpcHuman, CBaseNpcPlayer>::value )`.

### 7.2 In-game evidence (test build; own worktree and dist; `evidence/`)

1. Animation (criterion 2): screenshots of a zombie running, walking (`tf_npc_patrol_run 0`, Defend wander), crouch-walking
   (`tf_dev_npc_crouch 1` and a de_dust2_cz crouch passage), jumping a jump link, each beside a player doing the same; upper body aiming
   up and down at the host on a ledge; a strike while running (legs in the run gait in the frame of the swing).
2. Weapon in hand (criterion 3): `tf_npc_spawn type=devplayer mp7` (and `awp`, `hk-usp`, `m3`): p_ model in hand, the class set, a
   `fire` with the muzzle flash (`tf_dev_muzzle_life` to hold it); no back weapon; a zombie shows nothing in its hands.
3. Movement (criterion 4): logs `TFNPC jump` / `drop` / `crouch` on de_dust2_cz; a hunter reaching a still host at 5 spots spread over
   the map (time and path lines); `TFNPC path` never contains a ladder link. Swim: on a dev map with water and a `.pwf` if one is in the
   dev install; otherwise document the gap and show the style switch with a debug teleport into water (`tf_npc_setpos` into any water
   volume) - flagged to the human.
4. Attacks (criterion 5): `TFNPC melee` lines on the host showing `dmg=15` and `dmg=65`, the intervals between strikes >= 0.4 / 1.1 s,
   the secondary share near one third over >= 30 decisions in reach.
5. Team (criterion 6): 4 zombies + 4 Black Ops: zombies never strike zombies (no `TFNPC melee` with a zombie target), Black Ops shoot
   zombies (`TFNPC shot ... hit=npc_zombie`), zombies strike Black Ops.
6. Missions (criterion 7): idle zombie reacting to the host, searching, walking back; a hunter reaching the host; a patroller inside its
   area (`tf_npc_show_mission 1` screenshot) chasing to the leash and walking back.
7. Obstacles (criterion 8): a breakable in the way (the P14g setup) -> `TFNPC break ... result=start` then `broken` or `gaveup` after 15 s.
8. Damage taken (criterion 9): head / chest / leg hits with their multipliers in `TFNPC` damage lines; pain and death sounds heard.
9. **Death on the floor** (criterion 10, project rule): side screenshots of zombies killed on flat ground, stairs, a ledge edge, a ramp
   and mid-jump, standing and crouched (`crouch_die`), with `TFNPC corpse settled` lines; corpse removed after `tf_npc_corpse_time`;
   no item dropped. **Plus the same Black Ops cases** (the feet-depth change touches the shared settle).
10. Not a bot (criterion 11): listen server with a second client and 4 zombies: scoreboard, player count, server browser show the two
    players; no join / leave lines; killing a zombie leaves the frag counts unchanged; zombies visible through the P13q culling.
11. Map entity (criterion 12): a dev copy of a map (not committed) or `ent_create`-style placement with keyvalues team / mission /
    health / patrol_radius / model; `model=models/npc/zombie/nothere.mdl` -> default model + one log line; FGD opened in a text check.
12. Regression: the P14q Black Ops scenario set with `tf_npc_test_zombies 0` (identical logs to P14q) and with zombies present.
13. Real build: clean x64; a map-placed zombie fights; `tf_npc_spawn` -> "Unknown command"; no `Host_Error`.

### 7.3 Existing tests that must change

**None.** `TestNpcTypes` (one row) holds because the zombie has its own table; `TestNpcTeam`, `TestMissionParse`, `TestIdleGoal`,
`TestNpcGroundDraw`, `TestNpcCorpseGrounded` and every P14q group are untouched (the pure functions they call keep their behaviour).

## 8. Developer handoff (binding)

- Separate worktree and dist; never `D:\big-projects\hl\dist\x64`; never kill a `xash3d.exe` you did not start; launch with
  `scripts\run.bat` (1600x900).
- Run `scripts\import-dev-assets.bat` into the worktree's dist only; commit no third-party file and no large screenshot.
- Order: (1) pure modules + self-tests; (2) the shared changes of 4.5 with a Black Ops death / grounding re-check; (3)
  `CBaseNpcPlayer` with `npc_dev_player` (animation and hull first: confirm on a screenshot that the model's feet touch the floor with
  the centred origin **before** anything else); (4) zombie melee, missions, sounds; (5) movement styles; (6) spawner, FGD, docs.
- Verify visual evidence against a reference (a player doing the same) side by side before reporting it as done.

## 9. Risks

- **Model origin assumption (D1).** If `zombie.mdl` is not centred, every height is off by 36 u. Check first (8, step 3); the design
  then needs only the hull constants to change.
- **Monster code with player layers.** `CBaseMonster` resets `pev->sequence` through `SetActivity`, `ResetSequenceInfo` and
  `TASK_*` that set activities; a missed path shows as the model snapping to `idle1` whole-body. The override (4.2) and a debug-2
  `TFNPC panim` line make it visible.
- **Jump / drop / swim on `MOVETYPE_STEP`.** Velocity-driven flight must hand back cleanly to the route after landing (route resync);
  a jump that falls short is a stuck link (re-plan). de_dust2_cz has no water: swim evidence may need another map (7.2.3).
- **Crouch hull and the nav probe — required, not optional (human, 2026-12-02: "since the model is player model, the npc could
  crouch like a bot").** A `CBaseNpcPlayer` crouches through crouch links exactly as a bot/player would: it ducks (duck hull) before
  a crouch link and stands up once the standing hull fits. `HullProbe` must use the duck hull for crouch links (and for a ducked NPC),
  a contained change in `tf_nav_world`, so crouch links are never reported stuck for a crouch-capable NPC. Evidence: a zombie
  crouch-walking through de_dust2_cz crouch passages with no `TFNPC stuck` on the crouch waypoints, plus a screenshot of it
  crouched mid-passage. The Black Ops stays foot-only and unchanged.
- **Shared settle change (D2)** affects the Black Ops if `massn.mdl` has fewer than 27 bones or `mins.z != 0` at death; re-run the
  Black Ops floor screenshots (7.2.9).
- **Stale `m_flGroundSpeed`.** Any `ResetSequenceInfo` (upper action) zeroes it; it is re-applied every think and in `PlayUpper`.
- **Sound / model rights.** Third-party, dev install only; the import script is the only path.

## 10. Done when

All self-tests pass (old groups unchanged, the new client groups and `tf_npc_server_selftest`); clean x64 builds of both kinds; the
evidence of 7.2 in `evidence/` with screenshots checked against a player reference; listen server with a second client and a
real-build smoke run without `Host_Error`; FGD and `TACTICAL_FORCE.md` updated; nothing third-party committed; fork PR merged and tagged
`tf-base-92`; hl PR (gitlink, script, FGD, evidence) merged.
