# P15cs.3: The nemesis sees every human on his minimap: architecture design

- **Task:** `35. P15cs.3 The nemesis sees every human on his minimap`, feature F18 (P15cs.3).
- **Depends on:** 33 (`tf_zombie_server::IsNemesis`, the Nemesis round, `tf_test_nemesis`). Fork branch `tf/p15cs3-nemesis-radar` from the
  `tf-base-N` that contains 33; hl branch `features/p15cs3-nemesis-radar`. Own worktree and own dist. Runs in parallel with 34, 36, 37.
- **Status: ready after 33.** Approved under the human's standing authorisation of 2026-12-29 (goal Q12). **This is the human-named exception
  to the anti-wallhack radar rule, for a living nemesis only.**
- **Author:** architect agent, 2026-12-29. Code read at fork `tf-base-440` (`9c6a8a25`). No production code.

## Goal

A living nemesis's minimap shows every living human at his real position, updated at the teammate rate; no other client is sent anything new and
no model is sent that the model culling would hold back.

## What exists

- `CTFRadar::Think` (`server/tf_radar.cpp`): at `tf_radar_hz` (5 Hz) builds, per human receiver, the teammates (living, `RelationOf` Teammate),
  the spotted NPCs / bomb carrier and the heard shooters, and calls `SendTo`, which orders the entries (nearest first, at most
  `TFRADAR_MAX_ENTRIES` 64) and writes `TFRadar` (per entry: short index, byte flags, three shorts). Bots get no message.
- `SendTo` drops a spotted **player** entry unless it is the bomb carrier; a heard shooter has `SPOTTED | LASTKNOWN`.
- Client `CMinimapMarkers::Collect` (`client/minimap_markers.cpp`) draws an entry with `SPOTTED` (bit 1) and without `TEAMMATE` as a red
  `SpottedEnemy` marker; without `LASTKNOWN` it follows the entity when it is in the packet and otherwise stands at the sent origin. So a live
  enemy entry needs **no client change**.
- The flashbang: the white-out covers the screen (HUD and minimap included); the radar keeps sending teammate markers to a flashed player.
- The model culling (P13q, `AddToFullPack`) is separate from the radar and is not touched.

## Decisions

| # | Decision |
|---|---|
| D3.1 | **Pure rule:** `tf_radar_rules::TracksLivingHumans( bool zombieMatch, bool receiverLivingNemesis, bool targetLivingHuman, bool targetIsReceiver )` = all of the first three and not the last. One audience: the receiver is a living nemesis (a living player of the Nemesis class in a Live Nemesis round, `tf_zombie_server::IsNemesis`). A dead nemesis, a spectator, a human, a bot (no message at all), any Classic or Survivor round and every other game play: false. |
| D3.2 | **Server:** in `CTFRadar::Think`, for a receiver with `IsNemesis`, a new list `tracked` holds every member for which the rule is true (living humans of the Human side); `SendTo` gains the parameter and writes each as an entry with flags `TFRADAR_FLAG_SPOTTED` only (never `LASTKNOWN`, never `TEAMMATE`), at `pev->origin`, ordered with the others (nearest first; the cap 64 is never reached: at most 31 humans + 3 fellow nemeses). A human already in `heardIdx` for this receiver is sent once (the live entry wins). |
| D3.3 | **Rate and budget:** the existing radar rate (`tf_radar_hz` 5 Hz, the teammate rate); at 32 players, 4 nemeses x 28 humans x 9 bytes = about 1 KB per think, 5 KB/s server-wide, within the message size (each receiver's message: at most 31 entries, 279 bytes + header, under the 512-byte user message limit; the developer confirms against `TFRADAR_MAX_ENTRIES` and the existing size check). |
| D3.4 | **Flash:** no special case: tracked entries keep coming while he is flashed, like teammate markers; the white-out hides the minimap exactly as for every flashed player today. |
| D3.5 | **Floors:** the client's existing minimap floor rules apply to the entry (nothing new). |
| D3.6 | **Audit log (both builds):** `TFRADARNEMESIS client=<c> tracked=<n> ids=<i,j,...>` whenever the set sent to a nemesis receiver changes (death, disconnect, round end, the pick); at every think the server also counts tracked entries written to receivers that are not living nemeses and, if ever above 0, logs `TFRADARNEMESIS leak client=<c> count=<n>` (must never appear). Test build: `tf_test_nemesis radar-audit` dumps, per receiver, what was sent in the last think (`flags` and `ids`). |
| D3.7 | **Models stay culled:** `AddToFullPack` is not touched; the evidence shows a human behind a wall on the nemesis's minimap with no entity sent (`TFCULL`/`AddToFullPack` log of the test build or `tf_test_radar audit`). |

## Database / API / Environment variables

None. No new cvar. Network: entries of the existing `TFRadar` message to a living nemesis only. `tf_version.h` untouched.

## Contract

```cpp
// game_shared/tf_radar_rules.h (addition, "P15cs.3")
bool TracksLivingHumans( bool zombieMatch, bool receiverLivingNemesis, bool targetLivingHuman, bool targetIsReceiver );

// server/tf_radar.h / .cpp
void CTFRadar::SendTo( CBasePlayer *client, const std::vector<CBaseEntity *> &teammates, const std::vector<CBaseEntity *> &spotted,
	const std::vector<int> &heardIdx, const std::vector<float> &heardPos, const BombNow &bomb,
	const std::vector<CBaseEntity *> &tracked );	// P15cs.3: live enemy entries (SPOTTED only) for a living nemesis; empty for everybody else
```

## Files to create / change

Fork: `game_shared/tf_radar_rules.{h,cpp}`, `server/tf_radar.{h,cpp}`, `client/minimap_selftest.cpp` (test below), `server/tf_nemesis_test.cpp`
(stages below), `TACTICAL_FORCE.md` ("Nemesis round" gains "The nemesis minimap (P15cs.3)", and the minimap / anti-wallhack section names the
exception). hl: the gitlink only.

**Shared:** `tf_nemesis_test.cpp` with 34 and 36 (own stage block each); `TACTICAL_FORCE.md` (own subsection). No other overlap.

## Tests to define

Client `minimap_selftest` `TestNemesisTracking` (new): `TracksLivingHumans` truth table (every input false in turn); a receiver that is the target
false; outside a Zombie match false. `tf_nemesis_selftest` adds nothing.

Server `tf_test_nemesis` (new stages, test build, the host plus bots):
- `radar`: the host as the nemesis (`tf_dev_nemesis_pick 1`), 5 human bots, two of them behind walls and 60 m away: the host's last `TFRadar`
  holds 5 `SPOTTED` entries at their origins (within 1 u); a bot killed -> 4 entries next think; the round end -> 0.
- `radar-human`: the host as a human, a nemesis bot: the host's message holds no entry of a living human enemy and no nemesis entry unless he
  heard it fire (it never fires); a teammate's entries as today.
- `radar-dead`: the host nemesis killed (`kill`): the next message has no tracked entry; a spectating host the same.
- `radar-classic`: a Classic round with the host as a zombie and a Survivor round: no tracked entry.
- `radar-audit`: across 30 s of a Nemesis round with 2 human clients (the host and a second client started with `scripts\run.bat x64 +connect localhost`) and
  bots: the `leak` counter stays 0; only nemesis receivers have `TFRADARNEMESIS` lines.

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `tf_mode zombie`, `tf_zombie_type nemesis`)

1. Self-tests 0 failed; every new stage ok.
2. Screenshots: the nemesis host's minimap with every human as a red marker, including humans behind walls and on another floor, and the same
   moment from a human client (no nemesis marker, teammates as today).
3. Log excerpts: `TFRADARNEMESIS` lines at the pick, at each death and at the round end; no `leak` line; the model of a human behind a wall not
   sent to the nemesis client (the culling log of the test build) while his radar entry is.
4. A 30-player bot match (4 nemeses): radar think time and message size in the log (`developer 2` radar budget line).
5. A flashed nemesis: screenshot during the white-out (as for a human) and after it (markers back).
6. Single-player: no change. Real-build smoke (Zombie, `tf_zombie_type nemesis`).

## Done when

The tests pass; the evidence shows every acceptance item and the absence of any leak; fork PR merged and tagged; hl PR merged.
