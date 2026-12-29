# P15cs.6: Acceptance and documents: architecture design

- **Task:** `38. P15cs.6 Acceptance and documents`, feature F21 (P15cs.6).
- **Depends on:** 33, 34, 35, 36, 37 (all merged). Fork branch `tf/p15cs6-acceptance` from the `tf-base-N` that contains all five (only when a
  fix is needed); hl branch `features/p15cs6-acceptance`. Own worktree and own dist.
- **Status: ready after 33-37.** Approved under the human's standing authorisation of 2026-12-29.
- **Author:** architect agent, 2026-12-29. No production code.

## Goal

Every P15cs item shown working together with bots and at least one human client (Nemesis matches with 1 and 2 nemeses, a Mix match rolling all
three kinds, Create Server, the vote, the server list), Classic and Survivor unchanged, a clean real-build smoke, and the rules written into
CLAUDE.md, the three agent wiring blocks and `TACTICAL_FORCE.md`.

## Database / API / Environment variables

None. No new cvar.

## Acceptance run (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`)

1. Every self-test 0 failed: `tf_nemesis_selftest`, `tf_zombie_selftest`, `tf_survivor_selftest`, `tf_bot_selftest`, `minimap_selftest`,
   `tf_create_server_selftest`, `tf_map_vote_selftest`, `tf_handshake_selftest`, `tf_server_list_selftest`; server stages `tf_test_nemesis`
   (all, tasks 33-35), `tf_test_botzombie nemesis-*`, `tf_test_mapvote zombie-*`, and the P15cr stages `tf_test_survivor` (all),
   `tf_test_zombie` (skill, heal, regen, sprintfx) as the no-regression check.
2. **Nemesis, 1 nemesis** (the host human + 5 bots, `de_dust2_cz`): the countdown text, the pick texts, 10000 HP on the HUD (5 digits), the
   heal to 7500 and no further, the double-damage hand (two slashes kill), half shove with no stagger, a killed human spectating, the three win
   ways; the host as the nemesis: the sprint's higher jump (side screenshots) and his minimap with every human; the host as a human: his
   minimap without the humans' nemesis view, his normal magazines and carry limit.
3. **Nemesis, 2 nemeses** (11 bots + the host, a map with a waypoint file): both sides win rounds (the round-end table of 36's evidence).
4. **Mix** of at least 12 rounds: Classic, Survivor and Nemesis each occur, the announcement under the countdown each round.
5. **Create Server** row, the **vote** (4 kind tiles, "Zombie (Nemesis)", the one-shot handoff and the map after it on the host's type), the
   **server list** label, with a second client.
6. **Classic** and **Survivor** rounds as before (infections; survivors with the unlimited reserve).
7. **Anti-wallhack:** the `TFRADARNEMESIS` lines only for living nemesis receivers, no `leak` line in any run; a human behind a wall not sent as
   a model to the nemesis client.
8. A short clip of a Nemesis round (the nemesis's leap and his minimap) for the human's phone (`scripts\record-clip.ps1` or
   `scripts\make-clip.py`; kept in `.tools`, never committed).
9. Real-build smoke: `scripts\smoke-map.bat de_dust2_cz 40` (Zombie, `tf_zombie_type nemesis`, then `mix`) and a single-player map;
   `logcheck --quiet` clean.
10. `evidence.md` in this task folder lists each item with its log lines and screenshot names (screenshots stay in `.tools`).

## Documents

### TACTICAL_FORCE.md (fork)

Check that tasks 33-37 left one coherent text: "Zombie game play" -> "Zombie types: Classic, Survivor, Nemesis, Mix (thirds)"; a "Nemesis round
(P15cs.1)" section with the class row (10000 HP, heal to 75 %, the double hand, half shove and no stagger, speeds and sprint), "Gravity during the
sprint (P15cs.2)" (the physics key `tfzm` `2s`, the shared movement factor, no engine change), "The nemesis minimap (P15cs.3)" (the named
exception, the audience, the audit log), "Nemesis bots (P15cs.4)", the Create Server / vote / list paragraph (P15cs.5); the minimap /
anti-wallhack section names the exception.

### CLAUDE.md and the three agent wiring blocks (hl: `CLAUDE.md`, `.claude/agents/architect.md`, `developer.md`, `product-owner.md`)

The same text in all four files (each file keeps its own surrounding wording; the blocks stay identical to each other).

**1. In the "Zombie types and the free sprint (P15cr, ...)" bullet, change the first sentence**
`a Zombie match is **Classic** (the infection rounds), **Survivor** or **Mix** (each round Classic or Survivor at random, 50 / 50, announced during the countdown): host setting `tf_zombie_type` (`classic` default, `survivor`, `mix`; ...), a kind row (Classic, Survivor, Mix) under the Zombie tile ...`
**to**
`a Zombie match is **Classic** (the infection rounds), **Survivor**, **Nemesis** (P15cs) or **Mix** (each round Classic, Survivor or Nemesis at random, one third each, announced during the countdown): host setting `tf_zombie_type` (`classic` default, `survivor`, `nemesis`, `mix`; ...), a kind row (Classic, Survivor, Nemesis, Mix) under the Zombie tile ...`
and "the server list shows "Zombie (Survivor)"" -> "the server list shows "Zombie (Survivor)" / "Zombie (Nemesis)"".

**2. Add after that bullet a new bullet:**

> - **Nemesis round (P15cs, human 2026-12-29):** at the end of the 20 s countdown the nemeses are picked by the first-zombie count (1 for 2-8 living players, 2 for 9-15, 3 for 16-29, 4 from 30; preferring last round's non-nemeses) and become super zombies in place; everybody else stays human (no ordinary zombies), with his own loadout (no shield) and the normal spare and bought magazines (no unlimited reserve). A nemesis is a zombie class row (`tf_zombie_class::ClassId::Nemesis`): **10000 HP** fixed (clientdata `health` 15 bits in `game_dir/delta.lst`, the HUD shows 5 digits only for him), no armour, heals 300 HP every 3 s while still, not attacking and unhurt for 3 s **up to 75 %** (7500, `heal.capPercent`), blinks red for humans below 20 %, the Classic zombie's speeds, model, hand and sounds and the free sprint; **while his sprint runs he falls with 0.8 x the server gravity** and only then (physics key `tfzm` `2s`, read by the shared player movement on the server and in the client prediction; never `pev->gravity`, no engine change); his hand never infects and does **double knife damage** (slash 70, stab up to 160; armour takes 10 % of melee); a human's hit shoves him at **half** the zombie shove with **no stagger**; a killed human or nemesis waits for the next round; every human dead -> Zombies win (`humans-killed`), every nemesis dead or the clock out -> Humans win. **The nemesis minimap is a human-named exception to the anti-wallhack radar rule:** a living nemesis (only) is sent every living human's radar position (a live red marker at the radar rate, whatever the walls); no model is ever sent that the culling holds back, no other client is sent anything new, and the server logs `TFRADARNEMESIS` (a `leak` line must never appear). Nemesis bots go for the nearest reachable human, sprint whenever they can and heal to 75 %. Multiplayer only. Details: `game/primext/TACTICAL_FORCE.md`.

**3. In the "Hit knockback in real units" bullet (the Zombie exception), append to its last sentence:**
`A nemesis (P15cs) is shoved at half that strength and never staggered.`

## Files to create / change

hl: `CLAUDE.md`, `.claude/agents/architect.md`, `.claude/agents/developer.md`, `.claude/agents/product-owner.md` (the text above),
`plans/2026-12-28_2027-01-01/38. P15cs.6 Acceptance and documents/evidence.md`, the sprint `architecture.md` P15cs status table (all done), the
gitlink when a fork fix was needed. Fork: `TACTICAL_FORCE.md` only if the five tasks left gaps; any fix found by the acceptance run (its own
`tf/p15cs6-*` PR, tagged). The memory file of the human (`zombie-nemesis-decisions.md`) is written by the coordinator, not by this task.

## Tests to define

No new test: this task runs every test of tasks 33-37 together (above). A failure found here is fixed in a fork PR with its own test.

**Existing tests that change:** none.

## Done when

Every acceptance item is shown in `evidence.md`; the real-build smoke is clean; CLAUDE.md and the three agent blocks carry the same new text;
`TACTICAL_FORCE.md` is coherent; the hl PR is merged.
