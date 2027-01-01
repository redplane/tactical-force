# 99. P15dc.1 The gun is kept on respawn, and the Sequential order - architecture design

- **Task:** folder 99, P15dc.1, feature F80. Decisions O1-O10, O15, O16, readings R1, R8, R9 (`gun-game-order-p15dc/goal.md`, approved by
  the human 2027-01-01; features and readings approved 2027-01-02: "approve").
- **Depends on:** none (builds on P15cz, tasks 77-82, merged). **Needed by:** 100, 101. Fork branch `tf/p15dc1-gungame-order` from
  `tf-base-496` (or the latest `tf-base-N`); hl branch `features/p15dc1-gungame-order`. Own worktree and own dist.
- **Status:** ready. One existing check changes meaning (the `tf_test_gungame notes` line "a spawn shows the roll line", see "Tests"); it
  follows from O1 / R8 and is listed for the human's confirmation (question Q-DC1 in `architecture.md` section P15dc); everything else can be
  built now.
- **Author:** architect agent, 2027-01-02. Code read at PrimeXT `tf-base-496` (`5372466e`): `server/tf_gungame_server.{h,cpp}` (`BeginMap`,
  `EquipSpawn`, `OnKill`, `OnDeath`, `OnMatchStart`, `OnDisconnect`, `Frame`, `Reequip`, `DrawOne`, the `tf_test_gungame` stages),
  `game_shared/tf_gungame_rules.{h,cpp}`, `game_shared/tf_deathmatch_type.{h,cpp}`, `server/gamerules/tf_tdm_mode.cpp` and
  `tf_ffa_mode.cpp` (`PlayerKilled`, `StartMatch`, `FragDelta`), `server/gamerules/tf_match_mode.cpp` (`RespawnDead`: every player on a team
  is respawned at a match start, living or dead).
- **Conventions followed:** pure rules in `game_shared` (no engine calls) checked by the client self-test `tf_gungame_selftest`; a per-map
  host setting read once in `BeginMap` with a one-shot vote cvar beside it (the `tf_deathmatch_type` / `tf_zombie_type` pattern); `TF...` log
  lines in both builds, tools and self-tests under `#ifdef TF_DEV_TESTS`; the file and comment style of the neighbouring `tf_*` files.

## Goal

In a Gun game match a player's gun changes only on his own counting kill (a respawn gives the same gun back, freshly loaded), and a new host
setting `tf_gungame_order` picks how the next gun is chosen: Random (today's draw) or Sequential (one shuffled list of the whole pool per map,
walked by everybody, one step per counting kill, a new shared shuffle after the last gun).

## How it works

1. **The order per map load.** `tf_gungame_server::BeginMap` (already reading `tf_deathmatch_type`) also reads the order: the one-shot
   `tf_gungame_order_vote` first (a valid word: `why=voted`; the cvar is cleared at once at every map load, used or not, so a voted order never
   reaches the map after), else the host's `tf_gungame_order` (`why=host`; an unknown text: Random, `why=bad-host`, logged
   `TFGUNGAME order-bad value="..."` once per map). The order matters only when the map plays Gun game (`g_match`, chosen or drawn by Random);
   otherwise it is logged with `match=off` and ignored. Log (new line, after the existing `TFGUNGAME type=` line):
   `TFGUNGAME order=<sequential|random> requested=<word> why=<host|voted|bad-host> match=<on|off>`. Task 100 adds the vote that writes the
   one-shot cvar; 99 registers it so the read path is complete and testable (`tf_dev`-free: set it by hand in a test run).
2. **The Sequential list (O5, O7, R1).** In a Sequential Gun game map `BeginMap` builds pass 1 from the pool (`tf_gungame_rules::BuildPool`,
   26 guns today) with a seed from `RANDOM_LONG`: every pool gun once, shuffled (`tf_gungame_rules::AppendPass`). The list is one array for the
   whole map shared by every human and bot of both teams. Log `TFGUNGAME seq pass=1 n=26 seed=<s> first=<class> prev-last=none list=<a,b,...>`.
   When any player needs a step beyond the list, the server appends the next pass once (a new shuffle of the whole pool; its first gun is never
   the last gun of the pass before: O6, G11) and logs `TFGUNGAME seq pass=<p> n=26 seed=<s> first=<class> prev-last=<class> list=...`; every
   later player reads the same entries.
3. **Per-player memory (by slot, as P15cz D1.4).** `g_last[s]` (the weapon id of the gun he holds or held last: the **kept gun**, 0 = none
   yet), new `g_step[s]` (Sequential: his 0-based step in the list, -1 = none yet), `g_pending[s]` (his counting kills not applied yet). Cleared
   at map load (`BeginMap`), at every match start (`OnMatchStart`, O4) and at disconnect (`OnDisconnect`, O4 reconnect = new player). **Never
   cleared by a death, a team change or a spectator switch** (O2, O3).
4. **A counting kill (unchanged judging).** `OnKill( killer, v )` still queues one entry in `g_pending` per counted kill that re-rolls
   (`v.reroll`; not the kill that enters the knife stage or wins). **New:** it queues also while the killer is dead (a kill in the same moment
   as his death, or his grenade after he died, O2), and `OnDeath` **no longer clears** `g_pending`.
5. **Applying the kills: one function for both orders.** `int Advance( int slot, int n, int &stepOut )`: Random: n chained draws
   (`DrawOne( last )`, each excluding the one before, the last kept: AC5 unchanged, logged `TFGUNGAME roll player= n=k/n weapon= last=` as today);
   Sequential: `g_step[s] += n` (from -1 the first step is 0), extending the list when needed, the gun is the list entry at the new step, logged
   `TFGUNGAME step player=%d n=%d step=%d pass=%d weapon=%s last=%s`. `tf_dev_gungame_force` still overrides the gun in both orders (the step
   still moves).
6. **`Frame()` (living players, unchanged except the choice).** Knife stage: pending dropped, strip to the knife (unchanged). Pending > 0:
   `Advance` then `Reequip( "roll" )` and the centre line "New weapon: <name>" (unchanged text, O12: no step counter).
7. **`EquipSpawn()` (every spawn, humans and bots).** No longer clears `g_pending`. In order:
   - knife stage (P15cz, R2) or `fy_` / `aim_` melee-only map: knife only; pending kills are dropped in the knife stage (the standing never
     goes down) and, on a melee-only map, applied to the memory as `Frame` does today (the knife is handed);
   - else **first spawn of the player in this match** (`g_last[s] == 0` and `g_step[s] < 0`): Random: one draw (R9); Sequential: step 0, the
     first gun of the list (O9); then any pending kills are applied on top (a player can have counted knife kills before his first gun only
     on a melee-only map); why `spawn-first`, the centre line shown;
   - else **pending kills** (kills made at or after his death, O2): `Advance( n )`, why `spawn-next`, the centre line shown, logged
     `TFGUNGAME spawn-apply player=%d pending=%d`;
   - else **the kept gun** (O1, R8): `Reequip` with `g_last[s]` (Sequential: the list entry at `g_step[s]`, which is the same gun), why
     `spawn-kept`, **the centre line "New weapon: <name>"** (Q-DC1, D1.6), logged `TFGUNGAME keep player=%d weapon=%s order=%s step=%d`.
   `Reequip` is unchanged (strip, `BeginGunGame`, no armour, the knife and the gun with `GiveSpare`, select instantly), so a kept gun comes fully
   loaded with fresh spare rounds and the carry limit reset exactly as a roll (O1: M4A1 90 spare). The equip line gains `order=<word>
   step=<n|->` at its end.
8. **Match start and restart (O4).** `OnMatchStart` (the TDM / FFA `StartMatch`, which respawns every player on a team) clears `g_last`,
   `g_step`, `g_pending` of every slot, keeps the Sequential list (the same list, R1), so every player starts at step 0 of the same pass 1
   (Random: a new random gun). Log `TFGUNGAME restart order=%s first=<class|->`.
9. **Bots (O16).** No bot code: bots spawn through `EquipSpawn` and roll in `Frame` like humans, so they keep their gun on respawn and walk the
   same list. The `botguns` test tool keeps working (its re-equip after a respawn becomes a no-op).

## Decisions (architect, within O1-O16, R1-R9)

| # | Decision |
|---|---|
| D1.1 | **The order type** lives in a new `game_shared/tf_gungame_order.{h,cpp}` (compiled into the server, the client and the menu DLL; task 100 uses it in the Create Server row, the vote and the server list): `Order { Sequential = 0, Random, Count }` (the tile / segment order "Sequential, Random" of O13), `kDefaultOrder = Random` (O10, R6); words `sequential`, `random`; labels "Sequential", "Random"; `FromWord` accepts a word or a label, letter case and spaces ignored (the `tf_deathmatch_type` rule). |
| D1.2 | **The pass (O5, O6).** `AppendPass` is a Fisher-Yates shuffle of the pool driven by a small pure generator seeded by the server (xorshift32 on the seed; a seed of 0 is replaced by a fixed non-zero value), so the self-test can check it deterministically. If the pass's first gun equals the last gun of the list so far and the pool has more than one gun, the first entry is swapped with entry `1 + r % ( n - 1 )` (still a permutation: no gun twice in one pass). A pool of one gun appends it anyway and reports `repeatForced` (logged `TFGUNGAME repeat-forced`); an empty pool appends nothing (the player keeps the knife, `TFGUNGAME pool-empty`, as P15cz D1.3). |
| D1.3 | **List size.** `tf_gungame_rules::kMaxSequence = 256` entries. A player's step never passes limit - 2 (the kill that reaches limit - 1 does not step; the limits are clamped to 10..150), so at most step 148 plus one pass of at most `kMaxPool` 48: 196 < 256. Defensive rule if it is ever full (a larger pool or limit later): `IdAt` wraps inside the last stored pass, logged `TFGUNGAME seq-full step=%d` once per map; never a hang, never an empty hand. |
| D1.4 | **"First spawn"** = no gun given in this match yet (`g_last == 0`, `g_step < 0`). A late joiner, a reconnect (slot cleared at disconnect), the first spawn of a map and every spawn after a match start are first spawns. A spectator who never played is a first spawn when he joins a team. |
| D1.5 | **Kills at or after death (O2).** The pending queue is kept through death; `Frame` applies it to living players, `EquipSpawn` to a respawning one. A kill by a player who already left the server has no slot (`k` is not a player) and changes nothing (edge case of the description). A kill that took the team / player to limit - 1 leaves him in the knife stage at respawn; his pending kills are dropped there. At most `kMaxPendingRolls` 8 entries (unchanged). |
| D1.6 | **Every spawn shows the centre line, a kept respawn too** (human 2027-01-02, Q-DC1: "still appear"). "New weapon: <name>" shows at every spawn (first spawn, kept gun, kill applied at respawn) and every roll or step. The P15cz `notes` check "a spawn shows the roll line" keeps its meaning. |
| D1.7 | **Team change and spectator (O3).** Nothing clears the slot memory on a team change or a spectator switch, so the next spawn gives the kept gun / step; P15cz R2 still applies first (a TDM team at limit - 1 spawns him knife only; back on the other team he gets his kept gun). In FFA a player's frags are his own, so a spectator round trip keeps his standing. |
| D1.8 | **Restart keeps the list (O4, R1).** `OnMatchStart` never rebuilds the list; only `BeginMap` does (a map change builds a new one). |
| D1.9 | **Random order is exactly P15cz except the respawn** (AC5): no new draw at a non-first spawn; the draw, the no-repeat memory (`g_last`), the multi-kill chain and the logs are unchanged. |
| D1.10 | **Single-player, Default TDM / FFA, Ghost, Zombie, classic:** `g_match` is false, nothing runs (unchanged). |

## Database changes

None.

## API changes

None (no HTTP API, no network change in this task; the server list key, the vote and the version are task 100).

## Environment variables

None. Server cvars (not environment variables):
- `tf_gungame_order` (new): `random` (default) | `sequential`; `FCVAR_SERVER`; read once per map load by `tf_gungame_server::BeginMap`;
  unknown = Random, logged once; ignored unless the map plays Gun game. A dedicated server sets it in its config.
- `tf_gungame_order_vote` (new, `FCVAR_UNLOGGED`, default ""): internal one-shot for the voted map (written by task 100's `ChangeLevel`), read
  and cleared by `BeginMap` at every map load. Never set by hand (a test run may).
- Test build only: `tf_test_gungame <stage>` gains the stages listed under "Tests"; `tf_dev_gungame_roll <player> [n]` now moves n steps in
  Sequential (unchanged syntax).

## Contract

```cpp
// game_shared/tf_gungame_order.h (new; server, client, menu)
namespace tf_gungame_order
{
enum class Order : unsigned char { Sequential = 0, Random, Count };
constexpr Order kDefaultOrder = Order::Random;
const char *Word( Order o );			// "sequential", "random"; "" for Count
const char *Label( Order o );			// "Sequential", "Random"; ""
bool FromWord( const char *text, Order &out );	// a word or a label, letter case and spaces ignored; false (out = Random) otherwise, nullptr and ""
Order FromSaved( const char *saved );		// FromWord, else kDefaultOrder
}

// game_shared/tf_gungame_rules.h (additions)
namespace tf_gungame_rules
{
constexpr int kMaxSequence = 256;
struct Sequence { int ids[kMaxSequence]; int n = 0; int passes = 0; int passLen = 0; bool full = false; };
void ClearSequence( Sequence &s );
// appends one pass: every pool id once, shuffled by seed (D1.2); its first id differs from s.ids[s.n - 1] when poolN > 1; returns the entries
// appended (0 for an empty pool or a full list: s.full = true); repeatForced when a one-gun pool repeats the last id
int AppendPass( Sequence &s, const int *poolIds, int poolN, unsigned seed, bool &repeatForced );
bool NeedsPass( const Sequence &s, int step );	// step >= s.n and the list is not full
int IdAt( const Sequence &s, int step );		// the entry at step (0-based); past a full list: wraps inside the last pass (D1.3); -1 for an empty list or step < 0
int PassOf( const Sequence &s, int step );		// 1-based pass number of a step (for the logs)
}

// server/tf_gungame_server.h (additions / changes)
namespace tf_gungame_server
{
constexpr const char *kOrderCvar = "tf_gungame_order", *kOrderVoteCvar = "tf_gungame_order_vote";
tf_gungame_order::Order MatchOrder( void );		// the order of this map's Gun game match (Random outside a Gun game match)
tf_gungame_order::Order RequestedOrder( void );	// the word asked for this map (vote or host), whether or not the map plays Gun game
int Step( int slot );					// Sequential: his 0-based step, -1 none (tests, task 101 evidence)
const tf_gungame_rules::Sequence &List( void );		// the map's list (tests)
// changed behaviour (same signatures): EquipSpawn (first / next / kept, section 7), OnKill (queues while dead), OnDeath (keeps the queue),
// OnMatchStart (clears the slots, keeps the list), OnDisconnect (clears g_step too), BeginMap (reads the order, builds pass 1), Frame (Advance)
}
```

## Files to create / change

Fork (`redplane/PrimeXT`):
- New: `game_shared/tf_gungame_order.{h,cpp}`.
- Changed: `game_shared/tf_gungame_rules.{h,cpp}` (the sequence), `server/tf_gungame_server.{h,cpp}` (sections 1-8, the new and changed
  `tf_test_gungame` stages), `client/tf_gungame_selftest.cpp`, `server/CMakeLists.txt`, `client/CMakeLists.txt` and the top `CMakeLists.txt`
  menu list (`tf_gungame_order.cpp`, used by task 100's menu), `TACTICAL_FORCE.md` (a short "Gun game weapon order (P15dc.1)" paragraph
  under "Gun game"; the full text is task 101).
- hl: the gitlink only.

## Tests to define

Client self-test `tf_gungame_selftest` (test build), new functions:
- `TestGunGameOrderWords`: words and labels both ways, letter case and spaces ("Sequential", " RANDOM "), "" / nullptr / "x" -> false and
  Random, `FromSaved( "" )` Random, `kDefaultOrder` Random, Count gives "".
- `TestGunGamePass`: `AppendPass` on the real pool (`BuildPool`) gives n entries, each pool id exactly once; the same seed gives the same pass,
  200 different seeds give at least 2 different first guns; seed 0 works; an empty pool appends 0; a one-gun pool appends it with
  `repeatForced` on the second pass.
- `TestGunGameNewPass` (O6): for 500 seeds, two passes in a row: the first entry of pass 2 differs from the last of pass 1; pass 2 is again a
  permutation; `NeedsPass` true exactly at `step == n`.
- `TestGunGameSequenceSteps` (O15, O9): `IdAt( 0 )` is the first gun; steps 0..51 across two passes never give the same gun twice in a row;
  `PassOf` 1 / 2; `IdAt( -1 )` -1; a list filled to `kMaxSequence` sets `full`, `NeedsPass` false and `IdAt` beyond it wraps inside the last
  pass (D1.3).
- Existing functions unchanged (`TestGunGameDraw`, `TestGunGameJudge`, ...).

Server stages `tf_test_gungame <stage>` (test build; a listen server with `tf_mode tdm|ffa`, `tf_deathmatch_type gungame`, bots; kills through
the real damage path `Kill`):
- `kept` (either order): player 1 in the gun stage, note his gun; killed by the world (no counting kill) and revived -> the same gun, in hand,
  clip full, reserve and carry limit equal to what `GiveSpare` gives for it (M4A1 90 via `tf_dev_gungame_force weapon_m4a1`), no
  "New weapon" line; the same for a bot.
- `posthumous` (O2): player 1 dead; `Kill( h, v )` while he is dead -> score + 1, `g_pending` 1, no re-equip while dead; `Revive( h )` -> the
  next gun (Random: a different one; Sequential: the next step), one "New weapon" line, `TFGUNGAME spawn-apply`.
- `posthumous-knife`: the same with his score at limit - 2 -> the kill takes him to limit - 1; at respawn knife only, pending dropped.
- `order` (map loaded with `tf_gungame_order sequential`): `MatchOrder()` Sequential, the list has one pass of the pool size, every human and
  bot at their first spawn holds `IdAt( 0 )` and `Step` 0.
- `seq-steps`: player 1 kills 1 -> step 1, gun `IdAt( 1 )`; `tf_dev_gungame_roll 1 3` -> step 4, gun `IdAt( 4 )`, one centre line; a bot's kill
  moves only the bot's step; a teammate's kill (TDM) never moves player 1's step (O8).
- `seq-pass`: `g_step` of player 1 set to `n - 1`, one kill -> a second pass appended once (`passes` 2), his gun `IdAt( n )` differs from
  `IdAt( n - 1 )`; a bot set to `n - 1` and stepped gets the same `IdAt( n )` and no third pass is built (R1).
- `seq-late`: a bot kicked and added again (a new slot) spawns at step 0 (O9); player 1's step is unchanged.
- `seq-team` (TDM): player 1 at step 3 moved to the other team and to spectator and back -> step 3 and the same gun (O3); a bot moved to a team
  at limit - 1 spawns knife only and, moved back, gets its kept gun (R2).
- `restart`: after steps and kills, the stage runs the match-start path (`tf_gungame_server::OnMatchStart()` then a respawn of every player on
  a team, as `StartMatch` does through `RespawnDead`) -> every player on a team at step 0 with `IdAt( 0 )` (Sequential) / a gun (Random), the
  list's first 5 entries unchanged (the same list). The evidence also shows a real restart: every player to spectator (the mode goes Idle)
  and back (the mode's `StartMatch`), `TFGUNGAME restart` in the log.
- `order-vote`: `tf_gungame_order_vote sequential` set by hand, map reload -> `why=voted`, the cvar empty after the load; next reload
  `why=host`.
- `order-bad`: `tf_gungame_order zzz`, map reload -> Random, one `TFGUNGAME order-bad` line.

Existing checks that must change: none (Q-DC1 answered 2027-01-02: the line still shows on a kept respawn, so `notes` "a spawn shows the roll line" keeps its meaning).
Every other stage keeps its meaning: `spawn`, `roll`, `nocount`, `multikill` (Random), `knife-ffa`, `knife-tdm`, `carry`, `join` ("moved back,
it spawns with a gun": now its kept gun), `notes`, `botguns` (its re-equip after a respawn becomes a no-op).

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `run.bat` 1600x900; short)

1. `tf_gungame_selftest` and every `tf_test_gungame` stage (old and new): 0 failed, in one TDM and one FFA run.
2. One short FFA Gun game match with bots in Random: `TFGUNGAME keep` lines after deaths without kills, `roll` after kills; a screenshot of a
   respawn with the same gun.
3. One short TDM Gun game match with bots in Sequential: the `seq pass=1` line, a human and two bots with the same `weapon=` at the same
   `step=`, a `seq pass=2` line (via `tf_dev_gungame_roll`) with `first` different from `prev-last`.
4. Default TDM one short match: unchanged (`TFLOADOUT equip`, no `TFGUNGAME` equip lines).
5. Real-build smoke (`scripts\smoke-map.bat`, logcheck clean) with `tf_mode ffa`, `tf_deathmatch_type gungame`, `tf_gungame_order sequential`.

## Done when

The self-tests and stages pass (0 failed, with the one confirmed check change); the evidence shows each item above; the x64 real and test
builds succeed; the fork PR is merged and tagged `tf-base-N+1`; the hl PR bumps the gitlink.
