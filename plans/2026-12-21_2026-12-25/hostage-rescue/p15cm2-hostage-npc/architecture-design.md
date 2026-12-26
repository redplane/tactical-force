# P15cm.2: The hostage NPC: architecture design

- **Task:** `p15cm2-hostage-npc`, feature F15cm.2. **Depends on:** P15cm.1 (mode, `CNpcHostage` shell, round reset).
- **Status:** ready. Fork branch `tf/p15cm2-hostage-npc` from the tag P15cm.1 produced.

## Goal

Turn the P15cm.1 shell into the Counter-Strike-like hostage: imported model and voices, the three characteristics, yielding to Special Force,
scared of Rebels and of guns pointed at it, hurt by every damage kind, never moving on its own, and its body resting on the floor when it dies.

## Decisions applied

H4 (scientist model), H5, H6, H7, H8, H9, H10, H11, H12, H13, H14 (hidden: architect conservative). The rest is P15cm.3 / .4.

## Database changes / API changes / Environment variables

- Database: none. HTTP API: none. **Wire:** none (the characteristic is never sent, H14; the voice lines are ordinary world sounds).
- **Console (test build only), new:** `tf_dev_hostage_info` (one `TFHOSTAGE info ent=<e> trait=<t> state=<s> hp=<h>` line per hostage),
  `tf_dev_hostage_trait <ent|all> <coward|neutral|brave>` (forces the trait for the round, for evidence).
- **Environment variable (new, `scripts\import-dev-assets.bat` only):**

| Name | Purpose | Required | Default | Example | Read by |
|---|---|---|---|---|---|
| `TF_HOSTAGE_SOUND_DIR` | the CS RED `cstrike\sound\hostage` folder (the `<group>\*.wav` voice files) | optional (missing: the voices are skipped, the hostage is silent) | `%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\sound\hostage` | same | `import-dev-assets.bat` (a folder check; missing -> one "skipped" line) |

The model comes from the existing `TF_CZ_ROOT` (`%TF_CZ_ROOT%\cstrike\models\hostage.mdl`); no new variable.

## Contract

### `game_shared/tf_hostage_rules.{h,cpp}` (added to)

```cpp
enum class Trait : unsigned char { Coward = 0, Neutral, Brave, Count };
const char *TraitName( Trait t );					// "coward", "neutral", "brave"; "" out of range
bool TraitFromKey( const char *value, Trait &out, bool &random );	// "coward" / "neutral" / "brave" -> that; "random", "" or nullptr -> random = true; unknown -> false
Trait DrawTrait( float roll );						// roll in [0,1): < 1/3 Coward, < 2/3 Neutral, else Brave (H14)

// H9, H10: "sees" a player: alive, not a ghost, line of sight (server), within kSeeRange, and not announced to this player within kSeeRepeat
constexpr float kSeeRange = 25.0f * kInchesPerMeter, kSeeRepeat = 10.0f;
bool SeesFor( float dist, bool lineOfSight, bool alive, bool ghost, float now, float lastAnnouncedForHim );

// H11: a gun pointed at the hostage
constexpr float kAimConeDeg = 10.0f, kAimRange = 15.0f * kInchesPerMeter, kAimHold = 0.3f, kScaredLinger = 1.0f;
enum class HeldKind : unsigned char { None = 0, Gun, Melee, Grenade, Shield, Other };	// Other: the C4, tools
bool AimCounts( HeldKind held, bool alive, float dist, float offAxisDeg, bool lineOfSight );	// a Gun, alive, dist <= kAimRange, offAxis <= kAimConeDeg, line of sight
// the per-player aim timer: aimed for at least kAimHold -> scared; scared stays kScaredLinger after the last aimed tick
struct AimTimer { float since = -1.0f, lastAimed = -100.0f; };
bool StepAim( AimTimer &t, bool aimedNow, float now );		// true while the hostage is scared by this player

// H7: the voice
constexpr float kVoiceGap = 3.0f;
enum class Voice : unsigned char { SeenBySf = 0, SeenByRebel, Pain, Death, Flashed, Grenade, Obeyed, Refused, Rescued, NearZone, Flee, Count };
const char *VoiceGroup( Voice v, int alternative );	// SeenBySf: "hwavect" (0) / "hseenbyct" (1); SeenByRebel "hseenbyt"; Pain "hpain"; Death "hdie"; Flashed "hflash";
							// Grenade "hgrenade"; Obeyed "huse"; Refused "hunuse"; Rescued "hrescued"; NearZone "hseezone"; Flee "hretreat"; nullptr past the end
int VoiceFileCount( const char *group );		// the fixed list of the CS RED names (below)
const char *VoiceFile( const char *group, int i );	// "hostage/hwavect/overhere1.wav" ...; nullptr out of range
bool VoiceAllowed( float now, float lastVoice, bool deathOrPain );	// now - lastVoice >= kVoiceGap; a death line is always allowed

// the sequences, found by name (never by index), first name present wins; the role is what the code asks for
enum class Seq : unsigned char { Idle = 0, Wave, Scared, Blinded, Walk, Run, WalkScared, CrouchIdle, Cower, Flinch, Count };
const char *SeqName( Seq s, int alternative );	// Idle: idle1, idle3, idle4; Wave: wave; Scared: fear1, fear2, panic; Blinded: eye_wipe, fear2; Walk: walk; Run: run, run1;
						// WalkScared: walk_scared, walk; CrouchIdle: crouch_idle, crouch_idle2; Cower: cowering_in_corner, crouch_idle; Flinch: flinch, flinch1; nullptr past the end
```

Voice file list (CS RED names, `.ztmp` excluded): `hwavect` helpme1-2, hey1-2, overhere1-2; `hseenbyct` areyousave, finallyhere, getmeoutta1-2,
imahostage, rescueme1-2, theyregonna; `hseenbyt` donthurtme1-2, dontkill, endpeace, nevernegotiate, nottellanything, surrender, whatdoyou,
whyareyou; `huse` getouttahere, illfollow, letsdoit, letsgo, letshurry, letsmove, okletsgo, youlead; `hunuse` comeback, dontleaveme,
illstayhere, notleaveme, yeahillstay; `hretreat` illgoback1-2, okokgoing, okokgoing2, sorry1-3; the `hpain`, `hdie`, `hflash`, `hgrenade`,
`hrescued`, `hseezone` files as found in the folder when the list is written (the implementer copies the exact names into the table).

### `server/npc/npc_hostage.{h,cpp}` (filled in)

```cpp
class CNpcHostage : public CNpcBase
{
public:
	tf_hostage_rules::Trait Trait( void ) const;
	enum class State : unsigned char { Idle = 0, Yielding, Scared, Blinded, Following, Cowering, Paused };	// Following / Cowering / Paused are P15cm.3
	State GetState( void ) const;
	void KeyValue( KeyValueData *pkvd ) override;	// skin, body, model (used when installed, H6), trait (H14)
	void Spawn( void ) override;			// model, skin / body, 100 HP, trait (key or DrawTrait), Idle mission, no hearing-driven moves
	void Precache( void ) override;			// model; the voice files that exist (checked before PRECACHE_SOUND: a missing file is silence)
	int TakeDamage( entvars_t *inflictor, entvars_t *attacker, float damage, int bitsDamageType ) override;	// every kind, every attacker (H12, H13); pain voice; DMG_SONIC: Blinded
	void Killed( entvars_t *attacker, int iGib ) override;	// death voice; CNpcBase::Killed (the corpse on the floor, never overridden); Mode()->OnHostageKilled
	int ObjectCaps( void ) override;		// FCAP_IMPULSE_USE (P15cm.3 fills Use)
protected:
	bool CanFight( void ) const override { return false; }
	Schedule_t *CombatSchedule( CBaseEntity * ) override;	// never fights: the idle schedule
	void TypeThink( float dt ) override;		// 10 Hz: SenseTick (sees, aim), the state's sequence, the voice
	float WantedSpeed( bool run ) const override;	// tf_speed: run kBaseMaxSpeed, walk kMinMaxSpeed (used by P15cm.3)
private:
	void SenseTick( float now );			// every living player: distance, line of sight (eye to eye trace), held kind, off-axis angle of his view to our body centre
	void PlaySeq( tf_hostage_rules::Seq s, bool loop );	// LookupSequence by name over the alternatives; a miss logs TFHOSTAGE seq-missing once per model
	void Say( tf_hostage_rules::Voice v );		// a random file of the group(s), CHAN_VOICE, ATTN_NORM, gated by VoiceAllowed
	tf_hostage_rules::AimTimer m_aim[33];
	float m_lastSeenSay[33];			// per player index
	float m_lastVoice, m_blindUntil, m_yieldUntil;
	EHANDLE m_hYieldTo;
};
```

Behaviour per tick (state priority, highest first): Blinded (until `m_blindUntil`: the flashbang row's `effectTime` from `tf_grenade::Table`) ->
Scared (any `StepAim` true, or a Rebel seen in the last 2 s) -> Yielding (an SF member seen: turn to him with `pev->ideal_yaw`, play Wave once,
`Say( SeenBySf )`, 3 s) -> Idle. Moving is not allowed in any of these states: the Idle mission is used, the CNpcBase hearing does not start
investigate or hunt schedules for this type (override `MissionNames` / the idle-goal mask to Idle only). The ghost test is
`tf_ghost_server::IsGhost( pl )`. The held kind comes from `tf_weapon_registry` (`WeaponClass` of the active item: Melee, Grenade, Shield, the C4 ->
Other, every gun class -> Gun).

### `monster_scientist` (H4)

P15cm.1 replaces it by a `hostage_entity`; this task gives that hostage `models/scientist.mdl` when the file is installed (`model` key path
check), else the hostage model, and honours its `body` key (-1 = random 1..4).

### `hostage01..08` (H5)

`TestHostageModelComplete` (below) is run on each CZ variant during development; a variant missing any Seq role (every alternative) is not used.
The finding is recorded in `evidence.md`; no code path selects a variant unless the mapper's `model` key names it and it is installed.

### Assets: `scripts\import-dev-assets.bat` (hl)

- New header line for `TF_HOSTAGE_SOUND_DIR`.
- A block "Hostage (P15cm.2)": copy `%TF_CZ_ROOT%\cstrike\models\hostage.mdl` to `models\npc\hostage\hostage.mdl` (never overwrite a newer
  file; hash printed); copy each `%TF_HOSTAGE_SOUND_DIR%\<group>\*.wav` (not `*.ztmp`) to `sound\hostage\<group>\`. Counted in the totals.
- Nothing is committed (`.gitignore` unchanged: the dist folders are ignored).

## Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/tf_hostage_rules.{h,cpp}` | the trait, sees, aim, voice and sequence rules |
| fork | `server/npc/npc_hostage.{h,cpp}` | the behaviour above |
| fork | `game_shared/npc/tf_npc_types.cpp` | `hostage` row model `models/npc/hostage/hostage.mdl` (the `models/hostage.mdl` fallback of P15cm.1 is removed) |
| fork | `client/tf_hostage_selftest.cpp` | the tests below |
| fork | `TACTICAL_FORCE.md` | the hostage section: traits, reactions, voices, sequences |
| hl | `scripts/import-dev-assets.bat` | the block and the header line |
| hl | `content/tactical-force-src/maps/tf_hostage.map` | new test map (test build only) |

## Tests to define (`client/tf_hostage_selftest.cpp`, command `tf_hostage_selftest`, test build)

- `TestHostageTraits`: `TraitName` (3 + out of range); `TraitFromKey` (each name, case-insensitive, "random", "", nullptr, "hero" -> false);
  `DrawTrait` at 0, 0.333, 0.334, 0.666, 0.667, 0.9999 and the 1/3 split of 30 000 evenly spaced rolls.
- `TestHostageSees`: `SeesFor` each false branch (dead, ghost, no line of sight, 984.3 u vs 984.2 u, 9.9 s since the last line) and the true case.
- `TestHostageAim`: `AimCounts` for each `HeldKind` (only Gun counts), range 590.5 / 590.6, cone 10.0 / 10.1, no line of sight, dead;
  `StepAim`: not scared before 0.3 s, scared at 0.3 s, still scared 0.99 s after the last aimed tick, not at 1.01 s; a break in the aim resets `since`.
- `TestHostageVoice`: every `Voice` has a group; `VoiceFile` paths start with `hostage/` and end with `.wav`; no `.ztmp`; counts > 0;
  `VoiceAllowed` 2.9 / 3.0 s and the death exception.
- `TestHostageSequences`: every `Seq` has at least one name; and **`TestHostageModelComplete`**: when `models/npc/hostage/hostage.mdl` is
  installed, every `Seq` role has at least one name present in its sequence list (read with the studio header, as `TestMigratedModelsComplete`);
  not installed -> one "skipped (model not installed)" line, not a failure.

**Server stages** (added to `tf_test_hostage`): `react` (a bot of each team placed 5 m in front: the state becomes Yielding for SF, Scared for a
Rebel), `aim` (a bot aims a rifle, then the knife: Scared, then not), `damage` (each `tf_damage_kind` applied once: health drops each time, a
Rebel and an SF attacker with `mp_friendlyfire 0`), `flash` (a flashbang: Blinded for the effect time), `death-floor` (killed on the `tf_hostage`
map's stairs, ledge and crouched spots: `BodyRestClearance` within the NPC rule's tolerance, the `TFNPC corpse` lines).

**Existing tests that must change:** none. `tf_npc_selftest` must keep passing (the new type row is added to its table checks only if a check
iterates every row; then the row satisfies it).

## Test map (test build only)

`content/tactical-force-src/maps/tf_hostage.map` in hl (the folder of the other `tf_*` maps; built by `scripts\build-maps.bat`, kept out of the
real game by P15by.1): a room with stairs, a ledge edge, a ramp, a crouch tunnel, three `hostage_entity` (one per trait key), an `info_hostage_rescue`,
Rebel and Special Force spawns. Used by P15cm.2 to P15cm.4.

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch)

1. `import-dev-assets.bat` output: the model and the voice counts.
2. `cs_office`: screenshots of a hostage waving at an SF player and cowering in front of a Rebel's rifle; a knife pointed (no reaction); the
   `TFHOSTAGE` lines.
3. `tf_hostage`: death on the floor, side screenshots on the stairs, the ledge edge and crouched; `tf_npc_selftest` and `tf_hostage_selftest` passed.
4. Real-build smoke on `cs_office`.

## Done when

Both builds compile, the self-tests and stages pass, the evidence is recorded, the fork PR is merged and tagged, the hl PR (gitlink and the
import script) is merged.
