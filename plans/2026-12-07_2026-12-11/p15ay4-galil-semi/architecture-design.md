# P15ay.4 architecture (short; no architect round)

Changes, all in the fork (tf-base-198 -> tf-base-199) plus the hl docs:
- `game_shared/weapons/galil.h`: `GALIL_TRIGGER_MODES` becomes `ModeDef{ kSemi | kFullAuto, kFullAuto, BurstDef{} }` (the TMP row). The mode table row in
  `tf_weapon_registry.cpp` and the context constructor read the macro, so they follow. `PrimaryAttack` needs no change: the shared `CBasePlayerGun` trigger
  latch fires one round per pull in Semi; the Galil accuracy profile has equal primary and secondary tiers, so both modes use the same CS spread; the
  sustained drop is already once per round.
- Self-tests that pinned "Full-Auto only / T refused" now pin the two modes: `tf_trigger_selftest.cpp` (`TestModeTable` Galil row, the Galil probe,
  `SetMode`, the T cycle, the `ArmouryMode` list stays Full-Auto), `tf_weapons_selftest.cpp` (registry row). New `TestGalilSemiMode`
  (`SemiModeChecks<GalilSim>`: the shared Semi suite, one round per pull, cycle, sustained drop per click, refusals, armoury).
- Docs: `TACTICAL_FORCE.md` Galil "Fire" bullet, `README.md` Galil paragraph, the P15ay.2 description noted as superseded for the fire mode (this file).
- Not changed: FGD (no new weapon), loadout catalogue, bots, data rows, the model, the HUD (the existing mode icon shows the mode).
