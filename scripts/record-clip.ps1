# Record a short MP4 clip of the game window for the human's phone (P15ck.10).
#
#   scripts\record-clip.ps1 -Out <path.mp4> -Seconds <1..60> [-Title "<window title>"] [-NoAudio] [-WhatIf]
#
# Video: ffmpeg gdigrab on the game window (no focus, no mouse needed: the window is read, never activated), 30 fps, scaled to 1280x720,
# H.264 (libx264, main profile, yuv420p, crf 28, +faststart) so a phone plays it and a 30 s clip stays well under 16 MB.
# Audio: only when the environment variable TF_AUDIO_DEVICE names a DirectShow capture device (a loopback such as "Stereo Mix" or a virtual
# cable's output, for example "CABLE Output (VB-Audio Virtual Cable)"); then AAC 96 kb/s. Otherwise (or with -NoAudio) the clip is silent.
# ffmpeg: TF_FFMPEG, default <repo>\.tools\ffmpeg\bin\ffmpeg.exe (a portable build copied into .tools, never committed).
# Fallback when gdigrab shows a black window: TF_CLIP_DESKTOP=1 grabs the desktop rectangle of the window instead (the window must stay uncovered).
# -WhatIf prints the ffmpeg command line and records nothing.
# Exit codes: 0 ok, 1 usage, 2 ffmpeg missing, 3 window not found, 4 ffmpeg failed.
param(
  [string]$Out,
  [int]$Seconds = 0,
  [string]$Title = "",
  [switch]$NoAudio,
  [switch]$WhatIf
)
$ErrorActionPreference = "Stop"
if (-not $Out -or $Seconds -lt 1 -or $Seconds -gt 60) {
  Write-Host "usage: record-clip.ps1 -Out <path.mp4> -Seconds <1..60> [-Title <window title>] [-NoAudio] [-WhatIf]"
  exit 1
}
$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$ffmpeg = $env:TF_FFMPEG
if (-not $ffmpeg) { $ffmpeg = Join-Path $root ".tools\ffmpeg\bin\ffmpeg.exe" }
if (-not (Test-Path $ffmpeg)) {
  Write-Host "record-clip: ffmpeg not found at '$ffmpeg'. Put a portable build in .tools\ffmpeg\bin or set TF_FFMPEG."
  exit 2
}

Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices; using System.Text; using System.Collections.Generic;
public class TfClipWin {
 [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
 delegate bool EnumProc(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
 [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
 [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
 // every visible window as "<handle>|<class>|<title>"
 public static List<string> All() {
  var r = new List<string>();
  EnumWindows((h, l) => { if (!IsWindowVisible(h)) return true; var t = new StringBuilder(512); var c = new StringBuilder(128);
    GetWindowText(h, t, 512); GetClassName(h, c, 128); if (t.Length > 0) r.Add(h.ToInt64() + "|" + c + "|" + t); return true; }, IntPtr.Zero);
  return r;
 }
}
"@

# Find the game window: the given title, else the SDL window of the engine (class SDL_app, title holding "Xash3D" or "Tactical").
$found = $null
foreach ($w in [TfClipWin]::All()) {
  $p = $w.Split("|", 3)
  if ($Title) { if ($p[2] -eq $Title) { $found = $p; break } }
  elseif ($p[1] -eq "SDL_app" -or $p[2] -like "*Xash3D*" -or $p[2] -like "*Tactical Force*") { $found = $p; break }
}
if (-not $found -and -not $WhatIf) { Write-Host "record-clip: game window not found (title '$Title')"; exit 3 }
$winTitle = if ($found) { $found[2] } else { if ($Title) { $Title } else { "Xash3D FWGS" } }

$audio = $env:TF_AUDIO_DEVICE
$ffArgs = @("-hide_banner", "-loglevel", "warning", "-y")
if ($env:TF_CLIP_DESKTOP -eq "1" -and $found) {
  $rc = New-Object TfClipWin+RECT; [void][TfClipWin]::GetClientRect([IntPtr][int64]$found[0], [ref]$rc)
  $pt = New-Object TfClipWin+POINT; [void][TfClipWin]::ClientToScreen([IntPtr][int64]$found[0], [ref]$pt)
  $ffArgs += @("-f", "gdigrab", "-framerate", "30", "-draw_mouse", "0", "-offset_x", $pt.X, "-offset_y", $pt.Y, "-video_size", ("{0}x{1}" -f $rc.Right, $rc.Bottom), "-i", "desktop")
} else {
  $ffArgs += @("-f", "gdigrab", "-framerate", "30", "-draw_mouse", "0", "-i", "title=$winTitle")
}
$withAudio = ($audio -and -not $NoAudio)
if ($withAudio) { $ffArgs += @("-f", "dshow", "-i", "audio=$audio") }
$ffArgs += @("-t", "$Seconds", "-vf", "scale=1280:720:flags=bicubic", "-c:v", "libx264", "-preset", "veryfast", "-crf", "28", "-pix_fmt", "yuv420p", "-profile:v", "main")
if ($withAudio) { $ffArgs += @("-c:a", "aac", "-b:a", "96k") } else { $ffArgs += @("-an") }
$ffArgs += @("-movflags", "+faststart", $Out)

if ($WhatIf) {
  Write-Host ("record-clip (WhatIf): " + $ffmpeg + " " + (($ffArgs | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join " "))
  Write-Host ("record-clip: audio=" + $(if ($withAudio) { $audio } else { "none (silent clip)" }))
  exit 0
}
$dir = Split-Path -Parent $Out
if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
& $ffmpeg @ffArgs
if ($LASTEXITCODE -ne 0) { Write-Host "record-clip: ffmpeg failed (exit $LASTEXITCODE)"; exit 4 }
$len = [math]::Round((Get-Item $Out).Length / 1MB, 2)
Write-Host ("record-clip: wrote $Out ($len MB, $Seconds s, audio=" + $(if ($withAudio) { $audio } else { "none" }) + ")")
exit 0
