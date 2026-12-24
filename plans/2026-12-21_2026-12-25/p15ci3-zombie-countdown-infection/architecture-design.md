# P15ci.3: The Zombie round (countdown, first zombies, infection, win): architecture design

- **Task:** P15ci.3 (`plans/2026-12-21_2026-12-25/p15ci3-zombie-countdown-infection/`).
- **Depends on:** P15ci.1, P15ci.2. P15ci.5 and P15ci.6 read the phase, the counts and the infection events.
- **Branches:** fork `tf/p15ci3-zombie-countdown-infection` from P15ci.2's tag; hl `features/p15ci3-zombie-countdown-infection`.
- **Status: ready.** Z5-Z7, Z10-Z19 and Z34 answered by the human 2026-12-24 (Z14 and Z17 changed from the recommendation; the rest as recommended).
- **Author:** architect agent, 2026-12-24. Code read at fork `2e89c58b` (`tf-base-347`). No production code.

## Goal

The Zombie round's own clock inside the team round: a 20 s countdown with sounds, the random first zombies, infection by every hit of the zombie's hand
(armour ignored), the damage rules between the sides and the round decision with its sounds, scores and kill cam.

## Findings

- `ApplyMeleeDamage` (`server/tf_player_melee.cpp:118-160`) is the one path of every knife hit; it forces `m_LastHitGroup = HITGROUP_GENERIC`
  for a flesh hit (P15as: a slash does the same everywhere). Z14 as answered needs no hit group (every hit infects), so that line is untouched.
  P15cg.7's `MeleeKillsAtOnce` is the precedent for a game-play hook at that point.
- `CTeamRoundModeBase` has the phases Idle / Freeze / Live / Ended and the late-joiner rule (a joiner in the first 20 s of a round spawns at once):
  the countdown is a sub-phase of Live.
- `CHalfLifeMultiplay::DeathNotice` (`multiplay_gamerules.cpp:526`) writes the DeathMsg; an infection needs a DeathMsg without a death.
- The mission-result images (P15h) and the win sounds are per mode (`OnRoundEnded`).

## Decisions

| # | Decision |
|---|---|
| D3.1 | **Sub-phase.** `tf_zombie_rules::ZPhase { Countdown, Waiting, Live }`. Live starts with `Countdown`, `kCountdownSeconds` 20; at 0: `Waiting` while fewer than `kMinPlayersToStart` 2 living players on the sides, else the selection and `Live`. `ZombieCounts::selected` = phase Live. The round clock runs from the round start (Z5: it includes the countdown). |
| D3.2 | **Countdown sound (Z10).** `CountdownSoundFor( secondsLeft )`: 10..1 -> `sound/zombie/countdown/<n>.wav`, else nullptr; played to every client once per whole second (`CLIENT_COMMAND`-free: an `EMIT_SOUND` to each client's own entity on `CHAN_STATIC`, ATTN_NONE, so spectators hear it too). Centre text through `TFZombie` (`phase`, `countdown`) drawn by `tf_zombie_hud`: "Zombies appear in N", "Waiting for players". |
| D3.3 | **Selection (Z12).** `FirstZombieCount( living )` = 1 (<= 8), 2 (9-15), 3 (16-29), 4 (>= 30); 0 when living < 2. `PickFirstZombies( candidates, n, previous, roll[] )`: a uniform pick without repeats, skipping the previous round's first zombies while enough others remain. `FirstZombieHealth( classHealth, bonusPerPlayer, max, livingPlayers, pickedSoFar )` = min( classHealth + bonus x ( livingPlayers - 1 - pickedSoFar ), max ) (Z13; 10 players: 2500 + 9000 -> 8000). `Zombify( ..., why "first" )`. Log `TFZOMBIE select living=<n> count=<k> picked=<ids>`. |
| D3.4 | **Infection (Z14).** In `ApplyMeleeDamage`, before the damage: `tf_zombie_server::OnMeleeHit( attacker, target )` returns `Handled` and the hit does no damage when attacker is a zombie and target a living human in phase Live. Human 2026-12-24: **armour never prevents infection**: every zombie hit (slash or stab, any hit group, armoured or not, helmet or not) infects at once; there is no armour removal step and no helmet rule. Pure `InfectsOnHit( phaseLive, attackerZombie, targetLivingHuman )` (true only when all three hold). The victim's armour is not touched before the infection (Zombify then sets it to 0, D3.5). Blood and the hand hit sound play. Before the selection a zombie cannot exist; a human never infects. |
| D3.5 | **The infection itself (Z15, Z16).** `Infect( attacker, victim )`: `Zombify( victim, Classic, classHealth, "infect" )`; the `TFZombie`-driven infected sound to him, an appear sound to everybody; DeathMsg infector -> victim with the weapon name `zombie_infect` (a HUD kill icon from the hand, P15ci assets) and no death: `pev->frags` of the infector +1, the victim's deaths unchanged; the radar / kill feed treat it as an event, not a kill (no kill mark, no kill cam). Log `TFZOMBIE infect attacker=<a> victim=<v> armour=<before> kind=<slash|stab>`. The last human infected ends the round at once (D3.7). |
| D3.6 | **Damage between sides (Z17, Z18).** `CZombieMode::FPlayerCanTakeDamage`: same side -> false (whatever `mp_friendlyfire`; a human's grenade never hurts a human, a zombie never hurts a zombie), a zombie by a human: true for bullets, the knife and **every grenade** (human 2026-12-24, Z17): the frag grenade through the P15cd.2 explosion rule (up to 150 HP, 8 m) and the flashbang (D3.6a); a human by a zombie: only through D3.4 (any other zombie damage, none exists, is refused). Knock-back: unchanged (P15cd.3). The reference's block of all grenade damage is not used. Self-damage and the world: unchanged (a human killed by a fall is dead, waits). |
| D3.6a | **The flashbang against a zombie (Z17, decided 2026-12-24).** Its existing damage, unchanged and no zombie multiplier: up to `FLASHBANG_MAX_DAMAGE` 15 HP at the blast, linear to 0 at `FLASHBANG_BLAST_RADIUS_M` 15 m, reduced by walls (the P15al path curve in `server/tf_player_grenade.cpp:266-307`), damage kind Concussion (`DMG_CONCUSSION`). **Armour (P15cd.2):** concussion is never absorbed and wears no armour; a zombie has armour 0 anyway (D3.5), so the armour rule changes nothing here. **Knock-back (P15cd.3):** concussion pushes 0 u/s, so a flashbang never moves a zombie. **Blind:** unchanged, a zombie (human or bot) who sees it is blinded as anybody. **Healing:** the hit counts as "hurt" (P15ci.2 D2.6: no healing for 3 s). In numbers: 15 HP is 0.6 % of a Classic zombie's 2500, so the flashbang remains a blinding tool whose damage is small; the frag grenade (150 HP) is the damage grenade. The kill feed credits a zombie finished by a flashbang to its thrower with the flashbang icon. If the human wants the flashbang to matter as damage, the one change is a zombie-only multiplier row; none is added now. Log `TFZOMBIE grenade victim=<v> kind=<frag|flash> dmg=<d>`. |
| D3.7 | **Round end (Z7).** `DecideZombie` (P15ci.1) with `selected`; the mode calls `CheckRound` right after an infection, a death and a disconnect, so the last infection ends the round in its frame; an infection and the clock in the same frame: the infection wins (checked first). `OnRoundEnded`: the side's win sound (`sound/zombie/win_zombie.wav` / `win_human.wav`) and the mission-result image `zombie_win` / `human_win` (P15h path); `TFROUND` line `winner=<zombie|human> why=<humans-infected|zombies-eliminated|time-up>`. |
| D3.8 | **Respawn and joiners (Z6, Z8).** `FPlayerCanRespawn`: the base rule (dead wait; a joiner in the first 20 s, which is the countdown, spawns as a human); a joiner in phase Waiting also spawns (the selection has not happened). |
| D3.9 | **Score and kill cam (Z19).** The team score counts round wins per side; `FragDelta`: +1 for a human killing a zombie (the HL default), the infection adds +1 (D3.5), zombie kills nothing else. Kill cam: unchanged for deaths (a killed zombie, a human killed by the world), none for an infection; the final kill cam when the round ends by a death (the last zombie). |
| D3.10 | **Disconnect.** A first zombie who leaves during the selection frame is replaced at once (`PickFirstZombies` again); the last zombie leaving ends the round (Humans / ZombiesEliminated); the last human leaving ends it (Zombies / HumansInfected). |

## Database changes / API changes / Environment variables

None.

## Contract

```cpp
// game_shared/tf_zombie_rules.h (adds)
enum class ZPhase : unsigned char { Countdown = 0, Waiting, Live };
constexpr int kCountdownSeconds = 20, kCountdownSoundFrom = 10, kMinPlayersToStart = 2;
const char *CountdownSoundFor( int secondsLeft );		// 10..1 -> "zombie/countdown/<n>.wav"; else nullptr
int FirstZombieCount( int living );				// 0 (< 2), 1, 2, 3, 4
int PickFirstZombies( const int *candidates, int n, int count, const int *previous, int nPrevious, const float *rolls, int *out );
int FirstZombieHealth( int classHealth, int bonusPerPlayer, int healthMax, int livingPlayers, int pickedSoFar );
bool InfectsOnHit( bool phaseLive, bool attackerZombie, bool targetLivingHuman );	// Z14 (2026-12-24): every hit, armour and hit group ignored
// Z17 (2026-12-24): may this damage of a human hurt a zombie? bullet, melee, explosion and concussion (every grenade): true; other: the HL default
bool HumanDamageHurtsZombie( tf_damage_kind::Kind k );

// server/tf_zombie_server.h (adds)
enum class MeleeHit : unsigned char { NotHandled = 0, Handled };
MeleeHit OnMeleeHit( CBasePlayer *attacker, CBaseEntity *target );
void Infect( CBasePlayer *attacker, CBasePlayer *victim );
tf_zombie_rules::ZPhase Phase( void );
int CountdownLeft( void );
```

## Files to create / change (fork)

- `game_shared/tf_zombie_rules.{h,cpp}`; `server/gamerules/tf_zombie_mode.{h,cpp}` (sub-phase, selection, `FPlayerCanTakeDamage`, `CheckRound`
  calls, `OnRoundEnded`, `FragDelta`); `server/tf_zombie_server.{h,cpp}` (`OnMeleeHit`, `Infect`, sounds, DeathMsg); `server/tf_player_melee.cpp`
  (the hook before the damage); `server/gamerules/multiplay_gamerules.cpp` (a DeathMsg helper without a death);
  `client/tf_zombie_hud.cpp` (centre text), the HUD kill icon entry `zombie_infect` (`sprites/hud.txt` row of the mod content).
- Tests: `client/tf_zombie_selftest.cpp`, `server/tf_zombie_test.cpp`. hl: `scripts/import-dev-assets.bat` (countdown 1-10, infected male / female,
  appear 1-5, SoldierWin / ZombieWin, the two win images; Z34), plan, evidence.

## Tests to define

Client `tf_zombie_selftest`: `TestCountdownSound` (20..11 nullptr, 10..1 the paths, 0 and -1 nullptr); `TestFirstZombieCount` (0, 1, 2, 8, 9, 15,
16, 29, 30, 32); `TestPickFirstZombies` (no repeats, previous skipped when enough remain, all previous when nothing else, count above the
candidates clamped); `TestFirstZombieHealth` (2 players 3500, 10 players 8000 cap, picked-so-far lowers it, never below the class health);
`TestInfectsOnHit` (the 8 combinations of the three inputs: only all-true infects); `TestHumanDamageHurtsZombie` (bullet, melee, explosion,
concussion true); `TestDecideZombie` selected rows (P15ci.1
adds the rest).

Server `tf_test_zombie round` (test build; dev cvars `tf_dev_zombie_countdown <s>` and `tf_dev_zombie_pick <player>`): countdown lines 20 -> 0,
sounds logged at 10..1 only; with 6 living one zombie, with 10 two; a bot with Kevlar + Helmet (100) hit once on the body -> infected at once
(log `armour=100`), an unarmoured bot hit by a stab -> infected; a flashbang at 2 m of a zombie -> damage 13 +- 2 (walls aside), armour untouched,
no push (velocity change 0), blinded; a frag at 2 m -> damage of the P15cd.2 explosion rule; a human's frag next to a human -> no damage; the last human infected -> `TFROUND winner=zombie why=humans-infected` in the same frame; a zombie killed by
a human -> no respawn; the clock -> `winner=human why=time-up`.

Existing tests that must change: none.

## Evidence (test build, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch)

1. Screenshots of the countdown at 15 and 10 and the selection moment; the `TFZOMBIE select` lines with 6 and 10 players.
2. A log of an armoured hit and an unarmoured hit (both infect at once), with kill-feed screenshots; a flashbang and a frag on a zombie
   (`TFZOMBIE grenade` lines, the zombie's health before and after, the flash on screen).
3. One round won by each side (`TFROUND`), the last-human infection ending a round, a late joiner during the countdown and one after it.
4. Real-build smoke; single-player smoke unchanged.

## Done when

Self-tests and `tf_test_zombie round` pass; the evidence above; builds and smoke runs clean.
