# P15ct.2 Armour penetration per weapon and the hit box check - architecture design

- **Task:** 40, P15ct.2, feature F23 (section P15ct of `features.md`).
- **Depends on:** none (parallel with 39 and 41). Approved by the human 2026-12-29: Q12 / H92 "I want the penetration like counter strike"; the TF-only guns "Take the nearest". Reverses P15bv.3 Q-PEN. Design source: `hostage-rescue-p15ct/proposal.md` section 2 (K1) and D7 (K1, R7).
- **Code read:** PrimeXT `tf-base-445` (worktree `D:\big-projects\hl-p15cs6`): `game_shared/tf_armour.{h,cpp}`, `server/player.cpp` (`CBasePlayer::TakeDamage`, the armour block), `game_shared/weapons/tf_ballistics.cpp` (`BulletForWeapon`, the bullet table), `game_shared/weapons/tf_weapon_registry.cpp`, the weapon headers, `client/tf_armour_selftest.cpp`, `server/tf_armour_test.cpp`, `server/tf_shield_server.cpp` (`PosePlayer`, `BodySamples`), `server/animation.cpp` (`Server_GetBlendingInterface`).
- **Scope:** single-player and multiplayer identically (armour is one shared rule, `CBasePlayer::TakeDamage`; SP/MP parity). The R7 overlay is a test-build tool.
- **Branches:** PrimeXT `tf/p15ct2-armour-penetration`; `hl` `features/p15ct2-armour-penetration`.

## Goal

Body armour stops as much of each bullet as Counter-Strike 1.6 does for that weapon (TF-only guns use their nearest CS twin), so an armoured enemy dies in the Counter-Strike number of hits; and a test-build overlay shows whether the server's hit boxes sit on the drawn player model.

## Database changes

None.

## API changes

None (no HTTP API; no wire message change).

## Environment variables

None. New test-build console commands only (see R7).

## Design

### K1 - the Counter-Strike armour ratio per weapon

**The Counter-Strike rule (CS 1.6 `CBasePlayer::TakeDamage`, mirrored in ReGameDLL_CS `regamedll/dlls/player.cpp` at the commit the weapon headers cite, `1f16a7f2`):** for a bullet from a player, `flRatio = ARMOR_RATIO (0.5)` is multiplied by a per-weapon factor chosen by the attacker's active weapon id; the health takes `flRatio x damage`, the armour loses `( damage - health part ) x ARMOR_BONUS (0.5)`, and when that is more than the armour left, the armour runs out and the rest goes to health. TF's `tf_armour::Absorb` already does exactly this with `penetration` as that factor (`HealthShare = min( kRatio x penetration, 1 )`); only `PenetrationFor` returned 1.0 for every weapon (P15bv.3 Q-PEN). The developer copies every CS value below from that ReGameDLL file and cites its line in the code comment (`[RGD] player.cpp:<line>`); a value that differs from this table is reported, not silently changed.

**New pure table** `game_shared/weapons/tf_armour_penetration.{h,cpp}` (the weapons folder is globbed by both CMake files):

```cpp
namespace tf_armour_penetration
{
enum class Source : unsigned char { CsWeapon = 0, CsTwin };	// the CS value of the same gun, or the value of its nearest CS twin (human 2026-12-29: "Take the nearest")
struct Row { int weaponId; float ratio; const char *csWeapon; Source source; };	// csWeapon: the CS weapon the ratio comes from ("ak47", "g3sg1", ...)
const Row *Find( int weaponId );	// nullptr: no row (not a gun: grenade, melee, shield, C4, tool, dev weapon)
int Count( void );
const Row &At( int i );
float RatioFor( int weaponId );		// the row's ratio, 1.0 without a row
}
```

`tf_armour::PenetrationFor( int weaponId )` returns `tf_armour_penetration::RatioFor( weaponId )` (the comment "Q-PEN 1.0" is replaced by "P15ct.2 (H92)"). `server/player.cpp` is unchanged: it already passes the attacker's active weapon id, and only the bullet and other damage kinds use the ratio (explosion 0.98, concussion 1.0, melee 0.90 are untouched, `HealthShare`).

**The full table (every gun of the registry, 26 rows):**

| TF weapon (id) | Class | Calibre (TF) | Ratio | Health share (0.5 x ratio) | Source |
|---|---|---|---|---|---|
| HK USP `weapon_hkusp` | pistol | .45 ACP | 1.00 | 0.500 | CS USP (not in the CS switch: 1.0) |
| Glock 18 `weapon_glock18` | pistol | 9 mm | 1.05 | 0.525 | CS Glock 18 |
| P228 `weapon_p228` | pistol | .357 SIG | 1.25 | 0.625 | CS P228 |
| Five-seveN `weapon_fiveseven` | pistol | 5.7x28 | 1.50 | 0.750 | CS Five-SeveN |
| Desert Eagle `weapon_deagle` | pistol | .50 AE | 1.50 | 0.750 | CS Desert Eagle |
| **Colt Python** `weapon_coltpython` | pistol | .357 Magnum | **1.50** | 0.750 | **twin: CS Desert Eagle** |
| **Beretta M9** `weapon_elite` | pistol | 9x19 mm | **1.05** | 0.525 | **twin: CS Dual Elites** |
| **Serbu Super-Shorty** `weapon_serbu` | pistol (Secondary shotgun) | 12 gauge | **1.00** | 0.500 | **twin: CS M3** |
| TMP `weapon_tmp` | pistol (machine pistol) | 9 mm | 1.00 | 0.500 | CS TMP (not in the switch) |
| M3 `weapon_m3` | shotgun | 12 gauge | 1.00 | 0.500 | CS M3 (not in the switch) |
| XM1014 `weapon_xm1014` | shotgun | 12 gauge | 1.00 | 0.500 | CS XM1014 (not in the switch) |
| MAC-10 `weapon_mac10` | SMG | .45 ACP | 0.95 | 0.475 | CS MAC-10 |
| MP5 `weapon_mp5navy` | SMG | 9 mm | 1.00 | 0.500 | CS MP5 Navy (not in the switch) |
| UMP-45 `weapon_ump45` | SMG | .45 ACP | 1.00 | 0.500 | CS UMP45 (not in the switch) |
| P90 `weapon_p90` | SMG | 5.7x28 | 1.50 | 0.750 | CS P90 |
| **MP7** `weapon_mp7` | SMG | 4.6x30 | **1.50** | 0.750 | **twin: CS P90** |
| FAMAS G2 `weapon_famasg2` | rifle | 5.56 NATO | 1.40 | 0.700 | CS FAMAS |
| Galil `weapon_galil` | rifle | 5.56 | 1.55 | 0.775 | CS Galil |
| AK-47 `weapon_ak47` | rifle | 7.62x39 | 1.55 | 0.775 | CS AK-47 |
| SG 552 `weapon_sg552` | rifle | 5.56 | 1.40 | 0.700 | CS SG 552 |
| M4A1 `weapon_m4a1` | rifle | 5.56 | 1.40 | 0.700 | CS M4A1 |
| AUG A3 `weapon_aug` | marksman rifle | 5.56 NATO | 1.40 | 0.700 | CS AUG |
| **AR-10** `weapon_ar10` | sniper rifle | 5.56 NATO (TF data) | **1.45** | 0.725 | **twin: CS SG550** |
| **Dragunov** `weapon_dragunov` | sniper rifle | 7.62 NATO (TF data) | **1.65** | 0.825 | **twin: CS G3SG1** |
| Scout `weapon_scout` | sniper rifle | 7.62 NATO | 1.70 | 0.850 | CS Scout |
| AWP `weapon_awp` | sniper rifle | .338 Lapua Magnum | 1.95 | 0.975 | CS AWP |

**The six TF-only guns and why each twin is the nearest (kind and calibre):**

- **AR-10 -> SG550 (1.45).** Kind: a semi-automatic scoped sniper rifle with a 30-round magazine; TF already models it on the SG550 in every value (`ar10.h`: "CS 1.6 SG550 handling", damage 70 and range modifier 0.98 = SG550_DAMAGE / SG550_RANGE_MODIFER, bullet `BULLET_PLAYER_556NATO_AR10`, 5.56 NATO ammo, armoury item 21 `ARMOURY_SG550`). Calibre in TF: 5.56 NATO, the SG550's. The G3SG1 (7.62 NATO, 1.65) was the other candidate (the real AR-10 is a .308 rifle), but TF's AR-10 fires 5.56 and carries the SG550's damage, so the SG550 is nearer.
- **Dragunov -> G3SG1 (1.65).** Kind: a semi-automatic scoped sniper rifle; TF built it on the G3SG1 (`dragunov.h`: "CS 1.6 G3SG1 role: damage, spread formula and handling", damage 80 / 0.98 = G3SG1's, weapon id 24 = `WEAPON_G3SG1`, armoury item 9 = G3SG1). Calibre: 7.62 NATO, the G3SG1's. (The proposal's example.)
- **MP7 -> P90 (1.50).** Kind: a personal defence weapon (a compact SMG firing a small, fast, armour-piercing round). Calibre: 4.6x30 mm, the direct counterpart of the P90's 5.7x28 mm (both designed to defeat body armour); CS's other SMGs fire pistol rounds (9 mm, .45 ACP) with ratio 1.0 or 0.95. TF's MP7 handling and damage are taken from the MP5 Navy (1.0), but the armour ratio is a property of the round, so the calibre decides here. This is the only twin where kind-and-calibre and the handling source differ; the evidence names it.
- **Serbu Super-Shorty -> M3 (1.00).** Kind: a pump shotgun; calibre 12 gauge; TF gives it the M3's damage, pellets and bullet type (`BULLET_PLAYER_12GAUGE`). Every CS shotgun is 1.0 anyway.
- **Colt Python -> Desert Eagle (1.50).** Kind: a magnum handgun; calibre .357 Magnum, a magnum cartridge like the Desert Eagle's (the real Desert Eagle is also made in .357 Magnum); TF handles it like the Desert Eagle (`colt_python.h`: "CS 1.6 Desert Eagle handling", id 26 = `WEAPON_DEAGLE`). The P228's .357 SIG (1.25) is a different, weaker pistol round.
- **Beretta M9 -> Dual Elites (1.05).** Kind: a 9x19 mm service pistol; TF built it on the Elites (`beretta_m9.h`: class `weapon_elite`, "the CS 1.6 Elites numbers for ONE gun"). Calibre 9x19 mm = the Elites' (the Glock 18 is also 1.05).

Every row of a CS weapon: the ratio of that CS weapon (a weapon absent from the CS switch keeps 1.0). The knife's CS 1.7 is not used (melee keeps `kMeleeHealthShare` 0.90, P15ce.6).

**Pure helper for the evidence and the tests** (`game_shared/tf_armour.h/.cpp`): `int HitsToKill( float damagePerHit, float health, float armour, tf_loadout_choice::ArmorKind kind, int hitgroup, float penetration, tf_damage_kind::Kind damageKind, int cap = 100 );` repeats `Absorb` on the running health and armour (the armour wear and its running out included) and returns the hits until health <= 0 (`cap` when never).

### R7 - the hit box overlay (test build)

**What the code already tells us:** the engine traces bullets against the player's hit boxes posed by its own default bone setup (PrimeXT's `Server_GetBlendingInterface` installs no blending function): the upper sequence at its frame and blending, **no gait layer**. `tf_shield_server::PosePlayer` was written because "the engine's own pfnGetBonePosition poses the single sequence only (no gait layer: the pelvis ... sits 10 u off the drawn one)". So a mismatch for a running or crouch-walking player is likely; the overlay measures it. A fix (a server blending interface that adds the gait layer, or another way) is a separate task for the human to decide.

New `server/tf_hitbox_debug.cpp` (`#ifdef TF_DEV_TESTS`, added to `server/CMakeLists.txt`):

- `tf_dev_hitboxes <player#> [seconds]`: takes one snapshot of the player (`seconds` default 10) and draws to the host, paced over frames (at most 40 lines a frame, as `tf_bot_flank_server::DevDraw`):
  - **red** = the engine's hit boxes: for each `mstudiobbox_t` of the player's model, the bone matrix from `g_engfuncs.pfnGetBonePosition( edict, bone, origin, angles )` (the engine's own server pose, the one its hit test uses) and the box's `bbmin` / `bbmax`, 12 edges as `TE_LINE`;
  - **green** = the same boxes on the drawn pose (`tf_shield_server::PosePlayer`, the pose the client draws: upper sequence, gait layer, pose parameters);
  - a `TFHITBOX snap player=<n> seq=<s> gait=<g> frame=<f> speed=<u/s> ducking=<0|1> pelvis-gap=<u> worst-box=<i> worst-gap=<u>` line (gap = the distance between the box centres of the two poses).
- `tf_dev_hitboxes_probe <player#>`: for every hit box of the drawn pose (green) it fires a line from the host's eye at the box centre and reads the engine's `iHitgroup` (`UTIL_TraceLine`, `dont_ignore_monsters`); prints `TFHITBOX probe player=<n> box=<i> want=<group> got=<group|miss>` and a summary `TFHITBOX probe-sum player=<n> boxes=<n> match=<n> other-group=<n> miss=<n>`. This is the numeric evidence, independent of the screenshot timing.
- For screenshots of a moving player the run uses `sys_timescale 0.05` around the snapshot (the frozen-time technique of P15ck.10).
- Real game: nothing (the file is empty without `TF_DEV_TESTS`).

## Tests to define

- `client/tf_armour_selftest.cpp`:
  - **`TestArmourPenetrationTable` (new):** every registry weapon of class pistol, shotgun, rifle, marksman rifle, sniper rifle or SMG has exactly one row (fails for a gun with none, so every new gun must add one); the rows pin all 26 values of the table above (ratio, `csWeapon`, `source`), and the six twins are `CsTwin` with the named twin; no row for the grenades, the knife, the shield, the C4, the tool and the dev weapons (the test prints the list it skips); `RatioFor` of an id with no row (0, -1, 9999, a grenade) is 1.0; every ratio is in (0, 2] so the share is never above the whole damage; no duplicate weapon id.
  - **`TestArmourHitsToKill` (new):** with the real per-weapon damage at 20 m (`tf_ballistics::DamageAtDistance` of each gun's bullet row) on 100 HP + 100 Kevlar, chest (group 2): AK-47 4, M4A1 5, P90 8 (the proposal's CS counts), and every other gun the CS count for its damage (the test computes the expectation from the CS formula written independently in the test: `health share = 0.5 x CS ratio`, wear `0.5 x the rest`); unarmoured hits unchanged; the shotgun row counts one pellet as one hit; a head hit without a helmet ignores the armour; the hit that uses up the last armour points gives the rest to health; `HitsToKill` returns `cap` for 0 damage.
  - **Existing case that changes (confirmed by the human with Q12, 2026-12-29):** `TestArmourPenetration` ("1.0 for every registry weapon", P15bv.3 Q-PEN) is **replaced** by `TestArmourPenetrationTable`. Every `Absorb` / `HealthShare` case that passes `1.0` explicitly (the CS model, the damage kinds, melee 0.90, explosion 0.98, concussion) is unchanged and keeps passing.
- `server/tf_armour_test.cpp` (`tf_test_armour`, test build):
  - **Changed stage `penetration`:** the attacker holds a real gun (the stage gives the host `weapon_ak47`, then `weapon_hkusp`) and hits a Kevlar bot in the chest through the real bullet path; ok when health lost = damage x the table's share (AK-47 0.775, USP 0.5) and the armour wear is the CS wear; the `penetration-hook` line now prints the table's value for the weapon in hand.
  - **New stage `hitstokill <weapon code> [helmet] [head]`:** gives the host that gun, a full-health Kevlar bot stands at 20 m; the host's shots are fired by the stage on the chest (or the head) until the bot dies; ok when the hits equal `HitsToKill` for that gun; run in single-player (an NPC target is not armoured, so the SP run uses the host as the victim of a scripted attacker, as the existing SP stages do) and multiplayer.
- **Evidence table:** `tf_test_armour hitstokill` for every gun (26), SP and MP, written as a table (gun, class, twin, damage at 20 m, hits before (1.0) and after, CS count).
- **R7 evidence:** screenshots (front and side) of a human player and a bot standing, running, crouched and crouch-walking with `tf_dev_hitboxes`, and the `tf_dev_hitboxes_probe` summaries for the same eight cases. If the probe shows misses or other groups for a pose, the evidence says which boxes and by how much, and the human is told (the fix is not in this task).

## Files to create / change (PrimeXT)

- Create: `game_shared/weapons/tf_armour_penetration.{h,cpp}`, `server/tf_hitbox_debug.cpp`.
- Change: `game_shared/tf_armour.{h,cpp}` (`PenetrationFor` forwards to the table; `HitsToKill`), `client/tf_armour_selftest.cpp`, `server/tf_armour_test.cpp`, `server/CMakeLists.txt` (`tf_hitbox_debug.cpp`), `server/tf_shield_server.h` (expose `PosePlayer` if it is file-local today), `TACTICAL_FORCE.md` section "Armour: the Counter-Strike model and the helmet (P15bv.3)" (the per-weapon table, the twins; the full rule text and CLAUDE.md come in task 44).
- `hl`: gitlink bump; evidence under the task folder (small images only, never committed large screenshots).

## Contract summary

```cpp
// game_shared/weapons/tf_armour_penetration.h
namespace tf_armour_penetration { enum class Source : unsigned char { CsWeapon = 0, CsTwin }; struct Row { int weaponId; float ratio; const char *csWeapon; Source source; };
	const Row *Find( int weaponId ); int Count( void ); const Row &At( int i ); float RatioFor( int weaponId ); }
// game_shared/tf_armour.h
float PenetrationFor( int weaponId );	// P15ct.2 (H92): the CS armour ratio of the weapon (its twin for a TF-only gun), 1.0 without a row
int HitsToKill( float damagePerHit, float health, float armour, tf_loadout_choice::ArmorKind kind, int hitgroup, float penetration, tf_damage_kind::Kind damageKind, int cap = 100 );
```

## Done when

`tf_armour_selftest` (with the new table test) and the `tf_test_armour` stages pass in SP and MP; the hits-to-kill table matches the CS counts for every gun; the hit-box screenshots and probe summaries are in the evidence (a mismatch reported to the human); unchanged: explosion 2 %, concussion none, melee 10 %, unarmoured hits, hit-group multipliers, range falloff, the shield, the bots' armour chances; clean x64 real and test builds; real-build smoke run clean; PRs merged, `tf-base` tagged, gitlink bumped.
