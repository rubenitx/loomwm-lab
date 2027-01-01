. ./lib.ps1
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices; using System.Text; using System.Collections.Generic;
public static class Qa {
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L, T, Rt, B; }
  delegate bool Each(IntPtr h, IntPtr p);
  [DllImport("user32.dll")] static extern bool EnumWindows(Each f, IntPtr p);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int height, bool repaint);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool SystemParametersInfoW(uint a, uint b, ref R r, uint f);
  [DllImport("kernel32.dll")] static extern IntPtr OpenProcess(uint a, bool i, int pid);
  [DllImport("kernel32.dll")] static extern IntPtr CreateRemoteThread(IntPtr p, IntPtr a, IntPtr s, IntPtr start, IntPtr arg, uint f, IntPtr id);
  public static string Work() { R r = new R(); SystemParametersInfoW(0x30, 0, ref r, 0); return r.L + "," + r.T + " " + (r.Rt - r.L) + "x" + (r.B - r.T); }
  public static bool Crash(int pid) { IntPtr p = OpenProcess(0x1FFFFF, false, pid); return CreateRemoteThread(p, IntPtr.Zero, IntPtr.Zero, (IntPtr)1, IntPtr.Zero, 0, IntPtr.Zero) != IntPtr.Zero; }
  public static string[] Windows(string[] classes) {
    var all = new List<string>();
    EnumWindows((h, p) => {
      var c = new StringBuilder(128); GetClassNameW(h, c, 128);
      if (Array.IndexOf(classes, c.ToString()) < 0 || !IsWindowVisible(h)) return true;
      var t = new StringBuilder(128); GetWindowTextW(h, t, 128);
      R r; GetWindowRect(h, out r);
      bool on = r.Rt > 0 && r.L < 1920 && r.B > 0 && r.T < 1080 && !IsIconic(h);
      all.Add(String.Format("{0:x8} {1,-12} at {2},{3} {4}x{5} {6}", h.ToInt64(), c, r.L, r.T, r.Rt - r.L, r.B - r.T, on ? "ON SCREEN" : "OFF SCREEN"));
      return true;
    }, IntPtr.Zero);
    all.Sort(); return all.ToArray();
  }
}
"@
$classes = [string[]]@('Notepad', 'CabinetWClass', 'MSPaintApp')
function Windows { [Qa]::Windows($classes) | ForEach-Object { "  $_" } }
function Procs {
  $l = @(Get-CimInstance Win32_Process -Filter "Name='loomwm.exe' or Name='loomc.exe'")
  if ($l.Count -eq 0) { "  processes: none" } else { $l | ForEach-Object { "  process {0} {1}" -f $_.ProcessId, ($_.CommandLine -replace '.*?loom(wm|c)\.exe"?', 'loom$1.exe') } }
}
function Main { Get-CimInstance Win32_Process -Filter "Name='loomwm.exe'" | Where-Object CommandLine -notmatch '--guardian' | Select-Object -First 1 -ExpandProperty ProcessId }
function Guardian { Get-CimInstance Win32_Process -Filter "Name='loomwm.exe'" | Where-Object CommandLine -match '--guardian' | Select-Object -First 1 -ExpandProperty ProcessId }
function State($label) { "--- $label"; "  work area $([Qa]::Work())"; Windows; Procs }
function Ctl { $o = & ./loomc.exe @args 2>&1 | ForEach-Object { "$_" }; $c = $LASTEXITCODE; "> loomc $args  (exit $c)"; $o | ForEach-Object { "  $_" } }
$logDir = Join-Path $env:LOCALAPPDATA 'loomwm'
function Log($name) { "--- $name"; Get-Content (Join-Path $logDir $name) -ErrorAction SilentlyContinue | Select-Object -Last 40 | ForEach-Object { "  $_" } }
# Leaves two windows on workspace 2, so they are parked where no screen reaches.
function Park { Loom move-to-workspace-2; Start-Sleep -Milliseconds 700; Loom workspace-1; Start-Sleep -Milliseconds 700; Loom move-to-workspace-2; Start-Sleep -Milliseconds 700; Loom workspace-1; Start-Sleep -Milliseconds 900 }

foreach ($exe in 'loomwm.exe', 'loomc.exe') {
  $b = [IO.File]::ReadAllBytes((Join-Path $PWD $exe)); $pe = [BitConverter]::ToInt32($b, 0x3C)
  "$exe subsystem $([BitConverter]::ToUInt16($b, $pe + 92)) (2 windows, 3 console)"
}
Start-Process notepad; Start-Sleep -Milliseconds 400; Start-Process explorer C:\Windows; Start-Process mspaint
Start-Sleep -Seconds 5
State 'before loomwm'

"=== 5. loomc with nothing running"
Ctl state; Ctl focus-left; Ctl list; Ctl fly; Ctl --version; Ctl --help

"=== 1. ended from outside (Stop-Process -Force)"
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err1.txt
Start-Sleep -Seconds 4
Park
State 'running, two windows parked'
$g = Get-Process -Id (Guardian)
Show-Usage $g 'guardian at rest'
$before = $g.TotalProcessorTime.TotalMilliseconds
Start-Sleep -Seconds 15
$g.Refresh()
"guardian cpu over 15 s of rest: {0:n0} ms" -f ($g.TotalProcessorTime.TotalMilliseconds - $before)
Show-Usage $g 'guardian after 15 s'
Show-Usage $p 'loomwm'
Ctl state

"=== 4. second start"
$s = Start-Process ./loomwm.exe -PassThru
$null = $s.Handle
$s.WaitForExit(5000) | Out-Null
"second start exit code: $($s.ExitCode)"
Start-Sleep -Milliseconds 700
Procs
Loom dump; Start-Sleep -Milliseconds 700
"--- err1.txt (stderr of the first, redirected, --log)"; Get-Content ../out/err1.txt | ForEach-Object { "  $_" }

"=== 5. loomc with loomwm running"
Ctl list
Front
Ctl workspace-2; Start-Sleep -Milliseconds 900; Ctl state
Front; Ctl focus-left; Start-Sleep -Milliseconds 700; Front; Ctl focus-right; Start-Sleep -Milliseconds 700; Front
Ctl workspace-1; Start-Sleep -Milliseconds 900
Ctl fly
Save-Shot running.png
State 'before Stop-Process'
Stop-Process -Id $p.Id -Force
Start-Sleep -Seconds 3
State '3 s after Stop-Process'
Log 'log.txt'
Save-Shot after-kill.png

"=== 1b. the command line of the guardian with a process that is already gone"
$s = Start-Process ./loomwm.exe -ArgumentList '--guardian', '999999' -PassThru; $null = $s.Handle; $s.WaitForExit(5000) | Out-Null
"guardian of a missing process with no table: exit $($s.ExitCode)"

"=== 2. crashes (access violation by CreateRemoteThread at address 1)"
Remove-Item $logDir -Recurse -Force -ErrorAction SilentlyContinue
Start-Process ./loomwm.exe -ArgumentList '--log'
Start-Sleep -Seconds 4
foreach ($n in 1..3) {
  Park
  State "before crash $n"
  $id = Main
  if ($id) { "crash $n injected in $id : $([Qa]::Crash([int]$id))" } else { "crash $n : nothing to crash" }
  Start-Sleep -Seconds 5
  State "5 s after crash $n"
}
Log 'log.txt'
Save-Shot after-crashes.png

"=== 3. clean quit"
$i = 0
foreach ($w in [Qa]::Windows($classes)) { [void][Qa]::MoveWindow([IntPtr][Convert]::ToInt64($w.Substring(0, 8), 16), 60 + 300 * $i, 80 + 90 * $i, 900, 600, $true); $i++ }
Start-Sleep -Seconds 1
State 'before starting (what quit must give back)'
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru
$null = $p.Handle
Start-Sleep -Seconds 4
Park
State 'running, two windows parked'
"--- log.old.txt is the log of the run before"; Log 'log.old.txt'
Ctl quit
$p.WaitForExit(5000) | Out-Null
"loomwm exit code: $($p.ExitCode)"
Start-Sleep -Seconds 2
State 'after quit'
Log 'log.txt'
Ctl quit
