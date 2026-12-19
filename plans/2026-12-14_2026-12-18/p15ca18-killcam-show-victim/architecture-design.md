# P15ca.18: Killcam shows the victim: architecture design (short)

Follow-up of P15ca.14 (`../p15ca14-killcam/`, tf-base-288). Client only; no server, wire or engine change.

## Root cause (verified in the code)
The server already sends the victim's track (`tf_killcam_server.cpp` puts the victim in the found list). The client puppets each track through the real player entity (`tf_killcam_client::CreateEntities`: `GetEntityByIndex( slot )`, `CL_CreateVisibleEntity( ET_PLAYER, e )`). For the victim that entity is the **local player**, and the renderer drops the local client in the first person view: `RP_LOCALCLIENT` (gl_local.h) in `gl_cull.cpp` (culled), `gl_scene.cpp` (added once), `gl_studio_init.cpp` (player model not set up), `gl_studio_draw.cpp` (no cache, no events, back weapon hidden). So the puppet was created but never drawn.

## Design
1. `RP_LOCALCLIENT( e )` is false while `tf_killcam_client::Active()`: one macro change covers every renderer path above, so during a killcam the local player is a puppet like any other player (body, p_ weapon, back weapon, events, muzzle flash). Outside a killcam `Active()` is false and the macro is unchanged. `gl_studio_draw.cpp` stair/hull code that asks the local ducking state also checks `Active()` (the recorded `usehull` is used).
2. `tf_killcam::Puppeted( slot, killer, sampleCount )` (pure): every recorded slot but the killer. Used by `CreateEntities`; the self-test pins that the victim slot (the local player's) is puppeted.
3. The marker (`tf_killcam_client.cpp DrawMarker`, called from `DrawBanner`): the victim's head point (`tf_killcam::MarkerHeadHeight( alive, ducking )` above the recorded origin; the last sample holds after the track ends, so the tag stays over the body) is projected with `WorldToScreen` (utils.cpp: pixels, also with the right sign for a point behind the camera). `tf_killcam::PlaceMarker` (pure): on screen the tag sits over the head point clamped into the safe band; off screen or behind the camera the tag is pinned on the border of the band with an arrow outside it pointing to him. The band (`MarkerLayoutFor`) starts under the two banner lines and ends over "SPACE: skip" and the progress bar, so the marker never overlaps them. Text: "YOU" if the victim is the local player, else his name; yellow with a dark shadow, a triangle under the text. It is drawn with `FillRGBA` rows (no new asset).
4. Anti-wallhack: unchanged. The server filter and `AddToFullPack` cull are untouched; the victim's track was always his own data.

## Tests
Self-test (test build): `TestMarker` in `client/tf_killcam_selftest.cpp` (head heights, `Puppeted`, on screen, under the banner, near the skip line, side edges, off each edge and corner with arrow direction and band containment, behind the camera). Evidence screenshots: own death on a TDM map, victim off screen (edge arrow), final killcam; real-build smoke run.
