# P15cp.4: Stronger knockback on zombies: architecture design

- **Task:** `13. P15cp.4 Stronger knockback on zombies` (the human's item 4, 2026-12-28).
- **Depends on:** none. Fork `tf/p15cp4-zombie-knockback` from `tf-base-416`; hl `features/p15cp4-zombie-knockback`.
- **Status: ready. Approved by the human 2026-12-28** (Q4.1 = option A: "1. A"; the existing test changes below: "About the rest, I approve").
- **Author:** architect agent, 2026-12-28. Code read at fork `ad1cd0b1` (`tf-base-416`). No production code.

## Goal

A human's bullet, knife or explosion pushes a zombie back noticeably harder than today, with the numbers of option A.

## What exists (P15ci.8, `game_shared/tf_knockback.{h,cpp}`, `server/tf_zombie_server.cpp` `Shove`)

| constant | before | after (option A, approved) |
|---|---|---|
| `kZombieHitMaxMps` / `kZombieHitFullDamage` | 3.0 m/s (118.1 u/s) at 40 damage | **4.5 m/s (177.2 u/s) at 30 damage** |
| `kZombieBlastMaxMps` / `kZombieBlastFullDamage` | 4.0 m/s (157.5 u/s) at 100 damage | **6.0 m/s (236.2 u/s) at 100 damage** |
| `kZombieMinShare` | 0.25 | 0.25 (unchanged) |
| `kZombieShoveInterval` | 1.0 s | **0.75 s** |
| `kZombieStaggerSeconds` / `kZombieStaggerFactor` | 0.15 s at 1/5 of his run | **0.25 s** at 1/5 (factor unchanged) |

**Why it felt weak (analysis):** the shove sets his speed away from the shooter, but a running bot accelerates back at once (`sv_accelerate`
10, ground friction 4), so the push alone moves him back only about 0.2 m; most of the effect is the stagger. Estimate for one shooter hitting
every interval on flat ground, a zombie running 250 u/s (6.35 m/s): before about 1.2 m lost per second (19 % of his run), option A about
2.6 m/s (40 %). The evidence measures the real values.

Unchanged: concussion (the flashbang) never shoves; the shove is horizontal and straight away from the attacker; the speed away is capped at the
push (sideways speed kept); only a living human's hit on a living zombie in a Live round counts; every zombie (bot or human player) gets it.
The P15cp.3 climb exception (no shove in the air on a climb or on a narrow climb ledge, approved 2026-12-28) is added by P15cp.3, not here.

## Decisions

| # | Decision |
|---|---|
| D4.1 | Only the constants in `tf_knockback.h` change (the rule and its code path stay); `tf_speed::kZombieStaggerRunFactor` stays equal to `kZombieStaggerFactor`. |
| D4.2 | The stagger key timing (`tfzk`) follows `kZombieStaggerSeconds` automatically (the server clears it after the stagger). |
| D4.3 | CLAUDE.md and the three agent wiring blocks (`.claude/agents/architect.md`, `developer.md`, `product-owner.md`) get the wording below in the same hl PR; TACTICAL_FORCE.md the same numbers. The developer applies it (the architect does not edit those files). |

Single-player / multiplayer: a Zombie match is multiplayer only; single-player is unchanged (the P15cd.3 rule).

## Draft wording for CLAUDE.md and the agent wiring blocks

The text to replace is the same in all four files: inside **"Hit knockback in real units"**, from `**Zombie exception (P15ci.8, ...` up to
`... physics key `tfzk`);`. Replace it with this text, identical in all four files (the rest of the sentence, from "a zombie below 20 % of
his start health blinks red ...", stays as it is):

> **Zombie exception (P15ci.8, human 2026-12-25: "the knockback should be gentle but enough to push zombie back a bit"; made stronger by P15cp.4, human 2026-12-28: "I want the weapons to have more knockback power to zombie", option A):** in a Live Zombie round a living human's bullet, knife or explosion on a living zombie shoves him instead (`tf_knockback::ZombieShove`, `tf_zombie_server::Shove`): straight away from the attacker, horizontal only (his vertical speed is never changed), **4.5 m/s (177.2 u/s)** for bullets and melee at 30 damage and **6.0 m/s (236.2 u/s)** for an explosion at 100 damage, linear below and never below a quarter, concussion none, at most one shove per zombie per 0.75 s, with a 0.25 s stagger (his run a fifth, physics key `tfzk`);

P15cp.3 then inserts its climb clause after "concussion none," (its own draft, see P15cp.3).

## Database changes / API changes / Environment variables

None. No cvar. `tf_version.h` untouched.

## Contract

```cpp
// game_shared/tf_knockback.h: same declarations, new values (approved option A)
constexpr float kZombieHitMaxMps = 4.5f, kZombieHitFullDamage = 30.0f;		// bullets and melee: 4.5 m/s (177.2 u/s) at 30 damage, linear below
constexpr float kZombieBlastMaxMps = 6.0f, kZombieBlastFullDamage = 100.0f;	// explosion: 6.0 m/s (236.2 u/s) at 100 damage, linear below
constexpr float kZombieMinShare = 0.25f;
constexpr float kZombieShoveInterval = 0.75f;
constexpr float kZombieStaggerSeconds = 0.25f, kZombieStaggerFactor = 0.2f;
```

## Files to change

Fork: `game_shared/tf_knockback.h` (and its header comment), `client/tf_zombie_selftest.cpp`, `server/tf_zombie_test.cpp`, `TACTICAL_FORCE.md`.
hl: `CLAUDE.md`, `.claude/agents/architect.md`, `.claude/agents/developer.md`, `.claude/agents/product-owner.md` (the wording above), the gitlink.

## Tests to define

- `tf_zombie_selftest` `TestZombieShove` rewritten for option A: bullet 30 -> 177.2, 15 -> 88.6, 5 -> 44.3 (floor), melee 200 -> 177.2 (cap);
  explosion 100 -> 236.2, 30 -> 70.9, 10 -> 59.1 (floor); a standing zombie 177.2 along the away direction, `staggerUntil = now + 0.25`; a
  zombie running 250 at the attacker ends 177.2 away; sideways kept, 250 away capped to 177.2; inside 0.75 s nothing (0.74 s), at 0.75 s shoved;
  zero direction, concussion and NaN time not shoved; (3, 4) normalised with blast 236.2. Plus `kZombieHitFullDamage < 40` and
  `kZombieShoveInterval < 1.0` (the change cannot be reverted silently).
- `tf_test_zombie knock` / `knock check` (server, test build): the same scenes with 177.2 +- 0.5 u/s, 236.2 u/s, the 0.75 s interval, the stagger
  over 0.25 s after the knock.

**Existing tests that change (approved by the human 2026-12-28):**
- `client/tf_zombie_selftest.cpp` `TestZombieShove`: pinned 118.1 / 157.5 u/s, 40 and 100 damage, the 1.0 s interval, the 0.15 s stagger.
- `server/tf_zombie_test.cpp` `knock` and `knock check`: pinned 118.1 +- 0.5 u/s, 157.5 u/s, the 1.0 s interval, "0.15 s or more after knock".
- `TestStaggerKey` unchanged (pins only the factor 1/5 and its equality with `tf_speed`).

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `tf_mode zombie`)

1. `tf_test_zombie knock` on de_dust2_cz: the new values in the `TFZOMBIETEST` lines.
2. The real effect: a zombie bot running at a godded human bot from 25 m on a flat street of de_dust2_cz, one rifle shooter, 10 runs before /
   after: measured ground lost per second and arrival time (replaces the estimates).
3. A short clip (`scripts\record-clip.ps1` or `scripts\make-clip.py`) of zombies pushed back, for the human's phone; kept in `.tools`.
4. Self-tests 0 failed; real-build smoke (`scripts\smoke-map.bat de_dust2_cz 40`, a 120 s Zombie match).

## Done when

The tests pass with option A; evidence 2 shows the stronger push; CLAUDE.md, the three agent wiring blocks and TACTICAL_FORCE.md show the new
numbers; fork PR merged and tagged; hl PR merged.
