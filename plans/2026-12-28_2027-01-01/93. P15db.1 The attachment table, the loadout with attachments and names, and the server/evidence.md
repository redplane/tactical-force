# Evidence - 93. P15db.1 The attachment table, the loadout with attachments and names, and the server

Build: PrimeXT `tf/p15db1-attach-wire` (from `tf-base-498`, merged with `origin/master` `c53e471f` = `tf-base-499`, P15dc.1), PR redplane/PrimeXT#501, merge commit `35d66b57`, tag `tf-base-500`.
x64 test build for the self-tests and stages, x64 real build for the smoke, private build folder and private dist copy (never the human's `dist\x64`).
`TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` = a scratch folder, `TF_NO_MOUSE=1`, run.bat 1600x900, map `de_dust2`, scripted by `exec` configs (one single-player run, one multiplayer run, one team run).

## Self-tests (test build, single-player run, console)
- `tf_loadout_selftest: 553 passed, 0 failed` (the four V-TEST checks changed, see below; no other existing check changed).
- `tf_attach_selftest: 66 passed, 0 failed` (new): table (exactly the MP5, MP7, TMP, Galil, M4A1, SG 552 take the ACOG; no other catalogue row takes any; ACOG cost 0, 0.45 kg, `scope_mount`,
  models under `models/weapons/acog/`), v6 round trips, the no-attachment loadouts are the literal v3 / v5 texts, every refusal of AC5 (1 and 3 characters, unknown code, ACOG on an AK-47,
  an empty slot, the Serbu, the ballistic shield; order malformed > reject > budget), cost (an ACOG gun costs the plain gun; a 10-point loadout plus two ACOGs is valid), the longest
  v6 wire that can be valid is **65 of 79** characters (80 only with the longest tokens of any slot, which cannot be valid), the variant name rule, `tf_loadout_names` parse / format / table.
- `tf_chat_selftest: passed=188 failed=0` (includes the new `TestNotesWithVariant`); `TestProfileSetAttach` in `tf_loadout_selftest` (an ACOG change is a different loadout and a counted
  profile change; a name-only difference is the same profile).

## V-TEST: the four existing checks changed (human-approved 2027-01-02)
`client/tf_loadout_selftest.cpp`: (1) `ParseWire( "6,ak47,..." )` expected `Malformed::Version` -> input `"7,ak47,,,,,,,,,,"`; (2) `ParseWire( "6,,,,,," )` is Version -> `"7,,,,,,"`;
(3) and (4) `WireFieldCount( 6 ) == 0 && kWireVersion == 5` (two checks) -> `WireFieldCount( 6 ) == 11 && WireFieldCount( 7 ) == 0 && kWireVersion == 6`.

## Stages (`tf_test_loadout 1 <stage>`), single-player and multiplayer (listen server, `tf_mode classic`, 1 bot)
`attach-equip`, `attach-drop`, `attach-note`, `attach-names-bad`, `attach-refuse`, `attach-rules`, `attach-oldclient`: `TFLOADOUTTEST single-player <stage>: ok` and `multiplayer <stage>: ok`.
- equip: `TFATTACH set player=1 weapon=weapon_m4a1 item=acog why=loadout` (and the TMP); a plain loadout of the same guns, `a0` and `0a` wires give exactly the right guns the ACOG.
- drop (AC8): the dropped ACOG M4A1 keeps it in its weaponbox, the TMP keeps its ACOG and is selected (the P14z case); a bot picks the box up: `TFATTACH set player=2 weapon=weapon_m4a1 item=acog why=pickup`
  (single-player: the player picks it up again, `why=pickup`); the death-drop helper `TF_DropLoadoutWeapons` (also the infection drop) keeps both ACOGs.
- save (AC9): `save` + `load` in single-player: `TFATTACH restore weapon=m4a1 item=acog` and `weapon=tmp`, and `attach-report` ok (both guns carry the ACOG after the load).
  A plain console `changelevel` is a new start: the client reloads its profile (no test profile, knife only), so `attach-report` there is not a check of the save; a real level transition
  restores the entities through the same save field.
- names and notes (AC3, AC6, AC10): the equip line shows `attach=primary:acog,secondary:acog names="Long range"|""`; every bad name (Default in any case, leading / trailing space, a quote, a backslash, 25
  characters) is ignored and logged, a good secondary name beside a bad primary is kept, a bad command is ignored as a whole, 8 per second then dropped, nobody is kicked, the gun is still given.
  Team run (`tf_mode tdm`): `TFCHAT note audience=one ... text="You now use your loadout: M4A1, TMP, Knife"` and `TFCHAT note audience=team ... text="Player changed loadout: M4A1 (Long range), TMP"`;
  the next apply of the plain wire has no names.
- refuse (AC5): `6,ak47,...,a0`, `6,m4a1,serbu,...,0a`, an empty Primary, the ballistic shield, a 1-character and a bad-code field: each refused at connect with the reason
  ("Loadout: an attachment does not fit its weapon (ak47)", "Loadout could not be read (attachments)"); set later they count as a kick (`would-kick` in the test build).
- rules (AC11, AC12): the fy_ / aim_ melee-only rule clears the guns and their attachments; `give weapon_m4a1` gives a plain gun; `TFATTACH refuse ... weapon=weapon_ak47 item=acog why=not-supported`
  and `weapon=weapon_knife ... why=not-a-gun`; `tf_test_give 1 weapon_ak47 acog` refused, `tf_test_give 1 weapon_sg552 acog` logs `why=not-carried` when the slot is taken.
- oldclient (AC2, AC13): a v5 wire with packs and a v3 wire equip plain guns exactly as before; no `tf_loadout_names` needed.
No `Host_Error`, no `Sys_Error`.

## Real build
`build x64 game` OK; `scripts\smoke-map.bat de_dust2 40` (real kind): `logcheck: engine log OK (0 warnings)`.

## Not run here
- AC13 old server: a new client with an ACOG loadout against a server built from `tf-base-497` was not run (no second build for the speed rule); it is pinned by the V-TEST checks
  (a pre-P15db `ParseWire` answers `Malformed::Version` to version 6 and `CheckConnect` refuses it). Task 98 AC7 repeats it.
- The client side that reads the variants from the profile file and sends the names (`TF_Loadout_SendNames`) is task 94; here `tf_dev_loadout_names` sends the command raw.
- The hostage Rebel ban, the Ghost Special Force rule and the as_ VIP ban clear the gun (and its attachment) through the same `Loadout` copy as the melee-only rule shown above;
  they are exercised in their own game plays by task 98.
