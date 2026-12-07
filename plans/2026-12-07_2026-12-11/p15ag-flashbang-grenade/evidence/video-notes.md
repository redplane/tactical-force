# Evidence video (not committed: `.tools/evidence/p15ag-flashbang.mp4`, git-ignored)

- Recorded from the **test build** of this worktree's own dist (`scripts\run.bat`, `TF_NO_MOUSE=1`, window 1600x900, no mouse capture, no focus steal), map `tf_flashtest`.
- The game ran by itself from `p15ag-video.cfg` (the commands are in this folder): `tf_test_flashbang 1 setup | scene <name> | fire | result`, `+left` for 0.7 s after each flash (the live view turns while the
  frozen-frame afterimage fades over it). Frame waits at 60 fps; the caption times were placed from the white onsets of the capture itself.
- Capture: Windows Graphics Capture of the game window (`windows-capture`, a venv in `.tools/venv`, nothing installed system-wide), so nothing else on the desktop is recorded; encoded by the ffmpeg of `imageio-ffmpeg`
  (H.264, yuv420p, CRF 24). Audio: the system output through WASAPI loopback (`pyaudiowpatch`) muxed in (the game plays with `snd_mute_losefocus 0`); the ring, the muffle and the explosion are in it.
- Captions are burned in from the cfg timeline; the green line under the picture is the server's own `tf_test_flashbang result` line (the bytes `TFFlash` carried and the health lost).
- Scenes: intro + the flashbang in hand (the M61 model is a stand-in), the throw (pin pull, release, count 2 -> 1, lands about 12 m away: outside the radius), then 1 open air facing, 2 looking away, 3 behind a 16 u
  concrete wall (no white, no afterimage, ring + muffle + damage), 4 behind glass (full effect), 5 farther away (6 m: weaker, shorter), 6 glass then an 8 u wall (no screen effect).
