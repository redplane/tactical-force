# Held pulled-pin grenade: repeated click investigation (2026-12-08)

Reproduction attempts, always one pull and Fire held 5 s or more, the m-61 and the flashbang (the human's v_flashbang.mdl), logs + WASAPI loopback audio onsets:

| build | mode | extra | pullpin (client/server) | pinpull model sounds | audio onsets while held |
|---|---|---|---|---|---|
| real | SP | 60 fps | 1 / 1 | 1 | 1 (the pull), nothing until the throw |
| real | SP | fps_max 300, 25 s hold | 1 / 1 | 1 | - |
| real | SP | cl_lw 0, m-61 | - / 1 | 1 | 1 |
| real | MP listen host | 7 s hold | 1 / 1 | 1 | - |
| real | MP client 2 (fakelag 80) | 7 s hold | - / 1 | - | 1 pin sound, then silence until the throw |
| test | SP | 5 s hold (scripts/check-grenade-hold.py) | 1 / 1 | 1 | 1 |

The sequence events of the human's v_ model (pullpin 5004 frame 10 pinpull.wav, throw 5004 frame 0 g_pinpull1.wav, holster_pulledpin 5004 frame 40) fire once each:
no sequence or event is re-sent while Fire is held (the self-test counts SendWeaponAnim: 1 for the pull, 0 during 5 s of held Fire, M61 and flashbang), and no code path of a grenade
reaches PlayEmptySound. The repeated click could not be reproduced in any of these runs, before or after the PlaysEmptySound guard; the guard stays as a structural guarantee.
`p15ag-hold-fixed.mp4` (not committed, `.tools/evidence/`): 10 s clip with audio of the 5 s hold on the final build.
