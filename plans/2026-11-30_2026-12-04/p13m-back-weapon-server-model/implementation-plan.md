# P13m implementation plan: the back weapon uses the server's precached model

Approval: pre-approved by the human ("keep working, I only care about the final result"); the architect's section 7 defaults are accepted
(`weaponanim` at 12 bits; id 0 when the model cannot be resolved; no model path in the JSON; no client-side preloading).
Design: `architecture-design.md` (same folder). Depends on P13l (`tf-base-62`). Result: `tf-base-63`.

## Changes

Fork `game/primext`, branch `tf/p13m-back-weapon-server-model` from `tf-base-62`, PR into `master`, tag `tf-base-63`:

- `game_dir/delta.lst`: `weaponanim` 12 bits in `entity_state_player_t`, after `playerclass`.
- `game_shared/weapons/{ar10,aug_a2,awp,colt_python,dragunov,famas_g2,hk_usp,m3,mp7,p90}.{h,cpp}`: `<W>_P_MODEL`, `PlayerWeaponModel()`,
  `Deploy` uses the macro. (The dev primary inherits the USP override.)
- `game_shared/weapon_context.h`: `virtual const char *PlayerWeaponModel() const`.
- `game_shared/weapons/tf_weapon_registry.{h,cpp}`: `playerModel` (last field).
- `game_shared/weapons/tf_back_weapon.{h,cpp}`: `DecideDraw`, `DrawSkipName`, `OnceFlags`, `ModelIndexCache`, `kModelIndexBits`, `kMaxModelIndex`.
- `server/weapons/weapon_*.cpp` (ten weapons and the dev primary): `PRECACHE_MODEL( <W>_P_MODEL )`.
- `server/weapons.{h,cpp}`: `CBasePlayerItem::PlayerWeaponModel()` (virtual, nullptr), the `CBasePlayerWeapon` forward, global `g_tfBackModelIndex`, reset in `W_Precache`.
- `server/player.{h,cpp}`: `CBasePlayer::TF_BackWeaponModelIndex( id )`, `m_iTfBackModelLogged`.
- `server/client.cpp`: `AddToFullPack` sets `weaponanim`; no model gives id 0; the `TFBACK` log line gains `model=<n> <path>`.
- `client/tf_back_weapon_draw.cpp`: `ServerModel( index )` (engine model table), `DecideDraw`, warn-once flags, debug line; the dev tools use the registry `playerModel`; `ModelFor` removed.
- `client/tf_weapons_selftest.cpp`: five new tests (below), called from `WeaponsSelfTest_f`.
- `TACTICAL_FORCE.md`: network contract and the one-source rule.

hl repo, branch `features/p13m-back-weapon-server-model` (base `main`):

- the `game/primext` gitlink to `tf-base-63`;
- this folder (`description.txt`, `architecture-design.md`, `implementation-plan.md`, `evidence/`);
- `plans/2026-11-30_2026-12-04/architecture.md` (P13l and P13m notes);
- `CLAUDE.md`, `.claude/agents/architect.md`, `.claude/agents/developer.md`: the one-sentence addition to the "New Primary-slot weapon" convention.
- NOT committed: the untracked `p13j-weapon-shot-push/` folder.

## Test cases (in-game self-tests, `TF_DEV_TESTS`, command `tf_weapons_selftest`)

- `TestBackDrawDecision`: every `DecideDraw` branch (ids 0/-1/32, indices 0/-1/4096, 4095 boundary, no placement, not loaded, not studio, valid) and the check order; `DrawSkipName`.
- `TestBackOnceFlags`: first/repeat, independent keys, `Reset`, out-of-range keys.
- `TestBackModelIndexCache` (counting fake resolver): first call, repeat, cached miss and `newlyMissing`, path swap, `Reset`, invalid id/path/resolver, 63/64 character path, results outside 1..4095.
- `TestBackModelSingleSource`: every registry row's `playerModel` is the runtime path; every context's `PlayerWeaponModel()` equals it; the context count equals `Count()`; the base returns `nullptr`.
- `TestBackModelDelta`: `delta.lst` has `weaponanim` DT_INTEGER >= 12 bits and `playerclass` still 5 bits (SKIP if unreadable).

Smoke runs (evidence): dev build self-tests (all suites, 0 failed); single-player with `tf_backweapon_debug 1` for all eight primaries (server and client index match); listen server with a second client; screenshots right side and behind-right, standing, compared with tf-base-62.

## Existing tests touched

None.

## Database impact, environment variables

None. No new cvars.
