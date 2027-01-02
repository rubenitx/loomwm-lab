# N16: what Explorer is asked for the room of the islands. How long the main loop waits, how often each
# window moves, and the work area of Windows while loomwm runs and after it leaves. One virtual monitor.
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

Measure-It 'starting' { Start-Loom '[look]' }
Loom move-to-monitor-next 1500
Measure-It 'unplugging' { Unplug } 6000
Measure-It 'plugging' { Plug } 6000
Measure-It 'larger' { Size '1.5' }
Measure-It 'smaller' { Size '1.0' }
Measure-It 'hidden' { Size '1.0' 'true' }
Measure-It 'shown again' { Size '1.0' }
Measure-It '30 steps of the size' { foreach ($i in 1..30) { Size ([string](1.0 + $i * 0.02)); Start-Sleep -Milliseconds 150 } }
Size '1.0'; Start-Sleep -Seconds 3
Measure-It 'Explorer stands still 1.5 s, then a size' {
  $e = Hold-Explorer; [void][Cert]::NtSuspendProcess($e)
  Size '1.4'; Start-Sleep -Milliseconds 1500; (Wake $e)
}
Size '1.0'; Start-Sleep -Seconds 3
Measure-It 'Explorer ended' { Stop-Process -Name explorer -Force; Start-Sleep 4; if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer } } 10000
Shot running
Quit-Loom; $bare = Work
"work after leaving, once Explorer is back: $bare"

Start-Loom '[look]'; Quit-Loom; Left 'a plain quit'
Start-Loom '[look]'; Size '1.5'; Start-Sleep -Milliseconds 120; Quit-Loom; Left 'a size a moment before'
Start-Loom '[look]'
$e = Hold-Explorer; [void][Cert]::NtSuspendProcess($e)
Size '1.5'; Start-Sleep -Milliseconds 300; Loomc quit | Out-Null; Start-Sleep -Milliseconds 800; (Wake $e); Start-Sleep -Seconds 4
Left 'a quit while Explorer stands still'
Start-Loom '[look]'; Size '1.5'; Start-Sleep -Milliseconds 120; (Running) | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }; Start-Sleep -Seconds 4; Left 'ended by force'
Start-Loom '[look]'; Unplug; Start-Sleep -Milliseconds 700; Quit-Loom; Plug; Start-Sleep -Seconds 4; Left 'a monitor unplugged a moment before'
Start-Loom '[look]'; Unplug; Start-Sleep -Milliseconds 700; (Running) | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }; Start-Sleep -Seconds 4; Plug; Start-Sleep -Seconds 4; Left 'unplugged and ended by force'
Get-ChildItem "$Out\err-*.txt" | ForEach-Object { Get-Content $_ | Select-String -Pattern 'panic|trap|guardian' | Select-Object -First 5 }
