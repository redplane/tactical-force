# P15cv.6 Acceptance and documents - architecture design

- **Task:** 64, P15cv.6, feature F45. Decisions H121-H133 (`hostage-rescue-p15cv/goal.md`, approved 2026-12-31).
- **Depends on:** 59-63, all merged, the `game/primext` gitlink at the tag holding the last of them.
- **Scope:** multiplayer hostage rounds (Default and Ghost on cs_ maps); single-player only for "unchanged" (no hostages, H3).
- **Branches:** `hl` `features/p15cv6-acceptance`; PrimeXT `tf/p15cv6-acceptance` only if `TACTICAL_FORCE.md` still needs an edit the tasks did not make.

## Goal

F40-F44 shown working together in short runs, one real-build smoke run on the merged source, and the hostage rules rewritten in every document.

## Database changes / API changes / Environment variables

None.

## Acceptance runs (short: the human said "Go faster")

Test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` set to `<worktree>\.tools\loadout` (a scratch profile with a frag for each team), `run.bat` 1600x900, no mouse capture; 5 v 5 bots plus one human client (a second client of the listen server), the human client on Special Force for the first half of the rounds and on Rebel for the rest; about 3 rounds per map, **no repeat batches, no stage re-runs** (the stages were run in 59-63).

| Run | Map / game play | Shows (AC1) |
|---|---|---|
| A1 | cs_office, Default | the `TFHOSTAGE spawns swap=` line and the per-spawn Rebel band lines; the human Rebel's Use refused (`result=ignored`); his frag cleared at spawn and a dropped SF frag refused; the SF human keeps his frag; an SF bot `TFBOTH holdfrag`; round ends by count with the end text from both sides; counters and the hostage kill-feed row only on the SF side (per-client send log, screenshots); hostage markers on the SF minimap only, zones on both |
| A2 | cs_italy, Default | the same, with the other swap case if the map differs (else the second evidence of swap=1); a Rebel hunter's `hunt-lastknown` line; a holder shot at an Escaping-alone hostage if it happens |
| A3 | cs_office or cs_italy, Ghost | ghosts in the band, no ghost frag (flashbang kept), ghost bots hunting hostages with the sneak, no hostage on a ghost's minimap, no counters for a ghost |

Per run the developer collects: the `TFHOSTAGE`, `TFBOTH`, `TFRADARHOSTAGE` (no `leak`) and per-client `TFHostage` / `TFHostHP` send lines, the round results (`WhyName`) and hostages killed by Rebel bots, and 4-6 screenshots per map (both minimaps, the counters from SF, a Rebel HUD with none, an end text). One clip for the human's phone (`scripts\record-clip.ps1`, else `scripts\make-clip.py`; in `.tools`, never committed): a round from the SF minimap with the zones and the hostage markers.

**Real-build smoke (AC2):** one run on the final merged source, `scripts\build-game.bat x64`, `scripts\smoke-map.bat` on cs_office (multiplayer, bots): `logcheck --quiet` clean.

## Documents (AC3)

- **`CLAUDE.md` and the three agent "Project wiring - hl" blocks** (`.claude/agents/product-owner.md`, `architect.md`, `developer.md`; kept identical): the **Hostage rescue** bullet is rewritten for H121-H133 (title "P15cm, P15cq, P15ct and P15cv"; decisions H121-H133 in `plans/2026-12-28_2027-01-01/hostage-rescue-p15cv/goal.md`, the later decision wins), each replaced statement marked "REPLACED by P15cv.x":
  - **Spawns (P15cv.1, H121, H122; replaces P15ct.3's always-swapped spawns):** Special Force keep `info_player_start` unless the average route to the nearest hostage is over 60 m or missing (once per map, `TFHOSTAGE spawns swap=0|1 why= route=`); Rebels in the band 15-40 m of route from a zone, outside every zone, >= 30 m (route and line) from and unseen by the SF spawns in use, >= 20 m from every hostage, relaxed SF distance 20 m then band 10-60 m, never inside a zone; file v2, hand files never overwritten.
  - **Control (P15cv.2, H125; replaces P15cq.3 Rebel control, H75-H77, H103 Rebel part, P15cq.5 going home):** states Held, Led by Special Force, Lost, Escaping alone, Rescued, Dead; a Rebel's Use does nothing; a Lost hostage takes cover by trait and waits for Special Force; the zone run stays.
  - **No punishments, no memory (C2, H126; replaces P15cq.4 H58 H59 H62 and H30-H33).**
  - **Weapons (H131, H133; replaces H54's Rebel frag and H55):** Rebels no grenade in a hostage round (ghosts keep the flashbang), no frag pick-up; Special Force may carry the frag (loadout and pick-up); an SF bot never throws a frag whose blast would reach a hostage.
  - **Round result (P15cv.3, C2, H123, H124, H129, H132; replaces H25-H27, H60, H61):** target ceil(N / 2) of the hostages at round start; Rebels at killed >= target (any death), SF at rescued >= target (a zone run counts) or every Rebel dead; every SF dead or the clock -> Rebels; first target event wins; frags Rebel +1, SF -1, world 0, rescue +1; counters (with the target) and the hostage kill-feed row only to Special Force and team-less spectators; the three end texts.
  - **Minimap (P15cv.4, H128; replaces P15cq.7 H75):** SF (alive, dead, spectating) and team-less spectators see every living hostage through walls (a human-named anti-wallhack exception, positions only, `TFRADARHOSTAGE` with no `leak`); Rebels never; every player sees the rescue zones (green outline, real shape).
  - **HP bar (H130):** only for Special Force-led hostages, to Special Force and team-less spectators; Rebels never.
  - **Rebel bots (P15cv.5, H127; replaces P15ct.4's ambush / chase, `RebelProtects`, H63 Rebel half, H78 `HunterPick`, the P15cu.6b ghost cs_ mission):** holders / hunters by the same counts (ghosts too); hunters go for the hostage groups by start position, then by sight or sound only; any seen hostage is shot (self-defence against SF first); holders shoot hostages in sight within their leash; no hold fire for hostages; with none left, hunt Special Force.
  - The Ghost bullet's cs_ sentence ("cs_ the Special Force player who leads hostages ... never a hostage Special Force does not lead") is marked replaced by P15cv.5.
- **`game/primext/TACTICAL_FORCE.md` "Hostage rescue on cs_ maps":** each task 59-63 updated its part; this task checks the section is complete and consistent with the bullet above and fixes any gap in a small PrimeXT PR (then bumps the gitlink).
- **Decisions table:** `plans/2026-12-28_2027-01-01/hostage-rescue-p15cv/goal.md` gets a "Decisions H121-H133" table (id, rule, replaces); the earlier tables (`hostage-rescue/proposal.md` section 8, `hostage-rescue-p15cq/proposal.md` section 8, `hostage-rescue-p15ct/proposal.md` section 10) get a "replaced by H1xx (P15cv)" note on each replaced row.
- **`features.md`:** section P15cv rows 59-64 marked done with the merge dates.
- **Memory note (main session, not the developer):** the hostage-rescue memory entry gets a P15cv line.

## Tests to define

None new. **AC4:** the final report lists every changed existing test with its decision, taken from the designs of 59-63:
- 59 (H121, H122): `TestHostageSpawnSources`, `TestHostageSpawnGenerate`, `TestSpawnClassFor`, stage `spawns`.
- 60 (H125, H126, H130, H131, H133, C2): `TestHostageControl`, `TestDecideCall`, `TestDecideCallTaken`, `TestHostageBan`, `TestHostageHpLed`, `TestObeyChance`, `TestBotGrenadeCountsHostage`, the LedByRebel cases of `TestDecideHostageTask` / `TestHostageExperience` / `TestHostageSkip`; removed `TestHostageMemory`, `TestHostageKeys`, `TestObeyDrop`, `TestRolls`, `TestPunishmentsFor`, `TestPenaltyLoadout`, `TestGoesHome` (and `TestBackAwaySpread` if removed), the memory / penalty / Rebel-lead stages.
- 61 (C2, H123, H124, H129): `TestDecideHostage`, `TestHostageMsg`, `TestHostageEndText`, `TestShowsHostageCounts`, `TestHostageKiller`, `TestRoundDecide` (if it enumerates reasons).
- 62 (H128): `TestHostageShownTo`.
- 63 (H127): `TestHostageLineOfFire`, `TestHostageLineAimPoint`, `TestGhostHostageHunt`; removed `TestAmbushIndex` and the `HunterPick` / `RebelProtects` / `HunterRoute` / `HunterPhaseFor` cases, the Rebel guard / stray / ambush stages.

The report also gives the evidence folder of each task (`plans/2026-12-28_2027-01-01/<task folder>/evidence/`) and this task's.

## Files to create / change

- `hl`: `CLAUDE.md`, `.claude/agents/product-owner.md`, `.claude/agents/architect.md`, `.claude/agents/developer.md`, `plans/2026-12-28_2027-01-01/features.md`, `hostage-rescue-p15cv/goal.md` (decisions table), the three earlier hostage proposals (replaced notes), this task's `evidence.md` and `evidence/`, the gitlink if a PrimeXT doc fix was needed.
- PrimeXT (only if needed): `TACTICAL_FORCE.md`.

## Done when

A1-A3 and the smoke run are recorded in `evidence.md`, the documents are updated and the three wiring blocks are identical to the `CLAUDE.md` conventions they mirror, PR merged.
