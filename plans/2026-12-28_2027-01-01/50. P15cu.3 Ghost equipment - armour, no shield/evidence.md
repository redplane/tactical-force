# P15cu.3 Ghost equipment - armour, no shield - evidence

Own worktree `D:\big-projects\hl-p15cu3` (branch `features/p15cu3-ghost-armour`), fork branch `tf/p15cu3-ghost-armour` from `tf-base-451`, master merged in twice (task 54's `tf-base-452` .. `tf-base-454`, no conflict), own `dist\x64`, scratch `TF_LOADOUT_DIR` per run (`lo-a` shield + Kevlar + Helmet + 1 flashbang, `lo-b` shield + Kevlar + flashbang, `lo-c` shield + flashbang, no armour; copies in `evidence/profile-*.json`), `TF_NO_MOUSE=1`, `TF_EXPECT_KIND=test`, 1600x900. The human's checkout and `dist\x64` were not touched. Config `evidence/ev.cfg` (`ARMOUR` replaced by the wanted armour of the profile), filtered logs `evidence/<run>-extract.log`.

Runs (Ghost match, `+tf_mode ghost`, 7 bots in fill mode, one human Rebel = the host, round 2): `a_de` de_dust2_cz and `a_as` as_oilrig and `a_cs` cs_italy_cz with profile A; `b_de` profile B; `c_de` profile C.

## Results per acceptance criterion

| AC | What was shown | Result |
|----|----------------|--------|
| AC1 no shield, human | profile with `ballisticshield`: `TFGHOST equip player=1 kept=weapon_knife,weapon_flashbang,item_assaultsuit removed=weapon_ballisticshield armour=kevlar-helmet`; `tf_test_ghost equip 1 <armour>`: no gun, no frag, knife, **shield=0**, flashbang x1 (the C4 stays on de_ when a carrier) on de_, cs_ and as_ | pass on all three maps |
| AC2 no shield, pick-up | `tf_test_ghost pickup 1` (13 / 13 on de_ and cs_, 11 / 11 on as_): a Rebel touching a dropped shield, an armoury shield (item 19) and a weaponbox with a shield keeps nothing; `give weapon_ballisticshield` and `tf_test_give 1 weapon_ballisticshield` give nothing (`TFGIVE ... action=Give`, then `TFGHOST pickup refused player=1 weapon=weapon_ballisticshield`); the other test-give bans keep their bypass (the M61 is still given on de_ / cs_) | pass |
| AC3 no shield, bots | `tf_test_ghost botshield` right after the round start and again after a mid-round `tf_bot_add t normal`: 0 of 3 (de_, cs_, as_) Rebel bots carry a shield; no `TFGHOST bot-shield` line and no `style=` in any `TFBOT ghost-*` line exist any more; the bots carry exactly 1 flashbang (de_, as_; on the cs_ hostage round the hostage rule clears it, as before); the concussion immunity checks of `tf_ghost_selftest` pass | pass |
| AC4 armour, human | profile A: `armour=kevlar-helmet` (armour 100, `m_iTfArmorKind` 2); profile B: `armour=kevlar` (100, kind 1); profile C: `armour=none` (0). `tf_test_ghost equip 1 <kind>` asserts it | pass on de_ (A, B, C), cs_ and as_ (A) |
| AC5 armour, bots | `TFBOT armor slot=3 difficulty=normal kind=kevlar-helmet armour=100 why=round ghost=1` and `TFGHOST bot-equip slot=3 flash=1 armour=kevlar-helmet trait=defensive why=round`; `tf_test_ghost armour 40` (40 real `OnBotSpawn` calls of a normal ghost bot): armoured 28/40 (70 %), 31/40 (77 %), 25/40 (62 %), 30/40 (75 %), 29/40 (73 %) over the five runs, all inside 50-90 %, both kinds rolled, no shield; the mid-round added bot got the rule too (`TFBOT armor slot=8 ... ghost=1`, `bot-equip slot=8`) | pass |
| AC6 armour works | `tf_test_ghost damage 1` on the armoured human ghost (armour 100), same hits with the armour off as reference: bullet 20 -> 10.0 lost (unarmoured 20.0, armour 95 left); knife 50 -> 45.0 lost (90 %, armour 97.5); blast 50 -> 49.0 lost (98 %, armour 99.5); concussion 15 -> 0 lost, armour untouched (immune); `tf_test_ghost speed` 18 / 18 and `view` 22 / 22 with the armoured human and armoured bots: armoured human ghost `maxspeed 250.00 expected 250.00` (weapon 38 = knife, penalty 0.0), `tfgh="1"`, armoured bots 250.00, opacity (13 / 26 amounts) and footstep rules are identical to the unarmoured profile C run (profile C gives the same 18 / 18 and 22 / 22: no rule reads armour) | pass |
| AC7 unchanged | Special Force: `tf_test_ghost equip` rows for the Special Force bots (guns, flashbang, frag, **no shield** - still banned until task 51), `tf_vip_selftest` 72 / 0, other game plays untouched (no code path outside a Ghost match changed; every ghost function is guarded by `MatchOn` / `IsGhostTeam`) | pass |

Edge cases: as_oilrig (a_as): no shield anyway, armour kept (`armour=kevlar-helmet`); a ghost whose loadout is a shield plus armour: spawns with knife, flashbang and armour; a bot added mid-round: rule applied.

## Self-tests (test build, startup of each run)

`tf_ghost_selftest` 120 / 0, `tf_bot_selftest` 2227 / 0, `tf_loadout_selftest` 448 / 0 (after the merge of task 54, `tf-base-454`), `tf_vip_selftest` 72 / 0 in every run. Run 1 of the first evidence session printed `tf_loadout_selftest: 418 passed, 1 failed` (the shotgun magazine row `P15cr.2 magazines`, a client-side value read before the weapon classes were up); every later run, with the same code, shows 0 failed (not touched by this task).

## Existing tests changed (direct consequences of Q7 / Q8 / Q9; approved by the human)

`tf_ghost_selftest`: `TestGhostMayCarry`, `TestFilterLoadout`, `TestShieldPickupPerTeam` (Rebel half) changed, `TestGhostShieldCount` deleted. `tf_bot_selftest`: `TestGhostApproach`, `TestGhostApproachGuessBlind` changed; `TestGhostShieldStyle` deleted, its two `TraitName` / `ZombieTraitName` checks kept as `TestGhostTraitName`. `tf_test_ghost`: `equip`, `pickup`, `botshield` changed (new `armour [n]` and `damage`). `tf_test_ghostrebel`: stage `shield` and the checks `shieldfront`, `shieldback` removed, `trait` lost its `style=` part. No other existing test was touched; none failed.

## Real build

`scripts\build-game.bat x64` clean (kind `game`). Single-player `scripts\smoke-map.bat de_dust2_cz 45`: `logcheck: engine log OK (0 warnings)`. Multiplayer Ghost (`+tf_mode ghost`, 7 bots, de_dust2_cz, 72 s, quiet engine.log, `logcheck engine --quiet`): OK, no `Host_Error`, no crash.

## Screenshots

`shot-de-ghost-hud-armour-100.jpg`, `shot-as-ghost-hud-armour-100.jpg`, `shot-cs-ghost-hud-armour-100.jpg`: the human ghost's HUD after spawning with the shield + Kevlar + Helmet profile: armour 100, health 100 (no shield in hand: the knife).
