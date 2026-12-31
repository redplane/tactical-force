# 66. P15cw.2 More spare rounds in a Zombie match: architecture design

**Status: READY (approved). No existing test changes.**

**Approved by the human 2027-01-01 ("Approve all"): Q4-Q8, Q4b (the Scout and the Dragunov get 90), and the 12-gauge addition ("In addition, for gauge, by default, they should be given by 56"). This design is the contract.**

## Task

- Folder `66. P15cw.2 More spare rounds in a Zombie match`, feature P15cw.2.
- **Depends on:** none (independent of 65; fork branch `tf/p15cw2-zombie-spare-rounds` from the latest `tf-base-N`).
- Changes the P15cr.2 spare magazines (kept by P15cu.7) only inside a Zombie match.

## Goal

In a Zombie match a human gets at least 90 spare rounds of 5.56 NATO and 7.62 ammo, at least 120 of 9x19 and at least 56 of 12-gauge, with packs still on top.

## The human's answers (2027-01-01, verbatim)

"Q4. Yes, 5.56 is applied to all / Q5. Yes / Q6. Yes / Q7. Yes / Q8. Yes". Read as:
- Q4: every 5.56 NATO gun gets 90 (FAMAS, Galil, M4A1, SG 552, **and** the AUG A3 and the AR-10), and the 7.62x39 AK-47 gets 90. The rule is
  now **by ammo type**, not by gun kind.
- Q5: 90 **rounds** (the 35-round Galil gets 90, not 105).
- Q6: every 9x19 gun (Glock 18, Dual Elites, MP5, TMP); the 9x19 spare is max( today's sum, 120 ) (Glock + MP5 keeps 190).
- Q7: every human of a Zombie match, every round kind (Classic, Survivor, Nemesis, Mix), fixed at spawn; bots unchanged; other game plays
  unchanged.
- Q8: bought packs add on top; a picked-up gun of a type the loadout did not give raises that type's limit to at least the same amount; the
  Equipment tab shows the normal magazines.

## Q4b and the 12-gauge addition (answered 2027-01-01)

- **Q4b:** the 7.62 NATO guns (Scout, Dragunov) get 90 too (approved). The rule is one line per ammo type.
- **12-gauge (human verbatim: "In addition, for gauge, by default, they should be given by 56"):** read as Zombie only, a floor like the 9x19
  rule: the 12-gauge spare is max( today's sum, 56 ) for the M3, the XM1014 and the Serbu, packs on top, a pick-up raises the limit to at least
  56. Today M3 24, XM1014 21, Serbu 15, M3 + Serbu 39: all below 56, so every 12-gauge loadout gets 56. (The other reading, 56 in every game
  play, was not chosen: the request was a list of Zombie changes; the human may say otherwise.)

## What exists today

- `game_shared/weapons/tf_magazines.{h,cpp}` (pure, server + client + menu): rows (class, kind, magazine, ammo); `SpareAtSpawn( kind )`;
  `SpareRounds( class )`.
- `server/tf_magazines_server.cpp`: `GiveSpare` (Equip, per loadout gun via `tf_loadout_server` `TopUpReserve`) adds the gun's spare to its
  type's limit and reserve; `GivePacks` then adds the bought pack rounds (`m_tfMagBought`); `BeforeNewGun` raises the limit by `SpareRounds`
  for a picked-up gun of a type the loadout did not give; `OnGunRemoved` (hostage penalty only) subtracts it.
- Today: 5.56 NATO FAMAS / M4A1 / SG 552 / AUG / AR-10 60, Galil 70; 7.62x39 AK-47 60; 7.62 NATO Scout / Dragunov 20; 9x19 Glock 100,
  Elites 75, MP5 90, TMP 90; 12-gauge M3 24 (3 tubes of 8), XM1014 21 (3 x 7), Serbu 15 (5 x 3).
- Bots are not limited: their reserve is the type's `maxCarry` (5.56 and 7.62x39 180, 7.62 NATO 90, 9x19 90, 12-gauge per its row): unchanged (Q7).
- `tf_zombie_server::MatchOn()` = a Zombie match is running.

## Database changes

None (profiles, wire v5 and `tf_version.h` untouched).

## API changes

None.

## Environment variables

None (always on in a Zombie match).

## Files to create/change (fork `game/primext`)

- `game_shared/weapons/tf_magazines.h/.cpp` (pure): the Zombie floor rule (contract below).
- `server/tf_magazines_server.cpp/.h`: `GiveSpare` and `BeforeNewGun` use `TypeSpareAfter` with the context
  `tf_zombie_server::MatchOn() ? Context::Zombie : Context::Normal`. In `GiveSpare`, "from guns so far" =
  `m_tfAmmoLimit[idx] - m_tfMagBought[idx]` (packs are given after the guns). In `BeforeNewGun` the raise is
  `TypeSpareAfter( ctx, 0, class )` (a type the loadout did not give had no gun spare). New log `TFMAG zombie-floor player= type= guns= spare=`
  when the floor raised a type.
- `OnGunRemoved`: only the hostage penalty calls it, which never runs in a Zombie match: unchanged, with a comment.
- `client/tf_loadout_selftest.cpp`: `TestZombieSpareRounds`.
- `server/tf_zombie_test.cpp`: live stage `tf_test_zombie ammo` (test build only).
- Task 68 (the infection drop) relies on this rule for a human who picks up a dropped gun.

## Contract

```cpp
namespace tf_magazines
{
enum class Context : unsigned char { Normal = 0, Zombie };

constexpr int kZombieRifleAmmoSpare = 90;	// P15cw.2 (human 2027-01-01): 5.56 NATO, 7.62x39, 7.62 NATO: at least 90 spare rounds
constexpr int kZombie9mmSpare = 120;		// P15cw.2: 9x19: at least 120 spare rounds
constexpr int kZombie12GaugeSpare = 56;	// P15cw.2 (human 2027-01-01, "for gauge ... 56"): 12-gauge: at least 56 spare shells

// The least spare of that ammo type: Zombie + "556nato" / "762x39" / "762nato" -> 90; Zombie + "9mm" -> 120; Zombie + "12gauge" -> 56;
// Normal, any other ammo, null -> 0.
int SpareFloor( Context c, const char *ammo );

// The type's spare from guns after adding this gun: Normal -> fromGunsSoFar + SpareAtSpawn( kind ) * magazine (today's rule);
// Zombie -> max( that, SpareFloor( c, row->ammo )); clamped to kMaxReserve; a class not in the table -> fromGunsSoFar.
int TypeSpareAfter( Context c, int fromGunsSoFar, const char *classname );
}
```

`SpareAtSpawn`, `SpareRounds`, the table and `tf_ammo_packs` are unchanged.

## Tests to define

- `client/tf_loadout_selftest.cpp`, new `TestZombieSpareRounds` (pure):
  - `SpareFloor`: Zombie 556nato 90, 762x39 90, 762nato 90 (Q4b), 9mm 120, 12gauge 56; Zombie 45acp, 57mm, 46x30, 338mag, 357sig, 50ae, 357mag 0;
    Normal every type 0; null 0.
  - `TypeSpareAfter` Zombie from 0: M4A1, FAMAS, SG 552, Galil (not 70, not 105), AUG, AR-10, AK-47 -> 90; Scout, Dragunov -> 90 (Q4b); Glock, Elites, MP5,
    TMP -> 120; M3, XM1014, Serbu -> 56; M3 then Serbu 56 (24 + 15 = 39 < 56); USP 60, P90 150, MP7 90, AWP 20 (unchanged); Glock then
    MP5 190, MP5 then Glock 190.
  - `TypeSpareAfter` Normal equals `SpareRounds` for every table row from 0, and USP + UMP-45 = 135: the normal rule is unchanged.
  - Clamp at `kMaxReserve`; a class not in the table returns `fromGunsSoFar`.
  - The existing P15cr.2 checks stay unchanged and pass.
- `server/tf_zombie_test.cpp` `tf_test_zombie ammo` (live, a Zombie match, scratch `TF_LOADOUT_DIR`): (a) M4A1 + Glock -> 5.56 90, 9x19 120;
  (b) AK-47 + Elites -> 7.62x39 90, 9x19 120; (c) Galil + TMP -> 90 / 120; (d) MP5 + Glock -> 9x19 190; (e) AUG + USP -> 5.56 90, .45 60;
  (f) Scout + USP -> 7.62 NATO 90 (Q4b); (f2) M3 + Serbu -> 12-gauge 56, XM1014 + USP -> 56, M3 with 1 pack of 12-gauge -> 64; (g) M4A1 with 2 packs of 5.56 -> reserve and limit 150; (h) a picked-up M4A1 with a USP loadout ->
  5.56 limit 90; (i) a bot -> reserve = maxCarry. `TFZOMBIETEST ammo case= ... PASS|FAIL`.
- Evidence (test build): `tf_loadout_selftest`; `tf_test_zombie ammo` in a Zombie match (Classic and Nemesis round); the same loadout in Team
  Deathmatch shows 60 / 100 (unchanged); one real-build smoke.

### Existing tests that must change

None.

## Done when

The pure rule and the server use match; `TestZombieSpareRounds` and `tf_test_zombie ammo` pass; other game plays show today's
numbers; the real build builds and smokes clean; PrimeXT PR merged and tagged, `hl` gitlink bumped.
