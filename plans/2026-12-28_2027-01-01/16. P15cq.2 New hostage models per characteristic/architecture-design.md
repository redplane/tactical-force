# P15cq.2: New hostage models per characteristic: architecture design

- **Task:** `16. P15cq.2 New hostage models per characteristic`; feature: the human's item 6; decisions H66, H67, H69, H80.
- **Depends on:** none. Fork `tf/p15cq2-hostage-models`; hl `features/p15cq2-hostage-models` (the import rows are in `hl`).
- **Followed by:** P15cq.3, P15cq.5, P15cq.6 (they ask for the new roles), P15cq.8 (the kill cam poses them).

## Goal

Every hostage shows a model of its characteristic's pool (EP1 workers for cowards, CSO mechanic / salesman for brave and neutral) and plays
every state with the models' own sequences, crouching included; the CZ model is gone.

## Findings

- The four models (inspected read-only, `proposal.md` section 2): 67 identical sequence names, everything in sequence group 0, one skin,
  body parts `studio` (1) and `eyelids` (2). EP1: 34 bones, 2 sequence groups declared (group 1 `models\hostageA01.mdl`, used by no
  sequence; the `*01.mdl` files are 76-byte headers). CSO: 35 bones, 1 group; CSO C = A and D = B byte for byte.
- Sequence activities: `die_1..3` 36 (ACT_DIESIMPLE), `die_*_head` 66, `die_1_chest` 67, `die_*_gut` 68, limb flinches 73-76, `flinch_1..3` 26:
  the standard Half-Life death and flinch activities, so the NPC base's hit-group choice already finds them; `crouch_die_1..2` (93) and the
  other CZ activities (80-100) are not standard: they are found by name.
- `CNpcHostage::SequenceGroupsPresent` refuses a model when **any** declared group file is missing; with the EP1 stubs not imported this
  would refuse both coward models.
- `tf_hostage_rules::ModelFor( Trait )` returns `kFallbackModel` for every trait; `Precache` honours the mapper's `model` key when installed;
  `Spawn` keeps `skin` / `body` from the record (H6); the trait is drawn at every round start (`ResetRound` recreates the hostages).
- `SeqName( Seq, alternative )` lists the CZ names (`idle1`, `fear1`, `eye_wipe`, `cowering_in_corner`, `run1` ...); none exists in the new models.

## Design

| # | Decision |
|---|---|
| D2.1 | **Install paths** (`models/npc/hostage/`): `coward_a.mdl` (EP1 hostageA), `coward_c.mdl` (EP1 hostageC), `calm_a.mdl` (CSO hostageA, mechanic), `calm_b.mdl` (CSO hostageB, salesman). ("calm" = brave or neutral; the file names never say the trait to players beyond what the look shows.) The CZ `hostage.mdl` and `hostage01..08.mdl` rows are removed from `import-dev-assets.bat`; `kFallbackModel` is removed. |
| D2.2 | **Import rows** in `scripts\import-dev-assets.bat`: four `call :row` lines with the SHA-256 of the downloads (EP1 hostageA `f760c293...`, hostageC `3c3ef45a...`; CSO hostageA `b7e303aa...`, hostageB `371e769e...`; the developer writes the full 64-hex values from a fresh read-only hash), from two new optional variables: `TF_HOSTAGE_EP1_DIR` (default `%USERPROFILE%\Downloads\hostages_ep1_ca\hostages`) and `TF_HOSTAGE_CSO_DIR` (default `%USERPROFILE%\Downloads\cso_hostages_cz\models`), documented in the script header like `TF_HOSTAGE_SOUND_DIR`. A dev install that already holds the CZ files keeps them on disk (nothing deletes them) but no code loads them. |
| D2.3 | **One mapping function, now with a variant** (H14 kept): `int ModelVariants( Trait t )` (Coward 2, Neutral 2, Brave 2, else 0) and `const char *ModelFor( Trait t, int variant )` (variant clamped; never null for a valid trait). `PrecacheAll()` in the hostage precaches every path of every trait (four models). At each round start (`Spawn` of a re-created hostage) the variant is drawn with `RANDOM_LONG( 0, ModelVariants( trait ) - 1 )` and logged in the existing `TFHOSTAGE spawn` line (`model=...`; the line is a server log, never sent to clients). |
| D2.4 | **Mapper keys ignored** (H67): `model`, `skin` and `body` of a `hostage_entity` and of a cs_ `monster_scientist` turned hostage are no longer read (`Record::model/skin/body` kept for the record log only, or removed; the developer chooses the smaller change). `pev->skin = 0`, body group 0 = 0, the `eyelids` group = 0 (eyes open). `kScientistModel` and the H4 scientist branch are removed. |
| D2.5 | **Sequence groups:** `SequenceGroupsPresent` requires only the group files that a sequence actually uses (`seqdesc[i].seqgroup > 0`); the EP1 models then pass with no stub. If the engine turns out to open group 1 anyway (a `Host_Error` on load), the fallback is to import the two 76-byte stubs as `coward_a01.mdl` / `coward_c01.mdl` with two more rows; the developer reports which one was needed. |
| D2.6 | **Roles** (`tf_hostage_rules::Seq`, found by name, first present wins, numbered variants picked at random when a pose starts): see the table below. `SeqName( role, alternative )` returns the names of the role in order; a role with numbered variants lists all of them (the caller picks among those present). `SeqRoleName` gains the new role names. |
| D2.7 | **Non-looping poses:** the models flag idles, cower loops and crouch idles as play-once; `ApplyPose` re-picks a variant of the same role when `m_fSequenceFinished` (a new random variant for `Idle`, `IdleFollow`, `Scared`, `SneakIdle`; the same one for `CowerLoop`). `CowerInto` -> `CowerLoop` -> `CowerExit` run in order with the same N (1..3). |
| D2.8 | **Crouch with the leader** (H69): a following hostage whose leader's `FL_DUCKING` is set, and every hostage on a crouch link, calls `SetDucked( true )` (the 36 u hull, P15cm.3b) and plays `CrouchWalk` / `CrouchIdle`; it stands again when the leader stands and the standing hull fits. The P15cm.3 neutral pause and cover use `CrouchScared` / `CrouchWalkScared`. `TestFollowStep` keeps its distances (crouching changes the pose and hull, not the step). |
| D2.9 | **Death and pain by name:** `DeathRoleFor( int hitgroup, bool ducked )` (pure): ducked -> `DieCrouch`; head -> `DieHead`; chest -> `DieChest`; stomach -> `DieGut`; else `Die`. `FlinchRoleFor( int hitgroup )`: left / right arm / leg -> the limb flinch, else `Flinch`. The hostage sets its death sequence through the NPC base's death hook (`GetDeathActivity` / the sequence set at `TASK_DIE`; the developer uses the smallest override that leaves the shared corpse-settle code untouched) and its flinch in `TakeDamage`. The NPC death rule (body on the floor) is unchanged code and must be shown for every death role. |
| D2.10 | **Hull and size** stay `kHostageMins` / `kHostageMaxs`; the developer checks on screenshots that the new models stand inside it (feet on the floor, head under 72 u) and that the eye height used for the line-of-sight tests (`pev->view_ofs`) still sits at the head. |

| Role | Names | Used for |
|---|---|---|
| Idle | `idle_1` .. `idle_8` | held, calm |
| IdleFollow | `idle_following_1` .. `_5` | following, standing |
| Scared | `afraid_idle_scared_1` .. `_3` | a Rebel seen, a gun aimed (H10, H11) |
| ScaredFollow | `afraid_idle_following_1` .. `_3` | following during a gunfight; Lost, standing |
| Blinded | `afraid_idle_scared_2` | flashbang (no eye-wipe exists) |
| Walk / Run | `walk` / `run` | moving |
| WalkScared / RunScared | `afraid_walk` / `afraid_run_1` .. `_4` | flee, coward runs, going home |
| WalkBack | `walk_back` | the H32 back-away |
| CrouchIdle / CrouchWalk | `crouch_idle_1` / `crouch_walk` | crouch link, leader crouched |
| CrouchScared / CrouchWalkScared | `afraid_crouch_idle_1` .. `_2` / `afraid_crouch_walk` | neutral pause, waiting in cover, moving to it |
| CowerInto / CowerLoop / CowerExit | `cower_into_1..3` / `cower_loop_1..3` / `cower_exit_1..3` | coward hiding (H22) |
| SneakIdle / SneakWalk | `sneak_idle_1` .. `_3` / `sneak_walk` | brave / neutral moving to and holding cover (P15cq.5, .6) |
| Wave / Yes / No | `wave` / `yes` / `no` | yield (H8); call obeyed; call refused, locked, gunfight refusal |
| Flinch, FlinchLeftArm, FlinchRightArm, FlinchLeftLeg, FlinchRightLeg | `flinch_1..3`, `flinch_left_arm`, ... | pain |
| Die, DieHead, DieChest, DieGut, DieCrouch | `die_1..3`, `die_1_head` / `die_2_head`, `die_1_chest`, `die_1_gut` / `die_2_gut`, `crouch_die_1..2` | death |
| Jump / Fall | `jump` / `fall` | jump and drop links |

## Database / API changes

None / none.

## Environment variables

| Name | Purpose | Required | Default | Example | Read by | Validation |
|---|---|---|---|---|---|---|
| `TF_HOSTAGE_EP1_DIR` | folder of the EP1 coward models | optional | `%USERPROFILE%\Downloads\hostages_ep1_ca\hostages` | `D:\assets\hostages_ep1_ca\hostages` | `scripts\import-dev-assets.bat` | each row's SHA-256; a missing file is reported and skipped like every row |
| `TF_HOSTAGE_CSO_DIR` | folder of the CSO brave / neutral models | optional | `%USERPROFILE%\Downloads\cso_hostages_cz\models` | `D:\assets\cso_hostages_cz\models` | same | same |

## Tests to define

- `client/tf_hostage_selftest.cpp` **`TestHostageSequences`** (rewritten, approved H80): every role has names, no name repeated inside a role,
  out of range gives nothing; the design's first names (`idle_1`, `wave`, `afraid_idle_scared_1`, `cower_into_1`, `crouch_walk`,
  `afraid_run_1`, `die_1_head`, `crouch_die_1`).
- **`TestHostageModelComplete`** (rewritten): for each of the four installed models (SKIP when one is not installed): every role resolves to at
  least one present sequence; every sequence that uses a group > 0 has its group file (none expected). Fails on a missing role.
- **`TestHostageTrait`** (changed): `ModelVariants` 2 / 2 / 2 / 0; `ModelFor( Coward, 0 / 1 )` = the two coward paths, Neutral and Brave the two
  calm paths, out-of-range variant clamped, never null; no path contains the trait name `brave` / `neutral`.
- New **`TestDeathAndFlinchRoles`**: every hit group and the ducked flag map as D2.9.
- Server stage `tf_test_hostage models` on `cs_office`: spawns one hostage of each trait, logs model, the resolved index of every role
  (no `seq-missing`), and kills each standing and crouched, on flat floor, on stairs and at a ledge: the corpse-settle log shows the body on the
  floor; side screenshots of each.
- Visual evidence: screenshots of every trait following (stand, walk, run, crouch-walk), cowering, sneaking to cover, yielding (wave).
- **Existing tests that change (approved, H80):** `TestHostageSequences`, `TestHostageModelComplete`, `TestHostageTrait`; the import check of
  the CZ hostage rows (removed with the rows).

## Files to create / change

- `game_shared/tf_hostage_rules.h/.cpp` (roles, `ModelFor`, `ModelVariants`, `DeathRoleFor`, `FlinchRoleFor`; `kFallbackModel`,
  `kScientistModel`, `kSequenceGroupFiles` removed)
- `server/npc/npc_hostage.h/.cpp` (precache all, variant, keys ignored, groups used only, poses, crouch with the leader, death and flinch roles)
- `server/tf_hostage_server.cpp` (the scientist replacement uses the trait model; record keys), `server/tf_hostage_test.cpp` (stage)
- `client/tf_hostage_selftest.cpp`
- hl: `scripts/import-dev-assets.bat`; `game/primext/TACTICAL_FORCE.md` (the model paragraph)

## Contract

```cpp
namespace tf_hostage_rules {
enum class Seq : unsigned char { Idle = 0, IdleFollow, Scared, ScaredFollow, Blinded, Walk, Run, WalkScared, RunScared, WalkBack,
	CrouchIdle, CrouchWalk, CrouchScared, CrouchWalkScared, CowerInto, CowerLoop, CowerExit, SneakIdle, SneakWalk, Wave, Yes, No,
	Flinch, FlinchLeftArm, FlinchRightArm, FlinchLeftLeg, FlinchRightLeg, Die, DieHead, DieChest, DieGut, DieCrouch, Jump, Fall, Count };
const char *SeqName( Seq s, int alternative );
const char *SeqRoleName( Seq s );
int ModelVariants( Trait t );
const char *ModelFor( Trait t, int variant );
int ModelPathCount( void );		// 4: every path once (precache, import check)
const char *ModelPathAt( int i );
Seq DeathRoleFor( int hitgroup, bool ducked );
Seq FlinchRoleFor( int hitgroup );
}
```

## Done when

The rewritten self-tests pass with the four models installed, the stage shows every role resolved and every death on the floor, the
screenshots of every state are judged right by eye (and sent to the human), `import-dev-assets.bat` installs exactly the four models, x64
real and test builds are clean, a real-build smoke on `cs_office` is clean, and `TACTICAL_FORCE.md` names the new models and paths.
