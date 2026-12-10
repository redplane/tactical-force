# P15ax.5: the Tactical Force handshake (is it a Tactical Force server, which version, which clients, what it plays): architecture design

- **Task:** P15ax.5 (`plans/2026-12-07_2026-12-11/p15ax5-tf-handshake/`). Feature: F15ax.5. Goal: `../goal.md` (approved 2026-12-10; D6, D7, OQ23,
  OQ24, OQ29, OQ31, OQ35).
- **Depends on:** P15ax.1 (`tf_version`: the version, the range, the compare), P15ax.3 (the mode resolution and the published-value watcher pattern).
- **Status: READY** (after P15ax.1 and P15ax.3). No existing test changes.
- **Branches:** PrimeXT `tf/p15ax5-tf-handshake`, tag `tf-base-N+1`; hl `features/p15ax5-tf-handshake`. No mainui change, no engine change.
- **Author:** architect agent, 2026-12-10. No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | The carrier on a stock engine | The **server-rules query** the stock engine already answers (`A2S_RULES`, engine `sv_query.c`: every `FCVAR_SERVER` cvar as key / value pairs, with the engine's own challenge and per-address rate limit). The server DLL publishes the handshake as `FCVAR_SERVER` cvars; the menu asks with `pNetAPI->SendRequest( ..., NETAPI_REQUEST_RULES, ... )`, the same call mainui's "View game info" already makes. No engine edit, no new packet type. | architect (the open point "the handshake carrier") |
| D2 | The answer (published cvars, `FCVAR_SERVER` \| `FCVAR_UNLOGGED`, so a change is not broadcast to players) | `sv_tf_handshake` "1" (the handshake format, raised if the fields change); `sv_tf_version` "1.0.0"; `sv_tf_client_min` "1.0.0"; `sv_tf_client_below` "2.0.0"; `sv_tf_gameplay` "Bomb defuse" / "Deathmatch" / "Team Deathmatch" / "Free for all"; `sv_tf_id` a 16-hex-digit random number drawn once per server process (lets P15ax.6 show a server once when it is seen on the LAN and on the Internet). The names start with `sv_tf_` because a listen server's client and server share one cvar list. | architect; game play names [human] OQ27, OQ35 |
| D3 | What counts as an answer | A rules answer that holds `sv_tf_handshake` = "1" and all five other keys, each valid (`sv_tf_version`, `_client_min`, `_client_below` parse as versions with min <= version < below; `sv_tf_gameplay` one of the four names; `sv_tf_id` 16 hex digits). Anything else (no answer, another game's rules, a missing or bad field, a newer handshake format) is "no answer". | [human] D7; architect (edge cases) |
| D4 | Keeping the answer true | The server sets the six cvars at DLL init and in `InstallGameRules` after the mode is resolved (so the game play follows every map change), and the P15ax.3 watcher re-sets any of them an operator changes (`TFLOCKED cvar=sv_tf_gameplay tried=... kept=...`). | architect |
| D5 | Game play reported | From the resolved mode (`tf_game_mode::Resolution`): bomb defuse "Bomb defuse", team deathmatch "Team Deathmatch", free for all "Free for all", classic "Deathmatch" (Default on a `cs_`, `fy_`, `aim_` or any other map; "Hostage rescue" is added when it exists). | [human] OQ35 |
| D6 | Client wait | 2 s per try (the engine's request timeout, challenge round trip included), one retry, then "no answer". Same for the list and for Join (P15ax.6). | [human] OQ31 |
| D7 | Pacing | At most 16 handshakes in flight from one client (the engine holds 64 requests for everything; 16 leaves room for pings and game info); the rest wait in a queue, served as answers arrive. A server ignores excess queries from one address (the engine's stock rate limit), so a flood never stops a match. | architect (description: no flood, no slowdown) |
| D8 | Server checks the client | The client DLL publishes its version in a userinfo key `_tfver` (a `FCVAR_USERINFO` cvar; the leading `_` keeps it from other players), sent by the engine with every connect. The server's `ClientConnect` refuses a human client whose `_tfver` is missing, malformed or outside its range, with a reason the engine shows the player in a message box ("Server was reject the connection: ..."). Bots (fake clients) are not checked. Menu and console `connect` alike. | [human] OQ29; architect |
| D9 | Refusal texts (server, at most 127 characters) | Too old: "Your Tactical Force 0.9.0 is too old for this server (it accepts 1.0.0 to below 2.0.0)." Too new: "Your Tactical Force 2.0.0 is too new for this server (it accepts 1.0.0 to below 2.0.0)." No or bad version: "This server accepts Tactical Force 1.0.0 to below 2.0.0; your game sent no Tactical Force version." | architect (description: name both versions and too old / too new) |
| D10 | Test-build overrides | Server DLL, test build: `tf_dev_server_version` and `tf_dev_server_min` (strings, default ""; when they parse they replace what the server publishes and checks). Client: `tf_dev_client_version` (P15ax.1) also sets `_tfver`. Menu, test build: `tf_dev_handshake <address>` (one handshake, logged) and `tf_dev_handshake_burst <address> <count>` (count requests at once, for the flood evidence). | architect |

## 1. Goal

A Tactical Force server answers a handshake (version, accepted client range, game play) through the stock server-rules query; the menu asks it with a 2 s
wait and one retry, and decides accepted / too old / too new / no answer; the server refuses a client outside its range, however it connects.

## 2. Database, API, environment

- **Database changes:** none.
- **API changes (network contract, not HTTP):** the published server cvars of D2 inside the engine's rules answer; the userinfo key `_tfver`.
- **Environment variables:** none. Test-build cvars and commands of D10.

## 3. Design

### 3.1 Pure module (new): `game_shared/tf_handshake.{h,cpp}` (client, server and menu DLLs; the client self-test runs it)

```cpp
namespace tf_handshake
{
constexpr const char *kFormatKey = "sv_tf_handshake", *kVersionKey = "sv_tf_version", *kMinKey = "sv_tf_client_min",
	*kBelowKey = "sv_tf_client_below", *kGameplayKey = "sv_tf_gameplay", *kIdKey = "sv_tf_id", *kUserinfoKey = "_tfver";
constexpr int kFormat = 1;
constexpr float kTryTimeout = 2.0f; constexpr int kTries = 2; constexpr int kMaxInFlight = 16;

enum class Gameplay : unsigned char { Deathmatch = 0, BombDefuse, TeamDeathmatch, FreeForAll };
const char *GameplayName( Gameplay g );			// D5 names
bool GameplayFromName( const char *name, Gameplay &out );	// exact names only
Gameplay GameplayFor( tf_game_mode::Mode m );		// Classic -> Deathmatch

struct Answer { tf_version::Version version; tf_version::Range accepts; Gameplay gameplay; char id[17]; };
bool ParseAnswer( const char *infoString, Answer &out );	// D3; the engine's "\key\value..." rules string
int FormatId( unsigned long long value, char *out, int size );	// 16 lower-case hex digits

// the server's connect check (D8 / D9)
tf_version::Verdict CheckClient( const char *userinfoVersion, const tf_version::Range &r );
int RefuseReason( tf_version::Verdict v, const char *clientVersion, const tf_version::Range &r, char *out, int size );	// "" for Accepted
}
```

### 3.2 Server

- New `server/tf_handshake_server.{h,cpp}`:
  - `RegisterCvars()` (from `GameDLLInit`): the six cvars of D2, `sv_tf_id` drawn once (`RANDOM_LONG` pairs mixed with the start time).
  - `Publish( const tf_game_mode::Resolution &res )` from `InstallGameRules` after the mode is resolved: version / range from `tf_version`
    (or the D10 overrides), game play D5. Logs `TFHANDSHAKE publish version=1.0.0 accepts=1.0.0..2.0.0 gameplay="Bomb defuse" id=<id>`.
  - The six values are added to the P15ax.3 watcher as "published" rows (their kept value is whatever `Publish` set last).
  - `bool CheckConnect( edict_t *e, char reason[128] )` from `ClientConnect` (`server/client.cpp`): skips `FL_FAKECLIENT`; reads `_tfver` with
    `g_engfuncs.pfnInfoKeyValue( g_engfuncs.pfnGetInfoKeyBuffer( e ), "_tfver" )`; `CheckClient` / `RefuseReason`. Logs
    `TFHANDSHAKE accept name="<n>" version=<v>` or `TFHANDSHAKE refuse name="<n>" version="<v>" verdict=<too-old|too-new|malformed>`.
- Single-player: the same code runs (the host's own client is always accepted); no network query reaches a single-player game.

### 3.3 Client DLL

- Register `_tfver` (`FCVAR_USERINFO`) at init and set it to `tf_version::kVersion` (or `tf_dev_client_version` in the test build, re-applied when that
  cvar changes) before any connect.

### 3.4 Menu (the client side of the handshake, used by P15ax.6)

New `menu/tf_handshake_client.{h,cpp}`:

```cpp
class CTFHandshakeQueue
{
public:
	enum class State : unsigned char { Queued = 0, Pending, Answered, NoAnswer };
	struct Result { State state; int tries; double ms; tf_handshake::Answer answer; tf_version::Verdict verdict; };
	using Done = void (*)( const netadr_t &adr, const Result &r, void *user );

	void Request( const netadr_t &adr, Done cb, void *user );	// queues; a second request for a queued address replaces the callback
	void CancelAll();						// a refresh or the screen closing
	void Frame();							// starts queued requests up to kMaxInFlight (called from the screen's Draw / Think)
	static tf_version::Version ClientVersion();			// kVersion, or tf_dev_client_version when it parses (test build)
};
```

- One request = `pNetAPI->SendRequest( context, NETAPI_REQUEST_RULES, 0, kTryTimeout, &adr, cb )`; a response with `NET_ERROR_TIMEOUT` (or any error)
  is retried once; a response that fails `ParseAnswer` is "no answer" at once (D3). `verdict` = `tf_version::Check( ClientVersion(), answer.accepts )`.
- Log per finished handshake (both builds, `Con_DPrintf` level so a full list does not flood the console):
  `TFHANDSHAKE client addr=<a> state=<answered|no-answer> tries=<n> ms=<n> version=<v> accepts=<min>..<below> gameplay="<g>" verdict=<v>`.
- `CMakeLists.txt` (menu target): `menu/tf_handshake_client.cpp`, `game_shared/tf_handshake.cpp`.

### 3.5 Docs

`TACTICAL_FORCE.md`: section "Handshake (P15ax.5)": the carrier, the six keys, `_tfver`, the timing, the refusal texts, the dev commands.

## 4. Tests to define

1. New client self-test `tf_handshake_selftest` (`client/tf_handshake_selftest.cpp`, test build):
   - `GameplayName` / `GameplayFromName` round trip for the four values; "bomb defuse" (wrong case), "", nullptr refused; `GameplayFor` for the four modes.
   - `ParseAnswer`: a full valid string -> the fields; each key missing in turn -> false; `sv_tf_handshake` "2" -> false; a bad version, min > version,
     version >= below, an unknown game play, an id of 15 digits or with "g" -> false; extra unknown keys ignored; a Half-Life rules string
     (`\mp_timelimit\0\mp_fraglimit\0...`) -> false; nullptr / "" -> false.
   - `FormatId`: 0 -> "0000000000000000", max -> "ffffffffffffffff".
   - `CheckClient` / `RefuseReason`: today's range with "1.0.0" Accepted (empty reason), "0.9.0" the too-old text, "2.0.0" the too-new text, "",
     "abc" and nullptr the no-version text; every text under 128 characters for versions up to 65535.65535.65535.
2. New server test-build command `tf_test_handshake` (`server/tf_handshake_test.cpp`): the six published cvars hold the expected values for the current
   map; setting `sv_tf_gameplay` by hand is reset by the watcher; `CheckConnect`'s pure path over the cases of test 1.
3. Evidence (test build; real-build smoke; `TF_LOADOUT_DIR` scratch; two game instances on one machine):
   - Listen server on a `de_` map (`+maxplayers 4`); the second instance runs `tf_dev_handshake 127.0.0.1:27015`: `state=answered ... gameplay="Bomb
     defuse" verdict=accepted`. Then `tf_mode tdm; changelevel <fy_ map>` on the server: the next handshake reports "Team Deathmatch".
   - `tf_dev_handshake 127.0.0.1:27999` (nothing listening): `state=no-answer tries=2`, about 4 s.
   - Another game's server: a stock FWGS dedicated server `-game valve` on a map of the dev install, if one exists (`state=no-answer` although it answers
     the rules query); if the minimal valve install has no multiplayer map, the evidence says so and the Half-Life rules string of self-test 1 stands in.
   - Server refusal: the second instance with `tf_dev_client_version 2.0.0` runs `connect 127.0.0.1:27015` from the console: the message box with the
     too-new text (screenshot) and `TFHANDSHAKE refuse ... verdict=too-new`; `0.9.0`: too old; "" : accepted and joins; bots join the server
     (`TFHANDSHAKE` has no line for them).
   - Flood: `tf_dev_handshake_burst 127.0.0.1:27015 200` while bots play: the server keeps running (no `Host_Error`, bots keep moving in the log),
     the excess requests end as no-answer on the asking side.
   - Real build: one handshake by the evidence of P15ax.6, or by connecting with a real-build client to a real-build listen server (accepted).

No existing test changes.

## 5. Files to create / change

| Repo | File | Change |
|---|---|---|
| PrimeXT | `game_shared/tf_handshake.{h,cpp}` | new (3.1) |
| PrimeXT | `server/tf_handshake_server.{h,cpp}`, `server/tf_handshake_test.cpp` | new (3.2, 4) |
| PrimeXT | `server/game.cpp`, `server/client.cpp` (`ClientConnect`), `server/gamerules/gamerules.cpp` (`InstallGameRules`), `server/tf_locked_server.cpp` | hooks |
| PrimeXT | `client/hud.cpp` (or `tf_loadout_client.cpp` init), `client/tf_handshake_selftest.cpp` (new) | 3.3, 4 |
| PrimeXT | `menu/tf_handshake_client.{h,cpp}` | new (3.4) |
| PrimeXT | `client/CMakeLists.txt`, `server/CMakeLists.txt`, `CMakeLists.txt`, `TACTICAL_FORCE.md` | |
| hl | gitlink; `implementation-plan.md`, `evidence/` | |

## 6. Done when

Clean x64 builds (test and real); `tf_handshake_selftest` and `tf_test_handshake` PASS; the evidence of section 4; PRs merged and tagged.
