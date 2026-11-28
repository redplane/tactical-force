# P11f — Round in the chamber (reload to magazine + 1): implementation plan

- **Phase:** PLAN ONLY. No code, branches or commits until the human approves.
- **Inputs:** `description.txt` (architect DRAFT; the product-owner is reviewing it and adding F11.6 and the F11.3 note),
  `architecture-design.md` (the human approved it and the defaults OQ-F1 chamber = yes, OQ-F2 a fresh USP has 12, OQ-F3 one reload
  animation and 2.7 s), `../architecture.md`; the fork at `tf-base-14` (`git describe` = `tf-base-14`).
- **Existing tests touched:** none (section 4). **Database impact:** none. **New environment variables:** none. **New cvars:** none
  (the flag is code, not a setting).
- **description.txt gate:** I approve it as the requirement. Wording suggestions for the product-owner (no change to meaning):
  (1) replace the DRAFT header with the reviewed header; (2) the "Requirement" quote is cut off: record the resolved reading
  ("For HK USP, it has [a chamber]", OQ-F1 confirmed) instead of "to be confirmed"; (3) criterion 9 can cite OQ-F2 as resolved
  (a fresh USP has 12, one reload tops it up to 13) and criterion 12 OQ-F3 as resolved. I do not edit the file.

## 0. Branch and PR plan

| Repo | Branch | Base | Result |
|---|---|---|---|
| `redplane/PrimeXT` (`game/primext`) | `tf/p11f-chambered-round` | tag `tf-base-14` | PR into `master` (merge commit), tag `tf-base-15`. |
| `redplane/tactical-force` (`hl`) | `features/p11f-chambered-round` | `main` | gitlink bump, README USP note ("12 + 1 with a round chambered; a TF deviation from CS 1.6"), the `p11f-chambered-round/` folder, the `architecture.md` edit, this plan with results, text-only `evidence/`. |

Commits end with the Co-Authored-By line. No Valve, CS or add-on asset is committed (I check the staged names before each commit).
The engine is not edited. I merge my own PRs once the checks pass. The PO's `features.md` / `goal.md` edits go in only after you tell me
the PO is done.

**Step 0 (before coding; report any mismatch):**
1. Re-verify at `tf-base-14` (done while planning, all matched): `CBaseWeaponContext::DefaultReload` (`game_shared/weapon_context.cpp:237-257`:
   refuses at reserve <= 0, `j = min( clipSize - clip, reserve )`, refuses at `j == 0`, then next-attack time, animation, `m_fInReload`,
   `ResetAccuracy( "reload" )`); the completion in `ItemPostFrame` (`:76-86`, which recomputes `j` from `iMaxClip()`); `CHKUSPWeaponContext::Reload`
   (`hk_usp.cpp:139-143`); `CBaseWeaponContext` constructor (`weapon_context.h:41`); `iMaxClip()` (`:351`) and its few other uses (`:108`, `:115`,
   `server/weapons.cpp:862`).
2. Confirm every `CBaseWeaponContext` subclass and its constructor call: only `CHKUSPWeaponContext` and the dev-only
   `CTFDevPrimaryWeaponContext` (which derives from the USP) exist, so the constructor change touches one call.
3. Confirm no client or HUD code bounds the clip display by `iMaxClip` and that `m_iClip` travels in `weapon_data_t` (10-bit, so 13 fits) and in the
   `CurWeapon` message (a signed byte). I found no such bound while planning; the smoke test E5 looks at the HUD.
4. Confirm that no code copies or assigns a weapon context (a `const bool` member deletes assignment): contexts are created with `std::make_unique`.
5. Baseline counts: `tf_weapons_selftest` 100, `tf_accuracy_selftest` 86, `tf_crosshair_selftest` 72, `tf_minimap_selftest` 48.

## 1. Changes (fork paths relative to `game/primext/`)

| File | Change |
|---|---|
| `game_shared/weapons/tf_reload.h` | NEW, header-only, pure (like `tf_semiauto.h`): `kDefaultCanChamberRound = false`; `ReloadTarget( maxClip, canChamber, clip )` (no-clip weapon: returns maxClip; chamber and at least 1 loaded: maxClip + 1; otherwise maxClip); `RoundsToLoad( maxClip, canChamber, clip, reserve )` (clamp( target - clip, 0, reserve ); 0 for clip < 0, reserve <= 0 or clip >= target); `CanReload` (`RoundsToLoad > 0`). |
| `game_shared/weapon_context.h` | Constructor `CBaseWeaponContext( layer, bool canChamberRound = tf_reload::kDefaultCanChamberRound )`; public read-only `bool CanChamberRound() const`; `protected: const bool m_fCanChamberRound;` (set once in the initialiser list, never written afterwards). |
| `game_shared/weapon_context.cpp` | Initialise the flag. `DefaultReload`: the two early checks and `j` become `if( !tf_reload::CanReload( iClipSize, m_fCanChamberRound, m_iClip, reserve )) return FALSE;`; the rest (timing, animation, `m_fInReload`, `ResetAccuracy( "reload" )`) is unchanged. `ItemPostFrame` completion: `j = tf_reload::RoundsToLoad( iMaxClip(), m_fCanChamberRound, m_iClip, reserve )`. A developer-2 log pair `TFRELOAD start clip= reserve= target= load=` and `TFRELOAD done clip= reserve=` (server side only, like the `TFSHOT` lines). |
| `game_shared/weapons/hk_usp.{h,cpp}` | `#define HKUSP_CHAMBER true` next to `HKUSP_MAX_CLIP` with the comment "TF deviation from CS 1.6 (CS has no chambered round); human request 2026-11-28"; the constructor passes it to the base. `iMaxClip` stays 12 (the magazine). |
| `server/weapons.h` | `CBasePlayerWeapon::CanChamberRound() const` forwards to the context and stores nothing (the property the human asked for is visible there, the value lives where the prediction can read it too). |
| `client/tf_weapons_selftest.cpp` | New cases (section 2.1). |
| `TACTICAL_FORCE.md` | The chamber rule, the CS deviation, and "the clip may be `iMaxClip() + 1` for a chamber weapon". |

Why the flag is in the context and not in the server-only `CBasePlayerWeapon` (design section 3): the reload start and completion run in the shared
context on the server and in client prediction; a server-only flag would make the predicted reload fill to 12 while the server fills to 13 (a correction jump
on every reload, breaking criterion 8). A `const bool` set in the constructor is read-only for everyone, including derived classes.

## 2. Test cases

### 2.1 `tf_weapons_selftest` (client, `TF_DEV_TESTS`), new cases
`tf_reload` with maxClip 12 (flag / clip / reserve gives target / load / can reload):
- true / 0 / 30 gives 12 / 12 / yes; true / 5 / 30 gives 13 / 8 / yes; true / 1 / 30 gives 13 / 12 / yes; true / 12 / 30 gives 13 / 1 / yes;
  true / 13 / 30 gives 13 / 0 / no; true / 5 / 3 gives 13 / 3 / yes; true / 5 / 0 gives 13 / 0 / no; true / 5 / -4 gives 13 / 0 / no (guard);
  true / 0 / 7 gives 12 / 7 / yes.
- false / 5 / 30 gives 12 / 7 / yes; false / 12 / 30 gives 12 / 0 / no; false / 0 / 30 gives 12 / 12 / yes; false / 13 / 30 gives 12 / 0 / no (guard).
- No-clip weapon (maxClip -1, clip -1) gives target -1, load 0, no.
- Start equals completion: `RoundsToLoad` evaluated twice with the same clip and reserve gives the same value for every row above (it documents that
  `DefaultReload` and the `ItemPostFrame` completion agree because the clip does not change during a reload).
- The design's examples: 5 + 30 gives 13 + 22 (so 8 loaded); 12 + 30 gives 13 + 29; 0 + 30 gives 12 + 18; 5 + 3 gives 8 + 0.
- `HKUSP_CHAMBER == true`; `tf_reload::kDefaultCanChamberRound == false` (a `static_assert` too), which is what the base constructor default uses. A
  context with a null layer cannot be built here, so the default is checked through the named constant rather than an object.

### 2.2 Smoke evidence (design 7.2; logs in `evidence/`; screenshots in `.tools\p11f\`, not committed)
Test map: a de_crossfire copy as before; dev build; `developer 2`; at most two game instances, each in its own install folder.

| ID | Run | Pass condition |
|---|---|---|
| E1 | release and `TF_DEV_TESTS` builds; all self-tests | clean; PASS counts (weapons 100 plus the new cases, the others unchanged) |
| E2 | SP spawn (12 + 24); fire 7; reload | 5 + 24 becomes 13 + 16 (log `load=8`) |
| E3 | reload at 13 | nothing: no animation, no sound, no `TFRELOAD` line |
| E4 | fire 1 (11 left) then reload; then empty the gun and let it auto-reload | 12 to 13 with the reserve down by 1; empty gives 12 |
| E5 | HUD at 13 (screenshot) | shows 13 and the right reserve; no clipping or error |
| E6 | 13 presses | 13 shots; the 13th plays the last-round animation; the 14th press dry-clicks once |
| E7 | `tf_spread_debug 1`, fire 5, reload 12 to 13 | a `reset=reload` line and resting spread |
| E8 | reserve 3 and clip 5, reload; then reserve 0 | 8 + 0; then no reload |
| E9 | 13 loaded, G, pick it up | 13 loaded after the pick-up |
| E10 | `give weapon_hkusp` to a player without one; impulse 101 | a fresh weapon has 12 loaded |
| E11 | listen server + second client; client B (`cl_lw 1`) does E2 and E4; repeat with `cl_lw 0` | B's predicted counts equal the server's; no correction jump of the HUD count |
| E12 | switch weapon or drop halfway through a reload | nothing added; reserve unchanged |

Anything not verifiable here (no Half-Life maps) goes in `evidence/NOT-VERIFIED.txt`. I look at the HUD screenshots myself.

## 3. Risks and open points
- R1 (design): future code that assumes `m_iClip <= iMaxClip()` (a HUD bar for example). Today only the listed places read it; the note in
  `TACTICAL_FORCE.md` records the rule.
- The base constructor signature changes (a defaulted second parameter), so only the USP context's constructor call is edited.
- A weapon picked up with a clip above the magazine (a dropped USP with 13) works because `AddPrimaryAmmo` only fills an empty clip and a dropped
  weapon's `m_iDefaultAmmo` is 0 (P11d). E9 checks it.
- A reload cancelled by a drop or switch adds nothing (unchanged); E12 checks it.

## 4. Existing tests that must change

None. The existing self-tests have no reload or clip-size assertions (the only 12s are the `ammo_45acp` pickup amount and the old ammo-ID range).
The P11c smoke note "13 presses empty the magazine" described a fresh 12-round weapon plus the dry click, and stays true.

## 5. Approval needed
Nothing beyond the plan itself.

## 6. Result (phase 2, 2026-11-28)

- Fork PR redplane/PrimeXT#15 merged, tag `tf-base-15`. This hl PR bumps the gitlink and adds the README sentence, the P11f folder
  (description, design, plan with results, evidence), `p11c-hk-usp/description.txt`, `architecture.md`, `goal.md`, `features.md`.
- Self-tests (dev build): `tf_weapons_selftest` 117/0 (100 + 17 new), `tf_accuracy_selftest` 86/0, `tf_crosshair_selftest` 72/0,
  `tf_minimap_selftest` 48/0. Release and dev builds clean.
- Smoke: see `evidence/`. 5 + 24 gives 13 + 16; no reload at 13; 12 gives 13 (reserve - 1); empty auto reload gives 12; short reserve
  4 + 3 gives 7 + 0; no reload at reserve 0; 13 shots; a dropped 13 comes back as 13; save/load keeps 13; an interrupted reload adds nothing;
  a fresh weapon has 12; a reload resets the spread; a listen server client with `cl_lw 1` and `cl_lw 0` agrees with the server.
- Deviations from the plan: none in behaviour. The `TFRELOAD` log lines are in the shared context under `#ifndef CLIENT_DLL`. The test for
  the default flag uses the named constant and a `static_assert` (as planned).
- Not fully verified: see `evidence/NOT-VERIFIED.txt`.
