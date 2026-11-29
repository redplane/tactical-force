# P12t - AR-10 cannot be selected while a secondary weapon is carried (bug fix)

## Human request (verbatim)

"investigate why I pick the ar-10, I cannot switch to primary weapon to use it, only when I drop my secondary weapon, it can be used."

No product-owner description or architect design exists for this task: the human said "I only care about the final result, so keep working" and the
launcher authorised skipping both stages and the approval stop. Delivery: separate fork PR + tag + hl PR (tasks P12u and P12v are separate PRs).

## Root cause

The HUD weapon table in the client (`client/ammohistory.h`) had `#define MAX_WEAPON_POSITIONS MAX_WEAPON_SLOTS` = 5, so each slot ("bucket") held
positions 0..4. The AR-10 (P12s) registers itself in slot 0 at **position 5** (0 dev primary, 1 AWP, 2 M3, 3 FAMAS, 4 AUG A2, 5 AR-10), the sixth
primary - the first weapon past the table.

- The `WeaponList` message handler accepted it (`iSlotPos >= MAX_WEAPON_POSITIONS + 1` is the bounds check, and `rgSlots` is `[slots+1][positions+1]`,
  so index 5 is in range and `PickupWeapon` stored the pointer there).
- But every loop over a slot stops at `i < MAX_WEAPON_POSITIONS` (5): `WeaponsResource::GetFirstPos` (used by key 1 / `slot1`, the fast-switch path and the
  weapon list), `CHudAmmo::UserCmd_NextWeapon` / `PrevWeapon`, and `DrawWList` (the AR-10 was not drawn in the list either). `slot1` therefore found no
  weapon in the primary slot and sent no `weapon_ar10` select command to the server.
- When the player dropped the secondary, the server auto-deployed the only remaining weapon (server-side best-weapon logic does not use the HUD table),
  which is exactly the "only when I drop my secondary weapon" symptom.

Candidates checked and ruled out:

| Candidate | Result |
|---|---|
| ItemInfo slot/position clashing with another weapon | No clash: slot 0 positions 0 to 5 are unique (`dev primary 0, AWP 1, M3 2, FAMAS 3, AUG 4, AR-10 5`); the pistols use slot 1 (USP 0, Colt 1). |
| Weapon-list bitmask not covering ids 19/20 | `m_iWeaponBits` is `MAX_WEAPON_BYTES` wide (`MAX_WEAPONS` 64, ids 19 and 20 fit); weapons are registered and the HUD ammo panel shows the AR-10. |
| P11d slot occupancy / one-primary rule | Server-side drop/give rule only (`tf_loadout::DecideGive`); it never blocks `SelectItem`. |
| `CanDeploy` / `SelectItem` | `CBasePlayer::SelectItem` matches the class name only; no slot check. The command never reached it (see above). |
| Client weapon registration | Succeeds (see the `WeaponList` bounds check above). |

`weapon_auga2` (position 4) is NOT affected: position 4 is the last one the loops reach. It is covered by the regression test anyway, and the fix gives
room for further weapons.

Reproduction (pre-fix, `evidence/E2-slot1-select.txt`): the pistol active, AR-10 carried, `hud_fastswitch 1`, `slot1` -> nothing happens. After the fix:
`slot1` -> `TFSPEED ... weapon=20`, the AR-10 deploys; `slot2` -> back to the pistol.

## Changes

Fork `redplane/PrimeXT`, branch `tf/p12t-ar10-weapon-switch-fix` from `tf-base-43`, PR into `master`, tag `tf-base-44`:

| Path | Change |
|---|---|
| `client/ammohistory.h` | `MAX_WEAPON_POSITIONS` 5 -> 10 (explicit number, no longer tied to the slot count). `rgSlots` follows (`[6][11]`). |
| `client/hud_panels_selftest.cpp` | new `TestWeaponSlotTable` (regression test), 9 checks, in the `tf_hud_selftest` suite |

`hl`, branch `features/p12t-ar10-weapon-switch-fix`: gitlink -> `tf-base-44`; this folder.

No FGD change (no new weapon). No database. No new environment variables.

## Test cases

`tf_hud_selftest` `TestWeaponSlotTable` (runs on the live client, saves and restores `gWR`):

- the table has room for 8+ positions;
- pistol (slot 1, position 0) + AR-10 (slot 0, position 5) carried: `GetFirstPos( 0 )` is the AR-10 (this is "select the primary slot");
- the pistol is still found in slot 1; the AR-10 is stored at (0, 5);
- pistol + AUG A2 (0, 4): `GetFirstPos( 0 )` is the AUG A2; `GetNextActivePos( 0, 4 )` is the AR-10; `GetNextActivePos( 0, 5 )` is NULL;
- a lone weapon at every slot x every position is found by `GetFirstPos`;
- every known weapon's real `ItemInfo` slot and position fit the table.

Before the fix 3 of them fail (`evidence/E1b-hud-before-fix.txt`); after the fix all pass. An end-to-end run (`E2`) confirms `slot1` deploys the AR-10.

## Existing tests touched

None.
