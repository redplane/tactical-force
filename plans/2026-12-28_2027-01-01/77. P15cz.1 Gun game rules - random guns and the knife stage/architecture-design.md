# 77. P15cz.1 Gun game rules - random guns and the knife stage - architecture design

- **Task:** folder 77, P15cz.1, feature F58. Decisions G1 (values `default` and `gungame`; `random` is task 79), G5-G15, readings R1-R3
  (`gun-game-p15cz/goal.md`, approved by the human 2027-01-01).
- **Depends on:** none. **Needed by:** 78, 79, 80, 81, 82. Fork branch `tf/p15cz1-gungame-rules` from `tf-base-481` (or the latest
  `tf-base-N`); hl branch `features/p15cz1-gungame-rules`. Own worktree and own dist.
- **Status:** ready. No existing test changes (see "Tests"). Updated 2027-01-01 for decision G23 (the AC13 change note): the rolled gun's
  spare comes from the shared spare rule, which task 84 (P15cz.7) floors in every game play; 77 does not depend on 84 (step 5, D1.13).
- **Author:** architect agent, 2027-01-01. Code read at PrimeXT `tf-base-481` (`0efa53e3`): `server/gamerules/tf_tdm_mode.cpp`,
  `tf_ffa_mode.cpp`, `tf_mode.h`, `multiplay_gamerules.cpp` (`PlayerKilled`, `DeathNotice`, `Think`), `server/tf_loadout_server.cpp`
  (`Strip`, `Equip`, `PlayerSpawn`), `server/tf_magazines_server.cpp`, `server/tf_kill_mark_server.cpp` (`KnifeKill`),
  `server/bot/tf_bot_manager.cpp` (`GiveBotKit`, `RefillReserve` call), `server/bot/tf_bot_loadout_run.cpp`,
  `server/tf_zombie_type_server.cpp` (the pattern of a per-map type), `game_shared/tf_loadout_choice.cpp` (the catalogue).
- **Conventions followed:** pure rules in `game_shared` (no engine calls) checked by a client self-test command; server code in `server/`;
  `TF...` log lines in both builds, tools and self-tests under `#ifdef TF_DEV_TESTS`; a per-map type read in `InstallGameRules` like
  `tf_zombie_type_server::BeginMap`; the file and comment style of the neighbouring `tf_*` files.

## Goal

In a Team Deathmatch or Free For All match with `tf_deathmatch_type gungame`, every player holds the knife and one random catalogue gun,
every counting kill swaps the gun for another, and at limit - 1 the player (FFA) or team (TDM) keeps only the knife until a knife kill wins.

## How it works (the design in one page)

1. **Match type per map load.** `tf_gungame_server::BeginMap( res )` runs in `InstallGameRules` after `tf_zombie_type_server::BeginMap` and
   before `tf_handshake_server::Publish`. The match is Gun game when `res.mode` is `TeamDeathmatch` or `FreeForAll` and `tf_deathmatch_type`
   reads `gungame`; `default`, an empty text or an unknown text (logged `TFGUNGAME type-bad value="..."`, once per map) play Default. Other
   modes and single-player: off. The setting is read only here, so a change during a match takes effect at the next map load. The pool is
   built here (`tf_gungame_rules::BuildPool`, logged `TFGUNGAME pool n=26 list=...`). Per-player memory is cleared.
2. **Spawn.** `tf_loadout_server::PlayerSpawn` hands a Gun game spawn to `tf_gungame_server::EquipSpawn( pl, why )` for humans (after the
   userinfo parse and `EnforceValid`, instead of `Equip`) and for bots (first thing of the bot branch). `EquipSpawn` calls the one re-equip
   routine `Reequip( pl, why, stage )`:
   - `tf_loadout_server::Strip( pl, why )` (cancels a switch, holsters, removes every item, zeroes the ammo; never a weapon box);
   - `tf_magazines_server::BeginGunGame( pl )` (below), `tf_loadout_server::ApplyArmour( pl, None )`;
   - inside `tf_vip_server::GrantScope` and `tf_magazines_server::EquipScope`: give the knife (`tf_loadout_choice::DefaultMelee()`); in the
     gun stage draw a gun (`tf_gungame_rules::Draw` with the player's last gun), `tf_loadout_server::TF_GiveLoadoutItem`, then
     `tf_magazines_server::GiveSpare( pl, gun )`;
   - select the gun (or the knife in the knife stage) with `tf_weapon_switch::How::Instant`;
   - log `TFGUNGAME equip player=%d why=%s stage=gun|knife weapon=%s last=%s score=%d limit=%d reserve=%d carry=%d forced=%d`.
   The loadout's Primary, Secondary, grenades, armour and ammo packs are never given (the B change is refused, below).
3. **Kills.** `ITfGameMode::PlayerKilled` gains the inflictor. The TDM and FFA modes, in a Gun game match, build a
   `tf_gungame_rules::KillIn` (live match, killer is another player, team kill, the scorer's standing before the kill, the limit, knife kill
   = `tf_kill_mark_server::KnifeKill( killer, inflictor )`) and take `Judge`'s verdict:
   - not counted (not live, self or world, team kill, or R1: at limit - 1 and not a knife kill): no score, no roll, logged
     `TFGUNGAME kill ... counted=0 why=<why>`;
   - counted: the score goes up by 1 (TDM `rules::AddKill`, FFA through `FragDelta`, below) and `tf_gungame_server::OnKill( killer, v )`
     queues one roll (`v.reroll`) unless the kill entered the knife stage or won.
   The match end stays the modes' own `rules::Decide` (TDM: kill limit, then time: higher score, then the first kill, else draw; FFA: frag
   limit, then time: higher frags, then the first reach). Because only counting kills reach the score, only a knife kill of the player / team
   at limit - 1 can reach the limit (G6 clarification). R3 is today's `MatchScore::firstKill` (set by the first counted kill).
4. **Deferred work.** `tf_gungame_server::Frame()` runs in `CHalfLifeMultiplay::Think` right after `Mode()->Think()`. For every living player
   of a Gun game match: if his standing is in the knife stage and he carries any gun -> `Reequip( knife )`, pending rolls dropped, logged
   `TFGUNGAME knife-stage player=%d who=player:%d|team:<name> score=%d limit=%d`; else if he has pending rolls -> draw them in a chain (each
   excludes the previous, AC7: one draw per kill, the last kept, each logged `TFGUNGAME roll player=%d n=%d/%d weapon=%s last=%s`), then
   `Reequip( gun )` with the last one. A death clears the pending rolls (the respawn draws anyway).
5. **Carry limit per roll (G15).** `tf_magazines_server::BeginGunGame( pl )`: `ResetLimits( pl )` (clears `m_tfAmmoLimit`, **`m_tfMagGuns`**,
   `m_tfMagBought`, `m_tfMagCounted`, `m_tfMagLoadoutTypes`), then every non-grenade TF ammo type's limit 0, `m_tfMagLimited = true` **for
   humans and bots** (unlike `BeginEquip`). The reserve was zeroed by `Strip`. `GiveSpare` then sets reserve = limit = the new gun's spare
   **as the shared spare rule gives it** (`tf_magazines_server::GiveSpare` unchanged here: from an empty type it is
   `tf_magazines::TypeSpareAfter( <the rule's context>, 0, gun )`). Today that is the normal spare magazines (rifle 2, marksman 2, sniper 2,
   SMG 3, pistol 5 magazines, Primary shotgun 3 tubes, Serbu 5 tubes); once task 84 (G23) is merged the same call gives at least the ammo
   type's floor (90 for 5.56 NATO, 7.62x39 and 7.62 NATO, 120 for 9x19, 56 for 12-gauge) with no change in 77. Because `BeginGunGame`
   clears `m_tfMagGuns` first, the floor is applied to this one gun only: the limit is exactly the current gun's spare after every roll and
   never piles up (an M4A1 then a FAMAS: 60 then 60 today, 90 then 90 after 84; never 120 or 180); a map ammo box refills only that type up
   to it; the knife stage leaves every limit at 0. No ammo pack is given. 77 never names a `tf_magazines::Context`, so 84 can remove or
   rename it without touching 77's code.
6. **Bots (wiring only; behaviour is task 80).** `tf_bot_manager::GiveBotKit` returns at once in a Gun game match (no armour, grenades, rolled
   primary / secondary or shield; logged `TFBOT kit skipped slot=%d why=gungame`); the per-frame `RefillReserve` is off in a Gun game match
   (`tf_bot_unlimited_ammo` is ignored there), so a bot's reserve is the limit of step 5.
7. **B loadout change.** The TDM and FFA modes answer `AllowsLoadoutChange` false in a Gun game match (the B apply would give the loadout).

## Decisions (architect, within G1-G19, R1-R3)

| # | Decision |
|---|---|
| D1.1 | The sub game play type lives in `game_shared/tf_deathmatch_type` (Default = 0, GunGame = 1, Count; task 79 appends Random = 2 before Count). Words `default`, `gungame`; labels "Default", "Gun game". |
| D1.2 | The pool (D-GG2): every catalogue row in Slot Primary or Secondary whose registry class is Pistol, Shotgun, Rifle, MarksmanRifle, SniperRifle or SubmachineGun, in catalogue order; the Ballistic Shield (class Shield), the knife, grenades, the C4, tools and dev weapons are never in it. A row with no registry entry is skipped and logged. A gun added to the catalogue joins with no other list. |
| D1.3 | The draw: `Draw( ids, n, lastId, roll )` picks uniformly among the pool without `lastId` (n - 1 candidates); `lastId` not in the pool: uniform over all n; n == 1 and it is `lastId`: that gun, `repeatForced` (logged `forced=1`); n == 0: -1 (the player keeps the knife, logged `TFGUNGAME pool-empty`). Never an empty hand: the knife is always given. |
| D1.4 | The "last gun" memory is per slot, kept through death and the knife stage, cleared at map load and disconnect (D-GG3). |
| D1.5 | The knife kill (D-GG1): `tf_kill_mark_server::KnifeKill( killer, inflictor )` (inflictor is the killer and his active item is a melee weapon) becomes a declared function of `tf_kill_mark_server.h`; no second rule. A kill the knife-stage player makes by other means (a map hazard: the killer is the world) is not a knife kill. |
| D1.6 | The kill verdict (`Judge`): not live -> `not-live`; self or world -> `self-or-world`; team kill -> `team-kill`; scorer without a side (TDM unassigned) -> `unassigned`; `scoreBefore >= limit - 1` and not a knife kill -> `not-knife-at-stage` (R1); otherwise counted: `after = scoreBefore + 1`; `wins = after >= limit`; `entersKnifeStage = !wins && after == limit - 1`; `reroll = !wins && !entersKnifeStage`. Limits below 2 are clamped to 2 inside the rule (the cvars are clamped to 10..150 anyway). |
| D1.7 | FFA: `PlayerKilled` judges with the killer's frags and keeps the verdict for the `FragDelta` call of the same kill (the multiplayer rules call `Mode()->PlayerKilled` first, then `FragDelta`): `FragDelta` returns 1 for a counted kill and 0 otherwise in a Gun game match; `m_reach` is advanced only for a counted kill. The verdict is cleared after use. |
| D1.8 | TDM: `PlayerKilled` judges with the scorer team's score; a counted kill calls `rules::AddKill` as today; a kill not counted logs `TFTDM nokill ... why=<gungame why>`. Both teams at limit - 1: both knife only; the first knife kill wins (the normal `Decide`). |
| D1.9 | The standing: new `virtual bool ITfGameMode::GunGameStanding( const CBasePlayer *pl, int &score, int &limit ) const` (default false). TDM: the score of the player's team and `m_killLimit` (false for an unassigned player); FFA: his frags and `m_fragLimit`. `tf_gungame_server::KnifeStage( pl )` = `GunGameStanding` and `tf_gungame_rules::InKnifeStage( score, limit )`. R2 follows: a joiner or switcher is equipped by his current team's standing at his spawn; a new FFA player starts at 0. |
| D1.10 | The deferral (cross-cutting): no roll or strip is ever done inside `PlayerKilled`; `Frame()` applies it (see step 4). The killer who died in the same blast has his pending rolls cleared; he respawns with a draw (or knife only). |
| D1.11 | `fy_` / `aim_` maps (D-GG4): `tf_loadout_server::CurrentMapRule() == MeleeOnly` -> knife only at every spawn and roll, logged `why=melee-only-map`; the test cvar `tf_dev_melee_only 0` lifts it as today. |
| D1.12 | Match start: the TDM and FFA `StartMatch` call `tf_gungame_server::OnMatchStart()` (clears the knife-stage entry flags for tasks 79 / 81; the respawn of every player there re-equips them). |
| D1.13 | **Spare per roll (G15, G23):** the rolled gun's spare is whatever `tf_magazines_server::GiveSpare` gives from an empty type (the shared rule); 77 adds no Gun game amount of its own and its checks compare against the shared rule (or against each other), never against a hard 60, so they hold whichever of 77 / 84 merges first. The merge that comes second shows M4A1 90, FAMAS 90 (not 180), Glock 120, M3 56 in its evidence. |

## Database changes

None.

## API changes

None (no HTTP API). Game interfaces changed (internal):
- `ITfGameMode::PlayerKilled( CBasePlayer *victim, entvars_t *killer )` -> `PlayerKilled( CBasePlayer *victim, entvars_t *killer, entvars_t *inflictor )`
  (changed; the overrides in `tf_tdm_mode.cpp`, `tf_ffa_mode.cpp`, `tf_team_round_mode.{h,cpp}`, `tf_vip_mode.cpp` and the two callers in
  `multiplay_gamerules.cpp` and `singleplay_gamerules.cpp` pass / take the inflictor; behaviour of the other modes unchanged).
- `ITfGameMode::GunGameStanding` (new).

## Environment variables

None. Server cvars (not environment variables):
- `tf_deathmatch_type` (new): `default` | `gungame` (task 79 adds `random`); default `default`; `FCVAR_SERVER`; read once per map load by
  `tf_gungame_server::BeginMap`; an unknown value plays Default and logs `TFGUNGAME type-bad`. A dedicated server sets it in its config.
- Test build only: `tf_dev_gungame_force <weapon class | "">` (every draw returns this gun when it is in the pool; "" off);
  `tf_dev_gungame_roll <player index> [n]` (queues n rolls as if n counted kills, for the multi-kill check without the score).

## Contract

```cpp
// game_shared/tf_deathmatch_type.h (new)
namespace tf_deathmatch_type
{
enum class DeathmatchType : unsigned char { Default = 0, GunGame, Count };	// task 79 inserts Random = 2 before Count
constexpr DeathmatchType kDefaultType = DeathmatchType::Default;
const char *Word( DeathmatchType t );		// "default", "gungame"; "" for Count
const char *Label( DeathmatchType t );		// "Default", "Gun game"; ""
bool FromWord( const char *text, DeathmatchType &out );	// a word or a label, letter case and spaces ignored; false (out = Default) otherwise, nullptr and ""
DeathmatchType FromSaved( const char *saved );	// FromWord, else kDefaultType
bool AppliesTo( tf_game_mode::Mode m );		// TeamDeathmatch and FreeForAll only
}

// game_shared/tf_gungame_rules.h (new)
namespace tf_gungame_rules
{
constexpr int kMaxPool = 48, kMaxPendingRolls = 8;
bool PoolClass( tf_weapon_registry::WeaponClass c );	// Pistol, Shotgun, Rifle, MarksmanRifle, SniperRifle, SubmachineGun
bool PoolSlot( tf_loadout_choice::Slot s );		// Primary, Secondary
int BuildPool( int *outWeaponIds, int max );		// the catalogue order; returns the count (<= max)
int Draw( const int *poolIds, int n, int lastId, float roll, bool &repeatForced );	// D1.3; roll in [0, 1), NaN and out of range clamped
int KnifeStageScore( int limit );			// max( 2, limit ) - 1
bool InKnifeStage( int score, int limit );		// score >= KnifeStageScore( limit )
enum class KillWhy : unsigned char { Counted = 0, NotLive, SelfOrWorld, TeamKill, Unassigned, NotKnifeAtStage };
const char *KillWhyName( KillWhy w );			// "counted", "not-live", "self-or-world", "team-kill", "unassigned", "not-knife-at-stage"
struct KillIn { bool live, killerIsOtherPlayer, teamKill, scorerAssigned; int scoreBefore, limit; bool knifeKill; };
struct KillVerdict { bool counts, reroll, entersKnifeStage, wins; KillWhy why; };
KillVerdict Judge( const KillIn &in );			// D1.6
}

// server/tf_gungame_server.h (new)
namespace tf_gungame_server
{
constexpr const char *kHostCvar = "tf_deathmatch_type";
void RegisterCvars( void );				// server/game.cpp GameDLLInit; test build: tf_dev_gungame_force, tf_dev_gungame_roll, tf_test_gungame
void BeginMap( const tf_game_mode::Resolution &res );	// InstallGameRules; logs "TFGUNGAME type=<word> why=host|bad-host match=on|off mode=<name>"
bool MatchOn( void );					// a Gun game match is running on this map
tf_deathmatch_type::DeathmatchType MatchType( void );	// Default outside TDM / FFA
void EquipSpawn( CBasePlayer *pl, const char *why );	// humans and bots (tf_loadout_server::PlayerSpawn)
bool KnifeStage( const CBasePlayer *pl );		// GunGameStanding + InKnifeStage
void OnKill( CBasePlayer *killer, const tf_gungame_rules::KillVerdict &v );	// queues a roll (at most kMaxPendingRolls)
void OnDeath( CBasePlayer *victim );			// pending rolls cleared (the modes' PlayerKilled)
void OnMatchStart( void );				// D1.12
void OnDisconnect( CBasePlayer *pl );			// the slot's memory cleared
void Frame( void );					// CHalfLifeMultiplay::Think after Mode()->Think()
int LastGun( int slot );				// the weapon id of his last draw, 0 = none (tests, task 81)
}

// server/tf_magazines_server.h (addition)
void BeginGunGame( CBasePlayer *pl );			// step 5: ResetLimits, every non-grenade type's limit 0, Limited true (humans and bots)

// server/tf_kill_mark_server.h (additions; existing functions, now declared)
bool KnifeKill( CBasePlayer *killer, entvars_t *inflictor );
#ifdef TF_DEV_TESTS
void KillPlayer( CBasePlayer *killer, CBasePlayer *victim, int hitgroup, entvars_t *inflictor, int dmgType );	// the real damage path (tf_test_gungame uses it)
#endif

// server/gamerules/tf_mode.h (changed / new)
virtual void PlayerKilled( CBasePlayer *victim, entvars_t *killer, entvars_t *inflictor ) {}
virtual bool GunGameStanding( const CBasePlayer *pl, int &score, int &limit ) const { return false; }
```

## Files to create / change

Fork (`redplane/PrimeXT`):
- New: `game_shared/tf_deathmatch_type.{h,cpp}`, `game_shared/tf_gungame_rules.{h,cpp}`, `server/tf_gungame_server.{h,cpp}`,
  `client/tf_gungame_selftest.cpp`.
- Changed: `server/gamerules/tf_mode.h`, `tf_tdm_mode.cpp`, `tf_ffa_mode.cpp`, `tf_team_round_mode.{h,cpp}`, `tf_vip_mode.cpp`,
  `multiplay_gamerules.cpp` (`PlayerKilled` passes the inflictor; `Think` calls `tf_gungame_server::Frame`; `ClientDisconnected` calls
  `OnDisconnect`), `singleplay_gamerules.cpp` (passes the inflictor), `server/gamerules/gamerules.cpp` (`InstallGameRules`: `BeginMap`),
  `server/game.cpp` (`RegisterCvars`), `server/tf_loadout_server.cpp` (`PlayerSpawn`), `server/tf_magazines_server.{h,cpp}`,
  `server/tf_kill_mark_server.{h,cpp}`, `server/bot/tf_bot_manager.cpp` (`GiveBotKit`, `RefillReserve` call), `server/CMakeLists.txt`,
  `client/CMakeLists.txt` (the two `game_shared` files and the self-test), the top `CMakeLists.txt` menu list (`tf_deathmatch_type.cpp`, for
  task 79), `TACTICAL_FORCE.md` (a short "Gun game (P15cz.1)" paragraph; the full section is task 82).
- hl: the gitlink only.

## Tests to define

Client self-test `tf_gungame_selftest` (new, `client/tf_gungame_selftest.cpp`, test build), functions and branches:
- `TestDeathmatchTypeWords`: words and labels both ways, letter case and spaces, "" / nullptr / "x" -> false and Default, `FromSaved`,
  `AppliesTo` true only for TDM and FFA.
- `TestGunGamePoolCoversCatalogue`: every catalogue row of Slot Primary / Secondary with a gun class is in `BuildPool`, in order; the shield,
  the knife, the M61, the flashbang are not; the count equals the catalogue's gun rows (26 today, not pinned as a number so a new gun passes);
  every pool gun has a `tf_magazines` row (the carry limit needs it).
- `TestGunGameDraw`: 2000 draws with a chained `lastId` never repeat and every gun appears; `lastId` outside the pool -> uniform over all; a
  one-gun pool returns it with `repeatForced`; n == 0 -> -1; NaN, negative and 1.0 rolls stay in range.
- `TestGunGameJudge`: every `KillWhy` branch; a counted kill below limit - 2 rerolls; the kill reaching limit - 1 enters the knife stage and
  does not reroll; at limit - 1 a knife kill wins, a gun kill is `not-knife-at-stage` (R1); a kill outside the live match and a team kill
  count nothing; limit 1 or 0 clamped.
- `TestGunGameKnifeStage`: `KnifeStageScore` and `InKnifeStage` at 0, limit - 2, limit - 1, limit, above.
- `TestGunGameTimeout` (pins R3 / G9 with the existing pure rules): TDM `Decide` at time-out with equal scores goes to `firstKill`
  (`time-first-kill`), no kill at all is `time-draw`; FFA `Decide` at time-out with equal frags goes to the lower reach.

Server stages `tf_test_gungame <stage>` (new, test build; a listen server with `tf_mode tdm` or `ffa`, `tf_deathmatch_type gungame`, bots),
each logs `PASS|FAIL tf_test_gungame <stage> <check>`; kills go through the real damage path
(`tf_kill_mark_server::KillPlayer( killer, victim, hitgroup, inflictor, dmgType )`, so the inflictor is real):
- `spawn`: player 1 and every bot hold the knife and exactly one pool gun, in hand; no grenade, no armour; `LastGun` set.
- `roll`: a gun kill by player 1 -> next frame a different gun in hand, score + 1; a knife kill also rolls.
- `nocount`: a suicide, a world kill (`inflictor` null), a team kill (TDM) change neither gun nor score.
- `multikill`: `tf_dev_gungame_roll 1 3` -> three `roll` lines, the last one in hand, none equal to its predecessor.
- `knife-ffa` (FFA): `tf_dev_ffa_score` puts player 1 at limit - 2; a gun kill -> limit - 1, next frame knife only, reserve 0, every ammo
  limit 0; a second gun kill in the same frame is `not-knife-at-stage` (score unchanged); a knife kill wins (`TFFFA end ... why=frag-limit`).
- `knife-tdm` (TDM): the team at limit - 2; a kill by a teammate -> every living member knife only next frame; a member who dies respawns
  knife only; a kill by the other team still rolls its killer; only a knife kill of that team wins.
- `carry`: `tf_dev_gungame_force weapon_m4a1`, roll, then `weapon_famasg2` (both 5.56 rifles of 30 rounds): the 5.56 reserve and limit
  after each roll equal the amount `GiveSpare` returned for that roll and are **equal for the two rolls** (60 / 60 today, 90 / 90 after
  task 84) and below the sum of the two guns' spare (never 120 or 180); `m_tfMagGuns` of 5.56 equals `tf_magazines::SpareRounds( gun )` of the
  current gun only; every other type's limit is 0; then `weapon_glock18`: the 5.56 limit 0 and the 9x19 limit = what `GiveSpare` returned
  (100 today, 120 after 84); a bot gets the same numbers (it is Limited). Logged `TFGUNGAME carry weapon= type= limit= reserve=` per roll.
- `join` (TDM, R2): a bot moved to the team at limit - 1 (`tf_bot_join_team` / `RequestTeam`) spawns knife only; moved back, it spawns
  with a gun.
- `default`: with `tf_deathmatch_type default` after a map reload (`MatchOn` false), a spawn gives the loadout as today (`TFLOADOUT equip`).

Existing tests that must change: **none**. The `PlayerKilled` signature change is mechanical (no test calls it directly); `tf_test_tdm`,
`tf_test_ffa`, `tf_mode_selftest`, the magazine and loadout self-tests keep passing unchanged (Default plays as today).

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `run.bat` 1600x900; short)

1. `tf_gungame_selftest` and `tf_test_gungame` all stages: 0 failed.
2. One short FFA Gun game match with 5 bots on a de_ map: `TFGUNGAME equip/roll/kill` lines, no repeat, the knife stage via
   `tf_dev_ffa_score`, the knife finish. Screenshots: a spawn gun, a re-rolled gun.
3. One short TDM Gun game match with bots: the team knife stage (`tf_dev_tdm_score`), living members stripped, a knife kill win; a
   time-out tie (`tf_dev_tdm_score 60 60` after a first kill, `tf_dev_round_time 3`) -> `why=time-first-kill`.
4. Default TDM one short match: unchanged (`TFLOADOUT equip` of the loadout, bots with their kit).
5. Real-build smoke (`scripts\smoke-map.bat`, logcheck clean) with `tf_mode tdm` and `tf_deathmatch_type gungame`.
6. If task 84 is already merged when 77 is built: the `carry` stage log shows M4A1 90, FAMAS 90, Glock 120 and an M3 roll 56
   (`tf_dev_gungame_force weapon_m3`); else task 84's evidence shows them (G23, the description's change note).

## Done when

The self-tests pass (0 failed); the evidence shows each item above; the x64 real and test builds succeed; the fork PR is merged and tagged
`tf-base-N+1`; the hl PR bumps the gitlink.
