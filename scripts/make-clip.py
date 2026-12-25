"""Make a short MP4 clip from the engine's per-frame screenshots (P15ck.10).

For a machine whose desktop cannot be captured (a locked or display-less session: `scripts\\record-clip.ps1` then records black) the game
is run with a console script that takes one `screenshot` per frame while the engine clock is slowed, and this tool turns the pictures
into a clip. No window capture, no focus and no mouse are involved; there is no sound.

Capture script (see the aliases in the evidence of P15ck.10):
    alias s "screenshot;wait"          one picture per frame
    sys_timescale 0.15                 slows the game clock: a screenshot frame (about 0.2 s) is then about 0.03 s of game time
    ... gameplay commands with `s` / `s30` (30 frames = 1 s of game time) instead of `wait` ...
    sys_timescale 1                    (before quit)
The pictures land in <gamedir>\\scrshots. Run:
    python -I scripts\\make-clip.py --shots <folder of the pictures> --timescale 0.15 --out <clip.mp4> [--skip N] [--take N] [--labels file]

Game time of a picture = its file write time x the time scale; a gap (frames that were not captured) is cut (a picture lasts at most
0.04 s); the result is resampled to 30 fps, scaled to 1280x720, H.264 main profile, yuv420p, +faststart (plays on a phone).
Labels file: one line per caption, "<first picture number> <last picture number> <text>" (the number of the shotNNNN name).
ffmpeg: TF_FFMPEG, default <repo>\\.tools\\ffmpeg\\bin\\ffmpeg.exe (a portable build, never committed).
Exit codes: 0 ok, 1 usage, 2 ffmpeg missing, 4 ffmpeg failed.
"""
import argparse
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))


def main():
    ap = argparse.ArgumentParser(description="clip from per-frame engine screenshots")
    ap.add_argument("--shots", required=True)
    ap.add_argument("--timescale", type=float, default=0.15)
    ap.add_argument("--out", required=True)
    ap.add_argument("--skip", type=int, default=0)
    ap.add_argument("--take", type=int, default=10 ** 9)
    ap.add_argument("--labels", default="")
    ap.add_argument("--dry-run", action="store_true", help="print the ffmpeg command and write nothing")
    a = ap.parse_args()
    ff = os.environ.get("TF_FFMPEG") or os.path.join(ROOT, ".tools", "ffmpeg", "bin", "ffmpeg.exe")
    if not os.path.isfile(ff):
        print("make-clip: ffmpeg not found at '%s' (set TF_FFMPEG)" % ff)
        return 2
    d = os.path.abspath(a.shots)
    files = sorted((f for f in os.listdir(d) if f.lower().endswith(".png")), key=lambda f: os.stat(os.path.join(d, f)).st_mtime_ns)[a.skip:a.skip + a.take]
    if not files:
        print("make-clip: no .png pictures in", d)
        return 1
    lines, times, cum = [], [], 0.0
    for i, f in enumerate(files):
        idx = int(re.search(r"(\d+)\.png$", f, re.I).group(1))
        t = os.stat(os.path.join(d, f)).st_mtime_ns / 1e9
        if i + 1 < len(files):
            t2 = os.stat(os.path.join(d, files[i + 1])).st_mtime_ns / 1e9
            dur = (t2 - t) * a.timescale
            if dur > 0.09 or dur <= 0:
                dur = 0.04
        else:
            dur = 0.033
        lines.append("file '%s'\nduration %.6f\n" % (f, dur))
        times.append((idx, cum))
        cum += dur
    lines.append("file '%s'\n" % files[-1])
    lst = os.path.join(d, "clip-list.txt")
    vf = "fps=30,scale=1280:720:flags=bicubic"
    if a.labels and os.path.isfile(a.labels):
        font = os.path.join(d, "clip-font.ttf")
        if not os.path.isfile(font):
            shutil.copyfile(os.path.join(os.environ.get("WINDIR", "C:\\Windows"), "Fonts", "arialbd.ttf"), font)
        for ln in open(a.labels):
            p = ln.strip().split(None, 2)
            if len(p) < 3:
                continue
            first, last, text = int(p[0]), int(p[1]), p[2].replace("'", "").replace(":", " -")
            ta = next((c for (i, c) in times if i >= first), cum)
            tb = next((c for (i, c) in times if i >= last), cum)
            vf += (",drawtext=fontfile=clip-font.ttf:text='%s':fontsize=34:fontcolor=white:box=1:boxcolor=black@0.55:boxborderw=10:"
                   "x=(w-text_w)/2:y=72:enable='between(t,%.3f,%.3f)'") % (text, ta, tb)
    vf += ",format=yuv420p"
    out = os.path.abspath(a.out)
    cmd = [ff, "-hide_banner", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0", "-i", "clip-list.txt", "-vf", vf,
           "-c:v", "libx264", "-preset", "veryfast", "-crf", "26", "-profile:v", "main", "-movflags", "+faststart", "-an", out]
    if a.dry_run:
        print("make-clip (dry run): %d pictures, %.1f s\n%s" % (len(files), cum, " ".join(cmd)))
        return 0
    with open(lst, "w", newline="\n") as fh:
        fh.write("".join(lines))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    r = subprocess.run(cmd, cwd=d)
    if r.returncode != 0:
        print("make-clip: ffmpeg failed (exit %d)" % r.returncode)
        return 4
    print("make-clip: wrote %s (%.2f MB, %.1f s)" % (out, os.path.getsize(out) / 1e6, cum))
    return 0


if __name__ == "__main__":
    sys.exit(main())
