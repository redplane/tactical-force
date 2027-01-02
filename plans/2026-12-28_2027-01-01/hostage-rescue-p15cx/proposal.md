# P15cx: Hostage rescue - Special Force attack and rescue, Rebels ambush the escort routes, hostages run to a zone they see (architect proposal)

- **Status:** **ALL QUESTIONS ANSWERED by the human 2027-01-01 - READY FOR THE PRODUCT OWNER** (task folders 69-73, section 7). First answer
  (verbatim): "17. Yes, look for more. About the rest, I approve" (Q1-Q16 defaults, Q17 against the default, the 4 x route limit proposed for
  Q17 approved). Second answer (verbatim): "18. Ok, also, bots can use markman rifle like aug a3. 19. At least 40m. About the rest, I approve"
  (Q18 default plus marksman rifles, Q19 changed to 40 m, Q20-Q22 defaults; the changes to the existing self-tests listed in section 6
  approved). Decisions H135-H156 in section 5b; **H157 (later human input 2027-01-01: a ghost goes for a near hostage first) replaces H142's target order.** **Q23 answered 2027-01-01 (H158).** Nothing is designed per task yet and no code is written: the `architecture-design.md` files
  follow once the product owner has created the folders.
- **Sprint folder:** `plans/2026-12-28_2027-01-01/`. Task id **P15cx** is free (P15cw is the zombie knockback / spare rounds work, folders
  65-67, not touched here). Decision ids continue the hostage series at **H135** (H1-H134 are taken).
- **Current rules** this changes: `CLAUDE.md` "Hostage rescue (P15cm, P15cq, P15ct and P15cv ...)" and "Ghost equipment, knife and bots",
  `game/primext/TACTICAL_FORCE.md` "Hostage rescue on cs_ maps" and "Hostage rescue after P15cv", decisions H1-H134. The later decision wins.

## 1. Request (human, 2027-01-01, verbatim)

> (first message) "In hostage rescue mode:
> - If gameplay is default (not ghost), special force will become aggress to split and attack the rebel because they need to clear the paths
>   for hostages. Only 2 or 3 members of Special Force (depend on the total player) will go to Use hostage. That means other members will launch
>   initial attack while the hostage rescuer will go after to protect the hostages. Rebel will prefer ambush the special force in the ways
>   Special force will go to rescue hostages. If rebel sees special force reaching the hostage rescue zone, they will notice his teammates, other
>   rebel can consider reaching rescue zone to prevent the rescue
> - If gameplay is ghost, because ghosts use the melee weapon, so they will not actively launch attack to hostage spawn location, they will ambush
>   in the way the special force will go to bring the hostages to rescue zone. As I inspect in the previous games, ghosts in hostage rescue game,
>   they were very aggressive, they attacked the hostage spawn zone, it was wrong, in hostage rescue game play, Special force must do the best to
>   rescue the hostages.
> - In hostage rescue gameplay, Special Force must be more aggressive because the only way they can win the game is to bring hostages to rescue
>   zone or kill all rebels.
> - As I inspected in previous games, I didn't see hostages ran to hostage rescue zone. When they see the hostage rescue zone (normally the
>   hostage rescue zone is invisble, but they can be measured), with 50m, hostages can decide to run to rescue zone if it is safe."

> (addition, same day) "In addition, in the previous game, I saw special force always stuck at the hostage spawn point (cs_italy_cz),
> cs_italy should be the same. I don't want that. So 1 or 2 member of Special Force go to Use hostage and lead the hostage follow him, the rest
> will be aggressive, launch initial attack. The rest can notify to hostage rescuer which way is safe to bring the hostage to"

The addition is the later word: **1 or 2 rescuers** (not 2 or 3), and the attackers **tell the rescuer which route is safe**.

## 2. Understanding (architect's reading; to be confirmed by the answers)

Five changes, multiplayer only (hostage rounds exist only in multiplayer, H3), bots and hostages only (no rule for human players changes):

1. **Special Force bots (Default; Ghost by Q6): attack first, few rescuers.** Today (P15ct.5, H110-H112) every Special Force bot works for the
   escort: one leader per hostage group, two of three spare bots walk 6-12 m ahead of the leader, the rest flank, and **no Special Force bot
   hunts while a hostage needs rescue**. New: only **1 or 2 rescuers** (by team size) fetch, call and lead hostages; **every other bot is an
   attacker** that splits over the routes the hostages will take to the zone, pushes ahead and hunts the Rebels it finds (clearing the way)
   and **reports which route is clear**; the rescuers take the hostages along a route reported clear. Special Force must no longer stay stuck
   at the hostage spawn (cs_italy_cz, cs_italy; section 3b).
2. **Rebel bots (Default): ambush the escort routes, answer a zone alarm.** Today (P15cv.5, H127) the Rebels split into zone holders (at least
   half, standing within 15 m of a zone) and hunters that go first to the hostages' start positions. New: the Rebels **prefer ambush spots on
   the ways Special Force will take to rescue the hostages**; a Rebel bot that **sees Special Force reaching a rescue zone** raises an alarm and
   some other Rebels **go to that zone** to stop the rescue.
3. **Ghost bots on a hostage map: ambush only, never the hostage start area.** Today the ghost bots follow the same holder / hunter split as the
   other Rebels, and the hunters sneak to the hostage start positions (the human saw this and calls it wrong). New: ghosts **do not go to the
   hostage spawn area**; they ambush on the way Special Force bring the hostages to the zone.
4. **Hostages run to a zone they see within 50 m when it is safe.** Today (P15cq.6 / P15ct.8, H105-H109) a hostage nobody leads runs when its
   walking route to a zone is at most 80 / 50 / 30 m (brave / neutral / coward) and a long list of safety checks passes. The human never saw a
   run in real games.

5. **Long halls (Default only):** Special Force bots bring sniper and long rifles to push down long halls; Rebel bots (SMGs, shotguns,
   pistols only) prefer close-range ambush spots and avoid long sightlines (section 5, Q18-Q22).

## 3. Why the human never sees a hostage run (code and logs)

Checked in the code (`server/npc/npc_hostage.cpp` `TryStartZoneRun`, `game_shared/tf_hostage_lost.{h,cpp}`) and in the only natural-round
logs that exist (task 46 evidence, `46. P15ct.8 .../evidence.md` section 4, 5 v 5 bots, before P15cv). The human's real-game `engine.log`
holds no `TFHOSTAGE` lines (the real game is quiet), and no natural-round log exists after P15cv (the P15cv evidence extracts hold no zone-run
line), so the post-P15cv part below is read from the code; task 1 below starts with a short diagnostic run to count it.

| Cause | Evidence | Effect |
|---|---|---|
| **The hostages start too far from the zones.** | Task 46 natural rounds: the hostages stand **60 to 110 m of hostage route** from the zones; `hold why=far` 237 (cs_office) and 209 (cs_italy) of all holds. | A Held hostage at its start spot is beyond every trait's reach on the stock maps: it can only run after somebody moved it near a zone. |
| **A followed hostage never runs.** | `MayRun` requires `following == false` and control Held or Lost (`tf_hostage_lost.h`). | Every hostage near a zone is normally the follower of a Special Force member, so it never runs on its own. |
| **A Special Force member within 20 m stops it.** | H106 (`kWaitForSf`, `sf-near` 79 / 48 holds in task 46). | When a Special Force player is near, the hostage waits for him instead of running. |
| **The hand-over keeps it led.** | H104: the leader dies -> the nearest Special Force member within 10 m takes over with no roll. | The usual "Lost near a zone" case of task 46 (6 runs on cs_office, all from Lost hostages) became rarer after P15ct.7. |
| **After P15cv the Rebels sit at the zones.** | H122: Rebels spawn 15-40 m from a zone; H127: at least half the Rebel bots hold a post within 15 m of a zone. `RebelsWatch` holds the run (`why=zone`) when a Rebel is within 12 m of the zone with a line of sight, `why=route` within 10 m of the route, `why=rebel-near` within 8 m (ghosts count). | Even a hostage within reach finds the zone "held" almost all round, so the run does not start. |
| **10 s quiet windows and the first 10 s of Live.** | H107, H109. | Minor. |
| On cs_assault no hostage route to a zone exists (`stranded=4`, `no-route`). | Task 46 section 5. | No run is possible there by route. |

Conclusion: the rule works in the stage tests but its conditions almost never meet in a natural round, and P15cv made it worse. The human's
"sees the zone within 50 m" is a different trigger (sight and distance, not route length), and the answers to Q10-Q13 decide how many runs
the human will actually see. The task-46 evidence also notes the reach constants were the knob; the knob alone does not help while the
Rebels hold the zones and a near Special Force member stops every run.

## 3b. Why Special Force bots stay at the hostage spawn on cs_italy_cz / cs_italy (code and logs)

Logs available: the human's real-game run left only `dist/x64/tactical-force/maps/cs_italy_cz.hostage-spawns.cfg` (written 2027-01-01
00:35, header `swap=1 ... nav=waypoints points=12`: Special Force start at `info_player_deathmatch` beside the hostages, the Rebels in the
generated band near the zones); the real game logs no `TF` line. The natural cs_italy rounds of task 43 (P15ct.5, before P15cv) show the plan
on that map: `TFBOTFLANK plan objective=zone routes=1 from=hostages groups=1 leaders=1 escorts=2 flankers=1 bots=4 len=8198` (**one hostage
group, one route of 208 m**), Special Force won 1 of 7 rounds (5 lost by `sf-eliminated`, 2 by the clock), 1-2 hostages rescued per 7 rounds.
No natural cs_italy_cz bot log and no natural log after P15cv exist (the P15cv.6 cs_italy rounds were 1 minute long with the host playing), so
the post-P15cv part is read from the code; task 70 starts with a ~3-round diagnostic on both maps to confirm it.

| Cause (code) | Where | Effect at the hostage spawn |
|---|---|---|
| **Nobody hunts while a hostage needs rescue** (H110). Every Special Force bot whose task would be Hunt is turned into a Rescue role while the escort plan lives. | `server/bot/tf_bot_hostage_run.cpp` `HostageMissionStep` (`planOn && o.task == Hunt -> Role::Rescue`) | The whole team stays tied to the hostages. |
| **Escorts and the flanker wait for the leader.** An escort holds when the leader stands (`EscortAction` Hold); the flanker waits while it is ahead of the leader's progress (`FlankerPace` Wait, up to 20 s). | `game_shared/bot/tf_bot_escort.{h,cpp}` | While the leader calls, re-calls and waits for stragglers, three more bots stand at the spawn. |
| **The leader waits and turns back** for a lagging follower (up to 6 s, up to 2 turn-backs per escort), and a failed call roll locks him for 5 s; a coward follows only from 2 m; a gunfight makes a coward flee and a neutral refuse. | `tf_bot_hostage.h` `LeaderLagAction`, `kLeadWaitMax`, call rules H15-H24 | The leader is slow to leave with 4 hostages in one group. |
| **Re-fetch every 0.5 s.** Every hostage still Held or Lost gets a fetcher, escorts and flankers first (H112); task 43 logged `refetch ... state=held dist=9` / `dist=14` on cs_italy. | `tf_bot_escort::PickFetcher`, `server/bot/tf_bot_flank_run.cpp` | As soon as the leader takes some hostages away, the spare bots are sent back to the ones left at the spawn. |
| **Since P15cv the Rebel hunters walk straight to the hostage start positions** (`KnownGroups`, `TFBOTH hunt-target ... source=start`). | `server/bot/tf_bot_hostage_run.cpp` `ChooseKnownGroup` | The fight now happens at the hostage spawn; a fight always wins over the hostage task, and its noise makes the hostages flee or refuse, so the leader cannot leave and the fetchers keep coming back. |

Conclusion: with one group and one long route the P15ct.5 plan ties every Special Force bot to the hostage spawn until the whole group is out,
and P15cv brought the Rebel hunters to that same spot. The requested split (1-2 rescuers, the rest attack and clear the route) removes the
first four causes; the Rebel ambush change (Q7) removes the fifth. Note for "which way is safe": on cs_italy the route search found **only one
route** (`routes=1`, the second-route rule `kMaxDetour` 2.5 x route 1 rejects the others), so "which way" has one answer there unless the
route search is widened (Q17).

## 3c. Why ghost bots did not go for hostages near them (code, for H157)

No natural Ghost log after P15cv exists (the human's real game logs no `TF` line; the P15cv.6 Ghost extract `A3_office_ghost_extract.txt`
was a 1-minute host-played run), so this is read from `server/bot/tf_bot_ghost_run.cpp` (the P15cv.5 / P15cu.6b ghost hostage code); task 72
starts with a short diagnostic that counts `TFBOT ghost-hostage ... dropped why=` and `ghost-wait ... hostage=1` to confirm the mix.

| Gate (code) | Where | Effect |
|---|---|---|
| **Only a "hunter" may strike a hostage.** `GhostHostagePick` returns at once with `dropped why=holder` for every ghost the team split made a zone holder. The split gives the holders `max( ceil( n / 2 ), min( zones, n ))`: at least half the ghost bots, all of them with one ghost bot or when there are as many zones as ghosts. | `GhostHostagePick` (`if( !tf_bot_team::HostageHunter( m_index )) return drop( "holder" );`) | Half or more of the ghosts never go for a hostage, however near. |
| **The ghost-wait applies to hostages.** `HostageHuntMayGo( watchers )` is `MayStartApproach`: with two or more Special Force players seeing the way in the ghost waits, and after 4 s (`kWaitSwitchS`) drops the hostage and pauses 8 s. A led hostage always has its leader (and usually escorts) looking along the way. | hostage block before the target choice | A hostage that is being led (the usual case of a hostage near a ghost) is never struck. |
| **A Special Force player within 100 u or a recent hit blocks the start.** The hostage block runs only when `nearest > 100.0f || g.hostEnt > 0` and `!hitRecently` (3 s), and not while fleeing, guessing or pushing. | same block | Near a led group the leader is often within 2.5 m, or a shot hits the ghost: the ghost fights the player instead. |
| **Sight only, through the view cone, every 0.25 s.** The pick uses `tf_bot_hostage_intel::SeenNow` (own `SeeCheck` with the view cone, 25 m, the trace budget). | `GhostHostagePick`, `tf_bot_hostage_intel::Update` | A hostage beside or behind the ghost is not "seen". |

H157 removes the first three gates for a hostage within 10 m and replaces the view-cone check with a clear line within 10 m (task 72).

## 4. Decisions this would replace (the later decision wins)

| Area | Replaces | What changes |
|---|---|---|
| Special Force bot roles | P15ct.5 escort plan: H110 (one leader per group, escorts 2 of 3 spare bots, flankers the rest; "while a hostage needs rescue no Special Force bot hunts"), H89 (escorts 6-12 m ahead), H112 (fetchers named from escorts / flankers first) | 2-3 rescuers (Q1, Q2); the rest attackers that split over the routes and hunt (Q3, Q4) |
| Special Force bot leader | H111 (a leader stops at most 2 s for an enemy within 15 m and never chases) | kept for the rescuers unless Q5 says otherwise |
| Rebel bot roles | P15cv.5 / H127 (holders = max( ceil( n / 2 ), min( zones, n )), hunters go to the hostage start positions first), H87, H88 | ambushers on the escort routes, a zone alarm (Q7-Q9) |
| Ghost bots on cs_ | P15cv.5 / H127 ghost part, P15cu.6b cs_ mission (hunt and swing at hostages from their start positions) | ambush only, never the hostage start area (Q8) |
| Zone run | P15ct.8 H105 (route reach 80 / 50 / 30 m by trait), H106 (no run while a Special Force member it sees is within 20 m), H107 safety list, H109 | sight of the zone within 50 m (Q10-Q13) |

Kept unless an answer says otherwise: hostage control states (H125), strict follow and hand-over (H96-H104), never-stall (P15ct.10), the win
rules (H124), the minimap (H128), who learns the counts (H129, H132), the spawns (H121, H122), weapon rules (H131, H133), the Special Force bot
hold-fire rule for hostages (`HoldsFireFor`, `PickClearAimPoint`) and the frag-near-hostage rule, a Rebel bot holding fire for no hostage and
shooting a hostage it sees (H127), self-defence first.

## 5. Open questions for the human (each with a recommended default)

**All answered 2027-01-01:** Q1-Q16 and Q20-Q22 with their defaults, Q17 against its default, Q18 with marksman rifles added, Q19 at 40 m
(section 5b).

**Special Force bots**

- **Q1 (H135). How many rescuers?** "1 or 2 member of Special Force" (the addition replaces "2 or 3"). Default: count the living Special Force
  players (bots and humans) at the first live tick: **1 to 4 players -> 1 rescuer, 5 or more -> 2**; with 2 or more players at least one is an
  attacker. Please name the exact split if different (for example 2 rescuers only when there are two hostage groups).
- **Q2 (H136). Do human players count as rescuers?** Default: **yes** - a human Special Force player who leads at least one hostage counts as one
  rescuer, so the bots name fewer rescuers (a bot cannot know whether a human will Use hostages before he does). When the rescuer count is above
  the hostage groups, the extra rescuers fetch the largest group together. A rescuer that dies is replaced by the nearest attacker after 2 s.
  **Only rescuers fetch**: the every-0.5 s re-fetch by any spare bot (H112) is dropped, so attackers never go back to the hostage spawn.
- **Q3 (H137). Where do the attackers go?** "split and attack the rebel ... clear the paths for hostages". Default: the attackers are dealt over
  up to **3 routes from the hostage groups to the rescue zones** (the existing route search of `tf_bot_flank`, at least one attacker per route),
  **run** them from their spawn toward the zone end (on a swapped map they start beside the hostages; on an unswapped map they start near the
  zones and sweep the routes toward the hostages), fight every Rebel they see or hear on the way and **may chase a Rebel up to 15 m off the
  route**; when they reach the end of their route they hold the zone's entrances until the rescuers arrive, then hunt freely. When no hostage
  is left to rescue, every Special Force bot hunts.
- **Q4 (H138). When do the rescuers leave with the hostages, and on which route?** "the hostage rescuer will go after to protect the
  hostages", "The rest can notify to hostage rescuer which way is safe". Default: the rescuers fetch and call at once; a rescuer **leads out
  along the route the attackers report clear** (Q15), the shortest clear one; while no route is clear he holds with his followers in cover near
  the hostage spawn for **at most 20 s**, then takes the route with the most living attackers on it (so Special Force never stays stuck at the
  spawn); a route reported unsafe while he walks it makes him re-route at the next junction if another route is clear. He leaves with the
  hostages that follow him: a hostage that refused or fled is left to the second rescuer (or to a second trip), not waited for beyond today's
  6 s. While leading he keeps today's leader rules (H111: shoot on the walk, stop at most 2 s, never chase).
- **Q15 (H149). What makes a route "safe" (clear)?** Default: a route (from the hostage group to a zone) is **clear** when at least one living
  attacker has walked it to within 10 m of its zone end (or to its middle, for the half nearest the hostages) and **no living Rebel was seen or
  heard by any Special Force bot within 15 m of that route in the last 10 s**; it becomes **unsafe** again as soon as one is. The report is
  team knowledge among the Special Force bots (what bots really saw or heard, no wallhack). Please say if "safe" should mean something else
  (for example "every Rebel seen near the route killed").
- **Q16 (H150). Do human players get the hint?** Default: **yes, as a team chat plan line from an attacker bot** through the existing bot
  chat rationing (P15co.6, host setting `tf_bot_chat`), for example "Route via the market is clear" naming the route by the nearest map place
  (or "left / middle / right" when the map has no place names), at most one line per route change; **no minimap drawing**. Options: a
  minimap line for Special Force; or no hint for humans (bots only). A human Rebel never gets it.
- **Q17 (H151). A map with only one route (cs_italy today).** Default: keep today's route search (up to 3 routes, a second route at most 2.5 x
  the first); with one route the attackers all sweep it in two waves and the rescuer follows when it is clear. Option: widen the search
  (for example 3 x) so cs_italy gets a second route.
  **Answer (2027-01-01): against the default.** The human, verbatim: "17. Yes, look for more". Widen the route search (H151, section 5b).
- **Q5 (H139). "More aggressive" beyond the attacker role?** Default: **no other change** (no clock rule, no change of the general fight code);
  the aggression comes from the attackers hunting instead of escorting. Option: in the last 60 s every attacker pushes to the nearest zone.
- **Q6 (H140). Ghost match: does the Special Force split (rescuers / attackers) apply too?** The first point says "default (not ghost)", the
  third point says "In hostage rescue gameplay". Default: **yes, the same split in a Ghost match** (attackers sweep the routes where the ghosts
  now ambush).

**Rebel bots**

- **Q7 (H141). Default (non-ghost) Rebels: all ambushers, or some still hunt hostages?** "Rebel will prefer ambush". Default: **every Rebel bot
  takes an ambush spot** on the routes Special Force will take (the hostage-to-zone routes, and on an unswapped map also the spawn-to-hostage
  routes), spread over the routes, **at least 15 m from every hostage start position and outside every zone**; no zone holders and no hunters
  at the start. A Rebel still **shoots any hostage it sees** (H127) and fights Special Force in sight (self-defence first). Option: keep one
  hunter (going to the hostage start positions) when the team has 4 or more Rebel bots.
- **Q8 (H142). Ghost bots: what does an ambushing ghost strike?** Default: the ghost ambushes on the hostage-to-zone routes only (never within
  15 m of a hostage start position), strikes **the Special Force player passing** (the leader first, by the existing sneak / back-strike code),
  and **swings at a hostage only when it passes within its ambush reach** (about 10 m) and no other Special Force player sees the way in; it
  never walks to the hostage spawn area. The flashbang flank stays.
- **Q9 (H143). The zone alarm: what triggers it, who answers?** "If rebel sees special force reaching the hostage rescue zone, they will notice
  his teammates, other rebel can consider reaching rescue zone". Default: a Rebel bot (ghosts too) that **sees a Special Force player leading at
  least one hostage within 30 m of a rescue zone** (by its own sight, no wallhack) raises the alarm for that zone; the **2 nearest Rebel bots by
  route that are not in a fight** (1 when the team has 3 or fewer bots) leave their spots and go to that zone, for as long as the escort is
  there plus 10 s, then return to ambush; one alarm per zone per 15 s. The bot that saw it says a team plan line through the existing bot chat
  rationing (P15co.6) so human Rebels see it too. Please say if "reaching" should also count a Special Force player without hostages, and how
  many Rebels should answer.

**Weapons and ranges: long halls (second addition, 2027-01-01)**

> (second addition, verbatim) "Also, in hostage rescue (default) gameplay, in cs_italy_cz, cs_italy, ... I saw there are many long hall, so
> Special Force can use sniper rifle to advance. Because of this, Rebel should prefer ambush because they use SMG, which has less damage and
> less range than rifles"

Reading: in the **Default** game play only (in Ghost, Special Force may carry no sniper or marksman rifle, P15cu.4), Special Force bots use
sniper and long rifles to push down long halls; the Rebel bots, who carry only SMGs, shotguns, pistols, the knife and the shield in a hostage
round (H54-H56, H131), take **close-range** ambush spots (corners, doorways, the near end of a hall) and avoid long sightlines.

What the code does today (checked):
- **Bot weapons:** every bot gets a class (shotgunner / rifleman / sniper / SMG) balanced over the team by `tf_bot_class_weights` (default
  `1 1 1 1`, `tf_bot::AssignBalanced`, `server/bot/tf_bot_manager.cpp`), then a primary: from its class with a 40-70 % chance, else any
  primary of the pool (`tf_bot::RollPrimary`, `server/bot/tf_bot_loadout_run.cpp`). Nothing depends on the map or the team's job: about a
  quarter of the Special Force bots are snipers by chance, not on purpose. The hostage ban removes rifles and snipers from the **Rebel** pool
  (`TFBOT loadout pool banned ... why=hostage`), so a Rebel "sniper" or "rifleman" bot falls back to an SMG or shotgun; Special Force bots roll
  from the full pool (snipers removed only in Ghost).
- **Fighting by weapon:** bots already fight by the weapon in hand (`game_shared/bot/tf_bot_weapon_tactics.h`, P15cf.4: range bands close
  < 8 m / medium 8-30 m / long > 30 m, snipers zoom at long range, shotguns close in to 5 m and SMGs to 10 m, shotgun useful to 15 m, SMG to
  30 m). That is how a bot shoots once it has a target, not where it stands.
- **Choosing positions:** **no position choice reads the sightline length or the weapon's range.** The Rebel guard post (`PickGuardPost`,
  a node within 15 m that sees an entrance, cover / camp nodes first), the ghost ambush spot (`tf_bot_ghost_sneak::AmbushScore`: 3-10 m from
  the route, not seen from it, corners preferred) and the escort walk ignore both. The navigation graph has a `kNodeSniper` flag (from the
  waypoints or the generated mesh) but only the zombie bots and the map-point list read it; no hostage-round role does.
- **`tf_bot::PickBestItem`** (`game_shared/bot/tf_bot_pickup.h`) picks a stronger weapon class a bot sees on the floor (a Rebel only within
  15 m of route, P15cq.1); it has no map or range preference.

- **Q18 (H152). How many Special Force bots carry a sniper or long rifle in a Default hostage round?** Default: the **attackers** are given
  their primary by role, not by chance: **one attacker in three (at least one when there are 2 or more attackers) gets a sniper rifle (AWP,
  Scout, AR-10, Dragunov by the ordinary roll inside the sniper class), the other attackers a rifle (rifleman class)**; the rescuers keep
  their rolled primary. Only on a map that has a long hall on an escort route (Q19); otherwise the normal roll. Option: every Special Force bot
  rolls a sniper / rifle on such maps.
  **Answer (2027-01-01): default, plus marksman rifles.** The human, verbatim: "18. Ok, also, bots can use markman rifle like aug a3": the
  long-range attacker's primary is drawn from the sniper rifles **and the marksman rifles** (AWP, Scout, AR-10, Dragunov, AUG A3).
- **Q19 (H153). What is a "long hall"?** Default: measured once per map load on the escort routes (the routes the attackers sweep, Q3): a
  straight stretch with a clear line of sight **at least 30 m long** (the start of the "long" band of the bot weapon rules), found by tracing
  between route nodes; a map has long halls when its routes have at least one. cs_italy and cs_italy_cz are expected to have them; the
  diagnostic of task 70 lists them per map (`TFBOTFLANK hall route= len= from= to=`).
  **Answer (2027-01-01): at least 40 m** (verbatim: "19. At least 40m"), not 30 m.
- **Q20 (H154). How does a Special Force sniper "advance" down a hall?** Default: an attacker with a sniper or marksman rifle stops at the
  near end of a long hall (a node with a line of sight down it, a `kNodeSniper` node first), scopes and holds it for **up to 8 s** while the
  rifle and SMG attackers move down it, then moves to the next end (leap-frog). A rescuer with followers never stops for this.
  **Answer (2027-01-01): default.**
- **Q21 (H155). How short is a Rebel ambush?** Default: a Rebel bot (not ghost: their ambush is already 3-10 m, Q8) picks an ambush spot
  **within 3 to 12 m of the escort route**, at a corner, doorway or the near end of a hall, that **does not see along the route farther than
  15 m** in the direction Special Force come from (so a sniper down the hall cannot see it first); a spot whose sightline down the route is
  longer than 30 m is refused. It fires when the first Special Force player comes within its weapon's useful range (shotgun 15 m, SMG 30 m,
  pistol 20 m) and not before. Option: other distances.
  **Answer (2027-01-01): default**, with the hard limit moved to match Q19: a spot whose sightline down the route is **40 m or longer** (it
  looks down a long hall) is refused; the 15 m is the preferred limit (spots seeing at most 15 m score first, 15-40 m only when no shorter
  spot exists on that route).
- **Q22 (H156). Does this change the Rebel or Special Force bot loadout anywhere else (Ghost, other maps, other game plays)?** Default:
  **no** - only Default hostage rounds on a map with a long hall on an escort route; the Rebel pool is unchanged (SMGs, shotguns, pistols,
  the knife and the shield, H54-H56, H131); no human player's loadout changes.
  **Answer (2027-01-01): default.**

**Hostages**

- **Q10 (H144). "within 50 m": straight line or walking route?** "they can be measured". Default: **straight line** from the hostage's eyes to the
  nearest point of the zone (its brush box, the 128 u point box or the 4 m circle), with **a line of sight to any point of the zone** ("sees");
  the run itself then walks the hostage route, which must exist and be at most **1.5 x 50 m = 75 m** (a zone seen across a wall with a long way
  round is not run to).
- **Q11 (H145). Every trait the same 50 m?** Default: **yes, 50 m for brave, neutral and coward alike**; the traits differ only by how long it
  must be quiet (3 / 5 / 8 s, H107) and by the reaction on the way (H108). And does the old route rule stay alongside (a brave hostage whose zone
  is 80 m by route but not in sight)? Default: **replaced** - only the sight rule.
- **Q12 (H146). Does a hostage that follows a Special Force player run ahead when it sees the zone?** This is the case the human sees most
  often (a led group near the zone while the leader fights). Default: **yes** - a following hostage that sees a zone within 50 m and is safe
  (Q13) leaves its leader and runs in; it counts as a rescue for the target and **the leader still gets his +1 frag** (he brought it there).
  Option: no, only hostages nobody leads (today's rule) - then the human will rarely see a run.
- **Q13 (H147). What is "safe"?** Default: **no shot, impact or blast within 15 m for the trait's quiet window, no living Rebel seen in that
  window or within 8 m, and no Rebel with a line of sight within 10 m of the run** (H107 a-c kept, the 12 m zone check folded into the route
  check); **the "a Special Force member within 20 m" hold (H106) and the first 10 s of Live (H109) are dropped** for the sight rule.

**Evidence**

- **Q14 (H148). Evidence size.** Default: per the human's "go faster": **cs_office, cs_italy and cs_italy_cz, Default and Ghost, about 3 rounds each**, 5 v 5
  bots, the test-build stages for each task, one real-build smoke. The counts reported (runs started / rescued alone, rescuers and attackers per
  round, ambush spots and alarms, results per round) are observations, not targets (H52); one measured check is a target: **on cs_italy_cz and cs_italy no Special Force bot
  other than a rescuer is still within 15 m of the hostage spawn 30 s after Live** (the human's complaint).

## 5b. Decisions H135-H156 (human 2027-01-01: "17. Yes, look for more. About the rest, I approve"; "18. Ok, also, bots can use markman rifle like aug a3. 19. At least 40m. About the rest, I approve")

| Id | Source | Rule | Replaces |
|---|---|---|---|
| H135 | Q1 | Rescuers by the living Special Force players (bots and humans) at the first live tick: 1-4 players -> 1 rescuer, 5 or more -> 2; with 2 or more players at least one attacker. | H110 (one leader per group, escorts, flankers) |
| H136 | Q2 | A human Special Force player leading at least one hostage counts as a rescuer; extra rescuers fetch the largest group together; a dead rescuer is replaced by the nearest attacker after 2 s; **only rescuers fetch** (no re-fetch by spare bots). | H112 (re-fetch by any spare bot) |
| H137 | Q3 | Attackers are dealt over up to the planned routes between the hostage groups and the zones (at least one per route), run them, fight every Rebel seen or heard, may chase up to 15 m off the route, hold the zone entrances at the route's end until the rescuers arrive, then hunt; with no hostage left to rescue every Special Force bot hunts. | H110 ("no Special Force bot hunts while a hostage needs rescue"), H89 (escorts 6-12 m ahead) |
| H138 | Q4 | Rescuers fetch and call at once, lead along the shortest route reported clear; with none clear they hold in cover near the hostage spawn at most 20 s, then take the route with the most living attackers; re-route at a junction when their route turns unsafe and another is clear; they leave with the hostages that follow (no wait beyond today's 6 s); H111 leader rules kept. | - |
| H139 | Q5 | No other aggression change (no clock rule, no change of the general fight code). | - |
| H140 | Q6 | The rescuer / attacker split applies in a Ghost match too. | H110 in Ghost |
| H141 | Q7 | Default Rebel bots: every one takes an ambush spot on the routes Special Force take (hostage-to-zone; on an unswapped map also spawn-to-hostage), spread over the routes, at least 15 m from every hostage start position and outside every zone; no zone holders, no hunters at the start; a hostage seen is still shot (H127), self-defence first. | H87, H88, H127 (holders and hunters) |
| H142 | Q8 | Ghost bots ambush on the hostage-to-zone routes only (never within 15 m of a hostage start position), strike the passing Special Force player (the leader first), swing at a hostage only when it passes within about 10 m and no other Special Force player sees the way in; the flashbang flank stays. | H127 ghost part, P15cu.6b cs_ mission |
| H143 | Q9 | Zone alarm: a Rebel bot (ghosts too) that sees a Special Force player leading at least one hostage within 30 m of a zone raises it; the 2 nearest Rebel bots by route not in a fight (1 with 3 or fewer bots) go to that zone while the escort is there plus 10 s, then return; one alarm per zone per 15 s; a team plan chat line (P15co.6 rationing) tells human Rebels. | - |
| H144 | Q10 | A hostage runs to a zone it **sees** (line of sight to any point of the zone) within **50 m straight line** of the nearest point of the zone; the hostage route there must exist and be at most 75 m. | H105 (route reach 80 / 50 / 30 m) |
| H145 | Q11 | 50 m for every trait; the traits differ only by the quiet window (3 / 5 / 8 s) and the reaction on the way (H108); the old route-only rule is replaced. | H105 |
| H146 | Q12 | A hostage that follows a Special Force player also runs ahead when it sees a zone within 50 m and is safe; it counts as a rescue and the leader still gets +1 frag. | the strict follow's "never leaves its rescuer" for this case (H96-H104 otherwise kept) |
| H147 | Q13 | Safe = no shot, impact or blast within 15 m for the trait's window, no Rebel seen in that window or within 8 m, no Rebel with a line of sight within 10 m of the run; the 20 m Special Force hold and the first 10 s of Live are dropped for this rule. | H106, H107 (zone check folded in), H109 |
| H148 | Q14 | Evidence: cs_office, cs_italy, cs_italy_cz, Default and Ghost, about 3 rounds each, 5 v 5 bots, the task stages, one real-build smoke; counts are observations; one target: on cs_italy_cz and cs_italy no Special Force bot other than a rescuer within 15 m of the hostage spawn 30 s after Live. | - |
| H149 | Q15 | A route is clear when an attacker has reached within 10 m of its zone end (or its middle, for the half nearest the hostages) and no Rebel was seen or heard by a Special Force bot within 15 m of it in the last 10 s; unsafe again as soon as one is. Team knowledge of the bots only, no wallhack. | - |
| H150 | Q16 | Human Special Force players get the clear-route hint as a team chat plan line from an attacker bot (P15co.6 rationing, `tf_bot_chat`), naming the route by the nearest map place (else left / middle / right), at most one line per route change; no minimap drawing; never to a Rebel. | - |
| H151 | Q17 (against the default) | **Widen the route search** so cs_italy, cs_italy_cz and maps like them get more than one route: in a hostage round the second and third routes may be up to **4 x** route 1 (approved with "the rest"), instead of the 2.5 x of `tf_bot_flank::kMaxDetour`, keeping the "last 15 m share at most 25 %" distinctness rule; the planted-bomb retake keeps 2.5 x. Task 70's diagnostic logs `TFBOTFLANK plan ... routes=` per map before and after. | P15cq.10 / H68 route limit (hostage rounds only) |
| H152 | Q18 | In a Default hostage round on a map with a long hall on an escort route, the attackers get their primary by role: one in three (at least one when there are 2 or more attackers) a **sniper or marksman rifle** (AWP, Scout, AR-10, Dragunov, AUG A3), the others a rifle; rescuers keep their rolled primary; otherwise the normal roll. | the random class roll for these bots |
| H153 | Q19 | A long hall: a straight stretch of an escort route with a clear line of sight **at least 40 m** long, measured once per map load (`TFBOTFLANK hall`). | - |
| H154 | Q20 | A sniper or marksman attacker holds the near end of a long hall (a `kNodeSniper` node first), scoped, up to 8 s while the others move down it, then leap-frogs; a rescuer with followers never stops for this. | - |
| H155 | Q21 | A Default Rebel ambush spot is 3-12 m from the escort route at a corner, doorway or the near end of a hall; spots seeing at most 15 m down the route come first, 15-40 m only when no shorter spot exists on that route, **40 m or more is refused**; it fires only inside its weapon's useful range (shotgun 15 m, SMG 30 m, pistol 20 m). | H141 spot choice (refined) |
| H156 | Q22 | Only Default hostage rounds on a map with a long hall change; Ghost, other maps and game plays, the Rebel pool (H54-H56, H131) and human loadouts are unchanged. | - |
| H157 | human 2027-01-01 ("I didn't see ghost prioritized killing hostages when the hostages were near them") | **Target order of a ghost bot on a hostage map: a near hostage first.** A living hostage (any state but Rescued or Dead) within **10 m** straight line of a ghost bot, with a clear line from its eyes (no view cone: at that distance it is noticed; never through a wall), and a walking route of at most 15 m, is that ghost's **first target, ahead of every Special Force player**: it leaves its ambush spot (or its answer to an alarm) for it, the ghost-wait ("two or more Special Force see the way in") does **not** hold it back, a Special Force player within 2.5 m or a hit in the last 3 s does not cancel it, and it does not have to be a "hunter" (every ghost bot may). The knife then strikes the hostage (the sneak pace only while the hostage is more than 3 m away and nobody sees the ghost; else the dash). When no hostage is that near the H142 order applies (the passing Special Force player, the leader of hostages first). The ghost still never walks to the hostage spawn area (H142) and never learns a hostage through a wall. The 10 m is the "about 10 m" of H142 and the ghost sneak range `kSneakM` 10 m. | H142's target order (Special Force first; a hostage only with no Special Force watching), and in the code the holder refusal, the hostage ghost-wait and the `nearest > 100 u` / hit-recently gates of the P15cv.5 ghost hostage pick |
| H158 | Q23, human 2027-01-01 ("calculate multiple routes, depends on the experience in the past, pick the best ones (at least 1) for the current route") | Hostage-round escort routes: up to 5 candidates per hostage group (4x detour, 10 attempts, distinctness measured without each route's first and last 15 m); a per-map record `maps/<map>.tfroutes` (kept across map loads, BSP and navigation hash checked, faded with a 1 h half-life, weight cap 20, never committed) of each route's use, hostages led / rescued / lost on it, Special Force deaths and Rebel contacts; score = (rescued + 1) / (rescued + lost + 2) minus 0.05 per Special Force death per round used (cap 0.3), plus an exploration bonus 0.35 x sqrt( ln( total + 1 ) / ( used + 1 )); the round uses the best route and every route within 0.15 of it (at most 3, at least 1); the rescuer takes the best-valued clear route; Rebel and ghost ambushers watch every candidate, more on the routes Special Force used most. | H151's "keeping the last 15 m rule" for hostage escort routes; H138's "shortest clear route" (now the best-valued clear route, length as tie-break) |
| H173 | human 2027-01-01 ("Stay with hostages"), task 76 | Rescuer leash: until he leads out, a rescuer fights only an enemy within 15 m of him or of the hostage group, or one that hit him in the last 2 s; no hunt, no chase, no grenade throw; he walks back to the group after a fight (architect's numbers). Attackers unchanged. | H139's "no change of the general fight code" for rescuers |
| H174 | human 2027-01-01 ("Leave at once"), task 76 | No wait: when collecting ends the rescuer leads out at once on the best-valued route (H158), clear or not; he switches at a junction when his route turned unsafe and another is not unsafe and valued at least as high. **Architect's choice:** the middle-of-route hold is removed too (it was the same wait later), so fix 4 holds by construction. | H138's 20 s wait and its middle hold |
| H175 | human 2027-01-01 ("Some members from special force must guard and cover the rescuers"), task 76 | Guards. **Architect's choices** ("Do it, I care about the final result"): guards = min( rescuers, living Special Force players - rescuers ) (5 v 5: 2 rescuers, 2 guards, 1 attacker), bots only, one per rescuer, a human rescuer gets one too; few bots: attackers dropped first, then guards, never the rescuer; a guard stays within 8 m of the group (a cover spot 4-8 m toward the threat while collecting, 5 m ahead on the route while leading), fights an enemy within 20 m of the group or one that hit him, chases at most 8 m beyond, never hunts; a dead rescuer's guard takes his role at once and a new guard comes from the attackers after 2 s; H104 unchanged (the guard, within 8 m, is the natural hand-over). Guards count with the rescuers in the H148 30 s check. | H135 / H137's "every other bot attacks"; H136's replacement by the nearest attacker (now the guard first) |
| H176 | human 2027-01-01 ("Yes, change it"), task 76 | `TestDecideHostageTask` may change an expectation where fix 1 changes the rule (the collect ring by path with hysteresis, the kept target, the 8 s cap); each change listed with its reason. | - |
| H177 | human 2027-01-01 ("One more fix round"), task 83 | One guard for two rescuers: 2 rescuers -> 1 guard; 1 rescuer -> 1 guard only when at least 2 other Special Force players are left (5 v 5: 2 rescuers, 1 guard, 2 attackers). **Architect's choice:** the single guard covers the rescuer who leads followers now (both leading: more followers, then farther from his zone; none leading: the one named at Live, the group with more hostages), re-chosen every 2 s with a 5 s hold; a human rescuer counts like a bot. | H175's guard count |
| H178 | same, task 83 | A leader with followers never stops for a fight: he shoots while he keeps walking the route; never chases or turns back. **Architect's choice:** the non-fight pauses stay (the 6 s wait for a lagging follower, task 76's in-zone wait and walk-through). | H111's 2 s stop within 15 m |
| H179 | same, task 83 | Hand-over reach 20 m (feet to feet), line of sight from the hostage, nearest first, no roll, any trait, the 2 s late window kept; human and bot leaders alike. **Architect's choice:** a bot (attacker or guard) that receives hostages becomes a rescuer of that group; ties go to the first found at the nearest straight distance. | H104's 10 m |
| H180 | same, task 83 | Second trip. **Architect's choice:** a rescuer with followers leads them out first; a rescuer with no followers whose group is done (no living hostage of it left un-followed) takes the nearest group by path with a Held or Lost hostage that no other rescuer or human leader is fetching (live positions, H128); none left: he hunts. | the task-76 regroup only when a group has no living hostage |
| H181 | same, task 83 (task 76 deviation accepted) | 30 s check: a bot rescuer passes when within 15 m of his group, or (**architect's definition**) his path distance to it fell by at least 5 m in the last 5 s and since Live he ran no hunt or chase and fought no enemy beyond the H173 leash (`state=at-group|walking|strayed`, pass `rescuers-strayed=0`). H148's check unchanged. | task 76's "every rescuer within 15 m at 30 s" |
| H182 | human 2027-01-01 ("Attackers will attack to clean the route, the rescuer will follow. Rescuers should not go alone"), task 86 | Attackers clear the rescuer's route ahead of him; he, his hostages and his guard follow and never walk a stretch no teammate went through first. **Architect's choices:** the front = the farthest point of his route reached in the last 20 s by a living clearing teammate within 8 m of it (attackers, humans; a teammate's death stops counting at once); the rescuer stays 8 m behind the front, attackers hold beyond 30 m ahead and go on within 20 m; at his first follower the attackers go to his route (H158's pick), two leading rescuers share them by followers (at least one each); no attacker: his guard clears 15 m ahead, else a borrowed free bot; a stalled front (10 s): he holds in cover and every free attacker is sent to him, re-route only to a route with a clearer ahead; he goes alone only as the last living Special Force player or after 20 s when only humans are left (logged); the walk to the hostages (no followers) is a walking fight (H178 extended) with no answer / hunt / search tasks (the `rescuers-strayed` cause of task 83: the heard-shot answer and hunt tasks reached rescuers, and a permitted fight stopped the approach); H181 adds the passing state `held` (behind the front). | H174's "leave at once" and H137's independent sweep while a rescuer leads |
| H183 | human 2027-01-01 ("Keep rule, speed it up"), task 87 | H182 kept (never alone), made a moving group. **Architect's choices:** the front is **live**: the nearest living clearer (attacker, human, shared-route clearer) ahead of the rescuer within 8 m of his route now, no 20 s memory; the rescuer walks to front - 12 m whenever that is more than 1 m ahead; clearers walk to rescuer + 18 m, hold beyond 20 m ahead and go on within 15 m (gap 12-20 m), dispatched at the first follower; a rescuer whose last clearer dies borrows the nearest free bot at once, holds at most 10 s, then his guard walks 12 m ahead as the front, else he goes on (`no-clearer-left`, `last-alive`, logged); the guard walks 4 m behind the last follower while clearers lead; a long-rifle hall hold only while another clearer is ahead; a leader stands at most 5 s without a named reason (call, follower lag, in zone, front within 12 m, the last capped at 15 s); the route trap (task 86 cs_italy_cz slot 11: `WalkTo` with a loose goal node equal to the node under him went straight at a route point behind a step, no path, no unstuck) is fixed by a node-by-node route walk with a forced search and a stuck watchdog (3 s replan, 6 s unstuck). | H182's 8 m-behind-a-20 s-front spacing and the 30 m clearer hold |
| H184 | human 2027-01-01 ("Rebel can only win when they kill all Special Force member or kill all hostages; Special Force will win when they can rescue at least 1 hostage or kill all the rebel"; answers 1 and 2), task 88 | Win rule of a hostage round: Special Force win at the **first** rescued hostage or when every Rebel is dead; the Rebels win when **every** hostage is dead (any death counts), when every Special Force player is dead, or when the clock runs out with no rescue (`hostages-not-rescued`). N = 0: elimination. **Task 87 (H183) is cancelled** by the same input. | P15cv.3's ceil( N / 2 ) targets (C2, H124's targets) |
| H185 | human answer 3, task 89 | Formation on the walk out: the attackers in front, then the hostages, the rescuer last covering the rear (the hostages follow the group's front, not only the player who called them). | the strict follow's "the hostages walk behind the one who called them" for a bot group (H96-H104 otherwise kept) |
| H186 | human answer 4, task 89 | Sequence: the rescuers (1-2) go and Use the hostages; the attackers group with the rescuer at the hostages; then the group walks out together, the attackers leading. | H182 / H183 (clear ahead first, follow a front) |
| H187 | architect (coordinator's default), task 88 - **to confirm** | A hostage that reaches a zone alone (a zone run or a run-ahead) also counts as the one rescue that wins. | - |
| H188 | architect, task 88 | HUD: RESCUED x / 1, DEAD x / N (N = alive + rescued + dead, drawn by the client; `TFHostage` stays 5 bytes, its target byte = 1); texts "Special Force rescued a hostage", "The Rebels killed every hostage", "Special Force failed to rescue the hostages" unchanged; who receives them unchanged (H129, H132). | H129's "/ target" values |
| H189 | architect, task 88 - **to confirm** | Rebel bots keep the zones: one keeper per rescue-zone cluster (at most 2, at most half of the Rebel bots, at least 1 with 2 or more bots) at a short-sight post within 12 m of the zone's entrances, never answering an alarm; the rest ambush the routes (H141, H155; ghosts H142, H157) and answer alarms (H143). | H141's "no zone holders" |
| H190 | architect, task 89 - **to confirm** | The hostages walk behind a **guide**: the group's front attacker (bots only); the control leader (the caller: frag, HP bar, strict ownership) is unchanged. Guide dies or leaves -> the next living attacker of the group at once; none -> the rescuer guides. Rescuer dies -> H179's control hand-over (usually a group attacker, who then walks last); the guide stays. A human rescuer's hostages follow him as today; bot attackers walk ahead of him. | the strict follow's walk-behind target for a bot group |
| H191 | architect, task 89 - **to confirm** | Group forming: the attackers are dealt over the rescuers (most hostages first, >= 1 each) at the first live tick and walk to their rescuer; the H177 guard is one more attacker in this mode; the group leaves when the collect ended and min( 2, living attackers of the group ) are within 10 m of the rescuer, or 15 s after the collect ended. | H177's guard role in a hostage round |
| H192 | architect, task 89 | Spacing: the guide walks the rescuer's chosen route (H158); the first hostage 1.5 m behind him (the strict file, 1.1 m each); the other attackers 6-10 m ahead of the guide; the rescuer 3-5 m behind the last hostage, facing back unless an enemy is seen ahead; the guide never stops for a fight (H178) and keeps the 6 s hostage-lag wait. | - |
| H193 | architect, task 89 | The group moves together (no front, no clearing ahead); the stuck fix (node-by-node route walk, replan after 3 s, unstuck after 6 s; reused from task 87's work if sound) applies to the guide and the rescuer; a guide or rescuer stands still at most 5 s without a named reason (call, hostage lag, in-zone walk-through, forming). | H182, H183 |
| H194 | coordinator's mechanical check, task 89 | At Live + 30 s no rescuer and no hostage is within 8 m of its start position unless its group is forming (logged); forming lasts at most 15 s after the collect ends. | H148 / H181 as the 30 s check of this mode |
| H195 | architect, task 89 - **to confirm** | Target of the after run under H184: at least 4 of the 9 Default rounds won by `hostages-rescued`, plus the mechanics (H194, no unexplained stop over 5 s, the formation order). | the 8 hostages / 2 rescue wins target of tasks 76-86 |
| H196 | human 2027-01-01 ("As I inspect, in Ghost mode, the Special Force must go together because they can use gun while ghost can only use knife. It is a bit different from default hostage rescue mode"), task 89 | In a Ghost match on a hostage map the whole Special Force bot team moves as **one tight group** (to the hostages, during the collect, on the walk out); no roaming, clearing ahead or lone hunting; the guns cover every side. **Architect's details, to confirm:** rescuers as H135, every other bot an escort of the one group (no point men, guard or clearers; two rescuers collect in turn, nearest first); no separate first stage (the team forms at the spawn, at most 5 s, and walks to the hostages together); every member within 7 m of the group centre, at least 1.5 m apart; view sectors dealt round the travel direction (front, rear, flanks), the rescuer last facing back (H185); a member fights in his sector and never goes beyond 7 m from the centre; a straggler beyond 10 m slows the group to half pace, beyond 15 m for 5 s the group holds facing out for at most 10 s; check: each bot's median distance to the centre at most 7 m and none beyond 15 m for more than 5 s except dead, forming or inside the hold. | H191 / H192 (attacker split, point men) in a Ghost match; Default unchanged |
| H197 | human 2027-01-01 ("I want the win rate to be nearly equal, so choose the best value"), task 89 | REPLACES H195 (4 of 9 Default rounds by rescue): the Special Force win rate is **40-60 % of the decided rounds** (draws excluded), measured separately for Default (at least 12 rounds on cs_italy, cs_italy_cz, cs_office) and Ghost (at least 9 rounds on cs_italy); the developer tunes the Ghost group values (G3-G5), the Default spacing and forming wait (H191, H192) and the Rebel keepers (H189) and reports every tuning step; H184 is unchanged; the mechanical checks (Live + 30 s, G8, no leader stuck) still hold | H195 |
| H198 | human 2027-01-01 ("I allow hostage to walk or run to the special force member when they see him, so that will save time for special force member"), task 89 | A Held or Lost hostage (not blinded, not cowering in a gunfight) that sees a living Special Force member (bot or human; line of sight, within the 25 m sight range; never a ghost or Rebel) walks to him along its hostage route (walk within 8 m, run beyond), stops 2 m from him where a Use always works and waits; if he moves away it keeps coming while it sees him; out of sight for 3 s it stops where it is. Not a follow and not a control change (the Use call is still needed); a coward comes too; the zone-run rule (never with a Special Force member it sees within 20 m) stays. Log `TFHOSTAGE approach`. Default and Ghost, every hostage map, multiplayer only | |
| H199 | human 2027-01-01 ("Special force should not trace the ghost because their mission is to protect and escort hostages to the rescue zone"), task 89 | In a Ghost match on a hostage map Special Force bots (every role: rescuer, escort, guide, a member hit by a ghost) shoot a ghost they see from where the group is but never leave the group or the escort route to pursue a ghost, a lost ghost or a sound; hunting ghosts is allowed only when no hostage is left to rescue (`GhostMayHunt`). Goes further than the 7 m limit | H196 G4 chase limit (kept as the fight limit) |
| H200 | human 2027-01-01 ("Merge as is, no more work"), task 89 | Task 89 accepted with the known residuals: stalls of 9 s or more freed by the escape rule (`stuck-escape`); Ghost cohesion loosened to pace 9 / 14 m, 4.5 s for the balance, G8 missed; formation order below 90 % on cs_italy and cs_italy_cz. Merged as `tf-base-494`; no follow-up | |

## 5c. New open question (architect, 2027-01-01, while designing task 70)

- **Q23 (H158). May hostage-round escort routes share the way into the zone?** The cs_italy route logs of P15cq.10
  (`24. P15cq.10 .../evidence/n10_italy-TFBOTFLANK.txt`) reject every second route as `distinct=0` (the last 15 m shared, 36-100 %), and all of
  them are shorter than 2.5x route 1. So the 4x detour of H151 alone will not give cs_italy a second route: the distinctness rule H151 kept is
  what blocks it. **Default:** for hostage-round escort routes only, two routes are distinct when they share at most 25 % of their length
  **without their first and last 15 m** (the hostage room door and the zone entrance are often the only ways in); the bomb retake keeps today's
  rule. Alternative: keep the rule (cs_italy keeps one route; the attackers sweep it in two waves). Task 70 builds everything else meanwhile.
  **Answer (2027-01-01):** "calculate multiple routes, depends on the experience in the past, pick the best ones (at least 1) for the current
  route" -> H158 (section 5b).

## 6. Technical outline (for the per-task designs after the answers)

All in the fork `redplane/PrimeXT`; no engine change, no network message, no cvar in the real game, no profile or wire change, `tf_version.h`
unchanged. Pure rules in `game_shared` (compiled into the client so `tf_bot_selftest` / `tf_hostage_selftest` check them), server code in
`server/`.

- **Rescuers and attackers (Special Force):** replace `tf_bot_escort::EscortRoles` with a role rule `tf_bot_escort::RescueRoles( teamPlayers,
  humanLeaders, bots, groups )` -> `{ rescuers, attackers }` (Q1, Q2) and an attacker pace rule (Q3, Q4) beside `EscortAction` / `FlankerPace`;
  `NeedsRescue` keeps its meaning but no longer stops attackers from hunting. Server: `server/bot/tf_bot_flank_run.cpp` (the plan, the routes,
  `TFBOTFLANK plan objective=zone`), `server/bot/tf_bot_hostage_run.cpp` (the rescuer's fetch / call / lead, the start-leading gate). Logs
  `TFBOTH roles rescuers= attackers=`, `TFBOTH attack slot= route= ahead=`. The clear-route report (Q15) is a pure rule `tf_bot_escort::RouteClear( attackerReachedU, sinceRebelNearS )` over a per-route board kept by the flank server (what the Special Force bots saw or heard, `TFBOTFLANK route id= clear=0|1 why=`), read by the rescuer's lead step to pick or change its route; the human hint (Q16) is a new team plan line kind in `data/bots/chat.json` through the existing P15co.6 rationing. Test-build `tf_dev_sf_old` keeps the P15ct.5 behaviour.
- **Ambush on the escort routes (Rebels and ghosts):** one pure module `game_shared/bot/tf_bot_route_ambush.{h,cpp}` (spot spread over routes,
  the 15 m keep-away from hostage start positions, the alarm rule and the answer count of Q9) reusing `tf_bot_ghost_sneak::AmbushScore` for the
  spot score; the routes come from the same `tf_bot_flank` route search the attackers use (map knowledge, so Rebels "know the ways"). Server:
  `server/bot/tf_bot_team.cpp` (the Rebel split replaced by spot assignment; `ZoneHolderCount` / `DealZones` / hunters retired from the hostage
  round), `server/bot/tf_bot_hostage_run.cpp` (the Rebel walk to a spot, the alarm answer), `server/bot/tf_bot_ghost_run.cpp` and
  `tf_bot_ghost_ambush.cpp` (ghosts take route spots, no `HostageHunt` toward start positions). Logs `TFBOTH ambush slot= route= spot= dist=`,
  `TFBOTH alarm zone= by= answer=`.
- **Zone run by sight:** `game_shared/tf_hostage_lost` gains the sight trigger (`SeeReach` 50 m, `MayRunSeen( ... )`, a following hostage per
  Q12) and its changed `Safe` (Q13); `server/npc/npc_hostage.cpp` `TryStartZoneRun` uses `tf_hostage_server::ZoneSeenFrom` (already exists,
  today only logged as `sees-zone=`), and the strict-follow code lets a following hostage leave its leader (Q12; control `LedBySf` ->
  `EscapingAlone`, a new event in the `tf_hostage_control` table). Logs: `TFHOSTAGE zone-run ... start ... sees-zone=1 dist=` and the hold
  reasons; a round summary `zone-runs-last-round=` already exists.

**Existing self-tests that must change** (**approved by the human 2027-01-01**, "About the rest, I approve"):
`TestEscortRoles`, `TestEscortAction` (if the escort role goes), the `NeedsRescue` "rescue first" checks (`client/tf_bot_selftest.cpp`),
`TestZoneHolderCount`, `TestDealZones`, `TestRebelHunterGoal` (`client/tf_bot_selftest.cpp`, the hostage-round Rebel split), `TestRunReach`,
`TestSafe`, `TestMayRun` (`client/tf_hostage_selftest.cpp`), and the test-build stages `tf_test_hostage saferun-*` / `zonerun-*`
(`server/tf_hostage_test.cpp`) and the escort / holder stages of `tf_test_bot_hostage` (`server/bot/tf_bot_hostage_test.cpp`,
`tf_bot_flank_test.cpp`). Each is rewritten for the new rule, not deleted without a replacement.

## 7. Proposed task division (for the product owner; folders 69 onward)

| # | Task | Feature | Depends on | Notes |
|---|---|---|---|---|
| 69 | P15cx.1 Hostages run to a rescue zone they see | H144-H147 | - | starts with a ~3-round diagnostic run on today's tree (hold-reason counts) as the "before" numbers |
| 70 | P15cx.2 Special Force bots: rescuers and attackers, the clear-route report, a wider route search, snipers down long halls | H135-H140, H149-H154 | - | starts with a ~3-round diagnostic on cs_italy_cz and cs_italy (today's tree: where the Special Force bots are 30 s after Live, roles, refetch, fights at the spawn; the long halls of the escort routes, Q19); Default and (Q6) Ghost |
| 71 | P15cx.3 Rebel bots ambush the escort routes at close range and answer a zone alarm | H141, H143, H155, H156 | 70 (shares the route set) | Default Rebels |
| 72 | P15cx.4 Ghost bots ambush on a hostage map, never the hostage start area, a near hostage first | H142, H143, H157 | 71 (the ambush module) | Ghost |
| 73 | P15cx.5 Acceptance and documents | H148 | 69-72 | CLAUDE.md hostage and ghost bullets, the three agent wiring blocks, TACTICAL_FORCE.md, decisions table H135-H157, features.md |

Developer start once confirmed: task 69 (independent, smallest, and the one the human noticed most directly), with 70 in parallel.
