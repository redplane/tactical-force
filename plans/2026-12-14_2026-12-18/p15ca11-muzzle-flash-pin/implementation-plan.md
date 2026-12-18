# P15ca.11 implementation plan and result (developer, 2026-12-18)

Implemented without a plan gate (the human asked directly). Fork `tf/p15ca11-muzzle-flash-pin` from `tf-base-280`, PR redplane/PrimeXT#281, tag `tf-base-281`.

## Why the tip was chosen (P13t) and what was found
P13t put the first-person flash at the drawn barrel tip because "third-party v_ models do not all put attachment 0 on the barrel". The lag came from `TF_VmFlash_Frame` (HUD_CreateEntities, before the pose of the frame is known) using the tip of the previous frame.

Attachment 0 was implemented first (a quad in the view model draw list, then a retarget of the sprite to attachment 0) and rejected on evidence: in game attachment 0 of the posed view model is not on the drawn barrel for many models, so the sprite was invisible or off screen. `tf_muzzle_debug 3` (`evidence/att0-vs-tip-ingame.txt`): Beretta M9 0.3 u from the tip, Glock 18 0.4, M3 4.1, AK-47 11.9, Serbu 8.9 to 14.3, AWP 81.7; the red marker of `tf_muzzle_debug 2` is away from the gun in the screenshots. The model-space audit (`tf_dev_muzzle_audit`, `tf_dev_muzzle_bones`) puts attachment 0 on the mesh in every shoot frame, so the engine-side pose of attachments differs from the drawn pose; the cause was not found (reported to the coordinator). The Serbu attachment rebuild of P15ca.10 therefore did not change where the flash is drawn.

## Change
- `StudioCalcAttachments` (view model, event and draw passes): while a flash is alive the tip of the CURRENT pose is computed and `TF_VmFlash_Retarget` sets the origin of the flash sprite of this frame; the tip is the mean of the vertices within 0.6 u of the farthest depth (the centre of the muzzle face).
- 5001 event: `TF_VmFlash_Spawn` creates the sprite in the frame of the shot; the view model smoke starts at the same point (third-person smoke unchanged).
- `tf_muzzle_flash::ChooseAnchor` (tip age 0 current, 1 last frame's first guess, else attachment); `TestMuzzleFlash` pins it.
- Dev only: `tf_dev_muzzle_audit`, `tf_dev_muzzle_bones`, `tf_muzzle_debug 3`.
- Fallback list: none (no model uses attachment 0 as the anchor).

## Evidence
`evidence/`: `fp-flash-frames-serbu.jpg` (six frames), `fp-flash-frames-beretta-glock-m3-ak47-awp.jpg`, logs, cfgs. Judged: Beretta, Glock 18, M3, AK-47 and AWP flashes are centred on the muzzle in every frame; the Serbu is on the barrel end in frames 2 to 6, its first frame sits about 80 px (of 480) from the barrel end toward the hand.
