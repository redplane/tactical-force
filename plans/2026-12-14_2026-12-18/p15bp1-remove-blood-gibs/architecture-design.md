# P15bp.1: no blood and no gibs anywhere in the game: architecture design

- **Task:** P15bp.1 (`plans/2026-12-14_2026-12-18/p15bp1-remove-blood-gibs/`). Feature: F15bp.1 (not yet in `features.md`; the product-owner adds it, see section 11).
- **Depends on:** none open. Builds on done work: P14c-P14r (human NPCs, `CNpcBase::Killed`, corpse grounding and `m_iTfCorpse`), P15o phase B (`tf_corpse_support`), P15bm.1 (player body copies), P15as (melee flesh / wall kind), P15az.6 (a shield stop bleeds nothing).
- **Branches:** fork `tf/p15bp1-remove-blood-gibs` from `tf-base-251`; hl `features/p15bp1-remove-blood-gibs` (gitlink, plan, evidence). No engine, mainui or content change (section 3, D9).
- **Status: APPROVED (READY).** The human answered Q1-Q4 on 2026-12-16: all (a), the recommended answers the design was written for (section 10). No existing test must change.
- **Author:** architect agent, 2026-12-16. No production code.

## 1. Goal

One shared, hard-off rule (no setting) guarantees that nothing in Tactical Force draws blood or throws gibs, in single-player and multiplayer, for every entity type; a death that would gib becomes a normal death, so bodies still lie on the floor.

## 2. Where blood and gibs come from today (read at `tf-base-251`)

All gore is decided **server-side**; the client only draws what the server sends. The engine draws the `TE_BLOOD*` temp entities itself, but only when the game's server sends them, so stopping them at the server is enough (the engine is not touched).

### 2.1 Blood

| # | Path | Where | Reached by |
|---|---|---|---|
| B1 | `SpawnBlood` -> `UTIL_BloodDrips` -> `TE_BLOODSPRITE` (spray + drops, `sprites/bloodspray.spr`, `sprites/blood.spr`) | `server/weapons.cpp:161`, `server/util.cpp:1761` | every `TraceAttack`: `CBasePlayer` (`player.cpp:314`), `CNpcBase` (`npc/npc_base.cpp:165`), `CBaseMonster` (`combat.cpp:1387`), `CBaseEntity` (`combat.cpp:1319`), HL monsters (agrunt etc.), the knife (`tf_player_melee.cpp:140`), `monster_snark` death |
| B2 | `UTIL_BloodStream` -> `TE_BLOODSTREAM` | `util.cpp:1739` | `env_blood`, nihilanth |
| B3 | `UTIL_BloodDecalTrace` -> custom decal group `redblood` / `yellowblood` on world brushes | `util.cpp:1805` | `TraceBleed` (`combat.cpp:1567`, wall splats behind the victim), `MakeDamageBloodDecal` (`combat.cpp:1615`, corpses), gib bounce / sticky touch (`combat.cpp:743, 778`), `env_blood`, the HL cheat `CBloodSplat` (`player.cpp:3718`) |
| B4 | `UTIL_BloodStudioDecalTrace` -> studio decal `redblood` / `yellowblood` on a model | `util.cpp:1816` | `CBloodSplat` (`player.cpp:3717`) |
| B5 | **Wound decal on the hit body**: `DecalGunshot` on a player or monster -> `UTIL_StudioDecalTrace( DamageDecal( target, DMG_BULLET or DMG_CLUB ))`; `CBaseMonster::DamageDecal` returns `bodyhurt_red` / `bodyhurt_yellow` | `weapons.cpp:176-217`, `combat.cpp:583` | every bullet and knife hit on a body (`tf_bullets.cpp:95, 103, 136`, `tf_player_melee.cpp:130`). **This path does not check `UTIL_ShouldShowBlood`**: the violence cvars never turned it off. |

B1-B4 all pass through **`UTIL_ShouldShowBlood( color )`** (`util.cpp:1716`), which reads the engine cvars `violence_hblood` / `violence_ablood`. B5 bypasses it.

### 2.2 Gibs

| # | Path | Where | Reached by |
|---|---|---|---|
| G1 | Monster gib death: `Killed` -> `ShouldGibMonster( iGib )` (GIB_NORMAL and health < -30, or GIB_ALWAYS) -> `CallGibMonster` -> `GibMonster` (head gib + 4 random gibs, `common/bodysplat.wav`, the monster removed) **or, with the gib cvar 0, `FadeMonster` (the body fades out and is removed)** | `combat.cpp:533, 542, 305, 602-633` | `CBaseMonster::TakeDamage` (`combat.cpp:930`: DMG_ALWAYSGIB -> GIB_ALWAYS, else GIB_NORMAL unless DMG_NEVERGIB), `DeadTakeDamage` (`combat.cpp:1034`: blast / club / crush / fall on a corpse -> GIB_ALWAYS), `tf_bullets.cpp:100` (the legacy damage path: `damage > 16` -> DMG_ALWAYSGIB), `combat.cpp:1477` (HL `FireBullets`), env_physbox |
| G2 | Human NPC: `CNpcBase::Killed` asks `ShouldGibMonster` and skips its corpse set-up when gibbed (the HL code removes the NPC) | `npc/npc_base.cpp:197-214` | G1 |
| G3 | Player gib death: `CBasePlayer::Killed`: `( health < -40 && iGib != GIB_NEVER ) || iGib == GIB_ALWAYS` -> `GibMonster()` + `EF_NODRAW`, no death think, no body copy | `player.cpp:774-779` | any player death with that damage (falls, crush, the legacy bullet path, barnacle `DMG_ALWAYSGIB`, team change with the gib flag) |
| G4 | Direct gib spawns: `CGib::SpawnRandomGibs` / `SpawnHeadGib` / `SpawnStickyGibs` | `combat.cpp:83-255` | G1, barnacle (`monsters/barnacle.cpp:56, 233`), cheat impulse 102 (`player.cpp:3932`) |
| G5 | Map entities: `gibshooter` (human / alien gibs, gated by `violence_hgibs`), `env_shooter` (any model, so also a body-gib model) | `entities/gibshooter.cpp:128`, `entities/env_shooter.cpp:111` | maps |
| G6 | Precache: `models/hgibs.mdl`, `models/agibs.mdl` (and `models/germangibs.mdl` for German) | `world.cpp:765-770` | every map |
| G7 | Flesh breakables: `func_breakable` / `env_physbox` with material Flesh break into `models/fleshgibs.mdl` chunks (`TE_BREAKMODEL`) | `entities/func_break.cpp:292`, `entities/env_physbox.cpp:44` | maps (rare); see Q1 |

Not gore (unchanged): breakable debris of wood, glass, metal, computer, cinder, rock, ceiling; the apache / osprey / gargantua metal plate gibs (vehicle debris); `dirt_gibs` impact particles (`materials.def`, dirt on world surfaces); `TEXTURETYPE_PlaySound` flesh hit sounds; the shield spark; the HUD damage message (its `blood` field is a damage amount, no blood is drawn); the map reset's removal of class `gib` (`tf_map_reset_rules::IsDebrisClass`, still needed for debris).

### 2.3 Client

The client creates no blood of its own (no blood in `client/events`, no blood particles in `gfx/particles/effects.txt`). It draws what arrives: `TE_BLOOD*` (engine), the `CustomDecal` message (`hud_msg.cpp:403` -> `CreateDecal`, `client/render/gl_decals.cpp:936`), the `StudioDecal` message (`hud_msg.cpp:427` -> `StudioDecalShoot`, `client/render/gl_studiodecal_new.cpp:1352`), restored decals of a save (`MSG_INIT`), and the gib entities. The decal groups live in `game_dir/gfx/decals/decalinfo.txt` (`redblood` / `yellowblood` share one group, plus `bodyhurt_red`, `bodyhurt_yellow`).

## 3. Decisions

| # | Point | Decision |
|---|---|---|
| D1 | One rule | New pure module **`game_shared/tf_gore.{h,cpp}`** (compiled into client and server by the existing GLOBs): `constexpr bool kBlood = false; constexpr bool kGibs = false;` (decided by the human 2026-12-16; Q4 a: hard-off), with `ShowBlood`, `AllowGib`, `IsBloodDecal`, `IsGoreModel`. **No cvar, and the `violence_*` engine cvars are no longer read** anywhere in the game code. Every choke point below asks this module, so a new NPC, monster or weapon that calls the stock helpers cannot bring gore back, and a self-test pins it. |
| D2 | Blood, server (B1-B4) | `UTIL_ShouldShowBlood` returns `tf_gore::ShowBlood( color != DONT_BLEED )` (always false). B1-B4 already return early on it, so every `SpawnBlood`, `TraceBleed`, `MakeDamageBloodDecal`, `env_blood`, gib touch and `CBloodSplat` sends nothing. `UTIL_BloodDrips`, `UTIL_BloodStream`, `UTIL_BloodDecalTrace`, `UTIL_BloodStudioDecalTrace` count the refusal (D8). **`BloodColor()` and `m_bloodColor` are not changed**: game logic reads them (the knife's Flesh / Wall kind and its sounds, `tf_player_melee.cpp:111`; `TraceAttack`'s DONT_BLEED tests; gib stink), so the colour stays and only the drawing goes. |
| D3 | Wound decals (B5) | `DecalGunshot`'s player / monster branch places **no decal on a body** (Q2 a, human 2026-12-16): it returns after counting `BodyDecal`. `CBaseMonster::DamageDecal` never returns `bodyhurt_*` (returns `"shot"`, kept only for a caller outside `DecalGunshot`). |
| D4 | Gib deaths become normal deaths (G1, G2) | `CBaseMonster::ShouldGibMonster` returns `tf_gore::AllowGib()` && the stock test, i.e. always FALSE. So `Killed` takes its normal branch (`BecomeDead`, the death animation, the corpse), `CallGibMonster` (and its `FadeMonster` body removal) is never entered, `CNpcBase::Killed` sees `gibbed == false` and arms its corpse timer and grounding as for any death, and a later `DeadTakeDamage` GIB_ALWAYS on a corpse does nothing (the `HasMemory( bits_MEMORY_KILLED )` branch). When the stock test would have gibbed, one `TFGORE gib refused` line is logged (D8). This is why "a death that would gib" lies on the floor: it goes through the same `BecomeDead` / `SettleCorpse` / `m_iTfCorpse` path the NPC death rule already covers; no new corpse code. |
| D5 | Player gib death (G3) | `CBasePlayer::Killed`'s gib branch is guarded by `tf_gore::AllowGib()`: the player always runs `DeathSound`, `tf_corpse_support::Reset` and `PlayerDeathThink`, so in MP his body is copied to the body queue (P15bm.1 timing applies) and in SP the death view is the normal one. Logged as D4. |
| D6 | Direct gib spawns (G4, G5) | `CGib::SpawnRandomGibs`, `SpawnHeadGib`, `SpawnStickyGibs` return at once when `!AllowGib()` (barnacle, impulse 102, any future caller). Backstop in **`CGib::Spawn( model )`**: a model for which `tf_gore::IsGoreModel` is true is refused before `SET_MODEL` (the entity gets `FL_KILLME`, no model; the refusal is counted), so even a new caller that spawns `CGib` with a body-gib model shows nothing and cannot hit an unprecached model. `CGibShooter::CreateGib` returns NULL (replaces its `violence_hgibs` test) and `CGibShooter::Precache` precaches nothing; `CEnvShooter::CreateGib` returns NULL and `CEnvShooter::Precache` skips the model when `IsGoreModel( GetModel() )` (other env_shooter models, e.g. glass or rocks, are unchanged). `monster_snark` keeps working: it already removes itself before calling `Killed( GIB_ALWAYS )`. |
| D7 | Precache (G6) | Stop precaching `models/hgibs.mdl`, `models/agibs.mdl`, `models/germangibs.mdl` (`world.cpp`) and `sprites/blood.spr`, `sprites/bloodspray.spr` (`weapons.cpp:447-448`; the two indices stay 0 and are never read after the D2 early return). The client therefore never loads a gib model or a blood sprite, which the client self-test checks (section 6). `common/bodysplat.wav` stays precached (a sound; it is only played by the gib code, which never runs; removing it risks a stock monster still emitting it). |
| D8 | Logging and counters | Real game and test build: `TFGORE rule blood=off gibs=off` once per map (`CWorld::Precache`); `TFGORE gib refused ent=<idx> class=<classname> igib=<0..2> health=<h> -> corpse` whenever the stock HL rule would have gibbed (D4, D5), and `TFGORE gib refused ... why=<spawn|shooter|model>` for D6. Blood refusals are not logged (one per bullet would flood the log); they are counted. Counters (`tf_gore::NoteRefused( Kind )`, `Refused( Kind )`, `ResetCounters()`) are compiled only in the test build (`#ifdef TF_DEV_TESTS` in the .cpp; the calls are no-ops in the real game). |
| D9 | Client backstop | `CreateDecal` (both overloads, `gl_decals.cpp:936, 1120`) and `StudioDecalShoot` (both overloads, `gl_studiodecal_new.cpp:1275, 1352`) return at once when `tf_gore::IsBloodDecal( name )` (counted as `ClientDecal` in the test build). This covers a decal from an older server, a blood decal restored from an old save game (`MSG_INIT`), and the `pastedecal` dev command. `decalinfo.txt` is **not** edited (removing the groups would only turn the refusals into "group does not exist" warnings; the code guard is the single source). The engine's `TE_BLOOD*` drawing cannot be blocked client-side without the engine; it is not needed because the server never sends it (D2), and the server test checks the sent count is 0. |
| D10 | Flesh breakables (G7) | Decided (Q1 a, human 2026-12-16): a Flesh breakable breaks with its sound and **no chunks** (`IsGoreModel` lists `models/fleshgibs.mdl`; `CBreakable::Precache` / `env_physbox` skip it and their break code sends no `TE_BREAKMODEL` when the chunk model is a gore model). |
| D11 | SP / MP | Every choke point is in code shared by both rules classes (`util.cpp`, `combat.cpp`, `weapons.cpp`, `player.cpp`, `npc_base.cpp`, entities, client renderer); nothing reads `IsMultiplayer()`. The one stock MP difference (`UTIL_BloodDrips` doubling the amount in MP) becomes dead code. Tests and evidence cover both (section 6). |

## 4. Contract

| Where | Contract |
|---|---|
| `game_shared/tf_gore.h` (new) | `namespace tf_gore {` <br>`constexpr bool kBlood = false;	// P15bp.1 (human 2026-12-16): no blood effect anywhere, no setting` <br>`constexpr bool kGibs = false;	// P15bp.1: no gibs; a death that would gib is a normal death and leaves a corpse` <br>`constexpr int kGibNormal = 0, kGibNever = 1, kGibAlways = 2;	// = GIB_NORMAL / GIB_NEVER / GIB_ALWAYS (cbase.h), static_assert in combat.cpp` <br>`bool ShowBlood( bool bleeds );	// kBlood && bleeds (always false)` <br>`bool AllowGib( void );	// kGibs (always false)` <br>`bool StockWouldGib( int iGib, float health, float gibHealth );	// the Half-Life rule: (iGib == kGibNormal && health < gibHealth) or iGib == kGibAlways; NaN health -> false. Used for the log line and the tests only` <br>`bool IsBloodDecal( const char *name );	// redblood, yellowblood, bodyhurt_red, bodyhurt_yellow (also as "group@entry"), the engine names {blood1-{blood6 / {yblood1-{yblood6 (with or without "{"); case-insensitive; NULL / "" -> false` <br>`bool IsGoreModel( const char *path );	// models/hgibs.mdl, agibs.mdl, germangibs.mdl, germanygibs.mdl, stickygib.mdl, fleshgibs.mdl (Q1 a), sprites/blood.spr, sprites/bloodspray.spr; case-insensitive, '\\' == '/'; NULL / "" -> false` <br>`int GoreModelCount( void ); const char *GoreModelAt( int i );	// the list, for the client precache check` <br>`enum class Kind : unsigned char { BloodSprite, BloodStream, BloodDecal, BloodStudioDecal, BodyDecal, GibDeath, GibSpawn, GibShooter, ClientDecal, Count };` <br>`const char *KindName( Kind k );	// "?" out of range` <br>`void NoteRefused( Kind k ); int Refused( Kind k ); void ResetCounters( void );	// test build only (no-op / 0 in the real game)` <br>`}` |
| `server/util.cpp` | `UTIL_ShouldShowBlood( int color )` -> `return tf_gore::ShowBlood( color != DONT_BLEED );` (no cvar read); the four `UTIL_Blood*` functions call `tf_gore::NoteRefused( Kind::... )` on their early return |
| `server/weapons.cpp` | `DecalGunshot`: player / monster branch -> `tf_gore::NoteRefused( Kind::BodyDecal ); return;` (Q2 a); `W_Precache`: drop the two blood sprite precaches |
| `server/combat.cpp` | `ShouldGibMonster` as D4 (logs `TFGORE gib refused` when `StockWouldGib`); `CBaseMonster::DamageDecal` never returns `bodyhurt_*`; `CGib::SpawnRandomGibs / SpawnHeadGib / SpawnStickyGibs` early return; `CGib::Spawn` backstop (D6); `GibMonster` base: no gibs, no sound when `!AllowGib()` (only reachable by an override calling the base) |
| `server/player.cpp` | `Killed`: the gib branch requires `tf_gore::AllowGib()`; log as D5. Impulse 102 and `CBloodSplat` need no change (covered by D6 / D2) |
| `server/world.cpp` | drop the gib model precaches; log `TFGORE rule blood=off gibs=off` |
| `server/npc/npc_base.cpp` | no logic change (the `gibbed` flag is now always false); comment updated |
| `server/entities/gibshooter.cpp`, `env_shooter.cpp` | D6; `func_break.cpp`, `env_physbox.cpp`: D10 |
| `client/render/gl_decals.cpp`, `gl_studiodecal_new.cpp` | D9 guard at the top of each overload |
| `TACTICAL_FORCE.md` | new section "No blood, no gibs (P15bp.1)": the rule, the choke points, "a new NPC / weapon / entity uses the stock helpers and gets no gore; never add a blood or gib effect or a setting for one" |

## 5. Database / API / environment

None. No new cvar, no network message (one fewer kind of message is sent), no content file change.

## 6. Tests (test build)

### 6.1 New

| Test (file) | Covers |
|---|---|
| `tf_gore_selftest` (new `client/tf_gore_selftest.cpp`, registered in `client/hud.cpp` next to `TF_Corpse_RegisterSelfTest`) | **Pure:** `kBlood == false`, `kGibs == false`; `ShowBlood( true )` and `( false )` false; `AllowGib()` false; `StockWouldGib`: normal at -31 / -30 / -29 with gibHealth -30 (true / false / false), never at -1000 false, always at 100 true, an unknown iGib 7 false, NaN false; `IsBloodDecal`: each of the 4 group names, `redblood@blood1`, `{blood3`, `yblood6`, upper case `REDBLOOD` true; `shot`, `shot_glass`, `bodyhurt` (no colour), `blood` alone, NULL, "" false; `IsGoreModel`: each listed path, `MODELS\HGIBS.MDL` true; `models/woodgibs.mdl`, `models/metalplategibs.mdl`, `models/glassgibs.mdl`, a weapon p_ model, NULL, "" false; `KindName` of each kind and of `Count` ("?"). **Loaded map:** no `GoreModelAt( i )` is in the client's model list (as `TestGroundPrecache` walks it); a client `CreateDecal( ..., "redblood", ... )` and `StudioDecalShoot( ..., "bodyhurt_red", ... )` add no decal (decal count unchanged, `Refused( ClientDecal )` + 2) while `"shot"` on the world adds one (the guard is not a blanket refusal). |
| `tf_test_gore` (new server command, `server/tf_gore_test.cpp`, registered in `game.cpp` next to `TF_Corpse_RegisterTest`; prints `TFGORETEST PASS|FAIL <what>` and a summary) | Works in SP and MP. `ResetCounters`, count the `gib` entities. **Blood:** `UTIL_ShouldShowBlood` false for red, yellow, DONT_BLEED with `violence_hblood` / `violence_ablood` / `violence_hgibs` / `violence_agibs` set to 1 by the test (restored after); a bullet `TraceAttack` + `ApplyMultiDamage` on an NPC (and in MP on a bot) and a knife `TraceBleed` -> `Refused( BloodSprite )` and `Refused( BloodDecal )` > 0, and a `DecalGunshot` on the body -> `Refused( BodyDecal )` > 0 (the counters are the "sent nothing" proof: every send is after the guard). **NPC gib death:** spawn one NPC (`npc_blackops`, and `npc_zombie`) in front of player 1, `TakeDamage( 500, DMG_BULLET | DMG_ALWAYSGIB )` -> `deadflag != DEAD_NO`, not `FL_KILLME`, not `EF_NODRAW`, `m_iTfCorpse == 1`, model set, `Refused( GibDeath )` + 1, no new `gib` entity; then `TakeDamage( 500, DMG_BLAST )` on the corpse -> still there, no `gib`. **Player gib death (MP, a bot):** `TakeDamage( 500, DMG_ALWAYSGIB )` -> not `EF_NODRAW`, the death think is `PlayerDeathThink`, `Refused( GibDeath )` + 1; `tf_test_gore check` about 3 s later: the bot's body copy exists in the body queue (or, in TDM / FFA, was hidden by P15bm.1 only after 5 s). **Spawns:** `CGib::SpawnRandomGibs( pev, 4, 1 )`, `SpawnHeadGib`, `SpawnStickyGibs` -> no new `gib`, `Refused( GibSpawn )` > 0; a `gibshooter` created by the test fires -> no `gib`. **Corpse on the floor:** after `check`, the NPC corpse's bottom is within 2 u of the floor traced under it (the NPC death rule). |

### 6.2 Existing tests that must change

None. Checked: `tf_bomb_selftest` "map reset: gibs and grenades are debris" (unchanged; class `gib` is still debris), `tf_npc_spawner` `KillAll` (already non-gib damage), every `Killed( ..., GIB_NEVER )` test caller, `tf_melee_selftest` / `tf_test_melee` (the Flesh / Wall kind still reads `BloodColor()`, D2), `tf_shield` tests (the shield stop already bled nothing). The full self-test suites (`tf_weapons_selftest`, `tf_npc_selftest`, `tf_melee_selftest`, `tf_mode_selftest`, `tf_corpse_selftest`, `tf_test_corpse`, `tf_test_melee`, `tf_test_shield`) must stay green. If the developer finds one that changes, stop and report.

### 6.3 Evidence (test build, worktree `dist`, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, `TF_EXPECT_KIND=test`)

1. **SP**, a map with waypoints (as in the P14 NPC evidence): `tf_npc_spawn 1 mp7`; the player (with `tf_test_give` of a rifle) shoots the NPC in front of a light wall: screenshots during the hits (no spray, no wall or floor splat, no mark on the body) and after the kill (corpse on the floor, side view, no blood pool or gib). Then `tf_test_gore` and `tf_gore_selftest`: 0 failures; the log has `TFGORE rule blood=off gibs=off` and the `TFGORE gib refused ... -> corpse` lines of the test's gib deaths; side screenshot of the gib-damage corpse on the floor. Knife slash on a second NPC: no blood, flesh sound in the log as today.
2. **MP** listen server, `+maxplayers 4`, `tf_mode classic`, bots (`tf_bot_add`) and one NPC: shoot a bot and the NPC near a wall; screenshots of the hits and of the bot's body after the kill (no blood, no gibs, body on the floor); an HE grenade on a bot and on the NPC corpse (no gibs, the corpse stays); `tf_test_gore` + `check`, `tf_gore_selftest`: 0 failures. A second client (if available, as in earlier MP evidence) sees no blood either; otherwise noted as not done.
3. A grep of both logs: no `TE_BLOOD` sender reached (`Refused` counters printed by `tf_test_gore`), no `Host_Error`, no "no precache" error.
4. **Real build** smoke run: SP (shoot and kill an NPC) and MP with bots (kill a bot), no `Host_Error`, a screenshot of each kill.

## 7. Files to create / change

Fork: **new** `game_shared/tf_gore.h`, `game_shared/tf_gore.cpp`, `client/tf_gore_selftest.cpp`, `server/tf_gore_test.cpp`; **changed** `server/util.cpp`, `server/weapons.cpp`, `server/combat.cpp`, `server/player.cpp`, `server/world.cpp`, `server/npc/npc_base.cpp` (comment), `server/entities/gibshooter.cpp`, `server/entities/env_shooter.cpp`, `server/entities/func_break.cpp`, `server/entities/env_physbox.cpp` (Q1 a), `server/game.cpp` (register), `client/hud.cpp` (register), `client/render/gl_decals.cpp`, `client/render/gl_studiodecal_new.cpp`, `TACTICAL_FORCE.md`. The CMake GLOBs pick up the new `.cpp` files. hl: the gitlink bump (`tf-base-252`), this plan, `implementation-plan.md`, `evidence/`. No FGD, data file, content or engine change.

## 8. Done when

No blood and no gibs in SP and MP for players, bots, human NPCs, zombies and HL monsters, whatever the damage and whatever the `violence_*` cvars; a would-be gib death leaves a normal corpse on the floor; `tf_gore_selftest` and `tf_test_gore` pass and the existing suites stay green; test and real x64 builds succeed; evidence (section 6.3) in `evidence/`.

## 9. Risks, noted

- **R1 unprecached model.** Dropping the gib precaches (D7) would `Host_Error` if anything still set a gib model. Mitigated by the `CGib::Spawn` backstop before `SET_MODEL` (D6), the shooter precache skips, and the smoke runs; a grep for every gib model path is part of the implementation (section 2.2 lists all found).
- **R2 stock HL monsters.** They are compiled and can appear with `mp_allowmonsters` / SP maps. Their overrides (`hgrunt`, `controller`, `apache`, `nihilanth`, `CBaseTurret` `GibMonster`) are only called from `CallGibMonster`, which is no longer reached; apache / osprey / gargantua metal debris is vehicle debris and stays. A monster that used to vanish by gibbing now leaves a corpse (the intended fallback).
- **R3 old save games.** A save made before this change may hold blood decals; the client guard (D9) drops them on restore.

## 10. Decisions of the human (2026-12-16, relayed by the coordinator)

| # | Question | Decision |
|---|---|---|
| Q1 | Flesh-material breakables (`func_breakable` / `env_physbox` "Flesh") break into flesh chunks (`fleshgibs.mdl`) | **(a)** gore: they break with the sound and no chunks (D10) |
| Q2 | What replaces the red wound decal on a hit body | **(a)** nothing: no mark on bodies at all (D3) |
| Q3 | Non-blood hit feedback (impact decals, sparks and dust on walls, the shield spark, flesh hit and pain sounds, the knife's flesh sound, the HUD damage direction indicator) | **(a)** keep all |
| Q4 | A setting to turn blood back on | **(a)** hard-off, no setting; the `violence_*` engine cvars are ignored (D1) |

## 11. Notes for the product-owner

`description.txt` was written by the architect from the human's request (no product-owner draft existed); please review and own it, and add F15bp.1 and its row to `features.md` (build order: one task, Must, no dependency).
