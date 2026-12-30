# P15cu.9 Acceptance and documents - architecture design

- **Task:** 56, P15cu.9, feature F39 (`features.md` section P15cu).
- **Depends on:** 48-55 (all merged, the gitlink at the tag holding the last of them).
- **Scope:** single-player and multiplayer (ammo packs and the knife-on-shield sound in both; the rest multiplayer only).
- **Branches:** PrimeXT `tf/p15cu9-acceptance` (only if `TACTICAL_FORCE.md` still needs edits not made by 48-55); `hl` `features/p15cu9-acceptance`.

## Goal

Every P15cu part shown working together with bots and a human client, the rules written into `CLAUDE.md`, the three agent wiring blocks and `TACTICAL_FORCE.md`, and the final report listing every changed test.

## Database changes / API changes / Environment variables

None.

## Acceptance runs (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, run.bat 1600x900, no mouse capture; plus one real-build smoke run)

| Run | Map / mode | Shows |
|---|---|---|
| A1 | cs_office, Default, listen server + a second human client + 8 bots | the hostage HP bar for each team live (Rebel-led, Special Force-led, a take-over, a hand-over), the kill cam bar for a Rebel and a Special Force watcher, a pure spectator seeing every led bar (48, 49) |
| A2 | cs_italy, Ghost, same set-up | the same bars with a ghost escort; ghost armour, no ghost shield; Special Force with the shield, no sniper (note on spawn); the back stab; ghost bots: escort leader first, flash flank (48-53) |
| A3 | de_dust2_cz (or the de_ map of task 53), Ghost, 5 v 5 bots + host | ghost bots plant / cover, sneak, never charge a group; the `TFGHOST knife behind=` share (50-53) |
| A4 | an as_ map, Ghost | the VIP first target; the VIP's shield back in his kit; ghosts armoured; Special Force no sniper (51, 53) |
| A5 | a cs_ map without hostages, Ghost | ambush spots and hits (53) |
| A6 | main menu (SP) and pre-join | the Equipment tab with pack cards, the warning, a converted old profile; SP spawn on a de_ map with packs; MP listen with bots: AC3-AC7 of task 54 (54, 55) |
| A7 | SP and MP | the knife-on-shield sound (`TFSHIELD fx` lines and a clip with sound where the desktop can be captured) (52) |
| A8 | Default, Team Deathmatch, Free For All, Zombie (Classic, Survivor, Nemesis) short rounds | other game plays unchanged: an AWP and a shield in Default / TDM, no ghost rules, the Survivor's unlimited reserve, packs given to humans (54) |
| A9 | real build | `scripts\smoke-map.bat` on cs_office and de_dust2_cz: a clean quiet `engine.log` |

Clips for the human (`scripts\record-clip.ps1` or `scripts\make-clip.py`, kept in `.tools`, never committed): the HP bar live and in the kill cam, a ghost bot back stab, a flash flank, the pack cards.

## Documents (AC2)

- **`CLAUDE.md` and the three agent "Project wiring - hl" blocks** (`.claude/agents/product-owner.md`, `architect.md`, `developer.md`; kept identical):
  - **"New weapon -> its magazine kind (P15cr.2, P15cr.3)"** rewritten as **"New weapon -> its magazine kind and its ammo pack (P15cr.2, P15cu.7)"**: the free spare magazines at spawn stay as written; the P15cr.3 buying sentence is replaced by: the Equipment tab sells **ammo packs by calibre**, 1 point each, 12 types (.338 Lapua 10, 7.62 NATO 10, 5.56 NATO 30, 7.62x39 30, 9x19 30, .45 ACP 30, 4.6x30 30, 5.7x28 30, .357 SIG 26, .50 AE 14, .357 Magnum 12, 12-gauge 8; `tf_ammo_packs`, pinned by `TestAmmoPackTable`), a pack is an item of its own kept whatever the guns (never lost: also on fy_ / aim_ maps and for the VIP), its rounds raise the type's carry limit, a picked-up gun's ammo comes on top; profile `ammoPacks`, wire v5 (v4 extra magazines converted); **every new gun adds its row (class, kind, magazine, ammo type) to `tf_magazines` and its ammo type must have a pack row (`TestMagazineTableCoversGuns`, `TestAmmoPackCoversGuns`); a new ammo type needs its pack size from the human**.
  - **Ghost** (wherever the Ghost rules are summarised: the speed exception bullet, the damage-kinds bullet's ghost sentence, and a new short bullet "Ghost equipment and knife (P15cu.3-P15cu.6)"): ghosts never carry a shield (human or bot, any map, any give path), wear the armour of their loadout (bots: the ordinary bot armour rule); a ghost's knife does the plain knife damage, x 1.5 from the victim's rear 90 degrees (Special Force victims, Ghost match only); the Special Force of a Ghost match may carry the shield (humans; bots never) and never a sniper or marksman rifle (loadout, pick-up, give; a note once per map); ghost bots go for the mission first (VIP, plant + cover, the escort leader), attack the uncovered side from behind, never start an approach two Special Force players watch, flash-flank held positions, ambush on maps without a mission.
  - **Knife on a shield (P15cu.5):** every knife hit a shield stops or reduces (in hand or on the back) plays the shield-hit sound and sparks at the contact point, every game play, SP and MP.
  - **Hostage rescue bullet:** add "**HP bar (P15cu.1, P15cu.2, H115-H120):** while a living player leads a hostage (following him), his team (and a team-less spectator) sees a pale-yellow health bar above its head (user message `TFHostHP`, health only, never the trait; name-tag draw rules: in the packet, line of sight, 52 m, not in a scope, flash or with the HUD hidden); the personal and the final kill cam show it by the watcher's team (one byte per hostage sample)".
  - The superseded statements marked replaced: P15cf.6 (ghost shield, Armor slot cleared), P15cg.4 (no shield for Special Force in Ghost), P15cg.7 (one-hit kill), P15cj.1 (70 % ghost-bot shield and its styles), P15cr.3 (extra magazines).
- **`game/primext/TACTICAL_FORCE.md`:** each of 48-55 wrote its section; this task checks they are all there and consistent (Hostage HP bar, kill cam bar, Ghost equipment, Special Force weapons in Ghost, the ghost knife, ghost bots, ammo packs, the Equipment tab) and marks the same superseded statements; any fix goes in a small PrimeXT PR.
- **Memory note** for the coordinator (not committed): the P15cu decisions (Q1-Q24 answers) for a `zombie`-style memory entry, if the coordinator keeps one.

## Tests to define

No new code tests. The acceptance re-runs every self-test of 48-55 (`tf_hostage_selftest`, `tf_killcam_selftest`, `tf_ghost_selftest`, `tf_bot_selftest`, `tf_loadout_selftest`, `tf_shield_selftest`, `tf_nametags_selftest`) and the stages they added, plus `TestNavSourcePriority`.

### Existing tests that changed in P15cu (the final report lists them with the decision; collected from the task designs)

| Task | Test | Decision |
|---|---|---|
| 50 | `tf_ghost_selftest` `TestGhostMayCarry`, `TestFilterLoadout`, `TestShieldPickupPerTeam` (Rebel), `TestGhostShieldCount` (deleted) | Q7, Q8 |
| 50 | `tf_bot_selftest` `TestGhostShieldStyle` (deleted), `TestGhostApproach`, `TestGhostApproachGuessBlind` | Q7 |
| 50 | `tf_test_ghost` `equip`, `pickup` (Rebel), `botshield`; `tf_test_ghostrebel` `shield`, `shieldfront`, `shieldback`, `trait` (style) | Q7, Q8, Q9 |
| 51 | `tf_ghost_selftest` `TestSpecialForceMayCarry`, `TestFilterSpecialForceLoadout`, `TestShieldPickupPerTeam` (Special Force), `TestVipKitInGhost`; `tf_test_ghost` `pickup` (Special Force), `vipkit` | Q7, Q13 |
| 52 | `tf_ghost_selftest` `TestMeleeOneHit` (deleted, replaced) | Q10 |
| 53 | none expected; any `tf_test_ghostrebel` word change listed in its PR | Q11 |
| 54 | `tf_loadout_selftest` `TestMagazineCosts`, `TestMagSpareText` (deleted), `TestLoadoutMagWire`, `TestLoadoutMagCost`, `TestLoadoutMagProfile` (replaced), `TestMagazineTable` (a column added); `tf_test_loadout` `mags-bought*`, `mags-budget`, `mags-apply`, `mags-hud-bought`, `mags-hud-both` (replaced by `packs-*`) | Q16-Q22 |
| 55 | the `tf_dev_loadoutmenu mags` driver action (replaced by `packs`) | Q19, Q24 |

## Files to create / change

- `hl`: `CLAUDE.md`, `.claude/agents/product-owner.md`, `.claude/agents/architect.md`, `.claude/agents/developer.md` (identical wiring blocks), this folder's `evidence.md` with the evidence folder of every task, small images; the gitlink if a `TACTICAL_FORCE.md` fix was needed.
- PrimeXT (only if needed): `TACTICAL_FORCE.md`.

## Done when

A1-A9 shown, the documents updated and in sync, the final report lists the changed tests and every evidence folder, the PR merged.

## Status

**Ready** once 48-55 are merged.
