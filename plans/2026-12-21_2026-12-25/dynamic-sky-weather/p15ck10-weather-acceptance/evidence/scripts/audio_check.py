import os, subprocess, wave
import numpy as np
H = os.path.dirname(os.path.abspath(__file__))
FP = os.path.join(H, "..", "ffmpeg", "bin", "ffprobe.exe"); FF = os.path.join(H, "..", "ffmpeg", "bin", "ffmpeg.exe")
D = r"D:\big-projects\hl\.tools\weather-videos"
for f in sorted(os.listdir(D)):
    if not f.endswith("-sound.mp4"):
        continue
    p = os.path.join(D, f)
    a = subprocess.run([FP, "-v", "error", "-select_streams", "a", "-show_entries", "stream=codec_name,sample_rate,channels,bit_rate,duration", "-of", "csv=p=0", p], capture_output=True, text=True).stdout.strip()
    v = subprocess.run([FP, "-v", "error", "-select_streams", "v", "-show_entries", "stream=codec_name,duration", "-of", "csv=p=0", p], capture_output=True, text=True).stdout.strip()
    print("%-52s %5.2f MB  audio=%s  video=%s" % (f, os.path.getsize(p) / 1e6, a, v))
    # decode the audio back from the mp4 and print the loudness (RMS dBFS) per second
    raw = subprocess.run([FF, "-v", "error", "-i", p, "-vn", "-ac", "1", "-ar", "8000", "-f", "s16le", "-"], capture_output=True).stdout
    x = np.frombuffer(raw, dtype="<i2").astype(np.float32) / 32768.0
    s = []
    for i in range(0, len(x) // 8000):
        seg = x[i * 8000:(i + 1) * 8000]
        s.append(20 * np.log10(np.sqrt(np.mean(seg ** 2)) + 1e-9))
    print("   RMS dBFS per second:", " ".join("%d" % round(v) for v in s))
