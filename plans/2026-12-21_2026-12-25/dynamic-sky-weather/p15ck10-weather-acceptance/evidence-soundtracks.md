# P15ck.10 follow-up: soundtracks for the rain and storm clips (human 2026-12-25: "For rain and thunderstorm, I want the ambient sound as well")

**The sound is reconstructed, not recorded.** It is mixed offline from the game's own installed files (`sound/weather/rain.wav`, `wind.wav`, `thunder1.wav`, `thunder2.wav`, `thunder_clap.wav`) at the volumes of the game's code and log lines, and laid on the existing clips (video stream copied, AAC 128 kb/s, mono 44.1 kHz). Scripts: `evidence/scripts/audio_build.py` (mix) and `audio_check.py` (ffprobe and loudness). The silent originals stay next to the new files.

Rules used:
- Game time to video time: the picture write time x 0.15 (as the clips); every event is placed at the picture shown when its log line was written.
- Rain loop 0.35 x OpenCurve(openness), wind (storm) 0.25 x OpenCurve, OpenCurve = 0.25 + 0.75 x openness (`client/tf_weather_sound.cpp`; indoors 0.0875). Thunder 0.6 x OpenCurve = the logged `thunder-play volume=0.510 openness=0.80` (the de_dust2 view of clip 05 measured openness 0.80, so rain and wind there are 0.2975 and 0.2125, thunder 0.51).
- Clip 02: openness 1.0 until the roof edge at 3.41 s (the tunnel mouth, picture 104), then it falls to 0 within 0.4 s (rain 0.35 -> 0.0875).
- Clip 05: thunder at the logged plays: strike seed 2173 at 3.73 s + delay 2.27 s = clap at 6.01 s; seed 49462 at 9.10 s + 0.32 = 9.42 s; seed 40822 at 9.76 s + 0.37 = 10.16 s; seed 11945 at 16.26 s + 2.36 s = thunder2 at 18.64 s (the flashes of the clip are at the strike times, so the thunder follows them by the delay, as in the game).
- Clip 06: night-rain loop while it rains, off 0.5 s after the switch to dense fog (9.5 s; fog has no rain loop), back for the debug-reveal part (from 19.0 s).
- Clip 08: silent through the vote screens (the game plays none), rain fades in when the voted next map (night, rain) appears at 21.3 s.
- Level: the mix is at the game's own volumes; clips 02, 06 and 08 (rain only, a quiet recording) carry a x3 master gain (+9.5 dB) so they are audible on a phone; clip 05 has none (thunder peaks at 0.83 of full scale).

Checks (`audio_check.py`): each file has an AAC audio stream (44.1 kHz, mono, 128 kb/s) and the video stream is unchanged (h264). RMS per second: clip 02 -26 dBFS outdoors, -38 dBFS from second 4 on (the roof edge); clip 05 thunder rises to -16 / -14 dBFS at seconds 6, 9 to 10 and 18 to 22 against a -31 dBFS rain and wind bed; clip 06 -28 dBFS with a gap from second 10 to 18 (fog); clip 08 silent to second 21, then -28 dBFS.
No in-game value looked wrong; no sound file was missing in these runs.
