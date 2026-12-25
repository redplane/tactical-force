# P15ci.8: Zombie knockback, low-health red blink, healing only when unhurt: architecture design

- **Task:** P15ci.8 (`plans/2026-12-21_2026-12-25/p15ci8-zombie-knockback-lowhp-blink/`). Feature: the Zombie game play (P15ci).
- **Depends on:** P15ci.2 (healing Z23, `tfzm`), P15ci.3 (infection, round), P15ci.4 (skill), P15cd.3 (`tf_knockback`), P13q / P15cf (send decision in
  `AddToFullPack`), P15ck.4 (weather light floor and tint).
- **Branches:** fork `tf/p15ci8-zombie-knockback-lowhp-blink` from `tf-base-379`; hl `features/p15ci8-zombie-knockback-lowhp-blink`.
- **Status: confirmed.** The human accepted every recommended default of Q1-Q9 on 2026-12-25 ("accept suggestion"); they are resolved decisions below. No existing test has to change.
- **Author:** architect agent, 2026-12-25. Code read at fork `0bec1c70` (`tf-base-379`). No production code. The product-owner step was skipped at the
  human's request; `description.txt` was written by the architect.
- **SP / MP:** multiplayer only by construction (a zombie exists only in a Zombie match, multiplayer only). Every new rule is gated on "Zombie match,
  living zombie victim" and is a no-op elsewhere; single-player and the other game plays keep P15cd.3 and today's look exactly (proved by the
  unchanged `tf_knockback` tests run in SP and MP).

## Goal

A human's hit shoves a zombie back gently (horizontal, capped, with a short stagger so it is visible against his 250/275 u/s run), a zombie below 20 %
of his start health blinks red for humans, and a zombie heals only while still, not attacking and unhurt for 3 s.

## Findings (current code)

| # | Finding |
|---|---|
| F1 | **Knockback.** `CBaseMonster::TakeDamage` (`server/combat.cpp` ~952) adds `vecDir * -tf_knockback::PushSpeed( kind, damage, legacy )` to the victim's velocity. `vecDir` points to the inflictor lowered by 10 u, so the push has a small upward part. Bullet/melee cap 9.84 u/s at 100 damage. One call per victim per trigger pull (multi-damage), so a shotgun pull is one push. `CBasePlayer::TakeDamage` calls it after the side gate (`FPlayerCanTakeDamage`, `tf_zombie_mode`) and armour (`player.cpp:434`). |
| F2 | **Why a bare bigger push is not enough.** With the stock `sv_accelerate` 10 and `sv_friction` 4, a zombie running at 250 u/s regains up to 2500 u/s per second: a 118 u/s push is cancelled in about 0.05 s and moves him back ~3 u (invisible). A visible step back needs his own acceleration held down briefly: the stagger (D8.3), the same idea as the Counter-Strike "tagging" slow. |
| F3 | **Zombie speed** comes from the physics key `tfzm` ("1" / "1s") read by `tf_speed::FactorsFromKeys` on the server (`player.cpp:2610`) and in client prediction (`client/weapon_predicting_context.cpp:156`). A stagger must therefore travel as a physics key too, or prediction would fight it. |
| F4 | **Healing today** (`server/tf_zombie_server.cpp` `Frame`, `tf_zombie_rules::HealStep`): heals `{ delay 3, period 3, amount 300 }` when "still" (`tf_ghost_rules::UpdateStill`: below 5 u/s, on the ground, held 0.3 s) and unhurt; "hurt" is detected as **an int health drop since the last frame** (`g_prevHealth`), plus the skill payment (`g_lastHurt = now`). So the 3-s-after-damage rule largely exists already; its gap: a hit that does not lower the int health (fractional damage) is missed. |
| F5 | **Attacking does NOT block healing today**, contrary to the human's clarification "as current behavior": `UpdateStill` is called with `lastStrike = -1` for a zombie, so a zombie standing still and swinging at a human heals. Moving does block (any speed >= 5 u/s or leaving the ground resets the still stretch; healing resumes 3.3 s after he stops). This design adds the attack block (Q1 confirms it). The strike hook already exists for ghosts (`tf_ghost_server::OnStrike` at `server/tf_player_melee.cpp:190, 262`, slash and stab start). |
| F6 | **Health is not in the player entity delta** (`game_dir/delta.lst` `entity_state_player_t` has no `health`; only `clientdata_t` carries the own health). Other clients cannot know a zombie's health: the blink needs a server-made flag. `renderfx` (8 bits) is free for a visible player: TF uses 73 (ShadowOnly) and 74 (CameraOnly) only for hidden ones. |
| F7 | **Render path.** Players are drawn by `client/render/gl_studio_draw.cpp` with `game_dir/glsl/forward/scene_studio_fp.glsl` (`result.rgb *= u_RenderColor.rgb` before the fog), dynamic lights by `light_studio_fp.glsl` (additive). The weather lift (P15ck.4) raises a player's light to the floor (0.5 shader factor), the post pass tints Night `{ 0.72, 0.88, 1.22, saturation 0.55 }`, which weakens a lit red a lot. |

## Decisions

| # | Decision |
|---|---|
| D8.1 | **Who is shoved.** Only when all hold: a Zombie match with the round Live (first zombies picked), the victim a living zombie, the attacker a living player on the Human side, attacker != victim, damage kind Bullet, Melee or Explosion with damage > 0 after armour. Concussion (flashbang) 0. Everything else (fall, world, self, zombie on human, SP, other game plays) keeps `tf_knockback::PushSpeed`, untouched. |
| D8.2 | **Shove (pure, `tf_knockback::ZombieShove`).** Direction `a` = horizontal unit vector from the attacker's origin to the zombie (from the inflictor for an explosion; a zero-length vector falls back to the attacker's view yaw). Push `S = max × clamp( damage / full, 0.25, 1 )`: bullets and melee max 3.0 m/s (118.1 u/s), full 40; explosion max 4.0 m/s (157.5 u/s), full 100. Horizontal velocity `v`: (1) remove the part toward the attacker (`t = dot( v, -a )`, if `t > 0`: `v += a × t`); (2) `v += a × S`; (3) cap the part along `a` at `max` (the sideways part is kept). **The vertical velocity is never changed** (no upward toss, airborne or not). Examples: USP body 34 -> 100 u/s; AK body 36 -> 106; AWP or headshot -> 118 (cap); knife slash 15 -> 44; a pistol 10 -> floor 29.5; frag 60 -> 94.5. |
| D8.3 | **Stagger.** A shove starts a stagger of **0.15 s**: run factor × **0.2** (250 -> 50 u/s, 275 -> 55 u/s, crouch and walk scaled the same way, never below 0), via a new physics key `tfzk` ("1" while staggered, "0" otherwise) read by `tf_speed::FactorsFromKeys` on both sides (prediction matches, F3). Friction alone then slows the shove: a standing or running zombie ends ~0.3 to 0.5 m back (about 13 u while staggered + the turn-around). The skill clock keeps running (a stagger during the sprint costs him 0.15 s of it, not more). |
| D8.4 | **Interval.** At most one shove per zombie per **1.0 s** (`kZombieShoveInterval`), whoever shoots; a hit inside the window uses the P15cd.3 push (≤ 9.84 u/s). Net effect under the steady fire of one rifle (10 hits/s): per second ~13 u back, then ~0.85 s of run → about 176 u/s of approach (70 % of 250; ~194 u/s with the skill), faster than a human's run (147.5): gentle, never pinned, several shooters do not stack. |
| D8.5 | **Bots.** Zombie bots go through the same `TakeDamage`, keys and PM: same shove and stagger. Their stuck detection must tolerate a 0.15 s stop (check `tf_bot` stuck thresholds ≥ 0.5 s; no change expected). |
| D8.6 | **Low-health flag (pure, `tf_zombie_rules::LowHealthBlinkShown`).** True when: Zombie match, target a living zombie, `maxHealth > 0`, `health × 5 < maxHealth` (`maxHealth` = `pev->max_health`, his start health: 2500 or the first zombie's bonus health), the viewer is not on the Zombie side (Human, or no side: unassigned spectator, HLTV) and the viewer is not the target. |
| D8.7 | **Transport.** In `AddToFullPack`, for a player entity whose send decision is the normal visible one (after the ghost and P13q occlusion branches: not CameraOnly, not ShadowOnly, and of course only when sent at all), the server sets `state->renderfx = tf_occlusion::kRenderFxTfLowHealth` (75) when D8.6 holds. One value, no health number on the wire; per viewer (the host). The zombie's real `pev->renderfx` is untouched. |
| D8.8 | **Blink (pure, `tf_zombie_rules::BlinkStrength( t )`).** Period 0.5 s (2 Hz), on half: 0 -> 1 in 0.05 s, 1 for 0.15 s, 1 -> 0 in 0.05 s, 0 for 0.25 s; NaN -> 0. Client time (each viewer's own phase; no sync needed). |
| D8.9 | **Render.** `gl_studio_draw.cpp`: for a player entity with `renderfx == kRenderFxTfLowHealth` set the new uniform `u_TFBodyTint` = (red, strength) where strength = `kBlinkMaxMix` (0.85) × `BlinkStrength( client time )`; 0 for every other entity. `scene_studio_fp.glsl`, before the fog: `result.rgb = mix( result.rgb, kRed * max( luma( result.rgb ) * kRedGain, kRedFloor ), u_TFBodyTint.a )`, with `kRed` (1.0, 0.10, 0.06), `kRedGain` 2.0, `kRedFloor` 0.55. The floor makes the red independent of the world light (Night 0.32, the player floor 0.5) and strong enough to survive the night tint (a dark body pixel, luma 0.05, comes out about R 0.24, G 0.08, B 0.04 after the Night tint against about 0.04 / 0.05 / 0.07 unblinked: red three times green, against a blue scene); the final values are tuned on screenshots and approved by the human. `light_studio_fp.glsl` scales its added light by `( 1 - u_TFBodyTint.a )` so a muzzle flash does not wash the red out. The shadow pass, the glow shell, the ghost path and every non-player model are untouched. Fog is applied after the tint (the blink fades with the body, never through fog). No client setting. Not an overlay: the body's own shading is recoloured (the banned fake-shadow class of tricks is not used). |
| D8.10 | **Healing conditions.** New pure overload `tf_zombie_rules::HealStep( HealClock &, now, const HealInputs &, health, maxHealth, const HealRow & )` with `HealInputs { bool still; float lastHurt; float lastAttack; }`: the quiet stretch starts at the latest of (still start, `lastHurt`, `lastAttack`); heal at +`delay`, then every `period`, as today; any of the three restarts it (the tick clock reset). The old signature stays as a wrapper (`lastAttack = -1`), so the existing `TestHealStep` keeps passing unchanged. The move rule (`UpdateStill`, 5 u/s, 0.3 s hold, on the ground) is **unchanged**. |
| D8.11 | **What counts as damage.** New `tf_zombie_server::NoteDamage( CBasePlayer *victim, float damage )`, called in `CBasePlayer::TakeDamage` after the side gate and the shield filter and after armour, when the final `flDamage > 0` and the player is a living zombie: `g_lastHurt = now`. Refused damage (gate, ghost-style immunity, the shield stopping it, `FL_GODMODE`) never reaches it; damage of 0 does not count. Fall, world, self and trigger_hurt count (Q7). The existing int-drop check in `Frame` stays as a backstop (a health drop with no `TakeDamage`, e.g. a script). The skill payment keeps `g_lastHurt = now`. |
| D8.12 | **What counts as an attack.** New `tf_zombie_server::OnStrike( CBasePlayer * )` beside `tf_ghost_server::OnStrike` at the slash and stab starts in `server/tf_player_melee.cpp` (hit or miss, a human zombie and a bot alike): `g_lastAttack = now` for a living zombie. |
| D8.13 | **Resets.** `g_lastHurt`, `g_lastAttack`, the shove clock and the stagger are cleared where `g_lastHurt` is cleared today (match start, `Zombify`, `Frame` for a dead / non-zombie player) and in `Humanize`; the `tfzk` key goes to "0" on death, humanize and match end (as `SyncPhysKey` does for `tfzm`). Round restart: every zombie is humanized and re-zombified, so all clocks start clean. |
| D8.14 | **Blink and healing.** The flag is recomputed every packet from the current health: a heal tick that lifts him to ≥ 20 % stops the blink on that tick; damage that takes him below starts it. |
| D8.15 | **Logs** (both builds, `TF...` lines): `TFZOMBIE shove victim=<n> attacker=<n> kind=<k> dmg=<d> push=<u/s> before=<x,y,z> after=<x,y,z>` (aiconsole), `TFZOMBIE stagger player=<n> on|off` (aiconsole), `TFZOMBIE heal-block player=<n> why=hurt|attack|move` (aiconsole, on a change of reason only), `TFZOMBIE lowhp player=<n> on|off health=<h> max=<m>` (console, on a change). |

## Proposed numbers (all in real units; the human confirms)

| Constant | Value | Where |
|---|---|---|
| `kZombieHitMaxMps` | 3.0 m/s (118.1 u/s), bullets and melee | `tf_knockback.h` |
| `kZombieHitFullDamage` | 40 | `tf_knockback.h` |
| `kZombieBlastMaxMps` / `kZombieBlastFullDamage` | 4.0 m/s (157.5 u/s) / 100 | `tf_knockback.h` |
| `kZombieMinShare` | 0.25 (floor of the linear share) | `tf_knockback.h` |
| `kZombieShoveInterval` | 1.0 s | `tf_knockback.h` |
| `kZombieStaggerSeconds` / `kZombieStaggerFactor` | 0.15 s / 0.2 | `tf_knockback.h` (factor applied through `tf_speed::FactorsFromKeys`) |
| `kLowHealthPercent` | 20 (strictly below) | `tf_zombie_rules.h` |
| `kBlinkPeriod` / on / edge | 0.5 s / 0.25 s / 0.05 s | `tf_zombie_rules.h` |
| `kBlinkMaxMix`, `kRed`, `kRedGain`, `kRedFloor` | 0.85, (1.0, 0.10, 0.06), 2.0, 0.55 (screenshot-tuned) | `tf_zombie_rules.h` (passed to the shader as uniforms) |
| Heal | unchanged: delay 3 s, period 3 s, +300; still = < 5 u/s for 0.3 s on the ground; attack block 3 s (new) | `tf_zombie_class.cpp` row, `HealInputs` |

## Database changes / API changes / Environment variables

None (no persistent data, no endpoint, no new environment variable; evidence runs keep `TF_LOADOUT_DIR` pointing at a scratch folder).

## Contract

```cpp
// game_shared/tf_knockback.h (adds; PushSpeed / MaxPush unchanged)
constexpr float kZombieHitMaxMps = 3.0f, kZombieHitFullDamage = 40.0f;
constexpr float kZombieBlastMaxMps = 4.0f, kZombieBlastFullDamage = 100.0f;
constexpr float kZombieMinShare = 0.25f, kZombieShoveInterval = 1.0f;
constexpr float kZombieStaggerSeconds = 0.15f, kZombieStaggerFactor = 0.2f;
float ZombieShoveSpeed( tf_damage_kind::Kind k, float damage );	// u/s; 0 for concussion, other, damage <= 0, NaN
struct ShoveIn { tf_damage_kind::Kind kind; float damage; float vx, vy; float awayX, awayY; float now; float lastShoveAt; };	// away need not be unit; 0-length -> no shove
struct ShoveOut { bool shoved; float vx, vy; float push; float staggerUntil; };	// vz is never part of it: the caller keeps it
ShoveOut ZombieShove( const ShoveIn &in );	// shoved false (velocity unchanged) inside the interval, for a zero direction, or a 0 push

// game_shared/weapons/tf_speed.h (adds)
constexpr const char *kZombieStaggerPhysKey = "tfzk";
SpeedFactors FactorsFromKeys( const char *ghostValue, const char *zombieValue, const char *staggerValue );	// "1" -> run and crouch × kZombieStaggerFactor; the 2-arg form stays (stagger "0")

// game_shared/tf_zombie_rules.h (adds)
struct HealInputs { bool still; float lastHurt; float lastAttack; };	// -1 = never
int HealStep( HealClock &c, float now, const HealInputs &in, int health, int maxHealth, const tf_zombie_class::HealRow &row );
constexpr int kLowHealthPercent = 20;
bool IsLowHealth( int health, int maxHealth );	// health >= 1, maxHealth > 0, health * 100 < maxHealth * kLowHealthPercent
bool LowHealthBlinkShown( bool matchOn, bool targetLivingZombie, int health, int maxHealth, int viewerTeam, bool viewerIsTarget );
float BlinkStrength( float t );	// 0..1, period 0.5 s; NaN -> 0
struct BodyTint { float r, g, b, gain, floor, maxMix; };
BodyTint LowHealthTint( void );

// game_shared/weapons/tf_occlusion.h (adds)
constexpr int kRenderFxTfLowHealth = 75;	// a visible living zombie below 20 %, for a viewer who may see it: the client tints the body red (blink)

// server/tf_zombie_server.h (adds)
void NoteDamage( CBasePlayer *victim, float damage );		// D8.11
void OnStrike( CBasePlayer *pl );					// D8.12
bool Shove( CBasePlayer *victim, entvars_t *inflictor, entvars_t *attacker, tf_damage_kind::Kind k, float damage );	// D8.1-D8.4: true = handled (skip the P15cd.3 push)
bool LowHealthFor( const CBasePlayer *target, const CBasePlayer *viewer );	// D8.6 for AddToFullPack
```

## Files to create / change

Fork (`game/primext`):
- `game_shared/tf_knockback.{h,cpp}` (zombie shove), `game_shared/weapons/tf_speed.{h,cpp}` (`tfzk`), `game_shared/tf_zombie_rules.{h,cpp}` (heal inputs,
  low health, blink, tint), `game_shared/weapons/tf_occlusion.h` (renderfx 75).
- `server/combat.cpp` (call `tf_zombie_server::Shove` for a player before the P15cd.3 push; when handled, skip it), `server/player.cpp`
  (`NoteDamage` after armour; maxspeed factor and `SyncPhysKey` include `tfzk`), `server/tf_zombie_server.{h,cpp}` (clocks, `Shove`, stagger key,
  `NoteDamage`, `OnStrike`, `HealInputs` in `Frame`, `LowHealthFor`, logs, resets), `server/tf_player_melee.cpp` (two `OnStrike` calls),
  `server/client.cpp` (`AddToFullPack`: renderfx 75 on the visible branch), `server/tf_zombie_test.cpp` (stages below).
- `client/weapon_predicting_context.cpp` (3-key factors), `game_shared/playermove.cpp` if it reads the zombie crouch from keys (same 3-key read),
  `client/entity.cpp` (keep renderfx 75 as a normal draw), `client/render/gl_studio_draw.cpp`, `client/render/gl_shader.cpp` (`u_TFBodyTint`,
  `UT_TFBODYTINT`), `client/render/gl_local.h` if the uniform enum lives there, `game_dir/glsl/forward/scene_studio_fp.glsl`,
  `game_dir/glsl/forward/light_studio_fp.glsl`, `client/tf_zombie_selftest.cpp`.
- `TACTICAL_FORCE.md` "Zombie game play (P15ci)": a P15ci.8 section (numbers, the healing conditions, the blink).
hl: this plan folder, `implementation-plan.md`, evidence; after approval the "Hit knockback in real units (P15cd.3)" bullet in `CLAUDE.md` and
the three agent wiring blocks gain the zombie exception sentence (human-named exception), kept identical.

## Tests to define

Client `tf_zombie_selftest` (test build, pure):
- `TestZombieShove`: bullet 40 -> 118.1, 20 -> 59.0, 5 -> 29.5 (floor), 200 -> 118.1 (cap); explosion 100 -> 157.5, 30 -> 47.2, 10 -> 39.4 (floor);
  concussion and other -> 0; damage 0, negative, NaN -> 0; standing zombie: v = 118 along `a`; zombie running 250 at the attacker -> 118 away
  (toward part removed); sideways 100 kept; already moving away 200 -> capped to 118 along `a`; inside the interval (now - last 0.99) -> not shoved,
  velocity unchanged; at 1.0 -> shoved; zero direction -> not shoved; `staggerUntil = now + 0.15`.
- `TestStaggerKey`: `FactorsFromKeys( "0", "1", "1" ).run` = 250 / 147.5 × 0.2, `( "0", "1s", "1" )` 275 × 0.2, `( "0", "1", "0" )` and 2-arg form unchanged,
  `( "0", "0", "1" )` (a human) -> plain × 1 (the key is only honoured with a zombie key).
- `TestHealInputs`: still from 10 s, no hurt, no attack -> +300 at 13 s (as today); attack at 12 -> 0 at 14.9, +300 at 15; hurt at 12 and attack at
  13 -> +300 at 16; hurt every 2 s from 10 to 20 -> 0 throughout, first +300 at 23; moving at 12.5 -> restart from the next still frame (16.5 as today);
  a hurt between two ticks (tick 13, hurt 14) -> next at 17; dead -> 0 and reset; NaN -> 0, clock kept; old signature equals `lastAttack -1`.
- `TestLowHealth`: 2500: 499 true, 500 false, 1 true, 0 false (dead); 8000: 1599 true, 1600 false; maxHealth 0 false; viewer Human true, Zombie false,
  no side (0) true, viewer is target false, target not a zombie false, match off false.
- `TestBlinkStrength`: 0 -> 0, 0.05 -> 1, 0.10 -> 1, 0.20 -> 1, 0.25 -> 0, 0.40 -> 0, 0.5 periodic, negative t periodic, NaN -> 0, always in [0, 1].
- `TestLowHealthTintNight`: the D8.9 formula on a dark pixel (luma 0.05) gives, after the Night tint of `tf_weather_light::TintFor( Night )`,
  a red channel ≥ 2.5 × green and ≥ 4 × the red of the same pixel unblinked (the readable-at-night rule pinned in numbers).

Server `tf_test_zombie` new stages (test build, in a Zombie match with bots):
- `knock`: a zombie bot held still and one at full run (250, then with the skill 275) take a scripted human bullet (TraceAttack + ApplyMultiDamage
  as a gun does, like `tf_knockback_test`): horizontal velocity per `ZombieShove` ± 0.5 u/s, vz unchanged, `tfzk` "1" for 0.15 s then "0", the
  zombie 8 to 30 u farther from the shooter 0.5 s later; a second hit 0.5 s later gives the P15cd.3 push only; a frag at 3 m: ≤ 157.5, vz
  unchanged; a flashbang: 0; a human hit by world damage and a zombie hit by fall damage: the P15cd.3 numbers; the skill time left after a stagger
  = before - elapsed.
- `regen`: a still zombie at 1000 HP: hurt every 2 s for 10 s -> no heal; first heal 3 s (± 0.1) after the last hit; a 0.4 damage hit (int health
  unchanged) still delays; damage refused by the side gate (a zombie's hand) does not delay; a swing (no target) restarts the 3 s; a hit while the
  skill is active delays; death, `Zombify` and `Humanize` clear the clocks.
- `blink`: `AddToFullPack` for a zombie at 19 % with a human host -> renderfx 75; zombie host -> not 75; at 20 % -> not 75; a heal across 20 % ->
  75 then not 75; a zombie the occlusion hides from the host -> ShadowOnly or not sent (never 75); a dead zombie -> not 75.

Existing tests that must change: **none** (`TestHealStep`, `tf_knockback_test`, `TestDamageKind`, the ghost tests and `tf_test_zombie heal` keep their
expectations; the old `HealStep` signature and `PushSpeed` are unchanged).

## Evidence (test build, then a real-build smoke)

`TF_LOADOUT_DIR` = `<worktree>\.tools\loadout`; `scripts\build-game.bat x64 test`; `scripts\run.bat x64 +maxplayers 10 +map de_dust2` with the Zombie game
play and bots (as in P15ci.4's evidence), `tf_weather` forced per shot.
1. Self-tests and the three `tf_test_zombie` stages pass (log).
2. Shove: `TFZOMBIE shove` / `stagger` lines and a short clip (or a screenshot sequence) of a zombie bot shoved by rifle and shotgun fire, standing
   and running, with and without his skill; no zombie leaves the ground.
3. Blink: screenshots of a zombie at 19 % (red and normal phases) from a human at Original, Night and Night + Light fog, Dusk with rain; a zombie at
   20 % (no red); a zombie host's view of the same zombie (no red).
4. Healing log: no heal while hit every 2 s, first heal 3 s after the last hit, a swing restarting the 3 s, a move restarting it.
5. Real build: `scripts\build-game.bat`, `scripts\smoke-map.bat` clean (`logcheck --quiet`); single-player `+map` smoke unchanged.

## Resolved questions (human, 2026-12-25: every recommended default accepted; the bold answer is the decision)

| # | Question | Decision |
|---|---|---|
| Q1 | Today a zombie **does** heal while standing still and swinging his hand (F5): the attack block does not exist yet. Add it (any slash or stab, hit or miss, blocks healing for 3 s)? | **Yes, add it, 3 s after his last swing** (same delay as damage). |
| Q2 | Push strength. | **3.0 m/s (118 u/s) for a 40-damage bullet or knife hit, linear, floor a quarter; frag 4.0 m/s at 100**. Gentler: 2.0 m/s; stronger: 4.0 m/s. |
| Q3 | The stagger (a fifth of his speed for 0.15 s) is what makes the shove visible against a 250 u/s run (F2). Accept it? | **Yes, 0.15 s at 0.2**. Without it the shove is ~3 u, practically invisible. |
| Q4 | How often can one zombie be shoved? | **Once per 1.0 s, all shooters together** (≈ 70 % of his run under steady fire, never pinned). 0.5 s would roughly halve his approach. |
| Q5 | Who sees the blink? | **Humans and side-less spectators; not zombies, not the zombie himself.** |
| Q6 | 20 % of which health: his own start health (2500, or a first zombie's up to 8000) or the class health 2500? | **His start health** (`max_health`): a first zombie of 8000 blinks below 1600. |
| Q7 | Does fall / world / self damage stop the healing, or only damage from humans? | **Any damage he takes** (as today's health-drop rule already does). |
| Q8 | Blink rate and look. | **2 Hz, smooth on/off, strong red (85 % mix) that stays red at Night**; final look approved on screenshots. |
| Q9 | Should single-player NPC zombies (if any map has them) also get the shove or the blink? | **No**: the request is about the Zombie game play; SP stays unchanged. |

## Done when

The pure self-tests and the `knock`, `regen`, `blink` stages pass; the existing tests pass unchanged; the evidence above is reviewed (the blink look
approved on screenshots); x64 test and real builds succeed; the real-build smoke and the single-player smoke are clean; `TACTICAL_FORCE.md`, and after
approval `CLAUDE.md` and the three agent wiring blocks, describe the zombie knockback exception, the blink and the three healing conditions.
