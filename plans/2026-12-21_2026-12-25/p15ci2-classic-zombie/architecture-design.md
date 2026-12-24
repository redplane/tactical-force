# P15ci.2: The Classic zombie (class table, body, hand, health, speed, healing): architecture design

- **Task:** P15ci.2 (`plans/2026-12-21_2026-12-25/p15ci2-classic-zombie/`).
- **Depends on:** P15ci.1. P15ci.3 calls `Zombify`; P15ci.4 adds the skill on the class row; P15ci.6 reads the healing state.
- **Branches:** fork `tf/p15ci2-classic-zombie` from the tag P15ci.1 makes; hl `features/p15ci2-classic-zombie`.
- **Status: ready to design against; WAITS FOR AN ASSET.** Z13, Z20-Z23 and Z34 approved as recommended (human, 2026-12-24; Z20 = TFM
  `v_NANO_KNIFE.mdl`). The task cannot be finished until the human delivers `v_NANO_KNIFE.mdl` re-sequenced to the P15as melee set (`idle`,
  `slash`, `draw`, `stab_start`, `stab_release`, `holster`) in the skins folder as `zombie-classic`; the developer may build everything else first
  with the knife's own v_ model as the logged fallback.
- **Author:** architect agent, 2026-12-24. Code read at fork `2e89c58b` (`tf-base-347`). No production code.

## Goal

A zombie class table with the Classic row, and one server function that turns a living human into that zombie in place (side, model, hand, health,
speed, no items), with a health that fits the wire and the HUD, client-predicted speed, and healing.

## Findings

- `game_dir/delta.lst:29`: `DEFINE_DELTA( health, DT_SIGNED | DT_FLOAT, 10, 1.0 )` (max 511). The HUD `Health` message is one byte
  (`server/player.cpp:772`, `4451`; `client/health.cpp:101`). The engine is untouched: `delta.lst` is a game file the server sends to its clients.
- The knife context (`game_shared/weapons/knife.h`, `tf_melee_weapon.cpp:84` `Deploy`) is predicted on the client; `ViewModel()` is virtual.
- The ghost's speed path (`tf_speed::FactorsFromKey`, key `tfgh`, `SyncPhysKey`) is the template for a zombie key.
- The player-model rule of the engine draws `models/player/<key>/<key>.mdl`; the zombie model is installed only as `models/npc/zombie/zombie.mdl`.

## Decisions

| # | Decision |
|---|---|
| D2.1 | **Class table** `tf_zombie_class::Table()` (pure, both DLLs), `ClassId` 0 = Classic. Row: `name` "Classic", `code` "zombie-classic", `health` 2500, `firstBonusPerPlayer` 1000, `firstHealthMax` 8000 (Z13), `runSpeed` 250, `walkSpeed` = `tf_speed::kMinMaxSpeed`, `crouchFactor` = `tf_speed::kGhostCrouchFactor` (Z22), (no armour-damage field: Z14 as answered, every hit infects), `modelKey` "zombie", `handModel` `TF_WEAPON_MODEL( "zombie-classic", "v" )`, sound sets (pain, death: the P14r ZP sounds; hand: TFM `default_zombie`), `heal` { `delay` 3, `period` 3, `amount` 300 } (Z23), `skill` { `kind` Sprint, `speed` 275, `duration` 10, `cooldown` 20, `healthCost` 500 } (filled and used by P15ci.4). A future class is one row; `SkillKind` names its handler. |
| D2.2 | **Health on the wire.** `delta.lst` `health` 10 -> 14 bits (signed, max 8191); `tf_zombie_rules::kMaxWireHealth` 8191 and every zombie health is clamped to it (`ClampHealth`). The `Health` message keeps its byte for compatibility (`min( health, 255 )`); a zombie's HUD number comes from the new message `TFZombie` (D2.7). |
| D2.3 | **Zombify( pl, classId, startHealth, why )** (server): only a living player on a side of a Zombie match. Order: stop any reload / zoom / grenade pin (pin back in, nothing thrown), `RemoveAllItems( FALSE )` (no weaponbox, Z15), armour 0, side Zombie (`m_tfTeam` = 1, TeamInfo "Zombie"), `m_tfZombieClass`, `max_health` = `health` = `ClampHealth( startHealth )`, give the knife via the P15cf.6 `DevGrantScope`-free internal grant (the mode's own give, not the ban gate), select it, model key `modelKey` (falls back to the look model when the model is missing), physics key (D2.5), clear flashlight, log `TFZOMBIE zombify player=<n> class=<code> health=<h> why=<test|first|infect>`. No respawn, no teleport: origin, angles, velocity and duck state are kept. |
| D2.4 | **The hand.** `CKnife::ViewModel()` returns `tf_zombie_class::HandModelFor( key )` when the owner's zombie key is set, else `KNIFE_V_MODEL`; `PlayerWeaponModel()` / the p_ model returns "" for a zombie (no third-person knife). Server and client read the same physics key, so the predicted view model matches. The hand model holds the P15as melee set (`idle`, `slash`, `draw`, `stab_start`, `stab_release`, `holster`); `TestMeleeModelsComplete` iterates the class table's hand models too. The knife's damage and reach are unchanged (infection, P15ci.3, replaces the damage on humans). The TFM `default_zombie/Hand_*` sounds replace the knife's swing / hit sounds for a zombie (`HandSoundFor`). |
| D2.5 | **Speed (human-named exception).** `tf_speed::kZombieClassicRunSpeed` 250, `kZombieClassicSkillSpeed` 275 (P15ci.4), physics key `kZombiePhysKey` "tfzm": "" / "0" plain, "1" Classic, "1s" Classic in skill (P15ci.4); `FactorsFromKeys( ghostValue, zombieValue )` -> `{ run = runSpeed / kBaseMaxSpeed, crouch = crouchFactor }` (the knife has no weight penalty, so the run is 250); `EffectiveMaxSpeed` and `PM_Duck` read both keys (a player is never both a ghost and a zombie: the two matches never run together). Server `tf_zombie_server::SyncPhysKey` from `PostThink` (and on death), as the ghost's. `sv_maxspeed` raised to the class's top speed only if lower (the P15cf.11 `MaxSpeedCvarRaise` shape). Walk 68.75 (`WalkCommandScale`), crouch 54.03, both below `kRunThreshold`: silent. |
| D2.6 | **Healing (Z23).** Pure `tf_zombie_rules::HealStep( HealClock &c, now, hurtAt, still, health, maxHealth, const HealRow & )` returns the HP to add (0 or `amount`, never above `maxHealth` = his start health). "Still" = the P15cf.7 still rule (`tf_ghost_rules::UpdateStill`, below 5 u/s for 0.3 s, on the ground). Server `Frame` applies it to every living zombie, plays the regain sound to him, logs `TFZOMBIE heal player=<n> +<a> health=<h>`. |
| D2.7 | **HUD.** New user message `TFZombie` (server -> one client): byte `kind` (0 = state), byte `phase` (P15ci.3), byte `countdown` (P15ci.3), short `health` (0-8191, -1 = not a zombie), byte `skill state`, byte `skill tenths` (P15ci.4). Sent on change, at most 10 per second. `client/tf_zombie_hud` draws the health number in the HUD health slot when `health >= 0` (the stock number is hidden then); armour hidden for a zombie. |
| D2.8 | **No items (Z21).** `CZombieMode::WeaponBanned` bans every class but melee for a zombie; `AllowsWorldPickup( zombie )` false (armouries, weapon boxes, ammo, the C4, armour pick-ups); the loadout change (B) is refused for a zombie (`AllowsLoadoutChange`); the drop command does nothing (the knife is not droppable). |
| D2.9 | **Death.** A killed zombie: the class death sound; the corpse is the zombie model on the floor (the P15bm / corpse rules unchanged); `FPlayerCanRespawn` false until the next round (Z6, the base rule already). `OnRoundPlayer` (P15ci.1) calls `Humanize( pl )`: side Human, key "0", class none, look model, loadout at the respawn. |
| D2.10 | **Assets (Z20, Z34).** `scripts\import-dev-assets.bat`: one row installing the ZP model also as `models\player\zombie\zombie.mdl` (same SHA-256 as the NPC row; the engine's player-model rule, the terror / sas exception); `call :skin zombie-classic` for the hand model the human supplies (v_ only); rows for the TFM `default_zombie` hand sounds and the regain sounds under `sound\zombie\classic\` (the code-based layout: `sound/zombie/<class code>/<role>.wav`). Never committed. |

## Database changes / API changes / Environment variables

None. `delta.lst` (game file) changes one width.

## Contract

```cpp
// game_shared/tf_zombie_class.h (new, pure)
namespace tf_zombie_class
{
enum class ClassId : unsigned char { Classic = 0, Count };
enum class SkillKind : unsigned char { None = 0, Sprint };
struct HealRow { float delay, period; int amount; };
struct SkillRow { SkillKind kind; float speed, duration, cooldown; int healthCost; };
struct Def { ClassId id; const char *name, *code, *modelKey, *handModel; int health, firstBonusPerPlayer, firstHealthMax;
	float runSpeed, walkSpeed, crouchFactor; HealRow heal; SkillRow skill; const char *physKey, *physKeySkill; };
const Def *Table( int &count );
const Def *Find( ClassId id );			// nullptr out of range
const Def *FromPhysKey( const char *value, bool &inSkill );	// "1" / "1s" -> Classic; else nullptr
const char *HandModelFor( const char *physKeyValue );	// nullptr when not a zombie
}

// game_shared/tf_zombie_rules.h (adds)
constexpr int kMaxWireHealth = 8191;
int ClampHealth( int h );				// 1 .. kMaxWireHealth
struct HealClock { float lastTick = -1.0f; };
int HealStep( HealClock &c, float now, float lastHurt, bool still, int health, int maxHealth, const tf_zombie_class::HealRow &row );

// game_shared/weapons/tf_speed.h (adds)
constexpr float kZombieClassicRunSpeed = 250.0f, kZombieClassicSkillSpeed = 275.0f;	// human-named (2026-12-24)
constexpr const char *kZombiePhysKey = "tfzm";
SpeedFactors FactorsFromKeys( const char *ghostValue, const char *zombieValue );

// server/tf_zombie_server.h (adds)
bool Zombify( CBasePlayer *pl, tf_zombie_class::ClassId c, int startHealth, const char *why );
void Humanize( CBasePlayer *pl );
void SyncPhysKey( CBasePlayer *pl );
void Frame( void );			// healing (P15ci.4 adds the skill clock)
void SendState( CBasePlayer *pl );	// TFZombie
```

## Files to create / change (fork)

- New: `game_shared/tf_zombie_class.{h,cpp}`, `client/tf_zombie_hud.{h,cpp}`.
- `game_dir/delta.lst`; `game_shared/tf_zombie_rules.{h,cpp}`; `game_shared/weapons/tf_speed.{h,cpp}`, `knife.{h,cpp}`, `tf_melee_weapon.cpp`
  (hand sounds); `game_shared/playermove.cpp`; `client/weapon_predicting_context.cpp`; `server/tf_zombie_server.{h,cpp}`,
  `server/gamerules/tf_zombie_mode.cpp`, `server/player.{h,cpp}` (`m_tfZombieClass`, `PostThink` key sync, health message), `server/user_messages.cpp`,
  `client/hud_msg.cpp`, `client/health.cpp` (hide the stock number when the zombie HUD draws), the melee model self-test.
- `client/tf_zombie_selftest.cpp`, `server/tf_zombie_test.cpp` (stages below). hl: `scripts/import-dev-assets.bat`, CLAUDE.md speed rule sentence,
  `TACTICAL_FORCE.md`.

## Tests to define

Client `tf_zombie_selftest` (pure): `TestClassTable` (one row, Classic, the values of D2.1, codes unique, `Find` out of range nullptr);
`TestFromPhysKey` ("1", "1s", "0", "", nullptr, "x"); `TestClampHealth` (0, 1, 2500, 8191, 9000, negative); `TestHealStep` (hurt within 3 s: 0;
moving: 0; still 3 s: +300 at the first tick, the next only after 3 s; capped at max; already at max: 0; NaN time: 0); `TestZombieSpeed`
(`FactorsFromKeys( "", "1" ).run * kBaseMaxSpeed == 250`, crouch 54.03, plain keys unchanged, `"1s"` 275); `TestMeleeModelsComplete` covers the
Classic hand model when installed.

Server `tf_test_zombie zombify` (test build; `tf_dev_zombie_make <player>` dev command): a human with a rifle, armour and grenades becomes a zombie in
place (same origin within 1 u), holds only the knife, v_ model = the hand, model key "zombie", health 2500, armour 0, team 1, key "tfzm" = "1";
an armoury touch and a `give` are refused (outside the dev scope); a still zombie heals after 3 s; `Humanize` reverses every field. `tf_test_zombie
speed`: a bot driven at full run reaches 250 +- 1 u/s, crouch 54 +- 1, walk 68.75 +- 1.

Existing tests that must change: none.

## Evidence (test build)

1. Screenshots: a Classic zombie from the side and the front (third person), his first-person hands (draw, slash).
2. `TFZOMBIE zombify`, `speed` and `heal` lines; HUD screenshot showing 2500.
3. A killed zombie lying on the floor (side screenshot); the next round's `Humanize` and human look.
4. Real-build smoke with `+tf_mode zombie`; single-player smoke unchanged.

## Done when

Self-tests pass; the evidence above; builds and smoke runs clean; CLAUDE.md speed rule names the zombie exception; the assets are imported (dev only).
