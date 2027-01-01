# P15db: weapon variants and the ACOG scope (goal, product owner)

- **Status:** **APPROVED by the human 2027-01-02.** The questions V1-V20 and V-TEST of the architect's draft (`proposal.md` section 8) are
  answered in `proposal.md` section 9 (2027-01-02); the later answers override the proposed defaults. The three-screen UI design (artifact
  "Weapon variants UI proposal", described in `proposal.md` section 5.5) is approved. Product-owner readings **R1-R8** below follow from the
  answers and are listed for the human to confirm with the feature list; each has a default the tasks are written with.
- **Sprint folder:** `plans/2026-12-28_2027-01-01/`. Task id **P15db**; features **F74-F79**; task folders **93-98** (reserved; P15dc took
  F80-F82 and tasks 99-101).
- **Order:** **after P15da (tasks 90-92) is merged.** P15db touches the same loadout files (catalogue and wire, profile file, loadout screen,
  server equip) and its loadout flows through P15da's profile registration unchanged. Independent of P15dc except that both touch the Gun game
  roll (R6).

## Request (human, 2027-01-01, verbatim)

> "The acog.mdl could be found here: D:\big-projects\tactical-force\skins\build_acog.
> From now, replace the Equip button in each weapon card, rename it to Variants. Once clicked, the user will access another menu page of the
> weapon; there will be an existing card named Default. The Equip button could be found there. There will be a Create button there to create a
> variant. When the user clicks Create, there will be a column that lists the attachment slots the weapon supports. For now, we only support
> Scope. When the user clicks the Scope slot, there will be a list of scopes we support; for now, just Acog. There is a text field to let the
> user enter the variant name. The user can create the variant and submit it to the server.
> For now, these weapons will support the acog scope: MP-5, MP-7, TMP, Galil, M4A1, SG-552.
> Once a weapon is equipped with the acog, the acog will be attached in the v_ and p_ model."

## Goal

A player can build **variants** of a gun: named versions of the gun with attachments. The only attachment slot today is **Scope** and the only
scope is the **ACOG**, offered on six guns: MP5, MP7, TMP, Galil, M4A1, SG 552. On the loadout screen every gun card's action becomes
**Variants**, which opens the gun's page: the built-in **Default** (the plain gun) and the player's own variants, each with **Equip**; **Create**
opens a page with the attachment-slot column (Scope), the scope list (None, ACOG) and a name field. A gun given with an ACOG shows it on the
first-person (v_) and third-person (p_) model everywhere the gun is drawn, and the ACOG works like the AUG A3's scope. Bots and Gun game can also
get ACOG guns, from a pool of variants the game builds at every map load.

Why: the first step of a weapon-customisation system (more slots and attachments later) that lets a player shape a gun for his style and lets
other players see it.

## Decisions (final, 2027-01-02; V<n> = the proposal's question)

| # | Decision |
|---|---|
| V1 | Every gun card gets a **Variants** button; a click on the card also opens the Variants page; a gun is placed in a loadout only with **Equip** on that page. |
| V2 | Every Primary and Secondary **gun** card gets Variants (a gun with no attachment slot shows only Default + Equip, Create greyed "This weapon takes no attachments yet"); the ballistic shield, knife, grenades, armour and pack cards keep today's click. |
| V3 | **Variants are shared by all profiles**: one list per weapon in the player's file. |
| V4 | A variant is saved in the player's file at once and its attachments reach the server as part of the loadout (join, Use now, a P15da profile change). The server keeps no variant list. **Changed by V19:** the variant name reaches the server too. |
| V5 | The ACOG is drawn at run time on each gun's `scope_mount` bone (one ACOG model, a fit row per weapon); the three models missing the bone (p_ MP7, v_ and p_ Galil) get it. |
| V6 | Only the Scope slot now; the slot list comes from a table so more slots can be added later. |
| V7 | Variant names: 1-24 characters, the profile-name characters, unique per weapon (any letter case), "Default" reserved. |
| V8 | At most 10 variants per weapon. |
| V9 | **The ACOG scope behaves exactly like the AUG A3's scope** (the same zoom, overlay, sound, zoomed speed rule and accuracy rule). |
| V10 | **The ACOG weighs 0.45 kg** (it changes the move speed like other weight). |
| V11 | **Attachments cost no loadout points** for now; a separate attachment budget comes later (not in P15db). |
| V12 | A player variant can be renamed and deleted on its card (Default has neither); a loadout using a deleted variant falls back to Default. |
| V13 | ACOG models installed as `models/weapons/acog/{v,p}_acog.mdl` by `import-dev-assets.bat`; the hand-copied `models/weapons/attachments/` folder is removed. |
| V14 | After Create: back on the Variants page with the new variant focused, not equipped. |
| V15 | A new client with an ACOG loadout on an old server is refused at connect (the v5 packs precedent); `tf_version.h` unchanged. |
| V16 | A dropped ACOG gun keeps its ACOG: whoever picks it up (human or bot, either team) gets it, and it shows on the floor. |
| V17 + V18 | **One pool per map load:** at map load the game builds random variants for each ACOG gun; **bots and Gun game draw from it** (beside the Default); the pool is removed at map change. |
| V9 + V10 | **Both apply:** the 0.45 kg weight always, and the AUG A3's zoomed speed rule on top while zoomed. |
| V19 | **The teammates' loadout note uses the variant name.** The name must reach the server; the carrier is the architect's decision (the 79-character loadout wire cannot hold it with a full loadout). |
| V20 | Each gun keeps its iron sights; the ACOG is fitted above them by screenshot; only if a sight visibly pokes through is it hidden in that gun's model (a separate small task). |
| V-TEST | Approved: the four wire checks in `client/tf_loadout_selftest.cpp` that pin version 6 as unknown change: version 6 becomes the attachment wire, version 7 the first unknown one. |
| UI | Three screens approved: loadout screen (Variants button on gun cards), the gun's variants page (Default + Equip; player variants with Equip / Rename / Delete; + Create), the Create page (slot column Scope, scope list None / ACOG, a 24-character name field). **No attachment text (such as "Scope: ACOG") on a variant card or a loadout row**: the variant name says it. |

## Scope and assumptions

- **In:** the attachment table (slot Scope, item ACOG, six guns), the loadout carrying the attachments and the variant names to the server, the
  server check and the gun instance that keeps its ACOG (given, dropped, picked up, saved in single-player), the variants in the player's file,
  the Variants and Create pages, the ACOG drawn on v_ and p_ everywhere (hand, back, floor, kill cam, spectators), the AUG-like zoom, the 0.45 kg
  weight, the per-map variant pool for bots and Gun game, evidence and documents.
- **Out:** other slots and attachments; an attachment point budget (later); editing variants in a game (the loadout screen stays read-only in
  a game); a real-lens (picture-in-picture) scope; changes to `tf_version.h`; new guns.
- **Single-player and multiplayer alike** (the parity rule) for everything a human does: variants, Equip, the ACOG on the gun, the zoom, the
  weight, drop and pick-up, single-player save and load. Multiplayer only by nature: bots (SyPB bots are multiplayer only), Gun game, the
  teammates' note, other players and spectators seeing the ACOG.

## Product-owner readings for the human to confirm (defaults used in the tasks)

- **R1. The AUG A3 has no zoomed speed penalty today** (`TACTICAL_FORCE.md` speed table: "AUG A3 ... none (no zoom penalty)"), and its zoom
  does not change its shot cycle once its rate of fire is picked. So "the AUG A3's zoomed speed penalty on top" adds nothing today: an ACOG
  gun's speed is its own weight plus the ACOG's 0.45 kg (about 1.35 u/s slower), zoomed or not, and its shot cycle is unchanged by the zoom.
  If the AUG A3 ever gets a zoomed penalty, the ACOG follows it. *Default: as read.*
- **R2. The 0.45 kg counts like the gun's own weight**: it slows the player while that gun is in his hands (the weight rule reads the weapon in
  hand), not while the gun is on his back. *Default: as read.*
- **R3. The pool holds ACOG variants only.** With one slot and one scope, a "random variant" of a gun is the gun with the ACOG; the pool gives
  each of the six guns one ACOG variant per map load (more when more attachments exist). A pool variant's name is made by the game from its
  attachments ("ACOG"). *Default: as read.*
- **R4. The draw:** when a bot is given one of the six guns, or a Gun game roll gives one to a human or a bot, the game draws between the
  Default and the pool variants of that gun with equal chance (today 50 % plain, 50 % ACOG). A bot's default secondary (HK USP) takes no ACOG.
  *Default: as read.*
- **R5. Bots and the zoom:** a bot handles an ACOG gun's zoom exactly as it handles the AUG A3's scope today (the proposal's "bots never zoom"
  was part of V17, which the human replaced). *Default: as read.*
- **R6. Gun game with P15dc:** the variant is drawn for each player when he is given the gun (in Sequential too: the list names the gun, each
  player draws its variant); a respawn that gives back the same gun (P15dc) gives back the same variant. The centre line reads "New weapon:
  M4A1 (ACOG)" (the pool variant's name in brackets, as a loadout row shows a variant name). *Default: as read.*
- **R7. The teammates' note** reads "<name> changed loadout: M4A1 (Long range), TMP" (the variant name in brackets, the gun name alone for
  Default). Only teammates see it (enemies get nothing, as today); the name is shown as typed, within the 24-character rule. *Default: as read.*
- **R8. A picked-up gun keeps its ACOG but not the variant name** (the name belongs to the owner's loadout and is used only in his loadout
  note). *Default: as read.*

## Constraints

- The stack is decided; the engine is not edited. Third-party models (the ACOG, the recompiled guns) are never committed; they reach a dev
  install only through `scripts\import-dev-assets.bat`.
- A loadout with no attachment keeps today's wire byte for byte (an old server and every existing wire test unchanged).

## Open questions

None blocking: V1-V20 and V-TEST answered by the human 2027-01-02 (table above). R1-R8 are readings for the human to confirm; the tasks use
the defaults.
