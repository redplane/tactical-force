# Implementation plan - 116. P15dg.5 Shotgun damage x2.5, full damage to 8 m

Pre-approved by the human 2027-01-03 ("Start working, I only care about the final result"); no approval stop.

## Changes
- PrimeXT branch `tf/p15dg5-shotgun-damage` from `tf-base-517`, tag `tf-base-518` after merge.
  - `game_shared/weapons/m3.h`: `M3_PELLET_DAMAGE` 38, `M3_FULL_DAMAGE_DISTANCE` ( 8 x 39.37 ).
  - `game_shared/weapons/xm1014.h`: `XM1014_PELLET_DAMAGE` 30 explicit + new static_assert.
  - `game_shared/weapons/serbu.h`: comment only (it fires the M3 row).
  - `game_shared/weapons/tf_ballistics.cpp`: the `BULLET_PLAYER_12GAUGE` row reads the M3 constants.
  - `client/tf_weapons_selftest.cpp`: the 12-gauge / XM1014 / Serbu checks updated (approved), new `TestShotgunOneShot`.
  - `TACTICAL_FORCE.md`: the M3, XM1014 and Serbu paragraphs.
- hl branch `features/p15dg5-shotgun-damage`: gitlink bump + this task folder. No content, FGD, data, import change.

## Tests
`TestShotgunOneShot` (pure): damage curve points, 6 chest pellets kill at 8 m, minimum pellets 3 / 4, 15 m no one-pull kill, Kevlar residual pinned.
Existing tests touched (approved): the 12GAUGE row, XM1014 row and damage checks, the Serbu curve checks in `tf_weapons_selftest.cpp`.

## Database / env
None.

## Result (2027-01-03)
PrimeXT PR #520 merged (on top of #519), tag `tf-base-519` (`tf-base-518` was taken by P15df.2). Test command added: `tf_test_shotgun <client#> <m3|xm1014|serbu> <metres> [runs] [armour]` (`server/tf_shotgun_test.cpp`).
Evidence (test build, 40 pulls each, two pulls per run, aimed at the chest, real pellet spread; kill1 = one pull kills 100 HP, kill2 = two pulls):
- SP (human target): M3 = Serbu 8 m kill1 40/40, 15 m 15/40 and kill2 30/40; XM1014 8 m 32/40, 15 m 4/40 and kill2 22/40; Kevlar 8 m: M3 kill1 23/40, XM1014 13/40.
- MP (bot target, tf_mode classic): M3 = Serbu 8 m kill1 34/40 (kill2 40/40), 15 m 15/40 (kill2 26/40); XM1014 8 m 32/40, 15 m 14/40 (kill2 21/40); Kevlar 8 m M3 kill1 26/40.
- `tf_weapons_selftest` 1318 passed / 0 failed; armour 60/0, damage kind 19/0 (bot 2778/0, shield 79/0, gungame 84/0 in the first run, unchanged by the later edits).
- Real build: clean, `smoke-map.bat de_dust2` logcheck OK.
Not run: `tf_test_zombie knock guns` (needs a live Zombie round); the shove rule is pure and unchanged.
