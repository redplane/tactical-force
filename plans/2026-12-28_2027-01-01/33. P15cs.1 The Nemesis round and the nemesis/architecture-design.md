# P15cs.1: The Nemesis round and the nemesis: architecture design

- **Task:** `33. P15cs.1 The Nemesis round and the nemesis`, feature F16 (P15cs.1).
- **Depends on:** none. Fork branch `tf/p15cs1-nemesis` from the latest `tf-base-N` (440 at design time); hl branch
  `features/p15cs1-nemesis`. Own worktree and own dist. **Tasks 34-37 start from the tag that contains this task.**
- **Status: ready.** Approved under the human's standing authorisation of 2026-12-29 (goal Q1, Q3-Q10, Q12-Q16, Q20).
- **Author:** architect agent, 2026-12-29. Code read at fork `tf-base-440` (`9c6a8a25`). No production code.

## Goal

A Zombie match whose type is Nemesis turns, at the end of the countdown, a few players into nemeses (10000 HP, heal to 75 %, the zombie's speeds
and sprint, a double-damage hand that never infects, half the shove and no stagger) while everybody else stays human with his normal loadout and
magazines, and ends when every human or every nemesis is dead or the clock runs out.

## What exists (read at tf-base-440)

- `tf_zombie_type` (Classic, Survivor, Mix; `RoundKind` Classic, Survivor), `tf_zombie_type_server` (`tf_zombie_type`, `tf_zombie_type_vote`,
  `BeginMap`, `NextRoundKind`).
- `tf_zombie_class::Def` (Classic row: 2500 HP, +1000 per player up to 8000, run 250, walk 68.75, crouch 1.1, heal { 3, 3, 300 }, sprint
  { 275, 10, 20, 0 }, physKey "1" / "1s"); `FromPhysKey`, `HandModelFor`; `ClassOf( pl )` reads `CBasePlayer::m_tfZombieClass`.
- `tf_zombie_rules`: `ClampHealth` (1..8191), `HealCap` (50 %), `HealStep`, `IsLowHealth` (20 % of `max_health`), `FirstZombieCount`,
  `PickFirstZombies`, `DecideZombie`, `SidesMayHurt`, `InfectsOnHit`.
- `tf_survivor_rules`: the kind dispatchers used by the mode and the HUD (`InfectsOnHit`, `SidesMayHurt`, `Decide`, `CentreText`, `MixLine`,
  `PickText`, `SideLabel`, `KillIcon`).
- `tf_zombie_server`: `Zombify`, `SelectFirstZombies`, `SelectSurvivors`, `OnMeleeHit`, `HandDef` (sounds only, and only when the zombie sounds are
  installed), `Shove` (`tf_knockback::ZombieShove`, the stagger key `tfzk`), `Frame` (heal, low-health log), `SendState` (`TFZombie`: the kind
  byte `kindWire & 1`, the Mix bit), `KillIconFor`.
- `CZombieMode` (`server/gamerules/tf_zombie_mode.cpp`): `OnRoundReset` (previous picks, `NextRoundKind`), `OnRoundTick` (the pick branch per
  kind), `DecideRound`, `FPlayerCanTakeDamage`, `JoinsLateRound`, `OnRoundEnded` (`TFZOMBIE round-end ... kind=`).
- `game_dir/delta.lst` clientdata `health` 14 signed bits; `client/hud_panels.h` `kHealthCells = 4`, `kMaxHealthDisplay = 9999`.
- Client `tf_zombie_hud` (reads `roundKind == 1` only), `scoreboard.cpp` `RowLabel`, `tf_name_tags_client.cpp` (teammates' names).

## Decisions

| # | Decision |
|---|---|
| D1.1 | **Type and kind:** `ZombieType` = Classic 0, Survivor 1, **Nemesis 2**, Mix 3 (word `nemesis`, label `Nemesis`, `DisplayLabel` "Zombie (Nemesis)"); `RoundKind` gains **Nemesis = 2**; `RoundKindFor( Nemesis, * )` = Nemesis; `RoundKindFor( Mix, roll )` keeps Classic / Survivor 50 / 50 here (task 37 makes it thirds); `RoundKindWord` "nemesis"; `RoundAnnounce` "Nemesis round". `tf_zombie_type nemesis` is accepted by `BeginMap` (`TFZOMBIE type=nemesis why=host`). Mechanical follow-ups owned here so nothing is ever inconsistent: `tf_map_vote::kZombieKinds = (int)tf_zombie_type::ZombieType::Count` (4; `kMaxPlayStageOptions` follows), the `TFVOTE zombie-type ... counts=` log prints the 4 counts, the Create Server switch already loops `Count`. |
| D1.2 | **The nemesis class row** (`ClassId::Nemesis`, appended): name "Nemesis", code `zombie-classic`, model key `zombie`, the Classic hand model and sounds, health 10000, `firstBonusPerPlayer` 0, `firstHealthMax` 10000, run `tf_speed::kZombieClassicRunSpeed`, walk `kMinMaxSpeed`, crouch `kGhostCrouchFactor`, heal { 3, 3, 300, **capPercent 75** }, skill { Sprint, 275, 10, 20, 0 }, physKey **"2"**, physKeySkill **"2s"**, `handDamageScale` **2.0**, `shoveScale` **0.5**, `staggers` **false**, `infects` **false**, `skillGravity` **0.8** (read by task 34). The Classic row gains `capPercent 50`, `handDamageScale 1`, `shoveScale 1`, `staggers true`, `infects true`, `skillGravity 1`. `FromPhysKey`, `HandModelFor`, `tf_speed::FactorsFromKeys` (run 250 / 275, crouch +10 %) and the knife's hand model work for "2" / "2s" through the table, with no other change. |
| D1.3 | **Health on the wire:** `game_dir/delta.lst` clientdata `health` -> `DT_SIGNED \| DT_FLOAT, 15, 1.0` (max 16383; comment "P15cs.1: a nemesis has 10000 HP"); `kMaxWireHealth` 16383 (`(1 << 14) - 1`); `ClampHealth` and the client's `TFZombie` clamp follow. The HUD health field gets `tf_hud_panels::HealthCellsFor( maxHealth )` = 5 when the local living zombie's max health (from `TFZombie`, new trailing short `maxHealth`, see D1.10) is above 9999, else 4; `kMaxHealthDisplay` 99999; the layout takes the cells as an argument (default 4: every existing layout identical). |
| D1.4 | **Heal cap per class:** `HealRow::capPercent`; `tf_zombie_rules::HealCap( start, percent )` (integer `start * percent / 100`, 0 for start <= 0 or percent <= 0, percent clamped to 100); the old `HealCap( start )` = `HealCap( start, kHealCapPercent )`. `HealStep` uses `row.capPercent` (a row with 0 means `kHealCapPercent`, so an aggregate written before keeps 50). 10000 -> 7500; at 7500 nothing; 7300 -> +200 to 7500. The heal log prints the class cap. |
| D1.5 | **The pick:** at the end of the countdown of a Nemesis round, the same candidates as Classic; `count = tf_nemesis_rules::NemesisCount( n )` (= `FirstZombieCount`); `tf_nemesis_rules::PickNemeses` (= `PickFirstZombies`, previous = last Nemesis round's nemeses); each picked player is zombified in place with `Zombify( pl, ClassId::Nemesis, 10000, "nemesis" )` (armour removed by `Zombify`), nobody else changes; `PlayAppear` once. Fewer than 2 candidates: Waiting, as Classic. Log `TFZOMBIE nemesis-select living=<n> count=<k> nemeses=<ids> humans=<n-k>`. Test build: `tf_dev_nemesis_pick <index>` forces that player first; `tf_dev_nemesis_cmd` runs a console text at the pick (like `tf_dev_survivor_cmd`). `CZombieMode` keeps `m_curNem` / `m_prevNem` like the survivor arrays. |
| D1.6 | **Damage:** `tf_survivor_rules::InfectsOnHit( Nemesis, ... )` = false and `SidesMayHurt( Nemesis, zombie, human )` = true (routed to `tf_nemesis_rules`), so the hand damages through the normal knife path. `HandDef( pl, d )` always applies the class's `handDamageScale` to `slashDamage` and `stabMaxDamage` (70 / 160 for the nemesis; the scale 1 changes nothing for Classic), and the class sounds only when installed (as today). Armour takes 10 % of melee (P15ce.6, unchanged). The same side never hurts itself. |
| D1.7 | **Shove:** `tf_knockback::ShoveIn` gains `float strength = 1.0f` and `bool stagger = true` (default member values; every existing aggregate keeps its meaning). `ZombieShove` multiplies the push by `strength` after the linear share and the quarter floor (bullet / knife 2.25 m/s at 30 damage, explosion 3.0 m/s at 100) and sets `staggerUntil` only when `stagger`. `tf_zombie_server::Shove` fills them from the class row; the 0.75 s interval and the climb rule are unchanged; the log adds `scale=<s> stagger=<0\|1>`. The flashbang is unchanged (a nemesis is a zombie for `TF_FlashBlast`). |
| D1.8 | **Win:** `tf_round_rules::Why::HumansKilled` ("humans-killed", appended last). `tf_nemesis_rules::Decide`: before the pick `DecideZombie`; picked and no human alive -> Zombie / HumansKilled; picked and no nemesis alive -> Human / ZombiesEliminated; clock out with a human alive -> Human / TimeUp. A disconnect or a world death counts as dead (living counts); the round is re-checked at a disconnect as in the Survivor round. `CZombieMode::DecideRound` routes the Nemesis kind to it. Classic sounds and pictures; `TFZOMBIE round-end ... kind=nemesis`. |
| D1.9 | **Death and late joiners:** a killed human stays dead (no infection, no zombify on death: the Survivor rule); a killed nemesis waits; `JoinsLateRound` unchanged (before the pick he spawns as a human candidate, after it he spectates). Frags: the normal team-kill scoring (a nemesis kill +1, a human who kills a nemesis +1); the kill feed's hand icon through `KillIconFor` (unchanged). |
| D1.10 | **Wire (`TFZombie` kind 0):** the round-kind byte carries 0 / 1 / 2 (Nemesis); the flags byte unchanged (bit 0 Mix); **one trailing short `maxHealth`** of the receiving living zombie (-1 otherwise) for the HUD cells (an older 9-byte message: 4 cells). The client keeps the kind 0..2 (anything else Classic). |
| D1.11 | **Texts (client):** countdown "Nemesis appears in N"; at the pick (wire phase 1 -> 3 in a Nemesis round) for 3 s: a living nemesis "You are the NEMESIS", a living human "The Nemesis has appeared" (a spectator nothing); the Mix line colour for "Nemesis round" red (used by 37); the scoreboard's Zombie row "Nemesis" (the wire name stays "Zombie"); the overhead tag of a nemesis "Nemesis <name>" (`tf_nemesis_rules::TagName`, seen only by teammates as today). |
| D1.12 | **Humans:** loadout without the shield (unchanged), the normal spare / bought magazines and carry limits (no `tfsv`; `SurvivorFrame` stays Survivor-only). |
| D1.13 | Classic and Survivor rounds: no behaviour change (only the appended fields with neutral values and the log fields). |

## Database / API / Environment variables

None. No new real-game cvar (`tf_zombie_type` gains the word `nemesis`). Test build: `tf_dev_nemesis_pick` (`0`), `tf_dev_nemesis_cmd` (`""`).
Network: `TFZombie` kind byte value 2 and one trailing short; physics key `tfzm` values `2` / `2s`; `delta.lst` health 15 bits.
`tf_version.h` untouched.

## Contract

```cpp
// game_shared/tf_zombie_type.h (changed)
enum class ZombieType : unsigned char { Classic = 0, Survivor, Nemesis, Mix, Count };
enum class RoundKind : unsigned char { Classic = 0, Survivor, Nemesis };
// Word: "classic" "survivor" "nemesis" "mix"; Label: "Classic" "Survivor" "Nemesis" "Mix"; RoundKindWord adds "nemesis"; RoundAnnounce adds "Nemesis round"
// RoundKindFor: Nemesis -> Nemesis; Mix unchanged here (task 37)

// game_shared/tf_zombie_class.h (changed)
enum class ClassId : unsigned char { Classic = 0, Nemesis, Count };
struct HealRow { float delay, period; int amount; int capPercent; };	// capPercent 0 = tf_zombie_rules::kHealCapPercent
struct Def { /* ... existing fields unchanged and in place ... */
	float handDamageScale;	// P15cs.1: the hand's slash and stab damage x this (Nemesis 2)
	float shoveScale;	// P15cs.1: the zombie shove x this (Nemesis 0.5)
	bool staggers;		// P15cs.1: a shove slows him for 0.25 s (Nemesis false)
	bool infects;		// P15cs.1: his hit may infect in a Classic round (Nemesis false; documentation, the round kind decides)
	float skillGravity;	// P15cs.2: gravity x this while the skill runs (Nemesis 0.8), 1 otherwise
};
float GravityFactorFromPhysKey( const char *value );	// FromPhysKey: inSkill ? d->skillGravity : 1; nullptr / unknown 1 (used by task 34)

// game_shared/tf_zombie_rules.h (changed)
constexpr int kMaxWireHealth = 16383;			// 15 signed bits of delta.lst
int HealCap( int startHealth, int percent );		// HealCap( start ) = HealCap( start, kHealCapPercent )

// game_shared/tf_nemesis_rules.h (new, pure; client self-test and server)
namespace tf_nemesis_rules
{
constexpr int kNemesisHealth = 10000, kNemesisHealPercent = 75;
constexpr float kPickTextSeconds = 3.0f;
int NemesisCount( int living );				// tf_zombie_rules::FirstZombieCount
int PickNemeses( const int *candidates, int n, int count, const int *previous, int nPrevious, const float *rolls, int *out );	// PickFirstZombies
bool InfectsOnHit( void );				// false
bool SidesMayHurt( int attackerTeam, int victimTeam, bool self );	// a zombie on a human true; else tf_zombie_rules::SidesMayHurt
tf_round_rules::Decision Decide( const tf_zombie_rules::ZombieCounts &c, bool clockExpired );	// D1.8
int CentreText( int wirePhase, int left, char *buf, int size );	// phase 1, left >= 1: "Nemesis appears in <left>"; else tf_zombie_rules::CentreText
const char *PickText( bool isZombie, bool alive );	// alive: "You are the NEMESIS" / "The Nemesis has appeared"; else nullptr
const char *SideLabel( int team );			// 1 "Nemesis", 2 "Human", else ""
int TagName( const char *name, bool nemesis, char *out, int size );	// "Nemesis <name>" when nemesis, else the name; returns the length
}

// game_shared/tf_survivor_rules.cpp: InfectsOnHit, SidesMayHurt, CentreText, PickText, SideLabel route RoundKind::Nemesis to tf_nemesis_rules
// game_shared/tf_round_rules.h: Why gains HumansKilled (appended last); WhyName -> "humans-killed"
// game_shared/tf_knockback.h: struct ShoveIn { ...existing...; float strength = 1.0f; bool stagger = true; };

// server/tf_zombie_server.h (additions, "// ---- P15cs.1 ----")
bool IsNemesis( const CBasePlayer *pl );		// ClassOf( pl ) is the Nemesis row and alive
int SelectNemeses( const int *candidates, int n, const int *previous, int nPrevious, int *picked, int maxPicked, int forced );	// D1.5

// client/hud_panels.h
int HealthCellsFor( int maxHealth );			// > 9999 -> 5, else kHealthCells (4)
// client/tf_zombie_hud.h
int MaxHealth( void );					// from TFZombie, -1 none
```

## Files to create / change

Fork:
- create `game_shared/tf_nemesis_rules.{h,cpp}`, `client/tf_nemesis_selftest.cpp` (command `tf_nemesis_selftest`, registered next to
  `tf_survivor_selftest` in `client/hud_spread_debug.cpp`), `server/tf_nemesis_test.cpp` (command `tf_test_nemesis`, `tf_dev_nemesis_pick`,
  `tf_dev_nemesis_cmd`, registered in `server/game.cpp`; task 34 and 35 add stages to it).
- change `game_shared/tf_zombie_type.{h,cpp}`, `game_shared/tf_zombie_class.{h,cpp}`, `game_shared/tf_zombie_rules.{h,cpp}`,
  `game_shared/tf_survivor_rules.cpp`, `game_shared/tf_round_rules.{h,cpp}`, `game_shared/tf_knockback.{h,cpp}`, `game_shared/tf_map_vote.h`
  (`kZombieKinds`), `server/tf_map_vote_server.cpp` (the counts log), `server/tf_zombie_server.{h,cpp}`, `server/gamerules/tf_zombie_mode.cpp`,
  `game_dir/delta.lst`, `client/hud_panels.{h,cpp}`, `client/hud_panels_draw.cpp`, `client/tf_zombie_hud.{h,cpp}`, `client/scoreboard.cpp`,
  `client/tf_name_tags_client.cpp`, `client/CMakeLists.txt`, `server/CMakeLists.txt`, root `CMakeLists.txt` (menu gets nothing new),
  `TACTICAL_FORCE.md` (new section "Nemesis round (P15cs.1)").
- hl: the gitlink only.

## Tests to define

Client `tf_nemesis_selftest` (new, test build):
- `TestNemesisType`: words / labels of the 4 types, `FromWord( "Nemesis" )`, `DisplayLabel` "Zombie (Nemesis)", `RoundKindFor( Nemesis )`,
  `RoundKindWord` / `RoundAnnounce` of Nemesis.
- `TestNemesisClassRow`: the row values of D1.2; Classic's new fields neutral; `FromPhysKey( "2" / "2s" )`; `HandModelFor( "2" )` = Classic's;
  `FactorsFromKeys( "0", "2s", "0" ).run` = 275 / 147.5; every health and cap fits `kMaxWireHealth`.
- `TestNemesisHealCap`: `HealCap( 10000, 75 )` 7500; `HealStep` at 7500 -> 0, 7300 -> 200, 2000 -> 300; Classic `HealCap( 2500 )` 1250 still.
- `TestNemesisCountPick`: counts 0/1 -> 0, 2/8 -> 1, 9/15 -> 2, 16/29 -> 3, 30/32 -> 4; no repeats; previous skipped while enough others remain.
- `TestNemesisDecide`: the D1.8 rows; pre-pick rows equal `DecideZombie`; `WhyName( HumansKilled )`.
- `TestNemesisDamage`: never infects; zombie on human may hurt; same side never; dispatchers in `tf_survivor_rules` give the same answers.
- `TestNemesisShove`: `strength` 0.5 halves the push (bullet at 30 -> 88.6 u/s, explosion at 100 -> 118.1 u/s, at 1 damage the quarter floor
  halved), `stagger false` leaves `staggerUntil` 0; defaults unchanged.
- `TestNemesisTexts`: countdown, pick texts, `SideLabel`, `TagName`, the Mix line of Nemesis.
- `TestHealthCells`: `HealthCellsFor( 100 / 9999 / 10000 )` 4 / 4 / 5; the layout with 4 cells equals today's.

Server `tf_test_nemesis <stage>` (new, test build, `tf_mode zombie`, `tf_zombie_type nemesis`, bots added by the stage):
- `type`: `nemesis` accepted (log), `NextRoundKind` gives Nemesis every round.
- `pick`: forced counts for 2, 9 and 16 living players: nemeses on the Zombie side with 10000 HP, max health 10000, no armour, key `tfzm` "2";
  every other candidate still human with his loadout; the previous nemesis is not picked again when others remain.
- `heal`: a nemesis hurt to 7300 stands still 3 s -> 7500 and no more; at 7500 nothing; hurt to 2000 -> blink log `lowhp on` below 2000.
- `hit`: a nemesis slash on a 100 HP human with Kevlar -> 63 HP damage and no infection; a full stab kills; the kill feed icon `zombie_infect`.
- `shove`: a bullet of 30 damage -> push 88.6 u/s, no `tfzk` "1"; a frag of 100 -> 118.1 u/s.
- `death`: a killed human spectates until the next round; a killed nemesis too.
- `win`: every human dead -> zombie / humans-killed; every nemesis dead -> human / zombies-eliminated; clock -> human / time-up; the last
  nemesis disconnecting ends the round at once (human).
- `late`: a player joining after the pick spectates until the next round.
- `wire`: `TFZombie` to a nemesis carries kind 2 and max health 10000; the clientdata health of a 10000 HP nemesis arrives as 10000 (client log).
- `classic`, `survivor`: with those types the rounds behave as before (infection; survivors and `tfsv`).

**Existing tests that change (authorised by the human's standing approval; each listed in the PR):** `tf_zombie_selftest` `ClampHealth` and
`kMaxWireHealth` checks (8191 -> 16383, the line naming "14 signed bits"); `tf_survivor_selftest` `TestZombieTypeWords` (4 types, Mix is 3);
`tf_map_vote_selftest` tests that size or index the kind row with 3 (now `kZombieKinds` 4, Mix index 3; `kMaxPlayStageOptions` 9);
`tf_test_mapvote zombie-kind` reports that use the kind index of Mix; any test parsing `TFVOTE zombie-type counts=` with 3 numbers.

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `tf_mode zombie`, `tf_zombie_type nemesis`, `de_dust2_cz`)

1. Self-tests 0 failed (`tf_nemesis_selftest`, `tf_zombie_selftest`, `tf_survivor_selftest`, `tf_map_vote_selftest`, `hud_panels` test); every
   `tf_test_nemesis` stage ok.
2. Matches with 1 human client and 7 bots (1 nemesis) and with 11 bots (2 nemeses): `TFZOMBIE type`, `round-kind ... kind=nemesis`,
   `nemesis-select`, `zombify ... health=10000 why=nemesis`, `heal ... cap=7500`, `round-end` for both winners and a time-up.
3. Screenshots: "Nemesis appears in N", "You are the NEMESIS" and "The Nemesis has appeared", the 5-digit HUD health 10000, the scoreboard
   Human / Nemesis, the kill feed hand icon, a fellow nemesis's tag "Nemesis <name>".
4. `tf_zombie_type classic` and `survivor`: one round each, as before.
5. Single-player: no change. Real-build smoke (`scripts\smoke-map.bat de_dust2_cz 40` with `tf_mode zombie`, `tf_zombie_type nemesis`).

## Done when

The tests pass; the evidence shows every acceptance item; the fork PR is merged and tagged `tf-base-N+1`; the hl PR bumps the gitlink and is
merged; the tag is the start point of tasks 34-37.
