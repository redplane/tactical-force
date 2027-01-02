# P15de: The 8x scope, and the AUG A3 and the Scout without built-in scopes

Sprint folder: `plans/2026-12-28_2027-01-01/` (this feature's goal lives in `scope-attachments-p15de/`; its task folder continues the numbering after `106. P15dd.4`).

Status: **4 of 4 open questions resolved (human 2027-01-02). APPROVED by the human 2027-01-02** (answers relayed by the coordinator; the human: "I care about the final result, so do the work"). Readings R1-R8 are the coordinator's defaults, recorded below; the human may object, none blocks.

## Requirement (human, 2027-01-02, verbatim)

> "tell designer to remove scope from models: aug-a3, scout. Take the scope from scout that named it as: 8x_scope. Update the game that by default, aug-a3 will not have scope, but player can equip the scope. For now, we will support 2 types of scope: acog and 8x. Acog will behave has the current while 8x will behave like scout's one"

## Goal

Every scope becomes an attachment. The AUG A3 and the Scout lose their built-in scopes (the designer has already removed them from the models) and become plain guns by default; a player who wants magnification builds a variant with one of two optics: the **ACOG** (exactly today's ACOG: the AUG A3's old one-level 55 degree zoom) or the new **8x** (the Scout's old scope taken off its model: the Scout's 40 degree zoom, reticle and click). The two optics are offered on every gun that can take a scope, so one rule covers the AWP, the AUG A3, the Scout and the seven ACOG guns. The AR-10 and the Dragunov keep their built-in scopes.

## Decisions taken by the human (2027-01-02)

| # | Decision |
|---|---|
| D1 | The AUG A3 and the Scout have no built-in scope (the designer removed it from the v_ and p_ models); by default they cannot zoom; a player equips a scope through a variant. |
| D2 | Two scope types for now: the **ACOG** (behaves as today) and the **8x** (behaves like the Scout's scope). |
| D3 | The 8x model is the Scout's scope taken off its model, named `8x_scope` by the human. |
| Q1 | **All scope-capable guns can mount the 8x**: the 7 current ACOG guns (MP5, MP7, TMP, Galil, M4A1, SG 552, AWP) plus the AUG A3 and the Scout (9 guns). |
| Q2 | **The AUG A3 and the Scout join the ACOG guns** (9 in all). |
| Q3 | **The 8x on the AUG A3: the Scout's zoom, the AUG's firing**: the Scout's zoom level (FOV 40), reticle overlay and zoom sound, but the AUG keeps its own accuracy and stays zoomed while firing full-auto. |
| Q4 | **The scope weight moves to the attachment**: the bare Scout weighs 3.3 kg (today 3.6 with its scope), the AUG A3 stays 4.0 kg, the 8x weighs 0.3 kg, the ACOG 0.45 kg as today. A Scout with the 8x weighs what it does today. |

## Readings taken with their default (coordinator, 2027-01-02; the human may object, not blocking)

- **R1 "ACOG behaves as the current":** the ACOG zoom is exactly today's (the AUG A3 row: FOV 55, its overlay and sound). Since the AUG loses its own scope row, the ACOG row becomes the ACOG item's own scope row, not "like the AUG". The values stay byte-identical; the AUG A3's scope sprite and zoom sound stay as the ACOG's assets.
- **R2 "8x behaves like the Scout's"** (**corrected by the human 2027-01-02, task 108 P15de.2:** "I dont see awp behaves like scout. It kept zoom after a shot and pull the bolt": on the AWP and the Scout a zoomed shot drops the zoom and it returns after the bolt with **either** optic, the ACOG as well as the 8x; every other gun keeps the zoom while firing): the 8x item's row = today's Scout row (FOV 40, the Scout reticle `scope_scout`, the Scout zoom sound, view model hidden, blur). On the bolt-action rifles (Scout, AWP) it keeps the Scout's drop-and-resume after a shot. On every other gun there is no resume: the zoom stays on while firing (answer Q3 generalised).
- **R3 Accuracy:** a Scout with the 8x is exactly today's scoped Scout (tiers, settle). A bare Scout uses today's unscoped Scout tier. A Scout with the ACOG zoomed uses the scoped Scout tier (the tier follows the zoom, like the AWP). The AWP with the 8x uses the AWP's zoomed tier (85 %), like its ACOG. On every other gun either optic leaves accuracy exactly as the ACOG does today (the firing mode picks it; the AUG A3 keeps its CS AUG accuracy).
- **R4** A bare AUG A3 or Scout: the right button does nothing, and the hip crosshair shows (the P15dd.1 rule). The zoomed speed rule is 0.85 x with the walk floor (P15dd.2), for both optics.
- **R5** Existing saved loadouts with an AUG A3 or a Scout load bare (no scope), with no migration (the P15dd.3 R3 precedent). Both optics cost 0 loadout points.
- **R6 Bots and Gun game:** the variant draw picks Default / ACOG / 8x with equal chance on every gun that takes them. The per-map pool gets an 8x variant per supporting gun. The centre line reads for example "New weapon: AUG A3 (8x)". Bots: every zoom check uses `CanZoomNow()`, so a bare AUG A3 or Scout bot never waits for a zoom.
- **R7 Item naming:** item token `8x`, display name "8x", wire code `b` (2 bits per slot is enough). The models are installed at `models/weapons/8x_scope/v_8x_scope.mdl` and `p_8x_scope.mdl`. The human named it "8x_scope", so the underscore is kept unless a project rule forbids it (the developer checks and says so in the PR).
- **R8** The Scout's sniper-rifle rules (the as_ ban, the Ghost bans, the magazines and the other sniper rules) are unchanged: only its scope becomes an attachment.

## Scope

In:
- The AUG A3 and the Scout on the designer's new models (no scope drawn; `scope_mount` attachment 3 on the AUG A3, 6 on the Scout, v_ and p_), installed by `import-dev-assets.bat` (never committed).
- The new **8x** attachment: item row (slot Scope, token `8x`, wire code `b`, 0 points, 0.3 kg), its v_ / p_ models (`build_8x_scope\8x_scope.mdl` and `p_8x_scope.mdl` installed as `models/weapons/8x_scope/{v,p}_8x_scope.mdl`), its zoom (today's Scout row).
- The ACOG and the 8x offered on 9 guns (MP5, MP7, TMP, Galil, M4A1, SG 552, AWP, AUG A3, Scout); the Variants / Create page lists None, ACOG, 8x on each; wire v6, the server checks, drop / pick-up, single-player save / load, drawing (hand, back, floor, kill cam, spectators, in-eye, faded ghost), as for every P15db ACOG gun.
- Each optic fitted on each gun (a `mounts` row per gun and per optic in the gun's data file, with a scale where the optic must be resized, for example the 8x on the AUG A3), judged on first and third person screenshots.
- Accuracy, weight and speed by Q3, Q4, R3, R4. Bots and Gun game by R6.
- Side fix (small, same hl PR): `import-dev-assets.bat` no longer installs the addon's old HK USP models (the skins folder supplies both), so a partial run can no longer leave the old `v_hk-usp.mdl`.
- Documents: `TACTICAL_FORCE.md`, and the `CLAUDE.md` / agent wiring wording (P15dd.4 precedent).

Out:
- The AR-10 and Dragunov scopes (unchanged, built in).
- A second scope slot, a third optic, optics on pistols, shotguns or the other rifles (only the 9 guns named in Q1 / Q2).
- NPC weapons (single-player NPCs do not carry an AUG A3 or a Scout today).
- `tf_version.h` unchanged (a loadout with an optic is wire v6 as today; an old server refuses an 8x at connect by the P15db rule).

## Constraints that affect the stack

None: C++ game code in the PrimeXT fork, data files in hl, models from the designer's skins folder through the import script.

## Open questions

- [x] **Q1 Which guns can mount the 8x?** Answer (human 2027-01-02): **all scope-capable guns**: the 7 current ACOG guns (MP5, MP7, TMP, Galil, M4A1, SG 552, AWP) plus the AUG A3 and the Scout.
- [x] **Q2 Which guns can mount the ACOG?** Answer (human 2027-01-02): **the AUG A3 and the Scout join** the 7 current ACOG guns (9 in all).
- [x] **Q3 How does the 8x behave on the AUG A3 (automatic)?** Answer (human 2027-01-02): **Scout's zoom, AUG's firing**: the Scout's zoom level (FOV 40), reticle overlay and zoom sound, but the AUG keeps its own accuracy and stays zoomed while firing full-auto.
- [x] **Q4 Weight?** Answer (human 2027-01-02): **the scope weight moves to the attachment**: bare Scout 3.3 kg (today 3.6 with its scope), AUG A3 stays 4.0 kg, the 8x weighs 0.3 kg, the ACOG 0.45 kg as today. So a Scout with the 8x weighs what it does today.

No other question is open.

## Tasks (created 2027-01-02 after approval)

| # | Task | Depends on |
|---|---|---|
| 107 | P15de.1 The 8x scope, and the AUG A3 and the Scout without built-in scopes (models, attachment table, zoom, accuracy, weight, drawing and fit, bots, Gun game, the import script and its HK USP fix, documents, acceptance) | none (P15dd merged) |

| 108 | P15de.2 The bolt actions drop and resume the zoom with either optic (the human's follow-up) | 107 |

One task: the human asked for one PrimeXT PR and one hl PR; the work is one rule change (every scope is an attachment) touching the same files.

## Approval

- [x] The human approves this goal (2027-01-02, with the Q1-Q4 answers; relayed by the coordinator).
