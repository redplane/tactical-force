# P11j - Implementation plan: give <weapon-code>

Authority: `description.txt` (final) and `architecture-design.md`. The human told the team to implement straight after the plan.

## 1. Changes
Fork `tf/p11j-give-command` from `tf-base-18`, PR into `master`, tag `tf-base-19`:
- new `game_shared/weapons/tf_weapon_registry.{h,cpp}` (rows hk-usp, colt-python; the dev primary row of the design was left out: it has no code convention and is a dev-only class);
- `game_shared/weapons/tf_loadout.{h,cpp}`: `GiveAction`, `DecideGive`, `GiveActionName`;
- `server/player.{h,cpp}`: `TF_DropItem` (extracted from `DropPlayerItem`), `TF_CountItemsInSlot`, `TF_GiveWeapon`;
- `server/gamerules/gamerules.cpp`: `CanHavePlayerItem` uses `TF_CountItemsInSlot` (same behaviour);
- `server/client.cpp`: the `give` branch and `TF_CheatsAllowed` (live `sv_cheats`);
- `client/tf_weapons_selftest.cpp`: `TestGive`; `TACTICAL_FORCE.md`.
`hl` branch `features/p11j-give-command`: gitlink to `tf-base-19`, README paragraph, `evidence/`.

## 2. Test cases
Self-test `TestGive`: FindByCode / FindByClassname / Resolve (found, case, nullptr, empty, wrong kind), registry integrity, DecideGive for every slot kind and unknown slots, GiveActionName. No existing test changes.
Smoke (`developer 2`): no cheats -> refusal; cheats set live; give by code, case and classname; legacy arguments; usage; reload cancelled by give; dead -> not now; listen server with a second client (give by B, then `sv_cheats 0` refuses). No Host_Error.

## 3. Database / env
None.
