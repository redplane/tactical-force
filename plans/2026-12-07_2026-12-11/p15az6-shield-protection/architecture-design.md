# P15az.6: the shield's damage reduction, in front when held and behind when on the back: architecture design

- **Task:** P15az.6 (`plans/2026-12-07_2026-12-11/p15az6-shield-protection/`). Feature F15az.6 (the damage part of item 5 of the human's request of
  2026-12-11).
- **Depends on:** P15az.5 (the shield, `CBasePlayerShield::DamageReduction()`, the back-weapon row of `weapon_ballisticshield.json`).
- **Branches:** fork `tf/p15az6-shield-protection` from the latest `tf-base-N`; hl `features/p15az6-shield-protection` (gitlink, import rows for the hit
  sound, TACTICAL_FORCE.md, plan).
- **Status: READY** once the human confirms the design (no existing test changes expected; the client data-file parser moves to shared code with the same
  tests, see 8.2).
- **Author:** architect agent, 2026-12-11. No production code.

## 0. The human's question: trace against the p_ model, or a shield hitbox on the player?

**Answer: trace against the shield's own p_ model (its hitbox, posed where the p_ model is drawn), not a new hitbox on the player model.**

- What the engine can do: a bullet trace (`UTIL_TraceLine` with `dont_ignore_monsters`) tests a player against the **hitboxes of the player's model** only. It
  never sees triangles, and it never sees the p_ model at all: the held p_ is the player's `weaponmodel` (drawn by the client, bone-merged on the left hand)
  and the back p_ is a client-only entity. So "tracing the p_ model" cannot be the engine's trace; it has to be our own test.
- What we do: the server builds, for each player carrying a shield, an oriented box from the **p_ model's own hitbox on its `shield` bone** (studiomdl
  writes one hitbox per bone that has vertices; the ballistic shield's p_ has one bone `shield` carrying the 151-triangle panel), posed exactly as the client
  draws the p_: held = the player's `Bip01 L Hand` bone times the p_'s `shield` bone offset (what the bone merge does); on the back = the player's `Bomb` bone
  (or the virtual Bomb of sas.mdl) times the backWeapon row times the p_'s `shield` bone in model space (what the back renderer does). Every bullet path is
  tested against these boxes (a ray / oriented-box test, a few multiplications per carrying player); melee and blast damage test the line from the source.
- Why not a shield hitbox on the player model:
  1. The player models (`terror.mdl`, `sas.mdl`) are third-party assets that reach a dev install only through `import-dev-assets.bat`; we would have to
     decompile, edit and recompile both, and keep the edits out of git. Every future player model would need the same edit.
  2. A hitbox on the player model exists on every player, with or without a shield, and at a fixed place: it would need a hit-group filter for players
     without a shield, and two of them (hand and back) because the shield moves. It would not follow the back row when the human re-tunes it, nor a
     future shield of another size or shape.
  3. The p_ model is the shield's single source (the convention since P13p: the p_ is what is seen in hand, on the back and on the ground). Taking the
     protected area from it keeps what the player sees and what protects him the same, for this shield and every later one.
- Trade-off: the protected area is the box of the panel, not its exact outline (the ballistic shield is a flat rectangle with a window, so the box is a close
  fit; a test-build debug draw shows the box over the model on screenshots). The server poses it with the same skeleton the engine uses for the player's
  hitboxes, so the shield and the body hitboxes always agree.

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | Which damage the shield reduces | Bullets (exact path test, any shield along the path), melee (`DMG_SLASH`, `DMG_CLUB`: the line attacker eye -> holder centre vs the holder's shield), explosions (`DMG_BLAST`: the line explosion -> holder centre vs the holder's shield). Not: falls, drowning, burns, the world, the flashbang's blinding. | The human: "if a weapon causes less than 80 damage..." = damage from a weapon that strikes the shield. Falls and the world do not strike a shield; a flash is not damage. A ballistic shield physically stops a knife and grenade fragments from its side, so treating melee and blasts by the same geometric rule is the defensible default. |
| D2 | Front / back | Decided by geometry only: the hit's line crosses the held box (in front of the left arm) or the back box (on the Bomb bone). No angle cone, no "facing" test. | Exactly where the model is; a side shot that misses both boxes is unchanged. |
| D3 | Order of the rules | Bullet: distance falloff at the shield contact distance (`tf_ballistics::DamageAtDistance( def, distance to the shield )`) -> reduction -> the rest dealt to the holder as a generic hit (multiplier 1) through the normal path (`TraceAttack` -> `TakeDamage`: armour, friendly fire, game rules). Melee / blast: the weapon's own damage (blast already falls off with distance) -> reduction -> normal path. | The human: "after the distance reduction, subtract 80 ... the result is the damage done to the shield holder". No head multiplier on a hit the shield stopped. |
| D4 | Reduction formula | `damage <= reduction -> 0`, else `damage - reduction`; reduction from `CBasePlayerShield::DamageReduction()` of the carried shield; integer damage (the bullet damage is already an integer, CS truncation). | Exactly 80 gives 0 either way. |
| D5 | Per pellet | Each bullet (and each shotgun pellet) is reduced on its own. | Each pellet strikes the shield; it is also how the bullet loop already works (per pellet `TraceAttack`). |
| D6 | The bullet stops at the shield | Yes: a bullet whose path crosses a shield box before its engine hit point ends at the shield (it does not go on to hit the holder's body or someone behind him). | A ballistic shield stops rounds; TF has no penetration. |
| D7 | The shooter's own shield | Ignored for his own bullets (the box test skips the shooter). Melee and blast only test the victim's own shield. | A held shield is beside the muzzle; a shooter never shoots his own shield. |
| D8 | Effects | Spark (`UTIL_Sparks`) and a metal ricochet sound at the contact point for a bullet; a 0-damage hit plays no pain, no blood, no punch. The sound: CS `sound/weapons/ric_metal-1.wav` copied by an import `:row` (hash pin) to `sound/weapons/ballistic-shield/hit_ballistic-shield.wav`; if the developer does not find it in the CS install, the HL `weapons/ric1.wav` that every install has. | Visible / audible feedback for "the damage is negated". |
| D9 | Where the box data comes from | p_ model `shield` bone hitbox (mins / maxs in the bone frame) and the `shield` bone transform (relative to `Bip01 L Hand`, and in model space) at `idle` frame 0, read once per map from the precached p_ studio header by the server's studio bone code; the back row and the per-player-model correction (`data/players/sas.json`) read from the same JSON files the client reads. A shield p_ model without a `shield` bone or without a hitbox on it -> `TFSHIELD no-box` warning once, that shield protects nothing. | Single source (section 0). |
| D10 | JSON on the server | The pure parsers `Parse`, `ParseGround`, `ParsePlayerCorrection` move from `client/tf_weapon_data.cpp` to `game_shared/tf_weapon_data_parse.{h,cpp}` (no engine calls); the server links rapidjson (the client and the menu already do) and reads only the files it needs (every registry row with `WeaponClass::Shield`, and `data/players/*.json` for the player models in use). The client's loading code and behaviour are unchanged. | The server must place the back box exactly as the client draws it. |
| D11 | Client prediction | The server decides every hit (as today). The shooter's client may still draw its own predicted impact on the wall behind a shield (`EV_*` fire events trace locally); the server's spark and sound are on the shield. Recorded as a known limitation; a fix (the client testing shields in its fire events) is a possible follow-up. | Keeping the change server-side keeps prediction untouched. |
| D12 | Who can hold one | Players only (humans; bots never get one, P15az.5 D12). NPCs are not shield holders, but NPC bullets, grenades and melee against a holder are reduced (the bullet loop and `TakeDamage` are shared). | SP parity: in SP the enemies are NPCs. |

## 2. Database / API / environment

Database: none. API: none. Network: none new (the spark and sound are standard temp entity / sound messages). Environment variables: none. Cvars: test build
only (`tf_dev_shield_draw`).

## 3. Contract

### 3.1 `game_shared/weapons/tf_shield.{h,cpp}` (new, pure, both DLLs, no engine calls)

```cpp
namespace tf_shield
{
// D4: the damage left after a shield with `reduction` stops a hit of `damage` (both whole points). damage <= reduction -> 0; negative inputs count as 0.
int ReduceDamage( int damage, int reduction );

// an oriented box in world space: centre, half sizes along its three axes, the axes (unit, orthogonal; rows of the PrimeXT matrix3x4 layout)
struct Box { float centre[3]; float half[3]; float axis[3][3]; };
// The box of hitbox bounds `mins` / `maxs` (in the shield bone frame) under the bone's world matrix `bone` (matrix3x4: rows 0..2 axes, row 3 origin)
Box BoxFromBone( const float bone[4][3], const float mins[3], const float maxs[3] );
// Segment start -> end against the box (slab test in the box frame). true + fraction 0..1 of the entry point when it crosses; a start inside the box enters at 0.
bool SegmentHitsBox( const Box &b, const float start[3], const float end[3], float &fraction );
// world = parent x local, for the two poses (held: hand x shieldLocal; back: anchor x correction x row x shieldInModel)
void Concat( const float parent[4][3], const float local[4][3], float out[4][3] );
void FromOriginAngles( const float origin[3], const float angles[3], float out[4][3] );	// the engine angle order (pitch yaw roll), as the back renderer

enum class Carry : unsigned char { None = 0, InHand, OnBack };
// alive: the holder is alive and not an observer; carries: he owns a shield; active: the shield is the active weapon
Carry CarryOf( bool alive, bool carries, bool active );
const char *CarryName( Carry c );	// "none", "hand", "back"
enum class Kind : unsigned char { Bullet = 0, Melee, Blast };
const char *KindName( Kind k );		// "bullet", "melee", "blast"
// D1: which damage types the TakeDamage hook reduces (DMG_SLASH, DMG_CLUB, DMG_BLAST); bits passed in so the file needs no engine header. Bullets are handled
// in the bullet loop, never here (DMG_BULLET -> false), so a bullet is never reduced twice.
bool HookReduces( int bitsDamageType, int dmgBullet, int dmgSlash, int dmgClub, int dmgBlast );
}
```

### 3.2 `server/tf_shield_server.{h,cpp}` (new)

```cpp
namespace tf_shield_server
{
void LoadForMap( void );	// after precache: for every shield registry row, read the p_ model's shield bone + hitbox (D9) and the JSON rows (D10); logs TFSHIELD model=...
// The world box of `pl`'s shield and its reduction; false when he has no shield, is dead / observing, or the shield has no box.
bool BoxFor( CBasePlayer *pl, tf_shield::Box &out, int &reduction, tf_shield::Carry &carry );
struct BulletStop { CBasePlayer *holder; float fraction; Vector point; tf_shield::Carry carry; int reduction; };
// The nearest shield crossed by start -> end among the alive players except `shooter`; false when none.
bool InterceptBullet( CBaseEntity *shooter, const Vector &start, const Vector &end, BulletStop &out );
// The TakeDamage hook (melee and blast, D1): the damage after the victim's own shield; unchanged when the line source -> victim centre misses it.
float FilterDamage( CBasePlayer *victim, entvars_t *inflictor, entvars_t *attacker, float damage, int bitsDamageType );
void Log( const BulletStop &s, tf_shield::Kind kind, CBaseEntity *attacker, int before, int after );	// TFSHIELD hit ...
#ifdef TF_DEV_TESTS
void DevDraw( void );		// tf_dev_shield_draw 1: beams along every shield box edge, every 0.1 s
#endif
}
```

### 3.3 Hooks

- `server/tf_bullets.cpp` `TF_FireBullets`: after `UTIL_TraceLine`, `InterceptBullet( shooter, origin, tr.vecEndPos )` (the engine end point, so a shield
  behind the first hit never counts). When it returns a stop: damage = `DamageAtDistance( def, stop.fraction * |end - origin| )` (or the legacy damage for
  a bullet with no `BulletDef`), `after = tf_shield::ReduceDamage( damage, stop.reduction )`; spark + sound at the point (D8); when `after > 0`, build a
  `TraceResult` on the holder (`pHit` = holder, `vecEndPos` = the point, `iHitgroup = tf_ballistics::kHitShield`) and call `holder->TraceAttack( ...,
  after, vecDir, &shieldTr, DMG_BULLET | DMG_NEVERGIB )`; the original target is not hit; the texture sound / decal of the original hit are skipped; the item
  push uses the stop point. `Log(...)`.
- `game_shared/weapons/tf_ballistics.h`: `constexpr int kHitShield = 8;` (CS `HITGROUP_SHIELD`), `PlayerHitgroupMultiplier( 8 ) == 1`.
- `server/player.cpp` `CBasePlayer::TraceAttack`: `iHitgroup == kHitShield` -> no blood, no head / limb rule (multiplier 1).
- `server/player.cpp` `CBasePlayer::TakeDamage`: at the top, after the game-rules damage check and before armour: `if( tf_shield::HookReduces( ... ))
  flDamage = tf_shield_server::FilterDamage( this, pevInflictor, pevAttacker, flDamage, bitsDamageType );` and return 0 (no pain, no punch) when the result
  is 0. Source point: melee = the attacker's eye (`pevAttacker->origin + view_ofs`), blast = the inflictor's origin (+1 z, as `RadiusDamage`).
- `server/client.cpp` / map start: `tf_shield_server::LoadForMap()` where the other per-map tables load (after the world precache, the p_ model is
  precached by the shield entity's `Precache`, registered at map start like every weapon).

## 4. Files to create / change

New (fork): `game_shared/weapons/tf_shield.{h,cpp}`, `server/tf_shield_server.{h,cpp}`, `game_shared/tf_weapon_data_parse.{h,cpp}` (moved pure parsers),
`client/tf_shield_selftest.cpp`. Changed (fork): `client/tf_weapon_data.{h,cpp}` (uses the moved parsers, no behaviour change), `server/tf_bullets.cpp`,
`server/player.cpp`, `game_shared/weapons/tf_ballistics.{h,cpp}`, `server/CMakeLists.txt` (new files, rapidjson), `client/CMakeLists.txt`,
`TACTICAL_FORCE.md` (new section "Shield protection (P15az.6)", with the answer of section 0). hl: `scripts/import-dev-assets.bat` (the hit sound `:row`,
the file count), plan.

## 5. Edge cases

- Two shields on one path: the nearest wins; the bullet stops there.
- A holder whose shield box contains the muzzle of another player at point-blank range: the start is inside the box -> fraction 0 -> stopped (a contact
  shot into a shield is stopped).
- The holder crouched, jumping, on a ladder: the box follows the bones, whatever the pose.
- A holder switching weapons: during the holster / draw the shield is the active weapon until the switch completes (held box), then the back box.
- The sas model (Special Force): the back box uses the virtual Bomb and the per-model correction, exactly as the client.
- Friendly fire off (`mp_friendlyfire 0`): a teammate's bullet still stops at the shield (no damage either way).
- A holder killed by the residual damage: the normal death path (`TraceAttack` -> `TakeDamage`).
- The anti-wallhack culling (P13q) is visual only; the server knows every player's pose.
- Performance: at most 32 boxes per bullet, a slab test each; only players with a shield are considered (a cached list rebuilt when a shield is given or
  dropped, or simply scanned per bullet: 32 pointer checks).

## 6. SP / MP

The bullet loop, `TakeDamage` and the box code are shared by both rules classes; SP (NPC bullets, NPC grenades, zombie claws against the player's shield)
and MP (players and bots) are evidenced separately.

## 7. Logs

`TFSHIELD model=<code> box=<ok|none> mins=(..) maxs=(..)` once per map; `TFSHIELD hit holder=<n> carry=<hand|back> kind=<bullet|melee|blast>
attacker=<n|world> dist=<u> before=<n> reduction=<n> after=<n> t=<s>` per stopped hit (both builds, `at_console`).

## 8. Tests

### 8.1 New self-tests (test build, `client/tf_shield_selftest.cpp`, registered with the other self-tests)

- `TestShieldReduce`: 0 -> 0, 79 -> 0, 80 -> 0, 81 -> 1, 115 -> 35, 1000 -> 920, -5 -> 0, reduction 0 -> unchanged, negative reduction -> unchanged.
- `TestShieldBox`: an axis-aligned box and a rotated box (90 degrees yaw, 30 degrees roll): a segment through the centre, a segment that misses by 0.01, a
  segment starting inside (fraction 0), a segment ending before the box, a segment parallel to a face inside / outside the slab; `BoxFromBone` with an
  identity and a translated / rotated bone; `Concat` and `FromOriginAngles` against hand-computed matrices.
- `TestShieldCarry`: dead -> None; alive no shield -> None; active -> InHand; carried not active -> OnBack; names.
- `TestShieldHook`: `HookReduces` true for slash, club, blast; false for bullet (also bullet | blast), fall, drown, burn, generic.
- The moved parsers keep their existing tests (8.2).

### 8.2 Existing tests that must change

None in meaning. The client's data-file parser tests (`TestWeaponDataFiles` and the parser cases) call the same functions, now declared in
`game_shared/tf_weapon_data_parse.h`; if a test file includes `tf_weapon_data.h` only for them, its include line changes (a mechanical include, not a
test change; the developer reports it in the PR).

### 8.3 Server test command and evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, 1600x900)

`tf_test_shield <holder#> <stage>` (server, test build): places a probe shooter (a bot in MP, the test fires from a computed point in SP through
`TF_FireBullets` with the shooter = the holder's opponent entity or the world) and prints `TFSHIELDTEST stage=<s> expect=<n> got=<n> ok|FAIL`.
Stages: `front-pistol` (HK USP: below 80 after falloff -> 0), `front-awp` (AWP at 500 u: its falloff damage - 80), `side-awp` (full), `behind-held` (full), `behind-back` (reduced), `knife-front`
(0), `knife-back-held` (full), `frag-front` (reduced), `frag-behind-held` (full), `dead-holder` (no box), `ground-shield` (no protection).

1. Self-tests green.
2. MP `de_dust2_cz` `+maxplayers 4` with a second client holding the shield: `tf_dev_shield_draw 1`, screenshots from the front, side and behind (held),
   and of the back box after switching to the pistol, each compared side by side with the plain model shot.
3. Every `tf_test_shield` stage ok, in MP; the AWP stage also by hand from the second client (log line).
4. SP `fy_dust_c11` with `tf_dev_melee_only 0`: an NPC shooting the held shield (`TFSHIELD hit ... kind=bullet attacker=<npc>`), an M61 in front, a zombie
   claw if one is on the map; the `tf_test_shield` stages that need no second player.
5. Real-build smoke: SP and MP load, a shot at a shield holder, no `Host_Error`.

## 9. Done when

Every stage of 8.3 ok in SP and MP; the debug-draw screenshots show the boxes on the model; every self-test passes; x64 test and real builds succeed; fork PR
merged and tagged; hl gitlink bumped; TACTICAL_FORCE.md has the section with the trace-versus-hitbox answer.
