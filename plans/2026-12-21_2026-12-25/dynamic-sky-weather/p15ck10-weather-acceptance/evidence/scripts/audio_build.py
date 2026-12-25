"""audio_build.py: reconstructed soundtracks (the game's own weather wavs at the volumes the game logs / code give) added to clips 02, 05, 06 and 08.
Mono 44.1 kHz float mix -> wav -> ffmpeg (video copied, AAC 128 kb/s). Game time -> video time uses the same table as mkclip.py (picture write time x 0.15)."""
import os, re, subprocess, wave
import numpy as np

H = os.path.dirname(os.path.abspath(__file__))
SND = os.path.abspath(os.path.join(H, "..", "..", "dist", "x64", "tactical-force", "sound", "weather"))
FF = os.path.join(H, "..", "ffmpeg", "bin", "ffmpeg.exe")
FP = os.path.join(H, "..", "ffmpeg", "bin", "ffprobe.exe")
OUTD = r"D:\big-projects\hl\.tools\weather-videos"
SR = 44100
SCALE = 0.15
SKIP = 3
KIND = 0.25  # kIndoorShare (rain 0.0875 = 0.35 x 0.25)


def load(name):
    w = wave.open(os.path.join(SND, name + ".wav"))
    n = w.getnframes(); raw = w.readframes(n)
    if w.getsampwidth() == 1:
        x = (np.frombuffer(raw, dtype=np.uint8).astype(np.float32) - 128.0) / 128.0
    else:
        x = np.frombuffer(raw, dtype="<i2").astype(np.float32) / 32768.0
    x = x - x.mean()
    src = w.getframerate()
    t = np.arange(int(len(x) * SR / src)) / SR
    return np.interp(t, np.arange(len(x)) / src, x).astype(np.float32)


def table(shots):
    d = os.path.join(H, "shots", shots)
    files = sorted((f for f in os.listdir(d) if f.endswith(".png")), key=lambda f: os.stat(os.path.join(d, f)).st_mtime_ns)[SKIP:]
    times = {}; cum = 0.0
    for i, f in enumerate(files):
        idx = int(re.search(r"(\d+)\.png$", f).group(1))
        t = os.stat(os.path.join(d, f)).st_mtime_ns / 1e9
        if i + 1 < len(files):
            dur = (os.stat(os.path.join(d, files[i + 1])).st_mtime_ns / 1e9 - t) * SCALE
            if dur > 0.09 or dur <= 0:
                dur = 0.04
        else:
            dur = 0.033
        times[idx] = cum
        cum += dur
    return times, cum


def tat(times, idx):
    ks = sorted(times)
    for k in ks:
        if k >= idx:
            return times[k]
    return times[ks[-1]]


def events(logname, pat):
    """(shot idx before the line, regex match) for every log line matching pat"""
    out = []; last = 0
    for ln in open(os.path.join(H, "logs", logname + ".log"), errors="replace"):
        m = re.search(r"Write scrshots/\S*_shot(\d+)\.png", ln)
        if m:
            last = int(m.group(1)); continue
        m = re.search(pat, ln)
        if m:
            out.append((last, m))
    return out


def loop(x, n):
    reps = int(np.ceil(n / len(x))) + 1
    y = np.tile(x, reps)[:n].copy()
    f = int(0.05 * SR)  # tiny crossfade at the wrap points
    return y


def at(buf, sig, t, gain):
    i = int(t * SR)
    if i >= len(buf):
        return
    s = sig[: len(buf) - i] * gain
    buf[i:i + len(s)] += s


def env_ramps(n, pts):
    """piecewise-linear gain over time from (t, g) points"""
    t = np.arange(n) / SR
    return np.interp(t, [p[0] for p in pts], [p[1] for p in pts]).astype(np.float32)


def finish(name, mix, src_video, out_name, master=1.0):
    mix = mix * master
    peak = float(np.max(np.abs(mix))) or 1.0
    if peak > 0.95:
        mix = np.tanh(mix / peak * 1.2) * 0.95 / np.tanh(1.2)
    wav = os.path.join(H, "ev", name + ".wav")
    w = wave.open(wav, "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((np.clip(mix, -1, 1) * 32767).astype("<i2").tobytes()); w.close()
    out = os.path.join(OUTD, out_name)
    subprocess.run([FF, "-hide_banner", "-loglevel", "error", "-y", "-i", src_video, "-i", wav, "-map", "0:v:0", "-map", "1:a:0", "-c:v", "copy",
                    "-c:a", "aac", "-b:a", "128k", "-shortest", "-movflags", "+faststart", out], check=True)
    print(out, round(os.path.getsize(out) / 1e6, 2), "MB", "peak", round(peak, 3))


def dur_of(path):
    r = subprocess.run([FP, "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path], capture_output=True, text=True).stdout.strip()
    return float(r)


def thunder_files():
    return {"weather/thunder1.wav": load("thunder1"), "weather/thunder2.wav": load("thunder2"), "weather/thunder_clap.wav": load("thunder_clap")}


rain = load("rain"); wind = load("wind")
openness = {}

# ---- clip 02: tf_weather courtyard rain, into the tunnel (openness 1 -> 0 at the roof edge, shot 106)
v = os.path.join(OUTD, "p15ck10-02-rain-outdoors-to-indoors.mp4"); D = dur_of(v)
times, cum = table("clip2"); n = int(D * SR)
t0 = tat(times, 104)  # the roof edge (the tunnel mouth, y 260): 460 - 147 u/s x 1.36 s after +forward at shot 65
o = np.interp(np.arange(n) / SR, [0, t0, t0 + 0.4], [1.0, 1.0, 0.0])  # the game smooths the openness fast (0.18, 0.03 after 0.1 s, 0.2 s)
vol = 0.35 * (KIND + (1 - KIND) * o)
mix = loop(rain, n) * vol
finish("c2", mix, v, "p15ck10-02-rain-outdoors-to-indoors-sound.mp4", 3.0)
print("clip02 roof edge at %.2f s" % t0)

# ---- clip 05: night storm, rain + wind loops at the logged openness 0.8, thunder at the logged plays
v = os.path.join(OUTD, "p15ck10-05-thunderstorm-night.mp4"); D = dur_of(v)
times, cum = table("clip5"); n = int(D * SR)
op = 0.80; curve = KIND + (1 - KIND) * op
mix = loop(rain, n) * 0.35 * curve + loop(wind, n) * 0.25 * curve
th = thunder_files()
for idx, m in events("clip5", r"TFTHUNDER seed=(\d+)"):
    print("clip05 strike seed %s at %.2f s" % (m.group(1), tat(times, idx)))
for idx, m in events("clip5", r"thunder-play sample=(\S+) volume=([\d.]+) openness=([\d.]+)"):
    if idx < SKIP:
        continue
    t = tat(times, idx)
    if t < D:
        at(mix, th[m.group(1)], t, float(m.group(2)))
        print("clip05 thunder %s vol %s at %.2f s" % (m.group(1), m.group(2), t))
finish("c5", mix, v, "p15ck10-05-thunderstorm-night-sound.mp4")

# ---- clip 06: rain while it rains (night rain), off when the plan switches to dense fog (shot 305), back in the reveal part
v = os.path.join(OUTD, "p15ck10-06-ghost-rain-and-fog.mp4"); D = dur_of(v)
times, cum = table("clip6b"); n = int(D * SR)
tf = tat(times, 305)
first = dur_of(os.path.join(H, "clips", "c6.mp4"))
g = env_ramps(n, [(0, 1), (tf - 0.01, 1), (tf + 0.5, 0), (first - 0.01, 0), (first + 0.05, 1), (D, 1)])
mix = loop(rain, n) * 0.35 * curve * g
finish("c6", mix, v, "p15ck10-06-ghost-rain-and-fog-sound.mp4", 3.0)
print("clip06 fog switch at %.2f s, reveal part at %.2f s" % (tf, first))

# ---- clip 08: silent until the next map (night rain, voted) is on screen
v = os.path.join(OUTD, "p15ck10-08-vote-weather-stage.mp4"); D = dur_of(v)
times, cum = table("vote3"); n = int(D * SR)
ev = events("vote3", r"TFWEATHER map=\S+ family=\S+ time=night .* precip=rain .* why=voted")
idx = ev[0][0]
nxt = [k for k in sorted(times) if k > idx]
t1 = times[nxt[0]] if nxt else D
g = env_ramps(n, [(0, 0), (t1, 0), (t1 + 0.6, 1), (D, 1)])
mix = loop(rain, n) * 0.35 * curve * g
finish("c8", mix, v, "p15ck10-08-vote-weather-stage-sound.mp4", 3.0)
print("clip08 next map on screen at %.2f s of %.1f" % (t1, D))
