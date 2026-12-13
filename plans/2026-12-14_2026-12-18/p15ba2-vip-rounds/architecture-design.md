# P15ba.2: VIP rounds: VIP pick, escape and win rules: architecture design

- **Task:** `p15ba2-vip-rounds/` (task 2 of 6). Feature **F15ba.2**.
- **Depends on:** `p15ba1-as-oilrig-import` (the mode `CVipMode`, the zone entity, the assets). Builds on P15az.7 `CTeamRoundModeBase`, P15az.1 elimination
  rows, P15h mission images, P15c team models.
- **Branches:** fork `tf/p15ba2-vip-rounds` from the tag task 1 produced; hl `features/p15ba2-vip-rounds`.
- **Status: READY** (once task 1 is merged). No existing test changes. The product-owner's assumption (the VIP disconnecting or changing team = Rebels win)
  is consistent with Q4 / Q6 and is implemented (D4).
- **Author:** architect agent, 2026-12-13. No production code.

## 0. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | When the VIP is picked | In a new hook **`CTeamRoundModeBase::OnRoundPrepare()`**, called by `StartRound` after the map clean-up and **before any respawn**. The VIP mode picks among the players whose `m_tfTeam` is Special Force at that moment (alive or dead: everybody on a team respawns), humans and bots alike, with `tf_vip_rules::PickVip( n, RANDOM_LONG seed )`. | Picking before the respawns lets the ordinary spawn do the right thing at once: the VIP model (`PlayerModelPath`), the VIP start (`GetPlayerSpawnSpot`) and (task 3) the kit. One spawn path, no re-spawn. |
| D2 | Random | Uniform among the Special Force players, every round, no rotation, no memory (goal Q7, changed by the human). Test build: `tf_test_vip pick <client#>` forces the next pick. | |
| D3 | Empty Special Force | No VIP (`m_vip = 0`), log `TFVIP pick none (no Special Force player)`; the round is decided by the elimination rows and the clock is a draw (Q9: plain team elimination); a VIP is picked at the next round start. | Q9. |
| D4 | The VIP's state | Polled every frame of a Live round by `VipNow()`: **Escaped** (latched by the zone touch), else **Dead** when the slot's player is gone (disconnected: `ClientDisconnected` latches it; or a different userid in the slot), not on Special Force any more (team change), or not alive (any death: killed, suicide, fall, `trigger_hurt`, `kill`); else **Alive**; **None** when no VIP was picked. The first cause is logged once: `TFVIP gone player=<n> why=<killed|disconnected|team-change> killer=<n|world|self>`. | One place decides; every death cause and the assumption (disconnect / team change = Rebels win) fall out of it. `PlayerKilled` only adds the killer to the log. |
| D5 | The round decision | `tf_round_rules::DecideVip( Counts, VipState, clockExpired )` (pure), order: (1) nobody on a team -> none; (2) **Escaped -> Special Force, `vip-escaped`**; (3) **Dead -> Rebel, `vip-assassinated`**; (4) the shared elimination rows `Eliminated( c, false )` (all Rebels dead -> Special Force `rebels-eliminated`, even when the VIP has not escaped, Q5; with no VIP also `sf-eliminated` and `all-dead`); (5) clock expired: VIP Alive -> **Rebel, `vip-not-escaped`** (Q4), no VIP -> Draw `time-up`. | Q4, Q5, Q6 (the VIP last alive: no row ends it early), Q9, Q13. The escape and the death are checked before the elimination rows, so a VIP killed by the last Rebel's grenade in the same frame the last Rebel dies is a Rebel win (the VIP's fate decides, as in CS). |
| D6 | Escape | `OnVipZoneTouch( pl )`: only when `pl` is the current VIP, alive, on Special Force, and the phase is Live; latches Escaped (logged once `TFVIP escaped player=<n> t=<s>`). Anyone else in the zone: nothing (no log spam). | Q13. |
| D7 | VIP model | `PlayerModelKey` / `PlayerModelPath` return `"vip"` / `"models/player/vip/vip.mdl"` for the current VIP when the model is installed (precached in `ClientPrecache` like `sas.mdl`, with `tf_eye_server::PrecachePlayerModel`); otherwise the Special Force model and one `TFVIP model missing path=models/player/vip/vip.mdl` per map. The model follows the VIP through the respawn (D1). The next round resets `m_vip` before its respawns, so the former VIP is back to the Special Force model. | F15ba.2 criterion 1. |
| D8 | VIP start | `GetPlayerSpawnSpot`: the VIP spawns at the map's `info_vip_start` when it exists and no living player stands within 32 u of it; else the normal Special Force spot. | Counter-Strike's VIP start; as_oilrig has one. A blocked spot never telefrags. |
| D9 | A survivor's weapons | New hook **`CTeamRoundModeBase::KeepsCarried( CBasePlayer *p ) const`** (default true), asked by `RespawnSurvivor` for a bot survivor. The VIP mode returns false for the new VIP and the former VIP, so they take the plain respawn (task 3 strips the former VIP's kit and gives the new VIP his). | A surviving bot keeps his weapons today (Q-F3 of P15f); a bot that was the VIP must not keep the VIP kit into a normal round. |
| D10 | The VIP for late joiners | A late joiner (first 20 s) is never made the VIP; the VIP is chosen only at round start. | Q7: "at the start of each round". |
| D11 | Single-player | No change needed: SP resolves to Classic (task 1), `IsVip` is false for everyone, the zone touch is ignored. | Q11. |

## 1. Goal

On a multiplayer as_ map each round one random Special Force player is the VIP and wears the VIP model, and the round ends with a Rebel win when he dies
or leaves, a Special Force win when he escapes or every Rebel is dead, and a Rebel win when the clock runs out.

## 2. Database / API / network / environment

Database: none. HTTP API: none. Network: none new in this task (the round result travels in the existing `TFRound` winner byte; the reason is server-side
only; task 5 adds `TFVip`). Environment variables: none. Cvars: none.

## 3. Contract

### 3.1 `game_shared/tf_round_rules.{h,cpp}`

```cpp
enum class Why : unsigned char { None = 0, TargetBombed, BombDefused, SfEliminated, RebelsEliminated, AllDead, TargetSaved, TimeUp,
	VipEscaped, VipAssassinated, VipNotEscaped };	// P15ba.2: appended
enum class VipState : unsigned char { None = 0, Alive, Escaped, Dead };	// None = no VIP this round
// D5: nobody on a team -> none; Escaped -> SpecialForce/VipEscaped; Dead -> Rebel/VipAssassinated; Eliminated( c, false ); clock expired -> Alive: Rebel/VipNotEscaped, None: Draw/TimeUp
Decision DecideVip( const Counts &c, VipState v, bool clockExpired );
const char *WhyName( Why w );		// + "vip-escaped", "vip-assassinated", "vip-not-escaped"
const char *VipStateName( VipState v );	// "none", "alive", "escaped", "dead"; "" out of range
```

### 3.2 `game_shared/tf_vip_rules.{h,cpp}`

```cpp
int PickVip( int candidates, unsigned seed );	// an index 0..candidates-1 (seed % candidates), -1 when candidates <= 0
enum class GoneWhy : unsigned char { None = 0, Killed, Disconnected, TeamChange };
// the poll of D4 on plain facts (the server fills them): escaped latched -> Escaped; no VIP -> None; gone (any why) -> Dead; else Alive
tf_round_rules::VipState StateOf( bool hasVip, bool escaped, bool connected, bool sameUser, bool onSpecialForce, bool alive, GoneWhy &why );
const char *GoneWhyName( GoneWhy w );		// "", "killed", "disconnected", "team-change"
```

### 3.3 `server/gamerules/tf_team_round_mode.{h,cpp}`

```cpp
protected:
	virtual void OnRoundPrepare( void ) {}				// StartRound: after OnRoundCleanup / CleanUpMapCommon, before tf_bot_manager::RoundStartBegin and the respawns
	virtual bool KeepsCarried( CBasePlayer *p ) const { return true; }	// RespawnSurvivor: a bot survivor keeps his weapons only when true (else the plain respawn)
```
Behaviour of bomb defuse and elimination unchanged (they keep the defaults).

### 3.4 `server/gamerules/tf_mode.h` (`ITfGameMode`)

```cpp
virtual bool IsVip( const CBasePlayer *pl ) const { return false; }	// P15ba: the current VIP of a VIP round
virtual int VipIndex( void ) const { return 0; }			// the VIP's player index, 0 = none (task 5 sends it)
```

### 3.5 `server/gamerules/tf_vip_mode.{h,cpp}` (`CVipMode`, extends task 1)

```cpp
public:
	bool IsVip( const CBasePlayer *pl ) const override;
	int VipIndex( void ) const override;
	const char *PlayerModelKey( CBasePlayer *pl ) const override;		// D7
	const char *PlayerModelPath( CBasePlayer *pl ) const override;
	bool GetPlayerSpawnSpot( CBasePlayer *pl, CBaseEntity *&spot ) override;	// D8
	void OnVipZoneTouch( CBasePlayer *pl ) override;			// D6
	void PlayerKilled( CBasePlayer *victim, entvars_t *killer ) override;	// the killer for the log only
	void ClientDisconnected( CBasePlayer *pl ) override;			// latch Disconnected, then the base
protected:
	tf_round_rules::Decision DecideRound( const tf_round_rules::Counts &c, bool clockExpired ) override;	// DecideVip( c, VipNow(), clockExpired )
	void OnRoundReset( void ) override;	// m_vip = 0, m_vipUserId = -1, m_escaped = false, m_gone = GoneWhy::None
	void OnRoundPrepare( void ) override;	// D1 to D3 (and the test-build forced pick)
	bool KeepsCarried( CBasePlayer *p ) const override;	// D9: false for the VIP and the former VIP
private:
	int m_vip = 0, m_vipUserId = -1, m_formerVip = 0;
	bool m_escaped = false;
	tf_vip_rules::GoneWhy m_gone = tf_vip_rules::GoneWhy::None;
	tf_round_rules::VipState VipNow( void );	// D4 (logs the first cause once)
```
`m_vipUserId` = `GETPLAYERUSERID( edict )` at the pick (a reconnect into the same slot is not the VIP).

### 3.6 Server precache / model

- `server/client.cpp` `ClientPrecache`: precache `models/player/vip/vip.mdl` when present (as `sas.mdl`); `tf_vip_server::NoteModel( installed )`.
- `server/tf_vip_server.{h,cpp}` (new): `void NoteModel( bool installed ); bool ModelInstalled( void ); constexpr const char *kModelKey = "vip", *kModelPath = "models/player/vip/vip.mdl";`
  (task 3 adds the kit and the pickup guard here).

### 3.7 Logs (both builds)

`TFVIP pick player=<n> name="<netname>" bot=<0|1> candidates=<n> round=<r>` / `TFVIP pick none (no Special Force player) round=<r>`;
`TFVIP spawn player=<n> spot=<vip-start|team> model=<vip|sas|terror>`; `TFVIP escaped player=<n> t=<s>`; `TFVIP gone player=<n> why=<...> killer=<...>`;
`TFROUND end winner=<..> why=<vip-escaped|vip-assassinated|vip-not-escaped|rebels-eliminated|...>` (existing line).

## 4. Files to create / change (fork)

| File | Change |
|---|---|
| `game_shared/tf_round_rules.{h,cpp}` | 3.1 |
| `game_shared/tf_vip_rules.{h,cpp}` | 3.2 |
| `server/gamerules/tf_team_round_mode.{h,cpp}` | 3.3 |
| `server/gamerules/tf_mode.h` | 3.4 |
| `server/gamerules/tf_vip_mode.{h,cpp}` | 3.5 |
| `server/client.cpp`, `server/tf_vip_server.{h,cpp}` (new), `server/CMakeLists.txt` | 3.6 |
| `client/tf_vip_selftest.cpp`, `client/tf_bomb_selftest.cpp` (only new checks appended) | section 6 |
| `server/tf_vip_test.cpp` | stages of 6.2 |
| `TACTICAL_FORCE.md` | "VIP assassination": the pick, the state, the decision table, the logs |

## 5. Edge cases

- The VIP disconnects / joins Rebel / goes spectator mid-round: Dead -> Rebel win at once (assumption approved). In the Freeze phase the same is decided at
  the first Live frame.
- The VIP is the last Special Force alive: the round goes on (no row ends it) until he dies, escapes, the Rebels are wiped or the clock runs out (Q6).
- Every Rebel dead while the VIP is far from the zone: Special Force win `rebels-eliminated` (Q5).
- No Rebel on the server at all (Special Force only): the VIP can escape (SF win); if he does not, the clock gives the Rebels the round (`vip-not-escaped`,
  CS behaviour); `Eliminated` does not fire for a team with no player (P15az.1).
- Special Force only has bots: a bot is picked (Q8); task 6 makes it walk to the zone.
- `tf_mode vip` on a map with no zone: the VIP can never escape; the clock gives Rebels the round.
- The best-of-N match end, the intermission and the next map work as for every team round.

## 6. Tests

### 6.1 Self-test (test build): `client/tf_vip_selftest.cpp`

- `TestDecideVip`: nobody on a team -> none (also with Escaped); Escaped -> SF/VipEscaped (also when every Rebel is alive, and when the clock expired in the
  same frame); Dead -> Rebel/VipAssassinated (also when every Rebel is dead in the same frame); Alive + all Rebels dead -> SF/RebelsEliminated; Alive +
  the VIP the last SF alive and Rebels alive -> none; Alive + clock -> Rebel/VipNotEscaped; None + clock -> Draw/TimeUp; None + all SF dead -> Rebel/SfEliminated;
  None + everybody dead -> Draw/AllDead; Alive + no Rebel on the server + clock -> Rebel/VipNotEscaped; `WhyName` of the three new values, `VipStateName`
  of the four and out of range "".
- `TestPickVip`: n <= 0 -> -1; n = 1 -> 0 for any seed; n = 5 covers 0..4 over seeds 0..4 and stays in range for a large seed.
- `TestVipStateOf`: each input combination of 3.2 and the `GoneWhy` it reports (killed, disconnected, team-change, a different user = disconnected).
- `tf_bomb_selftest`: the existing `WhyName` check is unchanged (the values are appended); add one line that `Decide` / `DecideElimination` never return a
  VIP reason.

### 6.2 Server test command `tf_test_vip` (test build), one `TFVIPTEST <single-player|multiplayer> <stage>: ok|FAIL <why>` line each

`status` (mode, round, phase, VIP index / name / state, zone count); `pick <client#>` (force the next pick, then `tf_dev_round_restart draw`); `escape`
(teleport the VIP into the zone centre: the touch must latch Escaped and the round end SF/vip-escaped); `walkin <client#>` (teleport a non-VIP into the
zone: no escape); `kill` (the VIP dies: Rebel/vip-assassinated); `team` (the VIP joins Rebel: Rebel, why team-change); `spot` (the VIP's origin is within 1 u of
`info_vip_start`); `model` (the VIP's model key is `vip` when installed).

### 6.3 Existing tests that must change

None.

### 6.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, 1600x900, no mouse capture)

1. Self-tests green.
2. MP `as_oilrig +maxplayers 8`, `tf_bot_quota 6`, the host on Special Force: ten round starts with `tf_dev_round_restart draw`: the `TFVIP pick` lines show
   different players (random, humans and bots), exactly one per round; the former VIP's next spawn line shows the sas model.
3. Each end once, with its `TFROUND end` line and the mission images: `tf_test_vip escape` (SF), `tf_test_vip kill` (Rebel), `tf_dev_kill` every Rebel (SF
   rebels-eliminated, VIP not at the zone), `tf_dev_round_time 1` and wait (Rebel vip-not-escaped), the VIP bot kicked (`kick`, Rebel, why disconnected),
   `tf_test_vip team` (Rebel, team-change), a non-VIP in the zone (nothing), the VIP the last SF alive (the round goes on).
4. Special Force empty (`tf_bot_join_team rebel`, the host on Rebel): `TFVIP pick none`, the round is plain elimination, a clock end is a draw; the host
   switches to Special Force: picked at the next round.
5. Screenshots: the VIP model at the VIP start (front and side), next to a Special Force player.
6. SP `as_oilrig`: Classic, no `TFVIP pick` line, walking into the zone does nothing.
7. Real-build smoke: SP and MP as_oilrig, no `Host_Error`.

## 7. Done when

All self-tests pass; test and real x64 builds succeed; the evidence of 6.4 is in the plan; bomb defuse and elimination rounds unchanged (a `de_dust2_cz`
and an `fy_dust_c11` MP round in the regression run); fork PR merged and tagged; hl gitlink bumped; TACTICAL_FORCE.md updated.
