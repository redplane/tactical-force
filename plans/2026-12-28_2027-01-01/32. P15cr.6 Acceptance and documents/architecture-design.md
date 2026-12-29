# P15cr.6: Acceptance and documents: architecture design

- **Task:** `32. P15cr.6 Acceptance and documents`, feature F15 (P15cr.6).
- **Depends on:** 27, 28, 29, 30, 31 (all merged). Fork branch `tf/p15cr6-acceptance` from the `tf-base-N` that contains all five (only when a
  fix is needed); hl branch `features/p15cr6-acceptance`. Own worktree and own dist.
- **Status: ready after 27-31.** Approved under the human's standing authorisation of 2026-12-29.
- **Author:** architect agent, 2026-12-29. No production code.

## Goal

Every P15cr item shown working together with bots (Classic, Survivor and Mix matches, Create Server, the vote, the server list, the magazine rule
in single-player and multiplayer), a clean real-build smoke, and the rules written into CLAUDE.md, the three agent wiring blocks and
`TACTICAL_FORCE.md`.

## Database / API / Environment variables

None. No new cvar (this task only documents the ones of tasks 27-31).

## Acceptance run (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`)

1. Every self-test 0 failed: `tf_zombie_selftest`, `tf_survivor_selftest`, `tf_bot_selftest`, `tf_loadout_selftest`,
   `tf_create_server_selftest`, `tf_map_vote_selftest`, `tf_handshake_selftest`, `tf_server_list_selftest`; server stages `tf_test_zombie`
   (skill, heal, regen, sprintfx), `tf_test_survivor` (all), `tf_test_loadout mags-*`, `tf_test_mapvote zombie-*`.
2. **Classic** match, 8 bots, `de_dust2_cz`: infections as before, heal cap (`TFZOMBIE heal ... cap=`), free sprint with the screen effect
   (screenshots: own view, first-person spectator).
3. **Survivor** match: pick counts, no infection, hand damage, survivors' unlimited reserve (HUD mark), the three win ways; survivor and
   zombie bots playing.
4. **Mix** match of at least 10 rounds: both kinds, the announcement each round.
5. **Create Server** row and **vote** (Play stage kind row, "Zombie (Survivor)", one-shot handoff, the map after it on the host's type);
   the **server list** label.
6. **Magazines** in single-player and multiplayer with the same profile: spare amounts, shared ammo type, bought magazines in both slots,
   the carry limit at an ammo box, a pick-up raise, bots unchanged.
7. A short clip of a Survivor round and of the sprint effect for the human's phone (`scripts\record-clip.ps1` or `scripts\make-clip.py`; kept
   in `.tools`, never committed).
8. Real-build smoke: `scripts\smoke-map.bat de_dust2_cz 40` (Zombie, `tf_zombie_type mix`) and a single-player map; `logcheck --quiet` clean.
9. `evidence.md` in this task folder lists each item with its log lines and screenshot names (screenshots stay in `.tools`).

## Documents

### TACTICAL_FORCE.md (fork)

Check that tasks 27-31 left one coherent text: "Zombie game play" gains "Zombie types: Classic, Survivor, Mix (P15cr.4, P15cr.5)",
"Survivor round (P15cr.4)", the heal cap and the free sprint in "Zombie healing" / "Zombie skill" (P15cr.1); a section "Spare and bought
magazines (P15cr.2, P15cr.3)" with the kind table (spare at spawn, cost per extra magazine), the per-player limit and the pick-up raise.

### CLAUDE.md and the three agent wiring blocks (hl: `CLAUDE.md`, `.claude/agents/architect.md`, `developer.md`, `product-owner.md`)

The same text in all four files (each file keeps its own surrounding wording; the blocks stay identical to each other).

**1. Change, inside "Hit knockback in real units" (the Zombie exception), the clause**
`... and heals (300 HP every 3 s) only while still, not attacking and unhurt for 3 s.`
**to**
`... and heals (300 HP every 3 s) only while still, not attacking and unhurt for 3 s, and only up to half of his start health (P15cr.1, human 2026-12-29: `tf_zombie_rules::HealCap`, 2500 -> 1250; above it he never heals).`

**2. Add after the "Hit knockback" bullet a new bullet:**

> - **Zombie types and the free sprint (P15cr, human 2026-12-29):** a Zombie match is **Classic** (the infection rounds), **Survivor** or **Mix** (each round Classic or Survivor at random, 50 / 50, announced during the countdown): host setting `tf_zombie_type` (`classic` default, `survivor`, `mix`; the Create Server row "Zombie type", shown only for Zombie; a dedicated server sets it in its config), a kind row (Classic, Survivor, Mix) under the Zombie tile of the vote's Game play stage (a Zombie voter with no kind counts Mix; the voted kind applies to the voted map only through the one-shot `tf_zombie_type_vote`), and the server list shows "Zombie (Survivor)" (key `sv_tf_zombie_type`). **Survivor round:** at the end of the 20 s countdown the survivors are picked by the first-zombie count (1 for 2-8 living players, 2 for 9-15, 3 for 16-29, 4 from 30; preferring last round's non-survivors); everybody else becomes a zombie in place with 2500 HP (no first-zombie bonus); a zombie's hand damages a survivor like the knife and never infects; a dead survivor or zombie waits for the next round; every survivor dead -> Zombies win (`survivors-killed`), every zombie dead or the clock out -> Survivors win; a survivor keeps his loadout (no shield), and his spare ammunition never goes down (physics key `tfsv`, `CBasePlayerGun::SetReserveAmmo`; grenades are not unlimited). **The sprint skill costs no health** (P15cr.1): 275 u/s for 10 s, 20 s cooldown; while it runs his own screen (and a first-person spectator's) widens by 15 degrees over 0.3 s with speed streaks at the edges, back over 0.5 s when it ends (clientdata `vuser2.y`, `tf_sprint_fx`); zombie bots sprint whatever their health and stop healing at the cap. Multiplayer only. Details: `game/primext/TACTICAL_FORCE.md`.

**3. Add after the "New weapon -> add a loadout catalogue row" bullet a new bullet:**

> - **New weapon -> its magazine kind (P15cr.2, P15cr.3, human 2026-12-29):** a human spawns with a fixed number of **spare** magazines for each gun of his loadout (the gun itself loaded as before), summed per ammo type, and that amount is his carry limit for the life (an ammo box or a dropped gun refills only up to it; a picked-up gun of an ammo type his loadout did not give raises that type's limit by its own spare magazines, once per weapon class): **rifle 2, marksman rifle 2, sniper rifle 2, SMG 3 (the TMP too), pistol 5, Primary shotgun 3 full tubes, the Serbu 5 full tubes**. He may buy extra magazines for his Primary and Secondary weapon with his 10 loadout points (Equipment tab, "+/-" like the grenade count): **pistol 1 point each, SMG 2, rifle 3, marksman rifle 3, sniper rifle 4, Primary shotgun 2, Serbu 1** (saved in the profile as `primaryMags` / `secondaryMags`; wire v4 only when a count is not 0). Bots keep the full reserve of the ammo type and buy nothing; single-player and multiplayer alike. Every new gun adds its row (class name, kind, magazine size) to `tf_magazines` (`game_shared/weapons/tf_magazines.cpp`); `TestMagazineTableCoversGuns` fails without it, and `TestMagazineCosts` pins every cost (a new kind needs its spare count and its cost from the human).

## Files to create / change

hl: `CLAUDE.md`, `.claude/agents/architect.md`, `.claude/agents/developer.md`, `.claude/agents/product-owner.md` (the text above),
`plans/2026-12-28_2027-01-01/32. P15cr.6 Acceptance and documents/evidence.md`, the sprint `architecture.md` P15cr status table (all done), the
gitlink when a fork fix was needed. Fork: `TACTICAL_FORCE.md` only if the five tasks left gaps; any fix found by the acceptance run (its own
`tf/p15cr6-*` PR, tagged).

## Tests to define

No new test: this task runs every test of tasks 27-31 together (above). A failure found here is fixed in a fork PR with its own test.

**Existing tests that change:** none.

## Done when

Every acceptance item is shown in `evidence.md`; the real-build smoke is clean; CLAUDE.md and the three agent blocks carry the same new text;
`TACTICAL_FORCE.md` is coherent; the hl PR is merged.
