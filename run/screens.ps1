# Walks loomwm through layouts of one, two and three monitors and says of every check whether it holds.
# It changes the monitors of the machine it runs on and moves and closes windows: run it on the bench only.
# Takes mouse.ps1, scale.ps1 and lib.ps1 (Add-Monitors) from beside it, as on the bench, or from ../habits.
#   ./screens.ps1 -Layouts home1,home2left -Bin . -Out ../out
param([string[]]$Layouts = @('home1','home2left','home2right','home3','work','workmiddle','mixed'), [string]$Bin = '.', [string]$Out = '../out', [string]$Only = '')
# The machines of GitHub may come with this dialog open.
Get-Process SystemPropertiesPerformance -ErrorAction SilentlyContinue | Stop-Process -Force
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

# The monitor a window of `state` belongs to: the one showing its workspace.
function Own-Of($state, $w) { $state.Monitors | Where-Object Shows -eq $w.Space | Select-Object -First 1 }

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
  foreach ($t in $script:titles) { if (-not ($s.Windows | Where-Object Title -eq $t)) { $h = Handle $t; $bad += "$t is not looked after (iconic=$([Scr]::IsIconic($h)) visible=$([Scr]::IsWindowVisible($h)) at $(Show-Rect (Frame $h)))" } }
  foreach ($w in $s.Windows) {
    $h = Handle $w.Title
    if ($h -eq [IntPtr]::Zero) { continue }
    $r = Frame $h
    $on = @($real | Where-Object { Touches $r $_.Bounds })
    # Its monitor is the one that shows its workspace. A column out of view that would show on another one is parked.
    $own = Own-Of $s $w
    $view = $w.Shown -and $own -and (Touches $w.Want $own.Bounds) -and ($w.Kind -eq 'Floating' -or -not ($real | Where-Object { $_.Name -ne $own.Name -and (Touches $w.Want $_.Bounds) }))
    if ($view) {
      $d = [Math]::Max([Math]::Abs($r.X - $w.Want.X), [Math]::Abs($r.Y - $w.Want.Y))
      if ($d -gt 3 -or [Math]::Abs($r.W - $w.Want.W) -gt 40 -or [Math]::Abs($r.H - $w.Want.H) -gt 40) { $bad += "$($w.Title) ($($w.Kind)) wants $(Show-Rect $w.Want) is at $(Show-Rect $r)" }
      if ($w.Kind -ne 'Floating' -and ($on.Count -ne 1 -or $on[0].Name -ne $own.Name)) { $bad += "$($w.Title) of $($own.Name) is on $(($on | ForEach-Object Name) -join '+') at $(Show-Rect $r)" }
      if ($w.Focus -and $w.Kind -ne 'Floating' -and -not (Inside $r $own.Bounds 1)) { $bad += "$($w.Title) has the keyboard and is not whole: $(Show-Rect $r)" }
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
function Desk-Ok([string]$What, [switch]$Strips, [switch]$Paused, [switch]$Minimised, [int]$Ms = 4000) {
  $sw = [Diagnostics.Stopwatch]::StartNew()
  do {
    Start-Sleep -Milliseconds 250
    $bad = @(Wrong -Paused:$Paused)
    # Windows minimises what was on a monitor that goes while loomwm is not looking, and brings it back with it.
    if ($Minimised) { $bad = @($bad | Where-Object { $_ -notmatch 'is not looked after \(iconic=True' }) }
    if ($Strips) { $bad += @(Leftovers) }
  } while ($bad.Count -gt 0 -and $sw.ElapsedMilliseconds -lt $Ms)
  Check $What ($bad.Count -eq 0) (($bad | Select-Object -First 6) -join '; ')
}

# Where everything is, to compare after going and coming back.
function Snapshot { $o = @{}; foreach ($w in (State).Windows) { $o[$w.Title] = $w }; $o }
# Loose: the same up to how far each strip is scrolled, which follows the keyboard.
function Order-Of($desk) { @($desk.Values | Sort-Object Space, { $_.Want.X }, { $_.Want.Y } | ForEach-Object { "w$($_.Space) $($_.Title) $($_.Kind) $($_.Want.W)x$($_.Want.H)" }) -join ', ' }
function Same([string]$What, $was, [int]$Ms = 3000, [switch]$Loose) {
  $sw = [Diagnostics.Stopwatch]::StartNew()
  do {
    $now = Snapshot; $bad = @()
    if ($Loose) {
      if ((Order-Of $was) -ne (Order-Of $now)) { $bad += "was $(Order-Of $was); now $(Order-Of $now)" }
    } else { foreach ($t in $was.Keys) {
      $a = $was[$t]; $b = $now[$t]
      if (-not $b) { $bad += "$t gone" }
      elseif ($a.Space -ne $b.Space -or $a.Kind -ne $b.Kind -or -not (Near $a.Want $b.Want 3)) { $bad += "$t was w$($a.Space) $($a.Kind) $(Show-Rect $a.Want), now w$($b.Space) $($b.Kind) $(Show-Rect $b.Want)" }
    } }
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
  twice      = @((M L 0 0 1920 1080 125 -Primary), (M A 1920 0 3840 2160 200))
  quarter    = @((M L 0 0 1920 1080 125 -Primary), (M A 1920 0 1920 1080 100))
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
    if ($s -and [Math]::Abs($s.Scale * 100 - $m.Scale) -gt 1) {
      # The virtual driver sometimes answers nonsense; Arrange asks again and says if it did not take.
      try { [void][Dpi]::Scale($script:dev[$m.Dev], $m.Scale) } catch { "  note  [$($script:layout)] scale of $($m.Dev): $_" | Out-Host }
      Start-Sleep -Milliseconds 700
    }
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
# Windows leaves no gap between monitors: one to the left that turns keeps touching the next.
function Changed($plan, $dev, [hashtable]$with) {
  @($plan | ForEach-Object {
    $m = M $_.Dev $_.X $_.Y $_.W $_.H $_.Scale -Primary:$_.Primary -Turn $_.Turn
    if ($m.Dev -eq $dev) { foreach ($k in $with.Keys) { $m.$k = $with[$k] }; if ($m.X -lt 0 -and $with.ContainsKey('W')) { $m.X += $_.W - $with.W } }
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

# ---------------------------------------------------------------- the walk
function Monitor-Of-Focus { $s = State; $f = $s.Windows | Where-Object Focus | Select-Object -First 1; if ($f) { (Own-Of $s $f).Name } }
# Puts the keyboard on a window of that monitor.
function Go-To($name) {
  foreach ($i in 1..(2 * @(Screens).Count)) {
    if ((Monitor-Of-Focus) -eq $name) { return $true }
    Loom monitor-next; Start-Sleep -Milliseconds 600
  }
  (Monitor-Of-Focus) -eq $name
}
function Step-Ok($what) { Desk-Ok $what -Ms 3000 }

function Walk-Keys {
  $n = $script:titles.Count
  foreach ($i in 1..($n + 2)) { Loom focus-left; Start-Sleep -Milliseconds 120 }
  Step-Ok 'arrows to the left end'
  $seen = @((Focused).Title)
  $stuck = 0
  foreach ($i in 1..($n + 2)) {
    Loom focus-right; Desk-Ok "focus-right $i" -Ms 2500
    $t = (Focused).Title; if ($seen -notcontains $t) { $seen += $t }
  }
  $side = @(Screens | ForEach-Object { $_.Bounds.X + $_.Bounds.W / 2 } | Sort-Object -Unique).Count -eq @(Screens).Count -and -not ($script:layout -eq 'home3')
  if ($side) { Check 'focus-right reaches every window from the left end' ($seen.Count -ge $n) "$($seen -join ' ') of $n" }
  foreach ($i in 1..($n + 2)) { Loom focus-left; Start-Sleep -Milliseconds 150 }
  Step-Ok 'and back to the left end'
  foreach ($i in 1..@(Screens).Count) { Loom monitor-next; Desk-Ok "monitor-next $i" -Ms 2500 }
  # Carry one window to the far right and back.
  $t = (Focused).Title; $all = $true
  foreach ($i in 1..($n + 3)) { Loom move-right; Desk-Ok "carry $t right $i" -Ms 2500; if ((Focused).Title -ne $t) { $all = $false } }
  foreach ($i in 1..($n + 3)) { Loom move-left; Desk-Ok "carry $t left $i" -Ms 2500; if ((Focused).Title -ne $t) { $all = $false } }
  Check 'the keyboard stays with the window that is carried' $all "$((Focused).Title) instead of $t"
  if (@(Screens).Count -gt 1) {
    foreach ($i in 1..@(Screens).Count) { Loom move-to-monitor-next; Desk-Ok "move-to-monitor-next $i" }
    # A whole workspace to the other monitor and back, by number.
    Loom focus-first; Start-Sleep -Milliseconds 400
    Loom move-to-workspace-7; Desk-Ok 'to workspace 7'
    Loom workspace-7; Desk-Ok 'workspace 7 shown'
    Loom move-to-monitor-next; Desk-Ok 'workspace 7 window to the next monitor'
    Loom move-to-workspace-7; Desk-Ok 'and back to workspace 7'
    Loom workspace-1; Desk-Ok 'workspace 1 again'
  }
}

function Grip($title, [switch]$Alt) {
  $r = Frame (Handle $title); $m = Screen-Of $r
  if ($Alt) { @(($r.X + [int]($r.W / 2)), ($r.Y + [int]($r.H / 2))) } else { @(($r.X + [int]($r.W / 3)), ($r.Y + [int](14 * $m.Scale))) }
}
function Drag($title, $x, $y, [switch]$Alt) {
  $g = Grip $title -Alt:$Alt
  Move-To $g[0] $g[1]; Start-Sleep -Milliseconds 150
  if ($Alt) { Down 0x12 }
  Press; Glide $g[0] $g[1] $x $y 18; Start-Sleep -Milliseconds 250; Release
  if ($Alt) { Up 0x12 }
}
function Own($title) { $s = State; (Own-Of $s ($s.Windows | Where-Object Title -eq $title)).Name }
function Walk-Drags {
  $screens = @(Screens | Sort-Object { $_.Bounds.X }, { $_.Bounds.Y })
  if ($screens.Count -lt 2) {
    $s = State; $two = @($s.Windows | Where-Object { $_.Shown -and $_.Kind -eq 'Tiled' -and (Inside $_.Want $screens[0].Bounds 2) })
    if ($two.Count -ge 2) {
      $other = $two[1].Want
      Drag $two[0].Title ($other.X + [int]($other.W * 0.9)) ($other.Y + [int]($other.H / 2)); Desk-Ok 'drag by the title beside another column' -Strips
      $other = (Row $two[1].Title).Want
      Drag $two[0].Title ($other.X + [int]($other.W / 2)) ($other.Y + [int]($other.H * 0.8)) -Alt; Desk-Ok 'drag with Alt into a column' -Strips
    }
  }
  foreach ($from in $screens) {
    foreach ($to in $screens) {
      if ($from.Name -eq $to.Name) { continue }
      $tag = "$($screens.Name.IndexOf($from.Name) + 1)->$($screens.Name.IndexOf($to.Name) + 1)"
      foreach ($how in 'title', 'alt') {
        if (-not (Go-To $from.Name)) { "  note  [$($script:layout)] no window on $($from.Name) to drag ($tag $how)"; continue }
        $t = (Focused).Title
        $s = State; $there = @($s.Windows | Where-Object { $_.Shown -and $_.Kind -eq 'Tiled' -and (Own-Of $s $_).Name -eq $to.Name -and (Inside $_.Want $to.Bounds 2) })
        # By the title into the middle of a column, with Alt beside one.
        if ($there.Count) {
          $w = $there[0].Want
          $x = if ($how -eq 'alt') { $w.X + [int]($w.W * 0.9) } else { $w.X + [int]($w.W / 2) }; $y = $w.Y + [int]($w.H * 0.7)
        } else { $x = $to.Work.X + [int]($to.Work.W / 2); $y = $to.Work.Y + [int]($to.Work.H / 2) }
        Drag $t $x $y -Alt:($how -eq 'alt')
        Desk-Ok "drag $tag by $how" -Strips
        Check "drag $tag by $how lands on that monitor" ((Own $t) -eq $to.Name) "$t on $(Own $t), let go at $x,$y, window $(Show-Rect (Frame (Handle $t)))"
      }
      # Floating across, then back to its column.
      if (Go-To $from.Name) {
        $t = (Focused).Title; $was = Show-Rect (Frame (Handle $t)); Loom float; Start-Sleep -Milliseconds 800; $was += " -> $(Show-Rect (Frame (Handle $t)))"
        Drag $t ($to.Work.X + [int]($to.Work.W / 3)) ($to.Work.Y + [int]($to.Work.H / 3))
        $seen = @(); $w = [Diagnostics.Stopwatch]::StartNew(); foreach ($at in 0, 30, 60, 120, 250, 500, 1000) { while ($w.ElapsedMilliseconds -lt $at) { Start-Sleep -Milliseconds 5 }; $seen += Show-Rect (Frame (Handle $t)) }
        Desk-Ok "floating $t dragged $tag" -Strips
        Check "floating $t is on the monitor it was dragged to" ((Own $t) -eq $to.Name) "$t at $(Show-Rect (Row $t).Want), was $was, after: $($seen -join ' | ')"
        Loom float; Desk-Ok "back to a column after floating $tag"
      }
    }
  }
  # Resize by the right edge of the focused window.
  foreach ($m in $screens) {
    if (-not (Go-To $m.Name)) { continue }
    $t = (Focused).Title; $r = Frame (Handle $t)
    # A column alone on its monitor fills it whatever it is given.
    $s = State; if (@($s.Windows | Where-Object { $_.Kind -eq 'Tiled' -and $_.Space -eq (Row $t).Space } | ForEach-Object { $_.Want.X } | Sort-Object -Unique).Count -lt 2) { continue }
    $x = $r.X + $r.W + 3; $y = $r.Y + [int]($r.H / 2)
    Move-To $x $y; Start-Sleep -Milliseconds 200; Press; Glide $x $y ($x - [int](220 * $m.Scale)) $y; Release
    Desk-Ok "resized by hand on monitor $($screens.Name.IndexOf($m.Name) + 1)" -Strips
    $after = Frame (Handle $t)
    Check "the width it was given by hand stays" ($after.W -lt $r.W - 100) "$t $($r.W) -> $($after.W)"
    Loom even-out; Start-Sleep -Milliseconds 600
  }
}

function Ours-Named($title) { @([Scr]::Ours() | ForEach-Object { $f = $_ -split '\|'; if ($f[1] -eq $title) { $n = $f[2] -split ' '; Rc $n[0] $n[1] $n[2] $n[3] } }) }
function Esc { [System.Windows.Forms.SendKeys]::SendWait('{ESC}') }
function Walk-Islands {
  $screens = @(Screens | Sort-Object { $_.Bounds.X }, { $_.Bounds.Y })
  $sizes = @{}
  foreach ($m in $screens) {
    $k = $screens.Name.IndexOf($m.Name) + 1
    if (-not (Go-To $m.Name)) { Check "keyboard can go to monitor $k" $false (Monitor-Of-Focus); continue }
    Loom overview; Start-Sleep -Milliseconds 1200
    $lens = @(Ours-Named 'loomwm overview'); $stage = @(Ours-Named 'loomwm stage')
    Check "overview open on every monitor (from $k)" ($lens.Count -eq $screens.Count -and $stage.Count -eq $screens.Count) "$($lens.Count) lenses $($stage.Count) stages"
    Pictures "overview-from$k"
    Loom overview; Start-Sleep -Milliseconds 400
    Desk-Ok "overview closed on $k" -Strips
    foreach ($what in 'search', 'settings', 'welcome', 'clock') {
      Loom $what; Start-Sleep -Milliseconds 1300
      $at = @(Ours-Named 'loomwm search')
      if ($at.Count -ne 1) { Check "$what opens on monitor $k" $false "$($at.Count) windows of it"; Esc; Start-Sleep -Milliseconds 700; continue }
      $a = $at[0]
      Check "$what opens on monitor $k, inside it" (Inside $a $m.Bounds 1) "$(Show-Rect $a) on $(Show-Rect $m.Bounds)"
      if ($what -eq 'clock') {
        $gap = $m.Bounds.X + $m.Bounds.W - ($a.X + $a.W)
        Check "clock panel at the right of monitor $k" ($gap -ge 0 -and $gap -le 40 * $m.Scale -and $a.Y -eq $m.Bounds.Y) "$(Show-Rect $a) gap $gap"
      } else {
        # The search has the window chosen in it beside it, at its right: what is in the middle is the search, 760 wide,
        # or 608 where the islands are small.
        $middle = $m.Bounds.X + $m.Bounds.W / 2
        $wide = @($a.W); if ($what -eq 'search') { $wide += (776 * $m.Scale), (620 * $m.Scale), 776, 620 }
        $off = ($wide | ForEach-Object { [Math]::Abs($a.X + $_ / 2 - $middle) } | Measure-Object -Minimum).Minimum
        Check "$what centred at the top of monitor $k" ($off -le 2 * $m.Scale -and $a.Y -eq $m.Bounds.Y) "$(Show-Rect $a), $off px off"
      }
      # In logical pixels it is as large on every monitor that has room for it.
      $lw = [Math]::Round($a.W / $m.Scale); $lh = [Math]::Round($a.H / $m.Scale)
      "  note  [$($script:layout)] $what on $k is ${lw}x${lh} logical (monitor $([Math]::Round($m.Bounds.W / $m.Scale))x$([Math]::Round($m.Bounds.H / $m.Scale)) x$($m.Scale))"
      Picture-Of $m "$what-$k"
      Check "$what has the keyboard on $k" ([Scr]::Title([Scr]::GetForegroundWindow()) -eq 'loomwm search') (Front)
      Esc; Start-Sleep -Milliseconds 900
      if (@(Ours-Named 'loomwm search').Count) { Loom $what; Start-Sleep -Milliseconds 900 }
      Desk-Ok "$what closed on $k" -Strips
    }
  }
}

function Walk-Programs {
  $screens = @(Screens | Sort-Object { $_.Bounds.X }, { $_.Bounds.Y })
  foreach ($m in $screens) {
    $k = $screens.Name.IndexOf($m.Name) + 1
    if (-not (Go-To $m.Name)) { continue }
    $t = (Focused).Title
    if ($t -eq 'U1') { Loom focus-left; Start-Sleep -Milliseconds 500; $t = (Focused).Title }
    # A dialog of a window of this monitor.
    Tell-Forms "dialog $t"; Start-Sleep -Milliseconds 1500
    $d = Handle "Dialog-$t"
    $r = Frame $d
    Check "the dialog of $t opens on its monitor $k" ($d -ne [IntPtr]::Zero -and (Inside $r $m.Bounds 2)) "$(Show-Rect $r) on $(Show-Rect $m.Bounds)"
    if ($screens.Count -gt 1) {
      [void][Scr]::SetForegroundWindow((Handle $t)); Start-Sleep -Milliseconds 400
      Loom move-to-monitor-next; Start-Sleep -Milliseconds 1200
      $n = Screen-Named (Own $t); $r = Frame $d
      Check "the dialog goes with $t to the next monitor" (Inside $r $n.Bounds 2) "dialog $(Show-Rect $r), owner on $($n.Name) $(Show-Rect $n.Bounds)"
      foreach ($i in 2..$screens.Count) { Loom move-to-monitor-next; Start-Sleep -Milliseconds 900 }
      $r = Frame $d
      Check "and comes back with it to monitor $k" ((Own $t) -eq $m.Name -and (Inside $r $m.Bounds 2)) "dialog $(Show-Rect $r), owner on $(Own $t)"
    }
    [void][Scr]::PostMessageW($d, 0x10, [IntPtr]::Zero, [IntPtr]::Zero); Start-Sleep -Milliseconds 800
    # A program that takes the whole monitor by itself.
    [void](Go-To $m.Name); $t = (Focused).Title; if ($t -eq 'U1') { continue }
    $b = $m.Bounds
    Tell-Forms "full $t $($b.X) $($b.Y) $($b.W) $($b.H)"; Start-Sleep -Seconds 2
    $h = Handle $t
    Check "$t takes the whole monitor $k and keeps it" ((Near (Frame $h) $b 2) -and (Row $t).Kind -eq 'Fullscreen') "$(Show-Rect (Frame $h)) $((Row $t).Kind)"
    $strip = @(Ours-Named 'loomwm') | Where-Object { $_.X -eq $b.X -and $_.Y -eq $b.Y }
    Check "no islands over the full screen on $k" (-not $strip) "islands shown"
    Picture-Of $m "full-$k"
    if ($screens.Count -gt 1) {
      foreach ($o in $screens | Where-Object Name -ne $m.Name) {
        if (-not (Go-To $o.Name)) { continue }
        # Without the arrows: they would walk into the other monitor and leave its full screen.
        Loom wider; Start-Sleep -Milliseconds 500; Loom narrower; Start-Sleep -Milliseconds 900
        $j = $screens.Name.IndexOf($o.Name) + 1
        Check "$t stays whole on $k while working on $j" (Near (Frame $h) $b 2) "$(Show-Rect (Frame $h))"
        $strip = @(Ours-Named 'loomwm') | Where-Object { $_.X -eq $b.X -and $_.Y -eq $b.Y }
        Check "islands stay away from $k while working on $j" (-not $strip) "islands shown"
      }
    }
    [void](Go-To $m.Name); [void][Scr]::SetForegroundWindow($h); Start-Sleep -Milliseconds 600
    Tell-Forms "unfull $t"; Start-Sleep -Seconds 2
    Desk-Ok "$t goes back to its column on $k" -Strips
  }
}

Add-Type -Namespace S -Name Proc -MemberDefinition '[DllImport("ntdll.dll")] public static extern int NtSuspendProcess(System.IntPtr h); [DllImport("ntdll.dll")] public static extern int NtResumeProcess(System.IntPtr h);'
function Freeze([bool]$on) { foreach ($p in @(Get-Process loomwm -ErrorAction SilentlyContinue)) { if ($on) { [void][S.Proc]::NtSuspendProcess($p.Handle) } else { [void][S.Proc]::NtResumeProcess($p.Handle) } } }
function Calm { Loom workspace-1; Start-Sleep -Milliseconds 600; Loom even-out; Start-Sleep -Milliseconds 800 }
# After a change: the desk is right, then the arrangement returns and everything is where it was.
function Come-And-Go([string]$What, $plan, $other, [scriptblock]$Before = {}, [scriptblock]$After = {}, [switch]$Loose, [switch]$Moved) {
  Calm
  $was = Snapshot
  & $Before
  Arrange $other
  & $After
  Desk-Ok "$What`: right after it" -Strips
  Alive "$What`: alive"
  Arrange $plan
  Desk-Ok "$What`: right once undone" -Strips
  # A command on its way when the monitor went may have moved things: then only that the desk is right.
  if (-not $Moved) { Same "$What`: everything back where it was" $was -Loose:$Loose }
}

function Walk-Changes($plan, [switch]$All) {
  $tags = @{}; $i = 1; foreach ($m in $plan) { $tags[$m.Dev] = $i; $i++ }
  if (@($plan).Count -gt 1) {
    foreach ($m in $plan) {
      Come-And-Go "unplug $($m.Dev) at rest" $plan (Without $plan $m.Dev)
    }
    foreach ($m in $plan | Where-Object { -not $_.Primary }) { Come-And-Go "primary to $($m.Dev)" $plan (As-Primary $plan $m.Dev) }
  } else {
    # The only monitor goes for a moment for another one, as when a lid closes on a dock.
    Come-And-Go 'the laptop gives way to another monitor' $plan @((M A 0 0 1920 1080 100 -Primary))
  }
  foreach ($m in $plan) {
    $new = if ($m.Scale -eq 100) { 125 } else { 100 }
    Come-And-Go "scale of $($m.Dev) to $new" $plan (Changed $plan $m.Dev @{ Scale = $new })
    Pictures "after-scale-$($m.Dev)"
  }
  # The first display of the machine is Hyper-V's, which cannot be turned.
  $turn = @($plan)[-1]; if ($turn.Dev -eq 'L') { $turn = $null }
  $t = if ($turn.Turn) { @{ Turn = 0; W = $turn.H; H = $turn.W } } else { @{ Turn = 1; W = $turn.H; H = $turn.W } }
  if ($turn) { Come-And-Go "turn $($turn.Dev) round" $plan (Changed $plan $turn.Dev $t) -After { Pictures 'turned' } }
  if (-not $All) { return }
  $gone = @($plan | Where-Object { -not $_.Primary })[-1].Dev
  $rest = Without $plan $gone
  Come-And-Go 'unplug in the middle of a movement' $plan $rest -Loose -Before { Loom focus-last; Start-Sleep -Milliseconds 60 }
  Come-And-Go 'unplug in the middle of carrying a window' $plan $rest -Moved -Before { Loom move-to-monitor-next; Start-Sleep -Milliseconds 80; Loom move-to-monitor-next; Start-Sleep -Milliseconds 40 }
  Come-And-Go 'unplug with the overview open' $plan $rest -Before { Loom overview; Start-Sleep -Milliseconds 1200 }
  Come-And-Go 'unplug with the search open' $plan $rest -Before { Loom search; Start-Sleep -Milliseconds 900 }
  Come-And-Go 'unplug with the settings open' $plan $rest -Before { Loom settings; Start-Sleep -Milliseconds 900 }
  Come-And-Go 'unplug with the clock panel open' $plan $rest -Before { Loom clock; Start-Sleep -Milliseconds 900 }
  Come-And-Go 'unplug with the welcome open' $plan $rest -Before { Loom welcome; Start-Sleep -Milliseconds 900 }
  Come-And-Go 'scale with the overview open' $plan (Changed $plan $gone @{ Scale = 150 }) -Before { Loom overview; Start-Sleep -Milliseconds 1200 }
  Come-And-Go 'primary with the search open' $plan (As-Primary $plan $gone) -Before { Loom search; Start-Sleep -Milliseconds 900 }
  # While dragging: the button is down over the monitor that goes, and comes up after it has gone.
  foreach ($how in 'title', 'alt') {
    Calm
    [void](Go-To $script:dev[$gone]); $t = (Focused).Title
    $stay = Screen-Named $script:dev[@($rest)[0].Dev]
    $g = Grip $t -Alt:($how -eq 'alt')
    Move-To $g[0] $g[1]; Start-Sleep -Milliseconds 150
    if ($how -eq 'alt') { Down 0x12 }
    Press; Glide $g[0] $g[1] ($g[0] + 150) ($g[1] + 120) 10
    Arrange $rest 1500
    $s = Screens | Where-Object Primary
    Move-To ($s.Work.X + 500) ($s.Work.Y + 400); Start-Sleep -Milliseconds 300; Release
    if ($how -eq 'alt') { Up 0x12 }
    Desk-Ok "unplug while dragging by $how`: right after letting go" -Strips
    Alive "unplug while dragging by $how`: alive"
    Arrange $plan
    Desk-Ok "unplug while dragging by $how`: right once plugged" -Strips
  }
  # Paused: nothing is moved by us, and on resume all is in order.
  Calm; $was = Snapshot
  # Only the windows of the monitors that stay: Windows itself moves or minimises the others.
  $s = State; $stay = @($s.Windows | Where-Object { $_.Shown -and (Own-Of $s $_).Name -ne $script:dev[$gone] -and $script:titles -contains $_.Title -and (Inside $_.Real (Own-Of $s $_).Bounds 1) } | ForEach-Object Title)
  # Counted from its monitor: Windows moves a whole monitor to close the gap one leaves.
  function On-Its-Screen($t) { $r = Frame (Handle $t); $m = Screen-Of $r; Rc ($r.X - $m.Bounds.X) ($r.Y - $m.Bounds.Y) $r.W $r.H }
  # What Windows does on its own (it remembers where windows were with each set of monitors): with loomwm frozen.
  $frames = @{}; foreach ($t in $stay) { $frames[$t] = On-Its-Screen $t }
  Loom pause; Start-Sleep -Milliseconds 800
  Freeze $true; Arrange $rest; $alone = @{}; foreach ($t in $stay) { $alone[$t] = On-Its-Screen $t }; Arrange $plan; Freeze $false; Start-Sleep -Seconds 1
  "  note  moved by Windows with loomwm frozen: $((@($stay | Where-Object { -not (Near $alone[$_] $frames[$_] 2) }) | ForEach-Object { "$_ $(Show-Rect $frames[$_]) -> $(Show-Rect $alone[$_])" }) -join '; ')"
  Loom pause; Start-Sleep -Seconds 2; Calm
  $frames = @{}; foreach ($t in $stay) { $frames[$t] = On-Its-Screen $t }
  Loom pause; Start-Sleep -Milliseconds 800
  Arrange $rest
  $moved = @($stay | Where-Object { $r = On-Its-Screen $_; -not (Near $r $frames[$_] 2) -and -not (Near $r $alone[$_] 2) })
  Check 'paused: after an unplug the windows of the monitors that stay are where Windows alone would leave them' ($moved.Count -eq 0) (($moved | ForEach-Object { "$_ $(Show-Rect $frames[$_]) -> $(Show-Rect (On-Its-Screen $_)), alone $(Show-Rect $alone[$_])" }) -join '; ')
  $frames = @{}; foreach ($t in $script:titles) { $frames[$t] = Frame (Handle $t) }
  Start-Sleep -Seconds 2
  $moved = @($script:titles | Where-Object { -not (Near (Frame (Handle $_)) $frames[$_] 2) })
  Check 'paused: nothing moves on its own after an unplug' ($moved.Count -eq 0) ($moved -join ' ')
  Arrange $plan
  Loom pause; Start-Sleep -Seconds 1
  Desk-Ok 'paused through unplug and plug: right on resume' -Strips
  Same 'paused through unplug and plug: everything back where it was' $was -Loose
  Calm; $was = Snapshot
  Loom pause; Start-Sleep -Milliseconds 800; Arrange $rest; Loom pause; Start-Sleep -Seconds 2
  Desk-Ok 'resumed with a monitor missing' -Strips -Minimised
  Arrange $plan
  Desk-Ok 'and plugged again' -Strips
  Same 'paused unplug, resume, plug: everything back where it was' $was -Loose
  # Two changes 300 ms apart, as docks do.
  Calm; $was = Snapshot
  Request $rest; Start-Sleep -Milliseconds 300; Request $plan; Start-Sleep -Seconds 2; Set-Scales $plan; Start-Sleep -Seconds 3
  Desk-Ok 'unplug and plug 300 ms apart' -Strips
  Same 'unplug and plug 300 ms apart: everything where it was' $was
  if (@($plan).Count -gt 2) {
    $others = @($plan | Where-Object { -not $_.Primary })
    Calm; $was = Snapshot
    Request (Without $plan $others[0].Dev); Start-Sleep -Milliseconds 300; Request (Without (Without $plan $others[0].Dev) $others[1].Dev); Start-Sleep -Seconds 4
    Desk-Ok 'two monitors go 300 ms apart' -Strips
    Request (Without $plan $others[1].Dev); Start-Sleep -Milliseconds 300; Request $plan; Start-Sleep -Seconds 2; Set-Scales $plan; Start-Sleep -Seconds 3
    Desk-Ok 'and come back 300 ms apart' -Strips
    Same 'two gone and back: everything where it was' $was
  }
  # Screens off and on.
  Calm; $was = Snapshot
  $any = Handle $script:titles[0]
  [void][Scr]::PostMessageW($any, 0x112, [IntPtr]0xF170, [IntPtr]2); Start-Sleep -Seconds 5
  Move-To 300 300; Move-To 420 380
  [void][Scr]::PostMessageW($any, 0x112, [IntPtr]0xF170, [IntPtr](-1)); Start-Sleep -Seconds 4
  Desk-Ok 'screens off and on' -Strips
  Same 'screens off and on: everything where it was' $was
}

function Record-A-Change($plan) {
  if (@($plan).Count -lt 2) { return }
  Calm
  $gone = @($plan | Where-Object { -not $_.Primary })[-1].Dev
  foreach ($step in @('unplug', (Without $plan $gone)), @('plug', $plan)) {
    $p = (Screens | Where-Object Primary).Bounds
    Request $step[1]
    Record-Region $p.X $p.Y $p.W $p.H 900 "$($script:layout)-film-$($step[0])"
    Start-Sleep -Seconds 2; Set-Scales $step[1]
  }
  Start-Sleep -Seconds 2
}

function Out-Of-Sight {
  foreach ($t in $script:titles) { $h = Handle $t; $r = Frame $h; if (-not ([Scr]::IsIconic($h)) -and -not (Screens | Where-Object { Touches $r $_.Bounds })) { "$t at $(Show-Rect $r)" } }
}
function Walk-Ends($plan, $works) {
  Calm
  # Some of everything out of sight: another workspace, a floating one, a column past the end.
  Loom focus-first; Start-Sleep -Milliseconds 300; Loom move-to-workspace-3; Start-Sleep -Milliseconds 900
  Loom float; Start-Sleep -Milliseconds 900
  $was = Snapshot
  Start-Sleep -Seconds 3
  $p = Main-Loom
  $h = [Scr]::OpenProcess(0x1F0FFF, $false, $p.ProcessId); [void][Scr]::TerminateProcess($h, 101); Start-Sleep -Seconds 6
  $again = Main-Loom
  Check 'killed with 101 it starts again' ($again -and $again.ProcessId -ne $p.ProcessId) "$($again.ProcessId)"
  Desk-Ok 'after the crash the desk is right' -Strips -Ms 5000
  Same 'after the crash everything is where it was' $was
  Loom quit; Start-Sleep -Seconds 2
  Check 'quit leaves nothing running' (-not (Get-Process loomwm -ErrorAction SilentlyContinue))
  $lost = @(Out-Of-Sight)
  Check 'after quitting every window is in sight' ($lost.Count -eq 0) ($lost -join '; ')
  $now = @(Screens | ForEach-Object { "$($_.Name) $(Show-Rect $_.Work)" } | Sort-Object) -join ' / '
  Check 'after quitting the work areas are given back' ($now -eq $works) "$now, before $works"
  Start-Loom
  Desk-Ok 'started again after quitting: right' -Strips -Ms 5000
  Same 'started again after quitting: everything where it was' $was
  Loom quit; Start-Sleep -Seconds 2
}

# Windows open again where they started and a loomwm that remembers nothing: each walk from the same desk.
function Reset-Desk {
  if (Get-Process loomwm -ErrorAction SilentlyContinue) { Loom quit; Start-Sleep -Seconds 2; Get-Process loomwm -ErrorAction SilentlyContinue | Stop-Process -Force }
  foreach ($p in $script:forms) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
  Start-Sleep -Milliseconds 500
  Remove-Item "$env:LOCALAPPDATA\loomwm\desk.txt" -ErrorAction SilentlyContinue
  Open-Windows; Start-Loom
}
# A monitor with nothing on it is still one the keyboard goes to, and what opens from it opens there.
function Walk-Empty {
  $screens = @(Screens | Sort-Object { $_.Bounds.X }, { $_.Bounds.Y })
  if ($screens.Count -lt 2) { return }
  foreach ($i in 1..4) {
    $f = Focused; if (-not $f) { break }
    if ((Monitor-Of-Focus) -ne $screens[0].Name) { break }
    Loom move-to-monitor-next; Start-Sleep -Milliseconds 900
    if (-not (Go-To $screens[0].Name)) { break }
  }
  # Now the keyboard is on a window of another monitor and the first has none.
  $seen = @()
  foreach ($i in 1..($screens.Count * 2)) {
    Loom monitor-next; Start-Sleep -Milliseconds 900
    Loom search; Start-Sleep -Milliseconds 1000
    $a = @(Ours-Named 'loomwm search')
    if ($a.Count -eq 1) { $seen += (Screen-Of $a[0]).Name }
    Esc; Start-Sleep -Milliseconds 900
  }
  $all = @($screens | ForEach-Object Name)
  $missing = @($all | Where-Object { $seen -notcontains $_ })
  Check 'monitor-next goes round every monitor, also an empty one' ($missing.Count -eq 0) "the search opened on $($seen -join ' ')"
  Desk-Ok 'after the empty monitor' -Strips
}

# One of a program that knows nothing of scales, floating, taken from a monitor to the other and back: it is always as
# large as its program made it, times the scale of where it is.
function Walk-Unaware {
  foreach ($i in 1..12) { if ((Focused).Title -eq 'U1') { break }; Loom $(if ($i -eq 1) { 'focus-first' } else { 'focus-right' }); Start-Sleep -Milliseconds 500 }
  Loom float; Start-Sleep -Milliseconds 900
  $screens = @(Screens | Sort-Object { $_.Bounds.X }); $own = Screen-Of (Frame (Handle 'U1')); $f = Frame (Handle 'U1')
  $wide = $f.W / $own.Scale; $high = $f.H / $own.Scale; "U1 is $([int]$wide)x$([int]$high) at 100 %"
  foreach ($i in 1..12) {
    foreach ($to in @($screens | Where-Object Name -ne (Screen-Of (Frame (Handle 'U1'))).Name)) {
      $how = if ($i % 3) { 'title' } else { 'alt' }
      Drag 'U1' ($to.Work.X + [int]($to.Work.W / 3)) ($to.Work.Y + [int]($to.Work.H / 3)) -Alt:($how -eq 'alt')
      $seen = @(); $w = [Diagnostics.Stopwatch]::StartNew()
      foreach ($at in 0, 30, 60, 120, 250, 500, 1000) { while ($w.ElapsedMilliseconds -lt $at) { Start-Sleep -Milliseconds 5 }; $f = Frame (Handle 'U1'); $seen += "$($f.W)x$($f.H)" }
      $on = Screen-Of $f; $want = (Row 'U1').Want
      $ok = $on.Name -eq $to.Name -and [Math]::Abs($f.W - $wide * $on.Scale) -le 12 * $on.Scale -and [Math]::Abs($f.H - $high * $on.Scale) -le 12 * $on.Scale
      Check "$i U1 by $how to $($to.Name) keeps its size" $ok "on $($on.Name) $($on.Scale), want $(Show-Rect $want), seen $($seen -join ' ')"
    }
  }
}

# A window floated and back on every monitor, alone and sharing its column, with every place it is seen in on the way.
Add-Type -TypeDefinition @"
using System; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Threading;
public static class Path1 {
  [StructLayout(LayoutKind.Sequential)] struct R { public int l, t, r, b; }
  [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out R r, int n);
  static volatile bool on; static Thread th; static List<string> seen;
  public static void Watch(IntPtr h) { on = true; seen = new List<string>(); th = new Thread(() => { while (on) { R r; if (DwmGetWindowAttribute(h, 9, out r, 16) == 0) { var s = String.Format("{0},{1} {2}x{3}", r.l, r.t, r.r - r.l, r.b - r.t); if (seen.Count == 0 || seen[seen.Count - 1] != s) seen.Add(s); } Thread.Sleep(1); } }); th.IsBackground = true; th.Start(); }
  public static string Done() { on = false; th.Join(); return String.Join(" > ", seen.ToArray()); }
}
"@
# What a build made for the occasion says of each window it has placed (`told<<` ... `>>` in its state).
$script:toldSoFar = 0
function Tell-All { $all = (& "$Bin\loomc.exe" state) -join "`n"; if ($all -match '(?s)told<<\n(.*?)>>') { $t = $Matches[1]; if ($t.Length -gt $script:toldSoFar) { $t.Substring($script:toldSoFar).TrimEnd() -split "`n" | ForEach-Object { "      $_" } }; $script:toldSoFar = $t.Length } }
function Walk-Floats {
  foreach ($m in @(Screens | Sort-Object { $_.Bounds.X })) {
    foreach ($who in 'U1', 'M1a') {
      if (-not (Handle $who)) { continue }
      foreach ($i in 1..20) { if ((Focused).Title -eq $who) { break }; Loom $(if ($i -eq 1) { 'focus-first' } elseif ($i % 6) { 'focus-right' } else { 'monitor-next' }); Start-Sleep -Milliseconds 350 }
      foreach ($i in 1..8) { if ((Own $who) -eq $m.Name) { break }; Loom move-to-monitor-next; Start-Sleep -Milliseconds 700; "    moved"; Tell-All }
      foreach ($shape in 'its column', 'stacked') {
        if ($shape -eq 'stacked') { Loom stack; Start-Sleep -Milliseconds 700 }
        $tiled = Show-Rect (Frame (Handle $who)); [Path1]::Watch((Handle $who)); Loom float; Start-Sleep -Milliseconds 900; $path = [Path1]::Done()
        $want = (Row $who).Want; $f = Frame (Handle $who)
        $ok = ([Math]::Abs($want.X - $f.X) + [Math]::Abs($want.Y - $f.Y) + [Math]::Abs($want.W - $f.W) + [Math]::Abs($want.H - $f.H)) -le 24 -and $f.W -le $m.Work.W -and (Screen-Of $f).Name -eq $m.Name
        Check "$who ($shape) floats on $($m.Name) at $($m.Scale)" $ok "was $tiled, want $(Show-Rect $want), seen $path"
        Tell-All; Loom float; Start-Sleep -Milliseconds 900; "    back"; Tell-All; if ($shape -eq 'stacked') { Loom unstack; Start-Sleep -Milliseconds 700 }
      }
    }
  }
}

# Without margin nor gap, alone on each monitor and so up to every edge of it, where its invisible border is on the next
# one; and floating across two monitors, off to another workspace and back three times.
function Walk-Edges {
  $file = "$env:APPDATA\loomwm\settings.toml"; $had = Get-Content $file -Raw
  Set-Content $file "$had`n[layout]`ngap = 0`nedge = 0`n"; Start-Sleep -Seconds 2
  foreach ($who in 'U1', 'M1a') {
    foreach ($m in @(Screens | Sort-Object { $_.Bounds.X })) {
      Loom "workspace-$((Row $who).Space)"; Start-Sleep -Milliseconds 900; Loom focus-first; foreach ($i in 1..8) { if ((Focused).Title -eq $who) { break }; Loom focus-right; Start-Sleep -Milliseconds 350 }
      foreach ($i in 1..8) { if ((Own $who) -eq $m.Name) { break }; Loom move-to-monitor-next; Start-Sleep -Milliseconds 700 }
      # Alone in a workspace of its own on that monitor.
      $alone = if ($who -eq 'U1') { 9 } else { 8 }
      if ((Row $who).Space -ne $alone) { Loom "move-to-workspace-$alone"; Start-Sleep -Milliseconds 400; Loom "workspace-$alone"; Start-Sleep -Milliseconds 1200 }
      Tell-All
      foreach ($i in 1..8) { if ((Own $who) -eq $m.Name) { break }; Loom move-to-monitor-next; Start-Sleep -Milliseconds 900 }
      $f = Frame (Handle $who); $want = (Row $who).Want; $b = 9 * $m.Scale
      $ok = [Math]::Abs($want.X - $f.X) -le $b -and [Math]::Abs($want.Y - $f.Y) -le $b -and [Math]::Abs($want.W - $f.W) -le 2 * $b -and [Math]::Abs($want.H - $f.H) -le 2 * $b
      Check "$who up to the edges of $($m.Name) at $($m.Scale)" $ok "want $(Show-Rect $want), real $(Show-Rect $f)"
    }
  }
  Set-Content $file $had; Start-Sleep -Seconds 2
  $all = @(Screens | Sort-Object { $_.Bounds.X })
  foreach ($n in 0..($all.Count - 2)) {
    $left = $all[$n]; $right = $all[$n + 1]; if ($left.Scale -eq $right.Scale) { continue }
    Loom "workspace-$((Row 'U1').Space)"; Start-Sleep -Milliseconds 900; Loom focus-first; foreach ($i in 1..8) { if ((Focused).Title -eq 'U1') { break }; Loom focus-right; Start-Sleep -Milliseconds 350 }
    foreach ($i in 1..8) { if ((Own 'U1') -eq $left.Name) { break }; Loom move-to-monitor-next; Start-Sleep -Milliseconds 700 }
    if ((Row 'U1').Kind -ne 'Floating') { Loom float; Start-Sleep -Milliseconds 900 }
    $g = Grip 'U1'; $f = Frame (Handle 'U1')
    Drag 'U1' ($right.Bounds.X - [int]($f.W * 0.6) + ($g[0] - $f.X)) ($left.Work.Y + [int]($left.Work.H / 4))
    Start-Sleep -Milliseconds 1200; $f = Frame (Handle 'U1'); $seen = @(Show-Rect $f)
    foreach ($i in 1..3) { Loom workspace-7; Start-Sleep -Milliseconds 900; Loom workspace-back; Start-Sleep -Milliseconds 1100; $seen += Show-Rect (Frame (Handle 'U1')) }
    $z = Frame (Handle 'U1')
    Check "U1 across $($left.Name) and $($right.Name) is as it was after three trips" ([Math]::Abs($z.X - $f.X) -le 6 -and [Math]::Abs($z.W - $f.W) -le 6 -and [Math]::Abs($z.H - $f.H) -le 6) ($seen -join ' > ')
    Loom float; Start-Sleep -Milliseconds 900
  }
}

# ---------------------------------------------------------------- one layout
function Run-Layout([string]$name) {
  $script:layout = $name; $plan = $Plans[$name]
  "=== $name"
  Arrange $plan 3000
  Check 'Windows has the layout' (Is-So $plan) ([Scr]::Monitors() -join ' | ')
  (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
  Remove-Item "$env:LOCALAPPDATA\loomwm\desk.txt" -ErrorAction SilentlyContinue
  Open-Windows
  $works = @(Screens | ForEach-Object { "$($_.Name) $(Show-Rect $_.Work)" } | Sort-Object) -join ' / '
  Start-Loom
  Desk-Ok 'start: every window where it should be' -Strips -Ms 6000
  Pictures 'start'
  if ($Only -match 'unaware') { Walk-Unaware }
  if ($Only -match 'floats') { Walk-Floats; Calm }
  if ($Only -match 'edges') { Walk-Edges; Calm }
  if (-not $Only -or $Only -match 'keys') { Walk-Keys; Calm }
  if (-not $Only -or $Only -match 'drags') { Reset-Desk; Walk-Drags; Calm }
  if (-not $Only -or $Only -match 'islands') { Reset-Desk; Walk-Islands }
  if (-not $Only -or $Only -match 'programs') { Reset-Desk; Walk-Programs }
  if (-not $Only -or $Only -match 'empty') { Reset-Desk; Walk-Empty }
  if (-not $Only -or $Only -match 'changes') { Reset-Desk; Record-A-Change $plan; Walk-Changes $plan -All:($name -in 'home2left', 'work', 'mixed') }
  Alive 'still the same loomwm at the end of the walk'
  if (-not $Only -or $Only -match 'ends') { Reset-Desk; Walk-Ends $plan $works }
}
# Nothing of one layout is left for the next, also when its walk broke off.
function Leave-Layout {
  Get-Process loomwm -ErrorAction SilentlyContinue | ForEach-Object { Loom quit; Start-Sleep 2 }
  Get-Process loomwm -ErrorAction SilentlyContinue | Stop-Process -Force
  foreach ($p in $script:forms) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
  Start-Sleep -Seconds 1
}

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
# The runner's own terminal is not part of the desk.
Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`"`n[[rule]]`napp = `"WindowsTerminal.exe`"`nignore = true"
foreach ($name in $Layouts) {
  try { Run-Layout $name } catch { Check "the walk itself" $false "$_ $($_.ScriptStackTrace)" } finally { Leave-Layout }
}
"=== summary"
foreach ($k in $script:counts.Keys) { "{0}: {1} checks, {2} failed" -f $k, $script:counts[$k][0], $script:counts[$k][1] }
"pictures: $($script:pics)"
Copy-Item "$env:LOCALAPPDATA\loomwm\log*.txt" $Out -ErrorAction SilentlyContinue
