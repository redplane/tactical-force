# P15cm.5: Hostage HUD and round-end texts: architecture design

- **Task:** `p15cm5-hostage-hud`, feature F15cm.5. **Depends on:** P15cm.1 (the reasons), P15cm.3 (the rescued state). Build after P15cm.4
  when both are in flight (both touch `tf_hostage_server.cpp`).
- **Status:** ready. Fork branch `tf/p15cm5-hostage-hud`.

## Goal

Show the hostage counts (alive, rescued, dead) under the round clock, the hostage round-end texts and the "killed a hostage" kill-feed line.

## Decisions applied

H14 (the characteristic never shown), H28 (the kill-feed line). Not decided by the human and left out: minimap hostage markers.

## Database changes / API changes / Environment variables

- Database: none. HTTP API: none. Environment variables: none.
- **Wire, new user message `TFHostage`** (registered in `server/user_messages.cpp` like `TFZombie`; variable size, at most 4 bytes):

| Byte | Meaning |
|---|---|
| 0 | kind: 0 counts, 1 hostage killed |
| kind 0: 1, 2, 3 | alive (not rescued), rescued, dead; each 0..255 (clamped) |
| kind 1: 1 | the killer's player index (1..32) |

  Sent: kind 0 to everybody at every change (spawn reset, death, rescue) and to one player in `SendModeState` (late joiner); kind 1 to
  everybody at a hostage kill by a player. Compatibility with an older client build is the same as P15ci.1's `TFZombie`
  (no `tf_version.h` change); the implementer confirms in the evidence that an older client joining does not drop (or records what it does).
- Round-end texts go by `UTIL_ClientPrintAll( HUD_PRINTCENTER, ... )` as the VIP texts (no new message); the last-hostage text has the killer's
  name as the `%s` parameter.

## Contract

### `game_shared/tf_hostage_rules.{h,cpp}` (added to)

```cpp
struct HudCounts { int alive, rescued, dead; };
int EncodeCounts( const HudCounts &c, unsigned char out[4] );	// kind 0 + three clamped bytes; returns 4
bool DecodeHostageMsg( const unsigned char *in, int size, int &kind, HudCounts &counts, int &killer );	// false on a short / unknown message
const char *RoundEndText( tf_round_rules::Why w );	// HostagesRescued "All hostages have been rescued"; HostagesNotRescued "The hostages have not been rescued";
							// LastHostageKilled "%s killed the last hostage"; HostagesDead "Every hostage is dead"; any other reason nullptr
bool ShowsHostageCounts( int tfMode, int phase );	// mode 7 and phase Freeze / Live / Ended
constexpr const char *kKillFeedVictim = "a hostage";
```

### Server

- `server/tf_hostage_server.cpp`: `SendCounts( CBasePlayer *to )` (nullptr = all) called by `ResetRound`, `OnKilled`, `OnRescued`; `OnKilled` with a
  player killer sends kind 1.
- `server/gamerules/tf_hostage_mode.cpp`: `OnRoundEnded` prints `RoundEndText( d.why )` (with the last killer's name for LastHostageKilled; a
  killer who left: his remembered name) and logs `TFHOSTAGE end-text why=<w>`; `SendModeState( pl )` adds `SendCounts( pl )`.

### Client

- `client/hud_hostage.cpp` (new) with `CHudHostage` (registered in `hud.cpp` like the other HUD parts): `MsgFunc_TFHostage` decodes; kind 0 stores the
  counts; kind 1 calls `gHUD.m_DeathNotice.AddHostageKill( killer )`. `Draw`: when `ShowsHostageCounts( gHUD.m_tfMode, gHUD.m_tfRoundPhase )`,
  three numbers with small labels (a hostage icon or the text "H") centred under the top-centre clock: alive in white, rescued in the Special Force
  colour, dead in grey; the `hud_style` font and scale; nothing in single-player. Reset in `VidInit` and at `InitHUD`.
- `client/death.cpp`: `void AddHostageKill( int killer )`: one kill-feed row "killer name -> a hostage" in the normal feed colours, no weapon icon
  (the skull icon `d_skull` when present), same lifetime as a kill row. The scoreboard is not touched by it (the frag comes by ScoreInfo).

## Files to create / change (fork)

| File | Change |
|---|---|
| `game_shared/tf_hostage_rules.{h,cpp}` | the HUD rules |
| `server/user_messages.cpp` (+ its header) | `gmsgTFHostage` |
| `server/tf_hostage_server.{h,cpp}`, `server/gamerules/tf_hostage_mode.cpp` | sends, end text |
| `client/hud_hostage.cpp` (new), `client/hud.h`, `client/hud.cpp`, `client/CMakeLists.txt` | the counts HUD and the message hook |
| `client/death.cpp` (+ `client/hud.h` declaration) | `AddHostageKill` |
| `client/tf_hostage_selftest.cpp` | tests below |
| `TACTICAL_FORCE.md` | the message and the HUD |

## Tests to define (`client/tf_hostage_selftest.cpp`)

- `TestHostageMsg`: encode / decode round trip (0, 4, 255, 300 -> 255, -1 -> 0); kind 1 decode; a 1-byte message, an unknown kind and nullptr ->
  false.
- `TestHostageEndText`: the four texts exactly; nullptr for every other `Why` (None .. ZombiesEliminated) and past the end; the
  LastHostageKilled text holds exactly one `%s`.
- `TestShowsHostageCounts`: mode 7 with Freeze, Live, Ended -> true; Idle -> false; modes 0..6 -> false.

**Server stage** (added to `tf_test_hostage`): `hud` (one kill and one rescue: the `TFHostage` sends logged at developer 2 with the counts).

**Existing tests that must change:** none (`tf_vip_rules::RoundEndText` returns nullptr for the new reasons already, its test iterates up to
`VipNotEscaped`; if a test iterates every `Why`, it keeps passing because the new values are not VIP reasons).

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch)

`cs_office`: screenshots of the counts (4 / 0 / 0 at the start, then 2 / 1 / 1), of the kill-feed row, and of each round-end text (forced with
the P15cm.1 stages); a late-joining second client shows the right counts at once. Real-build smoke.

## Done when

Both builds compile, the tests pass, the screenshots are checked against the description and recorded, the fork PR is merged and tagged, the hl
gitlink PR merged.
