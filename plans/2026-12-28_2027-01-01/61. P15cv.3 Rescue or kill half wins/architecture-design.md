# P15cv.3 Rescue or kill half wins - architecture design

- **Task:** 61, P15cv.3, feature F42. Decisions C2, H123, H124, H129, H132 (`hostage-rescue-p15cv/goal.md`, approved 2026-12-31). Replaces the win order H25-H27, H60, H61 and the H28 frag rule for a Rebel killer.
- **Depends on:** 60 (no punishments, no who-killed-it rule). Needed by 63, 64.
- **Code read:** PrimeXT `tf-base-467` plus task 60: `game_shared/tf_round_rules.{h,cpp}` (`HostageCounts`, `DecideHostage`, `Why`, `WhyName`), `game_shared/tf_hostage_rules.{h,cpp}` (`EncodeCounts`, `EncodeKilled`, `DecodeHostageMsg`, `RoundEndText`, `ShowsHostageCounts`), `server/tf_hostage_server.{h,cpp}` (`Counts`, `OnKilled`, `OnRescued`, `SendCounts`, `SendKilled`, `ResetRound`), `server/gamerules/tf_hostage_mode.cpp`, `server/npc/npc_hostage.cpp` (the rescue +1), `client/hud_hostage.cpp`, `client/hud_spectate.cpp`.
- **Scope:** multiplayer hostage rounds; single-player unchanged.
- **Branches / worktree:** PrimeXT `tf/p15cv3-half-wins`; `hl` `features/p15cv3-half-wins`. Own worktree and dist.

## Goal

The round is decided by counts only (Rebels at killed >= ceil(N / 2), Special Force at rescued >= ceil(N / 2) or every Rebel dead), with the frags, kill-feed rows and counters of H123, H129, H132, and only Special Force and team-less spectators learn the hostage counts.

## Database changes / API changes / Environment variables

None (no HTTP API). One user-message change (below), backward tolerant.

## Design

### D1 - the round rule (C2, H124)

`game_shared/tf_round_rules.h`:

```cpp
enum class HostageFirst : unsigned char { None = 0, Killed, Rescued };	// the first target reached this round (latched, never changes back)
struct HostageCounts { int total, alive, rescued, dead; int target; HostageFirst first; };	// target = ceil( N / 2 ) with N the hostages at round start (0 with no hostage)
int HostageTarget( int startCount );		// ( n + 1 ) / 2 for n > 0, else 0
// First match wins: nobody on a team -> none; the one-team rule off and a team with no player -> none; total == 0 (or target == 0) -> DecideElimination (no hostage, H1);
// first == Killed -> Rebel / HostagesKilled; first == Rescued -> Special Force / HostagesRescued; every Rebel dead -> Special Force / RebelsEliminated;
// every Special Force dead -> Rebel / SfEliminated (both dead the same frame: the existing elimination tie rule); the clock out -> Rebel / HostagesNotRescued.
Decision DecideHostage( const Counts &c, const HostageCounts &h, bool clockExpired, bool roundsWithOneTeam );
```

- `HostageKiller`, `lastKiller`, `lastKilledLed` are deleted. `Why` gets **`HostagesKilled` appended** (`WhyName` "hostages-killed"); `LastHostageKilled` and `HostagesDead` stay in the enum (the value numbering is on the round-end wire) but are never produced again (technical call: retire, do not renumber).
- **The latch (AC1 "first event recorded wins"):** `tf_hostage_server` keeps `g_target` (set in `ResetRound` from the number of hostages created, kept when a hostage is removed mid-round) and `g_first`. `OnKilled` increments dead and, when `g_first == None && dead >= g_target`, sets `Killed`; `OnRescued` the same for `Rescued`. Both run in the entity's own think, so two events of one frame still have an order; the later one is logged `TFHOSTAGE target-late kind=<killed|rescued> first=<...>`. The latched target event is checked before the elimination rows (it happened first by construction).
- Every hostage death counts (H124: player, grenade, fall, world).

### D2 - frags and kill feed (H123, H132)

- `tf_hostage_server::OnKilled`: killer a living or dead **player** on Rebel -> `AddPoints( +1 )`; on Special Force -> `AddPoints( -1 )`; the world, an NPC, a player with no team -> 0. No kill medal (unchanged). The rescue +1 for the leader (`npc_hostage.cpp`) is unchanged.
- Log: `TFHOSTAGE killed ent=<n> by=<index> team=<rebel|sf|world> frag=<+1|-1|0> dead=<d>/<target>`.

### D3 - who learns the counts (H129, H132)

- New pure audience rule in `tf_hostage_rules.h` (also used by task 62 for the radar):

```cpp
bool KnowsHostages( int tfTeam );	// tf_teams::Team as int: SpecialForce (2) or Unassigned (0, a team-less spectator) -> true; Rebel (1) and anything else -> false
```

  A dead or spectating player keeps his `m_tfTeam`, so "alive, dead or spectating on the team" follows. Bots get nothing (they are not message receivers).
- **Counters:** `SendCounts( nullptr )` (MSG_ALL) is replaced by a per-client pass: `tf_hostage_server::CountsFrame()` (called every server frame from the mode's think while the round keeps hostages, at most 4 Hz work) keeps for each human client the last sent `{ shown, alive, rescued, dead, target }` and sends a `MSG_ONE` counts message to a client with `KnowsHostages` whose values or audience changed (so a Rebel who switches to Special Force gets the counts at once). A Rebel client is **never sent** a `TFHostage` message. A late joiner gets the counts through the same pass.
- **Kill-feed row:** `SendKilled` sends `MSG_ONE` to every human client with `KnowsHostages` (was MSG_ALL). Log per send `TFHOSTAGE sent killed killer=<n> to=<client> team=<t>`; per-client counts sends log `TFHOSTAGE sent counts alive=.. rescued=.. dead=.. target=.. to=<client> team=<t>` (the AC4 message log).
- **Wire:** kind 0 gains byte 4 = target (0..255): `EncodeCounts` returns 5, `kMsgMaxSize` 5; `DecodeHostageMsg` accepts kind 0 with 4 bytes (target 0 = unknown: drawn without "/ n") or 5 bytes. `HudCounts` gets `target`. `tf_version.h` unchanged.
- **Client:** `ShowsHostageCounts( int tfMode, int phase, int localTeam )`: the old rule and `localTeam != Rebel`. When the local team becomes Rebel the stored counts are cleared (`CHudHostage` resets on the team change it reads every frame), so a switch hides the frames at once. Draw: `ALIVE <a>`, `RESCUED <r> / <target>`, `DEAD <d> / <target>` (target 0: the old text).
- **Round-end texts** (`tf_hostage_rules::RoundEndText`, shown to everyone as today): `HostagesRescued` "Special Force rescued enough hostages", `HostagesKilled` "The Rebels killed enough hostages", `HostagesNotRescued` "Special Force failed to rescue the hostages"; the elimination texts unchanged; `LastHostageKilled` / `HostagesDead` -> nullptr.

### D4 - test aid (test build)

`tf_test_hostage` stages: **`killhalf`** (kills hostages one by one by a chosen cause: `rebel`, `sf`, `world`, until the target), **`rescuehalf`** (moves hostages into a zone as Escaping alone until the target), **`sametick`** (a kill and a rescue reaching both targets in one frame: the first wins, `target-late` logged), `endtexts` (each end condition once: the two targets, every Rebel dead, every SF dead, the clock with `mp_roundtime` shortened). Each prints `TFHOSTAGETEST multiplayer <stage>: ok|FAIL why=<WhyName> winner=<...>`.

## Tests to define

- `client/tf_hostage_selftest.cpp`:
  - **`TestDecideHostage` (rewritten, C2 / H124):** N = 1 to 6 and 12 (the largest N on a shipped map is checked by the developer from the `TFHOSTAGE` round lines; 12 covers cs_ maps with up to 12): target `ceil( N / 2 )`; first Killed -> Rebel / HostagesKilled; first Rescued -> SF / HostagesRescued; every Rebel dead; every SF dead; clock -> Rebel / HostagesNotRescued; total 0 -> elimination; first Killed with every Rebel dead in the same counts -> Rebel (the latch wins); a world death counted (the counts carry no killer).
  - **`TestHostageTarget` (new):** 0 -> 0, 1 -> 1, 2 -> 1, 3 -> 2, 4 -> 2, 5 -> 3, 6 -> 3.
  - **`TestKnowsHostages` (new):** 0 and 2 true; 1, 3, -1 false.
  - **`TestHostageMsg` (changed, H129):** the 5-byte counts round trip, a 4-byte counts message still decodes (target 0), 6 bytes refused.
  - **`TestHostageEndText` (changed, H129):** the three new texts, nullptr for the retired reasons.
  - **`TestShowsHostageCounts` (changed, H129):** the third argument: Rebel false in every phase, SF and 0 as before.
  - **`TestHostageKiller` (removed or rewritten):** the killer latch is gone (C2); the developer rewrites it to the frag rule if it pins the killer team mapping (`tf_hostage_rules::HostageFragFor( int killerTeam )` -> +1 / -1 / 0, new pure helper used by `OnKilled`).
- `client/tf_bomb_selftest.cpp` `TestRoundDecide`: only if it enumerates `WhyName`: add "hostages-killed".
- `client/tf_bot_selftest.cpp`: any case that builds `HostageCounts` with `lastKiller` is updated to the new struct (compile-level).
- **Existing tests that change:** listed above, each forced by C2, H123, H124 or H129; AC1 and AC4 ask for them, so the design is **not** blocked.

## Evidence (short)

Test build, cs_office and cs_italy, 5 v 5 bots plus a human client (on each team in turn), about 3 natural rounds each plus the `killhalf`, `rescuehalf`, `sametick`, `endtexts` stages once: screenshots of the round-end text from both teams, the HUD counters from SF (with targets) and from a Rebel (none), the scoreboard after a Rebel kill (+1), an SF kill (-1) and a world kill (0), and the per-client send log (a Rebel client never in a `to=`).

## Files to create / change

- PrimeXT change: `game_shared/tf_round_rules.{h,cpp}`, `game_shared/tf_hostage_rules.{h,cpp}`, `server/tf_hostage_server.{h,cpp}`, `server/gamerules/tf_hostage_mode.cpp` (the decision call, `CountsFrame`, the end text), `client/hud_hostage.cpp`, `client/hud_spectate.cpp` (the new `ShowsHostageCounts` argument), `client/tf_hostage_selftest.cpp`, `client/tf_bot_selftest.cpp`, `client/tf_bomb_selftest.cpp` (if needed), `server/tf_hostage_test.cpp`, `server/bot/tf_bot_hostage_run.cpp` and `game_shared/bot/tf_bot_hostage.cpp` (they read `DecideHostage` / `lastKiller` today: switched to the new counts).
- `hl`: gitlink, evidence.

## Done when

Self-tests pass, the four stages are ok on both maps, clean x64 real and test builds, PR merged and tagged, gitlink bumped.
