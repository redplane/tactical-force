# P15bd.1: dropped items are bounded; a long match never runs out of edicts: architecture design

- **Task:** `p15bd1-dropped-weapon-cleanup/`. Feature **F15bd.1** (goal `../p15bd-dropped-weapon-cleanup/goal.md`, Q1-Q12, all decided by the main
  session 2026-12-15 on the human's authorization).
- **Depends on:** none in P15bd. Builds on P11d (weaponbox drop, `tf_weapon_staytime`), P14z2 (re-pick delay), P15s2 (15 s stay in TDM/FFA), P15t
  (reserve packed in the box), all done at **tf-base-233**.
- **Branches:** fork `tf/p15bd1-dropped-weapon-cleanup` from the latest `tf-base-N` (tf-base-233 today); hl `features/p15bd1-dropped-weapon-cleanup`.
- **Status: READY.** No existing test changes (section 6.3).
- **Author:** architect agent, 2026-12-15. No production code.

## 0. Root cause, measured (logs of P15bc.2 and the code at tf-base-233)

**Conclusion: volume, not a leak.** Classic deathmatch with 8 bots drops weapons so fast that the 300 s stay time can never be reached: the server runs
out of edicts at about 250 s of game time, before the first dropped weapon is 300 s old. The expiry itself works (it frees 97 to 98 % of the boxes in team
deathmatch and free-for-all). About 130 edicts at the crash are not explained by the boxes; the census of this task classifies them (5.3, AC9).

### 0.1 The measurements

Source: `D:\big-projects\hl-wt\p15bc2\.tools\evidence-logs\classic_base.engine.log` (legacy movement) and `classic_roam.engine.log` (roaming), both
`tf_mode classic`, de_dust2_cz, `tf_bot_quota 8`, host with god/notarget/noclip. Game time is read from the `t=` field of the server `TFANIM` lines.

| Run | Crash (game time) | Deaths | Boxes made (`TFGROUND box`) | Boxes taken by a player | Boxes expired (`TFDROP box expired or removed`) |
|---|---|---|---|---|---|
| classic_base | t = 240 s (last stamp 240.26 s before `Host_Error`) | 454 | 894 | 38 (+1 partial) | **0** |
| classic_roam | t = 262 s | 464 | 913 | 49 | **0** |
| tdm_base1 (8 min) | none | 130 | 260 | 0 | 254 |
| ffa_base1 (8 min) | none | 290 | 515 | 1 | 496 |
| bomb (several rounds) | none | 25 | 53 | 0 | 45 (+ round clean-up) |

- **Rate (classic_base, t = 15 s to 226 s):** 1.88 deaths/s (113 per minute) and 3.71 boxes/s (223 per minute). Every death drops 2 boxes (primary and
  HK USP: `TFDROP death: 2 weapon(s) dropped` 446 of 454); the knife and the grenades are not dropped and are freed by `RemoveAllItems` -> `Drop()` ->
  `SUB_Remove` 0.1 s later.
- **Edicts per drop: 2** (the `weaponbox` and the packed weapon entity). Since P15t the reserve ammo is an array inside the box (no ammo entity); a box
  holding only ammo is removed at once (P11l).
- **Baseline:** the first box of the match got edict 207, so about 206 edicts are in use before any drop (world, map entities, 12 client slots, the
  carried weapons of 9 players).
- **Every edict is explained by volume:** at the crash of classic_base, 894 - 39 = 855 boxes lie in the world = 1710 edicts, + 206 baseline = 1916; the
  other ~130 are transient (weapons freed less than 0.5 s ago, which the engine does not reuse yet: `SV_AllocEdict` waits 0.5 s; thrown grenades; the
  spawn items being given) or a small unknown that 5.3 classifies.
- **Volume estimate:** drops/min x stay time x edicts per drop = 223 x 5 min x 0.96 (not taken) x 2 = **~2140 edicts of boxes**, + 206 = ~2350 > 2048.
  The limit is reached after (2048 - 206) / (3.71 x 0.96 x 2) = **~259 s**, matching the measured 240 s and 262 s.
- **The expiry is not leaking:** no classic box reached 300 s, so 0 expiries is expected. `CWeaponBox::Kill` removes the box (`UTIL_Remove`) and sets
  `SUB_Remove` on every packed weapon; in TDM / FFA the same think freed 254 of 260 and 496 of 515 boxes (the rest were younger than 15 s at the end).
- **"2200 TFWPOSE ground" is not a pile-up:** `TFWPOSE ground` is logged by `CBasePlayerItem::TF_SetGroundPose` when ANY weapon entity spawns, so it
  counts every spawn give too: knife 460, M61 434, HK USP 434, flashbang 433 (the bot respawn kit) = 1761 of the 2194. The 1772 `TFPICKUP` lines are those
  spawn gives being taken.
- **TDM / FFA:** 0.5 and about 1 box/s x 15 s = roughly 8 and 16 boxes standing: far from any limit. Round modes clear the ground every round
  (`CMatchModeBase::CleanUpMapCommon`).
- **Observation (not in scope):** classic's kill rate (113 per minute) is about 3x the free-for-all run's (290 deaths in its 8 minutes) in the same
  setup. It is a bot / spawn question, out of scope here (goal: "the bots' behaviour"); it is recorded in the implementation result as a possible
  follow-up only. The cap below bounds the edicts whatever the rate.

### 0.2 Checked in the code (no leak found, tf-base-233)

| Candidate | Code fact | Verdict |
|---|---|---|
| Expiry leaves the weapon inside the box | `CWeaponBox::Kill` (`server/weapons.cpp`) sets `SUB_Remove` on every packed weapon, then `UTIL_Remove( this )` | no leak |
| Box taken | `CWeaponBox::Touch` unlinks the taken weapon, removes the box when empty, removes an ammo-only remainder (P11l) | no leak |
| Weaponbox ammo | an array in the box; no `ammo_*` entity on any drop path (P15t) | no leak |
| Ground / pose helpers | `TF_SetGroundPose` and `SetModelOfContents` set fields and log; they create no entity. The client draws the ground row (`client/tf_ground_weapon_draw.cpp`) | no leak |
| Not-dropped items of a dead player | `PackDeadPlayerItems` -> `RemoveAllItems( TRUE )` -> `Drop()` -> `SUB_Remove` +0.1 s | no leak |
| Grenade box pick-up | `TF_GiveNewItem` makes a new item; the box is `Kill()`ed when its stack is taken | no leak |
| Thrown grenades | `CPlayerGrenade`: `Smoke` -> removed; removed when out of the world | bounded |
| Bodies | the player edicts themselves; `bodyque` is a fixed ring of 4 | bounded |
| Bot helpers | no `Create`/`CreateEntityByName` in `server/bot/` | none |
| Spawn give refused | `CBasePlayer::GiveNamedItem` leaves a refused item on the floor with no expiry (stock HL); `TF_GiveNewItem` removes it. Bot spawn gives are guarded (`HasNamedPlayerItem`, slot stripped first) | **watch** (D9): the census counts loose weapons |

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | What a dropped item is | A `weaponbox` stamped by the new hook `tf_dropped_server::OnDropped` (`CWeaponBox::m_bTFDropped`). Every drop path ends in it: `TF_PackWeaponInBox` (G drop, held G drop, death drop, give-replace, NPC death drop, shield drop, grenade drop) and the legacy death box of `PackDeadPlayerItems`. Map items are never weaponboxes (`armoury_entity`, map `weapon_*`; a map-placed `weaponbox` is removed at spawn, P11l), so they never count; once picked up and dropped they come back as a new box. | Q1, AC2, AC5. One hook, every path, SP and MP. |
| D2 | Never removed, never counted | Pure `tf_dropped_items::Counts( facts )`: false when the box is already being removed (`FL_KILLME`), holds the C4 (`CWeaponBox::TF_IsBomb()`), or was dropped by the current VIP (`Mode()->IsVip( dropper )`). Carried weapons, live grenades (`CPlayerGrenade`), the planted C4 (`tf_planted_c4`) and armouries are not weaponboxes and are never looked at. | Q2, AC5. |
| D3 | The cap | `tf_dropped_items::kMaxDroppedItems = 128`, every mode, SP and MP, no setting. `OnDropped` stamps the new box (drop time `gpGlobals->time`, sequence = 1 + the highest sequence of the boxes in the world), then, if more than 128 boxes count, removes the oldest until 128 are left (pure `ChooseCapRemovals`: oldest drop time first, the lower sequence first on a tie, so the two boxes of one death drop are ordered). The new box has the highest sequence, so it is never the one removed: the outcome equals "remove the oldest first, then add". A re-drop is a new box with a new time and sequence (AC2 "counts from its new drop"). | Q4, AC2. |
| D4 | The backstop | `tf_dropped_items::MarginEdicts( max ) = ceil( 0.10 x max )` = 205 for 2048. Checked once per second in `StartFrame` and after every drop: `free = gpGlobals->maxEntities - NUMBER_OF_ENTITIES()`, plus the edicts of boxes already being removed (`pendingFree`). When `free < margin`, pure `ChooseBackstopRemovals` gives the oldest counted boxes whose edicts (1 + packed items) bring `free` back to the margin; they are removed with reason `low-edicts` and one `at_console` line `TFDROPCLEAN backstop used=<u> max=<m> margin=<k> removed=<n> left=<c>` (both builds). With the cap, classic sits near 600 used edicts, so the trigger (used > 1843) needs another source of about 1200 edicts: it never fires in the evidence runs (AC3). | Q5, AC3. |
| D5 | SP and MP | One code path for both: `OnDropped` (cap, backstop) is called from `TF_PackWeaponInBox` whatever the rules class. The expiry stays multiplayer only, as today (pure `MayExpire( multiplayer, holdsBomb, byVip )`). The stay time is unchanged: TDM / FFA 15 s (`Mode()->WeaponStayTime`), else `tf_weapon_staytime` (0 = never). | Q3, Q6, AC1, AC4; SP/MP parity: the only difference is the decided one (Q6). |
| D6 | The C4 and the VIP and the expiry | `TF_PackWeaponInBox` sets no expiry think on a box that holds the C4 or was dropped by the VIP (`MayExpire` false). Today a C4 box would expire after `tf_weapon_staytime` if a round lasted that long; the round clean-up still removes it as today. | AC5 "the C4 (dropped or planted) is never removed by this rule"; the expiry is part of the rule (AC6 lists it as a removal reason). |
| D7 | How an item is removed | `tf_dropped_server::Remove( box, reason )`: skips a box already `FL_KILLME` (logs `skipped`), else logs `TFDROPCLEAN remove box=<idx> weapon=<class> age=<s> reason=<expired|cap|low-edicts> count=<n>` (`at_aiconsole`, both builds) and calls the new `CWeaponBox::TF_RemoveNow()`: `UTIL_Remove` on every packed item still linked in the box, then on the box. Immediate (no +0.1 s think), so the backstop's count is right on the next frame. The expiry keeps `CWeaponBox::Kill` (AC1 "as today") through a new think `CWeaponBox::TF_ExpireThink` that logs reason `expired` and calls `Kill()`; `Kill`'s own `TFDROP box expired or removed` line is kept. | Q7, AC6. |
| D8 | The pick-up race | Everything runs on the server thread, one call after another. (a) Removal first: the box is `FL_KILLME`; `CWeaponBox::Touch` already returns at once on `FL_KILLME` (P11d), so nothing is given. (b) Pick-up first: the taken weapon is unlinked from the box (`*ppLink = pItem->m_pNext`) before the box is removed (or the empty box is already `FL_KILLME`); `Remove` skips an `FL_KILLME` box and `TF_RemoveNow` only removes items still linked, so the taken weapon is never removed. (c) A bot heading to a removed box: `PickupItem` already ends on `gone` (`FL_KILLME` or a free edict) and has a timeout (`m_itemUntil`). No new locking; the live self-test (6.2, `race`) pins both orders. | Q7, AC7, edge "bot walks to a removed weapon". |
| D9 | Leak check | The census (5.3) logs per minute the edicts in use and the classes with the most entities, the counted boxes, the exempt boxes and the loose weapons (a `weapon_*` with no owner, not `MOVETYPE_FOLLOW`, not packed: a refused give or a map weapon). The implementation result compares minute 10 with minute 30 per class: a class that keeps growing is a leak; it is fixed in this task when small (for a growing loose-weapon count: `GiveNamedItem` removes a refused item exactly like `TF_GiveNewItem` does), or recorded as a follow-up with its growth rate per minute. | Q9, Q10, AC8, AC9: "the cap must not hide a leak". |
| D10 | Logging the count | Test build only (`#ifdef TF_DEV_TESTS`): the `TFEDICTS` census line every 60 s of game time, at map start + 5 s and on `tf_dev_edicts`. The backstop and the removal lines are game logic and exist in both builds. | AC10; project rule: debug in the test build, `TF...` log lines of game logic in both. |
| D11 | Map change | The per-second and per-minute timers reset when `gpGlobals->time` goes back (a new map). No state survives a map: drop time and sequence live in the boxes; the sequence is recomputed from the boxes in the world, so SP save / restore needs no global. | Robust to level changes and SP saves. |
| D12 | Classic in practice | With 8 bots in classic the cap is reached after about 35 s, so a dropped weapon then lives about 35 s instead of 300 s; in a human match with fewer drops the 300 s stay time still governs. | A consequence of Q4 (128 fixed, no setting); recorded, no question. |

## 2. Database / API / network / environment variables

- Database: none. API: none. Network: none (the client already draws whatever boxes exist). Version (`tf_version.h`): unchanged.
- New real-game cvar or setting: **none** (Q4: fixed value). `max_edicts 2048` in `gameinfo.txt` unchanged (Q12).
- Environment variables: none new. The evidence runs set the existing `TF_LOADOUT_DIR` (to `<worktree>\.tools\loadout`) and `TF_EXPECT_KIND`.
- Test build only: the command `tf_dev_edicts` (one census line now) and `tf_test_dropclean` (6.2).

## 3. Contract

### 3.1 `game_shared/tf_dropped_items.{h,cpp}` (new, pure, no engine types, built into the server and the client DLL)

```cpp
namespace tf_dropped_items
{
constexpr int   kMaxDroppedItems        = 128;    // Q4: never more dropped items in the world, every mode, SP and MP
constexpr float kLowEdictMarginFraction = 0.10f;  // Q5: the backstop keeps at least 10 % of the edicts free
constexpr float kBackstopPeriod         = 1.0f;   // seconds between two backstop checks (also checked after every drop)
constexpr float kCensusPeriod           = 60.0f;  // seconds between two TFEDICTS lines (test build reader)

enum class Reason { Expired, Cap, LowEdicts };
const char *ReasonName( Reason r );                // "expired", "cap", "low-edicts"; out of range -> "?"

struct ItemFacts
{
	bool droppedBox;       // stamped by OnDropped (m_bTFDropped)
	bool pendingRemoval;   // FL_KILLME already set
	bool holdsBomb;        // CWeaponBox::TF_IsBomb()
	bool droppedByVip;     // the dropper is the current VIP
};
bool Counts( const ItemFacts &f );                                        // droppedBox && !pendingRemoval && !holdsBomb && !droppedByVip
bool MayExpire( bool multiplayer, bool holdsBomb, bool droppedByVip );   // multiplayer && !holdsBomb && !droppedByVip

struct Candidate
{
	float dropTime;    // gpGlobals->time of the drop
	int   seq;         // drop sequence, higher = newer
	int   edicts;      // 1 (the box) + the items packed in it
};
bool OlderThan( const Candidate &a, const Candidate &b );                 // dropTime, then seq; strict weak order
int  NextSeq( int highestSeqInWorld );                                    // highest + 1; a negative input gives 1

// Indices into c[] of the items to remove so that at most `cap` remain, oldest first; returns how many were written (<= maxOut).
// n <= cap or cap < 0 -> 0. out may be null only when maxOut is 0.
int ChooseCapRemovals( const Candidate *c, int n, int cap, int *out, int maxOut );

int MarginEdicts( int maxEdicts );                                        // ceil( fraction x max ); maxEdicts <= 0 -> 0
// Oldest-first removals until ( maxEdicts - usedEdicts + pendingFree + the removed items' edicts ) >= MarginEdicts( maxEdicts ).
// 0 when the margin already holds; when every candidate is not enough, all of them (oldest first).
int ChooseBackstopRemovals( const Candidate *c, int n, int usedEdicts, int maxEdicts, int pendingFree, int *out, int maxOut );
}
```

### 3.2 `server/weapons.h` / `server/weapons.cpp`: `CWeaponBox`

```cpp
float m_flTFDropTime = 0.0f;   // DEFINE_FIELD FIELD_TIME
int   m_iTFDropSeq = 0;        // DEFINE_FIELD FIELD_INTEGER
bool  m_bTFDropped = false;    // DEFINE_FIELD FIELD_BOOLEAN
int   TF_PackedItemCount( void ) const;   // items still linked in m_rgpPlayerItems
void  TF_RemoveNow( void );               // UTIL_Remove every linked item, then the box (D7)
void  TF_ExpireThink( void );             // DEFINE_FUNCTION; tf_dropped_server::LogRemoval( this, Expired ) then Kill()
```

`TF_PackWeaponInBox`: after `SetModelOfContents` and the velocity, `MayExpire( IsMultiplayer(), box->TF_IsBomb(), dropper is VIP )` decides the think
(`TF_ExpireThink` at the stay time; none when false or stay time 0); then `tf_dropped_server::OnDropped( box )`. The existing `TFDROP <class> ...
staytime=` line stays and gains nothing. `PackDeadPlayerItems` (the legacy box) also calls `OnDropped` after `SetModelOfContents`.

### 3.3 `server/tf_dropped_items_server.{h,cpp}` (new)

```cpp
namespace tf_dropped_server
{
void OnDropped( CWeaponBox *box );                               // stamp, cap, backstop (D3, D4); null or FL_KILLME -> nothing
void StartFrame( void );                                         // backstop once per kBackstopPeriod; test build: the census per kCensusPeriod
bool Remove( CWeaponBox *box, tf_dropped_items::Reason why );    // D7; false when skipped (null or already FL_KILLME)
void LogRemoval( CWeaponBox *box, tf_dropped_items::Reason why );
int  CountDropped( void );                                       // boxes for which Counts() is true
tf_dropped_items::ItemFacts FactsFor( CWeaponBox *box );
#ifdef TF_DEV_TESTS
void Census( const char *why );                                  // the TFEDICTS line (5.3)
void DevForceUsed( int used );                                   // the next backstop check reads this instead of NUMBER_OF_ENTITIES (-1 = off)
void RegisterCommands( void );                                   // tf_dev_edicts
#endif
}
```

The box list is a scan of `weaponbox` entities (`UTIL_FindEntityByClassname`): at most a few hundred boxes, a few drops per second; no pointer list to
go stale. `StartFrame` is called from `server/client.cpp` `StartFrame()` after `g_pGameRules->Think()`, in both builds and before the `g_fGameOver`
return.

## 4. Files to create / change (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/tf_dropped_items.h`, `.cpp` | new (3.1) |
| `server/tf_dropped_items_server.h`, `.cpp` | new (3.3) |
| `server/tf_dropped_items_test.h`, `.cpp` | new, `#ifdef TF_DEV_TESTS`: `tf_test_dropclean` (6.2) |
| `server/weapons.h`, `server/weapons.cpp` | `CWeaponBox` fields, DATADESC, `TF_RemoveNow`, `TF_ExpireThink`, `TF_PackedItemCount`; `TF_PackWeaponInBox` calls `MayExpire` and `OnDropped` |
| `server/player.cpp` | `PackDeadPlayerItems` legacy box: `OnDropped` |
| `server/client.cpp` | `StartFrame`: `tf_dropped_server::StartFrame()` |
| `server/game.cpp` | test build: register `tf_dev_edicts` and `tf_test_dropclean` with the other test commands |
| `server/CMakeLists.txt`, `client/CMakeLists.txt` | add `game_shared/tf_dropped_items.cpp`; server also the two new server files |
| `client/tf_weapons_selftest.cpp` | the pure cases (6.1) |
| `server/player.cpp` `GiveNamedItem` | **only if** the census shows loose weapons growing (D9): remove a refused item like `TF_GiveNewItem` |
| `TACTICAL_FORCE.md` | a "Dropped items" paragraph: the cap, the backstop, the never-removed list, the census |

hl repository: the gitlink bump, `plans/.../p15bd1-dropped-weapon-cleanup/implementation-plan.md` and its evidence, `features.md` status. No FGD,
no content, no script change.

## 5. Behaviour details

### 5.1 Order of a drop

1. The existing code packs the weapon and sets the model (unchanged), then the expiry think by `MayExpire` (D6).
2. `OnDropped`: `m_bTFDropped = true`, `m_flTFDropTime = now`, `m_iTFDropSeq = NextSeq( highest in world )`.
3. Collect the counted boxes (`Counts`), `ChooseCapRemovals( ..., 128 )`, `Remove( box, Cap )` for each.
4. Backstop check (D4) with the current `NUMBER_OF_ENTITIES()` and `pendingFree` = edicts of boxes already `FL_KILLME` this frame.

### 5.2 Round modes

`CleanUpMapCommon` keeps killing every box at the round restart (unchanged); the scan skips `FL_KILLME` boxes, so a cap check in the same frame never
counts them.

### 5.3 The census line (test build)

```
TFEDICTS t=<s> why=<minute|start|cmd> used=<n> peak=<highest used sampled each second since the last line> max=<m> free=<f>
  dropped=<counted boxes> exempt=<bomb/VIP boxes> boxes=<all weaponboxes> loose=<loose weapon_*> carried=<MOVETYPE_FOLLOW weapon_*>
  grenades=<live CPlayerGrenade> top=<class>:<n>,... (the 8 classes with the most entities)
```

One line (no wrapping in the log). `peak` is what the evidence criteria read.

## 6. Tests to define

### 6.1 Pure: `client/tf_weapons_selftest.cpp` (command `tf_weapons_selftest`), group "dropclean"

- `ReasonName`: the three names; an out-of-range value -> `"?"`.
- `Counts`: true only for a stamped box; false for each of pending, bomb, VIP, not stamped.
- `MayExpire`: SP false (whatever else); MP true; MP + bomb false; MP + VIP false.
- `OlderThan`: earlier time first; same time -> lower seq first; equal -> false both ways.
- `NextSeq`: 0 -> 1, 41 -> 42, -5 -> 1.
- `ChooseCapRemovals`: n < cap and n == cap -> 0; 130 items with cap 128 -> the 2 oldest; unsorted input -> the oldest by time; a tie -> the lower seq;
  a re-dropped item (newest time) survives while older ones go; maxOut smaller than needed -> maxOut written; cap negative -> 0.
- `MarginEdicts`: 2048 -> 205, 1000 -> 100, 0 and -1 -> 0.
- `ChooseBackstopRemovals` (2-edict items, max 2048, margin 205): used 1843 (free 205) -> 0; used 1844 (1 missing) -> the oldest 1; used 1850 (7
  missing) -> the oldest 4; used 1850 with `pendingFree` 10 -> 0; not enough candidates -> all of them, oldest first; n 0 -> 0; items of 3 edicts
  (a legacy box) are counted as 3.

### 6.2 Live: `server/tf_dropped_items_test.cpp`, command `tf_test_dropclean <player> <case|all>`

Prints `TFDROPTEST <case> PASS|FAIL <what>` per check and `TFDROPTEST summary passed=<p> failed=<f> rules=<sp|mp>`. Each case first removes the boxes
left by earlier cases. The weapons are made with `CreateEntityByName` + `DispatchSpawn` and packed by `TF_PackWeaponInBox` with the player as dropper
(the same path as a G drop), so it runs in SP and MP alike.

| Case | Checks |
|---|---|
| `cap` | 130 drops -> `CountDropped() == 128`; the first 2 boxes are `FL_KILLME` or freed, the 3rd and the 130th are live; 2 `reason=cap` removals |
| `redrop` | 128 drops; the player takes the 3rd-oldest box (direct `Touch` after the re-pick delay) and drops that weapon again; one more drop -> the oldest remaining original goes, the re-dropped box stays |
| `keep` | a C4 box (oldest), a box dropped by a VIP stand-in (test hook on the VIP check), the player's carried weapons, a live grenade (`TF_ThrowPlayerGrenade` with a long fuse) and the map's `armoury_entity` count; then 140 drops -> all of them still there, `CountDropped() == 128`, the C4 box has no expiry think |
| `rule` | in MP the new box thinks `TF_ExpireThink` at the stay time (15 s in TDM/FFA, `tf_weapon_staytime` otherwise, none at 0); in SP no think; the cap applies in both (the `cap` case result) |
| `backstop` | 20 drops, `DevForceUsed( max - margin + 5 )` -> the 3 oldest removed with `reason=low-edicts` and one `TFDROPCLEAN backstop` line; `DevForceUsed( max - margin )` -> none |
| `race` | (a) `Remove` then `Touch`: the player gets nothing, the weapon entity is `FL_KILLME`; (b) `Touch` then `Remove`: `Remove` returns false, the player holds exactly 1 of the class and its entity is not `FL_KILLME`; (c) the player takes the oldest box in the same frame as the 129th drop -> the next-oldest is removed, 128 counted, no duplicate (one entity of the class owned by the player) |
| `stress <n>` | n drops spread over frames (10 per 0.1 s) in a ring around the player; logs `CountDropped` and `NUMBER_OF_ENTITIES` every 50; PASS when the count never exceeds 128 and no backstop fired |

`all` runs every case except `stress`. Run in SP (fy_dust_c11 or the SP test map) and on an MP listen server; both summaries in the evidence.

### 6.3 Existing tests that must change

**None.** Checked: no test reads `CWeaponBox::Kill` as the think (the expiry think changes to `TF_ExpireThink`, which still calls `Kill`); the P11d /
P14z2 / P15t / P15s2 tests create fewer than 128 boxes and clear their own boxes first; `tf_test_tdm` / `tf_test_ffa` check `WeaponStayTime`, which is
unchanged; the `TFDROP box expired or removed` line the P15s2 evidence reads is kept. The full existing suites (`tf_weapons_selftest`,
`tf_mode_selftest`, `tf_test_droprepick`, `tf_test_dropreserve`, `tf_test_drop`, `tf_test_tdm`, `tf_test_ffa`, `tf_test_round`, `tf_test_vip`,
`tf_test_bomb`, `tf_test_grenade`, `tf_test_shield`, `tf_bot_selftest`) are re-run and must stay green.

## 7. Evidence plan

All runs: a worktree dist (never the human's `dist\x64`), `scripts\run.bat x64 ...` (1600x900, unfocused), `TF_LOADOUT_DIR=<worktree>\.tools\loadout`,
test build `TF_EXPECT_KIND=test` unless said. Logs and the parsed summaries go to `p15bd1-dropped-weapon-cleanup/evidence/` (text only, no large
screenshots).

1. **Root cause:** the pre-fix measurement is section 0 (the P15bc.2 classic logs). The fixed build's first census lines of run 2 show `boxes`
   reaching 128 after about 35 s and staying there, `dropped` removals at about 3.7 per second with `reason=cap`, and the other classes flat; the
   result puts both side by side.
2. **Classic 30 min:** `+maxplayers 12 +tf_mode classic +map de_dust2_cz`, the P15bc.2 config (`tf_bot_quota 8`, `tf_bot_difficulty 1`, host god /
   notarget / noclip), 36 x 50 s of waits. Pass: no `Host_Error`; every `TFEDICTS peak` <= 1024; max `peak` of minutes 11-30 <= 1.10 x max `peak` of
   minutes 1-10; no `TFDROPCLEAN backstop` line; `dropped` <= 128 on every line; per class, minute 30 vs minute 10 (D9).
3. **TDM and FFA, 15 min each**, same map and bots (`tf_mode tdm` / `ffa`): the same pass rules; removals are `reason=expired` (15 s); a match end and
   map restart in the run resets the minute windows (the parse uses the lines of each map).
4. **Bomb defuse, several rounds** (de_dust2_cz, 8 bots): each round restart still logs the box clean-up; the C4 is never in a `TFDROPCLEAN remove` line;
   `tf_test_dropclean <host> keep` passes on this map.
5. **Stress:** MP listen server and SP: `tf_test_dropclean <host> stress 400`, plus 20 manual G drops after `tf_test_give`: never more than 128, the
   oldest first in the `reason=cap` lines, no `Host_Error`.
6. **SP:** `tf_test_dropclean <host> all` in SP: PASS; the stress case in SP; a G drop of the primary while the secondary is carried: the secondary
   stays in the inventory and is selected, the dropped box has no expiry think and is still there 6 minutes later (`tf_dev_edicts` before and after).
7. **MP self-tests:** `tf_test_dropclean <host> all` on a listen server with a second client (PASS), `tf_weapons_selftest` (PASS), the suites of 6.3.
8. **Real-build smoke** (`scripts\build-game.bat x64`, `TF_EXPECT_KIND=game`): classic de_dust2_cz 8 bots for 6 minutes (past the old crash point at
   ~250 s; the `TFDROPCLEAN` lines show the cap working without the test build), SP fy_dust_c11 loads; no `Host_Error`.

## 8. Done when

- Fork: the new shared module, the server hook, the census and the self-tests built in the real and the test x64 builds with no new warning; all of
  6.1, 6.2 and the suites of 6.3 PASS in SP and MP.
- Evidence 7.1 to 7.8 meets its pass rules, and the implementation result states the root cause with the numbers of section 0 and the census, the leak
  audit table (each class: flat, or fixed, or a follow-up with its growth per minute) and the classic kill-rate observation.
- PR in `redplane/PrimeXT` merged, tag `tf-base-234`; hl PR bumps the gitlink with the plan, the evidence and F15bd.1 marked done in `features.md`.
- `TACTICAL_FORCE.md` documents the rule. No version change, no new setting, the engine untouched.
