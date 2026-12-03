# P15i — The bomb on the radar, per team: architecture design

- **Task:** P15i (`plans/2026-11-30_2026-12-04/p15i-bomb-radar-visibility/`). Feature ID **F15.9**.
- **Depends on:** **P15e** (`tf_bomb_vis`, the rule of P15e 3.9; `CPlantedC4`), **P15d** (`weapon_c4`, `CWeaponBox::TF_IsBomb()`), **P15c**
  (teams). Fork branch `tf/p15i-bomb-radar-visibility` from P15e's tag; hl branch `features/p15i-bomb-radar-visibility`. Independent of P15f-P15h.
- **Status: READY once P15e is merged.** The carried / dropped behaviour below is the architect's decision, as the human asked ("decide and state");
  the marker look is judged on screenshots.
- **Author:** architect agent, 2026-12-03. Code at `tf-base-110`.

## 1. Goal

The radar of every living Rebel always shows the bomb (carried, dropped or planted); the radar of a living Special Force player shows it only
while at least one living Special Force player sees it; no Special Force client ever receives the bomb's position otherwise.

## 2. The radar code this hooks into (P9 radar, restyled by P14s / P14t / P14u)

- **Server:** `server/tf_radar.{h,cpp}`, class `CTFRadar`. Each tick (`tf_radar_hz`) it groups players into sides (`SameSide`), builds per side the
  list of "spotted" enemies (`IsSpottedBy( viewer, target )`: inside `tf_radar_fov` of a living side member with a clear trace), and sends each
  living client `TFRadar` (`MSG_ONE_UNRELIABLE`: byte count <= 64, then per entry short entindex, byte flags, 3 short coords) through
  `SendTo( client, teammates, spotted )` (nearest first, cut at `TFRADAR_MAX_ENTRIES`). Flags `TFRADAR_FLAG_TEAMMATE` 1, `_SPOTTED` 2, `_MONSTER` 4
  (`tf_radar.h:16-18`). A dead client gets an empty list. Test command `tf_test_radar` (`tf_radar.cpp:268-314`).
- **Client:** `client/hud_minimap.cpp` (`CHudMinimap`, P14s / P14u disc, ring and marker drawing, `MsgFunc_TFRadar` at `:666`; markers drawn at
  `:566-600`: teammates blue dots, spotted enemies orange diamonds, objectives lettered badges, out-of-range teammates and objectives pinned to
  the rim) and `client/minimap_markers.{h,cpp}` (`CMinimapMarkers::ParseRadar`, `MinimapMarkerType { Teammate, SpottedEnemy, Objective }`,
  `MINIMAP_RADAR_ENTRY_SIZE` 9). Self-test `client/minimap_selftest.cpp` (`tf_minimap_selftest`).

## 3. Design

### 3.1 Who sees what (the P15e 3.9 rule applied to the radar)

| Bomb state | Rebel radar (alive) | Special Force radar (alive) |
|---|---|---|
| **Carried** by a Rebel | always: the carrier's teammate dot gets the bomb mark; the carrier's own radar marks its centre | only while a living SF player spots the **carrier** (the existing enemy test): the spotted-enemy diamond gets the bomb mark (the pack / the C4 in hand is visible on him); otherwise nothing (the carrier is not on the SF radar either, as today) |
| **Dropped** (weaponbox with `weapon_c4`, or a map C4) | always, at the box | only while a living SF player spots the box (`IsSpottedBy` on its origin + 4 u) |
| **Planted** | always, at the bomb, blinking | only while a living SF player spots it, or while a SF player is defusing it |
| Defused / exploded | removed at once | removed at once |

Dead clients and Unassigned clients keep today's empty list. Outside bomb defuse: no bomb entries at all, server side (`CTFRadar` adds them only
when `Mode()->KeepsBombSites()`) and client side (`ParseRadar` drops bomb bits unless `gHUD.m_tfMode` is bomb defuse); the bomb-site
badges are hidden by P15b 3.5. No linger: the entry is in a message only while the rule holds; each `TFRadar` is the complete list, so the marker disappears with
the first message without it.

### 3.2 Server

| # | Decision |
|---|---|
| R1 | `CTFRadar` asks `tf_bomb_vis` once per tick for the bomb (`Current( out entity, out kind, out carrier )`) and its per-team answer (`KnowsBomb`). |
| R2 | New flags in the existing byte: `TFRADAR_FLAG_BOMB` (1 << 3) and a 2-bit kind `TFRADAR_BOMB_KIND_SHIFT` 4: 1 carried, 2 dropped, 3 planted. No message size change (entry stays 9 bytes). |
| R3 | **Carried:** the bomb flags are OR-ed into the carrier's existing entry (teammate for Rebels, spotted enemy for SF when spotted); for the carrier himself (not in his own list today) one extra entry with his entindex and `TEAMMATE | BOMB | carried`. |
| R4 | **Dropped / planted:** one extra entry (the box's or the bomb's entindex and origin) with `BOMB | kind`, added only when the client's team `KnowsBomb`. |
| R5 | The bomb entry is **inserted first and never cut** by the 64-entry limit (the nearest-first sort applies to the rest). |
| R6 | For SF, spotting uses the same per-side cache as today (`sideSpotted`), so a teammate's sight counts and no extra traces run for the carrier; one extra trace set per tick for a dropped / planted bomb (at most one bomb), counted in the existing trace budget log. |
| R7 | `tf_test_radar <client#> bomb_carried|bomb_dropped|bomb_planted` (test build) sends a synthetic entry for screenshots of each marker. |

### 3.3 Client

| # | Decision |
|---|---|
| C1 | `ParseRadar` reads the new bits: an entry with `BOMB` becomes, besides its normal marker, a `MinimapMarkerType::Bomb` marker with `bombKind` (new field). Unknown higher bits are ignored (forward compatible). |
| C2 | **Look (by eye, approved on screenshots):** a small filled square badge in a red-orange (C4 colour) with a 1-px dark outline, above the other markers; carried: drawn on the carrier's dot / diamond (or the disc centre for the local carrier); dropped: steady; planted: blinking at 2 Hz. Pinned to the rim when out of range (like objectives and teammates) for Rebels; for SF only shown when in the list anyway. |
| C3 | The PVS-origin refresh of P9 ("the PVS entity origin replaces the radar origin when it is newer") applies to bomb entries too; it cannot add a bomb the server did not list. |

### 3.4 Anti-wallhack (P13q) check

Rebels may receive the position at all times; Special Force only when a teammate has line of sight. Every path: the radar (this task), the
planted bomb / dropped C4 entity (P15e B5, `AddToFullPack`, even with `tf_anti_wallhack 0`), the beeps / plant / disarm sounds (`TFBombSnd`, P15e
3.6, which **replaced** the earlier "beeps reach everyone" note: that note was wrong under this rule), the blink (P15e B4). `TFBomb` (P15g) and
`TFRound` carry no position. The only stated exception is the explosion (P15e B6), at the moment the bomb stops existing.

## 4. Database / API / environment

Database: none. API: none. No new settings (`tf_radar`, `tf_radar_hz`, `tf_radar_fov` unchanged). No environment variables, no secrets.

## 5. Files to create / change (fork)

| File | Change |
|---|---|
| `server/tf_radar.{h,cpp}` | R1-R7 (flags, bomb entry, carrier marking, never cut, test command cases). |
| `game_shared/tf_bomb_rules.{h,cpp}` | `RadarBombFlags( team, knowsBomb, kind, isCarrierSelf, carrierSpotted )` (pure). |
| `server/tf_bomb_vis.{h,cpp}` | `Current( ... )` accessor (P15e owns the file). |
| `game_shared/tf_radar_order.{h,cpp}` (new) | pure entry ordering: bomb first, then nearest first, cut at 64 (moved out of `SendTo`, same result for the other entries). |
| `client/minimap_markers.{h,cpp}` | `Bomb` marker type, `bombKind`, parsing (C1). |
| `client/hud_minimap.cpp` | drawing (C2). |
| `client/minimap_selftest.cpp`, `client/tf_bomb_selftest.cpp` | tests. |
| `TACTICAL_FORCE.md` | Minimap / radar section: the bomb marker and the team rule. |

## 6. Tests to define

| File | Test | Branches |
|---|---|---|
| `client/tf_bomb_selftest.cpp` | `TestRadarBombFlagsRebel` | carried (other carrier, self carrier), dropped, planted -> flags with the right kind, regardless of `knowsBomb`. |
| same | `TestRadarBombFlagsSpecialForce` | carried: 0 unless the carrier is spotted, then `SPOTTED|BOMB|carried`; dropped / planted: 0 when `knowsBomb` false, `BOMB|kind` when true; Unassigned: 0; dead: 0; classic: 0. |
| `client/minimap_selftest.cpp` | `TestParseRadarBomb` | a payload with a carried flag on a teammate entry -> Teammate + Bomb(carried); a planted entry -> Bomb(planted) only; a dropped entry; kind 0 with the bomb bit -> ignored; unknown high bits ignored; the 64 cap: 64 normal + 1 bomb entry from the server keeps the bomb (server rule R5, checked through the pure helper `tf_radar_order::Order`). |
| logged run (test build), listen server, 3 clients (2 Rebels, 1 SF), `de_dust2_cz` | **Rebel side:** the non-carrier Rebel's radar shows the carrier with the bomb mark anywhere on the map; after a drop, the box; after the plant, the blinking bomb (screenshots). **SF side:** with no SF sight of the bomb, the SF client's `TFRadar` (client log `developer 2` dumps entries) has **no bomb entry and no carrier entry** in all three states; when the SF player looks at the planted bomb (or the dropped box, or the carrier) the entry appears and the marker shows (screenshot); turning away removes it on the next message; while defusing it stays. Repeated with `tf_anti_wallhack 0`: same SF result. |
| logged run | classic `fy_dust_c11` with `give c4` and a drop, and `+tf_mode classic` on `de_dust2_cz`: no bomb entries for anyone (server dump and client parse), no site badges. |
| real-build smoke | the listen-server plant and drop, radar markers on the Rebel client, no `Host_Error`. |

**Existing tests that must change:** none (existing radar entries and flags are unchanged; new bits only).

## 7. Contract

```cpp
// server/tf_radar.h (added)
#define TFRADAR_FLAG_BOMB		(1 << 3)
#define TFRADAR_BOMB_KIND_SHIFT		4	// 2 bits: 1 carried, 2 dropped, 3 planted
// game_shared/tf_bomb_rules.h (added)
namespace tf_bomb_rules
{
enum class BombKind : unsigned char { None = 0, Carried = 1, Dropped = 2, Planted = 3 };
// flags to OR into / write for this client's entry; 0 = the client must not get the bomb
int RadarBombFlags( int clientTeam, bool clientAlive, bool knowsBomb, BombKind kind, bool clientIsCarrier, bool carrierSpotted );
}
// client/minimap_markers.h (changed)
enum class MinimapMarkerType { Teammate, SpottedEnemy, Objective, Bomb };
// struct MinimapMarker gains: unsigned char bombKind;	// tf_bomb_rules::BombKind, 0 for other types
```

## 8. Done when

Builds clean; self-tests pass; both-team logged runs show the rule held (no SF bomb entry without sight, with anti-wallhack on and off); marker
screenshots approved by the human; real-build smoke passes; TACTICAL_FORCE.md updated; PRs merged, tag, gitlink.
