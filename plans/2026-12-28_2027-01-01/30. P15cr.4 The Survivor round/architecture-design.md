# P15cr.4: The Survivor round: architecture design

- **Task:** `30. P15cr.4 The Survivor round`, feature F13 (P15cr.4).
- **Depends on:** none (task 27's heal cap and free sprint apply to its zombies once both are merged; task 28 is not needed). Fork branch
  `tf/p15cr4-survivor` from the latest `tf-base-N` (433 at design time); hl branch `features/p15cr4-survivor`. Own worktree and own dist.
  **Task 31 builds on this branch** (see "Shared with task 31").
- **Status: ready.** Approved under the human's standing authorisation of 2026-12-29 (goal Q1-Q6, Q9 for the Mix roll).
- **Author:** architect agent, 2026-12-29. Code read at fork `tf-base-433` (`d911bbe9`). No production code.

## Goal

A Zombie match whose type is Survivor (or Mix, per round) picks a few survivors at the end of the countdown who cannot be infected and never
run out of spare ammunition, turns everybody else into a zombie at once, and ends when every survivor or every zombie is dead or the clock runs
out.

## What exists

- `CZombieMode` (`server/gamerules/tf_zombie_mode.cpp`): `OnRoundReset` (remembers the last first zombies), `OnRoundLive` (countdown 20 s),
  `OnRoundTick` (countdown sounds, the candidates = living humans in the round, `tf_zombie_server::SelectFirstZombies`, `PlayAppear`),
  `DecideRound` -> `tf_zombie_rules::DecideZombie`, `FPlayerCanTakeDamage` -> `SidesMayHurt` (a zombie never damages a human), `JoinsLateRound`
  (spawn only before the pick), `OnRoundEnded` / `SendMissionResults` (win sound and picture).
- `tf_zombie_server`: `Zombify( pl, Classic, hp, why )`, `OnMeleeHit` -> `InfectsOnHit` -> `Infect`, `SendState` (`TFZombie`: kind 0, phase,
  countdown, short health, skill state, skill tenths), `Frame`.
- Client `tf_zombie_hud` (`MsgTFZombie`, `DrawCentreText` with `tf_zombie_rules::CentreText`), `scoreboard.cpp` `TeamRowNames` ("Human",
  "Zombie"), `HUD_DrawAmmoPanel( pw, reserve, ... )` (`client/hud_panels_draw.cpp`).
- `CBasePlayerGun::SetReserveAmmo` (`game_shared/weapons/tf_gun_weapon.cpp`) is the one place a gun's reserve goes down (reload, shotgun
  shells), on the server and in the client prediction; `m_pLayer->GetOwnerPhysValue( key )` reads the owner's physics key on both sides.
- `CHalfLifeMultiplay::DeathNotice` picks the kill-feed weapon name.

## Decisions

| # | Decision |
|---|---|
| D4.1 | **The zombie type** (shared with task 31): pure `game_shared/tf_zombie_type.{h,cpp}` (server, client, menu DLLs) with `ZombieType` Classic / Survivor / Mix and `RoundKind` Classic / Survivor; host cvar **`tf_zombie_type`** (`classic` default, `survivor`, `mix`; words or labels, letter case and spaces ignored; anything else is Classic with one `TFZOMBIE type-bad` line) and the internal one-shot **`tf_zombie_type_vote`** (`""`), both registered by `server/tf_zombie_type_server.cpp` (`RegisterCvars` from `server/game.cpp`). `tf_zombie_type_server::BeginMap( zombieMatch )` runs in `InstallGameRules` right after `tf_zombie_server::BeginMap` and **before** `tf_handshake_server::Publish`: the vote's value when valid (why=voted), else the host's (why=host); it always clears `tf_zombie_type_vote`; logs `TFZOMBIE type=<word> why=<host|voted|bad-host> match=<on|off>`. |
| D4.2 | **Round kind:** `CZombieMode::OnRoundReset` asks `tf_zombie_type_server::NextRoundKind( round )`: Classic -> Classic, Survivor -> Survivor, Mix -> `RoundKindFor( Mix, RANDOM_FLOAT( 0, 1 ))` (roll < 0.5 Classic), independently every round (A8: the Mix roll lives here, task 31 shows it). Logs `TFZOMBIE round-kind round=<n> kind=<classic|survivor> type=<word>`; `tf_zombie_server::BeginRound( kind )` stores it and clears the survivors. |
| D4.3 | **Pick (Survivor):** at the end of the countdown, the same candidates as Classic; `count = tf_survivor_rules::SurvivorCount( n )` (= `FirstZombieCount`: 1 for 2-8, 2 for 9-15, 3 for 16-29, 4 from 30); `PickSurvivors` (the `PickFirstZombies` rule: random, skipping the previous round's survivors while enough others remain); every other candidate is zombified in place with the class health 2500 (`Zombify( pl, Classic, cls->health, "survivor-round" )`, no first-zombie bonus); `PlayAppear` once. Fewer than 2 candidates: Waiting, as Classic. Logs `TFZOMBIE survivor-select living=<n> count=<k> survivors=<ids> zombies=<m>`. Test build: `tf_dev_survivor_pick <index>` forces that player as the first survivor. Classic rounds call `SelectFirstZombies` exactly as today. |
| D4.4 | **Damage:** in a Survivor round `OnMeleeHit` never infects (`tf_survivor_rules::InfectsOnHit( Survivor, ... ) == false`); the hand hit is the knife's damage (slash 35, stab up to 80, armour takes 10 %: the P15ce.6 melee rule, unchanged), allowed by `FPlayerCanTakeDamage` through `tf_survivor_rules::SidesMayHurt( Survivor, zombie, human ) == true`. Same side still never hurts; humans hurt zombies as today. A killed survivor stays dead and spectates (no zombify on death); a killed zombie waits for the next round (as Classic). |
| D4.5 | **Kill feed:** `DeathNotice` uses `tf_zombie_server::KillIconFor( killer )` = `"zombie_infect"` (the hand icon) when the killer is a living zombie of a Zombie match, else the normal weapon name; the zombie gets the frag through the normal team-kill scoring. |
| D4.6 | **Win:** `DecideRound` uses `tf_survivor_rules::Decide` in a Survivor round: picked and no survivor alive -> Zombie / `Why::SurvivorsKilled` (new, appended to `tf_round_rules::Why`, name "survivors-killed"); picked and no zombie alive -> Human / ZombiesEliminated; clock out with a survivor alive -> Human / TimeUp; before the pick, as `DecideZombie`. A disconnect or a world death counts as dead (the counts are of living players); the base `ClientDisconnected` already runs `CheckRoundNow` (the developer confirms; if not, `CZombieMode` overrides it). Classic sounds and pictures. `TFZOMBIE round-end winner=... why=... kind=<classic|survivor>` (the `kind=` field appended). |
| D4.7 | **Unlimited reserve:** physics key **`tfsv`** = "1" for a living survivor of a Live Survivor round, "0" otherwise (`tf_zombie_server::SurvivorFrame`, called at the end of `Frame`, only on a change). `CBasePlayerGun::SetReserveAmmo` keeps the current reserve when `tf_survivor_rules::UnlimitedReserve( m_pLayer->GetOwnerPhysValue( "tfsv" ))` and the new value is lower (`KeptReserve`): server and prediction agree; reloads still take their time; shotgun shells too. `SurvivorFrame` also raises every carried gun's ammo type to at least one full load (`ReserveFloor( FullLoad )`) so a picked-up empty gun can reload. Grenades (`SetPlayerAmmo` in the grenade code) are not affected. Bots get the same key. The HUD draws an infinity mark instead of the reserve number while the local key is "1" (`HUD_DrawAmmoPanel`). |
| D4.8 | **Wire:** `TFZombie` kind-0 state message appends `byte roundKind` (0 Classic, 1 Survivor) and `byte typeFlags` (bit 0: the match type is Mix). The client reads them only when present (an older 7-byte message means Classic, 0). |
| D4.9 | **Texts (client, `tf_zombie_hud`):** countdown "Survivors are chosen in N" in a Survivor round (Classic keeps "Zombies appear in N"); in a Mix match a second line under the countdown and the wait text: "Classic round" / "Survivor round" (A8); at the pick of a Survivor round a living player sees "You are a SURVIVOR" or "You are a ZOMBIE" for 3 s (chosen at draw time from `IsZombie()`, started when the wire phase turns 3). The scoreboard's Special Force-slot row reads "Survivor" in a Survivor round (A7: the team name on the wire stays "Human"). |
| D4.10 | **Bots:** no bot code change: survivor bots are Human-side bots (their reserve never runs out), zombie bots hunt humans and their knife hits now damage. Shown in the evidence. |
| D4.11 | Every other Zombie rule (shield removed, speeds, knockback, blink, heal cap and free sprint of task 27, late joiners) is unchanged and applies to both kinds. Classic type: everything exactly as today (no log line changes except the appended `kind=` field). |

## Database / API / Environment variables

None. **New cvars:** `tf_zombie_type` (real game, server, `FCVAR_SERVER`, default `classic`, values `classic|survivor|mix`, read at every map
load by `tf_zombie_type_server::BeginMap`); `tf_zombie_type_vote` (real game, server, internal, `FCVAR_UNLOGGED`, default `""`, written only by
the vote's `ChangeLevel` (task 31), read and cleared at the next map load); test build `tf_dev_survivor_pick` (`0`). Network: `TFZombie` +2
bytes, physics key `tfsv`. `tf_version.h` untouched.

## Contract

```cpp
// game_shared/tf_zombie_type.h (new, pure; server, client, menu)   -- task 31 uses it, never redefines it
namespace tf_zombie_type
{
enum class ZombieType : unsigned char { Classic = 0, Survivor, Mix, Count };
enum class RoundKind : unsigned char { Classic = 0, Survivor };
constexpr ZombieType kDefaultType = ZombieType::Classic;
const char *Word( ZombieType t );		// "classic", "survivor", "mix"; "" for Count
const char *Label( ZombieType t );		// "Classic", "Survivor", "Mix"; ""
bool FromWord( const char *text, ZombieType &out );	// a word or a label, letter case and spaces ignored; false (out = Classic) otherwise
ZombieType FromSaved( const char *saved );	// FromWord or kDefaultType
RoundKind RoundKindFor( ZombieType t, float roll );	// Mix: roll < 0.5 Classic else Survivor; NaN roll Classic; Count Classic
const char *RoundKindWord( RoundKind k );	// "classic", "survivor"
const char *RoundAnnounce( RoundKind k );	// "Classic round", "Survivor round"
int DisplayLabel( ZombieType t, char *out, int size );	// "Zombie (Classic)", "Zombie (Survivor)", "Zombie (Mix)"; returns the length
}

// server/tf_zombie_type_server.h (new)
namespace tf_zombie_type_server
{
constexpr const char *kHostCvar = "tf_zombie_type", *kVoteCvar = "tf_zombie_type_vote";
void RegisterCvars( void );
void BeginMap( bool zombieMatch );	// D4.1
tf_zombie_type::ZombieType MatchType( void );	// the type of this map; Classic outside a Zombie match
tf_zombie_type::RoundKind NextRoundKind( int round );	// D4.2 (logs)
}

// game_shared/tf_survivor_rules.h (new, pure; client self-test and server)
namespace tf_survivor_rules
{
constexpr const char *kUnlimitedPhysKey = "tfsv";
constexpr float kPickTextSeconds = 3.0f;
int SurvivorCount( int living );		// tf_zombie_rules::FirstZombieCount
int PickSurvivors( const int *candidates, int n, int count, const int *previous, int nPrevious, const float *rolls, int *out );	// the PickFirstZombies rule
bool InfectsOnHit( tf_zombie_type::RoundKind k, bool phaseLive, bool attackerZombie, bool targetLivingHuman );	// Survivor: false; Classic: tf_zombie_rules::InfectsOnHit
bool SidesMayHurt( tf_zombie_type::RoundKind k, int attackerTeam, int victimTeam, bool self );	// Survivor: a zombie on a human true; else tf_zombie_rules::SidesMayHurt
tf_round_rules::Decision Decide( const tf_zombie_rules::ZombieCounts &c, bool clockExpired );	// D4.6
bool UnlimitedReserve( const char *physValue );	// "1"
int KeptReserve( int current, int wanted, bool unlimited );	// unlimited && wanted < current -> current, else wanted
int ReserveFloor( int fullLoad );		// max( fullLoad, 1 )
int CentreText( int wirePhase, int left, tf_zombie_type::RoundKind k, char *buf, int size );	// Survivor phase 1: "Survivors are chosen in <left>"; else tf_zombie_rules::CentreText
const char *MixLine( bool mixMatch, int wirePhase, tf_zombie_type::RoundKind k );	// mix and phase 1 or 2 -> RoundAnnounce( k ); else nullptr
const char *PickText( tf_zombie_type::RoundKind k, bool isZombie, bool alive );	// Survivor and alive: "You are a ZOMBIE" / "You are a SURVIVOR"; else nullptr
const char *SideLabel( int team, tf_zombie_type::RoundKind k );	// 1 "Zombie"; 2 "Survivor" (Survivor) / "Human" (Classic); else ""
const char *KillIcon( bool killerLivingZombie );	// "zombie_infect" or nullptr
}

// game_shared/tf_round_rules.h: Why gains SurvivorsKilled (appended last); WhyName -> "survivors-killed"

// server/tf_zombie_server.h (additions, in a "// ---- P15cr.4 ----" block)
void BeginRound( tf_zombie_type::RoundKind k );	// CZombieMode::OnRoundReset: the kind, no survivors; SendState to everybody (force)
tf_zombie_type::RoundKind RoundKind( void );
bool IsSurvivor( const CBasePlayer *pl );	// MatchOn, a Live Survivor round, picked, on the Human side, alive
int SelectSurvivors( const int *candidates, int n, const int *previous, int nPrevious, int *picked, int maxPicked, int forced );	// D4.3; returns the number of survivors
const char *KillIconFor( const CBasePlayer *killer );	// D4.5
void SurvivorFrame( void );			// D4.7 (end of Frame)

// client/tf_zombie_hud.h (additions)
int RoundKind( void );	// 0 Classic, 1 Survivor (from TFZombie)
bool MixMatch( void );
```

## Files to create / change

Fork:
- create `game_shared/tf_zombie_type.{h,cpp}`, `game_shared/tf_survivor_rules.{h,cpp}`, `server/tf_zombie_type_server.{h,cpp}`,
  `client/tf_survivor_selftest.cpp` (command `tf_survivor_selftest`, registered next to `TF_Zombie_RegisterSelfTest` in
  `client/hud_spread_debug.cpp`), `server/tf_survivor_test.cpp` (command `tf_test_survivor`, registered in `server/game.cpp` next to
  `TF_Zombie_RegisterTest`; also registers `tf_dev_survivor_pick`).
- change `server/gamerules/tf_zombie_mode.cpp` (round kind, the pick branch, `DecideRound`, `FPlayerCanTakeDamage`, previous survivors, the
  round-end log), `server/tf_zombie_server.{h,cpp}` (`OnMeleeHit` kind check, `SendState` +2 bytes, the P15cr.4 block, one `SurvivorFrame()`
  call at the end of `Frame`), `server/gamerules/gamerules.cpp` (`tf_zombie_type_server::BeginMap` before `Publish`), `server/game.cpp`
  (register cvars and the test), `server/gamerules/multiplay_gamerules.cpp` (`DeathNotice` icon, one line), `game_shared/tf_round_rules.{h,cpp}`
  (`SurvivorsKilled`), `game_shared/weapons/tf_gun_weapon.cpp` (`SetReserveAmmo`), `client/tf_zombie_hud.{h,cpp}`, `client/scoreboard.cpp`,
  `client/hud_panels_draw.cpp` (the infinity mark), `client/CMakeLists.txt`, `server/CMakeLists.txt`, root `CMakeLists.txt` (menu: add
  `game_shared/tf_zombie_type.cpp` for task 31), `TACTICAL_FORCE.md` (new "Survivor round (P15cr.4)" section).
- hl: the gitlink only.

**Shared with task 27 (parallel lane):** `server/tf_zombie_server.cpp` (30 edits `OnMeleeHit`, `SendState`, adds the P15cr.4 block and one
call at the end of `Frame`; 27 edits `TryUseSkill` and the heal lines of `Frame`), `client/CMakeLists.txt`, `TACTICAL_FORCE.md`. Additive
edits only; the second to merge rebases onto the new `tf-base-N`, keeps both, re-runs its self-tests and the Survivor evidence (with 27 in,
the Survivor zombies show the heal cap and the free sprint).

**Shared with task 31 (next in this lane):** `game_shared/tf_zombie_type.*` and the two cvars are created **here** with the exact contract
above; 31 reads them and writes `tf_zombie_type_vote`. 31 branches from `tf/p15cr4-survivor` (or the tag that contains it) and merges after 30.
`multiplay_gamerules.cpp`: 30 changes `DeathNotice`, 31 `ChangeLevel` (no overlap).

## Tests to define

Client `tf_survivor_selftest` (new file, test build):
- `TestZombieTypeWords`: words, labels, `FromWord` of "Survivor", " MIX ", "classic", "x" (false, Classic), nullptr; `FromSaved`; `DisplayLabel`.
- `TestRoundKindFor`: Classic / Survivor fixed; Mix 0.0 / 0.49 Classic, 0.5 / 0.99 Survivor; NaN Classic; 1000 rolls on a fixed sequence give
  both kinds 45-55 %.
- `TestSurvivorCount`: 0 / 1 -> 0, 2 / 8 -> 1, 9 / 15 -> 2, 16 / 29 -> 3, 30 / 32 -> 4.
- `TestPickSurvivors`: no repeats; previous survivors skipped while enough others remain and used when too few; 2 players -> 1.
- `TestSurvivorDecide`: the D4.6 rows, the pre-pick rows equal `DecideZombie`, `WhyName( SurvivorsKilled )`.
- `TestSurvivorDamageRules`: Survivor never infects; a zombie on a human may hurt; same side never; Classic answers equal `tf_zombie_rules`.
- `TestKeptReserve`: (60, 30, true) -> 60, (60, 30, false) -> 30, (60, 90, true) -> 90; `UnlimitedReserve( "1" )` only; `ReserveFloor`.
- `TestSurvivorTexts`: countdown texts of both kinds, `MixLine`, `PickText`, `SideLabel`, `KillIcon`.

Server `tf_test_survivor <stage>` (new, test build, `tf_zombie_type survivor`, bots added by the stage):
- `type`: the cvar words (bad value -> Classic and the log); `tf_zombie_type_vote` wins once and is cleared; `NextRoundKind` with Mix gives
  both kinds over 40 calls.
- `pick`: forced counts for 2, 9 and 16 living players (fake clients): survivors on the Human side, every other candidate a zombie with 2500;
  `tfsv` "1" for survivors only.
- `hit`: a zombie's slash on a survivor with Kevlar does the knife's damage (armour 10 %), no infection, no zombify.
- `death`: a killed survivor stays dead (spectating), not a zombie; `DeathNotice` icon `zombie_infect`; the zombie +1 frag.
- `reserve`: a survivor's reload fills the magazine and keeps the reserve; a picked-up gun reloads; an M61 throw lowers the grenade count.
- `win`: every survivor dead -> zombie / survivors-killed; every zombie dead -> human; clock -> human; the last survivor disconnecting ends it.
- `late`: a player joining after the pick spectates until the next round.
- `classic`: with `tf_zombie_type classic` the round infects as today (`tfsv` never "1").

**Existing tests that change:** none expected (new kind only; `TFZOMBIE round-end` gains a trailing field: a test parsing that line exactly
is updated and listed in the PR).

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `tf_mode zombie`, `tf_zombie_type survivor`, `de_dust2_cz`, 8 bots)

1. Self-tests 0 failed; every `tf_test_survivor` stage ok.
2. A full Survivor match with bots: `TFZOMBIE type`, `round-kind`, `survivor-select` (1 survivor of 9 = 2; ...), `round-end ... kind=survivor`
   lines for zombie wins, survivor wins and a time-up.
3. Screenshots: the countdown "Survivors are chosen in N", "You are a SURVIVOR" / "You are a ZOMBIE", the scoreboard "Survivor / Zombie", the
   HUD infinity reserve after several reloads, the kill feed's hand icon.
4. `tf_zombie_type mix` for 10 rounds: both kinds occur, "Classic round" / "Survivor round" under the countdown (also task 31's evidence).
5. `tf_zombie_type classic`: a Classic match exactly as before (infections, no survivor text).
6. Single-player: no change. Real-build smoke (`scripts\smoke-map.bat de_dust2_cz 40` with `tf_zombie_type survivor`).

## Done when

The tests pass; the evidence shows every acceptance item; fork PR merged and tagged; hl PR merged; the tag is announced for task 31.
