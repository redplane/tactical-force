# P15cr.3: Buying extra magazines in the loadout: architecture design

- **Task:** `29. P15cr.3 Buying extra magazines in the loadout`, feature F12 (P15cr.3).
- **Depends on:** 28 (P15cr.2: `tf_magazines`, `tf_magazines_server::GiveSpare`, the per-player limits). Fork branch
  `tf/p15cr3-buy-magazines` from the `tf-base-N` that contains 28 (or from 28's branch head, rebased once 28 merges); hl branch
  `features/p15cr3-buy-magazines`. Own worktree and own dist. **Merges after 28.**
- **Status: ready after 28.** Approved under the human's standing authorisation of 2026-12-29 (goal Q13 as changed, Q18).
- **Author:** architect agent, 2026-12-29. Code read at fork `tf-base-433` (`d911bbe9`). No production code.

## Goal

A human spends loadout points on extra magazines for the weapon in his Primary and Secondary slot; they are saved in the profile, sent in the
wire, counted against the 10 points and given at spawn on top of the free spare magazines.

## What exists

- `tf_loadout_choice::Loadout { slot[6], count[6] }`; wire v3 = `3,<6 tokens>,<explosive count>,<flash count>` (`BuildWire`, `ParseWire`,
  `WireFieldCount`, `kMaxWireLength` 79, longest v3 64); `LoadoutCost` / `SlotCost` / `Validate` (`OverBudget` over `kBudget` 10).
- `tf_loadout_profile::Loadout { slot[6], count[6] }`, JSON keys `explosiveCount` / `flashCount`; `StepGrenadeCount`, `TryPlace`, `ClearSlot`,
  `WireForSelected`.
- Loadout screen `menu/tf_loadout_menu.*`: filter tabs (Equipment = the armour cards), slot rows (`m_rowText`), the grenade `m_cntMinus[2]` /
  `m_cntPlus[2]` and `OnGrenadeCount`, the points bar.
- Task 28: `GiveSpare( pl, classname, extraMags )` adds `( spare + extraMags ) * magazine` to the reserve and the limit.

## Decisions

| # | Decision |
|---|---|
| D3.1 | Extra-magazine cost per kind (`tf_magazines::ExtraCost`): Pistol 1, SMG 2 (TMP included), Rifle 3, Marksman 3, Sniper 4, Shotgun (Primary) 2, Secondary shotgun (Serbu) 1. Pinned by `TestMagazineCosts`. |
| D3.2 | `tf_loadout_choice::Loadout` gains `int extraMags[kMagSlots]` (index 0 Primary, 1 Secondary; 0 by default). `SlotCost( l, Primary / Secondary )` adds `extraMags x ExtraCost( kind of the slot's weapon )`; `LoadoutCost` therefore includes them; `Validate` is unchanged (over 10 = OverBudget). The only limit is the budget; a parse sanity cap `kMaxExtraMags = kBudget` (10). |
| D3.3 | Wire v4 = v3 + `,<primary extra>,<secondary extra>` (`WireFieldCount( 4 ) == 11`; the longest v4 is 70 <= 79). `BuildWire` writes **v4 only when an extra count is not 0**, else v3 exactly as today (A6). `ParseWire` reads v1-v4; v1-v3 give 0 extras. A v4 extra that is not a whole number 0..10, or not 0 for an empty slot or a slot without a table gun, is `Reject::BadCount` on that slot (the existing reason; `ValidityText` names the slot). |
| D3.4 | Profile: `tf_loadout_profile::Loadout` gains `int mags[2]`; JSON keys `primaryMags` / `secondaryMags`, written only when not 0, read when present (missing -> 0; a hand-edited value is kept as read and refused by the server, like the grenade counts); `kFormat` stays 1. `PlaceWeapon` / `TryPlace` of a different weapon into Primary / Secondary and `ClearSlot` set that slot's mags to 0. New op `StepExtraMags( store, loadout, slot, delta )`: refused for a non-magazine slot (`NotMagSlot`), an empty slot or a slot whose weapon has no table row (`Empty`), below 0 (`OutOfRange`), over the budget (`OverBudget`, "+" only). |
| D3.5 | Menu: in the **Equipment** filter, after the armour cards, two cards "Primary magazines" and "Secondary magazines", each with the "-" / "+" buttons of the grenade cells (`m_magMinus[2]`, `m_magPlus[2]`) and the count "+N" (starts at +0); greyed with +0 when the slot is empty; the card's cost label shows the cost per magazine ("3 pts each") of the slot's weapon. The slot rows of Primary and Secondary read `tf_magazines::SpareText`: "AK-47 - 2 + 1 spare magazines" ("AK-47 - 2 spare magazines" at +0). A refused "+" says why on the status line (as the grenade count). Pre-join and in-game behave like the grenade count (the in-round change near the spawn sends the new wire through `tf_loadout_apply`). |
| D3.6 | Server: `Give` passes the slot's extra count to `GiveSpare` for the gun of the Primary and Secondary slot; a weapon cleared at spawn (map rule, Ghost, Zombie shield rule, VIP and hostage bans) is not given, so its extras give nothing (the cost was still paid: the points are the player's choice). Bots never have extras (they have no wire). `TFMAG spawn` lines show `extra=<n>`. |
| D3.7 | A survivor (task 30) ignores the extras (his reserve never goes down); nothing to do here. |

## Database / API / Environment variables

None. No cvar. Profile JSON gains two optional keys (backward compatible). `tf_version.h` untouched.

## Contract

```cpp
// game_shared/weapons/tf_magazines.h (additions)
int ExtraCost( Kind k );				// Pistol 1, Smg 2, Rifle 3, Marksman 3, Sniper 4, Shotgun 2, SecondaryShotgun 1, None 0
int ExtraCostFor( const char *classname );		// 0 when not in the table
// "AK-47 - 2 + 1 spare magazines" (extra > 0), "AK-47 - 2 spare magazines" (extra 0); returns the length, out always terminated
int SpareText( const char *displayName, int spare, int extra, char *out, int size );

// game_shared/tf_loadout_choice.h (changes)
constexpr int kWireVersion = 4;		// BuildWire writes 4 only when an extra count is not 0 (else 3); ParseWire reads 1..4
constexpr int kMagSlots = 2, kMaxExtraMags = kBudget;
struct Loadout { const Choice *slot[kSlotCount]; int count[kSlotCount]; int extraMags[kMagSlots]; };	// extraMags: 0 Primary, 1 Secondary
int WireFieldCount( int version );	// 1 -> 6, 2 -> 7, 3 -> 9, 4 -> 11
int MagSlotIndex( Slot s );		// Primary 0, Secondary 1, else -1

// game_shared/tf_loadout_profile.h (changes)
struct Loadout { std::string slot[...]; int count[...] = {}; int mags[2] = {}; };
enum class CountResult { Set, NoProfile, NotGrenadeSlot, Empty, OutOfRange, OverBudget, NotMagSlot };	// NotMagSlot appended
CountResult StepExtraMags( Store &s, int loadout, tf_loadout_choice::Slot slot, int delta );

// server/tf_magazines_server.h: GiveSpare( pl, classname, extraMags ) (task 28) is called by Give with l.extraMags[ MagSlotIndex( slot ) ]
```

## Files to create / change

Fork: `game_shared/weapons/tf_magazines.{h,cpp}` (cost column, `SpareText`), `game_shared/tf_loadout_choice.{h,cpp}`,
`game_shared/tf_loadout_profile.{h,cpp}`, `server/tf_loadout_server.cpp` (`Give` passes extras; the log), `menu/tf_loadout_menu.{h,cpp}`,
`client/tf_loadout_selftest.cpp`, `server/tf_loadout_test.cpp`, `TACTICAL_FORCE.md` (the "Spare magazines" section gains "Buying magazines").
The client builds the wire from the profile through `WireForSelected` (no client file change expected beyond the self-test; if
`client/tf_loadout_client.cpp` hard-codes the version, it follows `kWireVersion`). hl: the gitlink only.

**Shared with task 28:** see 28 (merge after 28). No file shared with 27, 30 or 31.

## Tests to define

Client `tf_loadout_selftest`:
- `TestMagazineCosts` (new): every kind's cost (D3.1) and every gun row's `ExtraCostFor` (AK-47 3, AUG 3, AWP 4, Scout 4, AR-10 4, Dragunov 4,
  MP5 2, TMP 2, USP 1, Colt Python 1, M3 2, XM1014 2, Serbu 1, knife / M61 / shield 0). Like `TestLoadoutCosts`, it pins every number.
- `TestLoadoutMagWire` (new): `3,...` parses with 0 extras; `4,ak47,hkusp,knife,,,,,,1,2` parses 1 / 2; `BuildWire` of 0 / 0 writes the v3
  text of today, of 1 / 0 writes v4; round trip; `-1`, `11`, `x` and an extra on an empty slot are `BadCount`; the longest v4 <= 79.
- `TestLoadoutMagCost` (new): AK-47 (5) + 1 mag (3) + HK USP (2) = 10 valid, one more USP magazine (1) = 11 over budget; an AWP (6) + 1 mag
  (4) = 10 valid; MAC-10 (2) + 1 mag (2) + USP (2) + 2 mags (2) = 8; the knife free; `SlotCost` of Primary includes its magazines.
- `TestLoadoutMagProfile` (new): a file without the keys loads 0 / 0 and writes no key; a file with them round-trips; `StepExtraMags` + and -
  (Set), on an empty slot (Empty), on Melee (NotMagSlot), below 0 (OutOfRange), over budget (OverBudget); `TryPlace` of another weapon and
  `ClearSlot` reset that slot's count; `WireForSelected` carries the counts.
- `TestMagSpareText` (new): the two strings of D3.5; a long name is cut by the caller's `FitText`.

Server `tf_test_loadout` (test build), new stages in SP and MP:
- `mags-bought`: AK-47 + 1 extra and HK USP (10 points): 7.62x39 reserve and limit 90, .45 ACP 60; MAC-10 + 1 and USP + 2 (8 points):
  .45 ACP (3 + 1) x 30 + (5 + 2) x 12 = 204.
- `mags-bought-shared`: UMP-45 + 1 and USP + 2 (9 points): .45 ACP (3 + 1) x 25 + (5 + 2) x 12 = 184.
- `mags-bought-cleared`: an AWP + 1 extra (10 points) on an as_ map (VIP ban: the AWP is not given): no .338 reserve.
- `mags-budget`: a v4 wire over 10 points is refused (kick off in the stage, as the other budget stages).
- `mags-apply`: the in-round change near the spawn with a new count re-equips with the new reserve.

**Existing tests that change:** none expected (v3 wires keep their text, D3.3/A6). If a test builds a `Loadout` by aggregate initialisation,
it compiles with the new field zero-initialised; the developer lists any test edit in the PR.

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`)

1. Self-tests 0 failed; `tf_test_loadout mags-*` ok in SP and MP.
2. Screenshots of the loadout screen: the Equipment tab with the two magazine cards (+0 greyed with an empty slot, +1 after a click), the slot
   row "AK-47 - 2 + 1 spare magazines", the points bar with the magazine cost, a refused "+" at 10 points.
3. The same profile in SP and MP: HUD reserve AK-47 30 / 90 and USP 12 / 60, and MAC-10 + USP with extras on .45 ACP 204; a loadout with both slots holding extra magazines.
4. An older `loadouts.json` (copied from the human's format, scratch folder) loads with +0 and is saved without new keys until a count is set.
5. Real-build smoke.

## Done when

The tests pass; the screen, the profile, the wire and the spawn agree in SP and MP; fork PR merged and tagged after 28; hl PR merged.
