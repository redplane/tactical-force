# P15cq.2a Hostage corpse on a ledge - implementation plan (done)

## Root cause (proven by the settle trace and a fix)
`CNpcBase::SettleCorpse` (final settle): ground, rest move (capped at 48 u), then `tf_corpse_support::Relocate` (a corpse on a ledge too thin for it goes to the floor below). `Relocate` found the lower floor with a hull trace (the hull is chosen from the dead box height, 1 u, so always the 36 u head hull) and set the ORIGIN to the hull centre minus the box centre. The hull centre is 18 u above the floor it rests on, so a feet-origin body (hostage, `mins.z` 0) ended 17.5 u above the lower floor (the 14 u clearance after the 3.5 u bone radius), and nothing re-grounded it afterwards. Not the new models and not the 48 u cap for this spot: the trace at tf-base-419 shows `relocate from=(1304 1118 -224) to=(1304 1150 -318)` and `clearance=14.3`. The other ledge passes because its body is supported and never relocates. Second finding at the same ledge family: a body whose BOX is supported but whose lying bones all hang over a drop (spot 2480 -400, role `die`, 156.8 u clearance) was left 108 u in the air by the 48 u cap.

## Changes (fork `redplane/PrimeXT` PR #425, tag tf-base-424)
- `game_shared/npc/tf_npc_corpse.h`: `CorpseHullHalfHeight`, `CorpseOriginOnHull` (pure rule).
- `server/tf_corpse_support.{h,cpp}`: `Relocate` uses it; optional `preferDir` (box supported, bones hanging).
- `server/npc/npc_base.cpp` (`SettleCorpse`): the rest move is a lambda run again after a relocation (all bodies), after re-grounding the origin on the new floor; hanging-bones relocation; uncapped fall of a body still in the air.
- `server/tf_hostage_test.cpp`: `death-floor` takes an optional spot (args 6-8); `doorway` uses a roomy spot (`FindRoomySpot`) and an axis-aligned leader approach.
- `server/npc/npc_hostage.cpp`: log `TFHOSTAGE sidestep-blocked ... (left <why>, right <why>)` when neither side is free.
- `client/tf_npc_selftest.cpp`: two checks in `TestNpcCorpseGrounded`; `TACTICAL_FORCE.md` paragraph.
- `hl`: `game/primext` gitlink; this plan.

## doorway stage
Not a game bug. The stage put the leader 30 u from the hostage in any direction; on a diagonal the two 32 u hulls overlap, so the hostage's side trace started inside the leader (`startsolid player` on both sides) and it correctly found no free side; a hostage in the cs_office closet also has no side. It failed whenever the random leader direction was diagonal. Stage fixed (roomy spot, axis-aligned approach); 12/12 passes.

## Evidence
Test build, cs_office, multiplayer, `TF_LOADOUT_DIR` scratch, own dist: death-floor stand 0-3, ducked, stairs 0/3, air, ledge at (1304 1118 -174) and (2480 -400 -174) with every role: all ok, rest clearance 0; side screenshots looked at. tf_corpse_selftest 35, tf_hostage_selftest 396, tf_npc_selftest 374, tf_npc_server_selftest 8, all passing; Black Ops (centred origin) corpses at both ledges and the stairs rest at clearance 0. Real build: `smoke-map.bat cs_office` logcheck OK.

No database, env var, FGD or weapon change; no existing test touched.
