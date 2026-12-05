# P15ac: player grenades (`CPlayerGrenade : CGrenade`), grenade slots 1-3 under key 4, the M61 first: architecture design

- **Task:** P15ac (`plans/2026-11-30_2026-12-04/p15ac-player-grenades/`). Feature ID: none yet (the product-owner may add one to `features.md`).
  The human addressed the architect directly (2026-12-05); `description.txt` was transcribed by the architect and is flagged for the product-owner.
- **Depends on:** nothing open. Builds on P11d (slot rules, drop, weaponbox), P11j (`give`), P12m (MaxCarry / DefaultCarry), P13p (p_ model is the
  world model, ground rows), P14p (slot keys cycle within a slot), P14z (SP `GetNextBestWeapon`), P15p (named animations, holster switch),
  P15r (camera tilt), P15t (drop with reserve). All merged; fork at **`tf-base-151`**.
- **Branches:** fork `redplane/PrimeXT` `tf/p15ac-player-grenades` from the latest `tf-base-N` (151 today); PR into the fork's `master`, tag `tf-base-N+1`,
  then hl `features/p15ac-player-grenades` bumps the gitlink and carries the hl-side files (section 6). No engine change.
- **Status: READY (2026-12-05).** The human answered Q-G1 to Q-G17 (section 0, "Human answers") and confirmed the existing-test changes of section 5.3.
- **Author:** architect agent, 2026-12-05. No production code.

## 0. Questions for the human (answered 2026-12-05)

**Human answers (2026-12-05), binding; they override the proposed defaults in the table below where they differ:**

- **Q-G3: Fire (left click) only.** One throw, power 1.0 (the 50 m cap). **No** Fire2 short toss and **no** both-buttons medium throw. **Secondary attack stays unused.**
  *Future intent (not in this task):* Fire2 will cook the grenade in hand (start the fuse before the throw). The design keeps room for it: the fuse is a
  per-release value (`CPlayerGrenade::Throw( ..., fuseLeft )`), the state machine has a reserved `Cooking` slot in the network packing, and
  `SecondaryAttack()` is an empty override with a comment pointing at this note.
- **Q-G4: a switch waits (queued), then holsters.** A switch requested while the grenade is busy (draw, pullpin, pin out, throw) is **queued**: when the
  running grenade animation ends, `holster` plays (as guns do), then the selected weapon is drawn. Gun switching is **not** changed. The first-frame pop of
  `holster` from `idle` (the sequence starts from the pin-out pose) was not addressed: **known issue** (R2), the code plays the model as it is.
- **Q-G8: yes**, only the M61 ships now; its models come from `D:\big-projects\tactical-force\skins\build_m-61` and reach a dev install only through
  `scripts\import-dev-assets.bat` (`call :skin m-61`), never committed.
- **Q-G13: bots do not use grenades now.** *Future intent:* bots will throw grenades later; the design keeps it open (the throw is a context action any
  owner can drive through `IN_ATTACK`, the bot weapon choice skips `WeaponClass::Grenade` in one place, `RateWeapon` has a `Grenade` row returning 0 today).
- **Q-G1, Q-G2, Q-G5, Q-G6, Q-G7, Q-G9, Q-G10, Q-G11, Q-G12, Q-G14, Q-G15, Q-G16, Q-G17: the proposed defaults are approved.** Q-G2 stands: the fuse starts at the
  release, pulling the pin never cooks (cooking is the future Fire2 feature). Q-G14: the architect may now add the three convention bullets to `CLAUDE.md` and the
  three agent wiring blocks; they ship in this task's hl PR.
- **Section 5.3 (existing-test changes): confirmed.**

The original questions and proposed defaults follow for the record.

| # | Question | Proposed default |
|---|---|---|
| **Q-G1** | **What `CPlayerGrenade` is.** `CGrenade` (ggrenade.cpp) is the *flying projectile* (a `CBaseMonster` with bounce / fuse / explode), not a weapon a player holds. A held weapon must be a `CBasePlayerWeapon` with a weapon context. | `CPlayerGrenade : CGrenade` is the **thrown projectile** (and the live grenade dropped at death). The held items are `weapon_<type>` classes (`weapon_m61`) on one shared context `CGrenadeWeaponContext`; each type is a thin subclass plus one row of a grenade table (slot, max carry, fuse, radius, damage). |
| **Q-G2** | **Fuse start.** "Fuse counted from the moment it is thrown", yet "pin pulled and killed -> drops and explodes". | **Real M61 behaviour (spoon):** pulling the pin does **not** start the fuse; the fuse (4 s) starts when the grenade leaves the hand: at the throw, or when the holder dies with the pin out (the spoon flies off, the grenade falls and explodes 4 s later). There is **no cooking** (holding a pin-pulled grenade never shortens its fuse). |
| **Q-G3** | **Throw power.** "Bounces depending on throw power" implies variable power, but nothing says how the player sets it. | **CS2-style, no HUD needed:** Fire (left) = long overhand throw, power 1.0 (50 m max); Fire2 (right) = short underhand toss, power 0.35; both buttons held at release = medium, power 0.65. Every throw pulls the pin first (`pullpin`), the grenade leaves at the release. Alternatives: (B) power charges while Fire is held after the pin is out (needs a power bar); (C) one power, distance from the view pitch only (CS 1.6). |
| **Q-G4** | **"Like guns, wait for the current animation before changing weapon."** Finding: guns today do **not** wait; a switch request plays `holster` at once and cuts a draw, reload or shoot animation (P15p). For the grenade: is a switch pressed during `draw`, `pullpin`, the held pin-out state or `throw` (a) **refused** (press again later) or (b) **queued** (it happens by itself when the animation ends)? Also note the human's `holster` sequence starts from the **pin-out** pose (its QC comment: "starts at the end of pullpin: pin re-inserted"), so a holster from `idle` pops to the pin-out pose on its first frame. | **(a) refused** while the grenade is busy (draw, pullpin, pin out, throw), through `CanHolster()` (the existing P14p / P15p path, predicted, no new network state). From `idle` the switch plays `holster` as today. Please say whether the pop at the start of `holster` from `idle` is acceptable or the sequence will be re-cut to start from `idle`. Guns are **not** changed by this task (a separate task if you want guns to wait too). |
| **Q-G5** | **Max carry per type or per slot?** | **Per type** (`<W>_MAX_CARRY`, 1 or 2, compile-time checked `<= 2`); one type per slot makes it the slot's limit too. M61: 2. |
| **Q-G6** | **`give` of a type whose grenade slot holds a *different* type** (e.g. a future HE while carrying M61s). | Like guns (P11j): the occupant's whole stack is dropped (as G), then the new type is given (1 grenade) and selected. Same type: +1 up to max carry, else ignored with `give: m-61 already at max carry (2)`. |
| **Q-G7** | **Pick-up** (weaponbox, armoury, map item) of a type whose grenade slot holds a different type. | **Refused**, the item stays (as a full gun slot, P11d). Same type: takes as many as fit under max carry; the rest stays in the box. |
| **Q-G8** | **Which grenade types now.** Only the M61 is specified and has models (`build_m-61`). HE, flashbang, smoke and decoy need their own effects (blinding, a smoke cloud, fake gunfire) and models. | **This task ships the framework + `weapon_m61` only.** Each other type is its own later task. To test 3 slots, cycling and the one-type-per-slot rule now, the **test build** gets three dev grenades (section 3, D13) on the M61 models; they are never in the real game. |
| **Q-G9** | **Death drop of grenades whose pin is *not* pulled.** | **Not dropped** (unchanged: the Grenade slot rule has `dropOnDeath false`); they are lost with the body. Only a pin-out grenade is released live (Q-G2). Bots are players, so the same code covers them; NPCs carry no grenades. |
| **Q-G10** | **Gibbing.** 250 damage gibs Half-Life monsters (health < -30), which breaks the "NPC body lies on the floor" rule. | The blast is `DMG_BLAST | DMG_NEVERGIB`: every body (NPC, player, bot) stays and falls by the existing corpse rules. |
| **Q-G11** | **Damage falloff.** | **Linear** (the existing `RadiusDamage`, also the C4's): 250 at the centre, 0 at 15 m (590.6 u), blocked by walls (line-of-sight trace). Self-damage and friendly fire follow each mode's existing damage rules (the thrower is the attacker). |
| **Q-G12** | **Gravity of the flight.** The world uses `sv_gravity` 800 u/s² (2.07 g at 1 u = 1 in). | The grenade flies at **real gravity** 9.81 m/s² = 386.1 u/s² (`pev->gravity = 386.1 / sv_gravity`), so 50 m needs a real 22.1 m/s (871.8 u/s) throw. With 800 it would need 31.9 m/s and drop twice as fast. Players keep `sv_gravity`. |
| **Q-G13** | **Where grenades come from.** | `give m-61` / `give weapon_m61`, the CS `armoury_entity` item **15 (HE grenade) -> `weapon_m61`**, a map-placed `weapon_m61`, a dropped box. **No grenade in the spawn loadout, the round loadouts or the bot loadouts** (a later decision). Bots never select or throw grenades (they may get one by walking over a box; it is never put in hand). |
| **Q-G14** | **Convention changes** (applied to `CLAUDE.md` and the three agent wiring blocks only after your yes). | (a) **Grenades use the named 5-animation grenade set** (`idle`, `pullpin`, `throw`, `draw`, `holster`) instead of the 11-animation gun set; (b) grenades join the **no-chamber exceptions** (no magazine; `TestChamberRule` changes, 5.3); (c) a new bullet **"New grenade type"**: one row in `tf_grenade::Table`, grenade slot 1-3, max carry <= 2, fuse / radius / damage in real units, a ground row, the FGD, `call :skin <code>`, no back row. |
| **Q-G15** | **Sounds.** The v_ model's events ask for `weapons/pinpull.wav` (pullpin frame 10, holster frame 34) and `weapons/g_pinpull1.wav` (**throw frame 0**: is a pin sound at the throw intended?). A bounce sound and an explosion sound are also needed. | Copy `pinpull.wav` and the CS `he_bounce-1.wav` / `hegrenade-1.wav`/`-2.wav` from the Counter-Strike install (as the C4 sounds, P15d) through `scripts\import-dev-assets.bat`; `g_pinpull1.wav` from wherever you say (else a missing-file line, no crash). Please say where your sounds are, if you have your own. |
| **Q-G16** | **G (drop) while the pin is out.** | **Refused** (`TFGREN drop refused reason=pin-out`); the throw is the only way to let go of a live grenade while alive. Alternative: it drops live, like the death case. |
| **Q-G17** | **Identity.** | Code **`m-61`** (your folder `build_m-61`; models `models/weapons/m-61/{v,p}_m-61.mdl`), class `weapon_m61`, HUD name `M61`, weapon id **34**, ammo type `m61` (id 26), weight **0.45 kg** (a real M61: about 1 lb; speed penalty 1.35 u/s). |

## 1. Goal

Players carry up to three grenade types (one per grenade slot 1-3, at most 2 of a type) under key 4, pull the pin and throw them up to 50 m with a
spinning, bouncing projectile `CPlayerGrenade` that explodes after its own fuse with its own radius and damage; the M61 is the first type. SP and MP
behave the same.

## 2. Findings (fork `tf-base-151`)

- **`CGrenade`** (`server/ggrenade.{h,cpp}`) is the HL projectile: `MOVETYPE_BOUNCE`, `BounceTouch` (1 club damage on hit, ground friction x0.8),
  `TumbleThink` (fuse in `pev->dmgtime`), `Detonate` -> virtual `Explode( TraceResult*, int )`, which calls the member
  `RadiusDamage( pev, pevOwner, pev->dmg, CLASS_NONE, bits )` = radius **`dmg * 2.5`** (no separate radius) and draws `TE_EXPLOSION` scaled by `pev->dmg`.
  The free function `::RadiusDamage( src, inflictor, attacker, damage, radius, classIgnore, bits )` (`combat.cpp:1063`) has a radius and linear falloff.
- **Engine bounce** (`engine/xash3d-fwgs/engine/server/sv_phys.c:1409`, read only): `SV_PushEntity` runs the touch **before**
  `SV_ClipVelocity( v, normal, v, backoff = 2 - pev->friction )`, so a touch can change the tangential velocity and `friction = 1 - e` gives a normal
  restitution `e`. On a floor (`normal.z > 0.7`) it sets `FL_ONGROUND` and stops below 30 u/s. `SV_AngularMove` turns `angles` by `avelocity` every
  frame (spin), damped by `friction` only slightly (about 26 deg/s per second at friction 0.65).
- **Slots.** `tf_loadout` already has `Slot::Grenade = 3` (HUD key 4) with `maxItems 4, droppable false, dropOnDeath false`. HUD positions must be
  unique per weapon id (`ammohistory.h` `rgSlots[slot][pos]`, 16 positions). The P14p slot key (`tf_weapon_select::DecideSlotPress`) already cycles
  the weapons of one HUD slot in position order and wraps: "press 4 again and again" needs only the right positions.
- **Switch.** `tf_weapon_switch::OnRequest` + `tf_weapon_select::AllowSwitch` refuse a switch when `CanHolster()` is false (server and prediction).
  Guns never refuse (base `CanHolster` true) and their holster cuts any running animation.
- **Named animations.** `tf_weapon_anim` resolves the fixed 11 gun roles by name; `TestMigratedModelsComplete` demands all 11 of every
  `namedAnims` row. The grenade set is different (5 names, two of them not in the gun set), so it needs its own resolver (D4).
- **The human's models** (`D:\big-projects\tactical-force\skins\build_m-61`, read only): `v_m-61.mdl`: `idle` (1 frame), `pullpin` (51 frames at
  34.17 fps = 1.463 s), `throw` (29 at 30 = 0.933 s), `draw` (31 at 30 = 1.0 s), `holster` (83 at 30 = 2.733 s, starts from the pin-out pose),
  a `target_view` bone (P15r tilt works for free); `p_m-61.mdl`: `idle` (pin in) and `idle_armed` (pin out), the grenade on the CS `Bip01 R Hand`
  (so a lone p_ model needs a ground row to sit at its origin).
- **Carry plumbing.** Ammo counts travel by `AmmoX` and `clientdata.vuser4.y` (the active weapon's primary ammo, used by prediction); the HUD
  ammo panel already draws a weapon with no clip (`hasClip = iClip >= 0`) as a single count. `TF_DropWeaponInBox( ..., withReserve )` packs the
  whole reserve (P15t); `CWeaponBox::Touch` takes what fits and keeps the rest (P11d). `tf_carry::DecidePickup` refuses a **dropped** duplicate
  (only a new one gives ammo), which is wrong for grenade stacks (D9).
- **Ids.** Weapon ids 16-30 and 32-33 are used (6-bit `m_iId`, max 63); 34 is free. Ammo ids 16-25 are used of `MAX_AMMO_SLOTS` 32: **only 26-31 are
  free** (a budget for every future grenade type, R1).
- **Death.** `CBasePlayer::Killed` calls `PackDeadPlayerItems` (SP and MP) then `RemoveAllItems`; the HL comment there warns against area damage
  inside `Killed`: a released grenade explodes seconds later, so it is safe.
- **NPCs** gib through `ShouldGibMonster` (health < -30) unless the damage has `DMG_NEVERGIB`.

## 3. Design

| # | Decision |
|---|---|
| **D1** | **Data, one row per type.** New pure module `game_shared/weapons/tf_grenade.{h,cpp}` (namespace `tf_grenade`): the `Def` row (weapon id, code, grenade slot 1-3, max carry 1-2, fuse s, blast radius u, max damage, throw power 1.0), the table `Table()` / `DefFor( weaponId )`, the physics constants and every pure rule of this task (throw, bounce, carry, give, pick-up, state machine). Real units: `kInchesPerMeter 39.37`, `kMaxThrowRange = 50 m = 1968.5 u`, `kRealGravity 386.09 u/s²`, `kMaxThrowSpeed = sqrt( kMaxThrowRange * kRealGravity ) = 871.8 u/s`. A new type adds a header (`<W>_GRENADE_SLOT`, `<W>_MAX_CARRY`, `<W>_FUSE_TIME`, `<W>_BLAST_RADIUS_M`, `<W>_MAX_DAMAGE`) and one row. |
| **D2** | **Held weapon.** `CGrenadeWeaponContext : CBaseWeaponContext` (`game_shared/weapons/tf_grenade_weapon.{h,cpp}`) holds the whole throw logic (shared by server and prediction). `CM61WeaponContext : CGrenadeWeaponContext` (`game_shared/weapons/m61.{h,cpp}`) only names its `Def`, models and `GetItemInfo`. Server entity `CM61 : CBasePlayerWeapon` (`server/weapons/weapon_m61.{h,cpp}`, `LINK_ENTITY_TO_CLASS( weapon_m61 )`, like `weapon_c4`). Item info: HUD slot `iSlot 3` (key 4), `iPosition = ( grenadeSlot - 1 ) * 4 + k` (M61: 0; so key 4 cycles slot 1, then 2, then 3), `iMaxClip WEAPON_NOCLIP`, `pszAmmo1 "m61"`, `iMaxAmmo1 = M61_MAX_CARRY`, flags `SELECTONEMPTY | NOAUTORELOAD | NOAUTOSWITCHEMPTY | LIMITINWORLD | EXHAUSTIBLE`. `m_iDefaultAmmo = 1`, `tf_carry` DefaultCarry row 1 (a new M61 brings one grenade). Chamber `false`, shells `false`, trigger `kSemiOnly`, no `SetSustainedAccuracy`, no RPM range, no accuracy profile (Q-G14 b; sustained accuracy is exempt by construction: no shot is ever fired, as the C4). |
| **D3** | **The count is ammo.** The number carried is `m_rgAmmo[ m61 ]` (ammo row id 26, name `m61`, `maxCarry = M61_MAX_CARRY`, `isGrenade true`, no `ammo_` pickup entity; its HUD icon `sprites/ammo/m61/...`). The weapon exists while the count is >= 1; the last throw retires it (`EXHAUSTIBLE`, `RetireWeapon` -> `GetNextBestWeapon`, the P14z SP path). The HUD ammo panel shows the count alone (no clip). |
| **D4** | **Grenade animation set (Q-G14 a).** `tf_weapon_anim` gets a second, independent set: `enum class GrenadeRole { Idle, PullPin, Throw, Draw, Holster }`, labels `idle pullpin throw draw holster`, `ResolveGrenade( hdr )` (by name, case-insensitive, no fallbacks), `GrenadeMissingMask`. Registry column **`grenadeAnims`** (`<W>_GRENADE_ANIMS true`), mutually exclusive with `namedAnims`. `CBaseWeaponContext::HolsterLength()` / `StartHolster()` use the grenade `holster` when the row has `grenadeAnims` (missing -> instant switch, as P15p). Lengths come from the model; `FallbackAnimLength` constants (`M61_PULLPIN_TIME 1.463`, `M61_THROW_TIME 0.933`, `M61_DRAW_TIME 1.0`, `M61_HOLSTER_TIME 2.733`) are used only when the model cannot be read. The P15r tilt needs nothing (the model has `target_view`). |
| **D5** | **Throw state machine (shared, predicted).** States `Idle, PinPulling, Armed, Throwing, Drawing`, run every frame from `ItemPostFrameBegin` through the pure `tf_grenade::Step( StepIn ) -> StepOut`. **Only Fire (`IN_ATTACK`) is read (Q-G3 answer); `IN_ATTACK2` is ignored and `SecondaryAttack()` is an empty override reserved for the future cooking (section 0).** Idle + Fire pressed + count >= 1 -> play `pullpin`, PinPulling. PinPulling ends -> Armed (the pin is out from here: the p_ pose shows `idle_armed`, D11). Armed + Fire up (also when it was released during `pullpin`, as CS) -> **release** at power 1.0: play `throw`, the server spawns the projectile (D6) at the start of `throw` (`<W>_RELEASE_DELAY 0`, CS), count - 1, Throwing. Throwing ends -> a **queued switch** is pending (D16): play `holster` (count >= 1) or switch at once (count 0); else count >= 1: play `draw`, Drawing -> Idle; count 0: Retire (server). The third-person body plays the shoot gesture at the release (hold extension `grenade`, D11). Networked through the weapon's `WeaponNetExtra` (`iuser3` = state, `fuser2` = time left in the phase; `fuser3` unused): no delta change. The packing reserves a `Cooking` state value (unused now) for the future Fire2 cooking. |
| **D6** | **`CPlayerGrenade : CGrenade`** (`server/tf_player_grenade.{h,cpp}`, classname `grenade` so the kill feed shows the grenade icon). Created by `CPlayerGrenade::Throw( owner, const Def&, origin, velocity, fuseLeft, why )` (`fuseLeft` = `def.fuseSeconds` today; the future Fire2 cooking will pass less). **Launch:** start at the eye (`GetGunPosition`) + forward 16 u, pulled back to a wall if the trace from the eye hits one (never through a wall). Direction = the view direction pitched up by `kThrowLoftDeg 10` (pitch clamped to [-80, 80]); velocity = `kMaxThrowSpeed * def.throwPower (1.0) * dir + playerVelocity`, then its length clamped to `kMaxThrowSpeed` (`tf_grenade::LaunchVelocity`). The distance is set by the view pitch (one throw, Q-G3 answer). **Flight:** `MOVETYPE_BOUNCE`, point hull, `pev->gravity = kRealGravity / sv_gravity` (Q-G12), so the flat-ground range from the release height is `v² sin2θ / g <= 50 m` for every throw. Model `<W>_P_MODEL` with sequence `idle_armed`, tagged `iuser2 = tf_ground_weapon::MakeTag( id )` so the client draws it through the weapon's ground row (D12). **Fuse:** `pev->dmgtime = now + fuseLeft` set at the release; `TumbleThink` detonates. **Spin:** `avelocity` at the release = `( kSpinDegPerSec * power, random ±kWobbleDeg, 0 )`. Owner never collides with it (`pev->owner`, as HL). |
| **D7** | **Bounce** (`CPlayerGrenade::GrenadeTouch`, replaces `BounceTouch`; no impact damage). On each contact the touch scales the **tangential** velocity by `kWallTangentKeep 0.70` (wall) or `kFloorTangentKeep 0.80` (floor, `normal.z > 0.7`) and sets `pev->friction = 1 - e` (`kWallRestitution 0.45`, `kFloorRestitution 0.30`), so the engine's clip reflects the **normal** part times `e`. The rebound therefore grows with the impact speed (the throw speed left at the hit: a far wall is hit slower than a near one) and with how square the hit is (a head-on hit bounces back, a glancing one slides on along the wall). Spin is halved on a bounce; rolling on the floor sets `avelocity` from the ground speed (`RollAvelocity`, capped 1080 deg/s). Bounce sound `<W>_BOUNCE_SOUND` above `kBounceSoundMinSpeed 40` u/s, at most every 0.1 s. `tf_grenade::BounceVelocity( vIn, normal )` is the pure model of touch + engine clip, used by the self-test. Constants are tuned by eye on screenshots / a video (the human's visual-tuning rule), not by measurement. |
| **D8** | **Explosion.** `CGrenade` gains `virtual float BlastRadius() const { return pev->dmg * 2.5f; }` and `virtual int BlastDamageBits( int bits ) const { return bits; }`; `CGrenade::Explode` calls `::RadiusDamage( origin, pev, pevOwner, pev->dmg, BlastRadius(), CLASS_NONE, BlastDamageBits( bits ))` (byte-identical behaviour for the existing users). `CPlayerGrenade` overrides them: radius `def.blastRadius` (M61 590.6 u), `pev->dmg = def.maxDamage` (250), bits `| DMG_NEVERGIB` (Q-G10). Linear falloff, walls block (Q-G11). The attacker is the thrower (still credited if he died or disconnected meanwhile; a missing owner = the world). Log `TFGREN explode`. |
| **D9** | **Carry, give, pick-up (pure, `tf_grenade`).** `tf_loadout` Grenade rule becomes `maxItems 3` (one per grenade slot), `droppable true`, `dropOnDeath false`. **Pick-up** `DecidePickup( sameTypeHeld, heldCount, maxCarry, otherTypeInGrenadeSlot, offered )` -> `{ Take n, AmmoOnly n, Refuse }`: another type in that grenade slot -> Refuse (Q-G7); same type -> AmmoOnly `min( offered, max - held )`, 0 -> Refuse (a dropped stack counts, unlike guns); empty grenade slot -> Take `min( offered, max )`. `CGameRules::CanHavePlayerItemDefault` and `CWeaponBox::Touch` call it for a grenade weapon instead of `tf_carry::DecidePickup` (the rest stays in the box / armoury). **Give** `DecideGive( sameTypeHeld, heldCount, maxCarry, otherTypeInGrenadeSlot )` -> `{ GiveNew, AddOne, IgnoreFull, DropOtherThenGive }`: `CBasePlayer::TF_GiveWeapon` takes this branch for a grenade (the requirement: 2 held -> ignored with a console line, 1 held -> 2; Q-G6). `give` keeps P11j: the given grenade is selected (Instant) in every case except `IgnoreFull`, which changes nothing. |
| **D10** | **Drop and death.** G tap and G hold, `drop` and `dropreserve` all drop **the whole stack** for a grenade (`TF_DropWeaponInBox( item, withReserve = true )`; the box shows one grenade with the ground row and gives the whole count back). Refused while the pin is out (Q-G16) or during `pullpin` / `throw`. **Death with the pin out** (`Armed`; `PinPulling` does not count: the pin is out when `pullpin` ends): in `CBasePlayer::Killed`, before `PackDeadPlayerItems`, for every rules class, `TF_ReleaseLiveGrenade( "death" )` spawns a `CPlayerGrenade` at the hand (gun position - 16 u z, clamped out of walls) with the body's velocity, the full fuse from now (Q-G2), and takes one from the count; the rest of the stack is not dropped (Q-G9). Other removals with the pin out (strip, round reset, spawn, disconnect) just cancel it (no live grenade). |
| **D11** | **Look.** Registry `WeaponClass::Grenade` (name `grenade`): no muzzle flash, no accuracy profile, crosshair shown (static: no spread data), hold extension `grenade` (`ref_aim_grenade` / `ref_shoot_grenade` on terror / sas), `tf_player_anim` set with no reload pose. Not a Primary: **no back row** (`tf_weapon_data` skips `Grenade`). p_ pose: in hand `idle`, `idle_armed` while Armed (the hand pose bit of P15p phase B means "armed" for a `grenadeAnims` weapon; `tf_weapon_pose::GrenadePoseSequence( hdr, armed )`), lying in a box `idle`, the projectile `idle_armed`. Bots (Q-G13 answer): **no grenade use now**; `RateWeapon` has a `Grenade` entry returning 0 and the bot weapon choice skips `Grenade` in one place (explicit, tested), so the future bot grenade task changes those two points and drives the throw through `IN_ATTACK` like a player. NPC loadouts already exclude it. |
| **D12** | **Ground row.** `content/tactical-force/data/weapons/weapon_m61.json` with a `ground` row only (no `backWeapon`), started with `tf_dev_groundweapon_start m-61 save`, tuned on screenshots (standing view, close side view). The same row draws the dropped box **and** the flying / resting projectile (their origin is the floor contact point; the grenade body sits about 1.3 in above it, so a spin about the origin wobbles by that much: accepted, judged on screenshots). |
| **D13** | **Test build only (`#ifdef TF_DEV_TESTS`):** three dev grenades on the M61 models and a test row each: `weapon_tf_devgrenade1` (grenade slot 1, conflicts with the M61), `weapon_tf_devgrenade2` (slot 2), `weapon_tf_devgrenade3` (slot 3), ids 61 / 62 / 63, ammo ids 31 / 30 / 29 (rows compiled only in the test build), max carry 2, fuse 4, radius 5 m, damage 50, codes `dev-grenade-1..3`. They exist so the 3-slot carry, the key-4 cycle and the one-type-per-slot rules are tested in SP and MP now. Plus the server cvars `tf_dev_grenade_fuse` (0 = the type's fuse) and the commands of 5.2. |
| **D14** | **SP / MP parity.** All rules live in `CGrenadeWeaponContext`, `CPlayerGrenade`, `CBasePlayer` (`Killed`, `TF_GiveWeapon`, drop) and `CGameRules` (base class): no hook in only one rules class. Every server test runs in both and logs the rules class; the multi-item cases (two and three grenade types, a gun in hand while dropping a grenade, dropping the active grenade with a USP and another grenade carried) are covered (5.2). |
| **D15** | **Logs (both builds, `developer 2`):** `TFGREN pullpin|armed|release|draw|retire w= count= side= [p=]`, `TFGREN throw w= pos= vel= speed= pitch= ent=` (server), `TFGREN bounce ent= n= speed=<in>-><out> normal= wall|floor`, `TFGREN rest ent= dist=<horizontal metres from the release>`, `TFGREN explode ent= w= fuse= radius= dmg= hits=<n> owner=`, `TFGREN deathdrop p= w=`, `TFGREN give|pickup|drop ... action=`, `TFSWITCH defer from= to= busy=<s> state= side= p=` and `TFSWITCH defer-due from= to=` (D16). |
| **D16** | **Queued switch (Q-G4 answer).** A switch requested while the active weapon is busy waits for the running animation, then the normal P15p holster switch runs. `CBaseWeaponContext` gets `virtual float BusyAnimLeft()` (0 for every gun: gun switching is unchanged); `CGrenadeWeaponContext` returns the time left in `draw` / `pullpin` / `throw`, and a large value while Armed (the pin is out until Fire is released, then `throw` runs). `tf_weapon_switch::RequestIn` gets `float activeBusyLeft` and `OnRequest` a new result **`Request::Defer`**: a player request (`How::Holster`) with no switch pending and `activeBusyLeft > 0` -> Defer; a pending switch keeps the existing rules (the pending target requested again -> Ignore, another weapon -> Retarget, the weapon in hand -> CancelHolster, which here cancels the queued switch); `How::Instant` is unchanged (drop, give, death, loadouts never wait). Defer stores the target in `m_pTfPendingItem` (as P15p) with a new saved flag `m_fTfSwitchDeferred`, networked in **`clientdata_t.vuser3.y`** (an existing delta field, free in clientdata: no delta change), so prediction runs the same rule. Each frame (`ItemPostFrame` server, `CWeaponPredictingContext` client, before the weapon runs) `tf_weapon_switch::DeferDue( pendingId, deferred, activeBusyLeft )` true -> clear the flag and do the `StartHolster` path of P15p (`holster`, then the target draws). At the end of a `throw` with a deferred switch the grenade does not play `draw` first: it holsters straight away (count >= 1) or, with count 0, the weapon retires and the target is selected instead of the next best weapon. Grenade `CanHolster()` stays **true** (a refusal would drop the request). Known issue R2: `holster` from `idle` pops to the pin-out pose on its first frame (model content). |

## 4. Contract (signatures only)

### 4.1 `game_shared/weapons/tf_grenade.h` (new, pure)

```cpp
namespace tf_grenade
{
constexpr float kInchesPerMeter = 39.37f;
constexpr float kMaxThrowRangeM = 50.0f, kMaxThrowRange = kMaxThrowRangeM * kInchesPerMeter;	// 1968.5 u, flat ground, release height
constexpr float kRealGravity = 9.80665f * kInchesPerMeter;					// 386.09 u/s^2
float MaxThrowSpeed();										// sqrt( kMaxThrowRange * kRealGravity ) = 871.8 u/s
constexpr int kGrenadeSlots = 3, kMaxPerSlot = 2, kHudSlot = 3;					// grenade slots 1..3 under HUD key 4 (iSlot 3)
constexpr float kThrowLoftDeg = 10.0f, kMaxPitchDeg = 80.0f, kSpawnForward = 16.0f;
constexpr float kWallRestitution = 0.45f, kFloorRestitution = 0.30f, kWallTangentKeep = 0.70f, kFloorTangentKeep = 0.80f;
constexpr float kSpinDegPerSec = 720.0f, kWobbleDeg = 90.0f, kSpinKeepOnBounce = 0.5f, kRollRadius = 1.3f, kMaxRollDegPerSec = 1080.0f;
constexpr float kBounceSoundMinSpeed = 40.0f;

struct Def
{
	int weaponId; const char *code; const char *ammoName;
	int grenadeSlot;			// 1..3
	int maxCarry;				// 1..kMaxPerSlot
	float fuseSeconds;			// from the release
	float blastRadius;			// u
	float maxDamage;			// at the centre, linear to 0 at blastRadius
	float throwPower;			// 1.0: Fire only, one throw (Q-G3 answer)
};
int Count(); const Def &At( int i ); const Def *DefFor( int weaponId );	// test rows only in the test build
bool IsValid( const Def &d );		// slot 1..3, maxCarry 1..2, fuse > 0, radius > 0, damage > 0, throwPower in (0, 1]
int HudPosition( const Def &d, int orderInSlot );	// ( grenadeSlot - 1 ) * 4 + orderInSlot, < 16

// throw (pure vector maths on float[3] or Vector, whichever the shared headers use)
float LaunchPitch( float viewPitch );					// view pitch - loft, clamped to +-kMaxPitchDeg
Vector LaunchVelocity( const Vector &dir, float power, const Vector &playerVel );	// length <= MaxThrowSpeed()
float FlatRange( float speed, float elevationDeg, float g );		// v^2 sin(2a) / g; <= kMaxThrowRange for speed <= MaxThrowSpeed(), g = kRealGravity
float GravityScale( float svGravity );					// kRealGravity / svGravity; svGravity <= 0 -> 1
Vector BounceVelocity( const Vector &vIn, const Vector &normal );	// tangential * keep, normal reflected * e (wall / floor by normal.z > 0.7)
float RollAvelocity( float groundSpeed );				// deg/s, capped
float BlastDamageAt( float distance, const Def &d );			// linear, 0 at or beyond blastRadius

// carry / give / pick-up (D9)
enum class PickupKind { Take, AmmoOnly, Refuse };
struct Pickup { PickupKind kind; int count; };
Pickup DecidePickup( bool sameTypeHeld, int heldCount, int maxCarry, bool otherTypeInGrenadeSlot, int offered );
enum class GiveKind { GiveNew, AddOne, IgnoreFull, DropOtherThenGive };
GiveKind DecideGive( bool sameTypeHeld, int heldCount, int maxCarry, bool otherTypeInGrenadeSlot );
const char *PickupKindName( PickupKind k ); const char *GiveKindName( GiveKind k );

// state machine (D5)
enum class State : unsigned char { Idle = 0, PinPulling, Armed, Throwing, Drawing, Cooking /* reserved: future Fire2 cooking, never entered now */ };
enum class Action : unsigned char { None = 0, StartPullPin, Release, StartDraw, StartHolster, SwitchNow, Retire };
struct StepIn { State state; float phaseLeft; bool attack; bool prevAttack; int count; bool switchDeferred; };	// Fire only; IN_ATTACK2 is not an input
struct StepOut { State state; Action action; };
StepOut Step( const StepIn &in );	// Throwing ends: switchDeferred -> StartHolster (count >= 1) / SwitchNow (count 0); else StartDraw / Retire
float BusyLeft( State s, float phaseLeft );	// Idle -> 0; Armed -> kArmedBusy (large); else phaseLeft
bool PinOut( State s );					// Armed (and Throwing before the release has happened)
const char *StateName( State s ); const char *ActionName( Action a );
int PackNet( State s ); State NetState( int raw );	// iuser3; an invalid value (incl. Cooking today) -> Idle
}

// game_shared/weapons/tf_weapon_switch.h (changed, D16)
// enum class Request { Ignore, SwitchNow, StartHolster, Retarget, CancelHolster, Defer };
// struct RequestIn { ...existing...; float activeBusyLeft = 0.0f; };	// 0 for every gun
// OnRequest: Instant -> SwitchNow (unchanged); a switch pending -> the existing rules; no switch pending, How::Holster, activeBusyLeft > 0 -> Defer; else the existing rules
// constexpr bool DeferDue( int pendingId, bool deferred, float activeBusyLeft ) { return pendingId != 0 && deferred && activeBusyLeft <= 0.0f; }
// RequestName( Defer ) = "defer"
```

### 4.2 `game_shared/weapons/tf_grenade_weapon.h` (new): `CGrenadeWeaponContext`

```cpp
class CGrenadeWeaponContext : public CBaseWeaponContext
{
public:
	CGrenadeWeaponContext( std::unique_ptr<IWeaponLayer> &&layer, const tf_grenade::Def &def );	// chamber false, shells false, kSemiOnly
	const tf_grenade::Def &Def() const;
	tf_grenade::State GrenadeState() const;
	int Count();						// player ammo of the type
	void ItemPostFrameBegin() override;			// runs tf_grenade::Step every frame (D5)
	void PrimaryAttack() override {} void Reload() override {}
	void SecondaryAttack() override {}			// unused now; reserved for the future Fire2 cooking (section 0, Q-G3 answer)
	void WeaponIdle() override;				// idle when Idle
	bool Deploy() override;					// draw (grenade set), state Drawing
	bool CanHolster() override { return true; }		// never refuses: a busy grenade defers the switch instead (D16)
	float BusyAnimLeft() override;				// tf_grenade::BusyLeft( state, phase left )
	void Holster() override;				// an Instant switch with the pin out makes the grenade safe (state Idle); no count change
	bool IsUseable() override;				// Count() > 0
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;	// draw / holster fallbacks
	virtual float FallbackGrenadeAnimLength( tf_weapon_anim::GrenadeRole r ) const = 0;
	void WriteNetExtra( WeaponNetExtra &out ) const override;	// iuser3 PackNet, fuser2 phase left
	void ReadNetExtra( const WeaponNetExtra &in ) override;
	bool ReleaseForDeath();					// server: Armed -> spawn the live grenade (TF_ReleaseLiveGrenade), count - 1, state Idle; else false
protected:
	void Release();						// throw animation, count - 1; server (#ifndef CLIENT_DLL): CPlayerGrenade::Throw( ..., def.fuseSeconds, ... )
private:
	const tf_grenade::Def &m_def;
	tf_grenade::State m_state = tf_grenade::State::Idle;
	float m_flPhaseLeft = 0.0f;				// weapon time base countdown
	bool m_fPrevAttack = false;
};
// game_shared/weapon_context.h (changed): virtual float BusyAnimLeft() { return 0.0f; }	// D16; every gun keeps 0 (switching unchanged)
```

`m_state` / `m_flPhaseLeft` are saved (`DEFINE_BASEPLAYERWEAPON_FIELD` pattern) so a save with the pin out restores Armed.

### 4.3 `game_shared/weapons/m61.h` (new)

`WEAPON_M61 34`, `M61_CODE "m-61"`, `M61_CLASSNAME weapon_m61`, `M61_V_MODEL` / `M61_P_MODEL` (`TF_WEAPON_MODEL`), `M61_AMMO "m61"`, `M61_GRENADE_SLOT 1`,
`M61_MAX_CARRY 2` (`static_assert <= tf_grenade::kMaxPerSlot`), `M61_FUSE_TIME 4.0f`, `M61_BLAST_RADIUS_M 15.0f`, `M61_MAX_DAMAGE 250.0f`, `M61_WEIGHT_KG 0.45f`,
`M61_CHAMBER false`, `M61_GRENADE_ANIMS true`, `M61_NAMED_ANIMS false`, `M61_HOLD_EXT "grenade"`, `M61_TRIGGER_MODES tf_trigger::kSemiOnly`, `M61_RELEASE_DELAY 0.0f`,
`M61_PULLPIN_TIME 1.463f`, `M61_THROW_TIME 0.933f`, `M61_DRAW_TIME 1.0f`, `M61_HOLSTER_TIME 2.733f`, `M61_BOUNCE_SOUND`, `M61_EXPLODE_SOUND` (Q-G15), `M61_WEIGHT 2`.
`class CM61WeaponContext : public CGrenadeWeaponContext` with `GetItemInfo`, `PlayerWeaponModel()`, `WeightKg()`, `FallbackGrenadeAnimLength`, and the
`AssignedWeaponID<CM61WeaponContext>` specialisation.

### 4.4 Server (changed / new)

```cpp
// server/tf_player_grenade.h (new)
class CPlayerGrenade : public CGrenade
{
	DECLARE_CLASS( CPlayerGrenade, CGrenade );
public:
	static CPlayerGrenade *Throw( CBasePlayer *owner, const tf_grenade::Def &def, const Vector &origin, const Vector &velocity, float fuseLeft, const char *why );
	void Spawn( void ) override; void Precache( void ) override;
	void GrenadeTouch( CBaseEntity *pOther );		// D7
	void GrenadeThink( void );				// fuse (dmgtime), water damping, rest detection + TFGREN rest
	float BlastRadius() const override; int BlastDamageBits( int bits ) const override;
	void BounceSound( void ) override;
	DECLARE_DATADESC();
private:
	int m_iWeaponId; Vector m_vecReleaseOrigin; float m_flNextBounceSound; int m_iBounces;
};
// server/ggrenade.h: CGrenade gains   virtual float BlastRadius() const;   virtual int BlastDamageBits( int bits ) const;   (D8)
// server/player.h / player.cpp:
bool TF_ReleaseLiveGrenade( const char *why );		// Killed, before PackDeadPlayerItems (D10)
BOOL m_fTfSwitchDeferred;				// D16, saved; sent in clientdata_t.vuser3.y; cleared with m_pTfPendingItem
// TF_DoSwitchRequest: RequestIn.activeBusyLeft = TF_ContextOf( active )->BusyAnimLeft(); Request::Defer -> m_pTfPendingItem = target, m_fTfSwitchDeferred = TRUE, TFSWITCH defer
// ItemPostFrame (before the weapon runs): tf_weapon_switch::DeferDue -> clear the flag, StartHolster path of P15p (TFSWITCH defer-due, holster-start)
// TF_GiveWeapon: the grenade branch (tf_grenade::DecideGive); DropPlayerItem / TF_DropKey*: the whole stack, refused while busy
// server/gamerules/gamerules.cpp CanHavePlayerItemDefault and server/weapons.cpp CWeaponBox::Touch: tf_grenade::DecidePickup for a grenade (D9)
```

### 4.5 Other shared changes

- `tf_weapon_registry`: `WeaponClass::Grenade` (+ `WeaponClassName` "grenade"), column `bool grenadeAnims = false`, the M61 row
  `{ M61_CODE, "weapon_m61", WEAPON_M61, "M61", M61_TRIGGER_MODES, WeaponClass::Grenade, M61_P_MODEL, M61_WEIGHT_KG, -1, M61_HOLD_EXT, false, M61_GRENADE_ANIMS }`; test-build rows for D13.
- `tf_weapon_anim`: `GrenadeRole`, `GrenadeRoleLabel`, `GrenadeAnimSet ResolveGrenade( hdr )`, `GrenadeMissingMask`, `GrenadeMissingLabels`.
- `CBaseWeaponContext`: `bool UsesGrenadeAnims() const`; `HolsterLength` / `StartHolster` take the grenade `holster` for such a row.
- `tf_loadout`: Grenade rule `{ Slot::Grenade, 3, true, false, 0, "Grenade" }`.
- `tf_ammo`: field `bool isGrenade = false`; row `{ 26, "m61", "M61 grenade", M61_MAX_CARRY, nullptr, 0, nullptr, nullptr, TF_AMMO_SPRITE( "m61" ), "HEGrenade", true }` (test-build rows 29-31).
- `tf_carry`: DefaultCarry row `WEAPON_M61 -> 1`.
- `tf_armoury`: `{ 15, "weapon_m61", "HE Grenade" }` (appended; Q-G13).
- `tf_player_anim`: a `Grenade` set (no reload pose). `tf_weapon_pose::GrenadePoseSequence( hdr, armed )` ("idle_armed" / "idle").
- `tf_weapon_data` (client): no back row for `Grenade`.
- Bots: `tf_bot_combat::RateWeapon` returns 0 for `Grenade`; the bot weapon choice skips it.
- `client/weapon_predicting_context.cpp`: the `WEAPON_M61` (and test-build dev) context factory lines.
- `CWeaponPredictingContext` / `HandleWeaponSwitch` (D16): read `vuser3.y` (deferred), pass `activeBusyLeft` to `OnRequest`, handle `Defer`, and run `DeferDue` each
  command before the weapon, exactly as the server.
- Bots: `tf_bot_combat::RateWeapon` gets a `Grenade` entry (0 today; future bot grenade task).

## 5. Tests to define

All self-tests and test commands are compiled only in the test build (`TF_DEV_TESTS`). Every branch of `tf_grenade` is covered.

### 5.1 Client self-tests: new suite `client/tf_grenade_selftest.cpp` (console `tf_grenade_selftest`)

- `TestGrenadeTable`: every row `IsValid`; slots in 1..3; `maxCarry <= kMaxPerSlot`; ids and ammo names unique; `HudPosition` unique per id and < 16;
  the M61 row = slot 1, max 2, fuse 4.0, radius 590.55 (+-0.1), damage 250; `DefFor( WEAPON_M61 )` found, `DefFor( WEAPON_AK47 )` null; `IsValid` false for
  slot 0 / 4, max 0 / 3, fuse 0, radius 0, throwPower 0 / 1.5; the M61 throwPower is 1.0.
- `TestThrowPhysics`: `MaxThrowSpeed()` = 871.8 (+-0.5); `FlatRange( MaxThrowSpeed(), 45, kRealGravity )` = 1968.5 (+-1); for every elevation -80..80 step 1 and
  `FlatRange <= kMaxThrowRange`; `LaunchVelocity` with a 300 u/s forward player velocity is still `<= MaxThrowSpeed()`;
  `LaunchPitch` clamps -89 -> -80 and adds the loft; `GravityScale( 800 )` = 0.4826, `( 0 )` = 1, `( -5 )` = 1.
- `TestBounce`: head-on wall at 800 u/s -> normal out = 0.45 x 800 back, tangential 0; 30 degree glancing hit keeps 0.70 of the tangential part and reflects 0.45 of
  the normal; floor uses 0.30 / 0.80; a stronger throw bounces back further (out speed grows with in speed); `RollAvelocity( 0 )` = 0, large -> capped 1080.
- `TestBlastFalloff`: `BlastDamageAt` 0 -> 250, 295.3 -> 125 (+-0.5), 590.55 -> 0, 1000 -> 0, negative -> 250, NaN -> 250.
- `TestGrenadeCarryRules`: `DecidePickup` every branch (other type -> Refuse; same type held 1 / 2 with offered 1 / 2 -> AmmoOnly 1 / Refuse; empty slot offered 2 /
  3 -> Take 2 / 2; offered 0 -> Refuse); `DecideGive` every branch (none -> GiveNew; 1 of max 2 -> AddOne; 2 -> IgnoreFull; other type -> DropOtherThenGive).
- `TestGrenadeStep` (pure state machine): Idle + Fire -> StartPullPin; Idle + Fire with count 0 -> None; PinPulling with time left -> no change even if released;
  PinPulling ends with Fire still held -> Armed; released during pullpin -> Release at its end; Armed + Fire released -> Release; IN_ATTACK2 is not an input
  (nothing starts or releases on it); Throwing ends with count >= 1 -> StartDraw, with 0 -> Retire; with `switchDeferred`: count >= 1 -> StartHolster (no
  draw), 0 -> SwitchNow; Drawing ends -> Idle; `BusyLeft` 0 in Idle, the phase time in PinPulling / Throwing / Drawing, large in Armed; `PackNet` / `NetState`
  round trip, an invalid raw and the reserved `Cooking` -> Idle.
- `TestSwitchDefer` (pure `tf_weapon_switch`, D16): with `activeBusyLeft` 0 every existing `OnRequest` case gives the same answer as before (guns unchanged);
  How::Holster, nothing pending, busy 0.5 -> Defer; How::Instant, busy 0.5 -> SwitchNow; pending + the same target -> Ignore, + another -> Retarget, + the
  weapon in hand -> CancelHolster; `DeferDue` true only with a pending id, the flag set and busy <= 0; `RequestName( Defer )` = "defer".
- `TestGrenadeAnimSet`: `GrenadeRoleLabel` of the five roles; `ResolveGrenade( nullptr )` all -1; on the installed `v_m-61.mdl` (SKIP when not installed) all five
  are found (`GrenadeMissingMask == 0`), lengths `pullpin` 1.463, `throw` 0.933, `draw` 1.0, `holster` 2.733 (+-0.01); the gun set's `MissingMask` is not applied
  to it.
- `TestM61Context` (a client `CM61WeaponContext` driven frame by frame, the `AugSim` pattern, ammo in the predicted state):
  - item info: slot 3, position 0, `WEAPON_NOCLIP`, ammo `m61`, max 2, flags include `SELECTONEMPTY` and `EXHAUSTIBLE`; chamber false; shells false; weight 0.45; no
    accuracy profile; `UsesGrenadeAnims()` and not `UsesNamedAnims()`; range 0 / 0 RPM; sustained values are the defaults (exempt by construction).
  - count 2: Fire 0.05 s -> `pullpin` sent; release; `throw` at the pull-pin end, count 1, then `draw`, then Idle; repeat -> count 0 and the retire action.
  - Fire held 3 s: stays Armed (no fuse runs, Q-G2); released -> one release. Fire2 pressed or held in Idle and in Armed: nothing happens (secondary unused).
  - `CanHolster()` true in every state; `BusyAnimLeft()` > 0 during draw, pullpin, Armed and throw, 0 in Idle; `HolsterLength()` = the `holster` length (fallback
    2.733 when the model is unreadable).
  - Queued switch through the real client prediction (`HandleWeaponSwitch`, the P15p pattern): a USP request during `pullpin` is deferred (no holster, the
    pullpin plays on); Fire released -> `throw` plays to its end, then `holster`, then the USP draws; a request during `draw` holsters at the draw's end; a request
    in Idle holsters at once (as P15p); a second request while deferred retargets; reselecting the grenade cancels it; a deferred switch after the last grenade is
    thrown selects the requested weapon (not the next best).
  - `WriteNetExtra` / `ReadNetExtra` round trip of state and time left.
- `TestGrenadeRegistry`: the M61 row (code `m-61`, `weapon_m61`, id 34, `M61`, `Grenade`, `M61_P_MODEL`, 0.45 kg, no last-shot, hold `grenade`, `grenadeAnims`, not
  `namedAnims`); no row has both columns; `WeaponClassName( Grenade )` = "grenade"; `RateWeapon( Grenade, ... )` = 0; `tf_muzzle_flash` has no grenade scale;
  `HidesCrosshair( Grenade )` false; the armoury item 15 maps to `weapon_m61`; `tf_ammo::ByName( "m61" )` id 26, max carry 2, `isGrenade`; `tf_carry::DefaultCarryFor( 34 )` = 1;
  `tf_loadout::GetSlotRule( 3 )` = Grenade, max 3, droppable, not dropped on death.
- `TestGrenadeModelsComplete`: every `grenadeAnims` row's installed v_ model has the five names (SKIP when not installed), the companion of `TestMigratedModelsComplete`.
- `TestGrenadePose`: `GrenadePoseSequence` on the installed `p_m-61.mdl`: armed -> `idle_armed`, not armed -> `idle`; null header -> 0.

### 5.2 Server self-test `tf_test_grenade <client#> [stage]` (`server/game.cpp`, test build only)

Every line is `TFGRENTEST <single-player|multiplayer>: ok|FAIL <what>`, ending in `PASS` / `FAIL`; run in SP **and** MP.

- **(no stage), synchronous:** strip, then:
  - `give m-61` -> count 1, selected; `give m-61` -> 2; `give m-61` -> still 2, console `already at max carry (2)` (the requirement).
  - give `dev-grenade-2`, `dev-grenade-3` -> three grenade weapons in HUD slot 3, positions 0 / 4 / 8; `give dev-grenade-1` (slot 1 taken by the M61) drops the M61 stack
    in a box with 2 and gives dev-grenade-1 (Q-G6); touching that box is refused (other type, Q-G7); give back `m-61` restores the M61 (dev-grenade-1 dropped).
  - Pick-up: with 1 M61 carried, a box of 2 gives 1 and keeps 1; with 2 carried it is refused; with none, it gives 2.
  - Drop the active M61 (G tap path) while a USP and dev-grenade-2 are carried: the box holds the M61 with **2**, the player keeps the USP and dev-grenade-2 and the next best weapon is in hand (P14z parity).
  - Armoury item 15 gives one M61 and is refused at 2.
  - Queued switch (D16): put the M61 in PinPulling / Armed / Throwing / Drawing (test hook) and request the USP: `TFSWITCH defer` each time, the grenade animation
    is not cut, `holster` starts when it ends (Armed: after the scripted release and its `throw`), then the USP is in hand; Idle: the holster starts at once; a USP
    request in the middle of an AK-47 reload still holsters at once (guns unchanged).
  - Death with the pin out: Armed + `tf_test_kill` -> one live `CPlayerGrenade` exists near the body with fuse 4 (+-0.05), the count went from 2 to 1 before the strip; death with the pin in -> no live grenade.
  - Projectile spawn: a forced throw facing a wall 8 u away spawns on the player's side of the wall.
  - Explosion: a `tf_test_grenade_dummy` target (or a spawned NPC) at 0, 7.5 m and 16 m from a forced detonation takes about 250, about 125 and 0 damage; one behind a wall takes 0; a killed NPC is not gibbed and its corpse lies on the floor (`TFNPC corpse` rest line).
- **Stages for live runs:** `setup [count]` (strip, give USP + M61 x count + dev grenades), `throw [pitch]` (aim and release from script, logs the `TFGREN rest dist=` of the projectile), `armed` (pull the pin and hold), `report` (state, counts, live projectiles with fuse left).

### 5.3 Existing tests that must change (confirmed by the human 2026-12-05)

| Test | Change | Why |
|---|---|---|
| `client/tf_weapons_selftest.cpp:301` (`GetSlotRule 3 -> Grenade, max 4`, `!g->droppable`) | max **3**, droppable **true** | D9 / D10: three grenade slots, the drop command drops a grenade stack |
| `client/tf_weapons_selftest.cpp:307` (`CanCarry( 3, 3 ) Allow, ( 3, 4 ) Deny`) | `CanCarry( 3, 2 )` Allow, `( 3, 3 )` Deny | max 3 |
| `client/tf_weapons_selftest.cpp:694` (`DecideGive( 3, 3 ) Give, ( 3, 4 ) RemoveThenGive (not droppable by G)`) | `DecideGive( 3, 2 )` Give, `( 3, 3 )` DropThenGive | droppable; the grenade branch of `TF_GiveWeapon` normally decides first (D9) |
| `TestChamberRule` (`:2555`) | add the M61 context; the exception list becomes M3, XM1014, Colt Python, C4 **and every `Grenade` class weapon** | grenades have no magazine (Q-G14 b) |
| `client/tf_weapons_selftest.cpp:207-212` (ammo integrity: every row has an `ammo_` pickup) and `:561` (`tf_ammo::Count() == 10`) | grenade rows (`isGrenade`) are exempt from the `ammo_` pickup check; count **11** (real build) | D3: a grenade is its own pick-up |
| Registry-count lists `:2529` (P13m source), `:2577` (chamber), `:2616` (P15x RPM table), `:3498` (P14p empty), `tf_player_anim_selftest.cpp:966` (hold ext) | add the M61 context (and the dev grenades in the test build) | "a new weapon must be added here" (additive) |

If the developer finds another existing assertion that a grenade breaks, they stop and ask.

### 5.4 Evidence runs (test build `TF_EXPECT_KIND=test`, worktree dist, `run.bat` 1600x900, no mouse capture)

A new generated test map **`tf_grenadetest`** (`scripts/maps/gen_grenadetest_map.py` -> `content/tactical-force-src/maps/tf_grenadetest.map`, pattern
`gen_eyetest_map.py`, built with `scripts\build-maps.bat tf_grenadetest`): a lit flat hall 2600 x 700 u with a floor stripe every 5 m (197 u) to 60 m, an end
wall, a wall at 45 degrees, stairs and a 64 u ledge, an `armoury_entity` item 15, `info_player_start` x2 and `info_player_deathmatch` x4.

1. **SP** `scripts\run.bat x64 +developer 2 +map tf_grenadetest`: `tf_test_grenade 1` -> PASS; `tf_grenade_selftest` 0 failed. Throw Long at pitch -35 (45 degrees
   launch) on the flat floor: `TFGREN rest`/first-impact distance about 50 m and never more over 10 throws at assorted pitches (looking down: shorter). Fire2 does nothing. Screenshots /
   a short video: the grenade spins in flight, rolls on the floor, a head-on throw at the end wall bounces back a few metres, a glancing one slides on along the wall.
   4 s from the release to `TFGREN explode`. Key 4 cycles M61 -> dev-grenade-2 -> dev-grenade-3 -> M61. A switch pressed during `pullpin` / `throw` waits for the animation, then `holster` plays and the new weapon draws (`TFSWITCH defer` / `defer-due`). G drops
   the stack of 2; picking it up gives 2. Death with the pin out (`tf_test_kill`): the grenade falls by the body and explodes 4 s later. An NPC killed by a grenade on
   the stairs and on the ledge edge lies on the floor (side screenshots: the NPC corpse rule).
2. **MP** listen server `+maxplayers 4 +map tf_grenadetest` and a second client: `tf_test_grenade 1` and `2` -> PASS on `multiplayer`. Client 2 throws: its
   predicted `pullpin` / `throw` match the server's `TFGREN` lines, no double or missing throw; host's view shows client 2's grenade in flight and the explosion;
   client 2 killed by the host's grenade credits the host. Client 2 drops a stack of 2, the host (holding 1) picks up 1 and 1 stays in the box. A bot walking over a
   grenade box never puts it in hand.
3. **Real build smoke** (`scripts\build-game.bat x64`) SP and MP: `give m-61`, throw, explosion; `tf_test_grenade`, the dev grenades and `tf_dev_grenade_fuse` do not
   exist; no `Host_Error`.
4. Every self-test suite reports 0 failed and keeps its counts (plus the new ones).

## 6. Files to create / change

Fork (`game/primext`):

| File | Change |
|---|---|
| `game_shared/weapons/tf_grenade.{h,cpp}` | **new**, 4.1 |
| `game_shared/weapons/tf_grenade_weapon.{h,cpp}` | **new**, 4.2 |
| `game_shared/weapons/m61.{h,cpp}` | **new**, 4.3 |
| `game_shared/weapons/tf_dev_grenade.{h,cpp}` | **new**, D13 (whole file under `TF_DEV_TESTS`) |
| `server/tf_player_grenade.{h,cpp}` | **new**, `CPlayerGrenade` (4.4) |
| `server/weapons/weapon_m61.{h,cpp}` | **new**, `CM61` (+ `server/weapons/weapon_tf_devgrenade.{h,cpp}`, test build) |
| `server/ggrenade.{h,cpp}` | `BlastRadius` / `BlastDamageBits` (D8) |
| `server/player.{h,cpp}` | `TF_ReleaseLiveGrenade` in `Killed`; grenade branch of `TF_GiveWeapon`; grenade drop (whole stack, refused while busy) |
| `server/gamerules/gamerules.cpp`, `server/weapons.cpp` (`CWeaponBox::Touch`) | `tf_grenade::DecidePickup` for grenades |
| `server/game.cpp` | `tf_test_grenade`, `tf_dev_grenade_fuse` (test build) |
| `game_shared/weapons/tf_weapon_registry.{h,cpp}`, `tf_weapon_anim.{h,cpp}`, `tf_loadout.cpp`, `tf_ammo.{h,cpp}`, `tf_carry.cpp`, `tf_armoury.cpp`, `tf_player_anim.cpp`, `tf_weapon_pose.h` | 4.5 |
| `game_shared/weapon_context.{h,cpp}` | `UsesGrenadeAnims`, grenade holster in `HolsterLength` / `StartHolster`, `virtual BusyAnimLeft()` (0) |
| `game_shared/weapons/tf_weapon_switch.{h,cpp}` | `Request::Defer`, `RequestIn::activeBusyLeft`, `DeferDue` (D16) |
| `server/player.{h,cpp}` (switch), `server/client.cpp`, `client/weapon_predicting_context.{h,cpp}` | `m_fTfSwitchDeferred` (saved), `clientdata_t.vuser3.y`, the Defer / DeferDue handling on both sides (D16) |
| `game_shared/bot/tf_bot_combat.cpp`, the bot weapon choice | skip `Grenade` |
| `client/weapon_predicting_context.cpp`, `client/tf_weapon_data.cpp` | context factory; no back row for `Grenade` |
| `client/tf_grenade_selftest.cpp` (**new**), `client/tf_weapons_selftest.cpp`, `client/tf_player_anim_selftest.cpp` | 5.1, 5.3 |
| build lists (the `CMakeLists.txt` that list the other `tf_*.cpp` / weapon files) | the new files in both DLLs as needed |
| `TACTICAL_FORCE.md` | new section "Player grenades (P15ac)": slots, carry, throw and units, bounce, fuse, explosion, death release, drop / give / pick-up, animation set, logs, tests |

hl repository:

| File | Change |
|---|---|
| `content/tactical-force/data/weapons/weapon_m61.json` | **new**, `ground` row only (D12; started with `tf_dev_groundweapon_start m-61 save`, tuned on screenshots) |
| `content/tactical-force/sprites/weapon_m61.txt` | **new**, HUD sprite list (pattern `weapon_c4.txt`) |
| `content/tactical-force/tactical-force-cs.fgd` | item 15 -> `"weapon_m61 (CS HE Grenade) [TF]"`; header comment: item 15 M61 added to the kept items and `weapon_m61` noted; CRLF kept |
| `scripts\import-dev-assets.bat` | `call :skin m-61`; the sound lines of Q-G15; the ammo / HUD icon sprite for `m61` (from the CS install's HE grenade HUD sprite unless the human gives one) |
| `scripts/maps/gen_grenadetest_map.py` (+ `scripts/maps/tests/test_gen_grenadetest_map.py`), `content/tactical-force-src/maps/tf_grenadetest.map` | **new**, 5.4 |
| `plans/.../p15ac-player-grenades/{implementation-plan.md, evidence/}` | developer |
| `CLAUDE.md` + the three agent wiring blocks | the Q-G14 bullets (approved 2026-12-05): grenade 5-animation set, grenades as no-chamber exceptions, "New grenade type" checklist; the same text in all four |

No back-weapon row (the M61 is not a Primary). No `w_` model.

## 7. Database, API, environment variables

- **Database changes:** none (no database).
- **API changes:** none. Network: no delta change (the grenade state rides in the weapon's existing `WeaponNetExtra` fields; the projectile uses the
  existing ground tag in `iuser2`; weapon id 34 and ammo id 26 fit the current widths).
- **Environment variables:** none. `tf_dev_grenade_fuse` is a test-build console variable.

## 8. Risks

- **R1 ammo ids.** Only 26-31 are free of `MAX_AMMO_SLOTS` 32; the M61 takes 26 and the test build's dev grenades 29-31, leaving 27-28 for real types in a
  test build. The fifth real type (or a fourth with the dev rows) needs the dev rows moved or `MAX_AMMO_SLOTS` raised (a network / HUD change). Fine for this task.
- **R2 known issue: the holster pop.** `holster` starts from the pin-out pose, so a holster from `idle` jumps to that pose on its first frame (Q-G4; not
  addressed by the human, 2026-12-05). The throw-frame pin sound (Q-G15) is model content too; the code plays what the model holds. A re-cut model fixes both
  with no code change.
- **R5 future work kept open:** Fire2 cooking (reserved `Cooking` state, `fuseLeft` argument, empty `SecondaryAttack`), bots throwing grenades (`RateWeapon` /
  weapon choice gate), the other grenade types (one table row and header each).
- **R3 prediction of the count** relies on `vuser4.y` for the active weapon only; a grenade thrown and the next one drawn in the same frame is covered by
  the state machine (the draw waits for the throw to end).
- **R4 bounce feel** depends on constants judged by eye; the pure model keeps the 50 m cap independent of them (bounces only lose speed).

## 9. Done when

- Test and real x64 builds are clean; `tf_grenade_selftest` and every other suite report 0 failed (5.3 changes applied only after confirmation).
- `tf_test_grenade` passes in SP and MP; the 5.4 evidence (logs, screenshots, the NPC corpse side shots) is under `evidence/`; the real-build smoke runs.
- FGD, ground row, `import-dev-assets.bat`, `weapon_m61.txt` and `TACTICAL_FORCE.md` updated; fork PR merged and tagged; hl PR bumps the gitlink.
- Conventions met: SP/MP parity incl. the multi-item cases, test-only code under `TF_DEV_TESTS`, `TF...` logs in both builds, real units, no `w_` model.
