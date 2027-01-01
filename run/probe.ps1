# Walks loomwm through layouts of one, two and three monitors and says of every check whether it holds.
# It changes the monitors of the machine it runs on and moves and closes windows: run it on the bench only.
# Takes mouse.ps1, scale.ps1 and lib.ps1 (Add-Monitors) from beside it, as on the bench, or from ../habits.
#   ./screens.ps1 -Layouts home1,home2left -Bin . -Out ../out
param([string[]]$Layouts = @('home1','home2left','home2right','home3','work','workmiddle','mixed'), [string]$Bin = '.', [string]$Out = '../out', [string]$Only = '')
$ErrorActionPreference = 'Continue'
$Bin = (Resolve-Path $Bin).Path; New-Item -ItemType Directory -Force $Out | Out-Null; $Out = (Resolve-Path $Out).Path
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -TypeDefinition @"
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class Scr {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct DEVMODE {
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string name; public ushort spec, driver, size, extra; public uint fields;
    public int x, y; public uint orient, fixedOutput; public short color, duplex, yres, tt, collate;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string form; public ushort logPixels; public uint bpp, w, h, flags, freq, a, b, c, d, e, f, g, i; }
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct DEVICE {
    public int cb; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string name;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string text; public int state;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string id; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string key; }
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int l, t, r, b; }
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct INFO { public int cb; public RECT mon, work; public uint flags; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string name; }
  delegate bool MonProc(IntPtr m, IntPtr dc, ref RECT r, IntPtr p);
  delegate bool WinProc(IntPtr h, IntPtr p);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool EnumDisplayDevicesW(string d, int i, ref DEVICE dd, int f);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool EnumDisplaySettingsW(string d, int mode, ref DEVMODE dm);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int ChangeDisplaySettingsExW(string d, ref DEVMODE dm, IntPtr w, uint f, IntPtr p);
  [DllImport("user32.dll", CharSet = CharSet.Unicode, EntryPoint = "ChangeDisplaySettingsExW")] static extern int Commit(IntPtr d, IntPtr dm, IntPtr w, uint f, IntPtr p);
  [DllImport("user32.dll")] static extern bool EnumDisplayMonitors(IntPtr dc, IntPtr clip, MonProc proc, IntPtr p);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool GetMonitorInfoW(IntPtr m, ref INFO i);
  [DllImport("shcore.dll")] static extern int GetDpiForMonitor(IntPtr m, int kind, out uint x, out uint y);
  [DllImport("user32.dll")] static extern bool EnumWindows(WinProc p, IntPtr l);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindowW(string c, string t);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern IntPtr GetAncestor(IntPtr h, uint f);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out RECT r, int size);
  [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr v);
  [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a, bool i, int pid);
  [DllImport("kernel32.dll")] public static extern bool TerminateProcess(IntPtr p, uint code);

  static bool Device(string name, out DEVMODE dm) {
    dm = new DEVMODE(); dm.size = (ushort)Marshal.SizeOf(typeof(DEVMODE));
    return EnumDisplaySettingsW(name, -1, ref dm);
  }
  /// Every display adapter output there is, attached or not.
  public static string[] Devices() {
    var o = new List<string>();
    for (int i = 0; i < 32; i++) { var d = new DEVICE(); d.cb = Marshal.SizeOf(typeof(DEVICE)); if (!EnumDisplayDevicesW(null, i, ref d, 0)) break; o.Add(d.name + "|" + d.text + "|" + (d.state & 1)); }
    return o.ToArray();
  }
  /// Writes one output to the registry; Apply makes it so. w = 0 detaches it.
  public static int Set(string name, int x, int y, int w, int h, int orient, bool primary) {
    DEVMODE dm; if (!Device(name, out dm)) { dm = new DEVMODE(); dm.size = (ushort)Marshal.SizeOf(typeof(DEVMODE)); }
    dm.fields = 0x20 | 0x80000 | 0x100000; dm.x = x; dm.y = y; dm.w = (uint)w; dm.h = (uint)h;
    if (w != 0) { dm.fields |= 0x80 | 0x40000; dm.orient = (uint)orient; dm.bpp = 32; }
    return ChangeDisplaySettingsExW(name, ref dm, IntPtr.Zero, 1u | 0x10000000u | (primary ? 0x10u : 0u), IntPtr.Zero);
  }
  public static int Apply() { return Commit(IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, 0, IntPtr.Zero); }
  /// "device x y w h wx wy ww wh dpi primary" of the monitors in use, as Windows has them now.
  public static string[] Monitors() {
    var o = new List<string>();
    EnumDisplayMonitors(IntPtr.Zero, IntPtr.Zero, delegate(IntPtr m, IntPtr dc, ref RECT r, IntPtr p) {
      var i = new INFO(); i.cb = Marshal.SizeOf(typeof(INFO)); GetMonitorInfoW(m, ref i); uint x, y; GetDpiForMonitor(m, 0, out x, out y);
      o.Add(String.Join(" ", i.name, i.mon.l, i.mon.t, i.mon.r - i.mon.l, i.mon.b - i.mon.t, i.work.l, i.work.t, i.work.r - i.work.l, i.work.b - i.work.t, x, i.flags & 1));
      return true; }, IntPtr.Zero);
    return o.ToArray();
  }
  /// "handle|title|x y w h" of our visible windows.
  public static string[] Ours() {
    var o = new List<string>();
    EnumWindows(delegate(IntPtr h, IntPtr p) {
      var c = new StringBuilder(64); GetClassNameW(h, c, 64);
      if (c.ToString() == "loomwm" && IsWindowVisible(h)) { var t = new StringBuilder(64); GetWindowTextW(h, t, 64); RECT r; GetWindowRect(h, out r); o.Add(h + "|" + t + "|" + r.l + " " + r.t + " " + (r.r - r.l) + " " + (r.b - r.t)); }
      return true; }, IntPtr.Zero);
    return o.ToArray();
  }
  public static string Title(IntPtr h) { var t = new StringBuilder(200); GetWindowTextW(h, t, 200); return t.ToString(); }
  public static string Class(IntPtr h) { var t = new StringBuilder(200); GetClassNameW(h, t, 200); return t.ToString(); }
  /// As it is seen, without the invisible borders.
  public static int[] Frame(IntPtr h) {
    RECT r; if (DwmGetWindowAttribute(h, 9, out r, 16) != 0) GetWindowRect(h, out r);
    return new int[] { r.l, r.t, r.r - r.l, r.b - r.t };
  }
}
"@
[void][Scr]::SetProcessDpiAwarenessContext([IntPtr]-4)
$kit = if (Test-Path "$PSScriptRoot\lib.ps1") { $PSScriptRoot } else { "$PSScriptRoot\..\habits" }
. "$kit\lib.ps1"
. "$kit\mouse.ps1"
. "$kit\scale.ps1"

# ---------------------------------------------------------------- saying what holds
$script:layout = ''; $script:counts = [ordered]@{}; $script:pics = 0
function Check([string]$What, [bool]$Ok, $Seen = '') {
  if (-not $script:counts.Contains($script:layout)) { $script:counts[$script:layout] = @(0, 0) }
  $script:counts[$script:layout][0]++
  if ($Ok) { "  ok    [$($script:layout)] $What" } else { $script:counts[$script:layout][1]++; "  FAIL  [$($script:layout)] $What   seen: $Seen" }
}

# ---------------------------------------------------------------- the machine
function Rc($x, $y, $w, $h) { [pscustomobject]@{ X = [int]$x; Y = [int]$y; W = [int]$w; H = [int]$h } }
function Touches($a, $b) { $a.X -lt $b.X + $b.W -and $b.X -lt $a.X + $a.W -and $a.Y -lt $b.Y + $b.H -and $b.Y -lt $a.Y + $a.H }
function Inside($a, $b, $slack = 0) { $a.X -ge $b.X - $slack -and $a.Y -ge $b.Y - $slack -and $a.X + $a.W -le $b.X + $b.W + $slack -and $a.Y + $a.H -le $b.Y + $b.H + $slack }
function Near($a, $b, $d = 3) { [Math]::Abs($a.X - $b.X) -le $d -and [Math]::Abs($a.Y - $b.Y) -le $d -and [Math]::Abs($a.W - $b.W) -le $d -and [Math]::Abs($a.H - $b.H) -le $d }
function Show-Rect($r) { "$($r.X),$($r.Y) $($r.W)x$($r.H)" }
function Screens {
  foreach ($l in [Scr]::Monitors()) {
    $f = $l -split ' '
    [pscustomobject]@{ Name = $f[0]; Bounds = (Rc $f[1] $f[2] $f[3] $f[4]); Work = (Rc $f[5] $f[6] $f[7] $f[8]); Scale = [int]$f[9] / 96.0; Primary = $f[10] -eq '1' }
  }
}
function Screen-Of($r) {
  $cx = $r.X + [int]($r.W / 2); $cy = $r.Y + [int]($r.H / 2)
  Screens | Where-Object { $cx -ge $_.Bounds.X -and $cx -lt $_.Bounds.X + $_.Bounds.W -and $cy -ge $_.Bounds.Y -and $cy -lt $_.Bounds.Y + $_.Bounds.H } | Select-Object -First 1
}
function Screen-Named($n) { Screens | Where-Object Name -eq $n }
function Handle([string]$Title) { [Scr]::FindWindowW([NullString]::Value, $Title) }
function Frame($h) { $f = [Scr]::Frame($h); Rc $f[0] $f[1] $f[2] $f[3] }
function Front { [Scr]::Title([Scr]::GetForegroundWindow()) }
function Picture-Of($mon, [string]$Name) {
  $b = $mon.Bounds; $i = New-Object System.Drawing.Bitmap $b.W, $b.H
  $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($b.X, $b.Y, 0, 0, $i.Size)
  $i.Save("$Out\$($script:layout)-$Name.png"); $g.Dispose(); $i.Dispose(); $script:pics++
}
function Pictures([string]$Name) { $n = 1; foreach ($m in Screens | Sort-Object { $_.Bounds.X }, { $_.Bounds.Y }) { Picture-Of $m "$Name-$n"; $n++ } }

# ---------------------------------------------------------------- the desk
function Loom([string]$Command) { & "$Bin\loomc.exe" $Command | Out-Null }
function Ints($s) { [regex]::Matches($s, '-?\d+') | ForEach-Object { [int]$_.Value } }
function State {
  $mons = @(); $wins = @()
  foreach ($l in & "$Bin\loomc.exe" state) {
    if ($l -match '^monitor (\S+) (.*?) work (.*?) scale (\S+) shows (\d+)') {
      $b = @(Ints $Matches[2]); $w = @(Ints $Matches[3])
      $mons += [pscustomobject]@{ Name = $Matches[1]; Bounds = (Rc $b[0] $b[1] $b[2] $b[3]); Work = (Rc $w[0] $w[1] $w[2] $w[3]); Scale = [double]$Matches[4]; Shows = [int]$Matches[5] }
    } elseif ($l -match '^(.) w(\d+) Kind\.(\w+) shown=(\w+) want (-?\d+),(-?\d+) (\d+)x(\d+) real (-?\d+),(-?\d+) (\d+)x(\d+) .*?\| (.*)$') {
      $m = $Matches
      $wins += [pscustomobject]@{ Focus = $m[1] -eq '*'; Space = [int]$m[2]; Kind = $m[3]; Shown = $m[4] -eq 'true'; Want = (Rc $m[5] $m[6] $m[7] $m[8]); Real = (Rc $m[9] $m[10] $m[11] $m[12]); Title = $m[13] }
    }
  }
  [pscustomobject]@{ Monitors = $mons; Windows = $wins }
}
function Focused { (State).Windows | Where-Object Focus | Select-Object -First 1 }
function Row($title) { (State).Windows | Where-Object Title -eq $title }

# What is wrong with the desk right now; nothing when all is well.
function Wrong([switch]$Paused) {
  $s = State; $real = @(Screens); $bad = @()
  if ($s.Monitors.Count -ne $real.Count) { $bad += "the model has $($s.Monitors.Count) monitors, Windows $($real.Count)" }
  foreach ($m in $real) {
    $k = $s.Monitors | Where-Object Name -eq $m.Name
    if (-not $k) { $bad += "monitor $($m.Name) unknown"; continue }
    if (-not (Near $k.Bounds $m.Bounds 0) -or [Math]::Abs($k.Scale - $m.Scale) -gt 0.01) { $bad += "$($m.Name) model $(Show-Rect $k.Bounds) x$($k.Scale), real $(Show-Rect $m.Bounds) x$($m.Scale)" }
    if (-not (Near $k.Work $m.Work 0)) { $bad += "$($m.Name) work model $(Show-Rect $k.Work) real $(Show-Rect $m.Work)" }
    $strip = [int][Math]::Round(44 * $m.Scale)
    if ([Math]::Abs(($m.Work.Y - $m.Bounds.Y) - $strip) -gt 1) { $bad += "$($m.Name) keeps $($m.Work.Y - $m.Bounds.Y) px for the islands, not $strip" }
  }
  foreach ($t in $script:titles) { if (-not ($s.Windows | Where-Object Title -eq $t)) { $bad += "$t is not looked after" } }
  foreach ($w in $s.Windows) {
    $h = Handle $w.Title
    if ($h -eq [IntPtr]::Zero) { continue }
    $r = Frame $h
    $on = @($real | Where-Object { Touches $r $_.Bounds })
    $view = $w.Shown -and @($real | Where-Object { Touches $w.Want $_.Bounds }).Count -gt 0
    # A column partly out of view that would show on the next monitor is parked instead.
    if ($view -and $w.Kind -ne 'Floating') {
      $own = Screen-Of $w.Want
      if (@($real | Where-Object { (-not $own -or $_.Name -ne $own.Name) -and (Touches $w.Want $_.Bounds) }).Count -gt 0 -and (-not $own -or $on.Count -eq 0)) { $view = $false }
    }
    if ($view) {
      $d = [Math]::Max([Math]::Abs($r.X - $w.Want.X), [Math]::Abs($r.Y - $w.Want.Y))
      if ($d -gt 3 -or [Math]::Abs($r.W - $w.Want.W) -gt 40 -or [Math]::Abs($r.H - $w.Want.H) -gt 40) { $bad += "$($w.Title) ($($w.Kind)) wants $(Show-Rect $w.Want) is at $(Show-Rect $r)" }
      if ($w.Kind -ne 'Floating' -and $on.Count -ne 1) { $bad += "$($w.Title) is on $($on.Count) monitors at $(Show-Rect $r)" }
      if ($w.Focus -and -not ($on | Where-Object { Inside $r $_.Bounds 1 })) { $bad += "$($w.Title) has the keyboard and is not whole: $(Show-Rect $r)" }
    } elseif ($on.Count -gt 0 -and -not [Scr]::IsIconic($h) -and -not $Paused) {
      $bad += "$($w.Title) should be out of sight (space $($w.Space) shown=$($w.Shown) want $(Show-Rect $w.Want)) and is at $(Show-Rect $r)"
    }
  }
  if (-not $Paused) {
    $f = $s.Windows | Where-Object Focus | Select-Object -First 1
    $front = [Scr]::GetForegroundWindow(); $root = [Scr]::GetAncestor($front, 3)
    if ($f) {
      if ([Scr]::Title($front) -ne $f.Title -and [Scr]::Title($root) -ne $f.Title) { $bad += "the keyboard is on '$([Scr]::Title($front))' [$([Scr]::Class($front))], the model says '$($f.Title)'" }
    }
  }
  $bad
}

# Our own windows at rest: one strip of islands at the top of each monitor and nothing else left over.
function Leftovers {
  $real = @(Screens); $bad = @()
  $ours = @([Scr]::Ours() | ForEach-Object { $f = $_ -split '\|'; $n = $f[2] -split ' '; [pscustomobject]@{ Title = $f[1]; At = (Rc $n[0] $n[1] $n[2] $n[3]) } })
  foreach ($t in 'loomwm stage', 'loomwm overview', 'loomwm search', 'loomwm landing') {
    foreach ($w in $ours | Where-Object Title -eq $t) { $bad += "$t left at $(Show-Rect $w.At)" }
  }
  $strips = @($ours | Where-Object Title -eq 'loomwm')
  foreach ($m in $real) {
    if (@($real).Count -and -not ($strips | Where-Object { $_.At.X -eq $m.Bounds.X -and $_.At.Y -eq $m.Bounds.Y -and $_.At.W -eq $m.Bounds.W })) { $bad += "no islands at the top of $($m.Name) $(Show-Rect $m.Bounds)" }
  }
  if ($strips.Count -ne $real.Count) { $bad += "$($strips.Count) strips of islands: $(($strips | ForEach-Object { Show-Rect $_.At }) -join ' / ')" }
  $bad
}

# Waits for the desk to be right, four seconds at most.
function Desk-Ok([string]$What, [switch]$Strips, [switch]$Paused, [int]$Ms = 4000) {
  $sw = [Diagnostics.Stopwatch]::StartNew()
  do {
    Start-Sleep -Milliseconds 250
    $bad = @(Wrong -Paused:$Paused)
    if ($Strips) { $bad += @(Leftovers) }
  } while ($bad.Count -gt 0 -and $sw.ElapsedMilliseconds -lt $Ms)
  Check $What ($bad.Count -eq 0) (($bad | Select-Object -First 6) -join '; ')
}

# Where everything is, to compare after going and coming back.
function Snapshot { $o = @{}; foreach ($w in (State).Windows) { $o[$w.Title] = $w }; $o }
function Same([string]$What, $was, [int]$Ms = 3000) {
  $sw = [Diagnostics.Stopwatch]::StartNew()
  do {
    $now = Snapshot; $bad = @()
    foreach ($t in $was.Keys) {
      $a = $was[$t]; $b = $now[$t]
      if (-not $b) { $bad += "$t gone" }
      elseif ($a.Space -ne $b.Space -or $a.Kind -ne $b.Kind -or -not (Near $a.Want $b.Want 3)) { $bad += "$t was w$($a.Space) $($a.Kind) $(Show-Rect $a.Want), now w$($b.Space) $($b.Kind) $(Show-Rect $b.Want)" }
    }
    if ($bad.Count) { Start-Sleep -Milliseconds 300 }
  } while ($bad.Count -gt 0 -and $sw.ElapsedMilliseconds -lt $Ms)
  Check $What ($bad.Count -eq 0) (($bad | Select-Object -First 5) -join '; ')
}

# ---------------------------------------------------------------- arrangements of monitors
function M($dev, $x, $y, $w, $h, $scale, [switch]$Primary, [int]$Turn = 0) { [pscustomobject]@{ Dev = $dev; X = $x; Y = $y; W = $w; H = $h; Scale = $scale; Primary = [bool]$Primary; Turn = $Turn } }
$Plans = @{
  home1      = @((M L 0 0 1920 1080 125 -Primary))
  home2left  = @((M L 0 0 1920 1080 125 -Primary), (M A -1920 0 1920 1080 100))
  home2right = @((M L 0 0 1920 1080 125 -Primary), (M A 1920 0 1920 1080 100))
  home3      = @((M A 0 0 2560 1440 100 -Primary), (M L 320 1440 1920 1080 125))
  work       = @((M L 0 0 1920 1080 100 -Primary), (M A -3840 0 1920 1080 100), (M B -1920 0 1920 1080 100))
  workmiddle = @((M A 0 0 1920 1080 100 -Primary), (M L -1920 0 1920 1080 125), (M B -3840 0 1920 1080 100))
  mixed      = @((M A 0 0 3840 2160 200 -Primary), (M L 3840 0 1920 1080 100), (M B 5760 0 1080 1920 100 -Turn 1))
}
$script:dev = @{ L = '\\.\DISPLAY1' }
# The one made primary goes to 0,0 and the others with it.
function Normal($plan) {
  $p = $plan | Where-Object Primary | Select-Object -First 1
  if (-not $p) { $p = $plan[0] }
  foreach ($m in $plan) { M $m.Dev ($m.X - $p.X) ($m.Y - $p.Y) $m.W $m.H $m.Scale -Primary:($m.Dev -eq $p.Dev) -Turn $m.Turn }
}
# Asks Windows for an arrangement and no more than that: what follows is loomwm's business.
function Request($plan) {
  $plan = @(Normal $plan)
  $order = @($plan | Where-Object Primary) + @($plan | Where-Object { -not $_.Primary })
  $codes = @()
  foreach ($m in $order) { $codes += "$($m.Dev)=$([Scr]::Set($script:dev[$m.Dev], $m.X, $m.Y, $m.W, $m.H, $m.Turn, $m.Primary))" }
  foreach ($d in $script:dev.Keys) { if (-not ($plan | Where-Object Dev -eq $d)) { $codes += "$d off=$([Scr]::Set($script:dev[$d], 0, 0, 0, 0, 0, $false))" } }
  $codes += "apply=$([Scr]::Apply())"
  $script:codes = $codes -join ' '
}
function Set-Scales($plan) {
  foreach ($m in $plan) {
    $s = Screen-Named $script:dev[$m.Dev]
    if ($s -and [Math]::Abs($s.Scale * 100 - $m.Scale) -gt 1) { [void][Dpi]::Scale($script:dev[$m.Dev], $m.Scale); Start-Sleep -Milliseconds 700 }
  }
}
function Is-So($plan) {
  $real = @(Screens); if ($real.Count -ne @($plan).Count) { return $false }
  foreach ($m in Normal $plan) {
    $s = $real | Where-Object Name -eq $script:dev[$m.Dev]
    if (-not $s -or $s.Bounds.X -ne $m.X -or $s.Bounds.Y -ne $m.Y -or $s.Bounds.W -ne $m.W -or $s.Bounds.H -ne $m.H -or [Math]::Abs($s.Scale * 100 - $m.Scale) -gt 1) { return $false }
  }
  $true
}
function Arrange($plan, [int]$Settle = 2500) {
  Request $plan; Start-Sleep -Milliseconds 1200; Set-Scales $plan
  if (-not (Is-So $plan)) { Request $plan; Start-Sleep -Seconds 2; Set-Scales $plan }
  Start-Sleep -Milliseconds $Settle
  if (-not (Is-So $plan)) { "  note  [$($script:layout)] Windows would not be arranged so ($($script:codes)): $([Scr]::Monitors() -join ' | ')" }
}
function Without($plan, $dev) {
  $rest = @($plan | Where-Object Dev -ne $dev)
  if (-not ($rest | Where-Object Primary)) { $first = $rest[0]; $rest = @($rest | ForEach-Object { M $_.Dev $_.X $_.Y $_.W $_.H $_.Scale -Primary:($_.Dev -eq $first.Dev) -Turn $_.Turn }) }
  $rest
}
function Changed($plan, $dev, [hashtable]$with) {
  @($plan | ForEach-Object {
    $m = M $_.Dev $_.X $_.Y $_.W $_.H $_.Scale -Primary:$_.Primary -Turn $_.Turn
    if ($m.Dev -eq $dev) { foreach ($k in $with.Keys) { $m.$k = $with[$k] } }
    $m
  })
}
function As-Primary($plan, $dev) { @($plan | ForEach-Object { M $_.Dev $_.X $_.Y $_.W $_.H $_.Scale -Primary:($_.Dev -eq $dev) -Turn $_.Turn }) }

# ---------------------------------------------------------------- windows of our own
Set-Content "$Out\forms.ps1" @'
param([string]$Spec, [switch]$Unaware)
Add-Type -Namespace F -Name N -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(System.IntPtr v);'
if (-not $Unaware) { [void][F.N]::SetProcessDpiAwarenessContext([IntPtr]-4) }
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$script:all = @{}; $script:usual = @{}
foreach ($l in Get-Content $Spec) {
  $f = $l -split ' '; $w = New-Object System.Windows.Forms.Form; $w.Text = $f[0]; $w.StartPosition = 'Manual'; $w.AutoScaleMode = 'None'
  $w.BackColor = [System.Drawing.Color]::FromArgb(255, 60 + (37 * $script:all.Count) % 160, 90 + (67 * $script:all.Count) % 140, 140)
  $t = New-Object System.Windows.Forms.Label; $t.Text = $f[0]; $t.Font = New-Object System.Drawing.Font 'Segoe UI', 36; $t.AutoSize = $true; $w.Controls.Add($t)
  $w.Location = New-Object System.Drawing.Point ([int]$f[1]), ([int]$f[2]); $w.Size = New-Object System.Drawing.Size ([int]$f[3]), ([int]$f[4]); $w.Show(); $script:all[$f[0]] = $w
}
$cmd = "$Spec.cmd"
$tick = New-Object System.Windows.Forms.Timer; $tick.Interval = 100
$tick.Add_Tick({
  if (-not (Test-Path $cmd)) { return }
  $f = (Get-Content $cmd -Raw).Trim() -split ' '; Remove-Item $cmd
  $w = $script:all[$f[1]]
  switch ($f[0]) {
    'dialog' { $d = New-Object System.Windows.Forms.Form; $d.Text = "Dialog-$($f[1])"; $d.StartPosition = 'CenterParent'; $d.Size = New-Object System.Drawing.Size 320, 200; $d.Show($w) }
    'full' { $script:usual[$f[1]] = $w.Bounds; $w.FormBorderStyle = 'None'; $w.Bounds = New-Object System.Drawing.Rectangle ([int]$f[2]), ([int]$f[3]), ([int]$f[4]), ([int]$f[5]) }
    'unfull' { $w.FormBorderStyle = 'Sizable'; $w.Bounds = $script:usual[$f[1]] }
  }
})
$tick.Start()
[System.Windows.Forms.Application]::Run()
'@
function Forms([string]$Name, [string[]]$Lines, [switch]$Unaware) {
  $spec = "$Out\$Name.txt"; Set-Content $spec $Lines
  $a = @('-NoProfile', '-WindowStyle', 'Hidden', '-File', "$Out\forms.ps1", '-Spec', $spec); if ($Unaware) { $a += '-Unaware' }
  $p = Start-Process powershell -ArgumentList $a -PassThru
  $last = ($Lines[-1] -split ' ')[0]
  foreach ($t in 1..80) { if ((Handle $last) -ne [IntPtr]::Zero) { break }; Start-Sleep -Milliseconds 300 }
  $p
}
function Tell-Forms([string]$Command) { Set-Content "$Out\windows.txt.cmd" $Command; foreach ($t in 1..30) { Start-Sleep -Milliseconds 100; if (-not (Test-Path "$Out\windows.txt.cmd")) { break } } }

# Two windows on every monitor, and one of a program that knows nothing of scales on the primary.
function Open-Windows {
  $lines = @(); $n = 1; $script:titles = @()
  foreach ($m in Screens | Sort-Object { $_.Bounds.X }, { $_.Bounds.Y }) {
    foreach ($k in 'a', 'b') {
      $off = if ($k -eq 'a') { 60 } else { 420 }
      $lines += "M$n$k $($m.Bounds.X + $off) $($m.Bounds.Y + 160) 520 420"; $script:titles += "M$n$k"
    }
    $n++
  }
  $script:forms = @(Forms 'windows' $lines)
  $p = Screens | Where-Object Primary
  $script:forms += Forms 'unaware' @("U1 $([int](($p.Bounds.X + 200) / $p.Scale)) $([int](($p.Bounds.Y + 200) / $p.Scale)) 500 380") -Unaware
  $script:titles += 'U1'
  Start-Sleep -Milliseconds 800
}
function Start-Loom {
  $script:loom = Start-Process "$Bin\loomwm.exe" -ArgumentList '--log' -PassThru -RedirectStandardError "$Out\err-$($script:layout)-$(Get-Random).txt"
  Start-Sleep -Seconds 3
}
function Main-Loom { Get-CimInstance Win32_Process -Filter "Name='loomwm.exe'" | Where-Object { $_.CommandLine -notmatch '--guardian' } | Select-Object -First 1 }
function Alive([string]$What) { Check $What ([bool](Main-Loom)) 'no loomwm running' }

# ---------------------------------------------------------------- the machine, once
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Add-Monitors '3840x2160','2560x1440','1920x1080','1080x1920' -Count 2 | Out-Null
$found = @([Scr]::Devices() | Where-Object { $_ -match '\|.*Virtual|MTT|IDD' } | ForEach-Object { ($_ -split '\|')[0] })
if ($found.Count -lt 2) { $found = @([Scr]::Devices() | ForEach-Object { ($_ -split '\|')[0] } | Where-Object { $_ -ne '\\.\DISPLAY1' } | Select-Object -First 2) }
$primary = (Screens | Where-Object Primary).Name
$script:dev = @{ L = '\\.\DISPLAY1'; A = $found[0]; B = $found[1] }
"devices: $([Scr]::Devices() -join ' ; ')"
"L=$($script:dev.L) A=$($script:dev.A) B=$($script:dev.B) primary=$primary"
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null
Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""

$plan = $Plans['home2left']; $script:layout = 'probe'
function Show-All($what) { "--- $what"; foreach ($t in $script:titles) { $h = Handle $t; "  $t iconic=$([Scr]::IsIconic($h)) $(Show-Rect (Frame $h))" }; Screens | ForEach-Object { "  $($_.Name) $(Show-Rect $_.Bounds) primary=$($_.Primary)" } }
"MonitorRemovalRecalcBehavior: $((Get-ItemProperty 'HKCU:\Control Panel\Desktop').MonitorRemovalRecalcBehavior)"
foreach ($round in 'default', 'one') {
  if ($round -eq 'one') { Set-ItemProperty 'HKCU:\Control Panel\Desktop' MonitorRemovalRecalcBehavior 1 -Type DWord }
  Arrange $plan 3000
  Open-Windows
  Show-All "$round, no loomwm, before"
  Arrange (Without $plan 'A') 4000
  Show-All "$round, A unplugged"
  Arrange $plan 5000
  Show-All "$round, A plugged"
  foreach ($p in $script:forms) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
  Start-Sleep 2
}
