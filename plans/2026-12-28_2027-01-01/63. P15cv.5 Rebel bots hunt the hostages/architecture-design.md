# P15cv.5 Rebel bots hunt the hostages - architecture design

- **Task:** 63, P15cv.5, feature F44. Decision H127 (`hostage-rescue-p15cv/goal.md`, approved 2026-12-31). Replaces the Rebel part of P15ct.4 (H87 ambush and chase, H88), `RebelProtects` / the Rebel hold-fire for hostages (H63 Rebel half), `HunterPick` (H78) and the P15cu.6b ghost cs_ mission (the led hostage by `HunterPick`). Special Force bots are unchanged (P15ct.5 escort plan, hold fire for every hostage, the frag rule of task 60).
- **Depends on:** 59 (Rebel spawns in the band), 60 (no Rebel control, no Rebel frag), 61 (the kill target). Needed by 64.
- **Code read:** PrimeXT `tf-base-467` plus 59-61: `game_shared/bot/tf_bot_hostage.{h,cpp}` (`ZoneHolderCount`, `DealZones`, `LeashAllowsChase`, `RebelProtects`, `HoldsFireFor`, `HunterPick`, `AmbushIndex`, `HunterRoute`, `HunterPhaseFor`, `HostageInLineOfFire`, `PickClearAimPoint`, `GroupHostages`), `server/bot/tf_bot_hostage_run.cpp` (`HostageMissionStep`, `HunterDecide`, `HostageHunterStep`, `HostageShootStep`, the holder post and leash), `server/bot/tf_bot_team.cpp` (the split), `server/bot/tf_bot_perception.cpp` (the line-of-fire hold), `server/bot/tf_bot_ghost_run.cpp` (`GhostHostagePick`, `GhostHostageMove`), `game_shared/bot/tf_bot_ghost_sneak.{h,cpp}`, `server/bot/tf_bot_trace_budget` (P15ct.1), `server/npc/npc_hostage.cpp` (the voice emit).
- **Scope:** multiplayer hostage rounds with bots (Default and Ghost on cs_ maps, `tf_mode hostage`). Bots are multiplayer only.
- **Branches / worktree:** PrimeXT `tf/p15cv5-rebel-bots-hunt-hostages`; `hl` `features/p15cv5-rebel-bots-hunt-hostages`. Own worktree and dist.

## Goal

Rebel bots keep the holder / hunter split; hunters go for the hostages first (by map knowledge of the start positions, then only what they see or hear), shoot any hostage they see, and hunt Special Force when no hostage is left to find; holders keep their zone and shoot any hostage in sight; no Rebel bot holds fire for a hostage.

## Database changes / API changes / Environment variables

None.

## Design

### D1 - the split (H127 keeps the P15ct.4 counts)

- Unchanged: once per round, `ZoneHolderCount` holders dealt by `DealZones`, the rest hunters, a late joiner takes the smaller side, the split is not re-made. **Ghost bots now join the split** (H127: "Ghost bots on cs_ maps follow the same plan"; P15ct.4 left them out): a ghost holder stands its post with the ghost ambush style, a ghost hunter hunts with the sneak approach (D4).
- The escort-route dependency of the split goes (hunters no longer use ambush points): the split runs at the first live tick. `AmbushIndex`, `HunterRoute`, `HunterPhaseFor`, `HuntPhase`, `HuntersFor`, the ambush members and `kAmbushSpacing` are deleted; `tf_bot_escort_routes` stays (Special Force uses it).
- Log at the split: `TFBOTH split holders=<n> hunters=<n> zones=<z:n,...> groups=<g:n,...> ghosts=<0|1>` (groups = the hunters heading for each start group).

### D2 - what a Rebel bot knows about the hostages (H127: start positions, then sight or sound only)

Per bot (technical call: per bot, not shared by the team, so no bot learns through a wall what a teammate saw), `server/bot/tf_bot.h`:

```cpp
struct HostageIntel { Vector pos; float at; unsigned char source; bool gone; };	// source 0 start, 1 seen, 2 heard; gone: searched there and not found
HostageIntel m_hostIntel[tf_hostage_server::kMaxRecords];		// by record index, filled from RecordOrigins at the round start
```

- **Seen:** at 4 Hz each living Rebel bot tests the living hostages within 50 m and its view cone (the same `tf_bot_perception` sight rule as for players, fog limit included) with traces from the shared budget (`tf_bot_trace_budget`, P15ct.1; a refused trace is not a failed sight). A seen hostage updates `pos`, `at`, source 1, `gone = false`.
- **Heard:** the hostage's voice, pain and death sounds (the one emit in `CNpcHostage` that plays a `tf_hostage_rules::Voice`) call `tf_bot_hostage_intel::NoteSound( entIndex, pos )`; every living Rebel bot within 20 m (`kHostageHearU`, straight line, no wall test: hearing goes through walls as it does for gunfire) updates `pos`, source 2.
- **Gone:** a hunter that reaches within 3 m of a known position and sees no hostage there for 2 s marks that entry `gone` (it may come back by a later sight or sound). Never a position the bot has not seen or heard, except the start positions.
- Pure helper, `game_shared/bot/tf_bot_hostage.h`: `int KnownGroups( const IntelView *in, int n, float ( *centres )[3], int *count, int maxGroups )` (`GroupHostages` over the entries that are not gone and not dead-known).

### D3 - the hunter's goal and the shot (H127)

Pure, `game_shared/bot/tf_bot_hostage.h` (replaces `HunterPick` and `RebelProtects`):

```cpp
enum class RebelGoal : unsigned char { None = 0, ShootHostage, ShootLeader, KnownGroup, HuntSf };
struct RebelGoalIn { bool hostageSeen; bool leaderSeen; bool sfThreat; int knownGroups; bool groupReachable; };	// sfThreat: an SF player within 15 m, or one who hit or shot at this bot in the last 2 s
RebelGoal RebelHunterGoal( const RebelGoalIn &in );	// sfThreat -> None (the normal fight picks the SF target); hostageSeen -> ShootHostage; leaderSeen -> ShootLeader;
							// knownGroups > 0 && groupReachable -> KnownGroup; else HuntSf
const char *RebelGoalName( RebelGoal g );		// "none" "shoot-hostage" "shoot-leader" "known-group" "hunt-sf"
bool RebelShootsHostage( bool holder, float distToHolderZoneCentre, bool hostageSeen, bool sfThreat );	// a holder: seen and not sfThreat (its leash unchanged); a hunter: seen and not sfThreat
bool HoldsFireFor( bool shooterIsRebel, tf_hostage_control::Control c );	// changed: a Rebel shooter holds for no hostage; a Special Force shooter for every hostage (unchanged)
```

- **Hunter** (`HostageHunterStep`, 10 Hz): `KnownGroup` -> walk (player path, `kAbilityPlayerLike`) to the nearest known group it can reach (path length; unreachable groups skipped, log `TFBOTH hunt-noroute group=<g>`); `ShootHostage` / `ShootLeader` -> `HostageShootStep` generalised to any seen hostage (any state, the nearest first; a led one and its leader alike) or the leader; `HuntSf` -> the existing hunt of Special Force. Moving to a sighting or a sound that is not the start position logs `TFBOTH hunt-lastknown slot=<n> ent=<n> source=<seen|heard> age=<s>` (AC3). Every goal change logs `TFBOTH hunter slot=<n> goal=<name> ent=<n>`.
- **Holder:** post and leash as P15ct.4 (`LeashAllowsChase`, 15 m + 8 m); within that area it shoots a seen hostage (any state, also one Escaping alone toward its zone) by `RebelShootsHostage`; it never leaves the area for a hostage. Log `TFBOTH holder-shot slot=<n> ent=<n> state=<control>`.
- **Self-defence first (technical call for "shooting Special Force on the way and whoever guards them"):** an SF player within 15 m or who hit / shot at the bot in the last 2 s takes the shot before a hostage; otherwise the hostage first.
- **No hold fire:** `HoldsFireFor( true, * )` is false, so the line-of-fire hold in `tf_bot_perception.cpp`, the side step and `PickClearAimPoint` apply to Rebel bots only for teammates (P15ct.1 rule); `RebelProtects` and its callers (`tf_bot_team.cpp`, `tf_bot_hostage_run.cpp`, `tf_bot_ghost_run.cpp`) are removed.
- The kill counts toward the target of task 61; a hostage is a valid aim target for the bot's normal aim code (body point, burst pause and accuracy as for a player).

### D4 - ghost bots on cs_ maps

`GhostHostagePick` uses `RebelHunterGoal` (the `HunterPick` rule is gone): a ghost hunter's mission target is the nearest known hostage group; the approach is the P15cu.6 sneak (walk pace within 10 m, the 96 u dash, the `ghost-wait` rule while two or more SF players watch the way in); `GhostHostageMove` swings the knife at any hostage (no `LedBySf` restriction). Logs reuse `TFGHOST` with `mission=hostage`.

## Tests to define

- `client/tf_bot_selftest.cpp`:
  - **`TestRebelHunterGoal` (new):** each branch: sfThreat wins; hostage seen; leader seen (no hostage seen); known reachable group; known but unreachable -> HuntSf; no known group -> HuntSf; `RebelGoalName`.
  - **`TestRebelShootsHostage` (new):** holder and hunter, with and without sfThreat.
  - **`TestKnownGroups` (new):** start positions grouped; a gone entry ignored; a seen move regroups.
  - **`TestHostageLineOfFire` / `TestHostageLineAimPoint` (changed, H127):** the Rebel-shooter cases now never hold for a hostage; the SF cases unchanged.
  - **`TestGhostHostageHunt` (changed, H127):** the `HunterPick` cases become `RebelHunterGoal` cases.
  - **Removed (H127 removes what they pin):** `TestAmbushIndex`, the `HunterRoute` / `HunterPhaseFor` / `HunterPick` / `RebelProtects` cases (wherever they are, e.g. `TestDealZones` keeps its `DealZones` cases).
  - `TestZoneHolderCount`, `TestDealZones` (its zone part), `TestDecideHostageTask` (Special Force): unchanged.
- `server/bot/tf_bot_hostage_test.cpp` (`tf_test_bot_hostage`): **new stages** `hunt` (a hunter with no sight walks to the start group; after the test moves the group out of its sight, it goes to the last seen or heard place, never to the new one: `TFBOTHTEST hunt: ok|FAIL lastknown=1 wall=0`), `holdershot` (a hostage set Escaping alone through a holder's area is shot), `huntsf` (every hostage dead or gone: the hunter hunts SF). The Rebel guard / stray / ambush stages are removed.
- **Existing tests that change:** listed above, each forced by the approved H127; AC6 asks for the new rule's tests, so the design is **not** blocked.

## Evidence (short, measured, honest)

Test build, 5 v 5 bots: cs_office and cs_italy (Default) and one cs_ map in Ghost, about 3 natural rounds each, plus the three stages once. Per round: the split line, hostages killed by Rebel bots (and by whom: hunter / holder / ghost), the round result by condition (`WhyName`); a hunt-lastknown line; one screenshot of a ghost sneaking at a hostage group. No win-rate target (H52).

## Files to create / change

- PrimeXT change: `game_shared/bot/tf_bot_hostage.{h,cpp}`, `game_shared/bot/tf_bot_ghost_sneak.{h,cpp}`, `server/bot/tf_bot.h`, `server/bot/tf_bot_hostage_run.cpp`, `server/bot/tf_bot_team.cpp`, `server/bot/tf_bot_perception.cpp`, `server/bot/tf_bot_ghost_run.cpp`, `server/npc/npc_hostage.cpp` (the sound hook), new `server/bot/tf_bot_hostage_intel.{h,cpp}` (`NoteSound`, the per-bot sight pass; added to `server/CMakeLists.txt`), `client/tf_bot_selftest.cpp`, `server/bot/tf_bot_hostage_test.cpp`.
- `hl`: gitlink, evidence.

## Done when

Self-tests pass, the three stages are ok, the measured rounds are reported, clean x64 real and test builds, PR merged and tagged, gitlink bumped.
