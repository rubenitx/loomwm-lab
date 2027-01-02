# What controls.ps1 and monkey.ps1 share: input as a hand would give it, what loomwm says, test windows,
# and a thread of its own that asks the main loop every 15 ms how long it takes to answer.
param()
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -TypeDefinition @"
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
public static class Cert {
  [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr v);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowW(string c, string t);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, int[] r);
  [DllImport("user32.dll")] public static extern bool GetClipCursor(int[] r);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool GetGUIThreadInfo(uint tid, long[] info);
  [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern IntPtr SendMessageTimeoutW(IntPtr h, uint m, IntPtr w, IntPtr l, uint f, uint ms, out IntPtr r);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, int d, IntPtr e);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint f, IntPtr e);
  [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vk);
  [DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr h, int id, uint mods, uint vk);
  [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr h, int id);
  [DllImport("ntdll.dll")] public static extern int NtSuspendProcess(IntPtr h);
  [DllImport("ntdll.dll")] public static extern int NtResumeProcess(IntPtr h);

  public static string Title(IntPtr h) { var s = new StringBuilder(300); GetWindowTextW(h, s, 300); return s.ToString(); }
  public static string Class(IntPtr h) { var s = new StringBuilder(100); GetClassNameW(h, s, 100); return s.ToString(); }

  // The pinger.
  public static volatile string Doing = "starting";
  static volatile bool on;
  static Thread thread;
  public static readonly List<double> Took = new List<double>();
  public static readonly List<string> Slow = new List<string>();
  public static int Lost;
  static readonly Stopwatch clock = new Stopwatch();
  // Witnesses: whether the machine itself, Explorer or the compositor stood still at the same time.
  class Witness { public string Name; public readonly List<double[]> Held = new List<double[]>(); }
  static readonly List<Witness> witnesses = new List<Witness>();
  [DllImport("dwmapi.dll")] static extern int DwmFlush();
  static void Watch(string name, double usual, Action act, ThreadPriority how = ThreadPriority.AboveNormal) {
    var w = new Witness { Name = name }; witnesses.Add(w);
    var t = new Thread(() => { while (on) { var from = clock.Elapsed.TotalMilliseconds; act(); var to = clock.Elapsed.TotalMilliseconds; if (to - from > usual) lock (w.Held) w.Held.Add(new double[] { from, to }); } });
    t.IsBackground = true; t.Priority = how; t.Start();
  }
  static string Meanwhile(double from, double to) {
    var s = "";
    foreach (var w in witnesses) { double most = 0; lock (w.Held) foreach (var x in w.Held) if (x[1] > from && x[0] < to) most = Math.Max(most, x[1] - x[0]); if (most > 0) s += string.Format("  {0} {1:0}", w.Name, most); }
    return s == "" ? "  [only us]" : "  [" + s.Trim() + "]";
  }
  public static void Start() {
    on = true; clock.Start(); witnesses.Clear();
    Watch("machine", 50, () => Thread.Sleep(10));
    Watch("explorer", 50, () => { IntPtr q; SendMessageTimeoutW(FindWindowW("Progman", null), 0, IntPtr.Zero, IntPtr.Zero, 0, 3000, out q); Thread.Sleep(10); });
    // Two milliseconds of work that wait for their turn as those of anybody do: the ones that draw in software too.
    Watch("turn", 60, () => { Thread.Sleep(8); var w = Stopwatch.StartNew(); double x = 1; for (int i = 0; i < 400000; i++) x = Math.Sqrt(x + i); if (x < 0) on = false; }, ThreadPriority.Normal);
    Watch("compositor", 90, () => { if (DwmFlush() != 0) Thread.Sleep(15); });
    thread = new Thread(() => {
      IntPtr h = IntPtr.Zero; IntPtr r;
      while (on) {
        if (h == IntPtr.Zero || !IsWindow(h)) { h = FindWindowW("loomwm", "loomwm control"); if (h == IntPtr.Zero) { Thread.Sleep(15); continue; } }
        var before = Doing;
        var w = Stopwatch.StartNew();
        var ok = SendMessageTimeoutW(h, 0, IntPtr.Zero, IntPtr.Zero, 0, 2000, out r);
        var ms = w.Elapsed.TotalMilliseconds;
        if (ok == IntPtr.Zero && !IsWindow(h)) continue;
        lock (Took) {
          Took.Add(ms);
          if (ok == IntPtr.Zero) Lost++;
          if (ms > 30) Slow.Add(string.Format("{0,8:0.0} ms at {1,7:0.0} s  {2} -> {3}", ms, clock.Elapsed.TotalSeconds, before, Doing));
        }
        Thread.Sleep(15);
      }
    });
    thread.IsBackground = true; thread.Priority = ThreadPriority.AboveNormal; thread.Start();
  }
  public static void Stop() { on = false; if (thread != null) thread.Join(3000); }
  public static void Forget() { lock (Took) { Took.Clear(); Slow.Clear(); Lost = 0; } }
  public static string Report(string name) {
    lock (Took) {
      if (Took.Count == 0) return name + ": nothing measured";
      var s = Took.ToArray(); Array.Sort(s);
      Func<double, double> p = q => s[Math.Min(s.Length - 1, (int)(s.Length * q))];
      int over100 = 0, over250 = 0; foreach (var x in s) { if (x > 100) over100++; if (x > 250) over250++; }
      return string.Format("{0}: n={1} p50={2:0.00} p99={3:0.0} p99.9={4:0.0} worst={5:0.0} ms  over100={6} over250={7} unanswered={8}", name, s.Length, p(0.5), p(0.99), p(0.999), s[s.Length - 1], over100, over250, Lost);
    }
  }
  public static string[] Worst(int n) {
    lock (Took) {
      var l = new List<string>(Slow);
      l.Sort((a, b) => double.Parse(b.Substring(0, 8)).CompareTo(double.Parse(a.Substring(0, 8))));
      l = l.GetRange(0, Math.Min(n, l.Count));
      for (int i = 0; i < l.Count; i++) { double ms = double.Parse(l[i].Substring(0, 8)), at = double.Parse(l[i].Substring(15, 7)) * 1000; if (ms > 90) l[i] = l[i].Insert(24, Meanwhile(at - ms, at)); }
      return l.ToArray();
    }
  }
}
"@
[void][Cert]::SetProcessDpiAwarenessContext([IntPtr]-4)
$Z = [IntPtr]::Zero
# The machines of GitHub may come with this dialog open.
Get-Process SystemPropertiesPerformance -ErrorAction SilentlyContinue | Stop-Process -Force
$Bin = (Get-Location).Path
$Out = (Resolve-Path ../out).Path
$Toml = "$env:APPDATA\loomwm\settings.toml"

function Down([int]$vk) { $e = if ($vk -in 0x21,0x22,0x23,0x24,0x25,0x26,0x27,0x28,0x2D,0x2E,0x5B,0x5C,0x5D,0xA3,0xA5) { 1 } else { 0 }; [Cert]::keybd_event($vk, 0, $e, $Z) }
function Up([int]$vk) { $e = if ($vk -in 0x21,0x22,0x23,0x24,0x25,0x26,0x27,0x28,0x2D,0x2E,0x5B,0x5C,0x5D,0xA3,0xA5) { 1 } else { 0 }; [Cert]::keybd_event($vk, 0, (2 -bor $e), $Z) }
function Tap([int]$vk, [int]$ms = 20) { Down $vk; Start-Sleep -Milliseconds $ms; Up $vk; Start-Sleep -Milliseconds $ms }
function Chord([int[]]$mods, [int]$vk) { foreach ($m in $mods) { Down $m; Start-Sleep -Milliseconds 15 }; Tap $vk; [array]::Reverse($mods); foreach ($m in $mods) { Up $m; Start-Sleep -Milliseconds 15 } }
function Move-To($x, $y) { [void][Cert]::SetCursorPos($x, $y); [Cert]::mouse_event(1, 0, 0, 0, $Z); Start-Sleep -Milliseconds 30 }
function Button([int]$flag) { [Cert]::mouse_event($flag, 0, 0, 0, $Z); Start-Sleep -Milliseconds 40 }
function Click($x, $y) { Move-To $x $y; Start-Sleep -Milliseconds 90; Button 2; Button 4 }
function Middle($x, $y) { Move-To $x $y; Start-Sleep -Milliseconds 90; Button 0x20; Button 0x40 }
function Wheel($d) { [Cert]::mouse_event(0x800, 0, 0, $d, $Z); Start-Sleep -Milliseconds 40 }
function Front { [Cert]::Title([Cert]::GetForegroundWindow()) }

function Loomc { & "$Bin\loomc.exe" @args 2>&1 }
function Loom([string]$c, [int]$ms = 600) { Loomc $c | Out-Null; Start-Sleep -Milliseconds $ms }
# What loomwm says, as it is and taken apart.
function State {
  $lines = @(Loomc state)
  $s = @{ lines = $lines; open = ''; press = @(); tab = @(); found = @(); seats = @(); hand = '' }
  foreach ($l in $lines) {
    if ($l -match '^open (.*)$') { $s.open = $Matches[1] }
    elseif ($l -match '^press (-?\d+) (-?\d+) (\d+) (.*)$') { $s.press += [pscustomobject]@{ X = [int]$Matches[1]; Y = [int]$Matches[2]; W = [int]$Matches[3]; Tap = $Matches[4] } }
    elseif ($l -match '^tab (\d+) (.*)$') { $s.tab += [pscustomobject]@{ I = [int]$Matches[1]; Tap = $Matches[2] } }
    elseif ($l -match '^found (\d+) (.*?) \| (.*?) \| (.*)$') { $s.found += [pscustomobject]@{ Hit = $Matches[2]; Title = $Matches[3]; Detail = $Matches[4] } }
    elseif ($l -match '^hand ') { $s.hand = $l }
    elseif ($l -match '^(.) w(\d+) Kind\.(\w+) shown=(\w+) want (-?\d+),(-?\d+) (\d+)x(\d+) real (-?\d+),(-?\d+) (\d+)x(\d+) .*\| (.*)$') {
      $m = $Matches; $s.seats += [pscustomobject]@{ Focus = $m[1] -eq '*'; Space = [int]$m[2]; Kind = $m[3]; Shown = $m[4] -eq 'true'; X = [int]$m[5]; Y = [int]$m[6]; W = [int]$m[7]; H = [int]$m[8]; RX = [int]$m[9]; RY = [int]$m[10]; RW = [int]$m[11]; RH = [int]$m[12]; Title = $m[13] }
    }
  }
  $s
}
function Open-Now { (State).open }
function Shot([string]$Name) {
  $b = [System.Windows.Forms.SystemInformation]::VirtualScreen; $i = New-Object System.Drawing.Bitmap $b.Width, $b.Height
  $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($b.Left, $b.Top, 0, 0, $i.Size); $i.Save("$Out\$Name.png"); $g.Dispose(); $i.Dispose()
}
function Running { @(Get-CimInstance Win32_Process -Filter "Name='loomwm.exe'" | Where-Object { $_.CommandLine -notmatch '--guardian' }) }
function Start-Loom($settings = '[look]') {
  New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null
  if ($null -ne $settings) { Set-Content $Toml $settings }
  # As people run it, $NoLog: writing its log down may keep the main loop waiting for the disk of the bench.
  $with = if ($NoLog) { @{} } else { @{ ArgumentList = '--log' } }
  Start-Process "$Bin\loomwm.exe" @with -RedirectStandardError "$Out\err-$([DateTime]::Now.Ticks).txt" -WorkingDirectory $Bin
  Start-Sleep -Seconds 4
}

# A process of its own with windows titled as asked, so that it can be hung or killed alone.
Set-Content "$env:TEMP\cert-forms.ps1" @'
param([string]$Titles, [int]$Slow = 0)
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @"
public class SlowForm : System.Windows.Forms.Form {
  public int Delay;
  protected override void WndProc(ref System.Windows.Forms.Message m) { if (Delay > 0) System.Threading.Thread.Sleep(Delay); base.WndProc(ref m); }
}
"@
$i = 0
$all = foreach ($t in $Titles.Split(',')) { $i++; $f = New-Object SlowForm; $f.Text = $t; $f.StartPosition = 'Manual'; $f.Size = New-Object System.Drawing.Size 600, 450; $f.Location = New-Object System.Drawing.Point (80 * $i), (80 * $i); $f.Show(); $f }
if ($Slow) { $late = New-Object System.Windows.Forms.Timer; $late.Interval = 2500; $late.Add_Tick({ $late.Stop(); foreach ($f in $all) { $f.Delay = $Slow } }); $late.Start() }
[System.Windows.Forms.Application]::Run()
'@
function Forms([string]$Titles, [int]$Slow = 0) {
  $p = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', "$env:TEMP\cert-forms.ps1", '-Titles', "`"$Titles`"", '-Slow', $Slow -PassThru
  $first = $Titles.Split(',')[0]
  foreach ($t in 1..60) { if ([Cert]::FindWindowW([NullString]::Value, $first) -ne $Z) { break }; Start-Sleep -Milliseconds 300 }
  Start-Sleep -Milliseconds 700
  $p
}
