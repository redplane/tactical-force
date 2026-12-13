# Goal: P15ba - VIP assassination on as_ maps

Status: **APPROVED by the human on 2026-12-13.** Open questions: **16 of 16 resolved.**
Feature list: `../features.md` (P15ba, F15ba.1-F15ba.6). Task folders: `p15ba1-...` to `p15ba6-...` in this sprint.
Feature split approved by the human on 2026-12-13 (with both added assumptions: VIP leaving mid-round
= Rebel win; the weapon ban is multiplayer only).
Planning location: repo files in `plans/2026-12-14_2026-12-18/` (next sprint, Monday 2026-12-14 to
Friday 2026-12-18). This task folder is `p15ba-vip-assassination/`; the features and sub-task folders were split
after the human answered every question and approved this goal (2026-12-13).

## Request (verbatim, from the human)

> In counter strike, there is a gameplay named Vip assasination (as_ map). Bring the as map from the
> condition zero game: C:\Games\Counter-Strike Condition Zero\cstrike\maps
> I want that:
> - A player in Special force will be chosen as VIP (Vip model could be found at:
>   C:\Games\Counter-Strike Condition Zero\cstrike\models\player\vip)
> - Vip will be equiped with Ballistic shield and desert eagle with 200 Armor. Vip can have 1
>   explosive and 1 flashbang
> - Vip cannot choose inventory slot, cannot drop weapon, cannot pickup weapon
> - Once vip is dead, Special Force loose the game
> - Once vip is escaped, Special Force win the game
> - Once all Rebel killed, Special Force win the game
> - Shields, explosive grenades and sniper are forbidden, no one can equip (even they are in the
>   inventory)
> - Waypoint could be downloaded at: https://github.com/CCNHsK-Dev/SyPB_Waypoint for Bot

## Goal

Add Counter-Strike's VIP assassination game mode to Tactical Force so that as_ maps (starting with
Condition Zero's `as_oilrig`) are playable: each round one Special Force player is the VIP, heavily
armoured and protected by a ballistic shield and a Desert Eagle; Special Force wins by getting him to
the escape zone or by killing every Rebel, the Rebels win by killing him. Shields, explosive grenades
and sniper rifles are banned for everyone else so the round is about escorting and hunting the VIP,
not long-range picks or shield walls. Bots must be able to play the map (SyPB waypoints).

## Facts already known (checked in the repo and the CZ install)

- The CZ maps folder holds one as_ map: `as_oilrig.bsp` (with `as_oilrig.nav`, `as_oilrig.txt`).
  The VIP model is `models\player\vip\vip.mdl` in the CZ `cstrike` folder.
- Teams are Rebel and Special Force. The game modes today are Classic, BombDefuse, TeamDeathmatch,
  FreeForAll, Elimination; as_ maps are already detected as a known-but-missing mode (VIP).
  fy_/aim_/cs_/de_ maps play team rounds (P15az.7).
- The ballistic shield (P15az.5), the Desert Eagle (P15ay.1), the M61 explosive grenade, the
  flashbang and the loadout catalogue exist. Sniper/marksman weapons in the game today: AWP, Scout,
  Dragunov, AR-10 (the AUG A1 and SG552 have scopes but are assault rifles).
- The game's armour cap today is 100 (stock Half-Life battery cap).
- Assets (map, VIP model, waypoints) are third-party: they reach a dev install only through
  `scripts\import-dev-assets.bat` and are never committed.

## Scope & assumptions

In scope (subject to the answers below):
- An as_ map loads and plays VIP rounds in multiplayer, with `as_oilrig` imported from CZ.
- VIP selection, VIP model, VIP equipment and 200 armour, VIP restrictions (no slot choice, no drop,
  no pickup).
- Round-win rules: VIP killed -> Rebels win; VIP escaped -> Special Force wins; all Rebels dead ->
  Special Force wins.
- The weapon ban on as_ maps (shields, explosive grenades, snipers) for everyone except the VIP.
- SyPB waypoints for `as_oilrig` imported for bots, and bots that can play the mode.

Assumed out of scope unless the human says otherwise: other as_ maps (CS 1.6 `as_tundra` etc.), the
CS money/buy system, VIP-specific voice lines, a CS-style VIP scoreboard column beyond a marker,
changing the engine.

## Constraints that affect the stack

- Windows x64, stock Xash3D FWGS (no engine change), PrimeXT game code.
- SP/MP parity rule: every gameplay rule behaves the same in SP and MP, except bots are MP only.
  A team-round VIP mode is inherently multiplayer (see Q11).
- Third-party content (CZ map, CZ model, GitHub waypoints) only via `import-dev-assets.bat`; the CZ
  map may need entities or textures that Tactical Force does not have (see Q14).
- Anti-wallhack culling (P13q) stays: the VIP's position is not sent to human clients that cannot
  see him (relevant to a radar marker, Q15).

## Open questions

Each has a recommended default; answer "default" to accept it.

- [x] **Q1. VIP vs the ban (contradiction).** The VIP carries a shield and 1 explosive grenade, but
  shields and explosive grenades are banned for everyone. *Recommended:* the ban applies to everyone
  except the VIP.
  **Answer (human, 2026-12-13):** recommended default approved as written.
- [x] **Q2. Which weapons are "sniper".** *Recommended:* AWP, Scout, Dragunov and AR-10 (the AUG A1
  and SG552 stay allowed: they are assault rifles with a scope).
  **Answer (human, 2026-12-13):** recommended default approved as written.
- [x] **Q3. A banned weapon already in a player's inventory or loadout.** *Recommended:* on an as_
  map a player spawns without it (the slot stays empty, no replacement), it cannot be picked up from
  the ground or the armoury, and the loadout menu shows it as unavailable on as_ maps. (Alternative:
  he keeps it but cannot draw it.)
  **Answer (human, 2026-12-13):** recommended default approved as written.
- [x] **Q4. Round timer runs out, VIP alive and not escaped.** *Recommended:* Rebels win (as in CS).
  **Answer (human, 2026-12-13):** recommended default approved as written.
- [x] **Q5. All Rebels dead.** Confirm Special Force wins at once, even if the VIP has not escaped.
  *Recommended:* yes (as requested).
  **Answer (human, 2026-12-13):** recommended default approved as written.
- [x] **Q6. VIP is the last Special Force player alive.** *Recommended:* the round goes on until he
  dies, escapes, or every Rebel is dead, or time runs out (no early end).
  **Answer (human, 2026-12-13):** recommended default approved as written.
- [x] **Q7. How the VIP is chosen.** *Recommended:* CS-style rotation: each round the next Special
  Force player in join order becomes the VIP; humans and bots alike.
  **Answer (human, 2026-12-13) - CHANGED from the recommendation:** the VIP is picked **at random**
  among the Special Force players at the start of each round, humans and bots alike (no rotation).
- [x] **Q8. Can a bot be the VIP?** *Recommended:* yes (so a bot-filled server works); a bot VIP
  heads for the escape zone.
  **Answer (human, 2026-12-13):** recommended default approved as written.
- [x] **Q9. No Special Force player (empty team).** *Recommended:* no VIP; the round plays as plain
  team elimination until someone joins Special Force, picked at the next round start.
  **Answer (human, 2026-12-13):** recommended default approved as written.
- [x] **Q10. "Cannot choose inventory slot".** *Recommended:* the VIP cannot open or change his
  loadout (menu and quick keys locked for the round), but he can still switch in hand between
  shield + Desert Eagle (held together), the explosive grenade and the flashbang. (Alternative: he
  holds shield + Deagle only and cannot switch at all; then the grenades could never be thrown.)
  **Answer (human, 2026-12-13):** recommended default approved as written.
- [x] **Q11. Single-player.** *Recommended:* VIP mode is multiplayer only (it needs two teams and
  bots); an as_ map started in SP plays as a normal SP map with NPCs and no VIP rules.
  **Answer (human, 2026-12-13):** recommended default approved as written.
- [x] **Q12. VIP equipment details.** *Recommended:* the VIP's own loadout profile is ignored; he
  gets exactly ballistic shield, Desert Eagle with full spare ammo, 1 M61, 1 flashbang, 200 armour
  (the 100 cap is raised only for the VIP), and the knife (every loadout keeps a melee weapon; it
  cannot be dropped anyway). (Alternative: no knife.)
  **Answer (human, 2026-12-13):** recommended default approved as written.
- [x] **Q13. Escape.** *Recommended:* the VIP escapes when he enters the map's VIP escape zone
  (`func_vip_safetyzone`); only the VIP can escape; after escaping the round ends at once.
  **Answer (human, 2026-12-13):** recommended default approved as written.
- [x] **Q14. as_oilrig import.** *Recommended:* import as_oilrig as is through
  `import-dev-assets.bat`; CZ-only entities that Tactical Force does not support (for example the
  CZ hostage/bot nav data) are ignored, and the map is judged playable from screenshots. Missing
  textures or models get their own follow-up task.
  **Answer (human, 2026-12-13):** recommended default approved as written.
- [x] **Q15. HUD and feedback.** *Recommended:* first cut has a round-start message naming the VIP,
  a VIP marker on the scoreboard, a round-end message ("The VIP has escaped" / "The VIP has been
  assassinated" / existing team-wiped messages) and the VIP model so he is recognisable; no radar
  marker for now.
  **Answer (human, 2026-12-13):** recommended default approved as written.
- [x] **Q16. Bot behaviour (first cut) and waypoints.** *Recommended:* import the SyPB waypoint for
  as_oilrig from the given repo via `import-dev-assets.bat` (never committed). Bots: a bot VIP walks
  the waypoint route to the escape zone; Special Force bots escort or move toward the zone; Rebel
  bots hunt and fight as in team rounds, preferring the VIP as a target. Smarter tactics later.
  **Answer (human, 2026-12-13):** recommended default approved as written.
