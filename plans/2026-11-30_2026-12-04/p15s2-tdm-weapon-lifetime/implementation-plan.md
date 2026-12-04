# P15s2 plan

Fork `tf/p15s2-tdm-weapon-lifetime` from `tf-base-138` (PR #140, tag `tf-base-139`); hl `features/p15s2-tdm-weapon-lifetime`.
- `server/gamerules/tf_mode.h`: hook `ITfGameMode::WeaponStayTime( default )` (default: returns the setting).
- `game_shared/tf_tdm_rules.h`: `kWeaponStaySeconds = 15`; `server/gamerules/tf_tdm_mode.cpp`: override returns it.
- `server/weapons.cpp` `TF_PackWeaponInBox` (the one path of every drop): `flStay = Mode()->WeaponStayTime( flStay )`.
- Test build: `tf_dev_boxes` (logs the weaponbox count); checks in `tf_test_tdm` (11) and `tf_mode_selftest` (116).
- `TACTICAL_FORCE.md` TDM section. Armouries / C4 are not weaponboxes: untouched. No FGD/weapon/NPC change.
Note: the default lifetime is `tf_weapon_staytime` = 300 s (not 120 s).
