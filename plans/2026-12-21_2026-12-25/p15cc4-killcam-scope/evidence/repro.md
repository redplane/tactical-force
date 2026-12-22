# Step 1: the human's report "only the FOV changed", reproduced on the unchanged replay

Test build, fy_dust_c11, tdm, `tf_dev_killcam_noscope 1` (the replay ignores the killer's zoom = the code before this task; the new server and client are otherwise the same).

1. Bot killer scoped (AWP, zoom 40, `tf_test_killcam scoped`): `before-bot-scoped-replay.jpg`. The replay plays the killer's eyes with his AWP v_ model drawn full size, no scope overlay, the normal field of view, from the first frame to the last.
2. Host scoped himself when killed (`give weapon_awp`, `+attack2`, bot kills him): `before-host-scoped-replay.jpg`. The server resets his zoom at death (`TFSCOPE zoom=0 (holster)`), the replay shows the killer (an AK-47 bot) at the normal FOV, and after the replay his own view is normal (no leftover zoom).

Result: nothing in today's replay changes the field of view; the only thing different from the live scoped view is the missing scope picture, the visible v_ model and the unzoomed FOV. I could not make a FOV-only change appear, so I take the human's wording as "the view looked different, no scope". No source outside the design's list was found; the design's fix (the replay's FOV comes from the recording alone, the watcher's `m_iFOV` is never used) also rules out a watcher's leftover zoom.
