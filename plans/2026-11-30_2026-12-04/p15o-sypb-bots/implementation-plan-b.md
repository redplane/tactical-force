# P15o phase B: perception and combat, with the thin-ledge corpse fix. Implementation plan

- **Task:** P15o phase B (design `architecture-design.md` sections 5, 6.2, 6.6, 10, 13) plus the thin-ledge corpse fix and the A4 ladder / jump evidence (human, 2026-12-03, "ok do it").
- **Status:** approved by the human 2026-12-03 (D-B1 to D-B5, D-B7 defaults; D-B6: no ladder map named, the jump and crouch links are shown and ladders are stated as not covered). Implemented; see Results at the end.
- **Author:** developer agent, 2026-12-03. Code read at fork `tf-base-127`, hl `main` after PR #149.
- **Branches:** fork `tf/p15o-b-bot-combat` from `tf-base-127` -> PR into `master` -> tag `tf-base-128`; hl `features/p15o-b-bot-combat` (bumps `game/primext`, adds the evidence). Fork commits carry `Ported-from: CCNHsK-Dev/SyPB@4c364fb <file>`.
- **Work place:** the same worktree `D:\big-projects\hl-wt-p15k` with its own dist (never the user's `dist\x64`, never kill the user's game). The SyPB clone (read-only, scratchpad) is the porting reference. Evidence screenshots stay outside the repo (`shots/p15o-b/`), log excerpts are committed.
- **Bots are multiplayer only** (human decision, phase A): every B behaviour is under `CHalfLifeMultiplay`; single-player still refuses bots, and the A2 refusal check is repeated.

## 1. Scope

**Part 1: thin-ledge corpse fix (players and bots, also NPCs through the same helper).** Shot0066 (bot killed at (314 1802 134), yaw -30) shows a dead body resting on a narrow decorative strip high on a wall: it reads as hanging. Cause (read in `CBasePlayer::Killed`, `MOVETYPE_TOSS`): the dead player is a TOSS box; the engine's box hull rests on any brush it overlaps, so a strip a few units wide supports a box whose centre is up to half a hull away from it, while the lying model is much longer than the strip. The NPC death code (P14o / P14r: `tf_npc::CorpseFallStep`, `CorpseRestMove`, `CNpcBase::BodyRestClearance`) grounds the body under its own position, but only vertically under the origin; it does not test whether the support is wide enough, and it is not used for players at all.

**Part 2: phase B proper.** Perception (the knowledge contract, design 5), the task stack (6.2), combat and difficulty (6.6), weapon choice and pickup, the settings moved from A (`tf_bot_pickup_weapons`, `tf_bot_fov`, `tf_bot_trace_budget`), the `TakeDamage` hook. After B a bot sees, remembers, hunts, aims, fires the real weapon and respects friendly fire; classic and bomb-defuse both fight (bomb-defuse bots still do no mission task: plant, defuse, guard, search, fetch are phase C).

**Part 3: A4 gap.** A screenshot or log of a bot taking a ladder link and a jump link.

## 2. Part 1: the corpse fix

### 2.1 Rule

A dead body (player, bot, bodyque copy) must end up resting on a support wide enough for its lying footprint: a body whose lying footprint is mostly over air (a narrow ledge, rail, wall trim) slides or falls to the floor below; a real flat surface (crate top, stair landing, floor) is left alone. Standing and crouched alike (the footprint is the lying model's, independent of the stance at death).

### 2.2 Pure part (both DLLs, `game_shared/npc/tf_npc_corpse.h` extended, so NPCs and players share the constants)

- `kCorpseFootLen` (32 u half length along the body axis), `kCorpseFootHalfWidth` (10 u), `kCorpseSupportTol` (6 u: a sample counts as supported when the floor under it is within this of the body's rest height), `kCorpseMinSupported` (5 of 7 samples, and the centre sample).
- `int CorpseSupportCount( const float *floorZ, int n, float restZ )` and `bool CorpseSupported( const float *floorZ, int n, float restZ )`: the 7 samples are 5 along the axis (-32, -16, 0, 16, 32) plus 2 across (+-10); an unreadable sample (`>= 9000`, NaN) counts as unsupported.
- `bool CorpseSlideDir( const float *floorZ, const float *offX, const float *offY, int n, float restZ, float &dx, float &dy )`: the horizontal direction toward the unsupported samples (the way the body overhangs), unit length; false when it is supported or the direction is degenerate (all samples unsupported: straight fall).
- `float CorpseSlideStep( float speed, float dt )` reuses `kCorpseFallAccel`; the fall itself reuses `CorpseFallStep` and `CorpseRestMove`.

### 2.3 Server part (new `server/tf_corpse_support.{h,cpp}`, shared by the player and NPC code)

- `bool tf_corpse_support::Check( CBaseEntity *body, Result &out )`: the 7 samples are world traces straight down from the body's axis points (axis = the body's yaw), floor heights read with `ignore_monsters`; `restZ` is the lowest bone-based rest height already computed for NPCs (`BodyRestClearance`, moved here as a free function taking the entity and the bone count; `CNpcBase::BodyRestClearance` calls it, behaviour unchanged).
- `void tf_corpse_support::Settle( CBaseEntity *body )`: called when the body has stopped (`FL_ONGROUND`, velocity < 5): `Check`; when unsupported, give the body a horizontal velocity of 140 u/s along `CorpseSlideDir` (or nothing for a straight fall) and clear `FL_ONGROUND`, so the engine's `MOVETYPE_TOSS` carries it off the edge; re-check on each stop, at most 8 times; if it is still unsupported after 2 s, move it straight down onto the floor found by a trace from the side with the lowest floor using `CorpseFallStep` (the NPC failsafe), so it can never stay on the strip. One log line per body: `TFCORPSE slide ent=<n> supported=<k>/7 dir=(x y) tries=<m>` and `TFCORPSE settled ent=<n> supported=7/7 gap=<g>`.
- **Hooks:** `CBasePlayer::PlayerDeathThink` (the dying body, once `DEAD_DEAD` and on the ground, before it becomes respawnable) and `CopyToBodyQue` (the copy is checked once on creation, so a body that settled before the check is covered); `CNpcBase` corpse settle calls the same `Settle` after its existing final settle (decision D-B2: NPCs get the thin-ledge rule too, their self-test must stay green).
- No change to the dying animation, the corpse timer, weapon drop, or gibbing (gibbed players have no body).

### 2.4 Tests (self-test `tf_corpse_selftest`, client file `client/tf_corpse_selftest.cpp`, test build) and evidence

| Test | Cases |
|---|---|
| `TestCorpseSupport` | 7 supported samples -> supported; centre only -> not; 4 of 7 -> not, 5 of 7 with the centre -> supported; 5 of 7 without the centre -> not; tolerance edge (6.0 / 6.1 u); NaN and 9999 samples unsupported; n != 7 and null -> false. |
| `TestCorpseSlideDir` | a one-sided overhang gives the unit direction toward the air side (4 axes + a diagonal); all unsupported -> false; supported -> false; zero-length -> false; the direction is unit length. |
| `TestCorpseSlideStep` | speed grows with `kCorpseFallAccel`, dt <= 0 and NaN -> 0. |
| NPC | `tf_npc_selftest` unchanged and green (the NPC corpse numbers do not change). |

Evidence runs (test build, `de_dust2_cz`, `tf_mode classic`, `maxplayers 4`; **true side views**: a new test-build command `tf_dev_corpse_cam <bot|client#> [dist]` puts the host beside the body, perpendicular to its axis, at body height, pitch 0, looking at it; a stand-in for the first-person shots of A5):

1. **Thin ledge** (the old shot0066 spot, bot at (314 1802 134) yaw -30, killed): before the fix (tag `tf-base-127` build) and after: the body ends on the floor below. A second thin trim (a different wall strip found with `tf_dev_bot_spots`) with a crouched bot.
2. **Crate top** (a wide flat support): the body stays on the crate (fixture position taken from the previous cases 5).
3. **Stairs**, **mid-air** (placed 100 u up, killed in the air), **flat** standing and crouched: unchanged.
4. **Human player**: the host is placed on the thin ledge (`tf_dev_setpos`), killed (`tf_dev_kill 1`), respawned (fire), then the camera command shows the bodyque copy: on the floor below. The host standing and crouched (`+duck` held while killed).
5. **NPC regression**: the existing NPC corpse cases (`tf_npc_*` camera commands) still end on the floor, and a thin-ledge NPC case from the same fixture.
6. **Black boxes in shot0066**: reproduce the same camera with no bot, no corpse and no fix on the `tf-base-127` build (and the stock `tf-base-126` dist if needed), and read the engine log for GL / renderer errors; the report says whether it is an existing renderer / map issue (the black rectangles also appear on the stairs shot of the first A5 run, which had no ledge case, so I expect "existing", but this is stated only after the run).

## 3. Part 2: phase B changes (fork)

### 3.1 New pure modules (`game_shared/bot/`, both DLLs; design 12 contract)

| File | Content |
|---|---|
| `tf_bot_types.h` (extended) | `KnowSource`, `BombKind`, `Vec3` alias, `Phase`, `MissionFacts` (declared for C, unused). |
| `tf_bot_knowledge.{h,cpp}` | `Memory` (16 entries; `Note`, `Age`, `CanAimAt`, `LastKnown`, `Best`, `NoteBomb`, `BombPos`, `Count`): `Seen` -> `LastSeen` after `reaction`; forgetting 8 s, `Hit` 3 s, `Heard` 5 s; `CanAimAt` true only for a `Seen` entry of this tick first seen at least `reaction` seconds ago; the bomb entry stores no position when `allowed` is false. |
| `tf_bot_tasks.{h,cpp}` | `TaskStack`: `Push` (replaces the same id), `Complete`, `Remove`, `Current` (Normal when empty), `DefaultDesire` (design 6.2: EscapeFromBomb 100, DefuseBomb 95, PlantBomb 89, FightEnemy 85 (90 when hit in the last second), SeekCover 75, HuntEnemy 60, PickupItem 50, Camp 40, MoveToPosition 30, Normal 10, Pause 5), `canContinue` resume. |
| `tf_bot_combat.{h,cpp}` | `PickTarget` (distance, facing me, shooting, carries C4 / defusing x2), `DecideFire` (can-aim, cone, friend in line, frozen, semi release, burst, scoped zoom above 800 u, tap above 1000 u against `tapAccuracy`), `RateWeapon( class, dist, difficulty, personality )`, `ShouldPickUp` (design 6.6 order), `AimError` (wraps `tf_npc_aim::CurrentAccuracy` and `Deviate`, the bot error added on top of the weapon cone and the sustained-fire rule, never instead). |

### 3.2 New server modules (`server/bot/`)

| File | Content |
|---|---|
| `tf_bot_perception.{h,cpp}` | **The only code that reads other entities.** `Update( CTfBot &, now )` at 10 Hz per bot, staggered: `Seen` (view cone `tf_bot_fov` + clear eye-to-head / chest / origin trace; candidates gathered with a sphere around the bot and admitted only through the cone and trace gate; `FL_NOTARGET`, dead, same-team skipped; NPCs whose `IRelationship` is hostile), `Radar` (`TFRadar_IsSpottedBy` over the team; classic mode has no teams so nothing), `Heard` (`CSoundEnt` combat and player sounds that reach the bot, difficulty hearing scale, position error +-10 % of the distance), `Hit` (from the `TakeDamage` hook), `Sees( viewer, target )`, item finding (weapons and armoury weapons in view within 600 u). Trace budget `tf_bot_trace_budget` shared per second. |
| `tf_bot_brain.{h,cpp}` | Runs the task stack at 10 Hz: `Normal` (the phase-A roam), `Pause`, `PickupItem`, `FightEnemy`, `HuntEnemy` (last known position, never aims at it unseen), `SeekCover` (health < 30 with an enemy seen: nearest node out of its line, SyPB `FindCoverWaypoint` selection), weapon choice (`RateWeapon`, `SelectItem`), reload when no enemy is known and clip < 1/3 (the empty magazine stays P15k's bot policy), the look target, the aim point (chest, head with `headshot %`), the trigger (`DecideFire`), friendly fire (`IsFriendInLineOfFire`: 16 u capsule trace along the aim, also with `mp_friendlyfire 1`), the tap rule (accuracy read from the weapon context, the value the crosshair uses: an accessor is added to `CBaseWeaponContext` only if none exists, no behaviour change), Semi release between rounds, Burst one press, zoom. |
| `tf_bot.{h,cpp}` (extended) | holds `Memory`, `TaskStack`, the wanted weapon and the look target; `Frame` calls perception and brain, then the existing nav. |
| `tf_bot_actuator.{h,cpp}` (new, planned in A, built now) | the user command assembly moves here from `CTfBot::Send`; adds attack / attack2 / reload / use buttons and the weapon select through `CBasePlayer::SelectItem` (the same function a client command uses). |
| `tf_bot_manager.cpp` | the three cvars (`tf_bot_pickup_weapons` 1, `tf_bot_fov` 100 clamped 60..140, `tf_bot_trace_budget` 600); test build: `tf_bot_debug 2` draws knowledge boxes by source, `tf_dev_bot_knows <bot>` (dumps the world view: every entry with its source), `tf_test_bot_vision` (the scripted check of run B1), `tf_dev_bot_order <bot> clear|hunt|camp` additions. |

### 3.3 Hooks and settings

- `server/player.cpp` `CBasePlayer::TakeDamage`: for a fake client `tf_bot_manager::OnDamaged( this, inflictor, attacker )` (the `Hit` source: the inflictor origin, the same one the `Damage` message carries). Nothing else changes there.
- Settings: `tf_bot_pickup_weapons`, `tf_bot_fov`, `tf_bot_trace_budget` (both builds). Logs: `TFBOT task slot= task= goal=` (`at_aiconsole`), `TFBOT bombknow` is C.
- No new user message, no delta, no save change, no engine change. SP: refused as in A.

### 3.4 Files

Fork: `game_shared/bot/tf_bot_types.h`, `tf_bot_knowledge.{h,cpp}`, `tf_bot_tasks.{h,cpp}`, `tf_bot_combat.{h,cpp}`; `game_shared/npc/tf_npc_corpse.h`; `server/tf_corpse_support.{h,cpp}`; `server/bot/tf_bot_perception.{h,cpp}`, `tf_bot_brain.{h,cpp}`, `tf_bot_actuator.{h,cpp}`, `tf_bot.{h,cpp}`, `tf_bot_manager.cpp`; `server/player.cpp` (corpse hook, `TakeDamage` hook); `server/world.cpp` (`CopyToBodyQue` hook); `server/npc/npc_base.cpp` (calls the shared helper); `client/tf_bot_selftest.cpp` (grows), `client/tf_corpse_selftest.cpp` (new), `client/CMakeLists.txt`, `client/hud.cpp`; `server/CMakeLists.txt` (glob already covers `bot/`; the new `tf_corpse_support.cpp` is added); `TACTICAL_FORCE.md` (the Bots section grows, a "Corpse support (P15o-B)" paragraph).
hl: `game/primext` gitlink, `content/tactical-force` untouched (no weapon, no entity: no FGD change), `implementation-plan-b.md`, the evidence excerpts and run configs, the sprint `architecture.md` row.

## 4. Test cases

### 4.1 `tf_bot_selftest` additions (every branch of the pure modules)

| Test | Cases |
|---|---|
| `TestBotKnowledge` | each source stored with its time; `Seen` -> `LastSeen` after `reaction`; forgetting per source (8 / 3 / 5 s) at the edge; `CanAimAt` false for `Radar`, `Heard`, `Hit`, `LastSeen` and a sighting younger than `reaction`, true on the edge; the 17th entry drops the oldest; the same entity updates one entry; `Best` prefers the newest `Seen`; `NoteBomb` allowed vs refused (refused: no position stored even if offered), `BombPos`. |
| `TestBotTasks` | push by desire, the highest runs; a same-id push replaces; `canContinue` resumes after an interruption; `Complete` pops; `Remove`; reset; empty -> `Normal`; the desire table values; the 90 desire when hit in the last second. |
| `TestBotCombat` | `PickTarget` order (near, facing me, shooting, carries C4 / defusing x2, ties, empty -> -1); `DecideFire`: cannot aim -> no fire, out of cone, friend in line (both `mp_friendlyfire` values), frozen, Semi releases between rounds, Burst one press, tap above 1000 u against `tapAccuracy` for non-snipers, scoped zoom above 800 u only; `RateWeapon` per class and distance; `ShouldPickUp` never replaces with a worse class and never while an enemy is known; `AimError` adds to, never replaces, the weapon accuracy (error 0 at accuracy 100 %, grows as it falls). |

### 4.2 `tf_corpse_selftest`: see 2.4. Existing tests touched: none (`tf_npc_selftest` and every other self-test must stay green; if a corpse number must change I stop and ask).

### 4.3 Logged runs (test build `TF_EXPECT_KIND=test`, `scripts\run.bat`-style launch in the worktree, 1600x900) and real-build smoke

| Run | Evidence |
|---|---|
| **A2 repeat** | single-player (`maxplayers 1`, `coop 1 +maxplayers 4`) still refuses bots and ignores the quota. |
| **B1 Vision (anti-wallhack)** | `tf_test_bot_vision`: a bot behind a wall from an enemy has no `Seen` entry (`tf_dev_bot_knows` dump); the enemy steps out -> `Seen` within one tick; an enemy spotted by a teammate -> `Radar` only, the bot walks toward it and does not fire before its own sighting (first shot time vs `Seen` time); a `notarget` host is never `Seen`; a sound behind a wall gives `Heard` and a look, no fire. |
| **B2 Combat and accuracy** | bot vs bot on `de_dust2_cz` (`tf_mode classic`): kills logged; `tf_spread_log` lines for a bot's weapon show the sustained drop per shot and recovery only standing still (same as a player); a bot never fires with a teammate in line: `mp_friendlyfire 1`, 3 bomb-defuse rounds with 2 bots per team, `TFTEAM` / damage logs show zero bot-on-teammate damage outside the blast; weapon pickup of a better primary (`tf_bot_pickup_weapons 1`) and none with 0; empty magazine behaviour is P15k's bot policy (logged). |
| **B3 Death on the floor** (project rule, multiplayer) | bots killed standing and crouched on flat ground, stairs, a ledge edge, mid-air and falling over a drop, now with the true side camera: the part 1 evidence list (thin ledge before / after, crate top, stairs, mid-air, flat, human player, NPC, the shot0066 spot, the black-box answer). |
| **A4 gap: ladder and jump links** | `tf_dev_bot_order <bot> goto <node>` over a ladder link and a jump link (nodes found with an extended `tf_dev_bot_spots`; `de_dust2_cz` has 22 jump links and 0 ladder links, so the ladder case uses `tf_breaktest` or the first map with a ladder link: if none exists I report that the map set has no ladder link and show the jump and crouch links, a decision point D-B6); a log line per link type (`TFBOT link slot= style=Jump|Ladder from= to= ok`) and a side screenshot mid-jump. |
| **Real-build smoke** | `scripts\build-game.bat x64`, listen server `de_dust2_cz`, `tf_bot_quota 4`, two rounds, a second human joins: bots fight and die, no `Host_Error`, no `TFBOT` error lines, the test commands are unknown. |
| **Builds / self-tests** | real and test x64 builds clean; `tf_bot_selftest`, `tf_corpse_selftest` and every existing self-test pass. |

## 5. Database, environment variables, API, secrets

None (no database diagram change, no environment variables, no API, no secrets).

## 6. Points for the human

- **D-B1 Corpse rule scope.** I propose the 7-sample support test (5 of 7 including the centre within 6 u of the rest height). Thinner or wider thresholds are one constant each; tell me if shot0066 shows a case you want treated differently (for example a ledge you consider fine).
- **D-B2 NPCs get the thin-ledge rule too** through the shared helper (they already ground vertically only). Default: yes, with their self-test unchanged and an NPC thin-ledge case in the evidence. Say "players and bots only" to leave NPCs alone.
- **D-B3 Slide, then fall.** The body is pushed off the strip (140 u/s toward the air side) and, as a failsafe after 2 s, dropped straight to the floor. Default accepted unless you prefer a pure instant snap (simpler, less natural).
- **D-B4 Combat in bomb defuse before C.** Bots fight and respect teams and friendly fire in both modes but do no mission task until C (a round still ends by elimination). Same as the design split.
- **D-B5 Aim.** Aim error uses the existing P14d functions (`CurrentAccuracy`, `Deviate`) with the difficulty rows of design 6.6; values are proposals to tune by play.
- **D-B6 Ladder evidence.** `de_dust2_cz.pwf` reports ladder=0. If no available map has a ladder link I show the jump and crouch links and say so, unless you name a map with a ladder.
- **D-B7 Corpse hook files.** The fix touches `server/player.cpp`, `server/world.cpp` and `server/npc/npc_base.cpp` (hooks only).
- No blocker found in the design.

## Results (fork `tf-base-128`)

**Deviations from the plan, found while running (all in the fork PR):**
- **Corpse rule is 5 samples, all must be supported** (the plan said 7 samples, 5 of 7): the centre, 16 u before and behind it along the body axis, 12 u to each side. A first version with 7 samples (head and feet included) pushed bodies off an ordinary small crate; the human decision "a crate top is fine" needed the head and feet to be allowed to overhang. A sample counts as supported when the floor under it is not more than 20 u below the floor under the centre (stairs, ramps pass).
- **The floor traces use `dont_ignore_monsters`:** pushable crates (`SOLID_BBOX`) are skipped by an `ignore_monsters` trace, so a body lying on a crate was read as hanging over the floor.
- **Three more triggers than the plan had:** `Early` (called every `PlayerDeathThink`, also while the death animation plays: a bot respawns right after it, so the check after the animation never ran), `Stuck` (a body that has not moved for 0.4 s but is not flagged on the ground: it hangs by its hull on a sloped edge such as the awning), and a `hanging` test (a body that does not rest on the ground and whose centre has no floor within 56 u is unsupported even though the floors around it are level).
- **The failsafe move (`Relocate`)** searches 9 directions out to 192 u with a hull trace, falls back to a line trace plus the box height when the hull trace starts inside the world (a crouched box beside an awning), and checks that the box fits.
- **`world.cpp`** carries only a note of which body-queue copy belongs to which player (`NoteCopy`, used by `tf_dev_corpse_cam`); the rule itself is in `PlayerDeathThink` and the NPC settle.
- **Phase-B items found by the runs:** a bot hunted every footstep of the other bots (600 task changes in 20 s): a footstep is now only heard within 400 u, a hunt for news starts only for news newer than the last hunt and 4 s after it, and the real-build smoke dropped to 35 task lines; `tf_dev_bot_stand`, `tf_dev_bot_pairs`, `tf_dev_bot_place` now also turns the bot's view.

**Evidence** (log excerpts committed in `evidence/p15o-b-log-excerpts.txt`, run configs in `evidence/cfg/`; screenshots are not committed: `D:ig-projects\hl-wt-p15k\shots\p15o-b\`):
- Corpse, true side views (`tf_dev_corpse_cam`, viewmodel and HUD off): `A1a/A1b` awning edge standing with the rule OFF (the body hangs in the air by the edge of the awning: the old problem) and `A2a/A2b` the same spot with the rule ON (body on the floor); `A3a/A3b` and `A4a/A4b` the same crouched; `A5a/A5b` a body half over a crate edge pushed onto the floor; `C4` a small crate top (the body slides off its edge, then lies on the floor beside it); `C4b` the old shot0066 spot (it is a stair landing, supported 5 of 5: unchanged); `C5` a crate stack top (stays), `C6` stairs, `C7` mid-air, `C8` flat standing, `C9` flat crouched (all unchanged); `H1a/H1b` and `H2a/H2b` a human player's body (host killed, respawned, then the body-queue copy viewed) standing and crouched; `N1` an NPC on the flat. `N2` is the same NPC as `N1`: the awning-edge NPC case did not spawn, so the NPC thin-ledge case is not covered (the NPC path is the same `Relocate`, its self-test and corpse numbers are unchanged).
- Shot0066 spot: the body at (314 1802 134, yaw -30) lies on a stair landing and is supported, so the rule leaves it (`C4b`). The thin supports found by `tf_dev_corpse_scan` on `de_dust2_cz` are wall tops, crate edges and the awning; the awning edge is the clear "hanging" case.
- **Black boxes in shot0066:** an existing map / renderer artifact, not new: `Z1` is the same camera in single-player (`maxplayers 1`) with no bot, no corpse and no new code, and shows the same black rectangles (back faces and unlit faces of map brushes seen from a noclip camera).
- B1: `p15o-b-log-excerpts.txt` sections "B1 vision" and "B1 radar". B2: "B2 bot vs bot", "B2 friendly fire", "B2 pickup". A4: "A4 links" (a jump link and a crouch link; `de_dust2_cz.pwf` has no ladder link and no other map with one was named: **ladders were not covered**). A2 repeat: "A2 single-player". Real-build smoke: "real-build smoke".
- Self-tests (test build): `tf_bot_selftest` 199 passed, `tf_corpse_selftest` 32 passed, 0 failed; every existing self-test unchanged and green (trigger 673, scope 132, weapons 909, accuracy 339, crosshair 211, hud 163, minimap 122, nav 145, npc 372, occlusion 54, player_anim 177, studio_blend 19, mode 75, bomb 288).

## Follow-up (fork `tf-base-129`): the human body on a crate edge

The review of `H1b` found a human body at z=184 over open air on the top edge of a crate. Cause: the crate's invisible player-clip top. A body rests on it (`FL_ONGROUND`), but a line trace does not see a clip brush, so the old 5-line test read the floor 164 u below and called the pose supported. The bodyque copy and the `Early` / `Stuck` triggers were not at fault (the same body was relocated correctly on the awning).

Fix: the rule has two tests, both must pass at all 5 samples. (1) Hull: the body's own box (human or head hull), shifted 32 u along the body axis both ways and 24 u to each side, dropped up to 28 u; a box that finds nothing would fall. (2) Lines: the old 16 u / 12 u samples, for the visible surface (the edge of the awning). The pure part has `CorpseSampleOffset` (hull) and `CorpseLineOffset` (lines); `tf_corpse_selftest` 35 passed. `Relocate` now works from the box centre (a feet-origin NPC), and `tf_dev_corpse_cam` moves the camera closer when it would sit inside solid geometry.

Evidence in `shots/p15o-b2/` (true side views, camera outside the map, whole body in frame, nothing over air): `H1a` / `H1b` human standing, `H2a` / `H2b` human crouched, both from the crate-edge spot (they slide off the edge and lie on the floor); `N2` an NPC placed on the same crate edge (lies on the floor beside it); `A5` a bot half over a crate edge, `C5` a bot on a crate-stack edge (both end on the floor). The awning cases `A1a` / `A2a` / `A4a` of `shots/p15o-b/` are unchanged (same relocate lines). Not clean enough to use: the new awning-edge human shots (the awning area is cluttered with crates, the camera has no free line), so `H3` is only in the log.

Run rule (human, 2026-12-03): `scriptsun.bat` with `TF_NO_MOUSE=1` starts the game with the stock engine cvar `m_ignore 1` (+ `-nowriteconfig`) so it never grabs or hides the mouse, and through `scripts\start-unfocused.ps1`, which creates the window with `SW_SHOWNOACTIVATE` and hands the foreground back to the window that had it for as long as the game runs. What was tested: a minimized start (`-WindowStyle Minimized`, `SW_SHOWMINNOACTIVE`) does not work (no screenshot is written, or SDL restores and raises the window anyway: the game was foreground in 9 of 10 samples); `SW_SHOWNOACTIVATE` alone is not enough either (the stock engine raises its window again at startup: foreground in 5 of 22 samples); `SW_SHOWNOACTIVATE` plus the watcher kept the game foreground in 1 of 99 samples (about 0.1 s at startup) and screenshots are written and correct. What cannot be avoided: for about one sample at startup the window can flash to the front before the watcher returns focus, because the stock engine calls `SDL_RaiseWindow`; and while the watcher runs you cannot click into the game window (it hands focus back), which is intended for evidence runs.

## Follow-up: bot view angles (tf-base-130)

Found during phase C: a spawn sets `pev->fixangle`, the engine clears it only for real clients, so a bot's `v_angle` stayed 0 after every spawn (the bot saw and aimed along +x, and the `tf_dev_bot_cam` camera was wrong). `CTfBot::Send` now clears it on every move (fork PR #131, tag `tf-base-130`). Evidence: `evidence/p15o-b3-aimfix-log-excerpts.txt` (before `view-yaw=23 v_angle=(0 0) fixangle=1`, after `view-yaw=-110 v_angle=(0 -110) fixangle=0`; every self-test passes; B1 re-run passes; real-build smoke without `Host_Error`).
