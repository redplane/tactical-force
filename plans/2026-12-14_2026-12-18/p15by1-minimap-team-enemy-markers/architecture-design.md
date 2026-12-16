# P15by.1: Minimap teammates in blue, enemies heard shooting in red: architecture design

- **Task:** P15by.1 (`plans/2026-12-14_2026-12-18/p15by1-minimap-team-enemy-markers/`). Feature: F15by.1.
- **Depends on:** P9 (minimap, `TFRadar`), P13q (anti-wallhack), P15i (bomb on the radar), P15ag / P15ba.9 (flashbang effect on humans and bots), P15s / P15y / P15az.7 / P15ba.1 / P15bs.2 (game plays). All merged.
- **Branches:** fork `tf/p15by1-minimap-team-enemy-markers` from the latest tag **`tf-base-267`** (hl's gitlink is still at `tf-base-266`; 267 adds only a doc line), PR into `master`, tag `tf-base-268` (or the next free one); hl `features/p15by1-minimap-team-enemy-markers` (gitlink bump, this plan, evidence). No engine, mainui, menu or content change. `tf_version.h` is not touched (the wire stays compatible, D2).
- **Status: APPROVED by the human on 2026-12-17** (revision 4: the bot news is shared with the hearer's bot teammates, D20; Q-BOTMISSION and Q-BOTHOLD defaults kept; assumptions A-HUMANHEARER and A-FLASHEDMATE in 9.2). Ready for the developer. No existing test must change (section 6.2).
- **Author:** architect agent, 2026-12-17. No production code.

## 1. Goal

In every multiplayer game play with teams the minimap shows all living teammates (bots included) as blue dots, and an enemy as a red marker only on the minimap of a living, unflashed player who was within 25 m of him when he fired a gun, for 3 s; free-for-all and other team-less modes show no player markers. A bot that would get the same reveal learns the shooter's firing position and prepares to attack it (section 10).

## 2. What exists and what changes

`server/tf_radar.cpp` (P9, P15i) sends `TFRadar` (unreliable, `tf_radar_hz` 5 Hz, complete list, 9 bytes per entry, max 64): teammates (`TFRADAR_FLAG_TEAMMATE`) and enemies spotted this tick by the client's side (`TFRADAR_FLAG_SPOTTED`); the client draws blue dots and orange diamonds (`client/hud_minimap.cpp`). Against the request:

1. **Bots are invisible to the radar.** `CTFRadar::Think` builds `players[]` from clients without `FL_FAKECLIENT`, one array for receivers, sides, teammates, spotters and candidates: a bot teammate is never a blue dot, a bot enemy never shows. **Fixed** (D1).
2. **Sight reveals enemies today.** The human: "for now, player can only be revealed when he shoots the weapon". **Removed for players** in every MP mode (D5). The sight test stays for single-player NPCs (unchanged SP) and for the P15i bomb carrier (Q-BOMBCARRIER).
3. **No shot reveal.** **Added**, as hearing: per hearer, 25 m, not shared with the team (D6, D7).
4. **Free-for-all / classic** show the enemies the player sees. **Removed** (D3).
5. **Colour**: enemies orange (1.0, 0.55, 0.1) -> **red** (D10).
6. Side identity by `m_szTeamName` string compare -> the team value; Unassigned is nobody's teammate (D4).

## 3. Decisions

| # | Point | Decision |
|---|---|---|
| D1 | Who is in the radar | Split the one array into **members** (every connected player: humans and bots, `IsPlayer()`, not HLTV/proxy) and **receivers** (members that are human clients: only they get a message, as today). Teammates, hearers and shooters come from members, so bots count everywhere. |
| D2 | Wire (unchanged layout) | `TFRadar` keeps `BYTE count`, then `count x { SHORT entindex, BYTE flags, SHORT x, y, z }`, complete list, `MSG_ONE_UNRELIABLE`, at most 64. One new flag bit **`TFRADAR_FLAG_LASTKNOWN` = 1 << 6** (bit 6 is free: 0 teammate, 1 spotted, 2 monster, 3 bomb, 4-5 bomb kind). A heard enemy is sent as **`SPOTTED | LASTKNOWN`** at the firing position: "a position from the past, frozen". The bit keeps the wire ready for a later live-spotting feature (a live entry would be `SPOTTED` alone). An older client ignores the unknown bit: no handshake or version change. |
| D3 | Game-play gate (server, authoritative) | Pure `tf_radar_rules::PolicyFor( multiplayer, hasTeams, coop )` -> `{ teammates, heardEnemies, monsters }`. MP with teams (`tf_mode::Active()->HasTeams()`: bomb defuse, team rounds, VIP, TDM): teammates + heard enemies. MP without teams (FFA, classic): **nothing for players** (approved). SP (and coop): monsters only (today's NPC sight spotting, unchanged). Bomb entries keep the P15i rule. **No client-side gate**: the server never sends player entries in a team-less mode, so nothing can leak, and the existing client test that keeps a teammate in classic (`TestParseRadarBomb`) is untouched. |
| D4 | Teammate / enemy | Pure `tf_radar_rules::RelationOf( teamA, teamB )` -> `Teammate`, `Enemy`, `None` on `tf_teams::Team` values: `Unassigned` on either side -> `None`; same -> `Teammate`; different -> `Enemy`. Only living members are shown as teammates. A receiver with no team gets no player entries. |
| D5 | No sight-based reveal of players | In MP the radar no longer runs the spotting loop over players. Nothing a player or his teammates see puts an enemy on the minimap. `SpottedBy` / `TFRadar_IsSpottedBy` / `TFRadar_IsPointSpottedBy` stay (used by `tf_bomb_vis`, the bots' `Radar` knowledge, SP NPCs and the bomb carrier entry); the bots' own knowledge is not changed by this task. A later spotting feature would add a "seen" source to the reveal book and send live `SPOTTED` entries; the book and the wire are shaped for that (D7, D2). |
| D6 | Shot = heard reveal | Hook: `CServerWeaponLayerImpl::FireBullets` (server; the path every player gun shot takes, humans and bots; a multi-pellet pull is one call, each burst round one call) calls `TFRadar_OnPlayerShot( shooter, suppressed = false )` before `TF_FireBullets`. **Every gun reveals** (no gun is silenced today, the MP7 included; no volume threshold). The `suppressed` argument is the hook for a future silencer: `tf_radar_rules::ShotIsHeard( suppressed )` returns `!suppressed`, and no caller passes `true` today. Knife, shield bash, grenade throws and the C4 do not call `FireBullets` and never reveal. At the shot, for every member H: H **hears** the shot when H is alive, `RelationOf( H, shooter ) == Enemy`, H is **not flashed** (D8), and the straight-line 3D distance from the shooter's origin to H's origin is **<= `tf_radar_shot_hear_range_m` x 39.37** (default 25 m = **984.25 u**, inclusive; walls and floors do not matter, it is hearing; the unit factor is `tf_grenade::kInchesPerMeter`, mirrored by `tf_radar_rules::kInchesPerMeter` with a `static_assert`). Each hearer gets a record **(hearer, shooter) = (time, firing origin)**; nobody else does (not his teammates). Pure: `RevealBook::NoteShot( shooter, shooterTeam, pos, now, members, n, rangeU, suppressed )` returns the number of hearers. |
| D7 | Hold, per hearer | Pure `tf_radar_rules::RevealBook`: one record per (hearer, shooter) entindex pair (33 x 33). Per tick, for a living receiver R of a team mode and each living enemy E: a record (R, E) with `now - time <= tf_radar_reveal_hold` (default **3.0 s**, approved, bounded 0..10; 0 = no reveal) -> **Heard**: one entry `SPOTTED | LASTKNOWN` at the record's firing position (it does not follow him); else **Hidden**, no entry. A new heard shot overwrites the record (new time and position: the 3 s restart). Records are dropped for a player **as hearer and as shooter** when he spawns (round restart, respawn, team change) and when he disconnects; the whole book on map change. A dead shooter is never sent; a dead receiver gets no player entries (approved). |
| D8 | Flashed hearer | A hearer who is **flashed** at the moment of the shot gets no record (the human: "a blinded player cannot detect; while flashed, a shot does not reveal the shooter to him"). A record made before he was flashed stays for its hold (he heard it). **Interpretation (Q-FLASHED):** "flashed" = the flashbang's afterimage makes him **Blind** (the bots' threshold, `tf_bot::SightAt( tf_bot::BlindLevel( now - flashAt, img, effectTime )) == Sight::Blind`, level >= 0.5) **or** his ears ring (the tinnitus muffle is active, `tf_bot::DeafAt( now, muffleEnd )`), because the reveal is now about hearing. One server helper `tf_radar_server::IsFlashed( CBasePlayer *, now )`: for a bot it asks the bot's controller (`tf_bot_manager::Find( index )` -> `SightNow( now ) == Blind || DeafNow( now )`); for a human it uses new `CBasePlayer` fields `m_flTfFlashAt`, `m_flTfFlashImg`, `m_flTfFlashT` recorded in `CBasePlayer::TF_ApplyFlash` with the same "longer remaining wins" rule the bots use (`tf_flashbang::NewFlashWins`), with the existing `m_flFlashMuffleEnd`; reset on spawn. Pure `tf_radar_rules::FlashBlocksHearing( blind, deaf )` = `blind || deaf`. |
| D9 | Dead / spectating receivers | A dead receiver gets an empty player list (approved; bomb entries keep the P15i rule: dead clients get none). A dead player hears nothing (D6). |
| D10 | Client parse and draw | `CMinimapMarkers::ParseRadar` unchanged. `Collect`: a `SPOTTED` entry with `LASTKNOWN` becomes a `SpottedEnemy` marker with the new field `lastKnown = true` and **keeps the message origin** (never the PVS entity origin, which would make a frozen marker follow the enemy when he is also in the client's packet); a `SPOTTED` entry without the bit (SP NPCs, the bomb carrier) behaves as today. Draw (`hud_minimap.cpp`): teammate dot blue (unchanged colour, now the named constant `kTeammateRgb` 0.25 / 0.55 / 1.0); enemy diamond **red** (`kEnemyRgb` 0.95 / 0.18 / 0.15) with the dark outline, for every enemy marker (heard players, SP NPCs, the spotted carrier). Enemies outside the disc stay hidden (not pinned), as today. The C4 square (red-orange, P15i) keeps its colour and offset; the evidence judges it next to a red diamond, yellow is the fallback (approved). |
| D11 | Rate and budget | Unchanged 5 Hz (`tf_radar_hz`): a heard marker appears within 0.2 s of the shot. Bandwidth: at 32 players at most 31 player entries + bomb entries <= 300 bytes per message, about 1.5 KB/s per human client. CPU: lower than today: the per-player spotting traces are gone in MP; a shot costs one distance check per member (no trace); the bomb-carrier test stays as today. |
| D12 | Logs (both builds, `at_aiconsole`) | Server: `TFRADARREVEAL hearer=<entindex> target=<entindex> state=<heard|hidden> why=<shot|expired|spawn|death|disconnect>` on every change per (hearer, target); `TFRADARPOLICY mode=<name> teammates=<0|1> enemies=<0|1> monsters=<0|1>` when the policy changes. Test build only, `tf_dev_radar_log 1`: `TFRADARHEAR shooter=<i> hearer=<i> dist=<m.mm>m result=<heard|far|flashed|dead|teammate|unassigned|suppressed>` per shot and member. Client (developer 1): `TFRADARRX players teammates=<n> enemies=<n>` when the counts change. |
| D13 | Test build tools | `tf_test_radar <client#> enemy_lastknown` (hand-made `SPOTTED | LASTKNOWN` entry 350 u ahead). `tf_test_radar_shot <shooter#>`: runs the real `TFRadar_OnPlayerShot` for that player at his position (no bullet), so a run can reveal on demand. `tf_test_radar_audit`: for every human receiver it checks the last list it was sent (kept per client in the test build) and prints `PASS` / `FAIL` per check and a summary: no entry for a dead or Unassigned player; in a team-less MP mode no player entry; every teammate entry is a living same-team member and every living same-team member has one; **every enemy entry has a (receiver, shooter) record within the hold, the shooter is a living enemy, and the record's test-build trace (distance <= the range, receiver alive and not flashed at the shot) holds**; no other enemy entry except a bomb carrier allowed by `tf_bomb_vis` (the anti-wallhack check). `tf_dev_radar_log` (cvar, 0 / 1). |
| D14 | SP / MP parity | Implemented once in the shared radar (no rules-class code). SP has no teams and no other players (bots are MP only, the documented exception), so in SP the policy reduces to today's NPC sight spotting with the red colour; MP covers the team modes, FFA and classic. Evidence covers SP and MP. |

## 4. Contract

New pure module `game_shared/tf_radar_rules.{h,cpp}` (no engine calls; built into the client and the server like `tf_radar_order`):

```
namespace tf_radar_rules
{
constexpr int kFlagTeammate = 1 << 0, kFlagSpotted = 1 << 1, kFlagMonster = 1 << 2, kFlagBomb = 1 << 3, kFlagLastKnown = 1 << 6;
constexpr int kMaxPlayers = 32;
constexpr float kInchesPerMeter = 39.37f;		// = tf_grenade::kInchesPerMeter (static_assert in tf_radar.cpp)
constexpr float kDefaultHearRangeM = 25.0f;		// 984.25 u
constexpr float kDefaultHold = 3.0f;

struct Policy { bool teammates; bool heardEnemies; bool monsters; };
Policy PolicyFor( bool multiplayer, bool hasTeams, bool coop );

enum class Relation : unsigned char { None = 0, Teammate, Enemy };
Relation RelationOf( int teamA, int teamB );		// tf_teams::Team values; 0 (Unassigned) on either side -> None

float HearRangeUnits( float metres );			// metres x kInchesPerMeter, negative -> 0
bool ShotIsHeard( bool suppressed );			// !suppressed (the future silencer hook)
bool FlashBlocksHearing( bool blind, bool deaf );	// blind || deaf

enum class HearResult : unsigned char { Heard = 0, Far, Flashed, Dead, Teammate, Unassigned, Suppressed, Self };
const char *HearResultName( HearResult r );
struct Member { int index; int team; bool alive; bool flashed; float pos[3]; };
HearResult Hears( const Member &hearer, int shooter, int shooterTeam, const float shotPos[3], float rangeU, bool suppressed );

enum class EnemyState : unsigned char { Hidden = 0, Heard };	// a later spotting feature adds Live
const char *StateName( EnemyState s );			// "hidden", "heard"

class RevealBook
{
public:
	void Reset();								// map change
	void Forget( int player );						// as hearer and as shooter: spawn, disconnect
	// every member that Hears() the shot gets a record (hearer, shooter); returns how many; results[] (optional) gets each member's result
	int NoteShot( int shooter, int shooterTeam, const float pos[3], float now, const Member *members, int n, float rangeU, bool suppressed, HearResult *results );
	EnemyState Classify( int hearer, int shooter, float now, float hold, float outPos[3] ) const;
private:
	struct Rec { float time = -1.0f; float pos[3] = { 0, 0, 0 }; };
	Rec m_heard[kMaxPlayers + 1][kMaxPlayers + 1];				// [hearer][shooter]
};
}
```

Classify branches (each a self-test): out-of-range hearer or shooter -> Hidden; no record -> Hidden; `hold <= 0` -> Hidden; `0 <= now - time <= hold` -> Heard at the record's position; a record newer than `now` (map time reset) -> Hidden; older than the hold -> Hidden.

`server/tf_radar.h` (changed):

```
#define TFRADAR_FLAG_LASTKNOWN	(1 << 6)	// P15by.1: an enemy entry at a position from the past (the shot he was heard firing), frozen
void TFRadar_OnPlayerShot( CBasePlayer *shooter, bool suppressed = false );	// from CServerWeaponLayerImpl::FireBullets
void TFRadar_OnPlayerSpawn( CBasePlayer *pl );					// from CBasePlayer::Spawn
void TFRadar_OnPlayerDisconnect( edict_t *e );					// from ClientDisconnect
namespace tf_radar_server { bool IsFlashed( CBasePlayer *pl, float now ); }	// D8
```

`CTFRadar` gains `tf_radar_rules::RevealBook m_book` and the last `Policy` (for the log); `Think` follows D1, D3 to D9. Server cvars (registered in `TFRadar_RegisterCvars`, real game and test build, `FCVAR_SERVER`): **`tf_radar_shot_hear_range_m` "25"** (metres, bounded 0..200; 0 = no shot is heard) and **`tf_radar_reveal_hold` "3"** (seconds, bounded 0..10). (The earlier `tf_radar_shot_reveal` is dropped.) Test build: `tf_dev_radar_log`, `tf_test_radar_shot`, `tf_test_radar_audit`.

`server/player.h`: `float m_flTfFlashAt = -100.0f, m_flTfFlashImg = 0.0f, m_flTfFlashT = 0.0f;` (D8; not saved, reset in `Spawn`).

`client/minimap_markers.h`: `MinimapMarker` gains `bool lastKnown;` (false for every other marker). `MinimapMath` gains `constexpr float kTeammateRgb[3] = { 0.25f, 0.55f, 1.0f }; constexpr float kEnemyRgb[3] = { 0.95f, 0.18f, 0.15f };`.

## 5. Database / API / Environment variables

- Database: none. HTTP API: none. Environment variables: none (evidence runs use the existing `TF_LOADOUT_DIR`, `TF_NO_MOUSE`, `TF_EXPECT_KIND`, `TF_INSTANCE`).
- Network message: `TFRadar` gains the flag bit of D2 (no new message, no size change).
- Server cvars: `tf_radar_shot_hear_range_m`, `tf_radar_reveal_hold`. Test build: `tf_dev_radar_log`, `tf_test_radar_shot`, `tf_test_radar_audit`, `tf_test_radar ... enemy_lastknown`.

## 6. Tests to define

### 6.1 New tests (test build only, `#ifdef TF_DEV_TESTS`)

`client/minimap_selftest.cpp` (`tf_minimap_selftest`), new functions (add `game_shared/tf_radar_rules.cpp` to `client/CMakeLists.txt` and `server/CMakeLists.txt`):

- `TestRadarPolicy`: MP + teams -> teammates and heard enemies, no monsters; MP without teams (FFA, classic) -> nothing; SP -> monsters only; coop without teams -> monsters only; coop with teams -> all three.
- `TestRadarRelation`: 1/1, 2/2 -> Teammate; 1/2, 2/1 -> Enemy; Unassigned on either or both sides -> None; out-of-range values -> None.
- `TestHearRange`: `HearRangeUnits( 25 )` == 984.25 (+-0.01); 0 -> 0; negative -> 0.
- `TestHears` (shooter team 1 at the origin, range 984.25): an enemy at 20 m -> Heard; at exactly 984.25 u -> Heard; at 30 m -> Far; at 20 m but dead -> Dead; flashed -> Flashed; on the shooter's team -> Teammate; Unassigned -> Unassigned; the shooter himself -> Self; `suppressed` -> Suppressed; range 0 -> Far at 1 u; the distance is 3D (20 m horizontally and 20 m up = 28.3 m -> Far); `ShotIsHeard( false )` true, `( true )` false; `FlashBlocksHearing` all four combinations.
- `TestRevealBookShot` (the scenario): shooter S (team 1) fires; hearer A (team 2) at 20 m, A's teammate B (team 2) at 30 m, C (team 2) at 5 m flashed, D (team 2) at 10 m dead, E (team 1, S's teammate) at 5 m: `NoteShot` returns 1; Classify( A, S ) Heard at the firing position; ( B, S ), ( C, S ), ( D, S ), ( E, S ) Hidden; the results array holds Heard, Far, Flashed, Dead, Teammate.
- `TestRevealBookHold`: Heard at +0 s, +3.0 s; Hidden at +3.01 s; a second heard shot at +2 s from a new position -> Heard at the new position until +5 s; a second shot A does not hear (he is far now) does not refresh A's record; hold 0 -> Hidden; a record in the future -> Hidden; `Forget( S )` clears S as shooter, `Forget( A )` clears A as hearer; `Reset` clears all; hearer or shooter 0, 33, -1 -> Hidden and no out-of-bounds write by `NoteShot`.
- `TestParseRadarLastKnown`: `SPOTTED | LASTKNOWN` -> one `SpottedEnemy` with `lastKnown` true and the message origin; `SPOTTED` alone -> `lastKnown` false; `TEAMMATE | LASTKNOWN` -> a Teammate with `lastKnown` false (the bit only applies to enemies); bit 7 and other unknown bits ignored.
- `TestMarkerColours`: `kTeammateRgb` blue-dominant (b > r, b > g), `kEnemyRgb` red-dominant (r > 0.8, g and b < 0.3).

Server (test build): `tf_test_radar_audit`, `tf_test_radar_shot`, `tf_dev_radar_log` (D13), used by the evidence runs.

### 6.2 Existing tests that must change

None. The wire layout is unchanged, a fresh `CMinimapMarkers` behaves as before for every existing flag combination, there is no client gate (D3), and `tf_bomb_rules::RadarBombFlags` and `TFRadar_IsSpottedBy` are unchanged. `tf_minimap_selftest`, `tf_bomb_selftest` (`TestRadarBombFlags*`, `TestRadarOrder`), `tf_mode_selftest`, `tf_bot_selftest` and the flashbang tests (`tf_grenade_selftest`) must still pass unchanged. The bot part (section 10) adds one rule to `tf_bot::Memory::Note` (a `Server` note does not replace a fresh `Radar` entry); no existing `tf_bot_selftest` case covers a `Server` note over a `Radar` entry, so none changes (checked: the `Server` cases note over empty, `Server` and fresh `Seen` entries only).

New bot tests: section 10.4.

### 6.3 Evidence (test build in the worktree's own dist, never the human's `dist\x64`; `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `scripts\run.bat`, 1600x900; never kill the human's game)

1. Self-tests: `tf_minimap_selftest`, `tf_bomb_selftest`, `tf_mode_selftest`, `tf_bot_selftest`, `tf_grenade_selftest`: 0 FAIL (log extracts).
2. **TDM with bots** (`+maxplayers 10 +tf_mode tdm +tf_bot_quota 8 +map de_dust2_cz`, `tf_dev_radar_log 1`): screenshots of the minimap with the blue dots of the bot teammates spread over the map (some pinned on the rim). An enemy bot firing at about 20 m from the human (play, or `tf_test_radar_shot <bot#>`): a red diamond at the firing position, `TFRADARHEAR ... result=heard`, `TFRADARREVEAL ... state=heard why=shot`, gone after 3 s (`why=expired`). An enemy bot firing at about 30 m: `result=far`, no marker. Enemies in plain view who do not shoot: no marker (the sight rule is gone). `tf_test_radar_audit` PASS several times during play.
3. **Per hearer, not shared:** a second human client (`TF_INSTANCE=b`, joined to the same team) stands farther than 25 m from the shooter while the first stands within 20 m: the first client's log and minimap show the marker, the second's do not (`result=far` for him), audit PASS on both.
4. **Flashed hearer:** the human throws a flashbang at his own feet (`tf_test_give weapon_flashbang`), then within 25 m `tf_test_radar_shot <enemy bot#>` while flashed: `result=flashed`, no marker; the same shot after the flash has worn off: marker.
5. **Default game play (team rounds):** `+maxplayers 10 +tf_bot_quota 8 +map fy_dust_c11` (`tf_dev_melee_only 0` so the bots carry guns) and `de_dust2_cz` (bomb defuse): the same checks across a round restart (records dropped, `why=spawn`); on de_ the C4 square at a red diamond (the Special Force view of a spotted carrier) and on a teammate carrier's dot, to judge the C4 colour.
6. **FFA:** `+tf_mode ffa +tf_bot_quota 6`: bots in view and firing nearby: no dots, no diamonds; `TFRADARPOLICY ... teammates=0 enemies=0`; audit PASS. Same with `tf_mode classic`.
7. **Dead:** after dying in team rounds the minimap shows no player markers, and shots near the body log `result=dead`.
8. **SP:** an SP map with an `npc_blackops`: the NPC the player sees is a red diamond, nothing else changed; no `Host_Error`.
9. Real-build smoke: `scripts\build-game.bat x64`, an SP map and a listen server with bots in TDM: blue dots, a red diamond after a nearby enemy shot, no `Host_Error`.

Screenshots are checked by eye before they are reported (the human's rule), kept small, not committed if large.

## 7. Files to create / change (fork `game/primext`)

- **New** `game_shared/tf_radar_rules.h`, `game_shared/tf_radar_rules.cpp` (section 4).
- `client/CMakeLists.txt`, `server/CMakeLists.txt`: add `game_shared/tf_radar_rules.cpp`.
- `server/tf_radar.h`, `server/tf_radar.cpp`: D1, D3 to D9, D12, D13 (members / receivers, `RelationOf`, `PolicyFor`, the book, the hooks, `IsFlashed`, the cvars, the logs, the audit and test commands; the MP player spotting loop removed, the SP monster loop and the bomb carrier test kept).
- `server/server_weapon_layer_impl.cpp`: `FireBullets` calls `TFRadar_OnPlayerShot( m_pWeapon->m_pPlayer )` before `TF_FireBullets`.
- `server/player.h`, `server/player.cpp`: the three flash fields; `TF_ApplyFlash` records them (`NewFlashWins`); `Spawn` resets them and calls `TFRadar_OnPlayerSpawn( this )`.
- `server/client.cpp`: `ClientDisconnect` calls `TFRadar_OnPlayerDisconnect( pEdict )`.
- `client/minimap_markers.h`, `client/minimap_markers.cpp`: `lastKnown`, the colour constants, `Collect` (D10), the `TFRADARRX players` log.
- `client/hud_minimap.cpp`: red enemy diamond, colours from the constants; the comment "spotted enemies (orange diamonds)" updated.
- `client/minimap_selftest.cpp`: the tests of 6.1.
- `TACTICAL_FORCE.md`: the Radar section (flag 64, members include bots, the policy per game play, no sight reveal of players, the heard-shot rule with 25 m / per hearer / flashed / dead, the 3 s hold, the cvars, the colours, the test commands, the logs) and the P15i line "on the orange diamond" -> red.

Bot part: see section 10.5.

hl repo: the gitlink bump, this folder (`implementation-plan.md` by the developer, `evidence/`).

## 8. Done when

The fork PR is merged and tagged, the hl PR bumps the gitlink; the test and real builds are clean (x64); every self-test of 6.1 passes and the suites of 6.2 pass unchanged; the evidence of 6.3 is in `evidence/` with the screenshots checked; the bot tests and evidence of section 10 pass; the design was approved by the human on 2026-12-17.

## 9. Questions

### 9.1 Answered by the human (2026-12-17)

| # | Question | Answer |
|---|---|---|
| Q-SPOT | What is "detected by my teammate"? | **No sight-based reveal for now**: an enemy is revealed only when he shoots. The live-seen marker and the team-sight / last-known-after-sight logic are dropped; the design stays open to a later spotting feature (D2, D5, D7). |
| Q-SUPPRESSED | Does a suppressed gun reveal? | There is no silenced weapon for now: **every gun shot reveals**, the MP7 included. A `suppressed` hook stays for future silencers (D6). |
| Q-SHOTRANGE | Range and sharing of the shot reveal | **Heard, not seen**: only an enemy within **25 m** (984.25 u) of the shooter, alive and not flashed, and only on **his own** minimap, not shared with his team (D6, D7). |
| Q-FLASH | Does a flashed player detect? | **No**: while flashed, a shot does not reveal the shooter to him (D8; see Q-FLASHED). |
| Q-HOLD | Hold time and look | **3 s**, frozen at the firing position, red; each new qualifying shot restarts it (D7, D10). |
| Q-DEAD | Dead teammates, dead / spectating player | Dead players never shown; a dead or spectating player's minimap shows **no** player markers (D9). |
| Q-CLASSIC | Classic mode | Behaves like **FFA**: no player markers (D3). |
| Q-BOMBCOLOUR | C4 square next to a red diamond | **Keep** the C4 colour, judged on screenshots; yellow as the fallback (D10). |
| Q-SP | Single-player | **Unchanged** apart from NPC diamonds turning red (D3, D14). |
| - | Teammates; FFA | Teammates (humans and bots) always blue dots in team modes; FFA shows none (D1, D3). |
| Q-FLASHED | What makes a hearer "flashed"? | **Blind afterimage OR ears still ringing** (the proposed default, 2026-12-17; D8). Applies to human and bot hearers alike. |
| Q-BOMBCARRIER | The P15i sight rule for the bomb carrier on a Special Force minimap | **Keep P15i as is** (2026-12-17). |

| Q-BOTINTERP | The bot requirement's reading (section 10.1). | **Share with team** (2026-12-17): when a bot hears a shot under the hearing rule, every living, unflashed bot teammate of that hearer also gets the firing position and the shooter (the same `Radar` entry, same 3 s fresh / 8 s memory). The trigger is a bot hearer; human minimaps are unchanged (D20). |
| Q-BOTMISSION | A bot with a mission task hears (or is told of) a shot within 25 m. | **Default kept** (2026-12-17): it only turns its view toward the shot and keeps its task; applies to shared news too. |
| Q-BOTHOLD | How long a bot keeps the heard shot. | **Default kept** (2026-12-17): 3 s fresh news, 8 s in memory, the walk it starts lasts at most 8 s. |

### 9.2 Stated assumptions (recorded by the architect; the developer flags them if evidence shows a problem)

| # | Assumption | Chosen |
|---|---|---|
| A-HUMANHEARER | Does a **human** hearer inform his bot teammates? | **No.** The human only asked for bots to share; the trigger of the team share is a bot hearer. A human hearer gets his minimap marker and nothing else (his bot teammates learn the shot only if one of them hears it). |
| A-FLASHEDMATE | Does a flashed bot teammate get the shared news? | **No**, not while flashed (Blind or ears ringing), consistent with "a blinded player cannot detect". He is not told later either (the share happens at the shot only). |

## 10. Bots learn a heard shooter's position, shared with their bot team (added by the human, 2026-12-17)

The human: "for BOT, I want that when a player or bot shoots and he could be detected in the minimap, BOT will know the shooter position so that BOT can prepare for attack."

### 10.1 Interpretation (Q-BOTINTERP)

Whenever a shot would put the shooter on a hearer's minimap under the rule of D3 / D6 / D8, that is:
- a multiplayer game play with teams;
- the hearer is a living enemy of the shooter;
- the hearer is within `tf_radar_shot_hear_range_m` (25 m) in 3D;
- the hearer is not flashed (Blind or ears ringing);

and that hearer is a **bot**, the bot learns at once **who** fired and **from where** (the exact firing origin). It then prepares to attack: its view leads toward that position, and, when it is not fighting an enemy it sees and has no mission task (Q-BOTMISSION), it walks to that position.

- **Shared with the bot's team (Q-BOTINTERP, human 2026-12-17: "Share with team"):** when at least one bot hears the shot, every **living, unflashed bot teammate** of that hearer, wherever he is, gets the same news (shooter and firing position) and reacts the same way (D20). The share is between bots only: a human hearer does not inform his bot teammates (assumption A-HUMANHEARER), a flashed bot teammate is not told (A-FLASHEDMATE), the team that heard nothing gets nothing, and no human minimap changes (the marker stays only on the hearing human's own minimap, D7).
- **Free-for-all and classic:** nothing new (no minimap reveal there).
- **Single-player:** no bots, no change.
- **No networking:** bots already receive hidden positions (P13q culls only for human clients), so this is AI behaviour only.

### 10.2 What the bots do today (read from `server/bot/`, `game_shared/bot/`)

- **Knowledge model** (`tf_bot::Memory`, `game_shared/bot/tf_bot_knowledge.h`): 16 entries `{ ent, KnowSource, pos, time, firstSeen }`, filled only by `tf_bot_perception::Update` (10 Hz). Sources: `Seen` (cone `tf_bot_fov` + trace; the **only** source that allows aiming and firing, `CanAimAt`), `LastSeen`, `Radar` (**unused since Q-B12**, forgotten after 8 s), `Heard` (one entry, forgotten after 5 s), `Hit`, `Bomb`, `Team`, `Server`.
- **`Server` (lenient bots, Q-B12):** every tick the bot notes the exact position of the nearest 8 living enemy players (`kServerKnowMax`), forgotten after 0.5 s, and pre-aims (`Percept::preAim`) toward the nearest one within 1500 u. In the non-roam modes (team rounds, bomb defuse, VIP) a bot with no role hunts the newest such entry (`NewsStartsHunt( Server, roleNone, roam=false )`). In the roam modes (TDM, FFA, classic, `tf_bot_roam_server::Active`) a `Server` entry never starts or steers a hunt (P15bc.2).
- **Bots already hear gunfire, roughly.** `Heard` reads `CSoundEnt` combat sounds:
  - Reach is `m_iWeaponVolume x hearing`: rifles and SMGs 600 u x 0.6..1.0 = 9 to 15 m; shotguns 1000 u; pistols and snipers 2048 u, 31 to 52 m.
  - The position carries a +-10 % error and **no shooter identity** (`ent = -1`, one shared entry). Nothing is heard while the ears ring (`DeafNow`).
  - Like every non-`Seen` news it starts a hunt (walk to the noise, at most 8 s, once per news) when the bot is not fighting, not on a mission, and the news is newer than its last hunt.
- **The gap:**
  - A rifle shot at 20 m is not heard at all (beyond 15 m).
  - A heard shot gives no shooter and a blurred position.
  - In team rounds the newest `Server` entry (time = now each tick) always wins `Memory::Best`, so a heard shot rarely steers anything.
  - The pre-aim always looks at the nearest enemy, not at the one who just fired.

### 10.3 Decisions

| # | Point | Decision |
|---|---|---|
| D15 | Where the bot gets it | The same hook as the minimap: `TFRadar_OnPlayerShot` runs `RevealBook::NoteShot` over all members (D6). For each member whose result is `Heard` and who is a bot (`FL_FAKECLIENT`), it calls new `tf_bot_manager::OnShotHeard( int botIndex, int shooterIndex, const Vector &firingPos, float now, float dist )`, which notes it in that bot's memory. One rule, one place: the bot hears exactly what a human in its seat would see on his minimap (flashed = `tf_radar_server::IsFlashed`, Blind or deaf, D8). Only called when `PolicyFor(...).heardEnemies` is true (team game plays), so FFA, classic and SP never call it. The existing noisy `Heard` path stays unchanged (it covers non-gun noises and the longer pistol and sniper reports). |
| D16 | Which knowledge source | Reuse **`KnowSource::Radar`** ("the minimap shows him", unused since Q-B12): `Memory::Note( shooter, KnowSource::Radar, firingPos, now )`. No new enum value, so the existing enumerations and tests (`tf_bot_selftest` lists every source) stay. It inherits the existing behaviour of `Radar`: never aimed at or fired at (`CanAimAt` needs `Seen`); forgotten after 8 s (`kForgetSeen`); eviction rank 2 (above `Server` and `Heard`); a fresh own sighting is never downgraded by it; `NewsStartsHunt( Radar )` is true in every mode; `HuntFollows( Radar )` is false (the hunt goes to the firing position, it does not track him); the grenade, cover and spacing code ignore `Radar` entries as they ignore `Server` (no grenade is thrown at a heard position through this rule; `Heard` keeps its grenade use). |
| D17 | Keep it against the 10 Hz `Server` note | `Memory::Note` keeps one entry per entity, and the `Server` source re-notes the nearest 8 enemies every tick, which would overwrite the `Radar` entry within 0.1 s. New rule in `Memory::Note`: **a `Server` note does not replace a `Radar` entry younger than `kRadarShotFresh`** (new constant `tf_bot::kRadarShotFresh = 3.0f`, the minimap hold, Q-BOTHOLD). After 3 s the `Server` note replaces it as today. Pure, in `game_shared/bot/tf_bot_knowledge.cpp`. |
| D18 | "Prepare for attack" | **(a) View:** in `tf_bot_perception::Update`, after the `Server` pre-aim, the newest `Radar` entry younger than `kRadarShotFresh` replaces the pre-aim target (`preAimPos` = firing position + 20 u up, no 1500 u limit). The bot's view then leads toward the shooter while it moves (the existing pre-aim: up to 60 degrees off the walk direction), so it faces him when he comes into sight. A `Seen` enemy still wins (pre-aim only applies with no sighting). **(b) Move:** in the brain's no-fight branch (`tf_bot_brain.cpp`, where `Memory::Best` news starts a `HuntEnemy`), fresh shot news is checked **first**. New pure `const Entry *tf_bot::FreshShotNews( const Memory &m, float now, float after )` returns the newest `Radar` entry with `now - time <= kRadarShotFresh` and `time > after` (`after` = `m_huntDoneAt`). If one exists, it starts the hunt to its position (`m_huntPos`, `m_huntUntil = now + 8`, `m_huntEnt = shooter`) instead of the `Best` pick. This also applies in the roam modes (TDM) and **skips the 4 s "not right after a hunt" wait**, since a new shot is new news. The existing gates stay: a bot fighting a `Seen` enemy keeps fighting; a bot on a mission task (Q-BOTMISSION default) only gets the view of (a). **(c)** A new heard shot while hunting an older one re-targets the hunt to the newer firing position. **(d) Firing** is unchanged: only at a `Seen` enemy after its reaction time (Q-B13). |
| D19 | Logs (both builds, `at_console` like the other `TFBOT` lines) | `TFBOT shot-heard slot=<bot> shooter=<i> dist=<m.m>m via=<heard|team:<hearer slot>> action=<hunt|preaim|mission|fighting>` once per shot per bot that gets the news (`via=team:<n>` for a shared one), plus the existing `TFBOT` hunt lines. `tf_dev_bot_knows <bot>` (exists) lists the `Radar` entry. |
| D20 | Share with the bot team | In `TFRadar_OnPlayerShot`, after the hearing pass: if at least one **bot** member's result is `Heard`, every other bot member B with `RelationOf( B, hearer ) == Teammate`, B alive and `!IsFlashed( B, now )`, that did not hear it himself, also gets `OnShotHeard( B, shooter, firingPos, now, dist )` with the same firing position (one news per bot per shot, even when several of its teammates heard it). Pure: `int tf_radar_rules::ShareShotNews( const Member *members, int n, const HearResult *results, const bool *isBot, bool *outTold )` marks every bot that gets the news (`Heard` bots and their living, unflashed, same-team bot teammates; humans never, A-HUMANHEARER) and returns the count; `Member::flashed` covers A-FLASHEDMATE. The human minimap book (`RevealBook`) is not touched by the share, so no human sees a marker he did not hear. Mission bots that are told only turn toward it (Q-BOTMISSION). |

### 10.4 Tests (test build, `#ifdef TF_DEV_TESTS`)

`client/tf_bot_selftest.cpp` (`tf_bot_selftest`), new functions:
- `TestShotNewsMemory`:
  - A `Radar` note for ent 5 at t=10, then `Server` notes for ent 5 at 10.1, 12.9 and 13.0: the entry keeps `src == Radar` and the firing position.
  - A `Server` note at 13.01 replaces it (src `Server`, new position).
  - A `Radar` entry is never `CanAimAt`.
  - A fresh `Seen` of ent 5 still replaces the `Radar` entry.
  - A second `Radar` note (a new shot) at 11 moves the position and restarts the 3 s.
- `TestFreshShotNews`:
  - None in an empty memory, and none with only `Server` / `Heard` / `Seen` entries.
  - With two `Radar` entries it returns the newest.
  - None when the newest is 3.01 s old.
  - None when its time is not newer than `after`, including `after` equal to the entry time.

`client/minimap_selftest.cpp` (the hearing rule the bots share, through `tf_radar_rules`), new function `TestBotShotNews`, on the scenario of `TestRevealBookShot` with every member a bot:
- The bot at 20 m is the only one in `results` with `Heard` (it gets the news).
- The bot at 30 m is `Far`, the flashed bot `Flashed`, the teammate of the 20 m hearer (team 2, at 30 m) `Far`, the shooter's teammate `Teammate`.
- Pure `tf_radar_rules::BotGetsShotNews( const Policy &, HearResult )` is true only for `heardEnemies && Heard`, so false under the FFA / classic and SP policies.

New function `TestShareShotNews` (`tf_radar_rules::ShareShotNews`), shooter S team 1:
- Hearer bot H (team 2) at 20 m, bot teammate T (team 2) at 40 m: both told (H heard, T shared); returns 2.
- A flashed bot teammate F (team 2) at 40 m: not told.
- A dead bot teammate (team 2): not told.
- The shooter's team (team 1 bots, near or far): nobody told (the non-hearing team gets nothing; S's teammates are never told of S).
- No bot hears (every team 2 bot beyond 25 m): nobody told.
- Only a **human** of team 2 hears at 20 m, a bot teammate at 40 m: the bot is not told (A-HUMANHEARER); the human is never in `outTold`.
- Two team 2 bots hear: each team 2 bot is told once.
- An Unassigned bot: never told.

Server live check (test build): new `tf_test_bot_shotnews <bot#> <shooter#>` prints PASS / FAIL. After `tf_test_radar_shot <shooter#>`, the bot has a `Radar` entry for the shooter at the firing position when the rule says it heard, none otherwise, and its pre-aim target is the firing position. It prints the distance, the hear result and the bot's action.

Existing tests that must change: none (6.2).

### 10.5 Files (fork `game/primext`, in addition to section 7)

- `game_shared/bot/tf_bot_knowledge.h`, `.cpp`: `kRadarShotFresh`, the `Note` rule (D17), `FreshShotNews` (D18).
- `server/bot/tf_bot_manager.h`, `.cpp`: `OnShotHeard` (D15), the `TFBOT shot-heard` log; test build `tf_test_bot_shotnews`.
- `server/bot/tf_bot_perception.cpp`: the pre-aim override (D18 a).
- `server/bot/tf_bot_brain.cpp`: the fresh shot news before the `Best` news (D18 b, c).
- `server/tf_radar.cpp`: calls `OnShotHeard` for bot hearers (D15) and their bot teammates (D20).
- `game_shared/tf_radar_rules.{h,cpp}`: `BotGetsShotNews`, `ShareShotNews`.
- `client/tf_bot_selftest.cpp`, `client/minimap_selftest.cpp`: the tests of 10.4.
- `TACTICAL_FORCE.md`: the bots' knowledge contract gains the `Radar` source again ("a shot heard within 25 m, the minimap rule, per bot") and the `Server` / `Radar` note rule.

### 10.6 Evidence (same setup as 6.3)

1. `tf_bot_selftest` and `tf_minimap_selftest`: 0 FAIL.
2. **TDM, 20 m:** `+maxplayers 4 +tf_mode tdm +tf_bot_quota 1 +map de_dust2_cz`. The human is on one team; the enemy bot is placed with `tf_dev_bot_place` about 20 m away behind a wall (no sight line). The human fires an **AK-47**: its legacy `Heard` reach is at most 15 m, so only the new rule can reach 20 m. Expected: `TFBOT shot-heard ... dist=20.xm action=hunt`, `tf_dev_bot_knows` shows the `Radar` entry, and screenshots a few tenths of a second apart (`tf_dev_bot_cam` / `tf_dev_bot_view`, or the human's view) show the bot turning toward the firing position and walking to it. `tf_test_bot_shotnews` PASS.
3. **TDM, 30 m:** the same at about 30 m: no `shot-heard` line, no `Radar` entry, the bot keeps roaming (screenshots). `tf_test_bot_shotnews` PASS (none expected).
4. **Flashed bot:** `tf_test_botflash` (exists) on the bot, then the 20 m shot while it is flashed: no news (`IsFlashed`). The same shot after the flash: news.
5. **Shared with the bot team:** two enemy bots on the same team, one at 20 m (hears) and one at 40 m (paused or standing with `tf_dev_bot_stand`, then released): both get the news (`via=heard` and `via=team:<n>`), both turn toward the firing position and the free one walks to it. The shooter's own bot teammates get nothing. The human's minimap is unchanged (a second human client on the bots' team at 40 m shows no marker).
5b. **Flashed teammate:** the same, with the 40 m bot flashed by `tf_test_botflash` at the shot: no `shot-heard` line for it.
5c. **Human hearer only:** the human on the bots' team at 20 m, the bot teammate at 40 m, an enemy bot fires: the human's minimap shows the marker, the bot gets no news (A-HUMANHEARER).
6. **Team rounds:** `fy_dust_c11` (`tf_dev_melee_only 0`) or `de_dust2_cz`: a bot with no role hunts the 20 m shot; a bot carrying the bomb turns its view only (`action=mission`).
7. **FFA:** the same 20 m shot with `tf_mode ffa`: no `shot-heard` line. The bot may still react through the legacy `Heard` path, which is unchanged.
