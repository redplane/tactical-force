# P15cl.5 - Ghost bots moving as a group all attack when a flashbang goes off - architecture design

**Status: AWAITING HUMAN CONFIRMATION** (questions L5.1 - L5.5). Nothing is implemented. No existing test changes.

- **Task:** `p15cl5-ghost-group-flash-attack` (P15cl.5, item 2 of the human's 2026-12-25 Ghost feedback; feature F15cl.5).
- **Depends on:** P15cl.4 (burst event, `GuessBlindLeft`, `FlashChargeWorth`, the flash charge), P15cf.10, P15cj.1.
- **Goal:** ghost groups: shared flash knowledge, a group charge on a burst, one flash per group at a time, a bolder charge rule for a group.
- **Single-player / multiplayer:** keyed on `tf_ghost_server::MatchOn()`; bots and Ghost are multiplayer only.

---

## 0. QUESTIONS for the human

| # | Question | Architect's default |
|---|----------|---------------------|
| L5.1 | What is "a group"? | Living ghosts each within 8 m of another member (a chain), at most 96 u apart in height; bots and human ghosts both count, only bots obey. |
| L5.2 | Share knowledge inside a group (a member knows what a teammate within 8 m knows, like a callout)? | Yes, for the Special Force players' last known positions and the flash guesses only. |
| L5.3 | How are attackers spread? | Each bot takes the nearest guessed-blind player that has fewer than 2 attackers; when every one has 2, the nearest. |
| L5.4 | A group charge goes even when K Special Force players who are not blinded see a member, as long as the group is bigger (N > K)? | Yes. |
| L5.5 | Should a group throw a flashbang on purpose to start a rush (one member, when a target is within the 12 m throw range)? | Yes, one flash per group at a time (the others keep theirs for later). |

---

## 1. What exists
- P15cl.4: `tf_ghost_bot::OnFlashBurst`, the per-bot guesses `blindGuessUntil[]`, the flash charge.
- P15cj.1 `GhostRebelStep` flash ask (`chargeWant`, `flashAsk`, the grenade planner's forced throw `Opportunity::GhostCharge`).
- `tf_ghost_bot::Frame` (server, every frame), `tf_bot::MakeGroups` of the Zombie humans (`tf_bot_zombie`) is a different rule (groups of at most 4 by
  nearest, for spot assignment); the ghost group is a proximity chain, so it is its own small pure rule.

## 2. Design

### D1 - groups (pure + server)
- `int GhostGroups( const GroupPos *p, int n, float linkU, float maxDzU, int *group )`: connected components of the "within linkU horizontally and maxDzU
  vertically" graph; group ids 0..; returns the number of groups; NaN positions are alone.
- `tf_ghost_bot::Frame` recomputes the groups of the living ghosts every 0.5 s (`kGhostGroupLinkM` 8 m, `kGhostGroupDzU` 96 u) and keeps `GroupOf( entindex )`,
  `GroupSize( id )`. Log on a change: `TFGHOST group id=<g> members=<a,b,c>`.

### D2 - shared knowledge
- At each burst (P15cl.4 D3) the guesses of every member of a group are merged into every bot of the group (max of `blindGuessUntil` per Special Force
  player). The members' fresh memories (Seen / LastSeen / Heard < 3 s) of Special Force positions are read through a group query used only by the
  ghost code (`tf_ghost_bot::GroupKnows( group, sf, now, Vector &pos )`); the bot's own `m_mem` is not written (no knowledge leaks into the normal fight).

### D3 - the group charge
- `int PickGroupTarget( const float *distU, const int *attackers, const float *leftS, int n )` (pure): nearest index with attackers < 2 and
  `FlashChargeWorth`; else nearest worth; -1 none.
- `bool GroupChargeSafe( int groupSize, int watchersNotBlind )` (pure): groupSize >= 2 and groupSize > watchersNotBlind.
- In `GhostRebelStep`, a bot of a group of 2+ uses the group's merged guesses; its target is `PickGroupTarget` (the counts kept per group for this burst);
  the charge's "others see me" test becomes `GroupChargeSafe` instead of "nobody else sees me". The carrier keeps its rule (fights only within 3 m).
- Log: `TFBOT ghost-attack ... why=group-flash group=<g> size=<n>`.

### D4 - one flash per group
- A bot of a group that wants to throw (P15cj.1 flash ask, or the new group-start ask below) first checks `tf_ghost_bot::GroupFlashBusy( group, now )`;
  when busy it skips its own flash (`flashDone` for this approach, `why=group-flash-busy`) and waits for the burst instead (the group charge follows).
- Group start (L5.5): a group of 2+ with a member that has a Seen Special Force target within 12 m and a flashbang, and no flash on the way, asks that member
  to throw (the member nearest the target); the throw goes through the existing forced-throw planner.
- Log: `TFBOT ghost-flash slot=<n> target=<p> ask group=<g>` and `skipped why=group-flash-busy`.

## 3. Database changes
None.

## 4. API changes
None.

## 5. Environment variables
None.

## 6. Tests to define
- `client/tf_bot_selftest.cpp`: `TestGhostGroups` (2 at 7.9 m -> one group; 8.1 m -> two; a chain of 3 at 7 m steps -> one; height 100 u -> apart; NaN
  alone; n = 0), `TestPickGroupTarget` (spread over 2 players, the cap of 2, nobody reachable -> -1, ties), `TestGroupChargeSafe` (1 member -> false,
  2 vs 1 -> true, 2 vs 2 -> false, 3 vs 2 -> true).
- `server/bot/tf_bot_ghost_rebel_test.cpp`: setup with 2 and 3 ghost bots (`setup ... group <n>`), checks `check group <n>`, `check groupcharge <n>` (n bots
  charged within 0.5 s of the burst), `check onegroupflash` (one throw per group).
- **Existing tests that must change:** none.

## 7. Files to create / change
`game/primext/game_shared/bot/tf_bot_ghost.{h,cpp}`, `game/primext/server/bot/tf_bot_ghost_run.cpp`, `tf_bot_ghost_server.h`, `tf_bot.h`,
`game/primext/server/bot/tf_bot_ghost_rebel_test.cpp`, `game/primext/client/tf_bot_selftest.cpp`, `game/primext/TACTICAL_FORCE.md`.

## 8. Contract
```cpp
namespace tf_bot {
constexpr float kGhostGroupLinkM = 8.0f, kGhostGroupDzU = 96.0f; constexpr int kGroupAttackersPerSf = 2;
int GhostGroups( const GroupPos *p, int n, float linkU, float maxDzU, int *group );
int PickGroupTarget( const float *distU, const int *attackers, const float *leftS, int n );
bool GroupChargeSafe( int groupSize, int watchersNotBlind );
}
namespace tf_ghost_bot {
int GroupOf( int entindex );  int GroupSize( int group );
bool GroupKnows( int group, int sf, float now, Vector &pos );
bool GroupFlashBusy( int group, float now );  void NoteGroupFlash( int group, float until );
}
```

## 9. Evidence (test build, `tf_mode ghost`, bots)
Live-check lines; natural matches on de_dust2 and cs_italy_cz with `TFGHOST group` and `why=group-flash` lines and the kills within 5 s of a burst;
a reveal-on screenshot sequence of a group rush; real-build smoke run.

## 10. Done when
Self-tests and live checks pass; build clean; TACTICAL_FORCE.md updated; L5.1 - L5.5 answered.
