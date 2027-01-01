# Evidence - 94. P15db.2 Variants in the player's profile file

Build: PrimeXT `tf/p15db2-variants-file` (from `tf-base-500`), PR redplane/PrimeXT#502. x64 test build for the self-tests and runs, x64 real build for the smoke,
private build folder and private dist (`.tools\p15db1`, never the human's `dist\x64`). `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` = a scratch folder, `TF_NO_MOUSE=1`,
run.bat 1600x900, map `de_dust2`, scripted by `exec` configs. The scratch file was built by a script (the fixture) and by `tf_dev_variant`.

## Self-tests (test build, console)
- `tf_loadout_selftest: 628 passed, 0 failed` (553 before this task; the new `TestVariantCreate`, `TestVariantRename`, `TestVariantDelete`, `TestEquipVariant`, `TestVariantFileRead`,
  `TestVariantFileRoundTrip`, `TestVariantWire`, `TestVariantSendNames`; no existing check changed).
- `tf_attach_selftest: 66 passed, 0 failed`, `tf_chat_selftest: passed=188 failed=0` (unchanged).
- The first run found one wrong check of mine (the AWP replacement went over the 10-point budget, so it was refused and the old variant stayed); the test now clears the Secondary first.

## Single-player (AC6, AC7, the changelevel carry-over from task 93)
Scratch file: Main profile, variants `weapon_m4a1 "Long range"`, `weapon_tmp "TMP ACOG"`, `weapon_mp5navy "Close"`; loadout 1 = M4A1 (Long range) + TMP (TMP ACOG).
- at join: `TFLOADOUT client names wire=6,m4a1,tmp,knife,,,,,,000000000000,aa p="Long range" s="TMP ACOG"` then `TFLOADOUT client wire=6,m4a1,tmp,...,aa`;
  the registration sends the other named loadout first and the selected one last (`names ... mp5navy ... p="Close"`, then the selected), then `tf_loadout_profile`;
  the server: `TFLOADOUT names ok player=1 wire=... p="Long range" s="TMP ACOG"`, `TFATTACH set player=1 weapon=weapon_m4a1 item=acog why=loadout`, the same for the TMP,
  `TFLOADOUT equip ... attach=primary:acog,secondary:acog`.
- `tf_test_loadout 1 attach-report`: `m4a1=1 tmp=1` ok.
- **`changelevel de_inferno`** (the client reloads the file): the same `client names` + v6 wire are sent again, `TFATTACH set ... why=loadout` for both guns, `attach-report` ok
  (`m4a1=1 tmp=1`). In task 93 the ACOG was lost here because the profile had no variants; now the equipped variant is kept.

## Multiplayer (listen server, `tf_mode classic`, 1 bot)
- join: names of the 3 loadouts that have one (loadout 2 first, the selected loadout 1 last) before `tf_loadout_profile`; server `TFLOADOUT names ok` for each, `profile register ... tag=33456`;
  `TFLOADOUT equip ... given=weapon_m4a1,weapon_tmp,weapon_knife ... sp=0 ... attach=primary:acog,secondary:acog`.
- Use now of another tab: `tf_dev_loadout_select 2`, `tf_loadout_apply 2`: `client names wire=6,mp5navy,hkusp,... p="Close" s=""` before the wire and again before `tf_loadout_apply`,
  server `names ok ... p="Close"`, note "Loadout 2 will be used at your next spawn". Tab 3 (plain AK-47 + Glock 18): only `client wire=3,ak47,glock18,knife,,,,,` and **no** `tf_loadout_names`.
- `tf_dev_variant rename weapon_m4a1 "long range" "Far"` -> ok; the loadouts follow: the next send is `p="Far" s="TMP ACOG"`; `create` of "Default" is refused (`"Default" is reserved`), of an AK-47
  variant refused (`This weapon takes no attachments yet`); `delete weapon_mp5navy "Close"` -> ok, `fell-back=1`.
- P15da re-registration and Change: `names ok ... p="Far"` for the loadouts that still have a name, `TFLOADOUT profile change ... tag=22443 applied=next-spawn`.
- the test stage `attach-report` in multiplayer is not meaningful here (the player was not playing yet); the `TFATTACH set` / `TFLOADOUT equip` lines above are the evidence.

## Default-only profile (exactly as before)
Plain file: `TFLOADOUT client wire=3,m4a1,hkusp,knife,,,,,` (the literal v3 text, pinned by `TestVariantWire` and the existing profile tests), no `tf_loadout_names`, no variant key written by `ToJson`.

## Hand-broken file (AC5)
A file with 12 variants on the M4A1, one on the AK-47 (takes no ACOG), loadout 1 naming the 12th and "Ghost", loadout 2 naming the 4th:
`TFLOADOUT profile variants dropped=3 fallback=2 saved=1`; the file now holds the first 10 (`V0`..`V9`), no AK-47 list, loadout 1 is Default, loadout 2 keeps `V3`; the next send shows
`names ... p="V3"` for it.

## Real build
`build x64 game` OK; `scripts\smoke-map.bat de_dust2 40` (real kind, with the variant file): `logcheck: engine log OK (0 warnings)`, twice (default scratch folder and the variant file).

## Not run here
- The Variants and Create pages (task 95) and the teammates' note in a team game with a variant name were shown in task 93 (`attach-note`); the file is the only new source of names.
