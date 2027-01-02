# Thousands of random acts, everything at once, with a seed to do them again. Invariants are looked at all
# along: it is alive, there is one of it, no window of the test is lost, after two Esc nothing of ours is
# open and the keyboard is on a window of the desk, the settings file can be read, no modifier is left
# pressed and nobody has the pointer. Undoing and doing again never lose a window, and the keyboard that
# followed the mouse is given back. Needs lib.ps1 beside it as certify-lib.ps1.
param([int]$Seed = 1, [double]$Minutes = 5, [int]$Every = 40, [switch]$Log)
. ./certify-lib.ps1
# Appended to a copy of monkey.ps1 (comp-make.py etw): an ETW trace of context switches and who woke whom runs
# in a ring, and stops after the first time the main loop did not answer for 400 ms. A witness of its own
# commits to the compositor all along. At the end the trace around the stall is written as text with symbols.
Add-Type -TypeDefinition @"
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;
public static class Stall {
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr FindWindowW(string c, string t);
  [DllImport("user32.dll")] static extern bool IsWindow(IntPtr h);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] static extern IntPtr SendMessageTimeoutW(IntPtr h, uint m, IntPtr w, IntPtr l, uint f, uint ms, out IntPtr r);
  [DllImport("dcomp.dll")] static extern int DCompositionCreateDevice3(IntPtr d, [In] byte[] iid, out IntPtr device);
  [UnmanagedFunctionPointer(CallingConvention.StdCall)] delegate int Plain(IntPtr self);
  static Plain Slot(IntPtr o, int n) { return (Plain)Marshal.GetDelegateForFunctionPointer(Marshal.ReadIntPtr(Marshal.ReadIntPtr(o), n * IntPtr.Size), typeof(Plain)); }
  public static long Now() { return (long)(Stopwatch.GetTimestamp() * 1000.0 / Stopwatch.Frequency); }
  public static volatile string Doing = "";
  public static long From, To; public static uint Pid, Tid; public static volatile bool Got;
  public static readonly List<string> Witness = new List<string>();
  public static void Start() {
    var t = new Thread(() => {
      IntPtr r;
      while (!Got) {
        var h = FindWindowW("loomwm", "loomwm control");
        if (h == IntPtr.Zero) { Thread.Sleep(20); continue; }
        var from = Now();
        if (SendMessageTimeoutW(h, 0, IntPtr.Zero, IntPtr.Zero, 0, 400, out r) != IntPtr.Zero || !IsWindow(h)) { Thread.Sleep(15); continue; }
        Tid = GetWindowThreadProcessId(h, out Pid);
        SendMessageTimeoutW(h, 0, IntPtr.Zero, IntPtr.Zero, 0, 5000, out r);
        From = from; To = Now(); Got = true;
      }
    });
    t.IsBackground = true; t.Priority = ThreadPriority.Highest; t.Start();
    var c = new Thread(() => {
      IntPtr dev; var hr = DCompositionCreateDevice3(IntPtr.Zero, new Guid("5F4633FE-1E08-4CB8-8C75-CE24333F5602").ToByteArray(), out dev);
      lock (Witness) Witness.Add("commit witness device " + hr.ToString("x"));
      if (hr < 0) return;
      var commit = Slot(dev, 3); var done = Slot(dev, 4);
      while (true) {
        var a = Now(); commit(dev); var b = Now(); done(dev); var d = Now();
        if (d - a > 90) lock (Witness) Witness.Add("witness Commit " + a + ".." + b + " (" + (b - a) + ") WaitForCommitCompletion .." + d + " (" + (d - b) + ")");
        Thread.Sleep(15);
      }
    });
    c.IsBackground = true; c.Start();
  }
}
"@
$kit = "${env:ProgramFiles(x86)}\Windows Kits\10\Windows Performance Toolkit"
if (-not (Test-Path "$kit\xperf.exe")) {
  "installing the performance toolkit"
  Invoke-WebRequest 'https://go.microsoft.com/fwlink/?linkid=2289980' -OutFile "$env:TEMP\adksetup.exe" -UseBasicParsing
  Start-Process "$env:TEMP\adksetup.exe" -ArgumentList '/quiet', '/norestart', '/features', 'OptionId.WindowsPerformanceToolkit' -Wait
}
$xperf = "$kit\xperf.exe"; "xperf: $(Test-Path $xperf)"
$env:_NT_SYMBOL_PATH = 'srv*C:\sym*https://msdl.microsoft.com/download/symbols'
$script:stopped = $false
function Start-Trace {
  New-Item -ItemType Directory -Force C:\comp | Out-Null
  & $xperf -on PROC_THREAD+LOADER+CSWITCH+DISPATCHER+HARD_FAULTS+FILENAME+FILE_IO+FILE_IO_INIT+DISK_IO -stackwalk CSwitch+HardFault -BufferSize 1024 -MinBuffers 128 -MaxBuffers 512 -MaxFile 1500 -FileMode Circular -f C:\comp\kernel.etl 2>&1
  $script:traceFrom = [Stall]::Now()
  "trace from $($script:traceFrom)"
}
function Stop-Trace {
  if ($script:stopped -or -not [Stall]::Got) { return }
  $script:stopped = $true
  & $xperf -d C:\comp\merged.etl 2>&1 | Select-Object -Last 3
}
function Say-Trace {
  "stall from $([Stall]::From) to $([Stall]::To), loomwm $([Stall]::Pid) thread $([Stall]::Tid)"
  [Stall]::Witness
  if (-not $script:stopped) { "no stall"; & $xperf -stop 2>&1 | Out-Null; return }
  $a = ([Stall]::From - $script:traceFrom - 250) * 1000; $b = ([Stall]::To - $script:traceFrom + 100) * 1000
  & $xperf -i C:\comp\merged.etl -symbols -o C:\comp\dump.txt -a dumper -range $a $b 2>&1 | Select-Object -Last 5
  Get-Item C:\comp\merged.etl, C:\comp\dump.txt | ForEach-Object { "$($_.Name) $([int]($_.Length / 1MB)) MB" }
  $in = [IO.File]::OpenRead('C:\comp\dump.txt'); $to = [IO.File]::Create("$Out\trace.txt.gz")
  $gz = New-Object IO.Compression.GZipStream $to, ([IO.Compression.CompressionLevel]::Optimal)
  $in.CopyTo($gz); $gz.Dispose(); $to.Dispose(); $in.Dispose()
  "trace.txt.gz $([int]((Get-Item "$Out\trace.txt.gz").Length / 1MB)) MB, range $a..$b us"
  if ((Get-Item "$Out\trace.txt.gz").Length -gt 45MB) { Remove-Item "$Out\trace.txt.gz"; "too large, not sent" }
}
$NoLog = -not $Log
Add-Type -Namespace Cert -Name X -MemberDefinition '[DllImport("user32.dll")] public static extern bool FlashWindow(System.IntPtr h, bool i); [DllImport("user32.dll")] public static extern bool IsZoomed(System.IntPtr h); [DllImport("user32.dll", EntryPoint="SystemParametersInfoW")] public static extern bool Spi(uint what, uint a, ref uint v, uint f);'
$r = New-Object System.Random $Seed
function Roll([int]$n) { $r.Next($n) }
function Pick($a) { $a[$r.Next($a.Count)] }

# Windows that keep changing their titles, show a dialog when told to, and ask for attention.
Set-Content "$env:TEMP\cert-busy.ps1" @'
param([string]$Name, [string]$Flag)
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace B -Name U -MemberDefinition '[DllImport("user32.dll")] public static extern bool FlashWindow(System.IntPtr h, bool i);'
$f = New-Object System.Windows.Forms.Form; $f.Text = $Name; $f.Size = New-Object System.Drawing.Size 520, 380
$script:n = 0; $script:d = $null
$t = New-Object System.Windows.Forms.Timer; $t.Interval = 25
$t.Add_Tick({
  $script:n++
  if (Test-Path "$Flag.churn") { $f.Text = "$Name $('|/-\'[$script:n % 4]) $script:n" }
  if (Test-Path "$Flag.flash") { Remove-Item "$Flag.flash"; [void][B.U]::FlashWindow($f.Handle, $true) }
  if (Test-Path "$Flag.dialog") { Remove-Item "$Flag.dialog"; if ($script:d) { $script:d.Close() }; $script:d = New-Object System.Windows.Forms.Form; $script:d.Text = "Dialog $Name"; $script:d.Size = New-Object System.Drawing.Size 300, 200; $script:d.StartPosition = 'CenterParent'; $script:d.Show($f) }
})
$t.Start()
[System.Windows.Forms.Application]::Run($f)
'@

$acts = New-Object System.Collections.Generic.Queue[string]
$script:bad = 0; $script:done = 0; $script:restarts = 0; $script:asked = 0
$procs = New-Object System.Collections.ArrayList
$hung = New-Object System.Collections.ArrayList
$script:next = 0
function New-Program {
  if ($procs.Count -ge 5) { return }
  $script:next++; $name = "M$($script:next)"; $flag = "$env:TEMP\m$($script:next)"
  $p = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', "$env:TEMP\cert-busy.ps1", '-Name', $name, '-Flag', $flag -PassThru
  [void]$procs.Add([pscustomobject]@{ P = $p; Name = $name; Flag = $flag })
}
function Rule-Text { "`n[[rule]]`napp = `"WindowsTerminal.exe`"`nignore = true`n" }
function Tracking { [uint32]$v = 0; [void][Cert.X]::Spi(0x1000, 0, [ref]$v, 0); $v }
function Random-Settings {
  if ((Roll 12) -eq 0) { return Pick @('[look', "gap = = 3", "[layout]`ngap = `"wide`"", '') }
  $taps = Pick @('', 'remap = { capslock = "ctrl" }', 'double_tap = { ctrl = "search" }', 'double_tap = { alt = "overview", shift = "workspace-back" }', 'double_tap = { shift = "settings" }')
  $corner = Pick @('"none"', '"none"', '"overview"', '"search"', '"settings"')
  "[look]`nmotion = $(Pick @('0.0','0.7','1.0','1.6'))`nfocus = `"$(Pick @('thread','aura','off'))`"`nappearance = `"$(Pick @('auto','dark','light'))`"`nlight = `"$(Pick @('app','app','wallpaper','#8bb2ff'))`"`nmaterial = `"$(Pick @('solid','glass'))`"`ndim = $(Pick @(0,0,40,70))`n" +
  "[layout]`ngap = $(Roll 41)`nedge = $(Roll 81)`nsolo = $(Pick @('true','false'))`ncentering = `"$(Pick @('never','overflow','always'))`"`nwidths = $(Pick @('[0.3333, 0.5, 0.6667]', '[0.25, 0.75]', '[1.0]', '[0.5, 1.0]'))`n" +
  "[island]`npeek = $(Pick @('true','true','false'))`ntitle = $(Pick @('true','false'))`nhide = $(Pick @('false','false','true'))`nsize = $(Pick @('0.8','0.85','1.0','1.2','1.6'))`nseconds = $(Pick @('true','false'))`nprocessor = $(Pick @('true','false'))`nmedia = $(Pick @('true','false'))`n" +
  "[mouse]`nfocus = $(Pick @('false','true'))`nfollow = $(Pick @('false','true'))`ncorner = $corner`n" +
  "[taskbar]`nstyle = `"$(Pick @('default','default','hidden'))`"`n[input]`nnatural_scroll = $(Pick @('true','false'))`n$taps`n" + (Rule-Text)
}
$commands = @(Loomc list | Out-Null)
$chords = @(
  @(@(0x12), 0x25), @(@(0x12), 0x27), @(@(0x12), 0x26), @(@(0x12), 0x28), @(@(0x12, 0x10), 0x25), @(@(0x12, 0x10), 0x27), @(@(0x12, 0x10), 0x28), @(@(0x12), 0x24), @(@(0x12), 0x23),
  @(@(0x12), 0x22), @(@(0x12), 0x21), @(@(0x12), 0xBE), @(@(0x12), 0xBC), @(@(0x12), 0xBB), @(@(0x12, 0x10), 0x46), @(@(0x12, 0x10), 0x0D), @(@(0x12, 0x10), 0xBC), @(@(0x12, 0x10), 0x43),
  @(@(0x12, 0x10), 0x42), @(@(0x12, 0x10), 0x4D), @(@(0x12, 0x10), 0x20), @(@(0x12, 0x10), 0x53), @(@(0x12, 0x10), 0x4F), @(@(0x12), 0x20), @(@(0x12), 0x20), @(@(0x12), 0x31), @(@(0x12), 0x32), @(@(0x12), 0x33),
  @(@(0x12, 0x10), 0x31), @(@(0x12, 0x10), 0x32), @(@(0x12), 0xBF), @(@(0x12, 0x10), 0xBF), @(@(0x12, 0x10), 0x52), @(@(0x12), 0xC0), @(@(0x12), 0xDC),
  @(@(0x12, 0x10), 0x5A), @(@(0x12, 0x10), 0x59), @(@(0x12, 0x10), 0x41), @(@(0x12, 0x10), 0x44), @(@(0x12, 0x10), 0x54), @(@(0x12, 0x10), 0x54))
$keys = @(0x1B, 0x1B, 0x1B, 0x0D, 0x09, 0x20, 0x25, 0x26, 0x27, 0x28, 0x08, 0x2E, 0x41, 0x42, 0x4D, 0x31, 0x70, 0x74, 0x10, 0x11, 0x12, 0x14, 0x21, 0x22)
function Where-To {
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  # The islands and what opens from them more often than chance would.
  switch (Roll 5) { 0 { @((Roll $b.Width), (8 + (Roll 36))) } 1 { @((420 + (Roll 1080)), (20 + (Roll 700))) } 2 { @((1750 + (Roll 160)), (20 + (Roll 500))) } default { @((Roll $b.Width), (Roll $b.Height)) } }
}
# What the search answers by itself: sums, units, timers, an address. No action of the computer: one of
# those would take the machine away.
$typed = @('2+3*4', '20% de 350', '5 km en millas', '72 f', '1/0', 'timer 1', '10 s', '5 s tea', '1 h 30', 'github.com', 'C:\Windows', 'M2', 'undo', 'deshacer', 'follow', 'dim', 'about', 'workspace 3', 'mosaic')
# Undoing and doing again move windows and never lose one.
function Back-And-Forth {
  $names = { @((State).seats | Where-Object Title -match '^M\d' | ForEach-Object { ($_.Title -split ' ')[0] } | Sort-Object) }
  $before = & $names
  $did = foreach ($i in 1..(1 + (Roll 6))) { $c = Pick @('undo', 'undo', 'redo'); Loomc $c | Out-Null; Start-Sleep -Milliseconds (Roll 250); $c }
  Start-Sleep -Milliseconds 400
  $after = & $names
  # A program that has just ended leaves by itself; one that is still there must be on the desk.
  $lost = @($before | Where-Object { $after -notcontains $_ -and [Cert]::FindWindowW([NullString]::Value, $_) -ne $Z -and (Get-Process -Id (($procs | Where-Object Name -eq $_).P.Id) -ErrorAction SilentlyContinue) })
  if ($lost -and -not $hung.Count) { Fail "$($did -join ' ') lost $($lost -join ', ') (had $($before -join ' '), has $($after -join ' '))" }
  "$($did -join ' ')"
}
# The pointer on a number or an icon of the island, long enough for the glimpse or passing by; and an icon
# carried along it, to another place, another workspace, or far away.
function On-Island {
  $at = @((State).press | Where-Object { $_.Tap -match '^Tap\.(Window|Space)' -and $_.Y -lt 60 })
  if (-not $at) { return 'nothing on the island' }
  $p = Pick $at
  if ((Roll 2) -eq 0 -or $p.Tap -notmatch 'Window') { Move-To $p.X $p.Y; Start-Sleep -Milliseconds (Pick @(60, 250, 450, 800)); if ((Roll 3) -eq 0) { $q = Pick $at; Move-To $q.X $q.Y; Start-Sleep -Milliseconds (Roll 500) }; return "hover $($p.Tap) at $($p.X)" }
  $x = 620 + (Roll 680); $y = Pick @(12, 26, 40, 40, 70, 300)
  Move-To $p.X $p.Y; Button 2
  foreach ($i in 1..6) { Move-To ([int]($p.X + ($x - $p.X) * $i / 6)) ([int]($p.Y + ($y - $p.Y) * $i / 6)) }
  Start-Sleep -Milliseconds (Roll 500)
  $how = Roll 12
  if ($how -eq 0) { Tap 0x1B 8 } elseif ($how -eq 1) { Loomc (Pick @('workspace-2', 'tabs', 'close-nothing', 'overview', 'undo', 'pause')) | Out-Null; Start-Sleep -Milliseconds 300 }
  Button 4
  "carry $($p.Tap) $($p.X) -> $x,$y$(if ($how -lt 2) { " meanwhile $how" })"
}
function Act {
  $k = Roll 132
  if ($k -ge 112 -and $k -lt 126) { return On-Island }
  if ($k -ge 126) { Loomc tabs | Out-Null; return 'loomc tabs' }
  if ($k -ge 100 -and $k -lt 106) { $t = Pick $typed; if ((Open-Now) -ne 'search') { Loomc search | Out-Null; Start-Sleep -Milliseconds 350 }; if ((Open-Now) -eq 'search') { [System.Windows.Forms.SendKeys]::SendWait(($t -replace '([+^%~(){}\[\]])', '{$1}')); if ($t -notmatch 'github|Windows' -and (Roll 2)) { Start-Sleep -Milliseconds 150; Tap 0x0D 8 } }; return "search $t" }
  if ($k -ge 106 -and $k -lt 109) { return Back-And-Forth }
  if ($k -ge 109) { $c = Pick @('follow', 'dim', 'undo', 'redo', 'float'); Loomc $c | Out-Null; return "loomc $c" }
  if ($k -lt 22) { $c = Pick $script:names; if ($c -eq 'quit' -or ($c -eq 'close' -and (Front) -notmatch '^(M|Dialog)')) { $c = 'search' }; Loomc $c | Out-Null; return "loomc $c" }
  if ($k -lt 40) { $c = Pick $chords; Chord $c[0] $c[1]; return "chord $($c[0] -join '+')+$($c[1])" }
  if ($k -lt 52) { $v = Pick $keys; if ($v -eq 0x2E -and (Front) -eq 'loomwm overview') { $v = 0x27 }; Tap $v 8; return "key $v" }
  if ($k -lt 55) { $t = Pick @('a', 'no', 'config', 'M1', 'ñandú', 'éàü', "$([char]0xD83D)$([char]0xDE00)", 'zzz', 'pause', 'gap'); [System.Windows.Forms.SendKeys]::SendWait($t); return "type $t" }
  if ($k -lt 68) {
    $p = Where-To; $how = Pick @('click', 'click', 'click', 'double', 'right', 'middle')
    # Nothing of ours quits by chance, and the buttons of the title bars of others are left alone.
    if ($how -eq 'middle' -and (Open-Now) -eq 'overview') { $how = 'click' }
    if ($how -eq 'middle' -and $p[1] -lt 44 -and (Roll 3)) { $how = 'click' }
    switch ($how) { 'click' { Click $p[0] $p[1] } 'double' { Click $p[0] $p[1]; Button 2; Button 4 } 'right' { Move-To $p[0] $p[1]; Button 8; Button 0x10 } 'middle' { Middle $p[0] $p[1] } }
    return "$how $($p -join ',')"
  }
  if ($k -lt 73) { $a = Where-To; $b = Where-To; $mod = Roll 4; Move-To $a[0] $a[1]; if (-not $mod) { Down 0x12 }; Button 2; Move-To (($a[0] + $b[0]) / 2) (($a[1] + $b[1]) / 2); Move-To $b[0] $b[1]; if ((Roll 5) -eq 0) { Tap 0x1B 8 }; Button 4; if (-not $mod) { Up 0x12 }; return "drag$(if (-not $mod) { ' alt' }) $($a -join ',') -> $($b -join ',')" }
  if ($k -lt 78) { $p = Where-To; Move-To $p[0] $p[1]; $d = Pick @(120, -120, 360); Wheel $d; return "wheel $d at $($p -join ',')" }
  if ($k -lt 80) { New-Program; return 'a program opens' }
  if ($k -lt 82 -and $procs.Count -gt 1) { $i = Roll $procs.Count; $x = $procs[$i]; Stop-Process $x.P -ErrorAction SilentlyContinue; $procs.RemoveAt($i); $hung.Remove($x); return "$($x.Name) ends" }
  if ($k -lt 84 -and $procs.Count) { $x = Pick $procs; if ($hung.Contains($x)) { [void][Cert]::NtResumeProcess($x.P.Handle); $hung.Remove($x); return "$($x.Name) answers again" } elseif ($hung.Count -lt 2) { [void][Cert]::NtSuspendProcess($x.P.Handle); [void]$hung.Add($x); return "$($x.Name) hangs" }; return 'nothing' }
  if ($k -lt 86 -and $procs.Count) { $x = Pick $procs; $what = Pick @('dialog', 'flash'); Set-Content "$($x.Flag).$what" 1; return "$($x.Name) $what" }
  if ($k -lt 87 -and $procs.Count) { $x = Pick $procs; if (Test-Path "$($x.Flag).churn") { Remove-Item "$($x.Flag).churn" } else { Set-Content "$($x.Flag).churn" 1 }; return "$($x.Name) title churn" }
  if ($k -lt 90) { $t = Random-Settings; Set-Content $Toml $t; return "settings file: $($t -replace "`r?`n", ' ')" }
  if ($k -lt 92) { Down 0x12; Tap 0x09 20; if (Roll 2) { Tap 0x09 20 }; Up 0x12; return 'alt tab' }
  if ($k -lt 93) { Tap 0x5B 20; return 'win' }
  if ($k -lt 94) { Chord @(0x5B) 0x44; return 'win d' }
  if ($k -lt 95 -and (Front) -match '^(M\d|Dialog)') { Chord @(0x12) 0x73; return 'alt f4' }
  if ($k -lt 96 -and (Roll 3) -eq 0) { $s = Pick @(@(1920, 1080), @(1280, 1024), @(1024, 768), @(1920, 1080)); Set-DisplayResolution -Width $s[0] -Height $s[1] -Force 2>&1 | Out-Null; return "resolution $($s -join 'x')" }
  if ($k -lt 97 -and (Roll 6) -eq 0) { Stop-Process -Name explorer -Force; Start-Sleep 3; if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer }; return 'explorer restarted' }
  if ($k -lt 98) { Loomc pause | Out-Null; Start-Sleep -Milliseconds 200; return 'loomc pause' }
  Start-Sleep -Milliseconds (Roll 600); 'rest'
}
function Fail([string]$what) {
  $script:bad++
  "FAIL after act $($script:done): $what"
  "  last acts: $(($acts.ToArray() | Select-Object -Last 14) -join ' ; ')"
  if ($script:bad -le 8) { Shot "monkey-$Seed-$($script:bad)" }
}
function Alive {
  $p = @(Running)
  if ($p.Count -eq 1) { return }
  if ($p.Count -gt 1) { Fail "$($p.Count) instances"; return }
  Start-Sleep 3
  $log = Get-Content "$Out\err-*.txt" -ErrorAction SilentlyContinue | Select-Object -Last 6
  if (@(Running).Count -eq 1) { Fail "it died and came back: $($log -join ' | ')" } else {
    # Its own Quit button, pressed by chance, is a way out like any other; anything else is a fault.
    if ($log -match 'trap|panic|guardian|exit code') { Fail "not running: $($log -join ' | ')" } else { $script:asked++ }
    Set-Content $Toml ('[look]' + (Rule-Text)); Start-Loom $null
  }
  $script:restarts++
}
function Invariants {
  [Cert]::Doing = 'checking'
  foreach ($x in @($hung)) { [void][Cert]::NtResumeProcess($x.P.Handle) }; $hung.Clear()
  foreach ($m in 0x10, 0x11, 0x12, 0x5B) { if ([Cert]::GetAsyncKeyState($m) -band 0x8000) { Fail ("key 0x{0:X2} is left pressed" -f $m); Up $m } }
  Alive
  [Cert]::Doing = 'checking: two Esc'
  if ((Open-Now) -match 'paused') { Loom pause 400 }
  Tap 0x1B; Start-Sleep -Milliseconds 500; Tap 0x1B; Start-Sleep -Milliseconds 900
  $o = Open-Now
  # The welcome waits when another program takes the keyboard: a click gives it back.
  if ($o -match '^welcome') { Click ([int]([System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width / 2)) 60; Tap 0x1B; Start-Sleep -Milliseconds 900; $o = Open-Now }
  if ($o -ne 'nothing') { Fail "after two Esc '$o' is open, front=$(Front)"; Loomc quit | Out-Null; Start-Sleep 2; Start-Loom $null; return }
  $f = [Cert]::GetForegroundWindow()
  if ($f -eq $Z) { Start-Sleep 1; $f = [Cert]::GetForegroundWindow() }
  if ($f -eq $Z -or [Cert]::Class($f) -eq 'loomwm') {
    Fail "the keyboard is nowhere: $([Cert]::Class($f)) '$(Front)'"
    (State).lines | Where-Object { $_ -match '^(known|open|[* ] w)' } | ForEach-Object { "    $_" }
    foreach ($t in 1..5) { Start-Sleep 1; $g = [Cert]::GetForegroundWindow(); "    $t s later: $g $([Cert]::Class($g)) '$([Cert]::Title($g))'" }
    foreach ($h in @([Cert]::FindWindowW('loomwm', 'loomwm search'), [Cert]::FindWindowW('loomwm', 'loomwm overview'))) { "    $([Cert]::Title($h)) visible $([Cert]::IsWindowVisible($h))" }
    foreach ($p in Get-Process | Where-Object MainWindowHandle -ne 0) { "    $($p.ProcessName) $($p.Id) $($p.MainWindowHandle) '$($p.MainWindowTitle)' responding $($p.Responding)" }
    Get-Content "$Out\acts.txt" -Tail 46 | ForEach-Object { "      $_" }
  }
  $pid_ = @(Running)[0].ProcessId
  if ($pid_) {
    $info = [long[]]::new(9); $info[0] = 72
    $t = [uint32]0; $tid = [Cert]::GetWindowThreadProcessId([Cert]::FindWindowW('loomwm', 'loomwm control'), [ref]$t)
    if ([Cert]::GetGUIThreadInfo($tid, $info) -and $info[3] -ne 0) { Fail 'our thread holds the pointer' }
  }
  $clip = [int[]]::new(4); [void][Cert]::GetClipCursor($clip)
  $screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  if (($clip[2] - $clip[0]) -lt $screen.Width -or ($clip[3] - $clip[1]) -lt $screen.Height) { Fail "the pointer is caged: $($clip -join ',')" }
  $bytes = [IO.File]::ReadAllBytes($Toml)
  if ($bytes -contains 0) { Fail 'the settings file has zeros in it' }
  [Cert]::Doing = 'checking: the file back to usual'
  # Every window of the test is on the desk, minimised or on a screen.
  Set-Content $Toml ('[look]' + (Rule-Text)); Start-Sleep -Milliseconds 1200
  if ((Tracking) -ne 0) { Fail 'the keyboard still follows the mouse' }
  $s = State
  foreach ($x in @($procs)) {
    $x.P.Refresh(); if ($x.P.HasExited) { $procs.Remove($x); continue }
    Remove-Item "$($x.Flag).churn" -ErrorAction SilentlyContinue
    $h = [Cert]::FindWindowW([NullString]::Value, $x.Name)
    if ($h -eq $Z) { continue }
    if (-not [Cert]::IsWindowVisible($h) -or [Cert]::IsIconic($h)) { continue }
    if (@($s.seats | Where-Object { $_.Title -match "^$($x.Name)\b" }).Count) { continue }
    $w = [int[]]::new(4); [void][Cert]::GetWindowRect($h, $w)
    if (-not ($w[0] -lt $screen.Right -and $w[2] -gt $screen.Left -and $w[1] -lt $screen.Bottom -and $w[3] -gt $screen.Top)) { Fail "$($x.Name) is lost: at $($w -join ',') and not on the desk" }
  }
  # Panels of Windows are nobody's window.
  $panels = @($s.seats | Where-Object { $_.Title -in 'Task View', 'Task Switching', 'Start', 'Search', 'Notification Center', 'Quick settings', 'Program Manager', 'System tray overflow window.', 'Windows Input Experience', 'Widgets', 'Snap Assist' })
  if ($panels) { Fail "a panel of Windows on the desk: $(($panels | ForEach-Object { "$($_.Title) $($_.Kind)" }) -join ', ')" }
  $far = { $_.Shown -and $_.X -lt $screen.Right -and ($_.X + $_.W) -gt 0 -and ([Math]::Abs($_.X - $_.RX) -gt 3 -or [Math]::Abs($_.Y - $_.RY) -gt 3) -and $_.Title -match '^M\d' }
  $astray = @($s.seats | Where-Object $far)
  # A program that is busy takes its time to go where it is told.
  if ($astray) { Start-Sleep -Milliseconds 1500; $s = State; $astray = @($s.seats | Where-Object $far) }
  if ($astray) {
    Fail "not where it says: $($astray | ForEach-Object { "$($_.Title) want $($_.X),$($_.Y) real $($_.RX),$($_.RY)" })"
    $s.lines | Where-Object { $_ -match '^(known|monitor|open)' } | ForEach-Object { "    $_" }
    foreach ($x in $astray) { $h = [Cert]::FindWindowW([NullString]::Value, $x.Title); $w = [int[]]::new(4); [void][Cert]::GetWindowRect($h, $w); "    $($x.Title) rect $($w -join ',') zoomed $([Cert.X]::IsZoomed($h))" }
    foreach ($t in 1..4) { Start-Sleep 1; "    a second later: $(((State).seats | Where-Object Title -in $astray.Title | ForEach-Object { "$($_.Title) $($_.Kind) want $($_.X),$($_.Y) $($_.W)x$($_.H) real $($_.RX),$($_.RY) $($_.RW)x$($_.RH)" }) -join ' ; ')" }
  }
}

Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
foreach ($i in 1..3) { New-Program }; Start-Sleep 3
# A lock by chance would end the run.
New-Item -Force 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\System' | Out-Null; Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\System' DisableLockWorkstation 1
Start-Loom ('[look]' + (Rule-Text))
$script:names = @(Loomc list | ForEach-Object { ($_ -split ' ')[0] })
Start-Trace
[Cert]::Start()
[Stall]::Start()
$until = [DateTime]::Now.AddMinutes($Minutes)
$began = [DateTime]::Now
"seed $Seed, $Minutes minutes"
while ([DateTime]::Now -lt $until) {
  $what = Act
  $script:done++
  Stop-Trace
  Add-Content "$Out\acts.txt" ("{0:n1}s {1} {2}" -f ([DateTime]::Now - $began).TotalSeconds, $script:done, $what)
  $acts.Enqueue("$($script:done) $what"); if ($acts.Count -gt 40) { [void]$acts.Dequeue() }
  [Cert]::Doing = $what
  Start-Sleep -Milliseconds (10 + (Roll 90))
  if ($script:done % 10 -eq 0) { Alive }
  if ($script:done % $Every -eq 0) { Invariants }
  if ($script:bad -ge 12) { break }
}
Invariants
"$($script:done) acts with seed $Seed, $($script:bad) faults, $($script:asked) times quit by its own button"
[Cert]::Report("answers, seed $Seed")
[Cert]::Worst(30)
[Cert]::Stop()
Loom quit 2000
Stop-Trace
Say-Trace
if ((Tracking) -ne 0) { "FAIL: after quitting the keyboard still follows the mouse" }
$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
foreach ($x in $procs) { $h = [Cert]::FindWindowW([NullString]::Value, $x.Name); if ($h -ne $Z -and -not [Cert]::IsIconic($h)) { $w = [int[]]::new(4); [void][Cert]::GetWindowRect($h, $w); if (-not ($w[0] -lt $b.Right -and $w[2] -gt 0 -and $w[1] -lt $b.Bottom -and $w[3] -gt 0)) { "FAIL: after quitting $($x.Name) is out of sight at $($w -join ',')" } } }
Get-Content "$env:LOCALAPPDATA\loomwm\log*.txt", "$Out\err-*.txt" -ErrorAction SilentlyContinue | Where-Object { $_ -match 'SLOW|trap|panic|dropped|could not|cannot|exit code' } | Select-Object -Last 60
foreach ($x in $procs) { Stop-Process $x.P -ErrorAction SilentlyContinue }
