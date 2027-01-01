# Implementation plan - 93. P15db.1 The attachment table, the loadout with attachments and names, and the server

Approved on the human's behalf within the approved goal and design (`weapon-variants-p15db/goal.md`, `architecture-design.md`); implemented straight away.
Repos: PrimeXT only (`tf/p15db1-attach-wire` from `tf-base-498` = `origin/master` `7e057c53`), then the hl gitlink bump with this plan and `evidence.md`.

## Changes

New (PrimeXT):
- `game_shared/weapons/tf_weapon_attach.{h,cpp}`: the one attachment table (slot Scope; item ACOG: code `a`, token `acog`, cost 0, 0.45 kg, `scope_mount`, models
  `models/weapons/acog/{v,p}_acog.mdl`; support rows: MP5 (`weapon_mp5navy`), MP7, TMP, Galil, M4A1, SG 552), `Mounted`, helpers.
- `game_shared/weapons/tf_weapon_attach_ids.{h,cpp}`: `SupportsById`, `ScopeItemWeaponIds` (server and client; not the menu).
- `game_shared/tf_variant_names.{h,cpp}`: the `tf_loadout_names 1 "<wire>" "<p>" "<s>"` request, `Names`, the per-player `Table` (8 wires), `Format`.
- `server/tf_attach_server.{h,cpp}`: `Mount` (refuses a non-gun or an unsupported class, logs `TFATTACH set|refuse`), `LogPickup`, `MountedOn`.
- `client/tf_weapon_attach_selftest.cpp`: `tf_attach_selftest` (test build).

Changed (PrimeXT):
- `game_shared/tf_loadout_choice.{h,cpp}`: wire v6 (11 fields, the last is 2 characters: the Primary's and the Secondary's Scope code), `kWireVersion` 6,
  `kPacksWireVersion` 5, `Loadout::attach[2]`, `Reject::BadAttachment`, `Malformed::Attachments`, `BuildWire` writes v6 only when an attachment is set (no
  attachment: v3 / v5 byte for byte), `SlotCost` adds `tf_weapon_attach::Cost` (0), the variant name rule (`CheckVariantName`, `VariantNameWhy`, `VariantCharAllowed`).
- `game_shared/weapons/tf_gun_weapon.h`: `CBasePlayerGun::m_attach` (+ `Attachments`, `SetAttachments`, `ScopeItem`), per instance like the rate of fire.
- `server/weapons.cpp`: save field `m_tfAttachScope` (single-player save / load / level change), `AddToPlayer` logs the pick-up; the weaponbox keeps the same entity, so a drop keeps the ACOG.
- `server/tf_loadout_server.{h,cpp}`: `Give` mounts the ACOG on the Primary / Secondary instance, a rule that clears the slot clears its attachment, `PlayerState::names`
  and `givenNames`, the `tf_loadout_names` command (`ReceiveNames`, 8 per second, a bad name is ignored and logged, nobody is kicked), `OnDisconnect`, `LevelStart`,
  the equip line gains `attach=primary:<item>,secondary:<item>` and ` names="<p>"|"<s>"`, the notice for a bad attachment.
- `game_shared/tf_chat_notes.{h,cpp}`, `server/tf_chat_server.{h,cpp}`, `server/tf_loadout_lock_server.cpp`: the teammates' note names the variant
  ("Hawk changed loadout: M4A1 (Long range), TMP"); the self text and the enemies' nothing are unchanged.
- `server/client.cpp`: clears the names table at connect, disconnect and map load. `server/game.cpp`: `tf_test_give <n> <class> [acog]` (test build).
- `client/tf_loadout_client.{h,cpp}`: `TF_Loadout_SendNames` (task 94 calls it) and the test-build `tf_dev_loadout_names`.
- `client/hud.cpp`, CMake lists (`CMakeLists.txt` menu list, `client/`, `server/`).
- FGD: no change (no new weapon).

Tests:
- `client/tf_weapon_attach_selftest.cpp` (`tf_attach_selftest`): `TestAttachTable` (six classes x ACOG, nothing else, code / token uniqueness, ACOG fields, catalogue support, ids,
  `SlotsFor` / `ItemsFor`, `Mounted` helpers), `TestWireV6RoundTrip`, `TestWireNoAttachmentUnchanged` (literal v3 / v5 texts), `TestWireAttachmentRefusals` (1 / 3 characters, unknown code,
  AK-47, empty slot, Serbu, shield, order malformed > reject > budget), `TestAttachCost`, `TestWireV6Longest`, `TestVariantNameRule`, `TestNamesRequest` (+ `Table`).
- `client/tf_chat_selftest.cpp`: `TestNotesWithVariant`. `client/tf_loadout_lock_selftest.inc`: `TestProfileSetAttach`.
- `server/tf_loadout_test.cpp` stages (`tf_test_loadout <client#> <stage>`): `attach-equip`, `attach-drop`, `attach-report` (after a save / load), `attach-note`,
  `attach-names-bad`, `attach-refuse`, `attach-rules`, `attach-oldclient`.

## Existing tests touched (V-TEST, approved by the human 2027-01-02)

`client/tf_loadout_selftest.cpp`: the four checks that pinned version 6 as unknown: the `ParseWire( "6,ak47,..." )` check (now `"7,..."`), the `"6,,,,,,"` check (now `"7,..."`),
and the two `WireFieldCount( 6 ) == 0 && kWireVersion == 5` checks (now `WireFieldCount( 6 ) == 11 && WireFieldCount( 7 ) == 0 && kWireVersion == 6`). No other existing test changes.

## Database impact

None. No environment variables.
