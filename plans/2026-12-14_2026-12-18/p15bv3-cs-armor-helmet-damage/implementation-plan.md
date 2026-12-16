# P15bv.3: implementation plan (developer, 2026-12-16)

Design: `architecture-design.md` (D1 to D8), confirmed 2026-12-16 (Q-PEN 1.0 for every weapon, hook kept; Q-VIP helmet included). Added by the human on 2026-12-16: armoured bots (P15bv.2: hard / expert always, easy / normal 70 %, Kevlar or Kevlar + Helmet) follow the same damage rules.

## Branches / PRs
- Worktree `D:\big-projects\hl\.claude\worktrees\agent-a6dff1a891075b95c`; hl branch `features/p15bv3-cs-armor-helmet-damage` from `origin/main`; `game/primext` at `tf-base-261`.
- Fork `redplane/PrimeXT`: `tf/p15bv3-cs-armor-helmet-damage` from `tf-base-261`, PR into `master`, merge, tag the next free `tf-base-N` (check `git ls-remote --tags` first; expected `tf-base-262`), then the hl PR bumps the gitlink. If master moved, merge it into the branch and re-run the tests before merging.
- No menu, mainui, engine, content, FGD change; no weapon added; no env var; no DB; `tf_version.h` untouched.

## Changes (under `game/primext/`)
1. `game_shared/tf_armour.{h,cpp}` (new): `kRatio` 0.5, `kBonus` 0.5, `Protects( hitgroup, kind )`, `Result Absorb( damage, armour, hitgroup, kind, noArmourDamage, penetration )`, `PenetrationFor( weaponId )` (1.0 for every id). Pure, no engine calls, compiled into both DLLs (listed in `game_shared` sources of `server/CMakeLists.txt` and `client/CMakeLists.txt`, like `tf_loadout_choice.cpp`).
   - `Protects`: generic (0), chest, stomach, both arms -> true for every kind that has armour; head -> only `KevlarHelmet`; legs and shield (8) -> false; an out-of-range group counts as generic. `kind == None` with armour > 0 (D5: the HL battery, `tf_test_armour`) protects like Kevlar (body only): handled in `TakeDamage` by mapping None to Kevlar when armour > 0, so `Absorb` itself stays total.
   - `Absorb`: armour <= 0, `noArmourDamage`, or not `Protects` -> damage unchanged, armour and kind unchanged. Else `health = damage x ratio x penetration` (capped at damage), `soaked = ( damage - health ) x kBonus`; if `soaked > armour` then `soaked = armour`, `health = damage - armour / kBonus`, armour 0 and kind None; else armour -= soaked. Negative / NaN inputs clamp to 0 (damage 0 gives 0).
2. `server/player.{h,cpp}`:
   - New `int m_iTfDamageHitgroup` (not saved), initialised to generic in the constructor / `Spawn`.
   - `TraceAttack`: after `m_LastHitGroup = hitgroup`, set `m_iTfDamageHitgroup = hitgroup` (the P15az.13 effective group: a blast is generic). A multi-pellet shot applied through one `ApplyMultiDamage` uses the last pellet's group (CS behaviour, documented).
   - `TakeDamage`: remove the HL `#define ARMOR_RATIO 0.2` / `ARMOR_BONUS`, the `flRatio` / `flBonus` locals and the multiplayer-only `flBonus *= 2` for blasts (D2: SP and MP identical); replace the armour block with one `tf_armour::Absorb` call using the group read from `m_iTfDamageHitgroup` and `PenetrationFor( weapon id of the inflictor, else 0 )`; then `m_iTfDamageHitgroup = generic` (so a trigger_hurt, fire or direct call is generic). Fall and drown (`DMG_FALL | DMG_DROWN`) skip armour as today. `m_iTfArmorKind` becomes None when the armour reaches 0 (D6). Test-build log `TFARMOUR hit p= group= kind= dmg= health-= armour-= left=` at `tf_build::DebugLevel` >= 1.
   - The code in `TakeDamage` runs for every `CBasePlayer`, so humans, bots and the VIP get the rule; the bot hit knowledge (`tf_bot_manager::OnDamaged`) keeps the damage before armour as today.
3. `server/tf_vip_server.cpp` (D7 / Q-VIP): `EquipKit` sets `m_iTfArmorKind = KevlarHelmet` next to its 200 armour.
4. `server/bot/tf_bot_manager.cpp` (`GiveBotArmour`, P15bv.2) already stores the kind through `ApplyArmour`: unchanged; a test proves the bots' kind is honoured (below).
5. `client/tf_armour_selftest.cpp` (new, registered in the client self-test list like the other `*_selftest.cpp`, command `tf_armour_selftest`) and `server/tf_armour_test.cpp` (new, command `tf_test_armour_hit <client#> <stage>`, test build only, `#ifdef TF_DEV_TESTS`).
6. `TACTICAL_FORCE.md`: a section with the model (section 2 of the design), the hit-group table, the SP / MP change (blast x2 removed) and the bots.

## Test cases
**`tf_armour_selftest` (`TestArmourModel`, `TestArmourProtects`, `TestArmourAbsorb`, `TestArmourPenetration`)**
- `Protects`: all 9 groups x None / Kevlar / KevlarHelmet (head only with the helmet; legs and shield never; generic, chest, stomach, arms yes); an out-of-range group is generic; kind None gives false for the head.
- `Absorb`: armour 100, 40 body -> health 20, armour 90; 30 x 4 = 120 head with Kevlar -> health 120, armour 100, kind Kevlar; with helmet -> health 60, armour 70, kind KevlarHelmet; armour 0 -> unchanged; fall / drown flag -> unchanged; legs -> unchanged; shield group -> unchanged; armour 5, damage 100 body -> health 90, armour 0, kind None; the helmet is lost at 0 (kind None afterwards, a later head hit not protected); penetration 1.55 -> health share 0.775, penetration 0.5 and a huge one clamped (health never above damage); damage 0 -> 0; negative / NaN inputs.
- `PenetrationFor` is 1.0 for every registry weapon id and for an unknown id.

**`tf_test_armour_hit` server stages** (each sets health 1000, armour and kind, applies a known hit and compares health and armour with `Absorb`; log `TFARMOUR stage=<s> pass=<0|1> ...`; run in **SP and MP**, on a human and on a bot):
- `head-kevlar` (head hit not reduced, armour kept), `head-helmet` (reduced, armour worn), `chest`, `stomach`, `arm`, `leg` (not reduced), `blast` (generic, same ratio in SP and MP: the old MP x2 is gone), `fall` and `drown` (unchanged), `run-out` (armour 5: partial soak, then armour 0 and kind None, then a head hit is full), `no-kind` (armour 30 with kind None, like a battery: body protected, head not), `generic` (a direct `TakeDamage` with no TraceAttack, e.g. trigger_hurt-like: protected as generic), `multipellet` (the last pellet's group decides), `penetration` (the hook: `PenetrationFor` is 1.0, so the result equals the 1.0 formula).
- **Armoured bots (the human's addition):** `bot-kevlar` and `bot-helmet`: the stage gives a bot its armour through the real `tf_bot::RollBotArmor` + `ApplyArmour` path (forced rolls) and checks a head hit and a body hit exactly as for a human; `bot-spawn`: spawns hard / expert bots (MP only: bots exist only in MP) and replays a head hit on each according to the kind it rolled (Kevlar: not protected, Kevlar + Helmet: protected). A bot shooting a human and a human shooting a bot are both covered by the same `TakeDamage`.
- `vip-helmet` (an as_ map or the dev VIP command): the VIP's kit gives armour 200 with the helmet kind, a head hit is protected.

## Existing tests touched
None expected (checked: `tf_melee_test dslasharmour` is qualitative: health loss below the rule and armour loss > 0, still true with a generic hit group; `tf_vip_test armour` tests the cap; `tf_gore_test` and the grenade tests set armour 0; `tf_shield_test` runs with armour 0 or never reads it). The full self-test and stage run will confirm. If a test is found pinning the HL numbers (ratio 0.2 or the MP blast x2) it is listed and I stop and ask before changing it.

## Verify / evidence (test build, own dist in the worktree, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout-bv3`, `TF_NO_MOUSE=1`, `run.bat`)
- Clean x64 real and test builds; `tf_armour_selftest`, `tf_loadout_selftest`, `tf_bot_selftest` green; `tf_test_armour_hit` stages in SP and MP.
- One live MP check with a bot shooting a human wearing Kevlar + Helmet (`TFARMOUR hit` lines: head hits soaked) and one with Kevlar (head hits not soaked); one with a human shooting an armoured hard bot of each kind. Screenshots judged by eye: the HUD AC dropping after hits (SP and MP).
- Real build: SP and MP smoke (no `Host_Error`; no `TFARMOUR` line because the log is test-only).

## Database impact: none. New environment variables: none.

## Result (developer, 2026-12-16)

Implemented as planned (fork branch `tf/p15bv3-cs-armor-helmet-damage` from `tf-base-261`). Notes:
- `tf_armour` is pure (`Protects`, `Absorb`, `PenetrationFor`); `CBasePlayer::TakeDamage` calls it (one rule for humans, bots and the VIP, SP and MP; the HL ratio 0.2 and the MP blast x2 are gone). `m_iTfDamageHitgroup` is read first thing in `TakeDamage` and reset, so it never leaks. The VIP kit sets the helmet kind. The `TFARMOUR hit` line is in the test build only (an `#ifdef TF_DEV_TESTS`, no cvar).
- Stage extras: `tf_test_armour_hit <client#> <stage> [bot [keep]]` (`keep` leaves health and armour as the hit left them, for a HUD screenshot); `all` runs the 17 body stages; `bot-spawn` replays hits on hard / expert bots that really spawned with armour.
- **Full self-test run** (all 34 client self-test commands, in a map): all green except one, **`tf_vip_selftest`: `P15ba.4 BannedChoice agrees with BannedWeapon for every catalogue row` fails (71 passed, 1 failed)**. It is NOT caused by this task: it fails on master since P15bv.2, because the loop requires every catalogue row to have a weapon-registry entry (`if( !e || ... )`) and the two armour rows (`item_kevlar`, `item_assaultsuit`) have none. The fix would be a one-line change in `client/tf_vip_selftest.cpp` (skip rows with `c.slot == Slot::Armor`, the same exemption the P15bv.2 tests got). Per the instruction ("if one needs changing, stop and ask") I did NOT change it; the PR is open and waits for the human's decision. No test pins the Half-Life armour numbers: `tf_melee_test dslasharmour` still passes (health lost 17, armour lost 8.8 at 35 slash damage: the CS ratio), `tf_vip_test armour` needs a VIP round (as_ map, not run: classic mode refuses it; it tests the cap only).
- `tf_hud_selftest` crashes when run from the main menu (no HUD yet; `hud_style_selftest.cpp:173`, unrelated, not changed): the full set was run inside a map instead.
- First `dslasharmour` run after a map load reported health lost 0 (the knife was not ready yet), the repeat was ok; not caused by armour.

Evidence (`evidence/`; screenshots not committed, in `<worktree>\.tools\shots\p15bv3\final\`): `extract-all-selftests.txt` (the whole set); `extract-sp.txt`, `extract-mp.txt` (stages `all` 17/17 on a human in SP and MP, 17/17 on a bot in MP, vip-helmet, bot-kevlar, bot-helmet, bot-spawn with hard / expert bots of both kinds); `extract-live-mp.txt` (three hard / expert bots shooting a human: Kevlar + Helmet soaked head hits `group=1 dmg=96 health-48 armour-24`; Kevlar took them in full is covered by the stage, the live Kevlar run only produced stomach hits); screenshots judged by eye: `_shot0000.png` HUD armour 70 after a head hit with the helmet (100 -> 70), `_shot0001.png` HUD armour stays 100 after a head hit with Kevlar. Real build: `GAME x64 OK`, SP and MP smoke with a Kevlar profile and bots: `armor=kevlar armour=100`, a hard bot with armour, 0 `Host_Error`, no `TFARMOUR` line.

## Release (2026-12-16)
The human approved the one-line `tf_vip_selftest` fix (skip `Slot::Armor` rows in the BannedChoice / BannedWeapon loop); it is in the fork PR. Full client self-test set re-run in a map: 35 commands, all `0 failed` (`tf_vip_selftest: 72 passed, 0 failed`). Fork PR redplane/PrimeXT#262 merged as `33849556`, tag **`tf-base-262`**; the hl gitlink is bumped to it.
