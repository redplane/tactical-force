# Features, sprint 2026-12-07 to 2026-12-11

Other tasks of this sprint (P15af) keep their scope in their own folders. Add new features below; do not
rewrite existing entries.

## P15ai: M3 shotgun, new model, named 14-animation shotgun set, m-3 asset names

- **Priority:** Must. Single task, no open dependency (builds on merged P15u, P15r, P12d, P14l, P13p, P15ac).
- **Goal:** `p15ai-m3-shotgun-named-anims/goal.md` (approved by the human 2026-12-07).
- **User story:** As a player, I want the M3 to use the new right-handed model whose animations match the gun's state
  (empty or not, and how the reload started), so that the shotgun looks and handles like a real pump shotgun, the same
  in single-player and multiplayer.
- **Acceptance criteria (summary; the full list is in `p15ai-m3-shotgun-named-anims/description.txt`):**
  - Given a dev install, then the M3 uses `models/weapons/m-3/{v,p}_m-3.mdl`, `sound/weapons/m-3/m-3.wav`,
    `dryfire_m-3.wav` and `sprites/weapons/m-3/`; the pump and insert-shell sounds keep their old paths; the class stays
    `weapon_m3` and its data file `weapon_m3.json`.
  - Given a non-empty / empty M3, then idle, draw, shoot and holster use the normal / `_empty` sequences, found by name.
  - Given a reload, then `start_reload` or `start_reload_empty` plays by the shell count at reload start, `insert` per
    shell, and `end_reload` or `end_reload_empty` by that same latched count, however the reload ends (full, out of
    spare shells, interrupted by the trigger).
  - Reload stage lengths follow the model; no chamber round; XM1014, ammo and gameplay numbers unchanged.
  - The same in single-player and multiplayer: reload from empty, top-up, interrupted, and with another weapon carried.
- **Out of scope:** renaming the class, data file, ammo or level-editor labels; new sounds, sprites or p_ model; the
  XM1014.

## P15ak: XM1014 shotgun, new model, named 14-animation shotgun set, xm-1014 asset names

- **Priority:** Must. Asked by the human 2026-12-08 ("bring the new xm1014 to xm-1014 in this game"), done directly (no
  product-owner / architect gate, by the human's choice), on the P15ai M3 template.
- **Goal:** the XM1014 uses the human's right-handed v_ model (`skins\build_xm-1014\v_xm-1014.mdl`) on the 14-animation
  shotgun set, with the asset code `xm-1014`; the class `weapon_xm1014`, its data file, ammo and gameplay numbers stay.
- **Record:** `p15ak-xm1014-shotgun-named-anims/implementation-plan.md`.

## P15al: flashbang effective range 15 m

- **Priority:** Must. Asked by the human 2026-12-08 ("raise the flashbang's effective range to 15 meters"); description.txt waived by the human's choice (only the final result matters). The M61 keeps 8 m.
- **Goal:** `FLASHBANG_BLAST_RADIUS_M` is its own 15 m (flash, ears and damage fall linearly to 0 at 15 m), the same in single-player and multiplayer.
- **Record:** `p15al-flashbang-range-15m/architecture-design.md`, `p15al-flashbang-range-15m/implementation-plan.md`.

## P15an: MAC-10, new models, named 11-animation set, mac-10 asset names

- **Priority:** Must. Asked by the human 2026-12-08 ("Mac-10 model has been updated ... update the game", then "rename mac10 (folder & file name) to mac-10"), done directly (no product-owner / architect gate), on the P15ak / P15am template.
- **Goal:** the MAC-10 uses the human's right-handed v_ and p_ models (`skinsuild_mac10`) on the named 11-animation set, with the asset code `mac-10`; the class `weapon_mac10`, its data file, ammo and gameplay numbers stay; the back and ground rows are redone for the new p_ model.
- **Record:** `p15an-mac10-named-anims/description.txt`.

## P15aq: inventory loadouts (profiles of 3 loadouts, set up in the menu and with B, given by the server at spawn)

- **Priority:** Must. Asked by the human 2026-12-09; goal approved the same day with the answers to Q1-Q14.
- **Goal:** `p15aq-inventory-loadouts/goal.md` (approved by the human 2026-12-09). Human decision recorded there: the
  engine may be edited for this feature (menu / VGUI side only, as small as possible); CLAUDE.md and the agents'
  "Project wiring" blocks must be updated when that change lands.
- **Build order:** F15aq.1 -> F15aq.2 -> F15aq.3 (each depends on the earlier ones).
- **Answered 2026-12-09 (OQ-A):** in bomb defuse every round start strips every human player and gives their loadout;
  survivors no longer keep picked-up weapons (bots unchanged; MP only, SP has no rounds).
- **Answered 2026-12-09 (OQ-C):** any weapon act since the spawn (shot, dry fire, reload, pin, throw, C4 plant attempt,
  zoom, fire-mode switch) locks the B change until the next spawn (a latch); weapon switches do not (assumption).
- **Still open (non-blocking, assumptions in goal.md):** OQ-B modes that allow B (assumed: all),
  OQ-D the C4 survives a strip, OQ-E SP level change / saved game is not a new game, OQ-F profile limits, OQ-G B-screen
  details.

### F15aq.1: the server equips a player with their chosen loadout (`p15aq1-loadout-server-equip/`)

- **Priority:** Must. **Depends on:** none.
- **User story:** As a player, I want my selected loadout sent to the server when I join and given to me with full
  ammo every time I spawn, so that I start each game with the weapons I chose, the same in SP and MP.
- **Acceptance criteria (summary; full list in `description.txt`):**
  - Given a selected loadout, when the player joins (SP or MP), then the server knows it; it is remembered between
    sessions.
  - Given an unknown, wrong-slot, dev, C4 or melee weapon, then that slot is empty, the player is told, the rest is kept;
    a malformed loadout counts as empty.
  - Given a spawn or a new game in any mode, then the player's weapons are stripped (never dropped) and the loadout is
    given with a full carry (full magazine, full reserve, 2 of each grenade); empty slots, an empty loadout or no
    profile give nothing (no USP default for human players).
  - Given a bomb-defuse round starts (every round), then every human player, survivor or not, is stripped and given
    exactly their loadout; picked-up weapons do not carry over (MP only; bots keep today's rule).
  - Bots and NPCs unchanged; drops, pick-ups and the death drop unchanged; the same in SP and MP.
- **Out of scope:** the menu screen, the B change, melee weapons, server limits, engine changes.

### F15aq.2: profiles and the two-panel loadout screen in the menu (`p15aq2-loadout-profiles-menu/`)

- **Priority:** Must. **Depends on:** F15aq.1.
- **User story:** As a player, I want a menu screen where I create profiles and fill each profile's 3 loadouts from a
  catalogue of the game's weapons, so that I set up my weapons once and get them every time I join.
- **Acceptance criteria (summary):**
  - A menu entry opens the screen before joining; profiles can be created, renamed, deleted and selected.
  - Left panel: tabs 1-3, rows primary, secondary, melee (shown, locked), explosive and flash grenade, each with Remove.
  - Right panel: every real-game weapon by name, filters All / Primary / Secondary / Melee / Grenade, a "Loadout N" mark;
    a weapon only goes into a slot of its kind; the same weapon may be in several loadouts.
  - Every change is saved at once and survives a restart; unreadable saved data is reported, never a crash.
- **Out of scope:** weapon pictures, class badges, details; in-match change; buying.

### F15aq.3: choose another of the 3 loadouts in a match with B (`p15aq3-loadout-ingame-change/`)

- **Priority:** Must. **Depends on:** F15aq.1, F15aq.2.
- **User story:** As a player who has just spawned, I want to press B and switch to another of my 3 loadouts and get
  its weapons at once, as long as I have not started fighting.
- **Acceptance criteria (summary):**
  - B opens the loadout screen over the game (the profile selected at join), read-only for contents (human,
    2026-12-09): no Remove button, no placing weapons, no profile changes; only the choice of loadout 1-3.
  - A change applies at once (strip, then give) only if the mode allows it, the player has not used a weapon since
    spawning (any shot, dry fire, reload, pin, throw, C4 plant attempt, zoom or fire-mode switch locks it until the
    next spawn; a weapon switch does not), is within 10 m (393.7 u) of their spawn point and is alive; the server
    decides. A locked screen says "Locked: you have used a weapon".
  - Otherwise the screen says why and the chosen loadout number is used from the next spawn.
  - The same in SP and MP; bots never use it.
- **Out of scope:** editing loadout contents or profiles in a match (menu only), buy time, money, melee.

## P15as: melee weapons, starting with the knife (slash, charge-and-release stab, loadout, bots, fy_/aim_ knife spawns)

- **Priority:** Must. Asked by the human 2026-12-09; goal approved the same day with the answers to Q1-Q16.
- **Goal:** `p15as-melee-knife/goal.md` (approved by the human 2026-12-09; "I only care about the final result").
- **Fixed by the human (architecture):** a melee base class `CPlayerBaseMelee` that almost every melee weapon inherits;
  `CPlayerMeleeKnife` inherits from it; `CPlayerBaseMelee` carries a **droppable** property, the knife is not
  droppable.
- **Build order:** F15as.1 -> F15as.2 and F15as.3 (independent of each other, may run in parallel) -> F15as.4 (needs
  F15as.1 and F15as.3) -> F15as.5 (needs F15as.3; its bot evidence is richer after F15as.4).
- **Decided by the human 2026-12-09 (both former open points, defaults accepted):** O1, the weapon-switch lock after
  a slash lasts the whole 1.2 s slash animation and a switch pressed during it is queued; O2, the auto-select and
  spawn order is primary > secondary > knife > C4 > grenades (in bomb defuse with an empty loadout the knife is in
  hand and the C4 carried). Details in `p15as-melee-knife/goal.md`. Nothing is still open.

### F15as.1: the melee base and the knife, draw / holster / slash (`p15as1-melee-base-knife-slash/`)

- **Priority:** Must. **Depends on:** none.
- **User story:** As a player, I want a knife I can draw and slash with like the Counter-Strike knife, so that I
  have a close-quarters weapon that never runs out of ammo.
- **Acceptance criteria (summary; full list in `description.txt`):**
  - The knife exists (reached with `give` / the test-build give command, and via `game_player_equip` `weapon_knife`),
    sits in HUD slot 3, is drawn with `draw`, idles with `idle`, holsters with `holster`, shown in the hand in third
    person and nowhere on the body when not in hand.
  - Primary attack slashes: 35 damage to the first player, NPC or breakable within 1.2 m (48 u), a hull check so a
    near-miss still connects, 0.4 s to the next slash after a hit, 0.35 s after a miss, flesh / wall sounds and a wall
    decal; no backstab, no body-part multiplier; armour reduces it like a bullet.
  - A weapon switch is refused while a slash is playing; the knife cannot be dropped (G does nothing) and is never
    dropped on death; the droppable property exists on the melee base and a droppable melee weapon drops like a gun.
  - Full run speed with the knife in hand (147.5 u/s), no accuracy, rate-of-fire or chamber rule; the 6-sequence
    melee animation set is found by name and a self-test fails if the installed model misses one.
  - The same in SP and MP.
- **Out of scope:** the stab (F15as.2), the loadout and spawn (F15as.3), bots (F15as.4), fy_/aim_ (F15as.5).

### F15as.2: the knife stab: hold to wind up, release to thrust, release early to cancel (`p15as2-knife-stab/`)

- **Priority:** Must. **Depends on:** F15as.1.
- **User story:** As a player, I want to wind up a stab by holding secondary attack and thrust when I let go, with
  the damage depending on distance and on how far the thrust had got, and to back out by letting go early, so that a
  stab is a deliberate, powerful, cancellable attack.
- **Acceptance criteria (summary):**
  - Holding secondary attack plays `stab_start`; once it has finished the knife holds the pose as long as the button
    is held (no time limit, no slowdown).
  - Releasing after the wind-up (on its last frame or later) plays `stab_release`: up to 80 damage = 80 x progress
    (50 % at the start of the thrust to 100 % at full extension, by the frame the blade first reaches the target) x
    distance (1 within 1.2 m, 0 beyond), one target, whole points, at least 1 on a hit.
  - Releasing before the wind-up has finished plays `stab_start` backwards from the frame reached, then cancels: no
    thrust, no damage; no slash and no new stab during the reverse.
  - A weapon switch is allowed only in idle and during the hold (it cancels the stab, no damage), refused during
    `stab_start`, its reverse and `stab_release`; primary attack does nothing during a stab.
  - The same in SP and MP.
- **Out of scope:** bots stabbing; backstab.

### F15as.3: the knife in every loadout and at spawn (`p15as3-knife-loadout-spawn/`)

- **Priority:** Must. **Depends on:** F15as.1.
- **User story:** As a player, I want the knife in the Melee slot of every loadout and to spawn with it, so that I
  always have a melee weapon.
- **Acceptance criteria (summary):**
  - The knife has a loadout catalogue row in the Melee slot; the Melee filter shows it; the Melee row of the loadout
    menu is selectable (the "melee locked" checks and their tests change; confirmed by the human).
  - Every loadout, new and already saved, has the knife in the Melee slot; a loadout can never be left without a
    melee weapon.
  - A human spawns with the knife plus the rest of his loadout (every spawn, new game, bomb-defuse round re-equip, B
    change); a bot spawns with the default (HK USP) plus the knife.
  - The knife is a basic weapon given by default (human, 2026-12-09): no loadout or no profile -> the knife only
    (replacing P15aq's "nothing when he has none"); a loadout without a melee weapon -> the knife is added.
  - The same in SP and MP.
- **Out of scope:** bots attacking with the knife (F15as.4); the fy_/aim_ rule (F15as.5).

### F15as.4: bots slash with the knife (`p15as4-bot-knife-slash/`)

- **Priority:** Should (Must for fy_/aim_ maps to be playable against bots). **Depends on:** F15as.1, F15as.3.
- **User story:** As a player on a server with bots, I want bots holding a knife to slash at me, so that knife rounds
  with bots are a real fight.
- **Acceptance criteria (summary):**
  - A bot with the knife in hand slashes a target in reach; bots never stab.
  - A bot's knife slash on a human player does 49 (35 + 40 %); on another bot or an NPC it does 35.
  - Multiplayer only (bots are MP only).
- **Out of scope:** bot stabbing, knife tactics, NPCs with knives.

### F15as.5: fy_ and aim_ maps start with the melee weapon only (`p15as5-fy-aim-melee-only/`)

- **Priority:** Must. **Depends on:** F15as.3 (bot fights on these maps need F15as.4).
- **User story:** As a player on an fy_ or aim_ map, I want to spawn with only my melee weapon, so that the round
  starts as a knife fight and guns are won from the floor and the armoury.
- **Acceptance criteria (summary):**
  - A map whose file name starts with `fy_` or `aim_` (any letter case) gives every human and bot only the melee
    weapon of the loadout (no primary, secondary, grenades or spare ammo); any other map gives the full loadout.
  - Ground weapons, armoury entities and map-placed items stay available to pick up.
  - It applies at every spawn, new game, bomb-defuse round re-equip and B change; always on, no setting; the same in
    SP and MP and in every game mode.
- **Out of scope:** a server setting to turn it off; other map prefixes.

## P15at: bug fix, multiplayer map change crash; crash stack in agent runs (`p15at-mp-mapchange-crash/`)

- **Priority:** Must (reported by the human 2026-12-09, "Fix all"). **Depends on:** none.
- **User story:** As a player, I want map changes in multiplayer and single-player to work without a crash; as a
  developer, I want an agent run that crashes to print its stack trace.
- **Acceptance criteria (summary):**
  - MP `fy_dust_c11` -> `de_dust2_cz` no longer crashes (the client read a missing current entity while loading a
    new studio model during the reconnect); the reverse, SP both ways, a changelevel-style change and MP with bots
    all work, on the test and real builds, with prop screenshots showing rendering unchanged.
  - The crash is confirmed on an older `tf-base` tag from before P15as (the bug was always there), with the reason
    it shows up only now.
  - Self-tests stay green; the engine is not edited.
  - `run.bat` agent runs keep the engine crash handler (the stack is in the log) while still not capturing the mouse
    or taking focus.

## P15au: the MP5 and the gun base class CBasePlayerGun (burst-rounds property, then the gun state moved into it)

- **Priority:** Must. Asked by the human 2026-12-10 and brought straight to the architect (no product-owner goal round);
  the human approved the architect's P15au.1 and P15au.2 designs and the follow-up P15au.3 the same day. Designs:
  `p15au1-gun-base-burst-rounds/architecture-design.md`, `p15au2-mp5/architecture-design.md`; the P15au section of
  `architecture.md`.
- **Fixed by the human (architecture):** a gun base class `CBasePlayerGun` holding gun-only information (magazine and
  chamber, fire modes and burst count, rate of fire, sustained accuracy, recoil, ammo), because a weapon can also be a
  knife, a shield or a grenade; a weapon-class property for the rounds per burst, default 3, the MP5 sets 2.
- **Decided by the human 2026-12-10:** the MP5 uses the human's own v_ and p_ models (`skins\build_mp5`, recompiled with
  its sounds under `sound/weapons/mp5/`); the MP5 takes Counter-Strike armoury item 0 (MP5 Navy) and the MP7 moves to
  its own Tactical Force armoury item 100, labelled as the MP7; stand-in sounds: bolt release <- the package's
  `mp5_boltslap`, draw <- CS `de_deploy.wav`, retract <- the package's `mp5_safety`; the gun-state move (P15au.3) runs
  after the MP5.
- **Build order:** F15au.1 -> F15au.2 -> F15au.3 (each depends on the earlier ones).

### F15au.1: the gun base and the burst-rounds property, no behaviour change (`p15au1-gun-base-burst-rounds/`)

- **Priority:** Must. **Depends on:** none.
- **User story:** As a developer adding guns, I want every gun to share one gun base that exposes gun-only properties
  such as the rounds per burst (default 3), so that a new gun like the MP5 states only what differs, and a knife,
  grenade or C4 carries nothing that belongs to guns.
- **Acceptance criteria (summary; full list in `description.txt`):**
  - Every gun (the 17 shipped guns and the test-build dev primary and meter) derives from `CBasePlayerGun`; the knife,
    grenades, C4 and cycler do not.
  - A gun states its chamber flag, shell flag and fire modes explicitly; it reports its rounds per burst (3 when its
    burst table names none, 0 without a Burst mode).
  - The FAMAS G2 and SG 552 keep exactly today's 3-round burst; no weapon behaves differently, in SP and MP; every
    self-test stays green; test and real builds succeed.
- **Out of scope:** the MP5 (F15au.2); moving the gun state out of the weapon base (F15au.3).

### F15au.2: the MP5 (CS MP5 Navy handling, Full-Auto and 2-Round Burst), loadout and armoury (`p15au2-mp5/`)

- **Priority:** Must. **Depends on:** F15au.1.
- **User story:** As a player, I want the MP5 with Counter-Strike MP5 Navy handling and a 2-round burst, chosen in my
  loadout or picked from an armoury, so that I have the classic sub-machine gun in single-player and multiplayer.
- **Acceptance criteria (summary; full list in `description.txt`):**
  - CS MP5 Navy numbers (30 rounds of 9 mm, damage 26, range modifier 0.84, 0.075 s cycle, CS spread and recoil), a
    chambered round (30 + 1), sustained-accuracy defaults, movement speed from its real weight.
  - Fire modes Full-Auto (default, also from an armoury) and 2-Round Burst, switched with T; one Burst pull fires 2.
  - The named 11-animation set from the human's v_ model; the human's p_ model in third person, on the back and on
    the ground (back and ground rows tuned on screenshots).
  - Chosen in the Primary slot of a loadout and given at spawn (not on fy_/aim_ maps, which give the melee weapon
    only); dropped, picked up and carried like every primary.
  - Armoury item 0 gives the MP5; the MP7 is armoury item 100, labelled `weapon_mp7`; the FGD shows both (CRLF kept).
  - Bots of the sub-machine gunner class can carry it (multiplayer, bots are MP only).
  - The same in SP and MP.
- **Out of scope:** suppressor, sights and attachments; a Semi mode; a fire-mode switch sound; NPCs with the MP5.

### F15au.3: the gun state moves into the gun base, no behaviour change (`p15au3-gun-state-move/`)

- **Status:** absorbed by P15az.4 (F15az.4, hl PR #233, PrimeXT tag tf-base-203); not delivered on its own.

- **Priority:** Should (approved by the human 2026-12-10, after the MP5). **Depends on:** F15au.1, F15au.2.
- **User story:** As a developer, I want the gun-only state (chamber, sustained accuracy, rate of fire, burst state,
  accuracy state, shoot-animation reload gate, recoil kick direction) to live in `CBasePlayerGun`, so that a knife,
  grenade, C4 or future shield no longer carries gun data and gun rules are written in one place.
- **Acceptance criteria (summary; full list in `description.txt`):**
  - The gun-only state and its operations are owned by `CBasePlayerGun`; non-gun weapons no longer carry them; the
    shared weapon base keeps only what every weapon kind uses.
  - Every weapon (all guns including the MP5, the knife, the grenades, the C4) behaves exactly as before in SP and MP,
    including client prediction and what other players see; the networked weapon data layout is unchanged.
  - Every self-test stays green; the four test probes that use the gun API on the weapon base change only with the
    human's confirmation at the design gate.
- **Out of scope:** any gameplay change; new gun properties; a shield or any new weapon.

## P15ay: the Desert Eagle and the Galil (Counter-Strike handling, the human's models); armoury item 29 back to the Desert Eagle, the Colt Python to item 101

- **Source:** the human, 2026-12-10, brought straight to the architect (no product-owner round, as P15aw and P15au.2); the requirement and the design are approved with
  the request. Descriptions written by the architect.
- **Build order:** F15ay.1 -> F15ay.2 (stacked).

### F15ay.1: the Desert Eagle, .50 AE, armoury item 29; the Colt Python moves to item 101 (`p15ay1-deagle/`)

- **Priority:** Must. **Depends on:** P15aw, P15av, P15au.1.
- **User story:** As a player, I want the Desert Eagle with Counter-Strike handling, chosen in my loadout or picked from an item-29 armoury, so that I have the
  classic heavy pistol in single-player and multiplayer, while the Colt Python stays available from its own armoury item.
- **Acceptance criteria (summary; full list in `description.txt`):**
  - CS Desert Eagle numbers (7 rounds of the new .50 AE ammo, damage 54, range modifier 0.81, distance 4096, 0.225 s cycle, CS spread and 2 degree kick), Semi
    only, a chambered round (7 + 1), sustained-accuracy defaults, movement speed from its real weight.
  - The named 11-animation set from the human's v_ model (recompiled with Desert-Eagle-named sound paths), its p_ model in third person and on the ground (ground row
    tuned on screenshots); sounds from the human's download.
  - Chosen in the Secondary slot of a loadout and given at spawn (not on fy_/aim_ maps); dropped and picked up like every secondary.
  - Armoury item 29 gives the Desert Eagle; the Colt Python is the Tactical Force item 101, labelled `weapon_coltpython [TF]`; the FGD shows both (CRLF kept).
  - The same in SP and MP.
- **Out of scope:** the Galil (F15ay.2); a shield; NPCs or bots with the Desert Eagle; a Colt Python icon of its own.

### F15ay.2: the Galil, armoury item 22, rifleman bots (`p15ay2-galil/`)

- **Priority:** Must. **Depends on:** F15ay.1.
- **User story:** As a player, I want the Galil with Counter-Strike handling, chosen in my loadout or picked from an item-22 armoury, so that I have another
  assault rifle in single-player and multiplayer.
- **Acceptance criteria (summary; full list in `description.txt`):**
  - CS Galil numbers (35 rounds of 5.56 NATO shared with the other 5.56 rifles, damage 30, range modifier 0.98, 0.0875 s cycle, CS spread and recoil), Full-Auto
    only, a chambered round (35 + 1), sustained-accuracy defaults, movement speed from its real weight.
  - The named 11-animation set from the human's v_ model (recompiled with Galil sound paths); a p_ model built from it on the CS Galil hold, shown in third person,
    on the back and on the ground (back and ground rows tuned on screenshots); sounds from the human's download.
  - Chosen in the Primary slot of a loadout and given at spawn (not on fy_/aim_ maps); dropped, picked up and carried like every primary.
  - Armoury item 22 gives the Galil; the FGD lists it (CRLF kept). Rifleman bots can carry it (multiplayer).
  - The same in SP and MP.
- **Out of scope:** optics variations, a fold sound, Semi or Burst modes, NPCs with the Galil.

### F15ay.4: the Galil gets a Semi fire mode (`p15ay4-galil-semi/`)

- **Priority:** Must. **Depends on:** F15ay.2. Requested by the human 2026-12-11: "Galil must have semi-auto firing mode" (no architect round).
- **User story:** As a player, I want to switch the Galil between Semi and Full-Auto with T, as on the TMP and the MP5, so that I can fire it one round at a time.
- **Acceptance criteria (summary; full list in `description.txt`):** modes Semi and Full-Auto, born in Full-Auto, an armoury Galil gives Full-Auto; Semi fires one round per
  trigger pull at the same cycle and CS numbers; sustained-accuracy drop once per round; SP and MP the same; bots unchanged. Supersedes the P15ay.2 fire-mode rule.

## P15az: team-round end and score display, loadout quick keys, the gun state, the ballistic shield, team rounds on the default maps

- **Source:** the human, 2026-12-11 (six items), brought straight to the architect (no product-owner goal round); the architect split them into
  P15az.1-P15az.6 and wrote the descriptions; P15az.7 followed the human's decision that the default maps play team rounds. Designs: the P15az
  section of `architecture.md` and each task's `architecture-design.md`.
- **Status:** all seven delivered and merged (hl PRs #230-#236, PrimeXT tags tf-base-200 to tf-base-206).

### F15az.1: a team round ends when a team is wiped out, even a team of one (`p15az1-round-end-team-wiped/`)

- **Status:** delivered, hl PR #232, PrimeXT tag tf-base-202.
- **Result:** a round ends as soon as every player of a team is dead, also when that team has a single player (a lone Rebel dead with no bomb planted
  -> Special Force win; a lone Special Force dead -> Rebel win; a planted bomb still decides).

### F15az.2: the top-centre team score display (`p15az2-top-scoreboard/`)

- **Status:** delivered, hl PR #231, PrimeXT tag tf-base-201.
- **Result:** in team-round mode the top centre shows SF round wins | best-of target | REB round wins in the team colours, keyed on team-round mode
  (so fy_/aim_/cs_/de_ in multiplayer show it); single-player shows none. Acceptance criterion 2 updated 2026-12-12 (see the change note in
  `description.txt`).

### F15az.3: the see-through B loadout screen and the 1/2/3 quick keys (`p15az3-loadout-quick-keys/`)

- **Status:** delivered, hl PR #230, PrimeXT tag tf-base-200.
- **Result:** the in-game loadout screen (B) lets the world show through; keys 1, 2 and 3 apply that loadout (the screen closes when applied, stays open
  on a refusal).

### F15az.4: the gun state in `CBasePlayerGun` with clip and reserve properties (`p15az4-gun-state-clip-ammo/`)

- **Status:** delivered, hl PR #233, PrimeXT tag tf-base-203. Absorbs F15au.3.
- **Result:** every gun-only member lives in `CBasePlayerGun`, which offers clip / magazine / full load and reserve / max reserve / rounds-to-reload
  properties; no behaviour change in SP or MP.

### F15az.5: `CBasePlayerShield` and the ballistic shield (`p15az5-ballistic-shield/`)

- **Status:** delivered, hl PR #234, PrimeXT tag tf-base-204.
- **Result:** a shield base `CBasePlayerShield` and the ballistic shield, a Primary-slot weapon with damage reduction 80 that is not bashable, with
  its loadout, armoury, back and ground rows.

### F15az.6: the shield protects its holder (`p15az6-shield-protection/`)

- **Status:** delivered, hl PR #236, PrimeXT tag tf-base-206.
- **Result:** a hit on the shield takes 80 off its damage; the shield covers the front while held and the back while carried; the hit test uses the
  p_ model's shield hitbox as drawn.

### F15az.7: fy_, aim_ and cs_ maps play team rounds in multiplayer (`p15az7-team-rounds-default-maps/`)

- **Status:** delivered, hl PR #235, PrimeXT tag tf-base-205.
- **Result:** in multiplayer, fy_, aim_ and cs_ maps play team rounds (Elimination mode) like de_ maps play bomb-defuse rounds; single-player stays
  classic. Decided by the human 2026-12-12: default game play on fy_/aim_/cs_/de_ is team rounds.

### F15az.11: a crouched player never runs slower than the empty-handed crouch run (`p15az11-shield-crouch-speed/`)

- **Status:** delivered, hl PR #242, PrimeXT PR #211, tag tf-base-210.
- **Result:** the crouched top speed is max( maxspeed x 0.333, 49.1 u/s ) (`tf_speed::CrouchMoveScale` in shared PM_Duck); the ballistic shield crouched ran at 3.9 u/s (its 39 u/s wish speed is under the friction stall), now 48.9. Human 2026-12-12.

### F15az.12: the walk key has no effect while crouched (`p15az12-crouch-no-walk/`)

- **Status:** delivered, hl PR #243, PrimeXT PR #212, tag tf-base-211.
- **Result:** a crouched player always moves at the crouch speed, 49.1 u/s at full input (`tf_speed::CrouchCommandScale` in shared PM_Duck); crouch + the walk key stalled at 4 to 6 u/s (the walk-shrunk wish speed under the friction stall). Human 2026-12-13: "Crouch-walking: Fix it, player cannot walk while crouching".

### F15az.13: explosions never count as a head hit (`p15az13-blast-no-headshot/`)

- **Status:** delivered, hl PR #243, PrimeXT PR #212, tag tf-base-211.
- **Result:** a blast (`DMG_BLAST`, every `RadiusDamage`) takes no hit group: x1, never head x4 (`tf_ballistics::EffectiveHitgroup`; player, human NPC and monster `TraceAttack`); a 120 blast on a head trace did 480, now 120 (40 through the ballistic shield, was 400); bullets keep their groups. Human 2026-12-13: "The explosive will not counted as head hit".
