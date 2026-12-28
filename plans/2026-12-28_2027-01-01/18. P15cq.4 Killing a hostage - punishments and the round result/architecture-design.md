# P15cq.4: Killing a hostage: next-round punishments and the last-hostage round result: architecture design

- **Task:** `18. P15cq.4 Killing a hostage - punishments and the round result`; feature: the human's item 3 and his answer to Q6; decisions
  H57-H62, H80. Replaces H34; changes H25(a); keeps H25(b)-(e), H26, H27, H32, H33.
- **Depends on:** P15cq.3 (`BeingRescued`, the leader at the time of death). Fork `tf/p15cq4-hostage-punish`; hl `features/p15cq4-hostage-punish`.

## Goal

The killer of a hostage, or the Special Force leader who lost it, spawns the next round with his secondary and melee only, by the H58 / H59
rules; the last hostage killed by a Rebel while it is being led out wins the round for the Rebels.

## Findings

- `tf_hostage_memory::MapMemory` holds one `penalised` key and `penaltyPending` (H34); `tf_hostage_server::OnRoundEnded` latches the last
  killer on `LastHostageKilled`; `ApplyPenalty` (from `OnRoundBegun`, after the respawns and the bots' kit) rolls 80 % and calls
  `tf_loadout_server::ApplyHostagePenalty`; `PenaltyLoadout` (primary and both grenade slots cleared, secondary or HK USP, melee or knife).
- `tf_hostage_server::OnKilled( hostage, attacker )` latches the killer's team (`HostageCounts::lastKiller`); `DecideHostage` row (a) reads it.
- `CNpcHostage::Killed` knows the follow state before clearing it (`m_bWasFollowing`).

## Design

| # | Decision |
|---|---|
| D4.1 | **Facts at the kill** (pure): `struct DeathFacts { int killerTeam; bool killerIsPlayer; tf_hostage_control::Control control; int leader; int leaderTeam; };` taken in `CNpcHostage::Killed` **before** any state change (the attacker as H27: a grenade's thrower, the C4's planter; `killerTeam` from `tf_teams`). |
| D4.2 | **Who is punished** (pure, `tf_hostage_memory::PunishmentsFor( const DeathFacts &f, int out[2] )`, returns 0-2 player indices, each a `Reason`): a Rebel killer and `!BeingRescued( control )` -> the killer (`Reason::RebelKilledHeld`); a Special Force killer -> the killer whatever the state (`Reason::SfKilledHostage`, H58); `control == LedBySf` -> the leader (`Reason::LostWhileLeading`, H59), whoever the killer is, also when the leader is the killer (listed once). The world or a non-player killer: only the leader row. A Rebel who kills a LedBySf hostage: not punished. |
| D4.3 | **Memory:** `MapMemory` replaces `penalised` / `penaltyPending` with `PlayerKey penalised[kMaxKillers]; Reason why[kMaxKillers]; int nPenalised;` (no duplicates: once per round however many hostages). `void Punish( MapMemory &m, const PlayerKey &k, Reason r )`, `bool IsPenalised( const MapMemory &m, const PlayerKey &k )`, `int TakePenalised( MapMemory &m, PlayerKey *out, Reason *why, int cap )` (copies and clears: next round only). `NoteLastHostageKiller`, `RollPenalty`, `kPenaltyChance` are removed. `Clear` empties the list (map change, H31). H32 (`NoteHostageDeath` adding SF killers) and H33 (`followingDeaths`) are kept unchanged. |
| D4.4 | **Apply:** `tf_hostage_server::OnKilled` calls `PunishmentsFor` and `Punish` for each; `OnRoundEnded` no longer latches anything for H34; `ApplyPenalty` (same call site, `OnRoundBegun`) takes the list and, for each player in the game and alive, calls `ApplyHostagePenalty` (unchanged: secondary or HK USP + melee, no primary, no grenades), 100 %, humans and bots (H62). Log per player: `TFLOADOUT hostage-penalty player=%d name=%s bot=%d team=%d reason=%s removed=%d kept=%s`; a punished player who left: `... not in the game: nothing to do`. |
| D4.5 | **Telling him:** at that spawn the punished human gets a centre text for 5 s and a chat note to him only (the P15cn.3 / P15co.4 note path), text by reason: "Punished: you killed a hostage. Secondary weapon only this round." / "Punished: a hostage you led was killed. Secondary weapon only this round." Bots get nothing. |
| D4.6 | **Round result** (H60): `HostageCounts` gains `bool lastKilledLed` (latched with `lastKiller` in `OnKilled`: `control == LedBySf` at the kill). `DecideHostage` row (a), every hostage dead: `lastKiller == Rebel && lastKilledLed` -> `{ Rebel, LastHostageKilled }`; `lastKiller == Rebel && !lastKilledLed` -> `{ SpecialForce, LastHostageKilled }`; `SpecialForce` -> `{ Rebel, LastHostageKilled }`; `None` -> `{ Draw, HostagesDead }`. Rows (b)-(e) and their order unchanged (H61; H26: the rule applies only when every hostage is dead, so 2 rescued + 2 dead is still (b), Special Force). The round-end text `"%s killed the last hostage"` serves both winners (the winner banner tells the team). |
| D4.7 | **Ghost on cs_**: the same rules (a ghost Rebel's kill of a held hostage punishes him; his loadout is the Ghost one, so the penalty keeps only what the Ghost rule allows plus the melee weapon). |

## Database / API / environment changes

None / none / none.

## Tests to define

- `client/tf_hostage_selftest.cpp` new **`TestPunishmentsFor`**: Rebel kills Held / GoingHome / LedByRebel / Lost / EscapingAlone -> killer
  punished; Rebel kills LedBySf -> only the leader; Special Force kills Held -> killer; Special Force kills LedBySf (other leader) -> killer and
  leader; the leader kills his own -> listed once; the world kills LedBySf -> leader only; the world kills Held -> nobody.
- **`TestHostageMemory`** (changed, approved H80): the `NoteLastHostageKiller` / `IsPenalised` rows replaced by `Punish` / `IsPenalised` /
  `TakePenalised` rows (no duplicates, table full ignores the rest, `TakePenalised` clears, `Clear` forgets); the H32 / H33 rows unchanged.
- **`TestRolls`** (changed): the `RollPenalty` row removed (`RollRefuses` kept).
- **`TestPenaltyLoadout`**: unchanged (the same loadout).
- **`TestDecideHostage`** (rows added, approved H80; no existing row changes because `lastKilledLed` defaults to false): every hostage dead,
  Rebel killer, led -> Rebel / last-hostage-killed; the same with the clock out in that frame -> Rebel; with every Special Force dead in that
  frame -> Rebel; with every Rebel dead -> Rebel (row (a) before (c)); Special Force killer, led -> Rebel; the world, led -> draw; 2 rescued +
  2 dead, last by a Rebel while led -> Special Force / hostages-rescued (b); the `neverDraw` loop extended over `lastKilledLed`.
- Server stage `tf_test_hostage punish` on `cs_office`: (1) a Rebel bot kills a held hostage -> next round he spawns secondary + knife;
  (2) a Rebel kills a Special Force-led hostage -> no penalty for him, the leader penalised; (3) a Special Force bot kills one -> penalised;
  (4) the last hostage killed by a Rebel while led -> `TFROUND ... winner=rebel why=last-hostage-killed`; (5) the last one killed by a Rebel
  while Lost -> winner special-force.
- **Existing tests that change (approved, H80):** `TestHostageMemory`, `TestRolls` (above); `TestDecideHostage` only gains rows.

## Files to create / change

- `game_shared/tf_hostage_memory.h/.cpp`, `game_shared/tf_round_rules.h/.cpp`
- `server/npc/npc_hostage.cpp` (`Killed`: the facts), `server/tf_hostage_server.h/.cpp` (`OnKilled`, `OnRoundEnded`, `ApplyPenalty`, the note)
- `server/tf_loadout_server.cpp` (unchanged unless the log needs the reason), `server/tf_hostage_test.cpp`, `client/tf_hostage_selftest.cpp`
- `game/primext/TACTICAL_FORCE.md` (memory and win paragraphs)

## Contract

```cpp
namespace tf_hostage_memory {
enum class Reason : unsigned char { None = 0, RebelKilledHeld, SfKilledHostage, LostWhileLeading };
struct DeathFacts { int killerTeam; bool killerIsPlayer; int killer; tf_hostage_control::Control control; int leader; };
int PunishmentsFor( const DeathFacts &f, int outPlayer[2], Reason outWhy[2] );
void Punish( MapMemory &m, const PlayerKey &k, Reason r );
bool IsPenalised( const MapMemory &m, const PlayerKey &k );
int TakePenalised( MapMemory &m, PlayerKey *out, Reason *why, int cap );
const char *ReasonName( Reason r );	// "rebel-killed-held" "sf-killed-hostage" "lost-while-leading"
}
namespace tf_round_rules {
struct HostageCounts { int total, alive, rescued, dead; HostageKiller lastKiller; bool lastKilledLed = false; };
}
```

## Done when

The self-tests pass, the stage logs the five cases, x64 real and test builds are clean, the real-build smoke is clean, and `TACTICAL_FORCE.md`
and (in P15cq.11) CLAUDE.md state the new rules with H34 removed.
