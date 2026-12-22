# P15ce.5: Switching weapons while zoomed drops the zoom before the holster: architecture design

- **Task:** P15ce.5 (`plans/2026-12-21_2026-12-25/p15ce5-scope-off-on-holster/`). No `description.txt`; the requirement is the human's words.
- **Depends on:** none.
- **Branches:** fork `tf/p15ce5-scope-off-on-holster` from the latest `tf-base-N`; hl `features/p15ce5-scope-off-on-holster`.
- **Status: APPROVED** by the human 2026-12-22. No existing test changes. Build order: 3rd.
- **Author:** architect agent, 2026-12-22. Code read at fork `e7d6e1b6` (tf-base-318).

## Requirement (the human's words)

> When I zoomed in the scope and change the weapon, I want to cancel the zoom and see the holster animation before drawing the next weapon, for now,
> it keeps zooming while holstering then play draw animation of the next weapon.

## Goal

The moment a weapon switch starts the holster of a zoomed weapon, the zoom goes (FOV back to normal, scope overlay gone), so the holster animation is
seen; then the next weapon draws as today.

## Findings (code)

- Every scoped weapon (AWP, Scout, Dragunov, AR-10, AUG A3) derives from `CScopedWeaponContext`
  (`game_shared/weapons/tf_scoped_weapon.h:22`) and uses the named animation set (`AWP_NAMED_ANIMS` etc. true), so a switch goes through the P15p
  holster: `StartHolster` plays `holster` / `holster_empty` and the player waits `HolsterLength` (`game_shared/weapon_context.cpp:948-1015`; server
  `server/player.cpp:3520-3528`, `:4197`; client prediction `client/weapon_predicting_context.cpp:109`, `:459`).
- The zoom is dropped only in `CScopedWeaponContext::Holster()` (`tf_scoped_weapon.cpp:72-79`), which runs when the holster wait is **over** and the
  weapon is put away. `StartHolster` does not touch the FOV. While zoomed the view model is hidden by the scope (P12q: the overlay, the blur and the
  hidden view model read the same row), so during the whole holster the player keeps the scope picture and sees no holster animation: the reported bug.
- `StartHolster` (gun path) already calls the virtual hook `OnHolsterStart()` (`weapon_context.cpp:1007`, declared `weapon_context.h:190`), used by
  the tube shotguns to end their reload. During the wait fire, reload and zoom are refused (`TF_StartPendingSwitch` sets `m_flNextAttack`,
  `server/player.cpp:3403-3407`), so the zoom cannot come back before the switch; a cancelled switch redeploys the weapon (`TF_CancelPendingSwitch`,
  `:3409-3428`), and `ScopedDeploy` clears the resume flag.
- A model with no holster animation switches at once and `Holster()` already drops the zoom: unchanged.

## Decisions

| # | Decision |
|---|---|
| D5.1 | `CScopedWeaponContext` overrides `OnHolsterStart()`: when zoomed, FOV 0 and log `TFSCOPE zoom=0 (holster start)`; always `m_fResumeZoom = 0` (a pending re-zoom after a bolt cycle must not fire during the holster). Then `CBasePlayerGun::OnHolsterStart()` (the base no-op, kept for future chaining). Shared code: runs on the server and in client prediction, so the overlay goes on the same frame for the local player. |
| D5.2 | No zoom click (`scopezoom` event) is played for this drop, as for the existing holster and reload drops. |
| D5.3 | A switch cancelled by reselecting the same weapon redeploys it unzoomed (the player zooms again); a deferred switch (grenade busy) is not a scoped weapon. Unchanged otherwise. |
| D5.4 | Bots take the same path (their switches call `StartHolster` too). SP / MP: shared weapon code and both switch paths, identical. |

## Contract

```cpp
// game_shared/weapons/tf_scoped_weapon.h (P15ce.5)
void OnHolsterStart() override;	// zoomed: FOV 0, TFSCOPE "zoom=0 (holster start)"; resume 0
```

## Tests to define

- `server` test build: extend `tf_test_weaponanim` (the P15p holster test) with a scoped stage `scopedholster <weapon>`: give the AWP, zoom
  (`SecondaryAttack`), request a switch to the pistol; expect on the same frame `pev->fov == 0` and `TFSCOPE zoom=0 (holster start)`, then
  `TFWANIM holster w=awp`, then after the holster length the deploy of the pistol; run for `weapon_awp`, `weapon_scout`, `weapon_dragunov`,
  `weapon_ar10`, `weapon_aug` (AUG A3). Also the cancel case: reselect the AWP during the holster: it redeploys with fov 0.
- Evidence (test build, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900): SP map and a listen server with a second client: zoom the AWP, press 2;
  screenshots in the middle of the holster (no scope, the holster pose visible) for the AWP and one other scoped weapon. Real-build smoke run.

## Existing tests that must change

None.

## Files to change (fork)

`game_shared/weapons/tf_scoped_weapon.h`, `.cpp`; the `tf_test_weaponanim` test source (server, test build); `TACTICAL_FORCE.md` (scope section:
the zoom goes when the holster starts).

## Open questions

None.

## Done when

The stage passes for the five scoped weapons in SP and MP; the screenshots show the holster without the scope; clean builds.
