# Explorer stands still for twenty seconds while a monitor is plugged in and taken away. Windows tells nobody of the
# change until it gives Explorer up, some five seconds later; from then on loomwm arranges the windows by itself,
# obeys all along, and everything is right once Explorer is back. Needs the head of room.ps1, which is copied here.
param([switch]$Alone, [switch]$Quiet, [int]$Times = 1)
. ./lib.ps1
Add-Monitors '1920x1080' -Count 1 | Out-Null
. ./certify-lib.ps1
Add-Type -TypeDefinition @"
using System; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Text; using System.Threading;
public static class Room {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct DEVMODE {
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string name; public ushort spec, driver, size, extra; public uint fields;
    public int x, y; public uint orient, fixedOutput; public short color, duplex, yres, tt, collate;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string form; public ushort logPixels; public uint bpp, w, h, flags, freq, a, b, c, d, e, f, g, i; }
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int l, t, r, b; }
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct INFO { public int cb; public RECT mon, work; public uint flags; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string name; }
  delegate bool MonProc(IntPtr m, IntPtr dc, ref RECT r, IntPtr p);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool EnumDisplaySettingsW(string d, int mode, ref DEVMODE dm);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int ChangeDisplaySettingsExW(string d, ref DEVMODE dm, IntPtr w, uint f, IntPtr p);
  [DllImport("user32.dll", CharSet = CharSet.Unicode, EntryPoint = "ChangeDisplaySettingsExW")] static extern int Commit(IntPtr d, IntPtr dm, IntPtr w, uint f, IntPtr p);
  [DllImport("user32.dll")] static extern bool EnumDisplayMonitors(IntPtr dc, IntPtr clip, MonProc proc, IntPtr p);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool GetMonitorInfoW(IntPtr m, ref INFO i);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
  public static string[] Monitors() {
    var o = new List<string>();
    EnumDisplayMonitors(IntPtr.Zero, IntPtr.Zero, delegate(IntPtr m, IntPtr dc, ref RECT r, IntPtr p) {
      var i = new INFO(); i.cb = Marshal.SizeOf(typeof(INFO)); GetMonitorInfoW(m, ref i);
      o.Add(String.Format("{0} {1},{2} {3}x{4}", i.name.Replace("\\\\.\\", ""), i.work.l, i.work.t, i.work.r - i.work.l, i.work.b - i.work.t));
      return true; }, IntPtr.Zero);
    o.Sort(); return o.ToArray();
  }
  // w = 0 takes the monitor away.
  public static void Set(string name, int x, int y, int w, int h) {
    var dm = new DEVMODE(); dm.size = (ushort)Marshal.SizeOf(typeof(DEVMODE)); EnumDisplaySettingsW(name, -1, ref dm);
    dm.fields = 0x20 | 0x80000 | 0x100000; dm.x = x; dm.y = y; dm.w = (uint)w; dm.h = (uint)h;
    if (w != 0) { dm.fields |= 0x40000; dm.bpp = 32; }
    ChangeDisplaySettingsExW(name, ref dm, IntPtr.Zero, 1u | 0x10000000u, IntPtr.Zero);
    Commit(IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, 0, IntPtr.Zero);
  }
  // Every place each window is seen in, looked at every 3 ms.
  static volatile bool on; static Thread thread; static List<string>[] seen;
  public static void Watch(IntPtr[] windows) {
    on = true; seen = new List<string>[windows.Length];
    for (int i = 0; i < windows.Length; i++) seen[i] = new List<string>();
    thread = new Thread(() => { while (on) { for (int i = 0; i < windows.Length; i++) { RECT r; if (!GetWindowRect(windows[i], out r)) continue; var s = String.Format("{0},{1} {2}x{3}", r.l, r.t, r.r - r.l, r.b - r.t); if (seen[i].Count == 0 || seen[i][seen[i].Count - 1] != s) seen[i].Add(s); } Thread.Sleep(3); } });
    thread.IsBackground = true; thread.Start();
  }
  public static string[] Done() {
    on = false; thread.Join();
    var o = new string[seen.Length];
    for (int i = 0; i < seen.Length; i++) o[i] = String.Format("{0} moves: {1}", seen[i].Count - 1, String.Join(" -> ", seen[i].ToArray()));
    return o;
  }
}
"@
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
(New-Object -ComObject Shell.Application).MinimizeAll()
Start-Sleep -Seconds 2
$second = @([System.Windows.Forms.Screen]::AllScreens | Where-Object { -not $_.Primary })[0]
$dev = $second.DeviceName
function Plug { [Room]::Set($dev, 1920, 0, 1920, 1080) }
function Unplug { [Room]::Set($dev, 0, 0, 0, 0) }
Plug; Start-Sleep -Seconds 3
# The process is kept: without it its handle is closed under us, and Explorer would stay asleep for ever.
function Hold-Explorer { $script:explorer = (Get-Process explorer)[0]; $script:explorer.Handle }
function Wake($h) { $r = [Cert]::NtResumeProcess($h); if ($r -ne 0) { "  EXPLORER NOT WOKEN: $r" } }
function Work { [Room]::Monitors() -join ' | ' }
$bare = Work
"work without loomwm: $bare"
$names = 'C1', 'C2', 'C3'
$forms = Forms ($names -join ',')
function Windows { [IntPtr[]]@($names | ForEach-Object { [Cert]::FindWindowW([NullString]::Value, $_) }) }
function Measure-It([string]$What, [scriptblock]$Do, [int]$Settle = 4000) {
  "--- $What"
  $log = (Get-ChildItem "$Out\err-*.txt" | Sort-Object Name | Select-Object -Last 1).FullName
  $had = if ($log) { @(Get-Content $log).Count } else { 0 }
  [Room]::Watch((Windows)); [Cert]::Forget(); [Cert]::Doing = $What; [Cert]::Start()
  Start-Sleep -Milliseconds 300
  & $Do
  Start-Sleep -Milliseconds $Settle
  [Cert]::Stop(); $moves = [Room]::Done()
  [Cert]::Report("loop, $What"); [Cert]::Worst(3)
  for ($i = 0; $i -lt $names.Count; $i++) { "  $($names[$i]): $($moves[$i])" }
  "  work: $(Work)"
  # The timed build says what held the loop.
  $new = (Get-ChildItem "$Out\err-*.txt" | Sort-Object Name | Select-Object -Last 1).FullName
  if ($new -ne $log) { $had = 0 }
  $kept = @(Get-Content $new | Select-Object -Skip $had | Select-String -Pattern '^(SLOW|PART) ')
  $kept | ForEach-Object { "$_" -replace ' \[.*$', '' } | Group-Object { $_ -replace '\d+ ms', 'N ms' } | ForEach-Object { $most = ($_.Group | ForEach-Object { [int]($_ -replace '^\D+(\d+) ms.*$', '$1') } | Measure-Object -Maximum).Maximum; "  held: $($_.Count)x up to $most ms: $($_.Name)" }
}
function Size([string]$s, [string]$hide = 'false') { Set-Content $Toml "[island]`nsize = $s`nhide = $hide`n" }
function Quit-Loom { Loomc quit | Out-Null; foreach ($i in 1..60) { if (-not (Get-Process loomwm -ErrorAction SilentlyContinue)) { break }; Start-Sleep -Milliseconds 100 }; Start-Sleep -Milliseconds 1500 }
function Left([string]$What, [string]$want = $bare) { $now = Work; "$(if ($now -eq $want) { 'ok  ' } else { 'FAIL' }) left after $($What): $now" }

$script:good = 0; $script:bad = 0
function Check([string]$What, [bool]$Ok, $Seen = '') { if ($Ok) { $script:good++; "ok   $What" } else { $script:bad++; "FAIL $What   seen: $Seen" } }
# The windows that should be seen and are not where the model says.
function Away($s) {
  $shows = @{}; foreach ($l in $s.lines) { if ($l -match '^monitor \S+ Rect \{ x: (-?\d+), y: (-?\d+), w: (\d+), h: (\d+) \}.* shows (\d+)') { $shows[[int]$Matches[5]] = [int]$Matches[1], ([int]$Matches[1] + [int]$Matches[3]) } }
  @($s.seats | Where-Object { $b = $shows[$_.Space]; $b -and $_.X -lt $b[1] -and $_.X + $_.W -gt $b[0] -and ([Math]::Abs($_.X - $_.RX) + [Math]::Abs($_.Y - $_.RY) + [Math]::Abs($_.W - $_.RW) + [Math]::Abs($_.H - $_.RH)) -gt 4 } | ForEach-Object { "$($_.Title) want $($_.X),$($_.Y) $($_.W)x$($_.H) real $($_.RX),$($_.RY) $($_.RW)x$($_.RH)" })
}
function Screens-Known { @((State).lines | Where-Object { $_ -match '^monitor ' }).Count }
# `loomc` waits for an answer: one that takes more than four seconds is a loomwm that hangs.
function Obeys { $w = [Diagnostics.Stopwatch]::StartNew(); $p = Start-Process "$Bin\loomc.exe" focus-right -WindowStyle Hidden -PassThru; $ok = $p.WaitForExit(4000); if (-not $ok) { Stop-Process $p -Force }; "$ok $($w.ElapsedMilliseconds)" }
function Freeze([scriptblock]$Do, [string]$What, [int]$Want) {
  $e = Hold-Explorer; $had = @((State).seats | Where-Object Title -match '^C\d$').Count
  [Cert]::Forget(); [Cert]::Doing = $What; [Cert]::Start(); Start-Sleep -Milliseconds 300
  $w = [Diagnostics.Stopwatch]::StartNew(); [void][Cert]::NtSuspendProcess($e)
  & $Do; "  the change took $($w.ElapsedMilliseconds) ms"
  $knew = 0; while ($w.ElapsedMilliseconds -lt 18000) { Start-Sleep -Milliseconds 250; if ($Quiet) { continue }; if ((Obeys) -match '^True' -and -not $knew) { if ((Screens-Known) -eq $Want) { $knew = $w.ElapsedMilliseconds } } }
  "  it knew of it after $knew ms"
  if (-not $Quiet) { Check "$($What): it knows of it though Explorer says nothing" ($knew -gt 0) }
  if ($Quiet) { while ($w.ElapsedMilliseconds -lt 20000) { Start-Sleep -Milliseconds 50 }; (Wake $e); Start-Sleep -Seconds 6; [Cert]::Stop(); return }
  $o = Obeys; Check "$($What): it obeys" ($o -match '^True') $o
  $a = if ($o -match '^True') { Away (State) } else { 'it does not answer' }; Check "$($What): windows arranged though Explorer says nothing" (@($a).Count -eq 0) ($a -join ' | ')
  while ($w.ElapsedMilliseconds -lt 20000) { Start-Sleep -Milliseconds 50 }
  (Wake $e); Start-Sleep -Seconds 6; [Cert]::Stop()
  [Cert]::Report("loop, $What"); [Cert]::Worst(3)
  $s = State; $a = Away $s; Check "$($What): and right once Explorer is back" ($a.Count -eq 0) ($a -join ' | ')
  $has = @($s.seats | Where-Object Title -match '^C\d$').Count; Check "$($What): no window lost" ($has -eq $had) "$had -> $has"
  "  work: $(Work)"
}
function Shell {
  $p = Get-Process explorer -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Id) since $($_.StartTime.ToString('HH:mm:ss'))" }
  $r = New-Object int[] 4; $t = [Cert]::FindWindowW('Shell_TrayWnd', [NullString]::Value); [void][Cert]::GetWindowRect($t, $r)
  $answers = [Px2]::Answers($t, 3000)
  "explorer $($p -join ', ') | taskbar $($r -join ',') seen $([Px2]::IsWindowVisible($t)) answers $answers$(if ($answers) { " state $([Px2]::BarState())" }) | work $(Work)"
  if (-not $answers) { $script:bad++; Stacks }
}
function Stacks {
  if ($script:told) { return }; $script:told = $true
  $cdb = "${env:ProgramFiles(x86)}\Windows Kits\10\Debuggers\x64\cdb.exe"
  foreach ($q in @(Get-Process explorer, loomwm -ErrorAction SilentlyContinue)) {
    & $cdb -pv -p $q.Id -y 'srv*C:\sym*https://msdl.microsoft.com/download/symbols' -c '.echo ==STACKS; ~*kn 30; qd' 2>&1 | Set-Content "$Out\stack-$($q.Name)-$($q.Id).txt"
  }
  "stacks written"
}
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class Px2 {
  [StructLayout(LayoutKind.Sequential)] struct D { public int cb; public IntPtr h; public uint m, e; public int l, t, r, b; public IntPtr p; }
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("shell32.dll")] static extern IntPtr SHAppBarMessage(uint m, ref D d);
  [DllImport("user32.dll")] static extern IntPtr SendMessageTimeoutW(IntPtr h, uint m, IntPtr w, IntPtr l, uint f, uint ms, out IntPtr r);
  public static bool Answers(IntPtr h, uint ms) { IntPtr r; return SendMessageTimeoutW(h, 0, IntPtr.Zero, IntPtr.Zero, 0, ms, out r) != IntPtr.Zero; }
  public static int BarState() { var d = new D(); d.cb = Marshal.SizeOf(typeof(D)); return (int)SHAppBarMessage(4, ref d); }
}
"@
"at the start: $(Shell)"
if ($Alone) {
  foreach ($i in 1..$Times) { foreach ($what in 'unplugging', 'plugging') {
    $e = Hold-Explorer; [void][Cert]::NtSuspendProcess($e); if ($what -eq 'plugging') { Plug } else { Unplug }; Start-Sleep -Seconds 20; (Wake $e)
    Start-Sleep -Seconds 6; "bare, 6 s after $($what): $(Shell)"; Start-Sleep -Seconds 10; "bare, 16 s after: $(Shell)"
  } }
  return
}
Start-Loom '[look]'; Loom move-to-monitor-next 1500
foreach ($i in 1..$Times) {
  Freeze { Unplug } 'unplugging' 1; "  $(Shell)"
  Freeze { Plug } 'plugging' 2; "  $(Shell)"; Start-Sleep -Seconds 10; "  10 s later: $(Shell)"
}
Quit-Loom; Start-Sleep -Seconds 2; Check 'the whole screens are back after leaving' ((Work) -eq $bare) "$bare -> $(Work)"
"after leaving: $(Shell)"
Get-Content "$Out\err-*.txt" | Select-String 'panic|trap' | Select-Object -First 5
"$good good, $bad bad"
