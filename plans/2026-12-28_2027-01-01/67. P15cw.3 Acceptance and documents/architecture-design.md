# 67. P15cw.3 Acceptance and documents: architecture design

**Status: READY (approved 2027-01-01); runs after 65, 66 and 68 are merged (no code of its own).**

## Task

- Folder `67. P15cw.3 Acceptance and documents`, feature P15cw.3. **Depends on:** 65, 66, 68.

## Goal

Show the three changes (65, 66, 68) working together in a Zombie match and write the new numbers into the documents.

## Database, API, environment variables

None.

## Files to change

- `CLAUDE.md` and the three agent files under `.claude/agents/` (identical wiring blocks): the Zombie exception of "Hit knockback in real
  units" (the P15cw.1 numbers, the per-kind table, the nemesis 80 %, the human's words), the "magazine kind and its ammo pack" bullet (the Zombie spare amounts by ammo type: 5.56 NATO, 7.62x39, 7.62 NATO 90, 9x19 120, 12-gauge 56) and a line for the infection drop (P15cw.4, replaces Z15).
- `game/primext/TACTICAL_FORCE.md` (fork PR): the Shove / Stagger lines of the Zombie section, the nemesis "Hits on him" line, the
  magazines section, the Classic zombie section (Z15 replaced by the drop).
- `plans/2026-12-28_2027-01-01/architecture.md` P15cw section: task status, the human's answers.

## Tests / evidence

One Zombie match on a de_ map with bots and a second human client (Mix or Classic then Nemesis, about 3 rounds, short per the "go faster" rule):
`TFZOMBIE shove` lines with the new pushes, the 0.3125 s stagger (`TFZOMBIE stagger on/off`), `TFZOMBIE shove ... gun=shotgun` above the rifle push, `TFMAG` spawn lines with 90 / 120 / 56, `TFZOMBIE infect-drop` and a human picking a box up; one
real-build smoke (`scripts\smoke-map.bat`, `logcheck --quiet`).

## Done when

Evidence in `67. .../evidence/`, documents merged, `hl` PR merged.
