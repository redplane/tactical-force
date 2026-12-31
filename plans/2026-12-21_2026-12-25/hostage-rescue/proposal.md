# P15cm: hostage rescue on cs_ maps (architect proposal, 2026-12-26)

- **Status: ACCEPTED by the human 2026-12-26** ("Accept the suggestion", relayed by the coordinator): every recommended default of H1 to H40
  and the 8-task split. The sub-questions that had no default were settled by the architect on the conservative side (section 8, marked
  "architect"). The answers are recorded in section 8; `features.md` and the task folders `p15cm1-*` to `p15cm8-*` follow from them.
- **Basis:** the human's request (relayed by the coordinator, 2026-12-26), no product-owner breakdown yet. The architect drafted the
  requirement and the split below; the product owner may turn them into `features.md` / `description.txt` after the answers.
- **Number:** P15cm (P15cl.6 is the last one used). Sprint folder by the date rule (Saturday 2026-12-26 -> Monday 2026-12-21):
  `plans/2026-12-21_2026-12-25/`, feature folder `hostage-rescue/` (like `dynamic-sky-weather/`).
- **Code read:** hl `28884ba`, fork gitlink `6a667e3` (`tf-base-392`), read-only from the main checkout.

## 1. Request (human, in substance, as relayed)

1. Add hostage rescue like Counter-Strike. Hostage models may be copied from Counter-Strike RED (third-party: dev install only through
   `scripts\import-dev-assets.bat`, never committed; NPC models under `models/npc/<code>/<code>.mdl`).
2. Hostages yield to Special Force when they see a Special Force member, saying lines like "over here" (CS RED voice files, imported the same way).
3. Unlike CS:CZ, hostages do not flee on their own. They play a scared animation when a gun is pointed at them.
4. Hostages take every kind of damage: explosion, gunshot, concussion (flashbang), melee, etc.
5. Three hostage characteristics: coward, neutral, brave.
6. A Special Force member points his crosshair at a hostage and presses Use to call it, within 15 m:
   - Coward: does not follow the call; yields / is scared; the SF member must come within 2 m for it to follow.
   - Neutral: 50 % chance to obey and run to the caller. Brave: 80 % chance to risk its life and run to the caller.
   - With a gunfight nearby, coward and neutral hostages do not risk their lives. A coward flees to cover when a gunfight is within about
     10 m, and SF must reach it again (2 m) to make it follow.
7. Special Force bots rescue hostages, taking different routes to the hostages; if the position cannot be flanked, some attack from behind by
   other routes while the rest stay and distract the Rebels. The flanking / distraction behaviour also applies to bomb defuse.
8. Special Force wins when every Rebel is dead or every remaining (living) hostage is rescued (some may be dead, not all). The Rebels win when
   every Special Force member is dead or hostages remain unrescued (presumably at the round time-out).
9. Memory across rounds: an SF player who kills a hostage is refused by the other hostages with 50 % chance (they flee from him), remembered
   next round; a hostage killed while following an SF member lowers the hostages' braveness in later rounds (stacking); whoever kills the last
   hostage of the round makes his team lose, and next round he has a high chance to spawn with only his secondary and the knife.

## 2. Findings in the code and the assets

| Topic | Fact |
|---|---|
| Mode today | `tf_game_mode::FromMapName`: `cs_` -> `Mode::Elimination` with `Missing::Hostage` (P15az.7); the server logs `TFMODE prefix=cs_ mode=hostage not implemented`. `Mode` wire values 0..6 are used (6 = Zombie); 7 is free. VIP on `as_` (P15ba) is the exact precedent: its own mode class `CVipMode : CTeamRoundModeBase`, pure `DecideVip`, `Why` values appended. |
| Round machinery | `CTeamRoundModeBase` (`server/gamerules/tf_team_round_mode.h`) has every hook a hostage mode needs: `DecideRound`, `OnRoundCleanup` / `OnRoundPrepare` (respawn the hostages), `OnRoundSpawned` (the loadout penalty), `OnRoundEnded`, `OnRoundTick`, `CheckRoundNow`. `tf_round_rules::Why` is appended to (VIP, Zombie did). |
| Map entities | `hostage_entity`, `func_hostage_rescue`, `info_hostage_rescue` are kept by the map filter but **have no class** (`LINK_ENTITY_TO_CLASS` absent): today they are dropped at load. `monster_scientist` is the Half-Life scientist (`server/monsters/scientist.cpp`); the CS FGD documents it as a hostage alternative. `server/nav/tf_navmesh_world.cpp` already knows both rescue classes as `ZoneKind::Rescue` (info: 128 u box). |
| Waypoints | The SyPB format already parses `kNodeRescue` and `kNodeNoHostage` (`game_shared/nav/tf_nav_types.h:49`), unused. All 14 CZ `cs_` maps of `scripts/assets/cz-maps.tsv` have a `.pwf` (cs_747, cs_assault, cs_backalley, cs_downed_cz, cs_estate, cs_havana(_cz), cs_italy(_cz), cs_militia(_cz), cs_office(_cz), cs_siege). |
| NPC base | `CNpcBase` (`server/npc/npc_base.h`) holds the shared walking, waypoint path following, hearing, schedules and **the dead body on the floor** (`SettleCorpse`, `CorpseThink`). A hostage derives from `CNpcBase` (not `CNpcHuman`, which is the gunman) and inherits the death-on-the-floor rule untouched. `CNpcBase` is never culled by the anti-wallhack (`TF_OcclusionClass` 0). |
| Damage | `TF_FlashBlast` already damages every `FL_MONSTER` in range (concussion); `::RadiusDamage`, bullets and the knife reach NPCs. `tf_damage_kind` classifies each. NPCs have no armour. |
| Friendly fire | `tf_teams::CanDamage` with `mp_friendlyfire` (default 0) is for players; an NPC's damage goes through `CNpcBase::TakeDamage`, so a hostage can be hurt by both sides with no rule change. |
| Hostage model | **CS RED has no hostage model** (`cstrike/models` has no `hostage*.mdl`; player models arctic, gign, gsg9, guerilla, leet, militia, sas, spetsnaz, terror, urban, vip, VIP_FEMALE). The CZ install has `cstrike/models/hostage.mdl` and `hostage01..08.mdl`, already copied into dev installs at `models/hostage*.mdl` by the cz-maps manifest (cs_747 rows). `hostage.mdl` is scientist-based, 129 sequences incl. `walk`, `walk_scared`, `run`, `crouch_idle`, `panic`, `fear1`, `fear2`, `cowering_in_corner`, `idle1`..`idle7`, `startle`, death sequences. `hostage01..08` did not parse as a plain studio header (CZ format, to check). |
| Hostage voices | CS RED `cstrike/sound/hostage/`: `hwavect` (helpme, hey, **overhere1/2**), `hseenbyct` (rescueme, getmeoutta, imahostage ...), `huse` (illfollow, letsgo, youlead ...), `hunuse` (illstayhere, dontleaveme ...), `hretreat`, `hseenbyt` (donthurtme, dontkill ...), `hwarn`, `hpain`, `hdie`, `hflash` (myeyes, cantsee), `hgrenade`, `hsmoke`, `hrescued`, `hseezone`, `hreactions`, `hctwin`, `htwin`, `hos1..5`. Each `.wav` has a `.wav.ztmp` twin (skip). |
| Bots | Bots already press Use (`kBtnUse`, the defuse). Team splitting exists only per target (`tf_bot_split`: `DecideDefence`, `DecideAttack` across sites / zones). Route variety: `tf_nav::FindPath` takes an `ILinkCost` (`ExtraCost` per link), the hook for "another route" (penalise the links of the routes already given). The shield flank (`PickFlankNode`) is a local side-step, not a route. No flank / distract team plan exists. |
| Personality | Bots have `Personality { Normal, Rusher, Careful }` (60 / 20 / 20 %); the zombie drift (`DriftedTrait`) is the precedent for "stacking" memory. |
| Game plays | `GamePlay { Default, TeamDeathmatch, FreeForAll, Ghost, Zombie }`; Default and Ghost play the map's mission (Ghost is an overlay: `Resolution::ghost`); TDM, FFA, Ghost and Zombie fit `cs_` (`MapFits`). |
| SP | `cs_` in single-player resolves to Classic ("downgraded"), as `as_`; bots are multiplayer only. |

## 3. Proposed approach (summary; details after the answers)

1. **Hostage rescue is a new mode**, `Mode::HostageRescue` = 7 (`tf_mode hostage`, and the `cs_` prefix in the Default and Ghost game
   plays), class `CHostageMode : CTeamRoundModeBase`, multiplayer only (like VIP and Zombie). `Missing::Hostage` is no longer produced.
2. **Pure rules in `game_shared`** with self-tests: `tf_hostage_rules` (round decision, rescue-zone fallback, the call / obey decision, gunfight
   test, flee test, the memory and its decay, the last-hostage penalty roll), `tf_hostage_traits` (the three characteristics and their numbers).
3. **One NPC class** `CNpcHostage : CNpcBase` (`server/npc/npc_hostage.{h,cpp}`) linked to `hostage_entity` (and `monster_scientist` on `cs_`
   maps only if the human wants it), model `models/npc/hostage/hostage.mdl`, sequences found by name, voices `sound/hostage/...`.
4. **Rescue zones** `func_hostage_rescue` (brush), `info_hostage_rescue` (point + box), fallback: the Special Force spawn area.
5. **Memory** per map (match) in `tf_hostage_memory`, keyed by a stable player key, reset on map change.
6. **Bots:** SF rescue and escort, Rebels guard; then a shared team **flank / distract** planner `tf_bot_flank` (distinct routes through
   `ILinkCost`) used by hostage rescue and by bomb defuse.
7. **HUD:** hostage count, round-end reasons, kill feed, minimap (per answers).

## 4. Proposed task split (dependency order)

| # | Folder | Title | Depends on |
|---|---|---|---|
| P15cm.1 | `p15cm1-hostage-mode` | Hostage rescue mode on `cs_` maps: `Mode::HostageRescue` (7), `CHostageMode`, round decision with the new `Why` values (hostages rescued, hostages not rescued, last hostage killed), rescue zones and the fallback, hostages placed back at every round start, game-play interplay (Default / Ghost play it, TDM / FFA / Zombie remove the hostages), handshake / TFMode / Create Server / vote unchanged or updated, SP downgrade. Uses a placeholder hostage (no AI) so the round can be tested. | none |
| P15cm.2 | `p15cm2-hostage-npc` | The hostage NPC: `CNpcHostage : CNpcBase`, model and voice import (`import-dev-assets.bat` rows), health, every damage kind, death on the floor, the three characteristics, sees SF -> yields + "over here", gun pointed at it -> scared animation, no fleeing on its own. | .1 |
| P15cm.3 | `p15cm3-hostage-call-follow` | Calling and following: Use + crosshair within 15 m, the obey rolls (coward 2 m, neutral 50 %, brave 80 %), the gunfight test, the coward's flight to cover, following the leader on the navigation (waypoints win, `kNodeNoHostage` respected), rescue when it enters a zone. | .2 |
| P15cm.3b | `p15cm3b-hostage-nav-sources` | Added 2026-12-26 (H41 to H44): the hostage navigates on waypoints and on the navigation mesh (the source every agent uses), with crouch, drop and small jump links (the zombie NPC's movement code shared); waits when it has no route; goes round a blocking non-leader body; bot leaders use the hostage's links. Built after .4, before .6. | .3 |
| P15cm.4 | `p15cm4-hostage-memory` | Memory across rounds: the hostage-killer refusal (50 %, flee from him), the braveness decrease after a following hostage dies (stacking, floor), the last-hostage killer's team loss and his secondary + knife spawn next round. | .3 |
| P15cm.5 | `p15cm5-hostage-hud` | HUD and feedback: hostages left / rescued on the round HUD, round-end texts / images, kill-feed line, minimap markers for Special Force (if wanted), scoreboard effect (if any). | .1 (texts), .3 (states) |
| P15cm.6 | `p15cm6-hostage-bots` | Bots play hostage rescue: SF bots go to the hostages, call them (same Use rule and rolls), escort them to the nearest rescue zone, re-call a coward; Rebel bots guard the hostages (split over hostage groups like the site defence); no bot fires when a hostage is in its line of fire. | .3 |
| P15cm.7 | `p15cm7-bot-flank-distract` | Team flank / distract planner (`tf_bot_flank`): distinct routes to an objective, the flank and distract roles, "can be flanked" test, timing (distract holds until the flankers are in place); used by SF in hostage rescue and in bomb defuse (see H34). | .6 |
| P15cm.8 | `p15cm8-hostage-acceptance` | Acceptance: every part together on 2 to 3 `cs_` maps with bots (Default and Ghost), SP smoke, real-build smoke, clips for the human. | .1 to .7 |

A round is playable by humans after .3; .4 adds memory; .6 and .7 make the bots play it. .6 and .7 share `server/bot/tf_bot_brain.cpp`:
build in order. .7 also touches the bomb-defuse bot code (`tf_bot_mission_run.cpp`).

### Existing self-tests that will change (need the human's confirmation, H40)

| Test | Change |
|---|---|
| `client/tf_mode_selftest.cpp:84, 105, 126, 312` | `cs_` -> `Mode::HostageRescue` (multiplayer), no `Missing::Hostage`; SP still Classic, downgraded; Ghost on `CS_x` -> HostageRescue + ghost. |
| `client/tf_mode_selftest.cpp:521-527` | unchanged (`hostage_entity` stays "not a bomb site"); a new check that TDM / FFA / Zombie remove the hostages. |
| `server/gamerules/gamerules.cpp:495-498` log | `TFMODE prefix=cs_ ... not implemented` no longer printed for `cs_` (es_ only). |

## 5. Cross-cutting rules (planned)

- **SP / MP:** hostage rescue is a team-round mode, multiplayer only (as VIP, Zombie). See H3 for single-player.
- **Death on the floor:** `CNpcHostage` inherits it from `CNpcBase` and never overrides it; .2 shows side screenshots (stairs, ledge, crouched).
- **Anti-wallhack:** see H24. Bots may know hostage positions (bots exemption).
- **Waypoints always win (P15cb):** hostage following and every bot task keep `TestNavSourcePriority` passing; evidence on `cs_` maps with a `.pwf`.
- **Test build only:** `tf_test_hostage*`, `tf_dev_hostage_*` inside `#ifdef TF_DEV_TESTS`; the `TFHOSTAGE ...` / `TFBOTH ...` log lines in both builds.
- **Version:** no `tf_version.h` change (a new TFMode value 7: an older client draws team rounds).
- **Assets:** never committed; `import-dev-assets.bat` rows only; a missing voice file is silence, a missing model is a clear error line.
- **No new weapon**, so no loadout / FGD weapon / ballistics / back rows. The FGD already has `hostage_entity`, `info_hostage_rescue`,
  `func_hostage_rescue`; only its header comment changes if the kept-entity list changes.

## 6. Open questions for the human (each has a recommended default; "default" accepts it)

### Maps, modes, single-player
- **H1. Maps.** Hostage rescue on every `cs_` map (prefix), plus `tf_mode hostage` on any map that has `hostage_entity`? *Recommended:* yes; a
  `cs_` map with no hostage plays team rounds by elimination, as today.
- **H2. Game plays.** *Recommended:* Default and Ghost play hostage rescue on `cs_` (Ghost already plays the bomb on `de_` and the VIP on `as_`);
  Team Deathmatch, Free For All and Zombie remove the hostages and the rescue zones. No Create Server or vote change.
- **H3. Single-player.** `cs_` in SP is classic today. *Recommended:* hostage rescue stays multiplayer only (team rounds), and in SP the hostages
  are removed (as the VIP is absent). Alternative: SP hostages that follow the player with the same call rules (no rounds, no win). Confirm this
  exception to the SP/MP parity rule.
- **H4. `monster_scientist` on `cs_` maps.** The CS FGD lets mappers place it as a hostage. *Recommended:* on a hostage-rescue map treat it as a
  hostage with the scientist model; elsewhere unchanged.

### Assets
- **H5. Hostage model.** CS RED has **no hostage model**. The CZ `cstrike/models/hostage.mdl` (already installed with the `cs_` maps) has
  scared sequences (`fear1`, `fear2`, `panic`, `cowering_in_corner`, `walk_scared`). *Recommended:* copy it to `models/npc/hostage/hostage.mdl`
  through `import-dev-assets.bat` and use its two skins; the CZ `hostage01..08` variants only if they load (to check). Or do you have a CS RED
  hostage model in another folder?
- **H6. Mapper's `model` / `skin` / `body` keys.** *Recommended:* honour `skin` (and `body` for the scientist); ignore a `model` path that is not
  installed.
- **H7. Voices.** *Recommended:* the CS RED `sound/hostage/<group>/*.wav` files at the same paths (seen by SF `hwavect` / `hseenbyct`; call
  obeyed `huse`; refused `hunuse`; seen by a Rebel `hseenbyt`; pain `hpain`; death `hdie`; flashed `hflash`; grenade near `hgrenade`; rescued
  `hrescued`; near the zone `hseezone`; flees `hretreat`). Heard by everyone nearby (a world sound), at most one line every 3 s per hostage.

### Behaviour
- **H8. What "yield" looks like.** *Recommended:* the hostage turns to the SF member, raises / waves (a sequence chosen by name), says an "over
  here" line; it does not move. The same for all three characteristics.
- **H9. Seeing SF.** *Recommended:* line of sight, within 25 m, at most once per SF member per 10 s. A ghost (invisible Rebel) is never "seen".
- **H10. Seen by a Rebel.** *Recommended:* scared pose + a "don't hurt me" line (same limits).
- **H11. "Gun pointed at it".** *Recommended:* any living player (either team) whose view ray passes within 10 degrees of the hostage's body,
  within 15 m, with line of sight, holding a gun (not the knife, a grenade or the shield) for 0.3 s; the scared animation plays while it holds and
  1 s after. Does the knife or a Rebel's aim count too?
- **H12. Health.** *Recommended:* 100 HP (CS), no armour, every damage kind at full; the flashbang also plays the "my eyes" line and a blinded
  pose for its effect time.
- **H13. Who may hurt hostages.** *Recommended:* both teams, always, whatever `mp_friendlyfire` (as in CS).
- **H14. Characteristic assignment.** *Recommended:* drawn at random for each hostage at each round start, 1/3 each; a mapper key `trait`
  (coward / neutral / brave / random) overrides it. Is the characteristic visible to players (name tag / HUD) or hidden?
- **H15. The call.** Crosshair trace on the hostage within 15 m: so line of sight is required. *Recommended:* yes; the normal Use range (about
  1.6 m) works without the crosshair rule as well.
- **H16. When a roll happens.** *Recommended:* one roll per (hostage, caller) per press, but a failed roll blocks that caller for 5 s (no spam);
  a success means it follows that caller until rescued, dead, called off (H18) or the leader dies.
- **H17. The 2 m rule.** *Recommended:* within 2 m a Use press always works for every characteristic (no roll), except the H26 refusal.
- **H18. Second Use on a follower.** *Recommended:* as CS: it stops and stays. Another SF member can take a follower over with his own call?
  *Recommended:* yes, same rules.
- **H19. A Rebel's Use.** *Recommended:* no effect except the scared pose (no way to "take back" a hostage).
- **H20. How many followers.** *Recommended:* unlimited per leader (CS).
- **H21. "Gunfight nearby".** *Recommended:* a gunshot fired, a bullet impact or an explosion within R of the hostage in the last 3 s. Coward:
  R = 10 m -> flees to cover and stops following; neutral: R = 10 m -> refuses a call and, if following, stops and crouches until 3 s of quiet,
  then resumes; brave: ignores it. What radius for neutral, and does a following neutral stop or keep going?
- **H22. Cover for the coward.** *Recommended:* the nearest reachable spot out of line of sight of the fight position, at most 15 m away
  (the Ghost flee rule, `tf_bot_ghost`), then crouches and cowers until an SF member comes within 2 m and presses Use. Is "SF must reach it
  again (2 m)" Use + 2 m, or just 2 m (it follows on its own)?
- **H23. Following.** *Recommended:* runs after the leader along the navigation, keeps 1.5 to 3 m behind, waits when he is farther than 25 m
  with no path, stops following when the leader dies (stays where it is, does not flee). Does a following hostage crouch when the leader crouches?
- **H24. Anti-wallhack.** NPCs are never culled today. *Recommended:* a hostage that stands still is always sent (its place is no secret); a
  following hostage is culled like a player (it would reveal its leader through walls).

### Round, win, score
- **H25. Win table (please confirm or correct).** *Recommended*, in this order: (a) every hostage dead -> the team of the player who killed the
  last one loses (H27); (b) every living hostage rescued (at least one rescued) -> Special Force; (c) every Rebel dead -> Special Force; (d) every
  Special Force dead -> Rebels; (e) clock out with a living hostage not rescued -> Rebels. Is (e) right even when most hostages were rescued
  (CS gives the CTs the win when more than half are rescued)?
- **H26. "Last hostage" meaning.** Is it the last hostage alive when none were rescued, or the last living unrescued hostage even when others
  were rescued (then (a) and (b) conflict)? *Recommended:* the rule applies only when every hostage of the round ends up dead.
- **H27. Who "killed" the last hostage.** *Recommended:* the attacker of the killing damage (a grenade's thrower, the C4's planter); killed by the
  world, a fall or a map hazard: no penalty and the round goes on by the other rows (or a draw when every hostage is dead). A player who kills it
  while on his own team's side: his team loses.
- **H28. Score / frags.** *Recommended:* killing a hostage -1 frag (and kill-feed line "X killed a hostage"), rescuing one +1 to the leader; or
  no score effect?
- **H29. Rescue zones.** *Recommended:* `func_hostage_rescue` brush; `info_hostage_rescue` point with a 128 u box (as the navmesh); a map with
  neither: within 4 m of any Special Force spawn point (CS uses the CT spawn). A rescued hostage disappears (CS) or stays inside the zone?

### Memory
- **H30. Who is remembered.** *Recommended:* humans by their name plus the handshake client id when present, bots by their name; a player who
  changes team keeps it.
- **H31. How long.** "Remembered next round": one round, or the whole map / match? *Recommended:* the whole map, cleared on a map change.
- **H32. The killer refusal.** *Recommended:* at each round start every hostage rolls once per remembered SF killer: 50 % it refuses him (his
  calls never work, even at 2 m) and backs away from him when he comes within 5 m; stacking per hostage killed? (second kill: refusal 75 %?)
- **H33. Braveness decrease.** *Recommended:* every hostage that dies while following lowers the obey chance of all hostages in later rounds by
  10 points (brave 80 -> 70 -> ..., neutral 50 -> 40 -> ...), floor brave 30 %, neutral 10 %, for the map; coward unchanged (2 m rule). Global, or
  only toward the SF member who was leading it?
- **H34. The last-hostage killer's penalty.** "High chance": *recommended* 80 %, for the next round only, he spawns with his loadout's secondary
  (or the HK USP when he has none) and his melee weapon, no primary, no grenades. Also for bots? Also when the killer is a Rebel (his team lost)?

### Bots
- **H35. Flanking meaning.** "If the position cannot be flanked, some members attack from behind by other routes while the rest distract" reads
  two ways. *Recommended:* SF bots first plan routes to the objective; when a second route reaches it from a different side (the last 15 m of the
  two routes share no link), the team splits: about 1/3 to 1/2 flank by the other route, the rest press by the main route and distract (fire,
  hold corners) and push in when the flankers arrive or after 20 s; when no different side exists, the whole team takes the main route in two
  waves. Correct?
- **H36. Bomb defuse.** Which side flanks / distracts: SF retaking a planted site (recommended), Rebels attacking a site, or both?
- **H37. Rebel bots.** *Recommended:* split over the hostage groups like the site defence (`DecideDefence`), hold near them, never shoot a hostage
  on purpose, and hold fire when a hostage is in the line of fire. SF bots the same line-of-fire rule.
- **H38. Bot rescuers.** *Recommended:* an SF bot obeys the same call rules and rolls (no cheat), leads its followers to the nearest rescue zone,
  and goes back for a refused or fled coward.

### Tests and process
- **H39. Evidence maps.** *Recommended:* `cs_office` and `cs_italy` (SyPB waypoints), plus a small test map `tf_hostage` (test build only) for the
  pure call / flee / death-on-the-floor checks.
- **H40. Existing self-tests that change** (section 4 table: `tf_mode_selftest` `cs_` rows). Confirm.

## 7. Next steps

After the answers the product owner (or the architect, as for P15ci) writes `features.md` and each task's `description.txt` in this folder;
the architect then writes each `architecture-design.md` in the order of section 4, starting with P15cm.1.

## 8. Decisions (accepted by the human 2026-12-26)

The human wrote "Accept the suggestion": every recommended default below is **accepted by the human 2026-12-26**. A sub-question that had no
default is marked **architect (conservative)**: the architect chose it on the human's behalf, as the coordinator asked; the human may change it.
Units: 1 m = 39.37 u.

| # | Decision |
|---|---|
| H1 | Hostage rescue on every `cs_` map (prefix), and with `tf_mode hostage` on any map. A map with no `hostage_entity` decides its rounds as the elimination rounds of today (`DecideElimination`). |
| H2 | Default and Ghost play hostage rescue on `cs_`; Team Deathmatch, Free For All and Zombie (and any mode other than hostage rescue) remove `hostage_entity` and the rescue zones at load. No Create Server or vote change (`cs_office: team rounds` stays the Create Server label). |
| H3 | Multiplayer only. In single-player the hostages and zones are removed (`cs_` stays classic, downgraded). A named exception to the SP/MP parity rule, like VIP and Zombie. |
| H4 | `monster_scientist` on a hostage-rescue map is a hostage (scientist model when installed, else the hostage model); elsewhere unchanged. |
| H5 | The CZ `cstrike/models/hostage.mdl` is copied to `models/npc/hostage/hostage.mdl` by `import-dev-assets.bat`; its two skins are used. `hostage01..08` only if they load (checked in P15cm.2; else not used). |
| H6 | The mapper's `skin` is honoured (and `body` for the scientist); a `model` key is used only when the file is installed, else the hostage model. |
| H7 | CS RED `sound/hostage/<group>/*.wav` at the same paths: seen by SF `hwavect` / `hseenbyct`; call obeyed `huse`; refused `hunuse`; seen by a Rebel `hseenbyt`; pain `hpain`; death `hdie`; flashed `hflash`; grenade near `hgrenade`; rescued `hrescued`; near a zone `hseezone`; flees `hretreat`. A world sound, at most one line every 3 s per hostage. |
| H8 | Yield: the hostage turns to the SF member, waves (a sequence chosen by name), says an "over here" line; it does not move. The same for every characteristic. |
| H9 | Seeing SF: line of sight, within 25 m, at most once per SF member per 10 s. A ghost is never seen. |
| H10 | Seen by a Rebel: the scared pose and a "don't hurt me" line (same limits). |
| H11 | Gun pointed: any living player of either team whose view ray passes within 10 degrees of the hostage's body, within 15 m, with line of sight, holding a gun (not the knife, a grenade or the shield) for 0.3 s; the scared animation plays while it holds and 1 s after. The knife does not count; a Rebel's aim counts. |
| H12 | 100 HP, no armour, every damage kind at full; the flashbang also plays the "my eyes" line and a blinded pose for its effect time. |
| H13 | Both teams can always hurt hostages, whatever `mp_friendlyfire`. |
| H14 | Characteristic drawn at random for each hostage at each round start, one third each; the mapper key `trait` (coward / neutral / brave / random) overrides it. **Visible to players: no, architect (conservative)**: nothing on the HUD, the name tag or the wire; players learn it only from the behaviour. **Human addition (2026-12-26): the characteristic stays hidden for now; in future it will be shown by a different model per characteristic, so the characteristic is kept as one small enum (`coward` / `neutral` / `brave`) with a single mapping function from characteristic to model path (`models/npc/hostage/<trait>.mdl` later; today every trait maps to the one hostage model), and no code outside that function assumes one model.** |
| H15 | The call is a crosshair trace on the hostage within 15 m (line of sight required); the normal Use search (`PLAYER_SEARCH_RADIUS`) also reaches it. |
| H16 | One roll per (hostage, caller) per press; a failed roll blocks that caller for 5 s; a success follows that caller until rescued, dead, called off (H18) or the leader dies. |
| H17 | Within 2 m a Use press always works for every characteristic (no roll), except the H32 refusal. |
| H18 | A second Use by the leader: it stops and stays. Another SF member can take a follower over with his own call (same rules). |
| H19 | A Rebel's Use: only the scared pose. **Replaced by H125 (P15cv).** |
| H20 | Unlimited followers per leader. |
| H21 | Gunfight nearby = a gunshot fired, a bullet impact or an explosion within R of the hostage in the last 3 s. Coward: R = 10 m, it flees to cover and stops following. Neutral: R = 10 m, it refuses a call; a following neutral stops and crouches until 3 s of quiet, then follows again. Brave: ignores it. |
| H22 | Cover: the nearest reachable spot out of line of sight of the fight position, at most 15 m away; it crouches and cowers there until an SF member comes within 2 m **and** presses Use. |
| H23 | Follows 1.5 to 3 m behind, waits when the leader is farther than 25 m with no path, stops following when the leader dies (stays, does not flee). **Crouches with the leader: no, architect (conservative)**: it walks or runs upright; it crouches only in the H21 pause and when cowering. |
| H24 | A hostage standing still is always sent; a following hostage is culled by the anti-wallhack like a player. |
| H25 | Win order: (a) every hostage dead -> the team of the player who killed the last one loses (H27); (b) every living hostage rescued, at least one rescued -> Special Force; (c) every Rebel dead -> Special Force; (d) every Special Force dead -> Rebels; (e) clock out with a living hostage not rescued -> Rebels. **(e) is kept exactly as written, architect (conservative)**: no CS "more than half rescued" rule. **Replaced by H124 (P15cv).** |
| H26 | The last-hostage rule applies only when every hostage of the round ends up dead (none rescued). **Replaced by H124 (P15cv).** |
| H27 | The killer is the attacker of the killing damage (a grenade's thrower, the C4's planter); his team loses, whichever team he is on. Killed by the world, a fall or a map hazard: no penalty; the round goes on by the other rows, or a draw when every hostage is dead. **Replaced by H124 (P15cv).** |
| H28 | Killing a hostage: -1 frag and a kill-feed line "X killed a hostage"; a rescue: +1 frag to the leader. **Replaced by H123 (P15cv).** |
| H29 | Zones: `func_hostage_rescue` brush; `info_hostage_rescue` point with a 128 u box; a map with neither: within 4 m of any Special Force spawn point. **A rescued hostage disappears, architect (conservative)**, as in CS (it counts as rescued for the round and is removed). |
| H30 | Humans are remembered by name plus the handshake client id when present, bots by name; a team change keeps it. **Replaced by H126 (P15cv).** |
| H31 | The memory lasts the whole map and is cleared on a map change. **Replaced by H126 (P15cv).** |
| H32 | At each round start each hostage rolls once per remembered SF hostage-killer: 50 % it refuses him (his calls never work, even at 2 m) and backs away when he comes within 5 m. **Stacking with a second kill: no, architect (conservative)**: 50 % whatever the number of kills. **Replaced by H126 (P15cv).** |
| H33 | Every hostage that dies while following lowers the obey chance of every hostage in later rounds by 10 points (brave 80 -> 70 ..., neutral 50 -> 40 ...), floor brave 30 %, neutral 10 %, for the map; coward unchanged. **Toward every caller (global), architect (conservative)**: the human wrote "hostage braveness decreases", not toward one player. **Replaced by H126 (P15cv).** |
| H34 | The last-hostage killer: 80 %, next round only, spawns with his loadout's secondary (the HK USP when he has none) and his melee weapon; no primary, no grenades. **Applies to bots and to a Rebel killer too, architect (conservative)**: the human wrote "whoever kills the last hostage". |
| H35 | SF bots plan routes to the objective; when a second route reaches it from another side (the last 15 m of the two routes share no link) the team splits: about 1/3 to 1/2 flank by it, the rest press on the main route and distract, and push in when the flankers arrive or after 20 s; when no other side exists the whole team takes the main route in two waves. |
| H36 | In bomb defuse the flank / distract planner is used by Special Force retaking a planted site. |
| H37 | Rebel bots split over the hostage groups like the site defence (`DecideDefence`), hold near them, never shoot a hostage on purpose, and hold fire while a hostage is in the line of fire. SF bots keep the same line-of-fire rule. **Changed by the human 2026-12-27** ("I want the rebel keep fighting even when a hostage is in the line of fire because Special force once rescue the hostage, its their responsibility to protect the hostage."): Rebel bots no longer hold fire or frags for a hostage in or near the line (they still never target a hostage on purpose and still respect real teammates); Special Force bots keep the hold-fire and hold-frag rule as built in P15cm.6. A ghost Rebel bot (Ghost on `cs_`) keeps its P15cf behaviour. **Replaced by H127 (P15cv).** |
| H38 | An SF bot uses the same call rules and rolls (no cheat), leads its followers to the nearest rescue zone and goes back for a refused or fled hostage. |
| H39 | Evidence on `cs_office` and `cs_italy` (SyPB waypoints) and a test-build map `tf_hostage`. |
| H40 | The `tf_mode_selftest` `cs_` rows change (section 4 table). |

### Added 2026-12-26: hostage navigation (human: "the hostage can use waypoint and nav mesh to navigate as well"; pre-approved "I only care about the final result")

Decided by the architect under that pre-approval; task P15cm.3b (`p15cm3b-hostage-nav-sources/`), before P15cm.6. Reading of "as well": the
hostage navigates like a bot or NPC on both sources and takes the moves **a person** can make, not every bot technique, and only what the NPC base
can execute (it has no ladder climbing).

| # | Decision |
|---|---|
| H41 | The hostage routes through `tf_nav_world` on the source `tf_nav_source::Choose` picks for every bot and NPC: the SyPB waypoints when a valid `.pwf` exists, else the navigation mesh (the saved `.tfnav`, else generated at map load and saved). Waypoints win (P15cb); no hostage-specific source rule or setting. Evidence on `cs_office` (waypoints) and on a `cs_` map without a `.pwf` (mesh). |
| H42 | Links: walk, run, **crouch** (it ducks), **drops up to 210 u** (the player's safe fall) and **plain jumps up to 46 u up and 96 u across**. Closed: crouch-jumps, boost (double) jumps, longer or higher jumps and drops, **ladders** (no NPC type can climb one) and swimming (not asked; no swim sequence). The jump / drop / crouch execution is the zombie NPC's (`CBaseNpcPlayer`), moved to a shared `tf_npc_move` and reused, not copied. With no route to its leader the hostage waits where it is at any distance and re-plans every second (H23 amended: was "waits only beyond 25 m"). |
| H43 | A body that is not its leader (a standing player, another hostage) in its way: it slides past when there is room; blocked 1.5 s, it re-routes around that link (avoided 5 s) when the new route is at most twice as long; else it waits. Its own leader keeps the P15cm.3 side-step. Nothing is learned map-wide. |
| H44 | A Special Force bot leading hostages (P15cm.6) plans its way to the rescue zone with the hostage's link rules, so it never leads them over a ladder or a jump they cannot take. |
| H45 | Round time (decided by the human 2026-12-27: "The round time could be changed to 5:00"): a hostage rescue round (`Mode::HostageRescue`: a cs_ map in Default or Ghost, or `tf_mode hostage`) lasts **5:00 (300 s)** unless the host set a time; every other mode keeps 2:30 (Zombie its own 3:00). `mp_roundtime` 0 (the new default) means "the mode's own default" (`tf_game_mode::DefaultRoundMinutes`, `tf_round_rules::RoundMinutes`); a host value (Create Server field typed to another time, or a server config) wins. The Create Server field shows 5:00 for Default or Ghost on a cs_ map (`tf_create_server::DefaultRoundSecondsFor`, updated on a map change while the field is untouched) and sends the default as 0, so a later map of another mode keeps its own default. |
| H46 | Early fetch (decided by the human 2026-12-27, after the P15cm.7 evidence of 0 rescue wins in natural play: "SF bots fetch hostages early"): at the start of a hostage round the Special Force bots head for the hostages straight away (no start spread, no flank / distract plan, a far enemy - farther than 800 u and no hit in the last second - is run past), so they reach and call hostages before the big fights near the hostage rooms. The early fetch lasts 45 s (`tf_bot::kEarlyFetchWindow`) and ends sooner when a Special Force bot sees a Rebel within 12 m of a hostage group (the Rebels hold the room); the P15cm.7 planner (H35) then makes its plan for the bots that are not leading hostages. Not changed: `DecideHostageTask`, the trait chances, the coward flee rule, the hostage follow behaviour, H37. |
| H47 | Bomb flank only when it is not too slow (decided by the human 2026-12-27): on a planted-bomb retake (H36) the Special Force use the flank plan only when the flankers can still arrive and defuse in time (`tf_bot_flank::FlankArrivesInTime`: bomb time left > flank travel x 1.3 + the hold bot's walk + 5 s + the defuse time + 1 s); otherwise everyone goes straight in (`TFBOTFLANK skip ... why=flank-too-slow`). The P15o defuser rules and `DefuseFeasible` are unchanged. |
| H48 | Rebel weapon ban in a hostage round (decided by the human 2026-12-27): in a hostage rescue round only (`Mode::HostageRescue`: a cs_ map in Default or Ghost, or `tf_mode hostage`) a Rebel may carry only **secondary weapons, shotguns, sub machine guns, the knife and the ballistic shield**; no other primary (rifles, marksman rifles, sniper rifles, machine guns) and **no grenade of any kind** (frag or flashbang). Special Force and every other mode are unchanged. A Rebel whose loadout holds a banned item spawns with the rest of it, without the banned item (no swap), as the as_ VIP ban; picking up a banned weapon (ground, weaponbox, armoury) is refused; `give` and the test commands stay as they are; humans and bots alike, single-player and multiplayer. One pure rule by weapon class with an allow-list (`game_shared/tf_hostage_ban.h`, `tf_hostage_ban::RebelMayCarry`), applied through `CHostageMode::WeaponBanned` (the loadout of a spawn, the pick-up, the bots' primary pool and grenades), pinned for every registry weapon by `tf_hostage_selftest` `TestHostageBan`. |
| H49 | Revert the early fetch (decided by the human 2026-12-27, after the P15cm.7b evidence: H46 lowered the hostages the bots rescued from 7 in 38 rounds to 2 in 54): the P15cm.7 behaviour is restored, the flank / distract plan is made at the round start and the bots leave the spawn with the start spread of P15cm.6. All H46 code is removed (`kEarlyFetchWindow`, `EarlyFetchOpen`, `FetchStartDelayMax`, `EarlyRunPast`, `RebelHoldsRoom`, the room-held plan gate, the `TFBOTFLANK early-fetch` lines and the test-build cvar `tf_dev_bot_early_fetch`, which has no use left). The leader's own 800 u run-past (P15cm.7, escort tuning) stays. H47 and H48 stay as they are. |
| H50 | Fix the escort (decided by the human 2026-12-27: the Special Force bots reach and call hostages in about 80 % of the rounds but never finish a rescue; fix what the measured causes show: escorts of 8000 u or more, hostages stuck with "no-route", leaders turning back for lagging followers). Hostage routes never lead to a rescue spot a hostage can enter and not leave (the goal is in the leader's hostage component), a hostage executes a drop link by walking to the ledge (and hopping a step of 18 to 46 u) instead of launching from the waypoint, a learned block of a hostage link ends after 45 s, a walk whose end is off the graph goes to the nearest waypoint, a leader waits in place up to 6 s for a lagging follower and turns back at most 2 times per escort (never for a straggler farther than 30 m or one he has no hostage route to), and the rescue spot is the nearest node by route length that is 4 m (at most 0.6 of the half width) deep inside a zone (`FindPathToAny`). Not changed: `DecideHostage` and the win rules, the trait chances, the coward flee rule and the follow rolls, H37, H48, waypoints always win. |
| H51 | Make cs_italy rescuable by bots (decided by the human 2026-12-28 after the P15cm.7c evidence of 1 hostage rescued by bots in 22 cs_italy rounds: "Do it, I only care about the final result"): the hostage routes are reviewed room by room on the installed `cs_italy.pwf` and every failing link is fixed in general code, never in the waypoint file (third-party data; a fix that only a data change could make is reported to the human). A rescue zone with no waypoint inside (a 128 u box) gets an approach node (the nearest by route that a hostage can reach and leave, within 10 m of the zone's middle with a clear straight walk into it) and the leader walks the last stretch off the graph to a spot inside the box on the side away from the approach; a drop link a hostage cannot walk (a wall it can neither climb nor hop before the ledge) is closed for hostages; the mapper's `kNodeNoHostage` flags stay respected unless they strand a hostage of the map (then they are advice on that map); following hostages take turns at a narrow link (jump, drop, crouch, a step of 18 u or more, a clear width under 76 u: one at a time, the others wait 72 u before its start, first come first served, a ticket lapses after 0.75 s of silence or 6 s, a hostage that waited 8 s goes anyway), shared hostage code in single-player and multiplayer; in spectator mode the "Spectating" text sits above the ALIVE / RESCUED / DEAD counts, never over them. Not changed: `DecideHostage` and the win rules, the trait chances, the coward flee rule and the follow rolls, H37, H48 and the leader-lag rule of H50, waypoints always win. |
| H52 | Bot rescue wins stay rare (decided by the human 2026-12-28 after the P15cm.7d evidence: 0 rescue wins in every natural row, an unopposed staged escort of `cs_italy` finishes all four hostages in about 200 s): the human accepts that in natural 5 v 5 bot play the rounds are decided by the fights (the Special Force eliminate the Rebels, or the other way round) before an escort can finish, so rescue wins by bots are rare. The staged runs show `cs_italy` is fully rescuable. **No more bot-rescue tuning**: P15cm.8 changes no bot behaviour; the acceptance shows rescue wins through the staged runs (`tf_test_hostage`, the unopposed escorts) and reports the natural rounds as they come. |
| H53 | Keep the stranding review (decided by the human 2026-12-28): `tf_hostage_server::ReviewStranding` relaxes a map's `kNodeNoHostage` waypoint marks (they are advice on that map) only when a hostage would otherwise have no way to a rescue zone (it fired on `cs_747`, on `cs_havana`, never on `cs_italy` after P15cm.7d); every other map keeps its marks respected. |

### Points the human did not decide (left out of scope until he asks)

- **Minimap hostage markers** (CS shows hostages on the CT radar): not asked; **none** in P15cm (architect, conservative).
- **Hostage count on the HUD**: part of the accepted P15cm.5 split ("hostages left / rescued on the round HUD"); shown to both teams.
- **Collision:** hostages are solid to players (as CS); a follower that blocks a doorway steps aside when its leader comes within 1 m and pushes into it.
