# P15bj.1: no sprays (Customize without the spray image; the spray does nothing in game): plan and result

The human's request (2026-12-15, relayed by the coordinator): "In customize menu, remove spray paint image, we will not support this feature."
Scope given: (1) remove the spray image and its colour button from Customize, lay out the rest cleanly; (2) players cannot spray in SP or MP
(the impulse does nothing, no custom logo is sent or used), the Controls list has no spray entry; engine untouched; (3) if (2) is risky, do (1) only.
(2) turned out small and server-side, so both were done.

Fork branch `tf/p15bj1-remove-spray` from `tf-base-243`, redplane/PrimeXT#245 (merged, tag `tf-base-244`); hl branch `features/p15bj1-remove-spray`; worktree `D:\big-projects\hl-wt\p15bj1`.
P15bi was taken on main and P15bh is used on main and in another session's uncommitted plan, hence P15bj.

## Changes (fork)

| File | Change |
|---|---|
| `menu/tf_customize_menu.cpp` | spray image, logo list, colour button and colour picker removed (and the logo writing on Done); one column: Player name, then Crosshair (Type, Color, Size), the preview beside the rows |
| `menu/tf_menu_hooks.cpp` | at menu start a stale `logos/remapped.bmp` / `.png` (the file the old screen wrote and the engine uploads as the player's logo) is deleted, log `TFSPRAY removed stale ...` |
| `server/player.cpp` | `impulse 201` refused (log `TFSPRAY refused player=<n> (sprays are not supported)`), `CSprayCan` removed; shared player code, so SP and MP alike |
| `server/client.cpp` | `PlayerCustomization` ignores an uploaded logo (`t_decal`: no custom decal frames, log at developer level); the `player/sprayer.wav` precache removed |
| `game_dir/gfx/shell/kb_act.lst`, `kb_def.lst` | the "Spray logo" Controls row and the default J bind removed |
| `TACTICAL_FORCE.md` | the Customize bullet and a "No sprays" bullet |

## What stays in the engine (not changed)

The engine uploads `logos/remapped.bmp|png` from the game folder as the player's custom decal when the file exists and registers the cvars
`cl_logofile`, `cl_logocolor`, `cl_logoext`. Nothing in our code writes that file any more and the menu deletes a stale one at start; an
upload that still happens (a file put there by hand) is ignored by the server, and nothing can paint it because the impulse is refused.
A player's own `config.cfg` may still bind a key to `impulse 201`; it does nothing.

## Results

- Test build and real build x64 clean.
- Customize: `items=Done|Player name|Crosshair|Type|Color|Size|Preview` (`evidence/customize-screen-no-spray.jpg`).
- Stale logo: a planted `logos/remapped.bmp` is removed at menu start (`TFSPRAY removed stale logos/remapped.bmp`).
- Spray key: `impulse 201` in SP and MP (listen server) logs `TFSPRAY refused player=1` each time, no decal, no sound (`evidence/log-spray-and-selftests.txt`,
  `evidence/sp-spray-refused.jpg`, `evidence/mp-spray-refused.jpg`).
- Key lists: the installed `kb_act.lst` / `kb_def.lst` hold no `impulse 201`.
- Self-tests: the 30 client suites in SP and MP give the same counts as P15bh.1 on tf-base-243 (only the pre-existing P13p precache FAIL).
- Real-build smoke: SP de_dust2_cz, `impulse 201` refused, no `Host_Error` (`evidence/log-real-build-smoke.txt`).
