# P15db: weapon variants and the ACOG scope (goal, task split and architecture; architect draft)

- **Status:** **SUPERSEDED by `goal.md` (approved by the human 2027-01-02) and the task designs** (`93. P15db.1 ...` to `98. P15db.6 ...`,
  each `architecture-design.md`, 2027-01-02). The human's answers are in section 9; where this draft and the goal's decisions table differ
  (cost 0, the variant name reaches the server through `tf_loadout_names`, bots and Gun game draw from a per-map pool, the AUG A3 zoom and
  0.45 kg weight), the goal and the task designs win. Kept for its record of the code and assets read.
- **Sprint folder:** `plans/2026-12-28_2027-01-01/`. Task id **P15db** is free (the last used is P15da, checked 2027-01-01 in `features.md`,
  `CLAUDE.md` and `TACTICAL_FORCE.md`). Proposed task folders **93-98** (the last existing folder is 92, P15da.3), features from **F74** (the last
  is F73).
- **Order:** after **P15da** (tasks 90-92, designed, not implemented yet: PrimeXT `tf-base-493` has no P15da commit). P15db touches the same files
  (`tf_loadout_choice`, `tf_loadout_profile`, `tf_loadout_server`, `menu/tf_loadout_menu`) and its wire v6 flows through P15da's
  `tf_loadout_profile` command and `SameSet` unchanged. Running the two in parallel would mean two rebases of the same screen.
- **Code read:** PrimeXT `tf-base-493` (`ba095ae2`, with the P15cx.11 merge `6c5d953e` on top): `game_shared/tf_loadout_choice.{h,cpp}`
  (catalogue, wire v1-v5, `ParseWire`, `BuildWire`, `Validate`, costs), `game_shared/tf_loadout_profile.{h,cpp}` (the file, format 1, additive
  keys), `menu/tf_loadout_menu.{h,cpp}` (cards, `OnCard`, pre-join / in-game modes), `game_shared/weapons/{mp5,mp7,tmp,galil,m4a1,sg552}.h`,
  `game_shared/weapons/tf_scope.{h,cpp}`, `tf_scoped_weapon.h`, `aug_a3.h`, `game_shared/weapon_context.h` (`WeaponNetExtra`),
  `client/weapon_predicting_context.cpp` (weapon_data_t field use), `client/render/gl_studio_draw.cpp` (the in-hand p_ merge
  `StudioMergeBones`, the view model, the back and ground hooks), `client/tf_back_weapon_draw.h`, `client/tf_ground_weapon_draw.h`,
  `game_shared/weapons/tf_ground_weapon.h` (floor tag in `iuser2`), `game_dir/delta.lst` (`entity_state_player_t`), `server/client.cpp`
  (AddToFullPack `playerclass`), `client/tf_loadout_selftest.cpp`, `client/tf_weapon_anim_selftest.cpp`, `content/tactical-force/data/weapons/*.json`,
  P15da `goal.md` and task 90's design. Assets read: `D:\big-projects\tactical-force\skins\build_acog\` (`acog.qc`, `p_acog.qc`, compile logs,
  `make_acog_qc.py`) and the installed v_ / p_ models of the six weapons (bone and attachment tables, read with a small Python reader).

## 1. Request (human, 2027-01-01, verbatim)

> "The acog.mdl could be found here: D:\big-projects\tactical-force\skins\build_acog.
> From now, replace the Equip button in each weapon card, rename it to Variants. Once clicked, the user will access another menu page of the
> weapon; there will be an existing card named Default. The Equip button could be found there. There will be a Create button there to create a
> variant. When the user clicks Create, there will be a column that lists the attachment slots the weapon supports. For now, we only support
> Scope. When the user clicks the Scope slot, there will be a list of scopes we support; for now, just Acog. There is a text field to let the
> user enter the variant name. The user can create the variant and submit it to the server.
> For now, these weapons will support the acog scope: MP-5, MP-7, TMP, Galil, M4A1, SG-552.
> Once a weapon is equipped with the acog, the acog will be attached in the v_ and p_ model."

## 2. What exists today (facts the design starts from)

1. **There is no "Equip" button on a weapon card today.** A catalogue card of the loadout screen (`CTFLoadoutMenu`, pre-join mode) is one
   clickable item: a click places the weapon into its slot of the selected loadout (`OnCardIndex` -> `TryPlace`). The human's "Equip button" is
   read as that click (V1). Cards exist only before a game: **in a game the loadout screen is read-only** (human 2026-12-09: no catalogue, no
   profile buttons; only tabs 1-3, Use now, and P15da's Change).
2. **The server never sees a profile name** (P15da L11: only the 3 wires and the selected tab). The loadout reaches the server as the wire
   (`_tfl` userinfo, `tf_loadout_apply`, P15da's `tf_loadout_profile`): version 1-5, at most 79 characters; `BuildWire` writes v3, or v5 when a
   pack is bought (a wire with nothing new stays byte-identical, so an old server still accepts it).
3. **Longest wires:** the longest v5 wire today is 77 characters (ballistic shield, Colt Python, knife, M61, flashbang, Kevlar + Helmet, counts,
   packs). A gun that can carry the ACOG has a short token (`mp5navy` 7 is the longest), so a v6 wire with a 3-character attachment field is at
   most **73** characters (shield + ACOG TMP) : **the 79-character limit and the 256-byte userinfo budget do not change.**
4. **The ACOG asset was built for a runtime mount.** `acog.mdl` and `p_acog.mdl` (identical 676 720-byte files today, 5 081 triangles, one bone
   named **`scope_mount`**, origin = the centre of the base on the rail top, +X forward, +Y left, +Z up; the lens textures `rif_aug_scope_go.bmp`
   and `scope_go.bmp` are **model textures**, not a HUD overlay). Its QC says "Draw it with its origin on a weapon's `scope_mount` attachment".
   A copy already sits in the dev dist at `models/weapons/attachments/{acog,p_acog}.mdl`, put there by hand (no import row yet).
5. **The six weapons and their `scope_mount` bone** (installed models, bone tables read 2027-01-01; attachment names are not stored in a
   compiled .mdl, the QC `$attachment` refers to a bone of that name):

   | Weapon | class / code / slot | v_ model | p_ model |
   |---|---|---|---|
   | MP5 | `weapon_mp5navy` / `mp5-navy` / Primary | bone `scope_mount` | bone `scope_mount` |
   | MP7 | `weapon_mp7` / `mp-7` / Primary | bone `scope_mount` | **missing** (13 bones, 1 attachment; no build QC in `build_mp7`) |
   | TMP | `weapon_tmp` / `tmp` / **Secondary** | bone `scope_mount` | bone `scope_mount` |
   | Galil | `weapon_galil` / `galil` / Primary | **missing** (CS:S conversion, P15bu.1 block fov 74) | **missing** |
   | M4A1 | `weapon_m4a1` / `m4a1` / Primary | bone `scope_mount` (CS:S position, fov 74) | bone `scope_mount` |
   | SG 552 | `weapon_sg552` / `sg-552` / Primary | bone `scope_mount` | bone `scope_mount` |

   Whether each existing `scope_mount` bone actually sits on the rail top is not known until the ACOG is drawn on it (the QCs place it at
   `0 0 0` of the bone): the placement is tuned by screenshot (section 5, task 96).
6. **None of the six has a secondary attack today** (`SecondaryAttack() {}`: the fire mode is on T; the SG 552's scope was removed by the human
   2026-12-04). A zoom on the right button is therefore free. Scoped weapons share `CScopedWeaponContext` and one `tf_scope` row per weapon id
   (AWP 40, AUG A3 55, AR-10, Dragunov, Scout): FOV, overlay sprite, hidden view model, zoom sound, resume rule, accuracy tier rule.
7. **Network carriers in use:** `entity_state_player_t.playerclass` (8 bits: back weapon id + 2 pose bits, pinned by
   `tf_weapon_anim_selftest` "value < 256" and "8 bits in delta.lst"); `weaponanim` = back weapon p_ model index; floor items carry
   `tf_ground_weapon::MakeTag` in `iuser2` (`kTagBit` 0x2000, id bits 0-5; bits 6-12 free); `weapon_data_t`: `iuser1` accuracy shots,
   `iuser2` trigger latch, `iuser3` scope resume, `iuser4` RPM, `fuser1` accuracy, `fuser2` / `fuser3` kick, `fuser4` accuracy age,
   `m_fInZoom` reload queued, `m_iWeaponState` packed mode / latch / burst / drawn bit 6. `entity_state_player_t` has no `iuser*` field.
8. **Per-weapon placement data** already lives in `content/tactical-force/data/weapons/<class>.json` (`backWeapon`, `ground` rows: origin and
   angles, hand-tuned with `tf_dev_*` commands and screenshots). The same pattern fits a mount correction row.

## 3. Goal (as understood)

A player can build **variants** of a gun in the loadout screen: named copies of the gun with attachments. Today the only attachment slot is
**Scope** and the only scope is the **ACOG**, offered on the MP5, MP7, TMP, Galil, M4A1 and SG 552. A weapon card's action becomes **Variants**,
which opens the weapon's page: the built-in **Default** card (the plain gun) and the player's variants, each with **Equip** (puts that gun, with
that variant's attachments, into the selected loadout), and **Create** (slot column: Scope; scope list: ACOG; a name field; Create saves it).
The server receives the attachments as part of the loadout, checks them (only those six guns, only known attachments), and gives the gun with
its ACOG; **the ACOG is drawn on the gun everywhere the gun is drawn**: the first-person v_ model, the p_ model in the player's hands, on his
back, lying on the floor, in the kill cam and for spectators.

## 4. Reading of the request

- **"Equip button in each weapon card"** = the click on a catalogue card (fact 1). It becomes a **Variants** button on every gun card
  (Primary and Secondary guns); the card click opens the same page (V1, V2).
- **"variant"** = a named set of attachments for one weapon class (V3: stored once per weapon in the player's file, usable in every profile and
  loadout). "Default" = the gun with no attachment; it always exists and cannot be renamed or deleted.
- **"submit it to the server"** = the variant is saved in the player's file at once (like every loadout edit), and the **server learns its
  attachments through the loadout wire** when the player joins, re-sends his loadout (B / Use now) or changes profile (P15da). The server keeps no
  variant list and never sees a variant name (same privacy as P15da L11). (V4)
- **"attached in the v_ and p_ model"** = the ACOG model is drawn on the gun's `scope_mount` bone at run time (no per-weapon copy of the gun
  model), read as the asset author intended (fact 4). (V5)

## 5. Architecture

### 5.1 Module map (new and changed)

| Module | DLLs | Role |
|---|---|---|
| `game_shared/weapons/tf_weapon_attach.{h,cpp}` **new** | server, client, menu | Pure tables: attachment slots (`Scope`), items (`acog`), which weapon class takes which item, the wire code, display names, cost, model paths, zoom row. The **only** list: the menu, the wire, the server, the renderer and the self-tests read it. |
| `game_shared/tf_loadout_choice.{h,cpp}` changed | server, client, menu | Wire **v6** (attachments field), `Loadout::attach[2]`, `Reject::BadAttachment`, `Malformed::Attachments`, cost includes attachments. |
| `game_shared/tf_loadout_profile.{h,cpp}` changed | client, menu | The variant store (per weapon class), the slot's variant reference, CRUD, `WireForLoadout` resolves variants. File format stays 1 (additive keys, the P15cu.7 precedent). |
| `menu/tf_loadout_menu.{h,cpp}` changed, `menu/tf_variants_menu.{h,cpp}` **new** | menu | The Variants button, the Variants page, the Create page. |
| `server/tf_loadout_server.cpp` changed | server | `Equip` gives each gun its attachment; logs; Gun game / bots plain. |
| `server/weapons.cpp`, `game_shared/weapon_context.{h,cpp}` changed | server, client | Per-instance `m_tfScope` (attachment code), saved / restored, kept through drop and pick-up, networked to the owner for prediction. |
| `server/client.cpp`, `game_dir/delta.lst` changed | server | Player state: hand and back scope codes; floor tag: scope bits. |
| `client/tf_attach_draw.{h,cpp}` **new**, `client/render/gl_studio_draw.cpp` changed | client | Draws the attachment model merged on the weapon's `scope_mount` bone for the view model, the in-hand p_, the back, the floor, kill cam puppets. |
| `client/tf_weapon_data.cpp`, `game_shared/tf_weapon_data_parse.cpp` changed | client | The `mounts.scope` correction row per weapon file. |
| `game_shared/weapons/tf_scope.{h,cpp}`, `tf_scoped_weapon` changed (only if V9 = zoom) | server, client | A zoom row keyed by attachment, used by any gun that carries it. |

### 5.2 Data: the attachment table (`tf_weapon_attach`, pure)

```cpp
namespace tf_weapon_attach
{
enum class SlotKind : unsigned char { Scope = 0 };          // V6: only Scope now; Muzzle, Grip ... appended later (never reordered)
constexpr int kSlotKinds = 1;
const char *SlotLabel( SlotKind s );                        // "Scope"

enum class ItemId : unsigned char { None = 0, Acog = 1 };   // 0 = nothing mounted; the value is the network code (2 bits today)
struct Item
{
	ItemId id; SlotKind slot;
	char wireCode;               // 'a' (the wire v6 character; '0' = none)
	const char *token;           // "acog" (profile file, logs)
	const char *displayName;     // "ACOG"
	int cost;                    // V11: named by the human (recommended 1)
	const char *viewModel;       // TF_WEAPON_MODEL( "acog", "v" ) = "models/weapons/acog/v_acog.mdl" (V13)
	const char *playerModel;     // "models/weapons/acog/p_acog.mdl"
	const char *mountBone;       // "scope_mount"
	float weightKg;              // V10: 0 recommended
};
int ItemCount( void ); const Item &ItemAt( int i );
const Item *FindItem( ItemId id ); const Item *FindItemByCode( char c ); const Item *FindItemByToken( const char *t );

// which weapon class takes which item (exactly the six rows today: mp5navy, mp7, tmp, galil, m4a1, sg552 x Acog)
bool Supports( const char *classname, ItemId item );
int SlotsFor( const char *classname, SlotKind out[kSlotKinds] );   // the slot column of the Create page; 0 = "no attachments yet"
bool SupportsById( int weaponId, ItemId item );                     // the server and the renderer (registry id)
}
```

The table is pinned by `TestAttachTable` (exactly these six classes take the ACOG, nothing else; every item's models and bone named; wire codes
unique and not '0').

### 5.3 Wire v6 (`tf_loadout_choice`)

- **v6 = the v5 fields + one attachment field: 11 fields.** `6,<primary>,<secondary>,<melee>,<explosive>,<flash>,<armor>,<expCount>,<flashCount>,<packs>,<attach>`.
  `<packs>` is the v5 12-character field, **always present in v6** (`000000000000` when no pack is bought). `<attach>` is exactly **2
  characters**: the scope code of the Primary, then of the Secondary (`0` none, `a` ACOG). Example: `6,m4a1,tmp,knife,,,kevlar,,,000000000000,aa`.
- `BuildWire` writes v6 **only when an attachment is set**; otherwise v3 / v5 exactly as today (byte-identical: an old server, the P15da tag,
  every existing wire test unchanged). `kWireVersion` 5 -> 6, `WireFieldCount( 6 ) = 11`, `kMaxWireLength` stays 79 (fact 3; a test pins the
  longest v6 wire <= 79).
- `Loadout` gains `ItemId attach[2]` (index 0 Primary, 1 Secondary; `None` for every v1-v5 wire).
- **Validation** (the one rule, `Validate`): the attachment field not 2 characters of `0` / a known code -> `Malformed::Attachments`; a code on an
  empty slot, or an item the slot's gun does not take (`Supports`) -> a reject `Reject::BadAttachment` on that slot (the token sanitised as
  today); order unchanged (malformed, reject, over budget). `LoadoutCost` adds each mounted item's cost (V11). A rejected attachment follows
  today's P15bv.5 path (connect refused, `EnforceValid` kick): only a hand-made wire can carry one.
- **Old clients:** they never send v6 and keep playing (`tf_version.h` unchanged). **A new client with an ACOG on an old server** is refused at
  connect (the v5 packs precedent, P15cu.7). (V15)
- P15da: the registered set compares wires byte for byte, so a variant change made before joining is simply part of the profile; a profile
  cannot be edited in a game (read-only screen), so no new path around the lock.

### 5.4 Data: variants in the profile file (`tf_loadout_profile`)

```json
{
  "format": 1,
  "selectedProfile": "Main",
  "variants": {
    "weapon_m4a1": [ { "name": "Long range", "scope": "acog" } ],
    "weapon_tmp":  [ { "name": "TMP ACOG",   "scope": "acog" } ]
  },
  "profiles": [ { "name": "Main", "selectedLoadout": 1, "loadouts": [
      { "primary": "weapon_m4a1", "primaryVariant": "Long range", "secondary": "weapon_tmp", "secondaryVariant": "TMP ACOG", "...": "..." } ] } ]
}
```

- **Store:** `struct Variant { std::string name; ItemId scope; }`; `Store::variants` = map weapon class -> vector (V3: one list per weapon shared by
  all profiles). `Loadout::variant[2]` (Primary, Secondary; `""` = Default).
- **Names (V7):** 1-24 characters, the profile-name character rule (printable Latin, no leading or trailing space: the existing `CheckName`
  rules), unique per weapon (case-insensitive), `Default` reserved. **At most 10 variants per weapon** (V8).
- **Operations (pure):** `CreateVariant( Store&, classname, name, ItemId scope )` -> `VariantCheck { Ok, Empty, TooLong, BadChar, Duplicate,
  Reserved, TooMany, NotSupported, NoAttachment }` (a variant with no attachment is refused: it would be Default); `EquipVariant( Store&, loadout,
  classname, variantName, &costAfter )` = today's `TryPlace` plus the variant (Default = `""`; refused over budget, the ACOG cost included);
  `RenameVariant`, `DeleteVariant` (V12; a loadout that used a deleted variant falls back to Default, counted in the save report).
- **Reading:** unknown keys are kept out (as today); a variant with an unknown scope token or on a weapon that no longer takes it is dropped and
  counted (`LoadReport::droppedVariants`); a slot naming a missing variant reads as Default (`LoadReport::variantFallbacks`); the caller saves at
  once, as for the P15cu.7 conversion. **Format stays 1** (additive keys; an older build ignores them and drops them only if it saves).
- `WireForLoadout` / `WireForSelected` resolve each slot's variant to its `ItemId` and call `BuildWire`. `LoadoutCost` includes the variant.

### 5.5 Menu (`menu/tf_loadout_menu`, new `menu/tf_variants_menu`)

- **Catalogue card (pre-join only):** every **gun** card (Primary and Secondary rows of the catalogue: guns, shotguns, the TMP, the Serbu;
  **not** the ballistic shield, knife, grenades, armour, pack cards, which keep today's click-to-place) shows a **Variants** button at its bottom
  right; a click on the card body opens the same page (V1, V2). Its mark line keeps "Loadout 1, 3" and adds the variant in use when not Default
  ("Loadout 1 (Long range)").
- **Variants page** (`CTFVariantsMenu`, a full page pushed over the loadout screen, same 1024-wide layout and colour set, Back returns): title
  "<weapon> variants"; cards: **Default** first (the plain gun, its points), then the player's variants in creation order (name and the points with
  the attachment; **no attachment text such as "Scope: ACOG" on the card or the loadout row: the variant name says it**, human 2027-01-02); each card has **Equip** (puts that gun with that variant into the selected loadout of the selected profile,
  refused over budget with today's status line "Loadout over 10 points (12)"; the card in the selected loadout is highlighted as cards are
  today) and, for a player variant, **Rename** and **Delete** (V12). **Create** at the top right; greyed with "This weapon takes no attachments
  yet" for a gun with no slot (every gun but the six), and "10 variants at most" at the cap. No profile -> "Create a profile first" (today's text).
- **Create page** (a panel of the same page): left column = **attachment slots** of the weapon (`SlotsFor`: one row, **Scope**, showing the
  chosen item or "None"); clicking Scope shows the **scope list** (ACOG, with its points; "None" to clear); a **Name** field (`CMenuField`, 24
  characters, the profile-name field's filter); **Create** (enabled when a name is typed and at least one attachment is chosen) and **Cancel**.
  Create validates with `CreateVariant`, saves the file (the variant is "submitted": it reaches the server with the loadout, section 4), returns to
  the Variants page with the new card focused, status "Variant created". It does **not** equip the new variant (V14: one more click on its Equip).
- **Loadout rows:** the Primary / Secondary row shows "M4A1 (Long range) - 2 spare magazines ..." (the variant name in brackets; the name is only
  ever shown on the player's own screen). Remove clears the slot and its variant.
- **In a game** (read-only screen): no cards, so no Variants page; the rows show the variant names; P15da's Change preview shows them too.
- **Hand-test hooks (test build):** `tf_dev_menu_variants <class>`, `tf_dev_menu_variant_create <class> <name> <scope>`,
  `tf_dev_menu_variant_equip <class> <name|default>` drive the screen without a mouse for evidence (the P15aq.2 pattern), logging `TFMENU variants ...`.

### 5.6 Server: the weapon instance carries its attachment

- `CBasePlayerWeapon` (server) / the shared context gains `ItemId m_tfScope` (default None): set by `tf_loadout_server::Equip` right after the
  gun is given (`SetScope( item )`, refused with a log when `SupportsById` says no), **saved and restored** (single-player saves: a field in the
  weapon's save table), **kept through drop and pick-up** (the instance moves into the weaponbox and back, like the P15x RPM) (V16).
- The weapon model paths do not change: `pev->viewmodel` / `weaponmodel` stay the gun's v_ / p_ models.
- **Who gets an ACOG:** only from the loadout wire (humans, SP and MP alike), and whoever picks up such a gun. **Never:** bots (their default
  loadout; V17), the Gun game roll (the plain gun, V18), `armoury_entity` items and map-placed weapons, the VIP kit. `give` and `tf_test_give`
  give a plain gun; the test build adds `tf_test_give weapon_m4a1 acog`.
- Bans are unchanged (an ACOG changes no weapon class: an ACOG M4A1 is still a rifle for the hostage Rebel ban and is not a sniper for the Ghost
  Special Force sniper ban). The sustained-accuracy, chamber, rate-of-fire, magazine and pack rules are untouched.
- Chat notes (P15co.4): teammates read "<name> changed loadout: M4A1 + ACOG, TMP" (the attachment, never the variant name) (V19).
- Logs: `TFLOADOUT equip ... attach=primary:acog,secondary:none`; `TFATTACH set player= weapon= item= why=loadout|pickup|test`;
  `TFATTACH refuse weapon= item= why=not-supported`.

### 5.7 Models and drawing (the ACOG on the v_ and p_)

**Recommended: a runtime mount (option A).** Compared with pre-built variant models (option B):

| | A: runtime mount (recommended) | B: pre-built `v_m4a1_acog.mdl` / `p_..._acog.mdl` per weapon |
|---|---|---|
| Models to build | the ACOG once (v_ and p_), plus a `scope_mount` bone in 3 models (p_mp-7, v_galil, p_galil) | 12 new models (6 weapons x v_ / p_), rebuilt every time a gun model changes |
| Future attachments | one model per item, any combination | one model per combination (scope x muzzle x grip ...) |
| Renderer work | one bone-merge draw hooked in 4 places | none |
| Networking | 2-bit codes in 3 carriers (hand, back, floor) | the model index, already networked (back weapon index too) |
| Fit tuning | one correction row per weapon (v and p) in its JSON | baked in the build scripts |
| Fits the asset | yes: built for it (`scope_mount` bone, "draw it on the attachment") | needs the ACOG SMD merged into each gun's QC |

- **Assets (task 96):** `scripts\import-dev-assets.bat` gets rows that install `build_acog\acog.mdl` as `models/weapons/acog/v_acog.mdl` and
  `p_acog.mdl` as `models/weapons/acog/p_acog.mdl` (the `models/weapons/<code>/{v,p}_<code>.mdl` convention; the hand-copied
  `models/weapons/attachments/` folder is removed by the same import) (V13). The three missing `scope_mount` bones are added in the skins folder
  builds (`build_mp7` gets its p_ QC, `build_galil` its v_ and p_ QCs: a `scope_mount` bone parented to the gun bone at the rail top, `$attachment`
  added **after** the existing ones so no attachment index moves), recompiled with pxstudiomdl and installed by the existing `call :skin` rows.
  Nothing third-party is committed. The Galil keeps its P15bu.1 view-model block.
- **Drawing (`client/tf_attach_draw`):** one function draws an item model merged on a parent: it sets the item's single bone to the parent's
  `scope_mount` bone matrix (found by bone name, cached per model; the PrimeXT `StudioMergeBones` already merges by name, and the ACOG's only bone
  is named `scope_mount`) times the weapon's correction row, then draws it with the parent's lighting and render mode (a ghost's faded gun fades
  its ACOG too). Called from `gl_studio_draw.cpp`: (1) after the **view model** (the local player's and the first-person spectator's: the same
  projection, FOV and near plane as the v_, so the P15bu.1 fov 74 of the Galil and M4A1 applies to the ACOG automatically); (2) after the
  **in-hand p_** merge of a player (`weaponmodel`, `m_pwpnbones`); (3) after the **back weapon** entity; (4) after a **floor item** (ground
  row applied first); (5) the **kill cam** puppets (they reuse the player draw, with the recorded codes). A model without the bone draws no ACOG and
  logs once (`TFATTACH nobone model=`).
- **Which code to draw (network):**
  - hand and back (other players, spectators, kill cam): **a new `entity_state_player_t` field `iuser4` (4 bits: bits 0-1 the in-hand weapon's
    scope code, bits 2-3 the back weapon's)**, filled in `AddToFullPack`. A new field is preferred over widening `playerclass`, whose 8-bit width
    is pinned by `tf_weapon_anim_selftest` (the developer confirms the server never sets a player's `iuser4`).
  - the owner's view model and prediction: `m_iWeaponState` bits 8-9 (above the drawn bit 6; the developer checks the delta width of
    `m_iWeaponState` in `weapon_data_t` and widens it by the new bits only) through `WriteNetExtra` / the predicting context.
  - floor items: `tf_ground_weapon::MakeTag( id, scope )` bits 6-7 of `iuser2` (`kTagBit` and the id unchanged; an armoury item sends 0).
  - the kill cam record: the recorded player frame gains the 4 bits; its recorded floor items the tag as sent.
- **Fit (by screenshot, the visual-tuning rule):** `content/tactical-force/data/weapons/<class>.json` of the six weapons gains
  `"mounts": { "scope": { "view": { "origin": [..], "angles": [..] }, "player": { "origin": [..], "angles": [..] } } }` (in the `scope_mount` bone
  frame; zero = exactly on the bone). Tuned with the test-build `tf_dev_attach_id <weaponId>`, `tf_dev_attach_ofs`, `tf_dev_attach_ang`,
  `tf_dev_attach_print save` (the `tf_dev_groundweapon_*` pattern) and judged on screenshots: first person idle and during draw / reload; third
  person right side and behind-right standing; on the back; on the floor (standing view and close side view). A clash with a gun's own iron sights
  or carry handle is judged there (V20).

### 5.8 Gameplay of the ACOG (V9; recommended: a one-level zoom like the AUG A3)

- **Recommended:** the right button toggles **one zoom level, FOV 55** (the AUG A3's value, itself an ACOG-style optic), with the AUG A3's
  overlay (reticle sprite, blur when moving, hidden view model and crosshair while zoomed, its zoom sound), the weapon's **own accuracy tiers**
  (`zoomSelectsTier false`, no accuracy change), the zoom kept through shots, dropped by a reload start and a holster, and **the same zoomed speed
  penalty as the AUG A3** if the AUG has one (no new speed number). Implemented by letting `tf_scope` hold a row keyed by attachment
  (`GetScopeFor( weaponId, ItemId )`: the weapon's own row first, else the attachment's) and moving the zoom logic of `CScopedWeaponContext` into a
  helper the six guns call from `SecondaryAttack` when `m_tfScope` has a row. Bots never use the ACOG zoom (V17).
- **Alternatives:** cosmetic only (no zoom: task 97 dropped); or a real-lens view (needs an aim pose per v_ model: out of scope).

### 5.9 Single-player, multiplayer and the other game plays

- **SP and MP alike** (the parity rule): the loadout, the wire, `Equip`, the weapon instance, drop and pick-up and the drawing are shared code;
  SP saves carry `m_tfScope`. Evidence covers both, including the non-trivial cases: dropping the ACOG primary while the ACOG TMP is carried, and
  picking up another player's ACOG gun.
- **Gun game:** the rolled gun is always plain; the player's variants are not used (the loadout is not used, G-rules). **Bots:** never built with
  an ACOG; a bot that picks one up carries and shows it. **fy_ / aim_:** melee only, so no gun and no ACOG. **Kill cam and spectators:** drawn as
  above. **Weather / ghost fade:** the ACOG follows the gun's render mode.

## 6. Proposed task split (dependency order)

| # | Id | Title | Depends on | Repos | Notes |
|---|---|---|---|---|---|
| 93 | P15db.1 | The attachment table, wire v6 and the server check | P15da (90-92) merged | PrimeXT | `tf_weapon_attach`, `tf_loadout_choice` v6, `Validate`, cost, `Equip` sets `m_tfScope`, save / restore, drop and pick-up keep it, Gun game / bots / armoury plain, logs, `tf_test_give ... acog`. **BLOCKED on V-TEST** (existing checks change, see below). |
| 94 | P15db.2 | Variants in the player's profile file | 93 | PrimeXT | `tf_loadout_profile`: store, CRUD, names, cap, reading and fallback, `WireForLoadout`, cost. Pure; self-tests only. |
| 95 | P15db.3 | The Variants and Create pages | 94 | PrimeXT | Menu: Variants button on gun cards, Variants page (Default + Equip, Create, Rename, Delete), Create page (slot column, scope list, name field), rows show the variant; dev hooks; screenshots. |
| 96 | P15db.4 | The ACOG on the v_ and p_ models | 93 | PrimeXT, hl (import rows), skins folder (not committed) | Import rows, the 3 missing `scope_mount` bones, `tf_attach_draw` in the 5 places, the 3 network carriers, the `mounts.scope` rows of the 6 JSON files tuned by screenshot. |
| 97 | P15db.5 | The ACOG zoom | 93, 96 | PrimeXT | Only if V9 keeps the zoom: `tf_scope` row by attachment, the zoom helper, prediction, overlay, bots never zoom. |
| 98 | P15db.6 | Acceptance and documents | 93-97 | PrimeXT, hl | SP and MP evidence (menus, v_ / p_ / back / floor / kill cam / spectator screenshots for all six weapons, a listen server with a second client seeing the ACOG, an old-wire client, Gun game plain gun, pick-up), one real-build smoke, `CLAUDE.md` + the three agent wiring blocks ("New weapon -> attachment row" rule), `TACTICAL_FORCE.md`. |

95 and 96 can run in parallel after 93 / 94 (different files).

### Existing tests that must change (approval gate)

- `client/tf_loadout_selftest.cpp` line 162 (`ParseWire( "6,ak47,,,,,,,,," )` expected malformed), line 840 ("version 6 and 0 are Version"),
  line 863 and line 1429 (`WireFieldCount( 6 ) == 0`, `kWireVersion == 5`): version 6 becomes the attachment wire. They would be changed to
  pin `WireFieldCount( 6 ) == 11`, `kWireVersion == 6`, and version **7** as the first unknown version. **Task 93 is BLOCKED until the human
  confirms this change (V-TEST).**
- Not changed by the recommended design: `tf_weapon_anim_selftest` (the `playerclass` 8 bits stay; the new `iuser4` field is added instead).

## 7. Tests to define (summary; each task design gives the exact functions)

- **`client/tf_weapon_attach_selftest.cpp` (new):** `TestAttachTable` (exactly the six classes x ACOG; Default/None; codes unique), `TestAttachSupport`
  (every catalogue gun: `Supports` agrees with the table; the shield, knife, grenades, armour never), `TestAttachNetCodes` (hand / back / floor /
  weapon-state packing round trips for every id 0..63 x every code; the floor tag keeps `kTagBit` and the id), `TestAttachDeltaFields`
  (`delta.lst` sends `iuser4` of the player with 4 bits, `m_iWeaponState` wide enough), `TestAttachModelsInstalled` (the v_ and p_ ACOG models
  exist, have the `scope_mount` bone; each of the six installed v_ and p_ models has a `scope_mount` bone), `TestAttachMountRows` (the six JSON
  files have a `mounts.scope` row; no other weapon has one), and, if V9 keeps the zoom, `TestAttachScopeRow` (`IsValidRow`, FOV 55).
- **`client/tf_loadout_selftest.cpp` (extended):** v6 parse / build round trip; v3 / v5 still byte-identical with no attachment; `Malformed::Attachments`
  (length 1 and 3, unknown character); `BadAttachment` (ACOG on an AK-47, on an empty Primary, on the Serbu); cost with the ACOG; the longest
  v6 wire <= `kMaxWireLength`; the P15da `SameSet` sees an ACOG change as a different set.
- **`client/tf_loadout_profile_selftest` (extended, pure JSON):** create / rename / delete with every `VariantCheck` branch, the 10 cap, the
  `Default` reserve, case-insensitive duplicates, equip over budget, reading a missing variant -> Default, an unknown scope dropped, a round trip
  through `ToJson` / `ParseJson`, an old file without `variants` unchanged.
- **Server self-test / `tf_test_attach` stages (test build):** `equip` (a scratch profile with an ACOG M4A1 and TMP: the instances carry it),
  `drop` (drop and pick up by a second client: kept), `save` (SP save and load: kept), `gungame` (rolled gun plain), `bot` (a bot picks an ACOG
  gun up), `refuse` (a hand-made wire with an ACOG AK-47 is refused at connect).
- **Evidence:** screenshots of the three pages; the six guns with the ACOG in first person (idle, reload), third person (right side,
  behind-right), on the back (five Primaries), on the floor; the kill cam; a first-person spectator; the zoom overlay (if V9); SP and MP.
  `TF_LOADOUT_DIR` set to a scratch folder for every run.

## 8. Open questions for the human (recommended default in bold)

- **V1. The "Equip button" of a card.** Today a card has no Equip button: a click on it places the weapon. **Every gun card gets a Variants
  button and a click on the card also opens the Variants page; placing a gun is done only with Equip on that page.** *Alternative:* the card click
  still places the Default gun and only the Variants button opens the page.
- **V2. Which cards get Variants?** **Every Primary and Secondary gun card (a gun with no attachment slot shows only Default + Equip, Create
  greyed "This weapon takes no attachments yet").** The ballistic shield, knife, grenades, armour and pack cards keep today's click.
  *Alternative:* only the six ACOG guns get Variants; the others keep the click.
- **V3. Where do variants live?** **One list per weapon in the player's file, shared by all his profiles and loadouts.** *Alternative:* per
  profile.
- **V4. "Submit to the server".** **The variant is saved in the player's file at once and reaches the server as part of the loadout (when he
  joins, presses Use now, or changes profile with P15da); the server stores no variants and never sees a variant name.** *Alternative:* the
  server keeps a per-player variant list (no gameplay use today).
- **V5. How is the ACOG put on the guns?** **At run time on each gun's `scope_mount` bone (one ACOG model, a fit row per weapon; three models
  get the missing bone: p_ MP7, v_ and p_ Galil).** *Alternative:* 12 pre-built gun models with the ACOG baked in.
- **V6. Slots.** **Only Scope now; the Create page lists the slots from a table so Muzzle, Grip ... can be added later.** (No question unless the
  human wants a slot now.)
- **V7. Variant names.** **1-24 characters, the same characters as profile names, unique per weapon (any letter case), "Default" reserved.**
- **V8. How many variants?** **At most 10 per weapon.**
- **V9. Does the ACOG change gameplay?** **Yes: the right button toggles one zoom level, FOV 55, with the AUG A3's scope overlay, blur, sound and
  zoomed speed penalty; no accuracy change; bots never zoom.** *Alternatives:* cosmetic only; another FOV (a real 4x ACOG is about FOV 25).
- **V10. ACOG weight.** **None (no speed change when carried).** *Alternative:* its real weight, about 0.45 kg, through the weight penalty.
- **V11. ACOG point cost** (CLAUDE.md: costs are named by the human). **1 point.** *Alternative:* free (0).
- **V12. Rename and Delete a variant.** **Yes, both, on the variant's card (Default has neither; a loadout using a deleted variant falls back to
  Default).** *Alternative:* Create only (no edits).
- **V13. ACOG install path.** **`models/weapons/acog/{v,p}_acog.mdl` (code `acog`, the weapon-asset convention) through
  `import-dev-assets.bat`; the hand-copied `models/weapons/attachments/` folder is removed.**
- **V14. After Create.** **Back on the Variants page with the new variant focused, not equipped (one click on its Equip).** *Alternative:*
  Create also equips it.
- **V15. A new client with an ACOG on an old server.** **Refused at connect (as the v5 ammo-pack wire was); `tf_version.h` unchanged.**
- **V16. A dropped ACOG gun.** **Keeps its ACOG: whoever picks it up (human or bot, either team) gets it and it shows on the floor.**
- **V17. Bots.** **Bots never get an ACOG from their loadout and never zoom with one; a bot that picks one up shows it.**
- **V18. Gun game.** **The rolled gun is always plain (the player's variants are not used).**
- **V19. Teammates' chat note.** **"M4A1 + ACOG" (the attachment, never the variant name).**
- **V20. Iron sights under the ACOG.** **Keep each gun's iron sights as they are and fit the ACOG above them by screenshot; only if a sight
  visibly pokes through, hide it in that gun's model (a bodygroup, a separate small task).**
- **V-TEST.** **Approve changing the four wire checks in `tf_loadout_selftest.cpp` (lines 162, 840, 863, 1429) that pin version 6 as unknown:
  version 6 becomes the attachment wire and version 7 the first unknown one.**

"Approved" accepts every default. On approval the product owner adds section P15db (F74-F79) to `features.md` and the task folders 93-98; the
architect then writes each task's `architecture-design.md` from sections 5-7.

## 9. Human's answers (2027-01-02)

The UI design (three screens, artifact "Weapon variants UI proposal") was approved by the human 2027-01-02, with no attachment text on a
variant card or loadout row (section 5.5).

| # | Answer |
|---|---|
| V1, V2, V12, V14 | Approved as proposed. |
| V3 | Variants are shared by all profiles (one list per weapon). |
| V4 | Approved (saved locally, attachments reach the server in the loadout). **But see V19: the variant name must now reach the server too.** |
| V5, V6, V7, V8, V13, V15, V16, V20, V-TEST | Approved as proposed. |
| V9 | The ACOG scope behaves **exactly like the AUG A3's scope** (same zoom, overlay, sound, zoomed speed penalty and accuracy rule). |
| V10 | The ACOG weighs **0.45 kg** (it changes the move speed like other weight). |
| V11 | Attachments cost **no loadout points** for now. A separate attachment point budget will come later (not in P15db). |
| V17 | **Bots can carry ACOG variants:** the game builds some weapon variants automatically, saves them for later use, and gives bots a random one beside the Default version. |
| V18 | **Gun game can roll a variant:** like V17, the game builds random variants per weapon at map load and cleans them up at map change. |
| V19 | The teammates' loadout note **uses the variant name**. |

Follow-ups for the product owner / architect:
- V19 reverses V4's "the server never sees the variant name": the name (up to 24 characters) must reach the server, and the 79-character
  loadout wire cannot hold it with a full loadout; another carrier is needed (design decision for the architect).
- V17 says the bot variants are "saved for later use", V18 says the Gun game variants are built at map load and cleaned up at map change:
  confirm whether they are one mechanism (per map load) or two (bot variants persist across maps).
- V9 + V10: the AUG A3's zoomed speed penalty and the 0.45 kg weight both apply to the move speed; confirm they stack.

Resolved by the human 2027-01-02:
- V17 / V18: **one pool per map load**: at map load the game builds random variants for each ACOG gun, bots and Gun game draw from it
  (beside the Default), and the pool is removed at map change.
- V9 + V10: **both apply**: the 0.45 kg weight always, and the AUG A3's zoomed speed penalty on top while zoomed.
- V19's name carrier stays an architect decision.
