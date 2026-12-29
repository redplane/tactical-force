# P15cs.3: The nemesis sees every human on his minimap: implementation plan

Developer, 2026-12-29. Approved under the human's standing authorisation ("Do it, I only care about the final result"): no stop for approval. Design: `architecture-design.md` (D3.1 - D3.7).

## Extra human requirement (2026-12-29, verbatim)
"Only nemesis knows human position on map, human cannot know nemesis's". Recorded here (description.txt is not edited). It becomes a second, symmetric rule, pinned and guarded:
- **Rule (pure, `tf_radar_rules::MayHoldNemesisPosition( targetLivingNemesis, receiverLivingNemesis )`)**: the position of a living nemesis is in no `TFRadar` message to anybody but a living nemesis (a human alive, dead or spectating, a dead nemesis, any other client).
- **Server guard in `CTFRadar::SendTo`**: every entry added to a message (teammate list, spotted list, heard-shooter list, bomb carrier, tracked list, any later path) goes through one `add` that applies the rule to a player entry; an entry that would break it is dropped and logged `TFRADARNEMESIS leak client=<c> target=<n> path=<teammate|spotted|heard|bomb|tracked> flags=<f>` (once per client, target and path, both builds). The same guard drops the `tracked` list handed to a receiver that is not a living nemesis (`path=tracked`). The audit log must therefore never show a `leak` line.
- **No heard-shooter record of a nemesis shot for a non-nemesis hearer** (`CTFRadar::OnShot`: the hearers of a living nemesis's shot are the living nemeses only), so even a nemesis who fires a gun (`tf_test_give`) leaves nothing on a human's minimap. The nemesis's hand never reaches `TFRadar_OnPlayerShot` (only `FireBullets` calls it).
- Scope: the radar message is the only channel of positions to a minimap; the kill cam and the model culling are separate and untouched (the kill cam only runs after a human died).
- Tests: client `minimap_selftest` `TestNemesisHidden` (truth table), server stages `radar-guard` (a probe hands a human receiver a nemesis in every list: nothing of him is sent, a `probe-leak` line is logged) and `radar-gun` (a nemesis given a gun fires: no human entry), screenshot of a human minimap with a nemesis nearby and no marker.

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15cs3-nemesis-radar` from `tf-base-442`, PR into `master`, merge commit, next tag (checked on the remote).
- `hl`: `features/p15cs3-nemesis-minimap` from `main` (worktree `D:\big-projects\hl-p15cs3`): this plan, evidence, gitlink bump.

## Changes (fork, `game/primext/`)
- `game_shared/tf_radar_rules.{h,cpp}`: `TracksLivingHumans`, `MayHoldNemesisPosition`.
- `server/tf_radar.{h,cpp}`: `tracked` parameter of `SendTo`, the guard in `add`, tracked list in `Think` (living nemesis receiver, living humans), dedup against heard, `TFRADARNEMESIS` change and leak lines, the budget line `TFRADARBUDGET`, `OnShot` filter, test-build accessors (`TFRadar_DevLastSent`, `TFRadar_DevLeakCount`, `TFRadar_DevProbe`), the radar audit knows tracked entries.
- `server/tf_nemesis_test.cpp`: stages `radar`, `radar-human`, `radar-dead`, `radar-classic`, `radar-guard`, `radar-gun` (+ `radar-audit` through `tf_test_radar_audit`).
- `client/minimap_selftest.cpp`: `TestNemesisTracking`, `TestNemesisHidden`.
- `TACTICAL_FORCE.md`: "The nemesis minimap (P15cs.3)". **Client drawing change (found in the first evidence run, deviation from design D3.5):** the minimap drops a spotted enemy that is out of range (only teammates and objectives are pinned to the rim), so the far humans (40-97 m) did not show on the nemesis's minimap. A `SPOTTED`-only entry (`MinimapMarker::tracked`, set in `CMinimapMarkers::Collect`) is now drawn at any distance, pinned to the rim (a little smaller) when out of range (`client/hud_minimap.cpp`, `minimap_markers.{h,cpp}`); test `TestTrackedMarker`. A heard shooter, a monster, the bomb carrier keep the old rule.
No weapon, FGD, loadout, ballistics, back-weapon, ground change. Database: none. Env variables: none. Existing tests touched: none (the audit gains a branch).
