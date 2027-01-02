# Architecture design - 115. P15dg.4 Acceptance and documents

- **Task:** 115, P15dg.4. Source: `../weapon-accuracy-p15dg/requirement.md`.
- **Depends on:** 114 (and so on P15df having merged); not on 116, whose rule it documents too.
- **Repos:** hl `features/p15dg4-accuracy-docs` (`CLAUDE.md`, `.claude/agents/architect.md`, `.claude/agents/developer.md`, plans); PrimeXT
  `tf/p15dg4-accuracy-docs` for `TACTICAL_FORCE.md`; gitlink bump. CLAUDE.md's "Tactical Force version" bullet says **1.2.0** for both (raised by the
  human for P15dg, 2027-01-02; applied in 113).

## Goal

The whole model is shown working in single-player and multiplayer with bots, and the project rules state the new accuracy convention.

## Design

### 1. `CLAUDE.md` and the agent wiring blocks

The bullet **"Sustained-fire accuracy (every weapon, always)"** is replaced, in `CLAUDE.md` and identically in the wiring blocks of
`.claude/agents/architect.md` and `.claude/agents/developer.md` (and `product-owner.md` if its block carries it), by:

> **Weapon accuracy (every gun, always; P15dg, human 2027-01-02):** a gun has **one accuracy percentage per instance** and no other accuracy
> model (the Counter-Strike per-kind formulas and the sustained term are gone). Four properties per gun type: **max accuracy, min accuracy,
> drop per shot (points) and restore time (seconds per point, per gun: handguns 0.10 or 0.12, every other gun 0.15)**, set in its constructor (`SetAccuracy`, constants
> `<W>_MAX_ACCURACY`, `<W>_MIN_ACCURACY`, `<W>_ACCURACY_DROP`, `<W>_ACCURACY_RESTORE_TIME` in the weapon header) and a row in
> `tf_accuracy::AccuracyFor` (`TestWeaponAccuracyCoversGuns` fails without it); the human names the values of every new gun. spread = 0.25 x
> ( 1 - accuracy ). A shot fires at the current accuracy minus the movement penalty (walking -5, running -20, in the air -40, never below 0),
> then drops by drop x ( 1 - optic drop cut ), floored at min; once per shot (a shotgun pull is one shot; every round of a burst counts, the
> FAMAS 4 per Burst round). Restore only when the next shot is ready (after the gun's cycle or bolt): standing still +1 % per restore time up to
> max - 5; crouched and idle (still, not firing) for 1 s at 0.8 x that time up to max; moving or in the air pauses it. Optics add to max only while
> zoomed (ACOG +10 / drop cut 20 %, 8x +15 / 30 %, 16x +20 / 40 %, max capped at 100). Shotguns keep a fixed pellet cone; the accuracy turns the
> whole pattern (aim error). The value survives deploy, holster and reload; a newly obtained gun starts rested. Every gun loses accuracy under
> sustained fire (drop > 0, min < max). Players, bots and single-player NPCs use the same table (the NPC AWP profile of P15dd.3 is gone). Details: `game/primext/TACTICAL_FORCE.md`
> "Weapon accuracy (P15dg)".

Also in `CLAUDE.md` and the wiring blocks:
- The attachment bullet **"New gun -> its attachment row (P15db)"**: "A new attachment adds its item row (...), its own zoom row in
  `tf_scope::kItemScopes` when it zooms, **with its accuracy bonus and drop cut named by the human** (P15dg) ...".
- The **AWP** sentence of the P15db bullet ("its accuracy, standing and settled, is 75 % unzoomed and 85 % zoomed (spread 0.0625 / 0.0375)") and
  the P15de bullet's "The bolt actions ... pick the accuracy tier by the zoom with either optic" are replaced by "its accuracy follows the P15dg
  table (98 / 55 / 10; an optic adds its bonus while zoomed)"; the zoom drop and resume after a bolt-action shot stay.
- `c4.h`-style "exempt" wording (melee, shield, grenades "exempt from the sustained-accuracy ... rules") becomes "have no accuracy row".

### 2. `game/primext/TACTICAL_FORCE.md`

The section "Sustained-fire accuracy (P12u)" is replaced by "Weapon accuracy (P15dg)": the rule of task 112 section 1 (cap, deficit, floor,
penalty, drop, restore, ready), the table, the optics, the shotgun aim error, the network fields, the logs (`TFSPREAD`, `TFNPC shot`), the
self-tests; the AWP / Scout / AR-10 / Dragunov / Colt Python / per-pistol accuracy paragraphs lose their Part A text (a pointer to the new
section); the NPC paragraphs (~895, ~911, ~961) say "the weapon's accuracy rule" instead of "the sustained-fire rule".

### 3. Memory note (coordinator, not the developer)

The auto-memory note "Sniper accuracy never preserved" (default drop 1 %, min 70 %, restore 1.5 s; AR-10 5 %) is out of date; the coordinator
updates it to the P15dg rule.

## Database changes / API changes / Environment variables

None.

## Tests to define

No new test. The acceptance run executes every self-test of the game (`tf_accuracy_selftest`, `tf_scope_selftest`, `tf_trigger_selftest`,
`tf_crosshair_selftest`, `tf_npc_selftest`, `tf_weapons_selftest`, `tf_melee_selftest`, `tf_bot_selftest`, `tf_loadout_selftest`) and they
pass. No existing test changes in this task.

## Evidence (short; test build, own dist, `TF_LOADOUT_DIR` scratch)

- **Single-player:** one map; a pistol, an SMG, the M4A1 + ACOG, the AWP bare and + 8x, the AR-10 + 16x (FOV 40 and 20), the FAMAS Burst and the
  M3: `TFSPREAD` lines (client and server equal) for standing, crouched idle, walking, running, jumping and zoomed shots; an NPC firing.
  Screenshots: the crosshair rested standing, running, and after a spray; the M3 crosshair standing and running.
- **Multiplayer:** a listen server with 4 bots on a de_ map for about 3 rounds (the "go faster" rule); a second client with `cl_lw 0`; the
  bots' `TFBOT burst ... accuracy=` lines; no `Host_Error`, no prediction warnings (`TFSPREAD` client / server agree on the host).
- **Real build:** `scripts\smoke-map.bat` on one map (quiet `engine.log`).

## Files to create/change

- `CLAUDE.md`, `.claude/agents/architect.md`, `.claude/agents/developer.md` (and `product-owner.md` if its block has the bullet)
- `game/primext/TACTICAL_FORCE.md` (PrimeXT)
- `plans/2026-12-28_2027-01-01/architecture.md` (the P15dg summary is already added by the architect; updated only if the implementation
  differed)

## Contract

None (documents and evidence).

## Done when

The documents say the new rule and nothing states the old one as current; the wiring blocks are identical; the acceptance evidence is in the
PR; every self-test passes; both builds are clean; PRs merged.
