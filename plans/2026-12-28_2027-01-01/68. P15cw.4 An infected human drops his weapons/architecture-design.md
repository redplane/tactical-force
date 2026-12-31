# 68. P15cw.4 An infected human drops his weapons: architecture design

**Status: READY (approved). No existing test changes.**

**Approved by the human 2027-01-01 ("Approve all"): every recommended default of P15cw (Q1a-Q1d, Q4b, Q9-Q12) and the changes to the existing P15cp.4 / nemesis 0.5 tests. This design is the contract.**

## Task

- Folder `68. P15cw.4 An infected human drops his weapons`, feature P15cw.4 (the human's addition of 2027-01-01).
- **Depends on:** none in code. 66 sets the carry limit of a human who picks up a dropped gun in a Zombie match; this task works without it.
- Replaces P15ci.2 decision **Z15** ("The infected's weapons. Removed (not dropped), armour 0", 2026-12-24) for Classic rounds.

## Goal

A human who turns into a Classic zombie leaves his guns on the floor for the other humans, exactly like a death in the Default game play.

## What exists today

- `server/tf_zombie_server.cpp` `Zombify( pl, classId, startHealth, why )` is the one place a living human becomes a zombie. It calls
  `pl->RemoveAllItems( FALSE )` first (holsters, ends a reload / zoom, a pulled pin goes back in; "no weaponbox is dropped (Z15)"), then
  armour 0, the side, the class, health and the knife. Callers by `why`:
  - `"first"`: the first zombies at the end of a **Classic** round's countdown;
  - `"infect"`: `Infect`, a zombie's hit on a human (`tf_survivor_rules::InfectsOnHit`: Classic rounds only);
  - `"survivor-round"`: everybody but the survivors at the start of a **Survivor** round;
  - `"nemesis"`: the nemeses at the start of a **Nemesis** round;
  - test-build `"test"`.
- **The Default game play's death drop** is the `GR_PLR_DROP_GUN_TF` branch of `CBasePlayer::PackDeadPlayerItems` (`server/player.cpp`;
  every multiplayer rules class returns it, Zombie included, so a human who dies in a Zombie match already drops this way): every carried item
  whose slot rule says `dropOnDeath` (`tf_loadout::ChooseDeathDrops`: Primary, then Secondary, then Equipment; Melee never, the knife is not
  droppable; Grenade never, a pin-out grenade is released live by `TF_ReleaseLiveGrenade` in `Killed`, a pin-in one is lost) goes into its
  own `weaponbox` via `TF_DropWeaponInBox` with its loaded rounds and the player's reserve of its ammo type (`tf_loadout::DropReserveSplit`:
  a type shared by two dropped guns goes into the first box only), the boxes side by side (12 u left / right) with 1.2 x his velocity; then
  `RemoveAllItems( TRUE )`. Log `TFDROP death: <n> weapon(s) dropped`.
- A dropped box stays `tf_weapon_staytime` seconds (300 by default), is culled for clients who cannot see it (P13q) and is removed at every
  round start (`CTeamRoundModeBase` restart -> `CleanUpMapCommon`; `CZombieMode` derives from it).
- Pick-up: `CZombieMode::AllowsWorldPickup` is false for a zombie (and `tf_zombie_server::RefusesPickup`); humans pick up under the normal
  rules (slot full -> refused; reserve up to his carry limit; a gun of a type his loadout did not give raises the limit, `BeforeNewGun`).
- Bots: `tf_bot_pickup_weapons` defaults to 0, so human-side bots do not go for boxes (unchanged).
- A Zombie match has no shield (`tf_zombie_server::ApplyLoadout`) and no C4.

## Questions (answered: the recommended default of each was approved 2027-01-01)

- **Q9. Which conversions drop?** Recommended: **every conversion of a Classic round**: an infection (`"infect"`) **and** the first zombies
  at the end of the countdown (`"first"`), in a Classic match and in a Mix round that plays Classic. Survivor (`"survivor-round"`) and
  Nemesis (`"nemesis"`) conversions keep the removal (no infection there; the human named Classic only). Alternative: only an infection drops,
  the first zombies' weapons are still removed.
- **Q10. Which items?** Recommended: **exactly the death drop**: the primary and the secondary (and an Equipment item, none exists in Zombie),
  each in its own box with its loaded rounds and his reserve of its ammo type, bought pack rounds included. Not dropped: grenades (as on a
  death), the knife (not droppable), armour (0 as today). Alternative: also drop his grenades (a death never does).
- **Q11. A grenade with the pin out at the moment of infection:** recommended: the pin goes back in and it is lost with the other grenades
  (today's infection rule). A death releases it live; an infection is not a death, and a live grenade at his feet would hurt the humans beside
  him. Alternative: released live, like a death.
- **Q12. Limits and clean-up:** recommended: none beyond the death drop's (at most 2 boxes per conversion; boxes live `tf_weapon_staytime`,
  300 s, and are removed at the next round start; the anti-wallhack culling applies). Alternative: a Zombie-only shorter stay time (for
  example 30 s) if many boxes appear in a large match.

## Design

1. **Shared drop (no behaviour change for death):** the body of the `GR_PLR_DROP_GUN_TF` branch of `PackDeadPlayerItems` moves into
   `int CBasePlayer::TF_DropLoadoutWeapons( const char *why )` (choose, split the reserve, drop the boxes, return the count, log
   `TFDROP <why>: <n> weapon(s) dropped`). It does **not** call `RemoveAllItems`. `PackDeadPlayerItems` calls it with `"death"` and then
   `RemoveAllItems( TRUE )` as before (the log line text for death stays `TFDROP death: ...`).
2. **Pure rule** `tf_zombie_rules::DropsWeaponsOnZombify( tf_zombie_type::RoundKind kind, ZombifyCause cause )`: true for `RoundKind::Classic`
   with `cause` First or Infect (Q9); false for Survivor, Nemesis and Test. The server maps the `why` text to `ZombifyCause` once.
3. **Zombify:** before `RemoveAllItems( FALSE )`, when `DropsWeaponsOnZombify( RoundKind(), cause )`: put a pulled pin back in (the existing
   holster path of the active grenade, nothing thrown, Q11), then `pl->TF_DropLoadoutWeapons( "infect" | "first" )`; then the rest of
   `Zombify` exactly as today. Log `TFZOMBIE infect-drop player= boxes= why=`.
4. Pick-up, carry limits (with 66: a human who picks up a dropped 5.56 rifle gets the type's limit raised to at least 90), stay time and
   round clean-up are the existing rules; nothing new.
5. SP / MP: a Zombie match is multiplayer only (the existing named exception); the shared drop function keeps single-player and multiplayer
   deaths unchanged.

## Database changes

None.

## API changes

None (weapon boxes are the existing entity).

## Environment variables

None (Q12: no new cvar).

## Files to create/change (fork `game/primext`)

- `server/player.h/.cpp`: `TF_DropLoadoutWeapons`; `PackDeadPlayerItems` calls it.
- `game_shared/tf_zombie_rules.h/.cpp`: `enum class ZombifyCause : unsigned char { First, Infect, SurvivorRound, Nemesis, Test }`;
  `bool DropsWeaponsOnZombify( tf_zombie_type::RoundKind k, ZombifyCause c )`.
- `server/tf_zombie_server.cpp`: `Zombify` uses them (the Z15 comment replaced by P15cw.4).
- `client/tf_zombie_selftest.cpp`: `TestDropsOnZombify`.
- `server/tf_zombie_test.cpp`: live stage `tf_test_zombie infectdrop`.

## Contract

```cpp
// server/player.h
int TF_DropLoadoutWeapons( const char *why );	// P15cw.4: the GR_PLR_DROP_GUN_TF drop (primary, secondary, equipment; each its own box with its
						// rounds and his reserve of its type); returns the boxes dropped; leaves every other item with him

// game_shared/tf_zombie_rules.h
enum class ZombifyCause : unsigned char { First = 0, Infect, SurvivorRound, Nemesis, Test };
bool DropsWeaponsOnZombify( tf_zombie_type::RoundKind kind, ZombifyCause cause );	// Classic + First / Infect -> true; everything else false
```

## Tests to define

- `client/tf_zombie_selftest.cpp` `TestDropsOnZombify` (pure): Classic + Infect true, Classic + First true (Q9), Classic + Test false,
  Survivor + SurvivorRound false, Nemesis + Nemesis false, every other pair false.
- `server/tf_zombie_test.cpp` `tf_test_zombie infectdrop` (live, a Classic Zombie match, scratch `TF_LOADOUT_DIR`):
  (a) a human with M4A1 + Glock 18 + 2 frags + knife is infected by a zombie's hit: two `weaponbox` entities appear within 32 u of him, one
  with the M4A1 (its loaded rounds and his 5.56 reserve), one with the Glock (its rounds and his 9x19 reserve); he holds only the knife,
  armour 0; no grenade box; `TFZOMBIE infect-drop boxes=2`;
  (b) the same with a frag held pin out: no live grenade appears (`TF_LiveGrenadeCount` unchanged);
  (c) a zombie touching a box takes nothing; a second human touching the M4A1 box gets the gun and the reserve up to his limit;
  (d) the first zombie of a round with a loadout drops the same way (`why=first`);
  (e) a Survivor round's and a Nemesis round's conversions drop nothing;
  (f) the next round start removes the boxes (`TFROUND restart removed ... boxes=`);
  (g) a human death in the Default game play still drops as before (`TFDROP death: 2`), and a single-player death unchanged.
- Existing: `server/tf_loadout_test.cpp` (line ~433 calls `PackDeadPlayerItems`) and `tf_dropped_items_test` keep passing unchanged (the
  refactor must not change a death).
- Evidence: `tf_test_zombie infectdrop`; one natural Classic round with bots and a second human client (screenshots of the boxes after an
  infection, a human picking one up); one real-build smoke.

### Existing tests that must change

None: no current test asserts that an infection leaves no weapon box (searched `tf_zombie_test`, `tf_survivor_test`, `tf_nemesis_test`,
`tf_zombie_selftest`); the zombie pick-up refusal check (`tf_zombie_test.cpp` line 223) stays.

## Done when

An infected (and a first) Classic zombie drops his primary and secondary like a death; the death drop is unchanged; the tests
pass in the test build; the real build builds and smokes clean; PrimeXT PR merged and tagged, `hl` gitlink bumped.
