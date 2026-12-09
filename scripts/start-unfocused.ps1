# Start the game without taking the keyboard focus (used by scripts\run.bat when TF_NO_MOUSE=1; evidence and smoke runs).
# The window is created with SW_SHOWNOACTIVATE (nothing in the stock engine stops its window raising itself a moment later), so a watcher hands the
# foreground back to the window that had it for as long as the game runs: the game is foreground for at most a sample or two at startup.
# Screenshots keep working (the GL window is not minimized). The script returns when the game exits.
# P15at: the engine's crash handler stays ON (run.bat no longer passes -noch). On a crash it shows a modal "Sys_Crash" message box and only then writes the stack
# to engine.log, so the watcher below reads the box's text (crash-dialog.txt), dismisses it (the stack reaches engine.log), gives the engine a moment, and ends
# only its own child process (the handle from CreateProcess; never by name, never another process). The exit code is 1 and the output says CRASH.
param([string]$Dir, [string]$ArgLine)
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public class TfFocus {
 [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)] public struct STARTUPINFO { public int cb; public string lpReserved, lpDesktop, lpTitle; public int dwX,dwY,dwXSize,dwYSize,dwXCountChars,dwYCountChars,dwFillAttribute,dwFlags; public short wShowWindow,cbReserved2; public IntPtr lpReserved2,hStdInput,hStdOutput,hStdError; }
 [StructLayout(LayoutKind.Sequential)] public struct PI { public IntPtr hProcess,hThread; public int dwProcessId,dwThreadId; }
 [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)] public static extern bool CreateProcess(string app,string cmd,IntPtr pa,IntPtr ta,bool inh,uint flags,IntPtr env,string dir,ref STARTUPINFO si,out PI pi);
 [DllImport("kernel32.dll")] public static extern uint SetErrorMode(uint mode);
 [DllImport("kernel32.dll")] public static extern bool GetExitCodeProcess(IntPtr h, out uint code);
 [DllImport("kernel32.dll")] public static extern bool TerminateProcess(IntPtr h, uint code);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
 [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr h, EnumProc cb, IntPtr l);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, System.Text.StringBuilder s, int n);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, System.Text.StringBuilder s, int n);
 delegate bool EnumProc(IntPtr h, IntPtr l);
 // every child window of a dialog as "<handle>|<class>|<text>" (a message box: Static = the text, Button = OK)
 public static System.Collections.Generic.List<string> Children(IntPtr dlg) {
  var r = new System.Collections.Generic.List<string>();
  EnumChildWindows(dlg, (h, l) => { var c = new System.Text.StringBuilder(128); var t = new System.Text.StringBuilder(8192); GetClassName(h, c, 128); GetWindowText(h, t, 8192); r.Add(h.ToInt64() + "|" + c + "|" + t); return true; }, IntPtr.Zero);
  return r;
 }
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
$childPid = $pi.dwProcessId
$log = Join-Path $Dir "engine.log"
$dialogFile = Join-Path $Dir "crash-dialog.txt"
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$uia = [System.Windows.Automation.AutomationElement]
$ts = [System.Windows.Automation.TreeScope]
$cond = New-Object System.Windows.Automation.AndCondition(
  (New-Object System.Windows.Automation.PropertyCondition($uia::ProcessIdProperty, $childPid)),
  (New-Object System.Windows.Automation.PropertyCondition($uia::NameProperty, "Sys_Crash")))
$handedBack = 0; $sawDialog = $false; $endedByUs = $false; $dismissedAt = $null; $dismissedBy = ""; $werSeen = $false
function Find-CrashDialog { return $uia::RootElement.FindFirst($ts::Children, $cond) }
function Close-Dialog($el) {
  # the text first (the message box is the only place the engine prints the crash text before the log write); child windows read with Win32
  $dlgH = [IntPtr]$el.Current.NativeWindowHandle
  $kids = [TfFocus]::Children($dlgH)
  $txt = @(); $okBtn = [IntPtr]::Zero
  foreach ($k in $kids) {
    $f = $k.Split('|', 3)
    if ($f[1] -eq "Static" -and $f[2]) { $txt += $f[2] }
    if ($f[1] -eq "Button" -and $okBtn -eq [IntPtr]::Zero) { $okBtn = [IntPtr][long]$f[0] }
  }
  [IO.File]::WriteAllText($dialogFile, ($txt -join [Environment]::NewLine), (New-Object Text.UTF8Encoding($false)))
  Write-Host "start-unfocused: CRASH DIALOG (Sys_Crash):"
  $txt | ForEach-Object { Write-Host $_ }
  $how = "wm_close"
  if ($okBtn -ne [IntPtr]::Zero) { [void][TfFocus]::PostMessage($okBtn, 0xF5, [IntPtr]::Zero, [IntPtr]::Zero); $how = "bm_click" }   # BM_CLICK on the OK button: no focus needed
  Start-Sleep -Milliseconds 1000
  if (Find-CrashDialog) { [void][TfFocus]::PostMessage($dlgH, 0x10, [IntPtr]::Zero, [IntPtr]::Zero); $how += "+wm_close" }   # WM_CLOSE (the OK button is the escape default)
  return $how
}
while (-not $p.HasExited) {
  Start-Sleep -Milliseconds 100
  $fg = [TfFocus]::GetForegroundWindow(); $fpid = 0
  [void][TfFocus]::GetWindowThreadProcessId($fg, [ref]$fpid)
  if ($fpid -eq $childPid -and $prev -ne [IntPtr]::Zero) { [void][TfFocus]::SetForegroundWindow($prev); $handedBack++ }
  if ($null -eq $dismissedAt) {
    $dlg = Find-CrashDialog
    if ($dlg) {
      $sawDialog = $true
      $dismissedBy = Close-Dialog $dlg
      "start-unfocused: dismissed by $dismissedBy"
      $dismissedAt = Get-Date
    }
  } else {
    # the engine writes the stack right after the dialog closes; then it may keep running (-dev 2): end our own child after a grace
    $since = ((Get-Date) - $dismissedAt).TotalSeconds
    $haveStack = (Test-Path $log) -and [bool](Select-String -Path $log -Pattern "Crash: address" -Quiet)
    if (-not $werSeen) {
      $wer = Get-CimInstance Win32_Process -Filter "Name='WerFault.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match "-p $childPid\b" }
      if ($wer) {
        $werSeen = $true; "start-unfocused: WerFault for the game (pid $childPid) appeared, closing its window"
        foreach ($w in $wer) {
          $we = $uia::RootElement.FindFirst($ts::Children, (New-Object System.Windows.Automation.PropertyCondition($uia::ProcessIdProperty, [int]$w.ProcessId)))
          if ($we) { [void][TfFocus]::PostMessage([IntPtr]$we.Current.NativeWindowHandle, 0x10, [IntPtr]::Zero, [IntPtr]::Zero) }
        }
      }
    }
    if (($haveStack -and $since -ge 5) -or $since -ge 10) {
      "start-unfocused: ending the crashed game (pid $childPid) $([int]$since) s after the dialog (stack in log: $haveStack)"
      [void][TfFocus]::TerminateProcess($pi.hProcess, 3)
      $endedByUs = $true
      $p.WaitForExit(5000) | Out-Null
    }
  }
}
"start-unfocused: foreground handed back $handedBack time(s)"
# a non-zero exit code, or a crash line in the engine log, is a crash: say so and fail (the run is not evidence)
[uint32]$code = 0
$null = [TfFocus]::GetExitCodeProcess($pi.hProcess, [ref]$code)
$crash = $false
if (Test-Path $log) { $crash = [bool](Select-String -Path $log -Pattern "Sys_Crash|Crash: address|Sys_Error|Host_Error" -Quiet) }
if ($code -ne 0 -or $crash -or $sawDialog) { "start-unfocused: CRASH: the game exited with code $code" + $(if ($sawDialog -or $crash) { "; the stack trace is in engine.log" + $(if ($sawDialog) { " (and the dialog text in crash-dialog.txt)" } else { "" }) } else { "" }); exit 1 }
exit 0
