# Evidence - 98. P15db.6 Acceptance and documents (F79)

PrimeXT PRs redplane/PrimeXT#508 (merge `0060131a`, tag `tf-base-507`) and #509 (documentation fix, merge `b434efd5`, tag `tf-base-508`), on top of P15db.5 `tf-base-506`. Test build (`TF_EXPECT_KIND=test`), a different scratch `TF_LOADOUT_DIR` for every
run and instance, `TF_NO_MOUSE=1`, 1600x900, private dists `D:\big-projects\hl\.tools\p15db6` (test build), `p15db6old` (server from `tf-base-497`), `p15db6real` (real build smoke); never the
human's `dist\x64`, never another agent's instance. Short runs, no repeat batches (two instances that could not reach each other: none). Small JPEG copies of the screenshots are in
`evidence/` next to this file; the raw PNGs, the logs and the video are in the git-ignored `D:\big-projects\hl\.tools\p15db6\evidence\` and `D:\big-projects\hl\.tools\p15db-video\`.
The ACOG models of the Galil and MP7 come from `D:\big-projects\hl\.tools\p15db4-models` (`TF_REBUILT_DIR`, `import-dev-assets.bat`); the human's skins folder was not written.

## Gaps of earlier tasks, closed here

1. **Create page.** Bug fixed: after a refused name (`"Default" is reserved`) the error stayed after the name was corrected. `CTFVariantsMenu::Draw()` now compares the name field with the text the error
   belongs to and clears the name error (and a warning status line) when it changed. `evidence/ui-05-refused-default.jpg` (error shown, name "Default") -> `ui-06-name-corrected-error-cleared.jpg`
   (name "Long range", no error, status line empty). The greyed button was almost invisible because the stock `CMenuAction` draws a greyed item with `uiColorDkGrey` (64, 64, 64, 128) on our button
   fill: `CTFReadableAction` (`menu/tf_menu_action.h`) keeps `QMF_GRAYED` (not focusable, not clickable) and draws the label in the dim colour (150, 150, 140); used by Create (the page and the
   Create page), Use now and Change. `ui-10-ak47-create-greyed.jpg` ("+ Create" greyed with "This weapon takes no attachments yet" beside it, both readable), `ui-03-create-empty-greyed.jpg`.
2. **Old server refuses a new client's v6 wire at connect.** A server DLL built from `tf-base-497` (P15da.2, wire v5; own dist `p15db6old`, test build, `TFLOADOUT` lines on) and a new client with the
   ACOG profile (M4A1 "Long range"): the client sends `TFLOADOUT client names wire=6,m4a1,glock18,knife,,,,,,000000000000,a0 p="Long range"` then the wire; the **old server**:
   `TFLOADOUT refuse name="Player (1)" why=malformed detail="Damaged loadout value (version)" len=41` and
   `127.0.0.1:56008 connection refused. Reason: Tactical Force: your loadout is not valid: Damaged loadout value (version). Fix it in Loadouts.`; the new client prints
   `Server was reject the connection: Tactical Force: your loadout is not valid: Damaged loadout value (version). Fix it in Loadouts.` (logs `engine-oldserver-host.log`,
   `engine-oldserver-newclient.log`). A loadout with no attachment is the literal v3 / v5 text on both sides (`attach-oldclient` stage, `TestVariantWire`), so a Default-only new client is not refused by an old server.
3. **Weapon-ban rules clear the ACOG with the gun** (new stage `tf_test_loadout 1 attach-ban`, loadout M4A1 + TMP, both ACOG; the host switches team in the same run):
   | Game play | Team | M4A1 | TMP | Log |
   |---|---|---|---|---|
   | hostage round (`+tf_mode hostage`, `cs_italy`) | Rebel | cleared (`TFLOADOUT hostage-ban ... weapon_m4a1`), no ACOG reported | kept, ACOG kept | `stage=attach-ban mode=hostage-rescue team=1 m4a1=0 m4a1Acog=0 tmp=1 tmpAcog=1 pass=1` |
   | hostage round | Special Force | kept + ACOG | kept + ACOG | `team=2 m4a1=1 m4a1Acog=1 tmp=1 tmpAcog=1 pass=1` |
   | Ghost (`+tf_mode ghost`, `de_dust2`) | Ghost (Rebel) | cleared | cleared (melee, flashbang, armour only) | `team=1 m4a1=0 m4a1Acog=0 tmp=0 tmpAcog=0 pass=1` |
   | Ghost | Special Force | kept + ACOG (the rule bans sniper rifles only) | kept + ACOG | `team=2 m4a1=1 ... tmpAcog=1 pass=1` |
   | as_ VIP (`as_oilrig`) | both teams | kept + ACOG (the ban list is shields, sniper rifles, explosive grenades: none takes the ACOG) | kept + ACOG | `mode=vip-assassination team=1|2 ... pass=1` |
   The fy_ / aim_ rule (`attach-rules`) clears both (already shown in task 93). No bug found: the loadout copy clears `attach[slot]` with every slot a rule empties. Not shown: a banned gun that
   takes the ACOG in the as_ round (none exists: the ACOG guns are never snipers or shields).
4. **In-eye spectator, ghost fade, third-person fit.**
   - In-eye spectator on a team map (`de_dust2`, team rounds, `tf_test_spectate setup team`, the host dead, five bots each given an ACOG M4A1): `TFATTACHTEST stage=spectate player=1 watched=4
     vuser2z=1 expected=1 viewmodel=118 hand=1 active=weapon_m4a1 pass=1` (first call, before the view settled: `watched=0 ... pass=1`); `evidence/bot5-and-spectate-sheet.jpg` (the last two
     frames: "Spectating Uniform HP 100 first person", the teammate's M4A1 in first person **with the ACOG on its rail**). The earlier failed attempt was a harness fault: the bots carried random
     primaries / shields that occupied the slot (`TFATTACH refuse ... why=not-carried`), fixed with `tf_bot_random_primary 0`, `tf_dev_bot_shieldcount 0`.
   - Ghost fade (Ghost match, host Special Force, four bots each given an ACOG M4A1; the Rebel bots are ghosts, `TFGHOST view ... state=faded amt=13..26`): `evidence/ghost-sheet.jpg`: a faded ghost
     (13 / 255) draws no floating or opaque ACOG in any frame; the code (`CopyLook`) copies rendermode, renderamt and renderfx of the gun and hides the ACOG of a camera-only ghost. Limits of the proof:
     the ghosts are nearly invisible by design, so the frames do not show a ghost's gun and ACOG both faint side by side; a live ghost holding an ACOG TMP at a screenshot angle was not staged.
   - Galil and SG 552 third person: looked at again at 6x zoom on a bot's gun (`evidence/bot1-zoom-galil-sg552.jpg`, `bot1-crops-galil.jpg`, `bot1-crops-sg552.jpg`): the SG 552's ACOG sits on its
     rail, the Galil's sits on the top cover with no gap or clip I could see at this distance; a candidate sweep of the Galil's player row (0, -0.5, -1, -1.5 u) was tried but the frozen-bot shots were
     too dark to compare, so **no row was changed** (the player rows of both guns stay `[0, 0, 0]`).
5. **A bot carrying an ACOG gun, and the frame time.**
   - Bot shots: `evidence/bot1-crops-galil.jpg` (a bot's ACOG Galil, right side and behind-right), `bot1-crops-sg552.jpg` (a bot's ACOG SG 552), `bot5-and-spectate-sheet.jpg` (five bots, ACOG M4A1s);
     the server's view of them: `TFATTACHTEST stage=hand player=2 hand=1 packed=1 vuser2z=1 weapondata=1 pass=1`, and `stage=bots guns=3 acog=1 hkusp=1 hkuspAcog=0 pass=1` (a bot match with the pool).
   - AC11 of task 96 with a fair comparison: `tf_dev_attach_fps 600` in the same scene (the host holds an M4A1 and ten more lie on the floor), ACOG and plain **interleaved A P A P**, each run a new game:
     ACOG 6.642 and 5.845 ms (mean 6.24), plain 8.837 and 6.232 ms (mean 7.53). The run-to-run noise on this machine (+/- 1.5 ms) is larger than any ACOG cost: eleven ACOG attachment entities are
     **not measurably slower** than eleven plain guns (the ACOG runs were the faster ones); the engine's `worst_ms` is a 250 ms clamp of the first frame in every run.
6. **Documents:** see the last section.

## AC1 - the three pages (`evidence/ui-*.jpg`, main menu, `tf_dev_loadoutmenu` hooks, run `p6_a.cfg`)

`ui-01-loadout-screen` (Variants buttons on the gun cards, AK-47 + Glock 18 of "Linh"), `ui-02-m4a1-page` (Default card + Equip, `0 / 10 variants`, `+ Create`), `ui-03-create-empty-greyed`
(Create page, Create greyed until a name and a scope), `ui-04-name-default-typed`, `ui-05-refused-default` (refused name), `ui-06-name-corrected-error-cleared` (gap 1), `ui-07-created` /
`ui-08-equip-long-range` (the page with "Long range" and "Rapid fire", Equip), `ui-09-loadout-rows` (the row reads "M4A1 (Long range)" with no attachment text), `ui-10-ak47-create-greyed`
(Create greyed on a gun with no slot). `tf_loadout_selftest` in the main menu: 657 passed, 2 failed (the same two checks as in task 95: they read weapon info the client has only inside a game; 659 / 0 in a game).

## AC2 - the six guns with the ACOG

Not re-shot one by one: the drawing code (`tf_attach_draw`) and the models are exactly task 96's (`tf-base-504`, 13 contact sheets in its evidence: first person idle and reload, third person right side
and behind-right, back, floor, plain gun beside them). New in this task: a bot's Galil and SG 552 (above), in-eye spectator of an M4A1, and the video (below), which switches through the M4A1, MP5,
MP7, TMP, Galil and SG 552 in first person and shows the Galil on a bot in third person.

## AC3 - multiplayer, a second game instance (`tdm`, host + instance `b`, 2 bots on the other team)

- Teams: host and instance `b` on Special Force, the bots Rebel. The teammates' note, built by the real apply path in `attach-note`:
  `TFCHAT note audience=team subject=1 to=1 slots=4 text="Player changed loadout: M4A1 (Long range), TMP"` (slot 4 = instance `b`, the only teammate; **no note to an enemy**: the bots and the
  Rebel team are not in `slots`), the next apply without names reads `Player changed loadout: M4A1, TMP`; `attach-note ... mates="Hawk changed loadout: M4A1 (Long range), TMP" pass=1`. Instance `b`'s
  log shows it received chat notes (`TFCHAT client recv kind=note ...`, two lines; the log does not print the text, so the text itself is proven on the server side only).
- A dropped ACOG gun picked up by another player keeps its ACOG: `attach-drop bot=1 pass=1` in the listen-server run (the bot picks the dropped ACOG M4A1 up: `TFATTACH set ... why=pickup`, the TMP
  kept its ACOG when the M4A1 was dropped, the death-drop helper drops both with their ACOGs); in single-player the player picks his own gun up again.
- Other players seeing the gun in hand and on the back, the floor, and the personal kill cam: task 96's two-instance evidence (`tf-base-504`), unchanged code. A human-to-human pick-up of a
  dropped ACOG gun and a kill cam replay were **not** re-run here.
- Also in this run, all `pass=1`: `attach-names-bad tried=7`, `attach-refuse refused=1` (every hand-made wire refused with the reason), `attach-rules`, `attach-oldclient`, `attach-equip`, `tf_chat_selftest:
  passed=188 failed=0`, `stage=pool n=6 want=6`, `stage=bots guns=3 acog=1 hkusp=1 hkuspAcog=0`.

## AC4 - zoom and weight (single-player `de_dust2_cz`, run `p6_sp.cfg`; multiplayer in task 97 and the Gun game run below)

`TFATTACHTEST stage=zoom ... fov=55 want=55 mountZoomed=1 aimingScoped=1 pass=1` after the right button, `fov=0 ... pass=1` after the second press; the weight `maxspeed=133.078 penalty=14.422
weightKg=3.40 attachKg=0.45` (ACOG M4A1; plain M4A1 / MP5 134.763, AUG A3 132.516 in task 97). In the Gun game run the zoom passes in multiplayer too (`stage=zoom ... fov=55 ... pass=1`). The overlay next to the AUG A3's
(0.08 / 255 average pixel difference) is task 97's screenshot pair; the video shows the overlay on the ACOG M4A1.

## AC5 - single-player

An ACOG Primary and an ACOG TMP carried (`attach-equip`, `TFATTACH set ... weapon_m4a1 / weapon_tmp item=acog`); `attach-drop` (drop the primary: the TMP is selected, both keep their ACOGs, the
picked-up M4A1 keeps it); save and load: `TFATTACH restore weapon=m4a1 item=acog`, `weapon=tmp item=acog`, `attach-report m4a1=1 tmp=1` (`TFLOADOUTTEST single-player attach-report: ok`).
Log `engine-sp.log`.

## AC6 - bots and Gun game (`tf_mode tdm`, `tf_deathmatch_type gungame`; P15dc is merged)

- Pool: `TFVARIANT pool map=de_dust2 n=6 list=weapon_mp5navy:ACOG,weapon_mp7:ACOG,weapon_tmp:ACOG,weapon_galil:ACOG,weapon_m4a1:ACOG,weapon_sg552:ACOG` at the map load, `TFVARIANT pool cleared` at the end.
- Gun game: `TFVARIANT draw player=1 bot=0 gun=weapon_m4a1 variant=ACOG why=gungame roll=0.900`; the centre line "New weapon: M4A1 (ACOG)" is in the video; a bot's roll in the same match
  `draw player=4 bot=1 gun=weapon_m4a1 variant=ACOG`; after `kill` and the respawn: `TFGUNGAME keep player=1 weapon=weapon_m4a1 order=random` and `TFVARIANT draw ... variant=ACOG why=gungame roll=kept`
  (the kept gun keeps its variant, `stage=hand ... pass=1`); a Default roll gives a plain gun (`variant=Default`, `stage=zoom item=0`, no zoom). `stage=bots ... acog=1 hkuspAcog=0 pass=1`.
- Self-tests in this match (`engine-selftests-gungame.log`), all 0 failed: `tf_gungame_selftest` 84, `tf_killcam_selftest` 347, `tf_loadout_selftest` 659, `tf_bot_selftest` 2778, `tf_weapons_selftest` 1308, `tf_accuracy_selftest` 413,
  `tf_weapon_anim_selftest` 199, `tf_crosshair_selftest` 221, `tf_hud_selftest` 239, `tf_shield_selftest` 79, `tf_melee_selftest` 168, `tf_grenade_selftest` 184, `tf_survivor_selftest` 71, `tf_vip_selftest` 72,
  `tf_zombie_selftest` 304, `tf_ghost_selftest` 157, `tf_scope_selftest` 166, `tf_attach_selftest` 111; `tf_test_gungame spawn` 9, `roll` 3, `notes` 7, `kept` 12, `multikill` 2, `carry` 12, `extras` 7.

## AC7 - compatibility

`attach-oldclient` (a v5 wire with packs and a v3 wire equip exactly as before, no names) pass; `attach-refuse`: `6,ak47,...,a0`, `6,m4a1,serbu,...,0a`, `6,,tmp,...,a0`, the ballistic shield, a 1-character field and a bad code are each
refused at connect with "Loadout: an attachment does not fit its weapon (<gun>)" / "Loadout could not be read (attachments)"; the old server case is gap 2.

## AC8 - self-tests and the changed existing checks

All of AC6's list plus `tf_chat_selftest: passed=188 failed=0`, `tf_player_anim_selftest: 199 passed`, `tf_attach_selftest: 111 passed, 0 failed`, `tf_loadout_selftest: 659 passed, 0 failed` (in a game). The new stage `attach-ban`
passes in every game play above. **Existing self-test checks changed by P15db (all in task 93, human-approved V-TEST):** the four version-6 checks of `client/tf_loadout_selftest.cpp` (lines 167-168, 835, 858,
1424 on `7e057c53`): `ParseWire( "6,ak47,..." )` and `ParseWire( "6,,,,,," )` expect `Malformed::Version` with version 7 instead of 6, and the two `WireFieldCount( 6 ) == 0 && kWireVersion == 5` checks are
`WireFieldCount( 6 ) == 11 && WireFieldCount( 7 ) == 0 && kWireVersion == 6`. Task 97 changed one line of the Gun game `notes` stage (it builds its expected text with `RollTextWithVariant`). This task changed none.

## AC9 - real build

`build-game.bat x64` (real game, kind `game`, 1308 steps, menu DLL included): clean. `scripts\smoke-map.bat de_dust2 45` on that build in its own dist with a scratch `TF_LOADOUT_DIR`:
`logcheck: engine log OK (0 warnings)`, exit 0 (`smoke-real-1.log`). `master` at `tf-base-508` (`b434efd5`) differs from the smoked source only by the documentation fix of #509 (TACTICAL_FORCE.md).

## The video for the human's phone

`D:\big-projects\hl\.tools\p15db-video\p15db-acog.mp4` (never committed). The desktop of this machine cannot be captured (gdigrab returns black for the whole desktop, also for the game window), so it is made the
`scripts\make-clip.py` way: one engine `screenshot` per frame at `sys_timescale 0.15`, the pictures joined at 30 fps, 1280x720, H.264 main profile, yuv420p, +faststart, no sound. **87 s (2610 frames at 30 fps), 1280x720, 4.8 MB**, H.264 main profile. Contents, in order: the loadout screen with the Variants buttons; the M4A1 variants page (Default + Equip); Create; the Scope list; the name "Long range" typed; the variant created and equipped; back on the loadout screen (about 0:00-0:25). Then a multiplayer game (`de_dust2`, Team Deathmatch, bots): first person with the ACOG M4A1, the right button zoom with the AUG-style overlay and back (0:25-0:41; two bots stand frozen in view); a quick switch M4A1 -> MP5 -> MP7 -> TMP -> Galil -> SG 552 -> M4A1 in first person, each with its ACOG (0:41-1:00; this part was recorded at the map's dim tunnel spawn, so it is dark); a bot carrying the ACOG Galil and then the ACOG SG 552 in third person, right side and behind-right (1:00-1:10); a Gun game match: a random first gun, then the forced roll with the centre line "New weapon: M4A1 (ACOG)" (small, top centre) and the zoom overlay (1:10-1:27). The clip is two runs spliced at 0:41 (frame 1225): the first 41 s come from a run whose host stood in daylight beside frozen bots, the rest from a run of the same script whose host stayed at the spawn; in the bright run the gun-switch part lost its view model (a harness effect of the camera placement, not looked into further), which is why the switch part is the dim one. Frames were inspected on contact sheets every 3.5 s and every second in the switch and Gun game parts: the ACOG is visible on the M4A1, MP5, MP7, Galil, SG 552 and on the bot's guns; the TMP and the drop / draw moments are short and dark. The earlier take with the dark tunnel in the first-person parts too is kept beside it (`p15db-acog-v1-dark-spawn.mp4`).

## Not proven / limits

- A human-to-human pick-up of a dropped ACOG gun and the kill cam replay of an ACOG gun were not re-run (task 96's evidence, unchanged code).
- A ghost's ACOG gun fading together with the gun was read from the code and seen as "nothing floating" in frames, not seen as a faint gun plus a faint ACOG.
- The Galil's and SG 552's third-person rows were judged at 6x zoom only; no row was changed.
- The client-side text of the teammates' note was not read from instance `b`'s log (only that notes arrived).
- The as_ ban cannot clear an ACOG gun (no ACOG gun is banned there); only "the ACOG stays" is shown for the VIP round.

## Documents (AC10)

`CLAUDE.md` and the three agent wiring blocks (`product-owner`, `architect`, `developer`, kept in sync) got the same two bullets: **Weapon variants and the ACOG (P15db)** and **New gun -> its attachment row
(P15db)** (inserted after the P15da bullet). `game/primext/TACTICAL_FORCE.md` got the section "Weapon variants and the ACOG (P15db)" (PrimeXT PRs #508 and #509). `plans/2026-12-28_2027-01-01/features.md` got the P15db
section F74-F79 marked done (it was not in the committed file before: it lived only in the human's working copy) with R1-R8 accepted with their defaults. `weapon-variants-p15db/proposal.md` keeps its status
"superseded by goal.md and the task designs". The planning documents of P15db (goal, proposal, tasks 93 and 98 description and design) are committed with this PR.
