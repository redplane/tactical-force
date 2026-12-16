# P15bv.4: Grenade carry 10 and a per-type count in the loadout: architecture design

- **Task:** P15bv.4 (`plans/2026-12-14_2026-12-18/p15bv4-grenade-count-ten/`). Feature: F15bv.3.
- **Depends on:** P15bv.2 (wire v2, Armor slot, left-panel layout).
- **Branches:** fork `tf/p15bv4-grenade-count-ten` from the latest `tf-base-N`, PR into `master`, tag `tf-base-N+1`; hl `features/p15bv4-grenade-count-ten` (gitlink, plan, evidence, the convention text of D9). No mainui, engine or content change.
- **Status: CONFIRMED 2026-12-16** (the human answered "use the defaults" to the open questions; the approvals of (a) and (b) are still the human's to give when this task starts, as asked). Formerly: BLOCKED, awaiting human confirmation of (a) the existing self-tests that must change (section 6.2), (b) the convention text change in `CLAUDE.md` and the three agent wiring blocks (D9: "at most 2" becomes "at most 5"), (c) open questions **Q-OLDCOUNT** (default 1) and **Q-BOTPICK** (default: a bot never holds more than 2 of a type, pick-ups included).
- **Author:** architect agent, 2026-12-16. No production code.

## 1. Goal

A grenade type can be carried up to 5; each grenade slot of a loadout holds a count 1 to 5 that a human spawns with; bots stay at 2.

## 2. The 10-grenade cap against the HUD, ammo and slot limits (resolved technically, no product question)

- **Ammo network:** `gmsgAmmoX` sends a byte clamped to 254; `WeaponList` sends `iMaxAmmo1` (from the ammo row's `maxCarry`) as a byte. 10 fits both.
- **HUD:** the client draws the grenade count as a number like any ammo; no code assumes 2 (checked: no client HUD file reads `maxCarry` or `isGrenade`).
- **Grenade slots:** "at most 3 grenade slots, one type per slot" (P15ac) is about types, not counts; unchanged. `tf_grenade::kMaxPerSlot` is the per-type count limit and becomes 10.
- **Drop / pick-up / armoury / give:** `DecidePickup`, `DecideGive`, `ExtractAmmo`, the armoury's `atCap` and the weapon box all take `maxCarry` from the type's row, so they follow the new value with no code change (a dropped stack of 10 is one box of 10).
- **Consequence for the human (information, not a question):** with P15bv.5 (10 points, 2 per grenade) a human loadout can hold at most 5 grenades in total (fewer with any weapon), so 5 is reachable only with a cheap loadout or by picking up grenades. 

## 3. Decisions

| # | Point | Decision |
|---|---|---|
| D1 | Cap | `M61_MAX_CARRY` and `FLASHBANG_MAX_CARRY` 2 -> 5; `tf_grenade::kMaxPerSlot` 2 -> 5; the headers' `static_assert`s become `>= 1 && <= tf_grenade::kMaxPerSlot` (message "P15bv.4: no grenade type holds more than 5"). The ammo rows (`tf_ammo.cpp` ids 26, 27) take the macros (no edit). |
| D2 | Bots | New `tf_bot::kBotGrenadeCarry = 2` (`game_shared/bot/tf_bot_grenade.h`). `CTfBot::GiveRoundGrenades` passes `min( def.maxCarry, kBotGrenadeCarry )` to `BotGrenadeCounts` and gives exactly the missing count (`GiveAmmo` to the target), **not** `TopUpReserve` (which would now fill to 5). Q-BOTPICK default: the bot's pick-up and armoury paths (`gamerules.cpp` `DecidePickup` call, `armoury_entity.cpp` `atCap`) use `tf_bot::GrenadeCarryFor( pl, def )` = `kBotGrenadeCarry` for a bot, `def.maxCarry` for a human. |
| D3 | Count in the loadout | `tf_loadout_choice::Loadout` gains `int count[kSlotCount]` (0 = empty; 1 for a filled weapon or armour slot; 1..5 for a filled grenade slot). `constexpr int kMaxGrenadeCount = 5, kDefaultGrenadeCount = 1;` `bool IsGrenadeSlot( Slot )` (Explosive, Flash). `kMaxGrenadeCount` is checked equal to `tf_grenade::kMaxPerSlot` by a self-test (the choice file is pure and built into the menu, which does not include the grenade header). |
| D4 | Wire v3 | `kWireVersion` 2 -> 3. v3 = 9 fields: `3,<primary>,<secondary>,<melee>,<explosive>,<flash>,<armor>,<explosiveCount>,<flashCount>`. A count field is empty when its slot is empty, else a decimal 1..5 with no sign or leading zero. A filled grenade slot with an empty, non-numeric or out-of-range count, or a count with an empty slot: new `Reject::BadCount` for that slot (the slot is emptied, like the other rejects; P15bv.5 turns every reject into a refusal). v1 / v2 wires: a filled grenade slot has `kDefaultGrenadeCount` (Q-OLDCOUNT). `kMaxWireLength` 63 -> 79; the longest v3 wire `3,ballisticshield,coltpython,knife,m61,flashbang,assaultsuit,5,5` is 64 (pinned; 60 + the two counts: it does not fit 63). `PlayerState::raw` and `equipped` 64 -> 80. Key + value 4 + 1 + 79 = 84 < 128 (`TestLoadoutUserInfoKey` holds). The developer checks in the evidence run that the whole userinfo (name, model, colours, rate, `_tfl`) with the longest wire still reaches the server intact (`TFLOADOUT recv len=66`). |
| D5 | Profile | `tf_loadout_profile::Loadout` gains `int count[kSlotCount]`. JSON keys `"explosiveCount"` and `"flashCount"` (integers), written only for a filled grenade slot. Reading: missing -> `kDefaultGrenadeCount` for a filled slot (Q-OLDCOUNT); a stored number is kept as is (clamped to 0..99 only to stay sane), so a hand-edited 12 shows up and is refused by P15bv.5, never silently changed. `format` stays 1. `WireForSelected` writes the counts. |
| D6 | Profile ops | `PlaceWeapon` of a grenade into an empty slot or over another type: count 1; over the same type: unchanged. New `SetGrenadeCount( Store &, int loadout, Slot, int count )` -> `CountResult { Set, NoProfile, NotGrenadeSlot, Empty, OutOfRange }` (1..5); `StepGrenadeCount( Store &, int loadout, Slot, int delta )` = Set of count + delta, refusing below 1 or above 5 (Remove empties the slot). `ClearSlot` of a grenade slot sets the count 0. |
| D7 | Server give | `tf_loadout_server::Give`: a grenade slot is given with `TF_GiveNewItem( classname, false, count )` (the existing grenadeCount path, as the VIP kit does) and **no** `TopUpReserve`. The `TFLOADOUT equip` line lists `weapon_m61x3`. Melee-only maps and the as_ ban empty the slot as today (count ignored). |
| D8 | Menu | Each grenade cell: title, name with the count ("M61 x3"), a "-" and a "+" button (26 x 26) on the name line's right (pre-join), Remove at the bottom. "-" at 1 and "+" at 5 are greyed. Handlers `OnGrenadeCount( Slot, int delta )`; dev actions `count <explosive|flash> <+n|-n|=n>`. In game the cell shows "M61 x3", read-only. `StateLine` rows show the count. |
| D9 | Conventions text | `CLAUDE.md` and the identical wiring block of the three agent files: in "New grenade type (P15ac)": "`<W>_MAX_CARRY` at most 2" -> "`<W>_MAX_CARRY` at most 5 (P15bv.4; a human spawns with the count of his loadout, a bot carries at most `tf_bot::kBotGrenadeCarry` 2)". `game_shared/weapons/tf_grenade.h` header comment the same. Applied only after the human confirms (status (b)). |

## 4. Contract

`game_shared/tf_loadout_choice.h` (changes on top of P15bv.2):

```
constexpr int kWireVersion = 3;			// ParseWire reads 1, 2, 3
constexpr int kMaxWireLength = 79;			// was 63 (the longest v3 wire is 64)
constexpr int kMaxGrenadeCount = 5, kDefaultGrenadeCount = 1;
bool IsGrenadeSlot( Slot s );			// Explosive, Flash
struct Loadout { const Choice *slot[kSlotCount]; int count[kSlotCount]; };
enum class Reject : unsigned char { None = 0, Unknown, WrongSlot, NotChoosable, BadCount };	// RejectName: "bad-count"
int WireFieldCount( int version );		// 1 -> 6, 2 -> 7, 3 -> 9
```

`game_shared/tf_loadout_profile.h`:

```
struct Loadout { std::string slot[tf_loadout_choice::kSlotCount]; int count[tf_loadout_choice::kSlotCount] = {}; };
enum class CountResult { Set, NoProfile, NotGrenadeSlot, Empty, OutOfRange };
CountResult SetGrenadeCount( Store &s, int loadout, tf_loadout_choice::Slot slot, int count );
CountResult StepGrenadeCount( Store &s, int loadout, tf_loadout_choice::Slot slot, int delta );
```

`game_shared/bot/tf_bot_grenade.h`: `constexpr int kBotGrenadeCarry = 2;` and (server) `int GrenadeCarryFor( const CBasePlayer *pl, const tf_grenade::Def &d );`.

## 5. Database / API / Environment variables

None.

## 6. Tests to define

### 6.1 New tests

`client/tf_loadout_selftest.cpp`:
- `TestLoadoutGrenadeCountWire()`: v3 parse with counts 1, 3, 5; count 0, 6, "03", "-1", "x", empty count with a filled slot, a count with an empty slot -> `BadCount` and the slot empty; v1 and v2 wires -> count `kDefaultGrenadeCount`; v3 with 8 or 10 fields -> `Fields`; `BuildWire` round trip; the longest wire is 66 <= 79; `kMaxGrenadeCount == tf_grenade::kMaxPerSlot`.
- `TestLoadoutGrenadeCountProfile()`: JSON with and without the count keys; a stored 12 is kept; `PlaceWeapon` rules of D6; `SetGrenadeCount` every result; `StepGrenadeCount` stops at 1 and 5; `ClearSlot` zeroes the count; `WireForSelected` ends with `,3,2`.
- `TestBotGrenadeCarry()` (bot self-test file): `BotGrenadeCounts` with `{ kBotGrenadeCarry, kBotGrenadeCarry }` gives 2 / 2 with the new 10 caps (the bot path never sees 10).

`server/tf_loadout_test.cpp`, new stages: `gren-count` (wire `3,,,knife,m61,flashbang,,3,1` -> M61 3, flashbang 1), `gren-max` (5 / 5), `gren-old-wire` (v2 wire -> 1 / 1), `gren-bad-count` (count 6 -> slot empty, a `bad-count` reject logged), `gren-pickup-human` (a box of 5 is taken up to 5), `gren-bot` (a bot after a round give holds 2 / 2; with Q-BOTPICK a box of 5 leaves it at 2). SP and MP.

### 6.2 Existing tests that must change (BLOCKED until the human confirms)

| Test | Why |
|---|---|
| `client/tf_grenade_selftest.cpp` (line ~76 `m->maxCarry == 2`; line ~85 `bad.maxCarry = 3` must be invalid; line ~595 ammo m61 max carry 2) | the cap is 5: expect 5; the invalid probe becomes 6 |
| `client/tf_flashbang_selftest.cpp` (lines ~55, ~97 `maxCarry == 2`) | expect 10 |
| `client/tf_loadout_selftest.cpp` `TestLoadoutFullCarry` (`m61->maxCarry == 2 && fb->maxCarry == 2`) | expect 10 |
| every expected wire string in `client/tf_loadout_selftest.cpp`, `server/tf_loadout_test.cpp`, `server/tf_vip_test.cpp` | v2 -> v3 (two count fields) |
| the grenade test in `server/game.cpp` (~line 2150: "drop the active M61: the box holds the whole stack of 2") and any `tf_test_*` stage that expects a full carry of 2 | the stack the test builds: the expected numbers follow the new cap or the test gives an explicit 2 |
| bot grenade stages of P15ba.10 / P15ba.11 that read `maxCarry` | they keep 2 through `kBotGrenadeCarry`; expectations unchanged, code path changed |

### 6.3 Evidence

Test build, `TF_LOADOUT_DIR` set: self-tests green; the stages in SP and MP; screenshots of the grenade cells with "-" / "+" and a count, of the HUD with 3 M61 after spawn, of a human with 5 M61 after pick-ups; a bot's `TFGREN` lines at 2. Real build SP and MP smoke.

## 7. Files to change

| File | Change |
|---|---|
| `game/primext/game_shared/weapons/m61.h`, `flashbang.h`, `tf_grenade.h` | D1 |
| `game/primext/game_shared/tf_loadout_choice.{h,cpp}`, `tf_loadout_profile.{h,cpp}` | D3 to D6 |
| `game/primext/server/tf_loadout_server.{h,cpp}` | D4 buffers, D7 |
| `game/primext/game_shared/bot/tf_bot_grenade.h`, `server/bot/tf_bot_grenade_run.cpp`, `server/gamerules/gamerules.cpp`, `server/entities/armoury_entity.cpp` | D2 |
| `game/primext/menu/tf_loadout_menu.{h,cpp}`, `menu/tf_menu_style.h` | D8 |
| tests of 6.1 / 6.2 | |
| `CLAUDE.md`, `.claude/agents/*.md` wiring blocks (hl), `game/primext/TACTICAL_FORCE.md` | D9 and the wire v3 / count documentation |
| `plans/.../p15bv4-grenade-count-ten/implementation-plan.md` | the developer's plan |

## 8. Done when

Clean x64 real and test builds, new and changed self-tests pass, SP and MP evidence and real-build smoke in the PR, fork PR merged and tagged, hl PR bumps the gitlink and carries the D9 text.

## Resolved questions (human, 2026-12-16)

- **Q-OLDCOUNT:** an old profile or client with no grenade count means 1 grenade.
- **Q-BOTPICK:** a bot never holds more than 2 grenades of a type, pick-ups included.
