# P15ct.6 Acceptance and documents - architecture design

- **Task:** 44, P15ct.6, feature F27 (section P15ct of `features.md`).
- **Depends on:** 39 (P15ct.1), 40 (P15ct.2), 41 (P15ct.3), 42 (P15ct.4), 43 (P15ct.5): all merged and tagged; branch from the `tf-base-N` holding all five.
- **Approved:** by the human 2026-12-29 (`hostage-rescue-p15ct/goal.md`, H81-H95). Design source: `hostage-rescue-p15ct/proposal.md` section 9.
- **Scope:** multiplayer for the bots and the hostage round; single-player and multiplayer for the armour (P15ct.2).
- **Branches:** `hl` `features/p15ct6-acceptance` (documents, evidence, gitlink); PrimeXT `tf/p15ct6-acceptance` only for `TACTICAL_FORCE.md` and any fix the acceptance run finds (a fix is a small commit with its own test; a larger problem goes back to the human as a new task).

## Goal

Show every P15ct part working together in natural bot rounds with a human client, and write the rules into `CLAUDE.md`, the three agent wiring blocks, `TACTICAL_FORCE.md` and the decisions table, so later work keeps them.

## Database changes

None.

## API changes

None.

## Environment variables

None.

## Design

### 1. Acceptance runs (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` = `<worktree>\.tools\loadout`, `run.bat` 1600x900, no mouse capture)

| Run | Map | Game play | Players | What it must show (log lines and screenshots) |
|---|---|---|---|---|
| A1 | cs_office | Default (hostage) | 5 v 5 bots (mixed difficulty, at least 2 expert) + host (spectator, then Special Force) + a second client | `TFHOSTAGE spawns swap=1 ... rebel=<source>`; Special Force at `info_player_deathmatch`, Rebels near the zone (`tf_test_hostage spawns`); `TFBOTH zone-split`, `holdzone`, `ambush`, `hunt`; `TFBOTFLANK plan objective=zone`; `TFBOTH escort`; `TFBOTREACT` per contact; at least 5 rounds |
| A2 | cs_italy | Default | as A1 | as A1 (the 108 m escort; `rebel=zone-file` expected) |
| A3 | cs_assault | Default | as A1 | as A1; the fallback zone round `info_player_start` (H29 reworded) |
| A4 | cs_siege | Default | as A1 | as A1; the CT spawn 90 m from the zone: the Rebels from sources 1-3 |
| A5 | cs_office, cs_italy, cs_assault, cs_siege | Ghost | 5 v 5 bots + host | ghosts (Rebels) start near the zone, no holder / hunter split for ghost bots, Special Force bots escort |
| A6 | de_dust2_cz | Team Deathmatch | 5 v 5 bots | the bot fire fixes in a non-hostage game play (`TFBOTREACT`, no mode / burst / budget holds); spawns unchanged |
| A7 | any map | single-player and multiplayer | host + 1 bot / NPC | `tf_test_armour hitstokill` for one gun of each class (rifle, SMG, pistol, shotgun, marksman, sniper) in SP and MP: the CS counts |

**Measured and written in the evidence (`plans/2026-12-28_2027-01-01/44. P15ct.6 Acceptance and documents/evidence.md`, small images only):**

- the time from first sighting to first shot per difficulty (median, 90th percentile; expert about 0.4 s or less) and the `why-held` counts (no `mode`, `burst` or `budget`), from the `TFBOTREACT` lines of A1-A6;
- hits to kill an armoured bot per weapon, from A7 and from the natural rounds (`TFARMOUR hit` lines, test build), against the CS count;
- per hostage map: rounds, rescues, Special Force and Rebel wins, kills per round, the spawn source, holders / hunters, leaders / escorts / flankers (no minimum rescue rate, H52);
- the `TFBOT trace-budget` lines (count) and the perception cost from P15ct.1;
- whether P15ct.2's hit-box probe showed a mismatch; if it did, the human has been told (the message quotes the probe summaries) and a follow-up task is listed in `features.md` by the product owner (this task does not fix it).
- Builds: clean x64 real (`scripts\build-game.bat`) and test (`scripts\build-game.bat x64 test`); every self-test (`tf_bot_selftest`, `tf_mode_selftest`, `tf_armour_selftest`, `tf_navmesh_selftest` with `TestNavSourcePriority`, and the others) passes; a real-build smoke run (`scripts\smoke-map.bat` on cs_office and de_dust2_cz, quiet `engine.log`, no `Host_Error`).

### 2. Documents

**`TACTICAL_FORCE.md` (PrimeXT):**

- "Hostage rescue on cs_ maps": a new subsection "Reversed spawns (P15ct.3, H81-H86)": Special Force at `info_player_deathmatch`, Rebels at `tf_hostage_spawn_point` built from `maps/<map>.hostage-spawns.cfg`, the CSDM points within 25 m (3 m up or down) of a zone, the navigation points (the source `tf_nav_source::Choose` picked), then `info_player_start`, at least 8, never in a zone or within 2 m of a hostage, a random free point per spawn; the `TFHOSTAGE spawns` line; the spawn file tool; H29 reworded (4 m round `info_player_start`); Ghost the same (H82); a map with no hostage unchanged (H81).
- "The bots in hostage rescue": the Rebel holders and hunters (P15ct.4) replacing H37 / H64 / H65 / H79 (the escort routes, `ZoneHolderCount`, the posts, the ambush, the chase, strays by hunters only); the hold-fire geometry (the aim point and cone, 0.3 s / 128 u side step); the Special Force escort (P15ct.5) replacing H68 in hostage rounds (leaders, escorts 6-12 m ahead, flankers paced and pushing at 30 m, the bomb retake keeps the group hold); H49 moot; H52 extended.
- "Armour: the Counter-Strike model and the helmet (P15bv.3)" and "Damage kinds and armour (P15cd.2)": the per-weapon CS armour ratio table with the six twins (P15ct.2, H92), reversing Q-PEN; `TestArmourPenetrationTable`.
- "Bot weapon tactics (P15cf.4)" and "Bot accuracy (P15bb.3)": no hold for a mode switch (switch only after 1 s with no enemy seen), the moving burst pause per difficulty, the shared trace budget (2000, a share per bot, the current target first, a refused trace is not a failed sight, `TFBOT trace-budget`), the guard's fire on the walk back, the hard / expert first-sight turn.
- The new-gun rule next to the other new-weapon rules: "every new gun adds its row to `tf_armour_penetration` (its CS ratio, or the nearest CS twin's, named by kind and calibre); `TestArmourPenetrationTable` fails without it".

**`CLAUDE.md` and the three agent wiring blocks** (`.claude/agents/architect.md`, `developer.md`, `product-owner.md`; the blocks stay identical to each other and in sync with `CLAUDE.md`):

- **Hostage rescue bullet:** add "(P15ct, human 2026-12-29; decisions H81-H95 in `plans/2026-12-28_2027-01-01/hostage-rescue-p15ct/proposal.md` section 10)"; **Reversed spawns** (Special Force at `info_player_deathmatch` beside the hostages, Rebels near a zone from the four sources, the spawn file `maps/<map>.hostage-spawns.cfg` committed under `content/tactical-force/maps/` and the `tf_dev_hostage_spawn_*` tool); the rescue-zone sentence changed to "4 m round an `info_player_start` point"; the **Bots** part: Rebel bots split into zone holders and hunters (replacing "every Rebel bot guards a hostage group", H37 / H64 / H65 / H78's cap / H79), the hold-fire geometry, Special Force bots escort (replacing the P15cq.10 routes to the hostages in hostage rounds; the group hold and push stays for the bomb retake), H49 moot, H52 extended.
- **Damage kinds and armour bullet:** bullets now use the per-weapon Counter-Strike armour ratio (health share = 0.5 x the ratio; the TF-only guns take their nearest CS twin: AR-10 SG550, Dragunov G3SG1, MP7 P90, Serbu M3, Colt Python Desert Eagle, Beretta M9 Elites).
- **New rule bullet** next to the other new-weapon rules: "New gun -> add its armour-penetration row (P15ct.2): `game_shared/weapons/tf_armour_penetration.cpp`, the CS ratio of the gun or of its nearest CS twin by kind and calibre; `TestArmourPenetrationTable` fails without it."
- **Bot fire rules** (in the bullet that fits, or a short new bullet "Bots fire at once (P15ct.1)"): no hold for a fire-mode switch, the moving burst pause per difficulty, the shared trace budget, every game play.
- Keep CRLF / LF as each file has it; `tf_version.h` is not touched.

**Decisions table:** a new section "10. Decisions (the human's answers, 2026-12-29)" at the end of `hostage-rescue-p15ct/proposal.md`, in the P15cq section-8 format: one row per H81-H95 (the question, the answer, what it changes), and a row list of the approved decisions it overrides (proposal section 6). `MEMORY.md` is not edited by this task (it is the human's / coordinator's).

## Tests to define

No new code tests (the tasks 39-43 own them). This task runs every self-test and stage listed in tasks 39-43 once more on the merged code (test build) and records the results; any failure is fixed in a small commit with the failing case as its test, or reported to the human.

## Files to create / change

- `hl`: `CLAUDE.md`, `.claude/agents/architect.md`, `.claude/agents/developer.md`, `.claude/agents/product-owner.md` (the wiring blocks), `plans/2026-12-28_2027-01-01/hostage-rescue-p15ct/proposal.md` (section 10), `plans/2026-12-28_2027-01-01/44. P15ct.6 Acceptance and documents/evidence.md`, `game/primext` gitlink.
- PrimeXT: `TACTICAL_FORCE.md`.

## Done when

The acceptance runs show every part together with the numbers above; clean x64 real and test builds; real-build smoke runs clean; every self-test passes (`TestNavSourcePriority` included); the documents and the decisions table are updated and the wiring blocks are identical; a hit-box mismatch (if any) is reported to the human and listed as a follow-up; PRs merged.
