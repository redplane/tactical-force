# Start the game without taking the keyboard focus (used by scripts\run.bat when TF_NO_MOUSE=1; evidence and smoke runs).
# The window is created with SW_SHOWNOACTIVATE (nothing in the stock engine stops its window raising itself a moment later), so a watcher hands the
# foreground back to the window that had it for as long as the game runs: the game is foreground for at most a sample or two at startup.
# Screenshots keep working (the GL window is not minimized). Nothing is killed; the script returns when the game exits.
param([string]$Dir, [string]$ArgLine)
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public class TfFocus {
 [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)] public struct STARTUPINFO { public int cb; public string lpReserved, lpDesktop, lpTitle; public int dwX,dwY,dwXSize,dwYSize,dwXCountChars,dwYCountChars,dwFillAttribute,dwFlags; public short wShowWindow,cbReserved2; public IntPtr lpReserved2,hStdInput,hStdOutput,hStdError; }
 [StructLayout(LayoutKind.Sequential)] public struct PI { public IntPtr hProcess,hThread; public int dwProcessId,dwThreadId; }
 [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)] public static extern bool CreateProcess(string app,string cmd,IntPtr pa,IntPtr ta,bool inh,uint flags,IntPtr env,string dir,ref STARTUPINFO si,out PI pi);
 [DllImport("kernel32.dll")] public static extern uint SetErrorMode(uint mode);
 [DllImport("kernel32.dll")] public static extern bool GetExitCodeProcess(IntPtr h, out uint code);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
}
"@
# No Windows error dialog (GPF box, critical-error box) may steal the human's focus when the game crashes: the child inherits this error mode
# (SEM_FAILCRITICALERRORS 1 + SEM_NOGPFAULTERRORBOX 2). The engine's own Sys_Error / Sys_Warn boxes are not covered: avoid them with guards.
[void][TfFocus]::SetErrorMode(3)
$exe = Join-Path $Dir "xash3d.exe"
$si = New-Object TfFocus+STARTUPINFO
$si.cb = [Runtime.InteropServices.Marshal]::SizeOf($si)
$si.dwFlags = 1          # STARTF_USESHOWWINDOW
$si.wShowWindow = 4      # SW_SHOWNOACTIVATE
$pi = New-Object TfFocus+PI
$prev = [TfFocus]::GetForegroundWindow()
$q = [char]34
$cmd = $q + $exe + $q + " " + $ArgLine
$ok = [TfFocus]::CreateProcess($exe, $cmd, [IntPtr]::Zero, [IntPtr]::Zero, $false, 0, [IntPtr]::Zero, $Dir, [ref]$si, [ref]$pi)
if (-not $ok) { "start-unfocused: CreateProcess failed, error " + [Runtime.InteropServices.Marshal]::GetLastWin32Error(); exit 1 }
$p = Get-Process -Id $pi.dwProcessId
while (-not $p.HasExited) {
  Start-Sleep -Milliseconds 100
  $fg = [TfFocus]::GetForegroundWindow(); $fpid = 0
  [void][TfFocus]::GetWindowThreadProcessId($fg, [ref]$fpid)
  if ($fpid -eq $pi.dwProcessId -and $prev -ne [IntPtr]::Zero) { [void][TfFocus]::SetForegroundWindow($prev) }
}
# a non-zero exit code, or a crash line in the engine log, is a crash: say so and fail (the run is not evidence)
[uint32]$code = 0
$null = [TfFocus]::GetExitCodeProcess($pi.hProcess, [ref]$code)
$crash = $false
$log = Join-Path $Dir "engine.log"
if (Test-Path $log) { $crash = [bool](Select-String -Path $log -Pattern "Sys_Crash|Sys_Error|Host_Error" -Quiet) }
if ($code -ne 0 -or $crash) { "start-unfocused: CRASH: the game exited with code $code" + $(if ($crash) { " and the engine log has a Sys_Crash / Sys_Error / Host_Error line (background runs have no in-engine stack trace dialog: read engine.log, or rerun without TF_NO_MOUSE)" } else { "" }); exit 1 }
exit 0
