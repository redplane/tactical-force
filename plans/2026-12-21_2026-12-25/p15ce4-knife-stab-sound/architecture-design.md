# P15ce.4: The knife stab plays the swing sound: architecture design

- **Task:** P15ce.4 (`plans/2026-12-21_2026-12-25/p15ce4-knife-stab-sound/`). No `description.txt`; the requirement is the human's words.
- **Depends on:** none.
- **Branches:** fork `tf/p15ce4-knife-stab-sound` from the latest `tf-base-N`; hl `features/p15ce4-knife-stab-sound`.
- **Status: APPROVED** by the human 2026-12-22 (Q4.1 as designed). No existing test changes. Build order: 5th.
- **Author:** architect agent, 2026-12-22. Code read at fork `e7d6e1b6` (tf-base-318).

## Requirement (the human's words)

> When knife stabbing, I want to play the sound like Slash, for now, it does not play.

## Goal

Every stab is heard: the same swing (whoosh) the slash plays, at the moment the blade starts its thrust.

## Findings (code)

- The slash plays the whoosh (`d.slashSound[0..1]`, `weapons/knife/slash{1,2}_knife.wav`) on `CHAN_WEAPON` when it misses
  (`server/tf_player_melee.cpp:191-194`), and a flesh or wall sound on `CHAN_ITEM` when it hits (`ApplyMeleeDamage`, `:116-131`).
- The stab: `CPlayerBaseMelee::StartThrust` (`game_shared/weapons/tf_melee_weapon.cpp:246-265`) plays the `stab_release` animation and the
  third-person attack, **no sound**. `ProbeStab` (`:281-310`) then either hits (`tf_player_melee::Stab`, `server/tf_player_melee.cpp:241-268`, which
  plays the `stab` flesh sound or the wall sound through `ApplyMeleeDamage`) or, when the hit window passes, calls `StabMiss` (`:270-273`), which
  **only logs**. So a stab that touches nothing is silent from start to end: the reported "it does not play". A stab that hits plays only the impact.
- The `stab_release` model has no sound events (the knife model "has no events", `scripts/import-dev-assets.bat:1233` comment), so nothing plays
  from the model either.

## Decisions

| # | Decision |
|---|---|
| D4.1 | `StartThrust` plays the whoosh on the server (`#ifndef CLIENT_DLL`, like the `SetAnimation` call already there): a new `tf_player_melee::StabSwing( pl, d )` emits `PickOne( d.slashSound, 2 )` on `CHAN_WEAPON`, volume 1, `ATTN_NORM`, pitch `94 + RANDOM_LONG( 0, 15 )`: exactly the slash miss sound. Every stab plays it (hit or miss), at the thrust start (Q4.1 default). |
| D4.2 | The impact sounds of a stab hit are unchanged (`stab` flesh, `hitwall` wall, on `CHAN_ITEM`, so they never cut the whoosh on `CHAN_WEAPON`). `StabMiss` stays log-only (the whoosh was already heard). |
| D4.3 | Shared by every melee weapon (`CPlayerBaseMelee`): the knife and the test-build dev melee weapon. Humans and bots alike (bots stab through the same context). |
| D4.4 | The stab also records a kill cam shot (`tf_killcam_server::OnShot`) at the thrust like `Slash` does (`server/tf_player_melee.cpp:173`), so a stab kill has the same shot record as a slash kill. The replay plays no melee sound today (`client/tf_killcam_client.cpp:349`); that stays out of scope. |
| D4.5 | SP / MP: shared weapon code, identical. |

## Contract

```cpp
// server/tf_player_melee.h (P15ce.4)
void StabSwing( CBasePlayer *pl, const tf_melee::Def &d );	// the slash whoosh at the start of the thrust; TFMELEE stab swing p=<i> w=<code> (aiconsole)
```

## Tests to define

- `server/tf_melee_test.cpp` (test build, `tf_test_melee`): new stage `stabsound`: a stab at nothing and a stab into a bot; a sound hook counter
  (the test build already counts emitted melee sounds through the `TFMELEE` lines: add `TFMELEE stab swing` and count it) expects exactly one swing
  per stab, logged before the `stab` result line, and the hit stab also logs its impact.
- Evidence (test build, `TF_LOADOUT_DIR` scratch): SP map and a listen server with a second client: stab the air, a wall and a bot; the console
  shows one swing per stab; a short recording note from the run (the human judges the sound in game). Real-build smoke run.

## Existing tests that must change

None.

## Files to change (fork)

`game_shared/weapons/tf_melee_weapon.cpp` (`StartThrust`), `server/tf_player_melee.h`, `.cpp` (`StabSwing`, `OnShot` at the thrust),
`server/tf_melee_test.cpp`, `TACTICAL_FORCE.md` (melee section: the stab sounds).

## Decisions of the human (2026-12-22, relayed by the coordinator)

- **Q4.1** Approved as designed: the swing sound plays at every stab when the thrust starts; a hit adds its impact sound.

## Done when

The stage passes; one swing per stab in SP and MP; clean builds.
