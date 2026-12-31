# P15cv.2 Rebels lose control of the hostages - architecture design

- **Task:** 60, P15cv.2, feature F41. Decisions C1 / H125, C2 (no punishments), H126, H130, H131, H133 (`hostage-rescue-p15cv/goal.md`, approved 2026-12-31). Replaces P15cq.3 Rebel control (H57 Rebel half, H75-H77, H103 Rebel part), P15cq.4 punishments (H58, H59, H62), H30-H33 memory, P15cq.5 "goes home" (H70-H72 Rebel triggers), H54 (Rebel frag), H55 (no Special Force frag).
- **Depends on:** none. Needed by 61, 62, 63, 64.
- **Code read:** PrimeXT `tf-base-467`: `game_shared/tf_hostage_control.{h,cpp}`, `tf_hostage_lost.{h,cpp}`, `tf_hostage_memory.{h,cpp}`, `tf_hostage_rules.{h,cpp}` (`ObeyChance`), `tf_hostage_ban.{h,cpp}`, `tf_hostage_hp.{h,cpp}`, `server/npc/npc_hostage.{h,cpp}`, `server/tf_hostage_server.{h,cpp}` (`CallFromCrosshair`, `OnRoundBegun`, `ApplyPenalty`, `TellTick`, `RoundStartRolls`, `KeyOf`, `Memory`), `server/tf_loadout_server.{h,cpp}` (`PenaltyLoadout`), `server/gamerules/tf_hostage_mode.cpp` (`HostageVerdictBans`), `game_shared/bot/tf_bot_grenade.h`, `server/bot/tf_bot_grenade_run.cpp` (`TFBOTH holdfrag`), `server/bot/tf_bot_hostage_run.cpp` (the Rebel stray lead), `game_shared/bot/tf_bot_escort.cpp`.
- **Scope:** multiplayer hostage rounds (Default, Ghost on cs_, `tf_mode hostage`); ghosts are Rebels. Single-player unchanged.
- **Branches / worktree:** PrimeXT `tf/p15cv2-rebels-no-control`; `hl` `features/p15cv2-rebels-no-control`. Own worktree and dist.

## Goal

A Rebel can no longer Use or lead a hostage, nothing punishes a hostage death, the hostages forget nothing, the Rebels carry no frag and Special Force may carry and (bots: safely) throw it in a hostage round.

## Database changes / API changes / Environment variables

None. No wire change (the `TFHostHP` message keeps its shape; it simply never carries a Rebel-led hostage).

## Design

### D1 - the control table without Rebel control (C1 / H125)

- `tf_hostage_control::Control` becomes `{ Held, LedBySf, Lost, EscapingAlone, Rescued, Dead, Count }`; `Event` loses `RebelFollow`, `SentHome`, `ArrivedHome`, `StoppedByRebel` (technical call: the states and events are **removed**, not left unreachable; the control state is never sent to a client or saved, so renumbering is safe and the compiler lists every user). `kHomeRadius`, `CountsAsHeld` and `RadarTeamFor` are deleted (`RadarTeamFor` is replaced in task 62; until then `tf_hostage_server::RadarList` sets `radarTeam` 2 for LedBySf and 0 otherwise, so the build stays green).
- Table: RoundStart -> Held; SfFollow -> LedBySf from any living state; LeaderDied / LeaderLeft: LedBySf -> Lost (after the P15ct.7 hand-over found nobody, unchanged); StoppedBySf keeps; ZoneRunStart Held / Lost -> EscapingAlone; ZoneRunEnd -> the state before the run; Rescued, Killed as today. `BeingRescued` = LedBySf, `RescuableInZone` = LedBySf or EscapingAlone (unchanged).
- `CNpcHostage`: `ServiceHome`, `SendHome`, `m_homeArmed`, the Rebel trail lead (H103 Rebel part) and every "go home" trigger are removed. A Lost hostage keeps `tf_hostage_lost::LostPlanFor` (coward runs then cowers, neutral / brave cover near where the leader died) and then **waits** (no state change) until a Special Force call or a zone run. `tf_hostage_lost::GoesHome`, `GoHomeWhy` and `RebelNear` are deleted. The scared pose on seeing a Rebel, the gunfight reactions, the zone run (P15ct.8, reach 80 / 50 / 30 m, its Rebel safety checks), strict follow, hand-over and never-stall stay.
- **A Rebel's Use** (`tf_hostage_server::CallFromCrosshair` and `CNpcHostage::Use`): a Rebel (ghost too) with a hostage under the crosshair within 15 m gets `true` (handled) and nothing happens: no state change, no scare, no voice; logged once per press `TFHOSTAGE use team=rebel ent=<n> dist=<m> result=ignored`. Special Force calls are unchanged (the rolls brave 80 %, neutral 50 %, coward 0 % beyond 2 m; within 2 m always).
- Bots: the Rebel stray lead (H79 `kStrayReach`, `kStrayUse`, `kStrayQuietS` and its run code in `tf_bot_hostage_run.cpp`) and the Rebel cases in `tf_bot_escort.cpp` / `tf_bot_hostage.cpp` are removed. The rest of the Rebel bot plan is task 63.

### D2 - no punishments, no memory (C2, H126)

- Deleted: `game_shared/tf_hostage_memory.{h,cpp}` (from the server, client and menu CMake lists), `tf_hostage_server::KeyOf`, `Memory`, `FollowingDeaths`, `ApplyPenalty`, `TellTick`, `RoundStartRolls`, the dev memory / penalty / memroll commands, `tf_loadout_server::PenaltyLoadout` and its caller, the refusal back-away of `CNpcHostage` (`kMaxKillers` list, back-away spots).
- `OnRoundBegun` keeps only what is not memory or penalty (the round-start log).
- `tf_hostage_rules::ObeyChance( Trait )` (one argument) = Coward 0, Neutral 50, Brave 80; no drop.

### D3 - weapon rules (H131, H133)

`tf_hostage_ban::Allowed` becomes:

- Rebel, Loadout: Pistol, Shotgun, SubmachineGun, Melee, Shield, Equipment, Tool (no grenade of any kind; the flashbang was already refused, the frag now too).
- Rebel, Pickup: everything except an explosive grenade (`c == Grenade && explosiveGrenade` refused: floor, weapon box, armoury, `give`, all through `PickupBanned`).
- Special Force: everything (the frag allowed, loadout and pick-up).
- The ghost's flashbang in a hostage round keeps its existing exemption in `CHostageMode::HostageVerdictBans` (P15cu.3); a ghost never gets a frag (the Ghost rule and now the hostage rule).
- New pure helper for the bot kit, `tf_hostage_ban::BotGrenadeBans( Team t, bool ghost, bool &frag, bool &flash )`: Rebel -> frag banned, flash banned unless ghost; Special Force -> none. The bot kit code passes it to `tf_bot::BotGrenadeCounts` (unchanged pure function). So a Special Force bot gets frags (at most `kBotGrenadeCarry` 2) and flashbangs; a Rebel bot no grenade (a ghost bot its flashbang).
- A loadout frag of a Rebel is cleared at spawn with no refund (the existing `WeaponBanned` path); log `TFLOADOUT hostage-ban team=rebel item=weapon_m61 why=frag`.

### D4 - Special Force bots never frag near a hostage (H133)

The check exists (`tf_bot_grenade_run.cpp`: `HostageNearBlast` over the hostages `HoldsFireFor( shooterIsRebel=false, ... )` = every hostage; `TFBOTH holdfrag`). This task only makes it reachable (SF bots now carry frags) and pins it: the landing tested is the planned landing point (`AimPointFor` result) and the radius is the frag's `blastRadius` (`M61_BLAST_RADIUS_M`) plus `kFragSafetyMargin`. Log stays `TFBOTH holdfrag slot=<n> radius=<u> hostages=<n>`; the throw-skip reason `hostage-in-radius` is counted in `TFBOT grenade-stats` (new counter `frag-no=hostage:<n>`). A frag in flight is never recalled.

### D5 - HP bar (H130)

`tf_hostage_hp::LedTeamOf` returns SpecialForce for LedBySf + following, None for everything else (the Rebels case disappears with the state). No other change: `Shows` already gives the bar only to the leader's team and team-less spectators; the kill cam's `NpcBarFor` follows.

## Tests to define

- `client/tf_hostage_selftest.cpp`:
  - **`TestHostageControl` (changed, H125):** every event from every remaining state; no event leads to a removed state; LeaderDied from LedBySf -> Lost; ZoneRunEnd restores Held or Lost.
  - **`TestRebelUseIgnored` (new):** the pure call decision (`tf_hostage_rules::DecideCall` with a Rebel caller) at 1 m and 10 m -> `Ignored` (new `CallResult` value; `RebelLead` is removed and `ScaredOnly` is no longer returned for a Rebel), no lock, no scare. **`TestDecideCall` / `TestDecideCallTaken` (changed, H125):** their Rebel cases expect `Ignored`.
  - **`TestHostageBan` (changed, H131 / H133):** every registry weapon x both teams x loadout / pick-up: Rebel frag refused in both uses, Rebel flashbang refused in the loadout, SF frag allowed in both; **`TestBotGrenadeBans` (new).**
  - **`TestHostageHpLed` (changed, H130):** the LedByRebel case removed; only LedBySf + following gives SpecialForce.
  - **`TestObeyChance` (changed, H126):** one argument, 0 / 50 / 80.
  - **Removed (C2 / H126 remove what they pin):** `TestHostageMemory`, `TestHostageKeys`, `TestObeyDrop`, `TestRolls`, `TestPunishmentsFor`, `TestPenaltyLoadout`, `TestGoesHome`, `TestBackAwaySpread` (only if its back-away spots go with the refusal; the developer checks the hostage crowd code does not use them first).
- `client/tf_bot_selftest.cpp`: **`TestBotGrenadeCountsHostage` (changed, H131 / H133):** Rebel bot 0 frag 0 flash (ghost: 0 / 1), SF bot 2 / 2; **`TestGrenadeHostageBlast` (new):** `HostageNearBlast` at radius - 1 u / radius + margin + 1 u from the landing; the Rebel-lead cases of `TestDecideHostageTask` / `TestHostageExperience` / `TestHostageSkip` that use `LedByRebel` are removed or moved to LedBySf (H125).
- `server/tf_hostage_test.cpp` (`tf_test_hostage`): **new stage `rebeluse`** (a Rebel bot / the host at 1 m and 10 m presses Use: state, leader, scare flags unchanged: `TFHOSTAGETEST multiplayer rebeluse: ok|FAIL`), **new `lostwait`** (an SF leader killed with nobody for the hand-over: Lost, cover by trait, never within 5 m nearer a Rebel over 15 s), **new `fragban`** (a Rebel with a frag profile spawns without it, a dropped frag is refused for a Rebel and taken by SF, `give weapon_m61` refused for a Rebel), **new `sffrag`** (an SF bot with a frag and an enemy within the blast radius of a hostage does not throw: `holdfrag`; the hostage moved away: it may throw). The memory, penalty and Rebel-lead stages are removed (C2, H125, H126). `server/bot/tf_bot_hostage_test.cpp`: the Rebel stray-lead stage is removed.
- **Existing tests that change:** listed above with the decision; all follow from the approved H125, H126, H130, H131, H133 and C2 and AC8 asks for the list, so the design is **not** blocked.

## Evidence (short)

Test build, cs_office and cs_italy, 5 v 5 bots plus a human client, about 3 rounds each: the four stages once, the natural rounds' `TFHOSTAGE use ... ignored`, `TFLOADOUT hostage-ban`, `TFBOTH holdfrag` and `TFBOT throw ... kind=frag` lines of SF bots, a per-client `TFHostHP` send log showing no Rebel receiver (AC7), and the next-round spawn of a hostage killer with his full loadout (AC3).

## Files to create / change

- PrimeXT delete: `game_shared/tf_hostage_memory.{h,cpp}`.
- PrimeXT change: `game_shared/tf_hostage_control.{h,cpp}`, `tf_hostage_lost.{h,cpp}`, `tf_hostage_rules.{h,cpp}`, `tf_hostage_ban.{h,cpp}`, `tf_hostage_hp.cpp`, `game_shared/bot/tf_bot_hostage.{h,cpp}`, `game_shared/bot/tf_bot_escort.cpp`, `server/npc/npc_hostage.{h,cpp}`, `server/tf_hostage_server.{h,cpp}`, `server/tf_loadout_server.{h,cpp}`, `server/gamerules/tf_hostage_mode.cpp`, `server/bot/tf_bot_hostage_run.cpp`, `server/bot/tf_bot_grenade_run.cpp`, the bot kit caller of `BotGrenadeCounts`, `server/CMakeLists.txt`, `client/CMakeLists.txt`, `menu/CMakeLists.txt` (whichever lists the memory file), `client/tf_hostage_selftest.cpp`, `client/tf_bot_selftest.cpp`, `server/tf_hostage_test.cpp`, `server/bot/tf_bot_hostage_test.cpp`.
- `hl`: gitlink, evidence.

## Done when

The self-tests pass, the four stages are ok, clean x64 real and test builds, no reference to a removed state, event or memory symbol remains, PR merged and tagged, gitlink bumped.
