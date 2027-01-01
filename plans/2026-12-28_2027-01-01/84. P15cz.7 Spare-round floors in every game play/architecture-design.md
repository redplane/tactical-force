# 84. P15cz.7 Spare-round floors in every game play - architecture design

- **Task:** folder 84, P15cz.7, feature F65. Decision G23 and readings R6, R7, R8, R12 (`gun-game-p15cz/goal.md`; approved by the human
  2027-01-01, reply "Approve", exactly as proposed there). Extends P15cw.2 (task 66, PR #538), whose design this one follows.
- **Depends on:** none. Independent of 77-83 and 85. Fork branch `tf/p15cz7-spare-floors-everywhere` from the latest `tf-base-N`; hl branch
  `features/p15cz7-spare-floors-everywhere`. Own worktree and own dist.
- **Relation to task 77 (Gun game):** 77 takes a rolled gun's spare from `tf_magazines_server::GiveSpare` (the shared rule) and names no
  `tf_magazines::Context`, so this task changes the amounts of a Gun game roll with no edit in 77's code (77 design D1.13). Whichever of 77 /
  84 merges second shows the floored Gun game roll in its evidence (M4A1 90, then FAMAS 90, never 180; Glock 120; M3 56).
- **Status: BLOCKED - awaiting the human's confirmation of the existing test changes listed under "Existing tests that must change"**
  (AC13 asks for the list; every change is the arithmetic consequence of G23: an expected 60 becomes 90, 100 becomes 120, 24 / 21 / 15 / 39
  become 56, and the Zombie-only `Context` disappears). Proposed default: **confirm**. Everything else is ready.
- **Author:** architect agent, 2027-01-01. Code read at PrimeXT `tf-base-481` (`0efa53e3`): `game_shared/weapons/tf_magazines.{h,cpp}`
  (`Context`, `SpareFloor`, `TypeSpareAfter`), `server/tf_magazines_server.{h,cpp}` (`ZombieContext`, `GiveSpare`, `BeforeNewGun`,
  `OnGunRemoved`, `GivePacks`), `server/tf_loadout_server.cpp` (`Equip`: the bans are applied to the effective loadout before `Give`;
  `TopUpReserve`), `server/tf_vip_server.cpp` (`EquipKit`), `game_shared/weapons/tf_ammo_packs.{h,cpp}` (`GunRowText`),
  `menu/tf_loadout_menu.cpp` (the gun row), `client/tf_loadout_selftest.cpp` (`TestZombieSpareRounds`, the P15cu.7 / P15cu.8 row-text checks),
  `server/tf_loadout_test.cpp`, `server/tf_zombie_test.cpp` (`TestAmmo`).
- **Conventions followed:** the pure rule stays in `game_shared/weapons/tf_magazines` (server, client and menu DLL); the server applies it in
  `tf_magazines_server` only; `TFMAG` lines in both builds; self-tests and stages only in the test build; the P15cw.2 file and comment style.

## Goal

In every game play, single-player too, a human gets at least 90 spare rounds of 5.56 NATO, 7.62x39 and 7.62 NATO, 120 of 9x19 and 56 of
12-gauge (max of the normal sum and the floor, per ammo type, packs on top), and the loadout screen shows the real spare.

## What changes (the design in one page)

1. **The pure rule loses its Zombie switch.** `tf_magazines::SpareFloor( ammo )` and `TypeSpareAfter( fromGunsSoFar, classname )` no longer
   take a `Context`: the floor applies wherever they are called. `enum class Context` and the `kZombie*` constants are removed (renamed
   `kRifleAmmoSpareFloor` 90, `k9mmSpareFloor` 120, `k12GaugeSpareFloor` 56). The amounts are exactly P15cw.2's, so a Zombie match is
   unchanged (AC7: no double floor: the floor is a max, never added).
2. **The server applies it everywhere.** `tf_magazines_server.cpp` drops `ZombieContext()`; `GiveSpare` and `BeforeNewGun` call the new
   signatures. Everything else of P15cw.2 stays: `m_tfMagGuns[type]` keeps the **normal** (unfloored) sum of the guns given, the limit is
   `bought + TypeSpareAfter( m_tfMagGuns, gun )`, packs are added after the guns by `GivePacks`, a picked-up gun of a type the loadout did
   not give raises the limit to at least `bought + floor` once per class (AC6). The `TFMAG zombie-floor` line becomes
   `TFMAG floor player=%d type=%s guns=%d spare=%d` (logged when the floor raised the type).
3. **Who it touches.** Only a `Limited` player (`tf_magazines_server::Limited`): every human in every game play and single-player (R6; the
   same `tf_loadout_server::Equip` runs in SP and MP), the VIP for the guns he really carries, and a bot only in a Gun game match (task 77
   makes bots Limited there, R7). Outside Gun game a bot is not Limited: `GiveSpare` returns at once and `TopUpReserve` keeps the full
   `maxCarry` (unchanged, AC10; a bot's 9x19 stays at its 90 maximum).
4. **Rules that remove a gun (R12, AC9).** The hostage Rebel ban, the Ghost Special Force sniper ban, the as_ VIP ban and the fy_ / aim_
   melee-only rule all edit the effective loadout **before** `Give` (`tf_vip_server::ApplyBan`, `tf_ghost_server::ApplyLoadout`,
   `tf_map_loadout::Apply` in `Equip`), so `GiveSpare` never runs for a removed gun and no floor is given for it; `GivePacks` still runs
   (packs are never lost) and adds only the pack rounds (a melee-only life with 2 packs of 9x19 holds 60, not 120). No code change is needed
   there; the stage `floors` checks it. `OnGunRemoved` has no caller at `tf-base-481` (the P15cq.4 hostage penalty that used it was removed
   by P15cv); it is kept and made consistent with the floor (D7.4) so a future caller cannot leave a floored limit behind.
5. **Survivor and Nemesis (AC7).** The Survivor round's unlimited reserve (`tfsv`, `CBasePlayerGun::SetReserveAmmo`) and the Nemesis round's
   normal reserve are untouched; the Nemesis reserve is now floored like every other game play (it already was: a Zombie match).
6. **The loadout screen (R8, AC11).** A new pure helper in `tf_ammo_packs` computes a gun row's spare from the profile's Primary and
   Secondary: when the floor raises the type's total, the row shows the real spare in rounds ("M4A1 - 90 spare rounds + 60 rounds"); when
   the Primary and the Secondary share that type, both rows show the type's total marked shared ("M3 - 56 spare rounds (shared) + 8 rounds",
   "Serbu Super-Shorty - 56 spare rounds (shared) + 8 rounds"); a gun whose type total the floor does not raise keeps today's text
   ("MP5 - 3 spare magazines", "HK USP - 5 spare magazines + 30 rounds"). `GunRowText` itself is unchanged (its existing checks stay).
   The screen knows no game play; since the floor is the same everywhere, the text is true everywhere (only the melee-only / ban rules can
   remove the gun at spawn, as today).

## Decisions (architect, within G23 and R6-R8, R12)

| # | Decision |
|---|---|
| D7.1 | The floor is per ammo type, a max over the normal sum of the guns of that type the player was given (never per gun): MP5 + Glock 190 (not 240), M3 + Serbu 56 (not 112), Galil 90 (not 105). Pack rounds are added on top (`bought + spare`), clamped to `kMaxReserve` 999. |
| D7.2 | `Context` is removed rather than kept with both values floored: a value that no longer selects anything would hide the rule. The amounts keep their P15cw.2 numbers; only the names lose "Zombie". |
| D7.3 | "Raised" (for the log and the loadout row) = `TypeSpareAfter( sum, gun ) > sum + SpareRounds( gun )` i.e. the floor, not the guns, set the amount. |
| D7.4 | `OnGunRemoved( pl, gun )` (no caller today): `m_tfMagGuns[type] -= SpareRounds( gun )` (not below 0); the limit becomes `bought + ( remaining > 0 ? max( remaining, floor ) : 0 )`, clamped; the loadout-type bit is cleared when no gun spare remains; the reserve is clamped to the limit. Same behaviour as today for a type with no floor. |
| D7.5 | Bots outside Gun game: no change (R7). The floor is reached through `Limited` only, so no bot test changes. |
| D7.6 | Single-player (R6): no switch, the shared `Equip` path gives the same amounts. Evidence shows one single-player spawn. |
| D7.7 | The loadout row text (R8): a new `tf_ammo_packs::GunRowSpare` + `GunRowSpareText`; the menu calls them for the Primary and Secondary rows with the other row's class. Width: the row keeps `FitText( b, 40 )`; the developer checks the longest real rows ("XM1014 - 56 spare rounds (shared) + 16 rounds", "Serbu Super-Shorty - 56 spare rounds (shared) + 8 rounds") on a 1600x900 screenshot and may raise the cut to the width the row box really fits (the Serbu row is already cut today with packs: "Serbu Super-Shorty - 5 spare magazines + 8 rounds" is 50 characters); no other layout change. |
| D7.8 | The HUD ammo panel is unchanged (it shows the real reserve, already floored in Zombie). |

## Database changes

None (profiles, wire v5, `tf_version.h`, `TestAmmoPackTable`, the magazine sizes untouched).

## API changes

None (no HTTP API). Game-code interfaces changed (internal):
- `tf_magazines::SpareFloor( Context, const char * )` -> `SpareFloor( const char * )`; `TypeSpareAfter( Context, int, const char * )` ->
  `TypeSpareAfter( int, const char * )` (changed; only `tf_magazines_server.cpp` and `tf_loadout_selftest.cpp` call them at `tf-base-481`).
- `tf_ammo_packs::GunRowSpare`, `GunRowSpareText` (new).

## Environment variables

None. No cvar: the floor is always on (no host setting, no test cvar).

## Contract

```cpp
// game_shared/weapons/tf_magazines.h (changed: the P15cw.2 block is replaced)
// P15cz.7 (human 2027-01-01, G23: "I want that to be applied in every game play"; P15cw.2 amounts): a human's spare rounds of an ammo type are at
// least the floor of that type, in every game play and in single-player (the normal sum stays when it is higher)
constexpr int kRifleAmmoSpareFloor = 90;	// 5.56 NATO, 7.62x39, 7.62 NATO (the Scout and the Dragunov too)
constexpr int k9mmSpareFloor = 120;		// 9x19
constexpr int k12GaugeSpareFloor = 56;		// 12-gauge
// 556nato / 762x39 / 762nato 90, 9mm 120, 12gauge 56; any other ammo, "" and null 0
int SpareFloor( const char *ammo );
// The type's spare from guns after adding this gun: max( fromGunsSoFar + SpareRounds( classname ), SpareFloor( its ammo )), clamped to
// kMaxReserve; a class not in the table returns fromGunsSoFar. Used at spawn (GiveSpare), by a pick-up (BeforeNewGun), by a Gun game roll
// (task 77) and by the loadout screen (GunRowSpare).
int TypeSpareAfter( int fromGunsSoFar, const char *classname );

// game_shared/weapons/tf_ammo_packs.h (new)
struct GunRowSpareInfo { int magazines; int rounds; bool raised; bool shared; };
// the spare a human spawns with for this gun's row, given the other gun row of the loadout (Primary <-> Secondary; null or "" = none):
// magazines = SpareAtSpawn( kind ); plain = SpareRounds( gun ) (+ SpareRounds( other ) when it uses the same ammo); rounds = max( plain,
// SpareFloor ) clamped; raised = rounds > plain; shared = the other gun uses the same ammo. A class not in tf_magazines: all zero.
GunRowSpareInfo GunRowSpare( const char *gunClass, const char *otherGunClass );
// !raised -> GunRowText( name, magazines, packRounds ) (today's text); raised -> "%s - %d spare rounds" / "%s - %d spare rounds + %d rounds",
// with " (shared)" after "spare rounds" when shared. Returns the length; always terminated; null name / buffer safe (as GunRowText).
int GunRowSpareText( const char *displayName, const GunRowSpareInfo &s, int packRounds, char *out, int size );

// server/tf_magazines_server.h: signatures unchanged; GiveSpare / BeforeNewGun / OnGunRemoved behaviour as in "What changes" and D7.4
```

## Files to create / change

Fork (`redplane/PrimeXT`):
- `game_shared/weapons/tf_magazines.{h,cpp}` (the floor everywhere, header comment of the file updated: "a human's reserve ... is the sum
  over the guns ... raised to the type's floor").
- `game_shared/weapons/tf_ammo_packs.{h,cpp}` (`GunRowSpare`, `GunRowSpareText`).
- `server/tf_magazines_server.{h,cpp}` (no `ZombieContext`, the `TFMAG floor` line, `OnGunRemoved` D7.4, the header comment).
- `menu/tf_loadout_menu.cpp` (the gun row uses `GunRowSpare` / `GunRowSpareText`; the P15cu.8 comment updated).
- `client/tf_loadout_selftest.cpp` (changed and new tests below).
- `server/tf_loadout_test.cpp` (changed expectations below; new stage `floors`).
- `server/tf_zombie_test.cpp` (`TestAmmo` expectations outside a Zombie match).
- `TACTICAL_FORCE.md`: the section "More spare rounds in a Zombie match (P15cw.2)" gets a P15cz.7 paragraph (every game play, single-player,
  bots outside Gun game unchanged, the loadout row text); the P15cr.2 magazines section notes the floor.
- hl: the gitlink only (CLAUDE.md and the wiring blocks are task 82's, AC8 of 82).

## Tests to define

Client self-test `tf_loadout_selftest` (`client/tf_loadout_selftest.cpp`, test build):
- `TestSpareRoundFloors` (**replaces** `TestZombieSpareRounds`, see the changed list): `SpareFloor` 556nato / 762x39 / 762nato 90, 9mm
  120, 12gauge 56; 45acp, 57mm, 46x30, 338mag, 357sig, 50ae, 357mag 0; "" and null 0. `TypeSpareAfter` from 0: FAMAS, Galil (90, not 70 or
  105), M4A1, SG 552, AUG, AR-10, AK-47, Scout, Dragunov 90; Glock, Elites, MP5, TMP 120; M3, XM1014, Serbu 56; USP 60, P90 150, MP7 90, AWP
  20, Deagle 35, Colt Python 30, P228 65, UMP-45 75, MAC-10 90 (unchanged types); for every table row `TypeSpareAfter( 0, row ) ==
  max( SpareRounds( row ), SpareFloor( row.ammo ))`; Glock then MP5 190 and MP5 then Glock 190 (the sum is above the floor); M3 then Serbu 56
  (24 + 15 = 39 < 56); USP then UMP-45 135; clamp at 999; a class not in the table (knife, null, unknown) returns `fromGunsSoFar`.
- `TestGunRowSpare` (new): M4A1 alone -> rounds 90, raised, not shared, text "M4A1 - 90 spare rounds" and with 2 packs "M4A1 - 90 spare
  rounds + 60 rounds"; Galil alone 90 raised; Scout alone 90 raised; Glock alone "Glock 18 - 120 spare rounds"; MP5 + Glock: both rows
  190, not raised, shared, texts "MP5 - 3 spare magazines" and "Glock 18 - 5 spare magazines" (today's text); M3 + Serbu: both rows 56,
  raised, shared, "M3 - 56 spare rounds (shared)" and "Serbu Super-Shorty - 56 spare rounds (shared) + 8 rounds" (1 pack); XM1014 alone 56
  "XM1014 - 56 spare rounds"; USP alone "HK USP - 5 spare magazines"; AWP "AWP - 2 spare magazines"; P90 + Five Seven (57mm, no floor) not
  raised; MP7 + Glock (different types) not shared; null / "" / the knife -> all zero and `GunRowSpareText` still terminates; a small buffer
  is cut and terminated.
- The P15cu.7 / P15cu.8 `GunRowText` checks stay unchanged and pass.

Server stage `tf_test_loadout <client#> floors` (new, test build; runs in any game play and in single-player; scratch `TF_LOADOUT_DIR`), one
line per case `TFLOADOUT floors-test case=<name> reserve=<r> limit=<l> PASS|FAIL`:
(a) M4A1 + USP -> 5.56 90 / 90, .45 60 / 60; (b) AK-47 + Glock -> 7.62x39 90, 9x19 120; (c) Scout + Elites -> 7.62 NATO 90, 9x19 120;
(d) Galil + TMP -> 90 / 120; (e) MP5 + Glock -> 190; (f) M3 + Serbu -> 56; (g) XM1014 + USP -> 56; (h) M4A1 with 2 packs of 5.56 -> 150;
(i) M3 with 1 pack of 12-gauge -> 64; (j) P90 + Five Seven -> 250 (unchanged); (k) a USP loadout picks up an M4A1 -> 5.56 limit 90; the M4A1
removed and a Galil picked up -> 130 (the guns' normal sum 60 + 70 is above the floor); (l) `tf_dev_melee_only
1` with AK-47 + Glock and 2 packs of 9x19 -> 7.62x39 0, 9x19 60 (packs only, R12), then `tf_dev_melee_only -1`; (m) a bot (when one exists)
-> reserve = `maxCarry`, not Limited (R7); (n) a map ammo box on an M4A1 human at reserve 10 refills to 90, never above. In single-player
(m) logs SKIP.

Existing tests that must change (**BLOCKED until the human confirms**; each is the G23 arithmetic, nothing else in the checks changes):
- `client/tf_loadout_selftest.cpp` `TestZombieSpareRounds` (lines 1580-1617): renamed `TestSpareRoundFloors` and rewritten for the signatures
  without `Context` (the same Zombie amounts); the checks "P15cw.2 floors: the Normal context has no floor" (line 1595) and "P15cw.2 spare:
  Normal equals SpareRounds for every row and USP + UMP-45 = 135" (lines 1611-1614) are removed: they pin the Zombie-only rule G23 replaces
  (USP + UMP-45 = 135 stays as a check of its own).
- `server/tf_zombie_test.cpp` `TestAmmo` (`tf_test_zombie ammo`, lines 1684-1706): the "today's numbers outside a Zombie match" branches
  (`on ? 90 : 60`, `on ? 120 : 100`, `on ? 56 : 24`, Elites `75`, Galil / TMP `70` / `90`, Scout `20`, M3 + Serbu `39`, XM1014 `21`) become the
  floored values in every game play; the comment "the same stage shows both" changes to "the same numbers in every game play (P15cz.7)".
- `server/tf_loadout_test.cpp` (`tf_test_loadout`), expected values only:
  - `packs-spawn`: M4A1 + 3 packs 150 -> **180** (reserve, limit, the ammo-box cap and the pick-up cap; `BoughtRounds` stays 90).
  - `packs-nogun`: a picked-up AK-47 with 2 packs of 7.62x39 and no AK in the loadout: limit 120 -> **150** (60 + 90); the top-up to the
    limit gives 90 instead of 60 and the reserve check 120 -> **150**. The no-gun part (60 / 60) is unchanged.
  - `packs-old-wire`: the converted v4 AK-47 60 + 30 = 90 -> **120** (90 + 30); the USP 90 unchanged.
  - `packs-apply`: M4A1 60 -> **90** (setup and "changing back"), with 2 packs 120 -> **150**.
  - `full`: AK-47 60 -> **90**, Glock 18 100 -> **120**.
  - `serbu`: AK-47 + Serbu 15 -> **56**; M3 + Serbu 39 -> **56**.
  - `ninemm-shared`: TMP 90 -> **120** (MP5 + Glock 190 unchanged).
  - `beretta`: Beretta M9 75 -> **120** (MP5 + Beretta 165 unchanged).
  - `round-report`: Glock 100 -> **120**.
  - `change`: Glock 100 -> **120** (AWP 20 unchanged).
  - `mags-spawn`: AK-47 60 -> **90**, Glock 100 -> **120**; rows M4A1 60 -> **90**, AUG 60 -> **90**, Galil 70 -> **90**, M3 24 -> **56**,
    XM1014 21 -> **56**, Serbu 15 -> **56**, Scout 20 -> **90** (AWP 20, P90 150, MP7 90, Colt Python 30, Deagle 35 unchanged).
  - `mags-shared`: M3 + Serbu 39 -> **56** (USP + UMP-45 135, MP5 + Glock 190 unchanged).
  - `mags-limit`: the AK-47 setup, box cap, pick-up cap and limit 60 -> **90**.
  - `mags-pickup`: a picked-up M4A1 on a Glock loadout 60 -> **90**; the FAMAS loadout's 5.56 limit before and after a picked-up Galil 60 ->
    **90** (the Galil on top of the M4A1 stays 130; the P90 150 unchanged).
  Why: G23 gives these floors in every game play; each check pinned the P15cr.2 amount outside Zombie.

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `run.bat` 1600x900; short)

1. `tf_loadout_selftest` 0 failed (`TestSpareRoundFloors`, `TestGunRowSpare`, every other test unchanged).
2. Multiplayer Default (`de_` map) with bots: `tf_test_loadout 1 floors` all PASS (M4A1 90, Glock 120, M3 56 ...), the changed `mags-*` /
   `packs-*` stages PASS, `TFMAG floor` and `TFMAG spawn` lines.
3. Team Deathmatch or Free For All: one spawn with M4A1 + Glock -> 90 / 120 (`TFMAG spawn`). If task 77 is merged: a Gun game `carry` run
   (M4A1 90, FAMAS 90, Glock 120, M3 56, never piled up), else 77's evidence shows it.
4. Zombie match: `tf_test_zombie ammo` PASS with the P15cw.2 numbers (unchanged).
5. Single-player one map load: `tf_test_loadout 1 floors` PASS (bot case SKIP).
6. The loadout screen: screenshots of M4A1 + Glock ("M4A1 - 90 spare rounds ...", "Glock 18 - 120 spare rounds") and M3 + Serbu (both rows
   "56 spare rounds (shared)"), and MP5 + Glock (today's magazines text).
7. Real-build smoke (`scripts\smoke-map.bat`, logcheck clean).

## Done when

The human has confirmed the listed test changes; the self-tests and stages pass; the evidence shows each item; the x64 real and test builds
succeed; the fork PR is merged and tagged `tf-base-N+1`; the hl PR bumps the gitlink.
