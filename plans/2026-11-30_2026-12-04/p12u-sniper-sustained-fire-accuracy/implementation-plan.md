# P12u - sustained-fire accuracy: a weapon never keeps its accuracy while the player keeps shooting

## Human request (verbatim)

"make developer remember that the sniper rifle never preserve its accuracy when user keeps shooting. In CBasePlayerWeapon, define a property which is about min accurracy (percentage, range from 0 - 100), and a property for accuracy drop and accuracy stable time, 100% of accuracy means the bullet will go straight to the end of center crosshair, accuracy drop means how many percentage of accuracy will decrease after a shot. Accuracy stable time is the time when user is stand still to restore to max accuracy (100%), couching will make it faster by 20%. For ar-10, the accuracy drop will be 5% per shot"

Follow-up from the human, 2026-11-30 (relayed by the launcher), which replaced the launcher's first defaults: "by default weapon will loose its accuracy by 1% and default min accuracy will be 70% (except the weapons I mention before). The time to restore accuracy is 1.5 second"

No product-owner description or architect design exists for this task (the human: "I only care about the final result, so keep working"; the launcher authorised skipping both stages and the approval stop). Separate fork PR + tag + hl PR (P12t and P12v are separate PRs).

## Interpretation and decisions (launcher defaults plus the developer's choices)

| Topic | Decision |
|---|---|
| Where the properties live | `CBaseWeaponContext` (game_shared/weapon_context.h): the shared, client-predicted base that the server `CBasePlayerWeapon` wraps (`CBasePlayerWeapon` itself only forwards to it, so a property there could not be predicted). `m_flMinAccuracy`, `m_flAccuracyDrop`, `m_flAccuracyStableTime`, `SetSustainedAccuracy( min, drop, stable )` (clamps), `GetSustained()`. |
| Defaults (every weapon) | min 70 %, drop 1 point per shot, stable time 1.5 s (1.2 s crouched). Pistols, shotgun, rifles, FAMAS, AUG A2 and AWP all use them. The AWP gets no custom value (human). |
| AR-10 | drop 5 per shot; min accuracy 70 and stable time 1.5 are the defaults, set explicitly in the constructor from constants in `ar10.h` (`AR10_MIN_ACCURACY` / `AR10_ACCURACY_DROP` / `AR10_ACCURACY_STABLE_TIME`) and a row of `tf_accuracy::SustainedFor` (the HUD, which has no context when `cl_lw 0`); a self-test checks both agree. |
| Current accuracy | `tf_accuracy::State::sustained`, percent, starts at 100. A new or picked-up weapon is 100 (`MarkRested`). Holster, deploy and reload do not reset it (no switch-to-reset exploit); only time standing still restores it. |
| Per shot | The shot is fired with the value before its own drop (the first shot of a rested weapon has zero spread from this term), then `sustained = max( min, sustained - drop )`, quantised to 0.01. |
| Per trigger pull | The drop is applied once per `ConsumeShotSpread`: one M3 volley (8 pellets) and one FAMAS burst (3 rounds) cost one drop. |
| Spread | added = `kSustainedMaxSpread` (0.10) x ( 1 - sustained / 100 ), on top of every existing term (movement, jump, crouch, Settle, Rifle, M3 cone). 100 % = exactly 0. At the 70 % floor +0.03. One tuning constant (`kSustainedMaxSpread`, or `Sustained::maxSpread` per weapon). It is a new constant rather than the A1 `kAccuracyRefSpread` 0.25, which would add +0.075 at the floor to every weapon. Integrated into the existing model: `NextSpread` / `ConsumeShot` gain an optional `const Sustained *` argument; the P10b crosshair gets it through `LocalNextSpread` (the dynamic crosshair opens as accuracy is lost). |
| Recovery | Linear: the whole range min -> 100 takes the stable time. Only while the player is on the ground below 10 u/s (`kStillSpeed`); moving or being in the air PAUSES it (decision: pause, not reset). Crouching (still) uses 0.8 x the stable time. Not during the first 0.3 s after a shot (`kRecoveryHold`): without it the AR-10 at its 0.25 s cycle recovers exactly what it loses (5 points = 0.25 s x 20 points/s) and would never lose accuracy, against the human's rule. So a full recovery takes 0.3 s + the stable time after the last shot. |
| Networking | `weapon_data_t::m_fReloadTime` (an unused field, stock delta `DT_FLOAT 16 bits x100`, 0 to 655.35), sent with a +0.004 bias (the delta encoder truncates) and re-quantised on the client; `0` (never sent) reads as 100. `cl_lw 0`: the `TFAccuracy` user message grows from 8 to 10 bytes (the sustained value x100). Recovery is stepped beside `AdvanceAge` on the server (`UpdateWeaponTimers`), in client prediction (`UpdateWeaponTimers`) and in the HUD sample (`LocalNextSpread`). Verified: client and server `TFSPREAD` lines agree exactly (E2, E4). |
| Logs | `tf_spread_log` / `tf_spread_debug` lines end with `sust=`. |

Not done: no FGD change (no new weapon), no engine change, no `delta.lst` change (the field is already in the stock list).

## Changes

Fork `redplane/PrimeXT`, branch `tf/p12u-sniper-sustained-fire-accuracy` from `tf-base-44`, tag `tf-base-45`:

| Path | Change |
|---|---|
| `game_shared/weapons/tf_accuracy.{h,cpp}` | `State::sustained`, `Sustained`, constants, `MakeSustained`, `SustainedFor`, `SustainedSpread`, `IsStill`, `NoteSustainedShot`, `AdvanceSustained`, `QuantizeSustained`; `NextSpread` / `ConsumeShot` optional argument; `MarkRested` resets it |
| `game_shared/weapon_context.{h,cpp}` | the three properties, `SetSustainedAccuracy`, `GetSustained`; `ConsumeShotSpread` passes it; message and log |
| `game_shared/weapons/ar10.{h,cpp}` | AR-10 constants and constructor override |
| `server/player.cpp`, `server/client.cpp`, `server/user_messages.cpp` | recovery step, `m_fReloadTime` out, message size 10 |
| `client/weapon_predicting_context.cpp` | recovery step, read and write `m_fReloadTime`, message read, `LocalNextSpread` |
| `client/tf_accuracy_selftest.cpp`, `client/tf_trigger_selftest.cpp` | new tests |
| `client/crosshair_selftest.cpp` | one line in a test helper (below) |
| `TACTICAL_FORCE.md` | section "Sustained-fire accuracy" |

`hl`, branch `features/p12u-sniper-sustained-fire-accuracy`: gitlink -> `tf-base-45`; the "remember" bullet in `CLAUDE.md`, `.claude/agents/developer.md` and `.claude/agents/architect.md` (same text in all three, with the defaults and the sniper rule); this folder.

## Test cases

`tf_accuracy_selftest` `TestSustained` (36 checks): defaults 70 / 1 / 1.5; crouch 1.5 -> 1.2; AR-10 row 5 / 70 / 1.5; USP, AWP and an unknown id use the defaults; 100 % (and above) adds zero spread; 70 % -> 0.03, 0 % -> 0.10 and below clamps; linear; `MakeSustained` clamping (min, drop, stable); first AR-10 shot has no sustained spread then 95; -5 per shot to the 70 floor in six shots; the floor holds; at the floor the next spread is +0.03; `NextSpread` without the argument is unchanged; min 100 or drop 0 keeps 100; default drop 1: 12 shots -> 88, floor 70, quantisation; recovery linear (0.75 s -> 85, 1.5 s -> 100), never above 100, crouch 1.2 s full / 0.6 s -> 85 vs standing 82, moving pauses and keeps the value, 10 u/s / crouch-walk / air pause, below 10 u/s counts as still, the 0.3 s hold after a shot (0.25 s nothing; a step straddling it counts the part beyond), a value below a raised floor is lifted, stable time 0 recovers at once, a non-positive step is ignored; AR-10 eight shots at 0.25 s standing end below 80 and 1.9 s of rest restores 100; the x100 / 0.004-bias network round trip over the whole 0 to 100 range; the term on the Fixed (M3) and Pistol (USP) kinds; one `ConsumeShot` (one M3 volley) drops once.
`tf_trigger_selftest` `TestSustainedContext` (9 checks): context defaults for USP, AWP, M3; the AR-10 override; the registry equals the context properties (AR-10, USP); `SetSustainedAccuracy` clamps both ends; an AR-10 context fires 13 shots 100 -> 95 -> ... -> 70 floor; a FAMAS three-round burst drops once (99).

## Existing tests touched

Per the human's instruction ("the human's defaults are the authority"): one test helper changed, no expectation changed.

- `client/crosshair_selftest.cpp` helper `Sample()` builds a `LocalAccuracySample` with `memset( 0 )`, which left `state.sustained` at 0 (a weapon with no accuracy left); the new term then added +0.03 to the FAMAS ("rest spread Full-Auto 0.014, Semi 0.004, Burst 0.004") and AUG ("the rest spread is 0.004 ...") rest-spread checks. The fix is one line in the helper, `s.state.sustained = 100.0f` (a fresh weapon), so both checks keep their values. No P10a, P12g, P12m or other expectation needed changing: the Profile-level functions are unchanged when no `Sustained` is passed, and the existing context simulations do not measure spread.

## Database / environment

No database. No new environment variables. The existing `weapon_data_t::m_fReloadTime` field is reused (documented in `TACTICAL_FORCE.md`).
