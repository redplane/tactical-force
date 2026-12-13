# P15ba.5: VIP feedback on HUD and scoreboard: architecture design

- **Task:** `p15ba5-vip-hud/` (task 5 of 6). Feature **F15ba.5**.
- **Depends on:** `p15ba2-vip-rounds` (`VipIndex`, the round decision and its `Why`). Can run in parallel with task 3. Builds on P15h mission images, P15c / P15s
  scoreboard team rows, the stock `TextMsg` centre print.
- **Branches:** fork `tf/p15ba5-vip-hud`; hl `features/p15ba5-vip-hud`.
- **Status: READY** (after task 2). No existing test changes. OQ-5.1 and OQ-3.4 resolved by the human 2026-12-13 (defaults approved).
- **Author:** architect agent, 2026-12-13. No production code.

## 0. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | Round-start message | When a VIP round starts with a VIP (task 2's pick, after the respawns: `OnRoundBegun`), a centre print to everybody: **"<name> is the VIP"**, and to the VIP himself instead: **"You are the VIP. Reach the escape zone!"**. With no VIP: nothing (plain elimination). The name goes in as a `TextMsg` parameter (the format is the constant `"%s is the VIP"`; `client/text_message.cpp` substitutes plain `%s` with the parameter strings), never inside the format string. Re-sent at the Freeze -> Live change only when the first print was in a freeze longer than 3 s (so it is still on screen when play starts). | Q15 / F15ba.5 criterion 1. A player name is user text: a parameter cannot inject format codes. |
| D2 | Round-end messages | `CVipMode::OnRoundEnded( d )`: `VipEscaped` -> centre print **"The VIP has escaped"**; `VipAssassinated` -> **"The VIP has been assassinated"**. Every other end (rebels-eliminated, sf-eliminated, all-dead, time-up, vip-not-escaped, dev) keeps what it shows today: the P15h mission-result images per team, and "Round draw" for a draw (OQ-5.1: no new time-out text). | F15ba.5 criterion 3 names the two VIP texts and "the existing team-wiped / time-out message". |
| D3 | Who the VIP is, on the client | New user message **`TFVip`** (1 byte: the VIP's player index, 0 = none): `MSG_ALL` after the pick (`OnRoundBegun`) and at the round reset (0); `MSG_ONE` to a joiner in `SendModeState`; the client clears it on `TFMode` and `VidInit`. Stored as `gHUD.m_tfVipIndex`. | The scoreboard needs it; the index is public knowledge (CS shows it too) and carries no position (anti-wallhack P13q unchanged). |
| D4 | Scoreboard marker | The tab scoreboard draws **"VIP"** on the VIP's player row, right-aligned just left of the kills column, in amber (`RGB_YELLOWISH`), only when `m_tfMode` is VipAssassination and the index matches; a dead VIP keeps the marker until the reset. The top-centre score panel (P15az.2) is unchanged. | Q15 "a VIP marker on the scoreboard"; no new column so the layout tests stay as they are. |
| D5 | No radar marker | Nothing on the minimap; culling unchanged. | Out of scope (goal). |
| D6 | Armour on the HUD | Unchanged: the AC field stays the P12f placeholder (OQ-3.4). | Out of scope. |

## 1. Goal

Every player sees who the VIP is at round start and on the scoreboard, and how a VIP round ended.

## 2. Database / API / network / environment

Database: none. HTTP API: none. Network: user message **`TFVip`**, size 1: byte VIP player index (0 = none). Environment variables: none. Cvars: none.

## 3. Contract

### 3.1 `game_shared/tf_vip_rules.{h,cpp}` (pure text helpers, testable)

```cpp
const char *RoundStartText( bool forTheVip );		// "%s is the VIP" (the name is the TextMsg parameter) / "You are the VIP. Reach the escape zone!"
const char *RoundEndText( tf_round_rules::Why w );	// VipEscaped -> "The VIP has escaped", VipAssassinated -> "The VIP has been assassinated", anything else -> nullptr
bool ShowsVipMarker( int tfMode, int vipIndex, int playerIndex );	// mode 5, vipIndex > 0, equal
```

### 3.2 Server

- `server/user_messages.{h,cpp}`: `int gmsgTFVip; gmsgTFVip = REG_USER_MSG( "TFVip", 1 );	// P15ba.5: byte = the VIP's player index (0 = none)`.
- `server/gamerules/tf_vip_mode.cpp`: `OnRoundBegun` (D1, D3), `OnRoundReset` sends 0, `OnRoundEnded` (D2), `SendModeState( pl )` (D3), `GoLive` re-print through a
  new optional hook only if D1's freeze rule needs it (implemented as: the mode remembers the start print time and the base calls `OnRoundLive()` - a new
  empty virtual in `CTeamRoundModeBase`, called at the end of `GoLive`).
- Logs: `TFVIP announce player=<n> round=<r>`; `TFVIP end-text why=<...>`.

### 3.3 Client

- `client/hud.h`: `int m_tfVipIndex;` declared beside `m_tfMode`; `client/hud_msg.cpp`: `MsgFunc_TFVip` (hook in `hud.cpp`), reset in `MsgFunc_TFMode`
  and `VidInit`; `Con_DPrintf( "TFVIP client vip=%d\n" )`.
- `client/scoreboard.cpp`: D4 in the player-row loop (after the name, before the kills).

## 4. Files to create / change (fork)

`game_shared/tf_vip_rules.{h,cpp}`, `server/user_messages.{h,cpp}`, `server/gamerules/tf_team_round_mode.{h,cpp}` (`OnRoundLive` hook), `server/gamerules/tf_vip_mode.{h,cpp}`,
`client/hud.{h,cpp}`, `client/hud_msg.cpp`, `client/scoreboard.cpp`, `client/tf_vip_selftest.cpp`, `server/tf_vip_test.cpp` (stage `hud`: prints the
VIP index every client was sent), `TACTICAL_FORCE.md` (section "VIP assassination": messages and marker).

## 5. Edge cases

- A name with `%` or `#` characters: shown as is (parameter, D1).
- A late joiner: gets `TFVip` in `SendModeState` and sees the marker; he does not get the round-start print (the round is running).
- The VIP disconnects: `TFVip` stays until the round reset (the row is gone anyway); the round ends (task 2).
- No VIP (empty Special Force): no print, `TFVip 0`, no marker.
- Classic / bomb defuse / team rounds: `TFVip` never sent; the client index stays 0.
- Single-player: classic, nothing sent.

## 6. Tests

### 6.1 Self-test (test build) `client/tf_vip_selftest.cpp`

- `TestVipTexts`: the exact strings of 3.1; `RoundEndText` nullptr for every other `Why` (None..TimeUp, VipNotEscaped); `RoundStartText( false )` contains exactly one `%` (one `%s`), `RoundStartText( true )` none.
- `TestVipMarker`: `ShowsVipMarker( 5, 3, 3 )` true; `( 5, 3, 4 )`, `( 5, 0, 0 )`, `( 4, 3, 3 )`, `( 1, 3, 3 )` false.

### 6.2 Existing tests that must change

None.

### 6.3 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, 1600x900, no mouse capture; a second client for the "seen by another player" shots)

1. Self-tests green.
2. MP as_oilrig with a second client (`+maxplayers 4`, the second game started with `run.bat` and `+connect`): round start: screenshot of "<name> is the VIP" on the
   non-VIP's screen and "You are the VIP..." on the VIP's; the tab scoreboard with "VIP" on the right row on both clients.
3. `tf_test_vip escape` -> "The VIP has escaped" + mission images; `tf_test_vip kill` -> "The VIP has been assassinated"; `tf_dev_round_time 1` (VIP alive) -> only the
   mission images; screenshots of each.
4. A client joining mid-round: the marker is there (`TFVIP client vip=<n>` in its console).
5. Regression: de_dust2_cz round end (no VIP text, no marker).
6. Real-build smoke: MP as_oilrig messages and marker visible, no `Host_Error`.

## 7. Done when

All self-tests pass; x64 test and real builds succeed; evidence 6.3 in the plan; fork PR merged and tagged; hl gitlink bumped; TACTICAL_FORCE.md updated.
