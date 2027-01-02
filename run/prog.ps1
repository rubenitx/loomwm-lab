# The machines of GitHub may come with this dialog open.
Get-Process SystemPropertiesPerformance -ErrorAction SilentlyContinue | Stop-Process -Force
# What the program tests share: every window of a program as Windows sees it, what loomwm believes, and one line per check.
Add-Type -TypeDefinition @"
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public class Wd { public long H, Owner, Style, Ex; public int Pid, X, Y, W, Ht; public bool Vis, Icon, Zoom, Cloak, Enabled; public string Class, Title; public int Dpi;
  public string At { get { return X + "," + Y + " " + W + "x" + Ht; } } }
public static class Px {
  public delegate bool P(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(P p, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr h, uint c);
  [DllImport("user32.dll", EntryPoint="GetWindowLongPtrW")] public static extern long GetWindowLong(IntPtr h, int i);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, int[] r);
  [DllImport("user32.dll")] static extern uint GetDpiForWindow(IntPtr h);
  [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, int[] v, int n);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool ShowWindowAsync(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int ht, uint f);
  [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr h, uint m, IntPtr w, IntPtr l);
  public static Wd Get(IntPtr h) {
    var w = new Wd(); w.H = h.ToInt64(); w.Owner = GetWindow(h, 4).ToInt64(); w.Style = GetWindowLong(h, -16); w.Ex = GetWindowLong(h, -20);
    GetWindowThreadProcessId(h, out w.Pid); w.Vis = IsWindowVisible(h); w.Icon = IsIconic(h); w.Zoom = IsZoomed(h); w.Enabled = IsWindowEnabled(h);
    var c = new int[1]; DwmGetWindowAttribute(h, 14, c, 4); w.Cloak = c[0] != 0;
    var r = new int[4]; if (DwmGetWindowAttribute(h, 9, r, 16) != 0) GetWindowRect(h, r);
    w.X = r[0]; w.Y = r[1]; w.W = r[2] - r[0]; w.Ht = r[3] - r[1]; w.Dpi = (int)GetDpiForWindow(h);
    var s = new StringBuilder(200); GetClassNameW(h, s, 200); w.Class = s.ToString(); var t = new StringBuilder(300); GetWindowTextW(h, t, 300); w.Title = t.ToString();
    return w; }
  // Front to back: visible, not cloaked, with a size.
  public static List<Wd> All() { var o = new List<Wd>(); EnumWindows((h, l) => { if (IsWindowVisible(h)) { var w = Get(h); if (!w.Cloak && w.W > 1 && w.Ht > 1) o.Add(w); } return true; }, IntPtr.Zero); return o; }
}
"@
$script:Results = New-Object System.Collections.ArrayList
$script:Scale = 100
function Check($prog, $p, $name, $ok, $expected, $found) {
  $line = "{0,-3} @{1} {2} {3}: {4} | expected {5} | found {6}" -f $(if ($ok) { 'ok' } else { 'BAD' }), $script:Scale, $prog, $p, $name, $expected, $found
  [void]$script:Results.Add($line); $line
}
function Pids([string]$names) { @(Get-Process -Name ($names -split ',') -ErrorAction SilentlyContinue | ForEach-Object { $_.Id }) }
function Wins([string]$names) { $ids = Pids $names; @([Px]::All() | Where-Object { $ids -contains $_.Pid }) }
function Show-Win($w) { "    w {0:x} own {1:x} class={2} style={3:x8} ex={4:x8} dpi={5} {6} en={7} '{8}'" -f $w.H, $w.Owner, $w.Class, $w.Style, $w.Ex, $w.Dpi, $w.At, $w.Enabled, $w.Title }
function Seats {
  @(& ./loomc.exe state | ForEach-Object { if ($_ -match '^(.) w(\d+) Kind\.(\w+) shown=(\w+) want (-?\d+),(-?\d+) (\d+)x(\d+) real (-?\d+),(-?\d+) (\d+)x(\d+) (.*?) \| (.*)$') {
    [pscustomobject]@{ Focus = $Matches[1] -eq '*'; Space = [int]$Matches[2]; Kind = $Matches[3]; Shown = $Matches[4] -eq 'true'; Want = "$($Matches[5]),$($Matches[6]) $($Matches[7])x$($Matches[8])"; Real = "$($Matches[9]),$($Matches[10]) $($Matches[11])x$($Matches[12])"; Program = $Matches[13]; Title = $Matches[14] } } })
}
# The seat of a window: its title and where it is.
function Seat($h) { $w = [Px]::Get([IntPtr]$h); $all = @(Seats); $m = @($all | Where-Object { $_.Title -eq $w.Title -and $_.Real -eq $w.At }); if ($m.Count -eq 0) { $m = @($all | Where-Object { $_.Title -eq $w.Title }) }; if ($m.Count) { $m[0] } }
function Off($a, $b) { if (-not $a -or -not $b) { return 99999 }; $x = $a -split '[ ,x]'; $y = $b -split '[ ,x]'; (0..3 | ForEach-Object { [math]::Abs([int]$x[$_] - [int]$y[$_]) } | Measure-Object -Maximum).Maximum }
function Strip-Seats { @(Seats | Where-Object Kind -ne 'Floating') }
function Layout { (@(Strip-Seats) | Where-Object Shown | ForEach-Object { "$($_.Title)=$($_.Want)" }) -join '; ' }
function LoomCpu { $script:Wm.Refresh(); $script:Wm.TotalProcessorTime.TotalMilliseconds }
function Start-Wm {
  New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null; Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""
  Remove-Item "$env:LOCALAPPDATA\loomwm\desk.txt" -ErrorAction SilentlyContinue
  $script:Wm = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError "../out/err-$($script:Scale).txt"; Start-Sleep -Seconds 4
}
function Stop-Wm { Loom quit; [void]$script:Wm.WaitForExit(8000); "loomwm exit: $($script:Wm.ExitCode)" }
# Waits for a window of these processes that was not there, and follows it: when it was first seen, every place it had, when it stopped.
function Arrive($names, [scriptblock]$open, [string]$title = '.', [int]$follow = 3000, [int]$patience = 60000, [switch]$any) {
  $had = @{}; foreach ($x in Wins $names) { $had[$x.H] = 1 }
  & $open
  $w = $null; $sw = [Diagnostics.Stopwatch]::StartNew()
  while (-not $w -and $sw.ElapsedMilliseconds -lt $patience) {
    $ids = Pids $names
    foreach ($x in [Px]::All()) { if ($ids -contains $x.Pid -and -not $had.ContainsKey($x.H) -and $x.Title -match $title -and ($any -or ($x.Owner -eq 0 -and ($x.Style -band 0x00C40000)))) { $w = $x; break } }
    if (-not $w) { Start-Sleep -Milliseconds 10 }
  }
  if (-not $w) { return $null }
  $sw.Restart(); $seen = New-Object System.Collections.ArrayList; $last = ''
  while ($sw.ElapsedMilliseconds -lt $follow) { $n = [Px]::Get([IntPtr]$w.H); $r = $n.At + $(if ($n.Zoom) { ' MAX' }) + $(if (-not $n.Vis) { ' hidden' }); if ($r -ne $last) { [void]$seen.Add("$($sw.ElapsedMilliseconds):$r"); $last = $r }; Start-Sleep -Milliseconds 5 }
  [pscustomobject]@{ H = $w.H; Settled = [int](($seen[-1] -split ':')[0]); Path = ($seen -join '  '); W = [Px]::Get([IntPtr]$w.H) }
}
# P1: at once in its place, filling it to the pixel (or to less than a cell).
function P1($prog, $a, [int]$cell = 0, [string]$kind = 'Tiled') {
  if (-not $a) { Check $prog P1 'main window appears' $false 'a window' 'none'; return }
  Start-Sleep -Milliseconds 800; $s = Seat $a.H; $w = [Px]::Get([IntPtr]$a.H)
  "    path: $($a.Path)"; Show-Win $w
  if (-not $s) { Check $prog P1 'taken into the strip' $false "a $kind seat" "none: style=$('{0:x8}' -f $w.Style) ex=$('{0:x8}' -f $w.Ex) own=$($w.Owner) at $($w.At)"; return }
  if ($s.Kind -eq 'Tiled') { Check $prog P1 'fills its place' ((Off $s.Want $w.At) -le $cell) "$($s.Want)" "$($w.At) (off $(Off $s.Want $w.At)px)" }
  else { Check $prog P1 "seat" ($s.Kind -eq $kind) $kind "$($s.Kind) $($w.At)" }
  Check $prog P1 'in place at once' ($a.Settled -le 700) '<= 700 ms after seen' "$($a.Settled) ms"
}
# Two seconds later: nothing moves and loomwm does nothing.
function Calm($prog, $p, $name, $h) {
  Start-Sleep -Milliseconds 1800
  $c0 = LoomCpu; $changes = 0; $last = [Px]::Get([IntPtr]$h).At; $sw = [Diagnostics.Stopwatch]::StartNew()
  while ($sw.ElapsedMilliseconds -lt 2000) { $r = [Px]::Get([IntPtr]$h).At; if ($r -ne $last) { $changes++; $last = $r }; Start-Sleep -Milliseconds 20 }
  $cpu = (LoomCpu) - $c0
  Check $prog $p "$name, then still" ($changes -eq 0 -and $cpu -le 32) '0 changes, ~0 ms' "$changes changes, $([int]$cpu) ms"
}
# Where a window has to be after anything done to it: in its place, or floating.
function Home($prog, $name, $h, [int]$cell = 0) {
  Calm $prog P4 $name $h
  $w = [Px]::Get([IntPtr]$h); $s = Seat $h
  if (-not $w.Vis -or $w.Icon) { Check $prog P4 "$name, back" $false 'on screen' "vis=$($w.Vis) iconic=$($w.Icon)"; return }
  if (-not $s) { Check $prog P4 "$name, place" $false 'a seat' "none, at $($w.At)"; return }
  $ok = $s.Kind -eq 'Floating' -or (Off $s.Want $w.At) -le $cell
  Check $prog P4 "$name, place" $ok "$($s.Kind) $($s.Want)" "$($w.At)$(if ($w.Zoom) { ' MAX' })"
}
function Mouse-Drag($x0, $y0, $x1, $y1) { Move-To $x0 $y0; Start-Sleep -Milliseconds 150; Press; Glide $x0 $y0 $x1 $y1 18; Start-Sleep -Milliseconds 150; Release }
# P4 from outside, as the user and the program would: minimise, maximise, dragged, moved and resized by itself, hidden.
function Abuse($prog, $h, [int]$cell = 0, [switch]$late) {
  $p = [IntPtr]$h
  [void][Px]::ShowWindowAsync($p, 6); Start-Sleep -Milliseconds 900; $s = @(Seats | Where-Object Title -eq ([Px]::Get($p).Title)); [void][Px]::ShowWindowAsync($p, 9); Home $prog 'minimised and back' $h $cell
  [void][Px]::ShowWindowAsync($p, 3); Start-Sleep -Milliseconds 1500; $s = Seat $h; $w = [Px]::Get($p); "    maximised: $($w.At) zoom=$($w.Zoom) seat=$($s.Want)"
  [void][Px]::ShowWindowAsync($p, 9); Home $prog 'maximised and back' $h $cell
  [void][Fg]::SetForegroundWindow($p); Start-Sleep -Milliseconds 300
  $w = [Px]::Get($p); $tx = $w.X + [int]($w.W / 2); $ty = $w.Y + [int](14 * $script:Scale / 100); Mouse-Drag $tx $ty ($tx + 180) ($ty + 140); Home $prog 'dragged by its title bar' $h $cell
  $w = [Px]::Get($p); $ex = $w.X + $w.W + 2; $ey = $w.Y + [int]($w.Ht / 2); Mouse-Drag $ex $ey ($ex - 140) $ey; Home $prog 'dragged by its edge' $h $cell
  [void][Px]::SetWindowPos($p, [IntPtr]::Zero, 150, 150, 700, 500, 0x4014); Home $prog 'moves itself later' $h $cell
}
Add-Type -Namespace Lab -Name F -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetForegroundWindow(System.IntPtr h);'
Add-Type -TypeDefinition 'public static class Fg { [System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetForegroundWindow(System.IntPtr h); }'
function Focus-Win($h) { Down 0xE8; Up 0xE8; [void][Fg]::SetForegroundWindow([IntPtr]$h); Start-Sleep -Milliseconds 400 }
# P3: closing it leaves no hole and the keyboard goes beside.
function Shut($prog, $h) {
  $title = [Px]::Get([IntPtr]$h).Title; Focus-Win $h
  [void][Px]::PostMessageW([IntPtr]$h, 0x10, [IntPtr]::Zero, [IntPtr]::Zero); Start-Sleep -Milliseconds 2000
  if ([Px]::IsWindow([IntPtr]$h) -and [Px]::IsWindowVisible([IntPtr]$h)) { Check $prog P3 'closes' $false 'gone' 'still there'; return }
  $all = @(Seats); $left = @($all | Where-Object { $_.Title -eq $title })
  $bad = @($all | Where-Object { $_.Shown -and $_.Kind -eq 'Tiled' -and (Off $_.Want $_.Real) -gt 40 })
  $f = [Px]::Get([Px]::GetForegroundWindow()); $focus = @($all | Where-Object Focus)
  Check $prog P3 'no trace, no hole' ($left.Count -eq 0 -and $bad.Count -eq 0) 'no seat of it, the others home' "left=$($left.Count) astray=$(($bad | ForEach-Object Title) -join ',')"
  Check $prog P3 'keyboard to its neighbour' ($focus.Count -eq 1 -and $f.Title -eq $focus[0].Title) "front = $(if ($focus.Count) { $focus[0].Title } else { '(a seat)' })" "front = $($f.Title) [$($f.Class)]"
}
# P2: what `act` makes appear belongs to `h`: stays put, whole on screen, in front, with the keyboard, outside the strip.
function Belongs($prog, $names, $name, $h, [scriptblock]$act, [scriptblock]$done, [switch]$nokeys, [string]$title = '') {
  Focus-Win $h
  $before = Layout; $n = @(Strip-Seats).Count; $had = @{}; foreach ($x in Wins $names) { $had[$x.H] = 1 }
  & $act
  $new = @(); $sw = [Diagnostics.Stopwatch]::StartNew()
  while ($sw.ElapsedMilliseconds -lt 8000 -and $new.Count -eq 0) { $new = @(Wins $names | Where-Object { -not $had.ContainsKey($_.H) -and $_.W -gt 20 -and $_.Ht -gt 12 -and ($_.Class -notmatch 'IME|SysShadow|tooltips_class32Shadow') -and (-not $title -or $_.Title -match $title) }); Start-Sleep -Milliseconds 20 }
  if ($new.Count -eq 0) { Check $prog P2 "$name appears" $false 'a window' 'none'; if ($done) { & $done }; return }
  Start-Sleep -Milliseconds 250; $first = [Px]::Get([IntPtr]$new[0].H); Start-Sleep -Milliseconds 1500
  $all = [Px]::All(); $now = [Px]::Get([IntPtr]$new[0].H); Show-Win $now
  $screens = [System.Windows.Forms.Screen]::AllScreens
  $whole = @($screens | Where-Object { $now.X -ge $_.Bounds.X -and $now.Y -ge $_.Bounds.Y -and ($now.X + $now.W) -le $_.Bounds.Right -and ($now.Y + $now.Ht) -le $_.Bounds.Bottom }).Count -gt 0
  $iw = -1; $ih = -1; for ($i = 0; $i -lt $all.Count; $i++) { if ($all[$i].H -eq $now.H) { $iw = $i }; if ($all[$i].H -eq $h) { $ih = $i } }
  $front = [Px]::Get([Px]::GetForegroundWindow())
  Check $prog P2 "$name stays put" ($now.Vis -and $first.At -eq $now.At) $first.At "$($now.At) vis=$($now.Vis)"
  Check $prog P2 "$name whole on screen" $whole 'inside a monitor' $now.At
  Check $prog P2 "$name in front" ($iw -ge 0 -and ($ih -lt 0 -or $iw -lt $ih)) 'above its window' "z=$iw owner z=$ih"
  if (-not $nokeys) { Check $prog P2 "$name has the keyboard" ($front.Pid -eq $now.Pid) "front in the program" "$($front.Title) [$($front.Class)] $($front.At)" }
  $after = Layout; $m = @(Strip-Seats).Count
  Check $prog P2 "$name is not in the strip, which stays" ($m -eq $n -and $after -eq $before) "$n seats: $before" "$m seats: $after"
  if ($done) { & $done; Start-Sleep -Milliseconds 900 }
}
function Set-Scale($pct) { $script:Scale = $pct; [Dpi]::Scale('\\.\DISPLAY1', $pct); Start-Sleep -Seconds 3 }
function Summary { "======== summary"; "checks: $($script:Results.Count)  bad: $(@($script:Results | Where-Object { $_ -match '^BAD' }).Count)"; $script:Results | Where-Object { $_ -match '^BAD' } }

function Keys($k, [int]$ms = 600) { [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
# One real program: where its window goes, what hangs from it, everything done to it, and closing it.
function App($name, $procs, [scriptblock]$open, [string]$title = '.', [int]$cell = 0, [scriptblock]$extra, [int]$patience = 90000, [switch]$noabuse, [switch]$noclose) {
  "-------- $name @$($script:Scale)"
  $a = Arrive $procs $open $title -patience $patience
  if (-not $a) { Check $name P1 'main window appears' $false 'a window' 'none'; Wins $procs | ForEach-Object { Show-Win $_ }; Get-Process ($procs -split ',') -ErrorAction SilentlyContinue | Stop-Process -Force; return }
  Start-Sleep -Seconds 3
  P1 $name $a $cell
  Wins $procs | ForEach-Object { Show-Win $_ }
  Save-Shot "$name-$($script:Scale).png"
  if (-not [Px]::IsWindow([IntPtr]$a.H)) { "    the first window is gone" } else {
    if ($extra) { & $extra $a.H }
    if (-not $noabuse) { Abuse $name $a.H $cell }
    if (-not $noclose) { Shut $name $a.H }
  }
  Get-Process ($procs -split ',') -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Seconds 1
}
# F11 and back.
function Full($name, $h, [int]$cell = 0, $chord = '{F11}') {
  Focus-Win $h; Keys $chord 2500; $w = [Px]::Get([IntPtr]$h); $s = Seat $h
  Check $name P4 'full screen takes the monitor' ($s.Kind -eq 'Fullscreen' -and $w.W -ge 1900) 'Fullscreen 1920x1080' "$($s.Kind) $($w.At) style=$('{0:x8}' -f $w.Style) ex=$('{0:x8}' -f $w.Ex)"
  Save-Shot "$name-$($script:Scale)-full.png"
  $r = [int[]]::new(4); [void][Lab.R]::GetWindowRect([IntPtr]$h, $r); "    window rect $($r -join ',')"; & ./loomc.exe state | ForEach-Object { "    $_" }
  Keys $chord 2000; Home $name 'back from full screen' $h $cell
}
# A dialog opened with keys and closed with Escape.
function Dialog($name, $procs, $what, $h, $chord, $close = '{ESC}') { $script:open = $chord; $script:close = $close; Belongs $name $procs $what $h { Keys $script:open 300 } { Keys $script:close 500 } }
function Bench([scriptblock]$apps) {
  foreach ($pct in 100, 125) {
    Set-Scale $pct
    (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
    Start-Process notepad; Start-Sleep -Seconds 2
    Start-Wm
    & $apps
    Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force
    Stop-Wm; Get-Content "../out/err-$pct.txt" | Where-Object { $_ -notmatch '^command' } | Select-Object -First 10
  }
  Summary
}
function Install($list) { $ProgressPreference = 'SilentlyContinue'; foreach ($p in $list) { choco install -y --no-progress $p 2>&1 | Select-Object -Last 3; "    install $p exit $LASTEXITCODE" } }

Add-Type -Namespace Lab -Name R -MemberDefinition '[DllImport("user32.dll")] public static extern bool GetWindowRect(System.IntPtr h, int[] r);'
