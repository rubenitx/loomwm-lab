# Speed of starting and of opening, old.exe (0.3.0) against new.exe on the same machine, one after the other.
# Starting: from the process to the first answer of its main loop, which begins with the islands drawn.
# Opening: from the command or the key to the moment the loop answers again, its first frame committed.
param([int]$Starts = 12, [int]$Times = 25, [switch]$PagesOnly)
. ./certify-lib.ps1
Add-Type -Namespace F -Name U -MemberDefinition '[DllImport("user32.dll")] public static extern int GetGuiResources(System.IntPtr p, int what);'
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2,C3,C4'
function Ctl { [Cert]::FindWindowW('loomwm', 'loomwm control') }
function Answer($h) { $r = $Z; [void][Cert]::SendMessageTimeoutW($h, 0, $Z, $Z, 0, 5000, [ref]$r) }
function Spin($ms) { $w = [Diagnostics.Stopwatch]::StartNew(); while ($w.Elapsed.TotalMilliseconds -lt $ms) {} }
# A posted message waits behind a sent one: a moment for the loop to take it first.
function Timed([scriptblock]$send) { $h = Ctl; $w = [Diagnostics.Stopwatch]::StartNew(); & $send; Spin 4; Answer $h; $w.Elapsed.TotalMilliseconds }
$names = @{}
function Do-It([string]$c) { [void][Cert]::PostMessageW((Ctl), 0x8002, [IntPtr]$script:index[$c], $Z) }
function Stats($a) { $s = @($a | Sort-Object); "median {0,6:0.0}  p90 {1,6:0.0}  max {2,6:0.0} ms" -f $s[[int]($s.Count / 2)], $s[[int]($s.Count * 0.9)], $s[-1] }
function One-Start($exe) {
  $w = [Diagnostics.Stopwatch]::StartNew()
  $p = Start-Process "$Bin\$exe\loomwm.exe" -ArgumentList '--log' -RedirectStandardError "$Out\err-$exe-$([DateTime]::Now.Ticks).txt" -WorkingDirectory "$Bin\$exe" -PassThru
  while ($w.Elapsed.TotalSeconds -lt 15) { $h = Ctl; if ($h -ne $Z) { break }; Start-Sleep -Milliseconds 1 }
  $made = $w.Elapsed.TotalMilliseconds
  Answer $h
  $ready = $w.Elapsed.TotalMilliseconds
  @{ made = $made; ready = $ready; p = $p }
}
function Quit($exe) { & "$Bin\$exe\loomc.exe" quit | Out-Null; foreach ($i in 1..80) { if (-not (Get-Process loomwm -ErrorAction SilentlyContinue)) { break }; Start-Sleep -Milliseconds 100 }; Start-Sleep -Milliseconds 500 }
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null
Set-Content $Toml '[look]'
# The first of all pays for what Windows reads once: not counted.
foreach ($exe in 'old', 'new') { $s = One-Start $exe; Start-Sleep 5; Quit $exe }
$r = @{}
if (-not $PagesOnly) {
foreach ($i in 1..$Starts) {
  foreach ($exe in $(if ($i % 2) { 'old', 'new' } else { 'new', 'old' })) {
    $s = One-Start $exe; Start-Sleep 5; $s.p.Refresh()
    $r["$exe ready"] += , $s.ready; $r["$exe window"] += , $s.made
    $r["$exe cpu"] += , $s.p.TotalProcessorTime.TotalMilliseconds
    $r["$exe MB"] += , ($s.p.PrivateMemorySize64 / 1MB); $r["$exe handles"] += , $s.p.HandleCount
    $r["$exe gdi"] += , [F.U]::GetGuiResources($s.p.Handle, 0); $r["$exe user"] += , [F.U]::GetGuiResources($s.p.Handle, 1)
    Quit $exe
  }
}
foreach ($k in 'window', 'ready', 'cpu', 'MB', 'handles', 'gdi', 'user') { foreach ($exe in 'old', 'new') { "start $k $exe : $(Stats $r["$exe $k"])" } }
}
foreach ($round in 1, 2) {
  foreach ($exe in 'old', 'new') {
    $script:index = @{}; $n = 0; foreach ($l in & "$Bin\$exe\loomc.exe" list) { $script:index[($l -split ' ')[0]] = $n; $n++ }
    $s = One-Start $exe; Start-Sleep 6
    $t = @{}
    if (-not $PagesOnly) {
    # The first of each by itself: nothing is warm yet.
    foreach ($what in 'search', 'clock', 'settings', 'overview') {
      $t["$what first"] += , (Timed { Do-It $what }); Start-Sleep -Milliseconds 900; Tap 0x1B; Start-Sleep -Milliseconds 900
    }
    foreach ($i in 1..$Times) {
      foreach ($what in 'search', 'clock', 'settings', 'overview') {
        $t[$what] += , (Timed { Do-It $what }); Start-Sleep -Milliseconds 550
        if ($what -eq 'search') { foreach ($vk in 0x4E, 0x4F, 0x54) { $t['search letter'] += , (Timed { Down $vk; Up $vk }); Start-Sleep -Milliseconds 120 }; Start-Sleep -Milliseconds 300; Shot "search-$exe" }
        Tap 0x1B; Start-Sleep -Milliseconds 550
      }
    }
    }
    # Every page, by Tab and Enter: the first thing Tab reaches is the cross, then the tabs in their order.
    foreach ($i in 1..6) {
      $tabs = if ($exe -eq 'old') { 7 } else { 9 }
      foreach ($page in 1..$tabs) {
        Do-It 'settings'; Start-Sleep -Milliseconds 900
        foreach ($k in 0..$page) { Tap 0x09 25 }
        Start-Sleep -Milliseconds 300
        $t["page $page"] += , (Timed { Down 0x0D; Up 0x0D }); Start-Sleep -Milliseconds 700
        if ($i -eq 1 -and $round -eq 1) { Shot "page-$exe-$page" }
        Tap 0x1B; Start-Sleep -Milliseconds 600
      }
    }
    foreach ($k in $t.Keys | Sort-Object) { "open $round $exe $k : $(Stats $t[$k])" }
    Quit $exe
  }
}
Get-Content "$Out\err-new-*.txt" | Where-Object { $_ -match "SLOW|PART" } | Group-Object { $_ -replace "\d+ ms", "" } | Sort-Object Count -Descending | Select-Object -First 30 | ForEach-Object { "$($_.Count) x $($_.Group[0])" }
Stop-Process $forms
