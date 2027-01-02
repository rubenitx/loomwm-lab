# Thousands of random acts, everything at once, with a seed to do them again. Invariants are looked at all
# along: it is alive, there is one of it, no window of the test is lost, after two Esc nothing of ours is
# open and the keyboard is on a window of the desk, the settings file can be read, no modifier is left
# pressed and nobody has the pointer. Needs lib.ps1 beside it as certify-lib.ps1.
param([int]$Seed = 1, [double]$Minutes = 5, [int]$Every = 40)
. ./certify-lib.ps1
Add-Type -Namespace Cert -Name X -MemberDefinition '[DllImport("user32.dll")] public static extern bool FlashWindow(System.IntPtr h, bool i); [DllImport("user32.dll")] public static extern bool IsZoomed(System.IntPtr h);'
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
function Random-Settings {
  if ((Roll 12) -eq 0) { return Pick @('[look', "gap = = 3", "[layout]`ngap = `"wide`"", '') }
  "[look]`nmotion = $(Pick @('0.0','0.7','1.0','1.6'))`nfocus = `"$(Pick @('thread','aura','off'))`"`nappearance = `"$(Pick @('auto','dark','light'))`"`n[layout]`ngap = $(Roll 41)`nsolo = $(Pick @('true','false'))`ncentering = `"$(Pick @('never','overflow','always'))`"`n[island]`ntitle = $(Pick @('true','false'))`n[taskbar]`nstyle = `"$(Pick @('default','default','hidden'))`"`n[input]`nnatural_scroll = $(Pick @('true','false'))`n$(Pick @('', 'remap = { capslock = "ctrl" }', 'double_tap = { ctrl = "search" }'))`n" + (Rule-Text)
}
$commands = @(Loomc list | Out-Null)
$chords = @(
  @(@(0x12), 0x25), @(@(0x12), 0x27), @(@(0x12), 0x26), @(@(0x12), 0x28), @(@(0x12, 0x10), 0x25), @(@(0x12, 0x10), 0x27), @(@(0x12, 0x10), 0x28), @(@(0x12), 0x24), @(@(0x12), 0x23),
  @(@(0x12), 0x22), @(@(0x12), 0x21), @(@(0x12), 0xBE), @(@(0x12), 0xBC), @(@(0x12), 0xBB), @(@(0x12, 0x10), 0x46), @(@(0x12, 0x10), 0x0D), @(@(0x12, 0x10), 0xBC), @(@(0x12, 0x10), 0x43),
  @(@(0x12, 0x10), 0x42), @(@(0x12, 0x10), 0x4D), @(@(0x12, 0x10), 0x20), @(@(0x12, 0x10), 0x53), @(@(0x12, 0x10), 0x4F), @(@(0x12), 0x20), @(@(0x12), 0x20), @(@(0x12), 0x31), @(@(0x12), 0x32), @(@(0x12), 0x33),
  @(@(0x12, 0x10), 0x31), @(@(0x12, 0x10), 0x32), @(@(0x12), 0xBF), @(@(0x12, 0x10), 0xBF), @(@(0x12, 0x10), 0x52), @(@(0x12), 0xC0), @(@(0x12), 0xDC))
$keys = @(0x1B, 0x1B, 0x1B, 0x0D, 0x09, 0x20, 0x25, 0x26, 0x27, 0x28, 0x08, 0x2E, 0x41, 0x42, 0x4D, 0x31, 0x70, 0x74, 0x10, 0x11, 0x12, 0x14, 0x21, 0x22)
function Where-To {
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  # The islands and what opens from them more often than chance would.
  switch (Roll 5) { 0 { @((Roll $b.Width), (8 + (Roll 36))) } 1 { @((420 + (Roll 1080)), (20 + (Roll 700))) } 2 { @((1750 + (Roll 160)), (20 + (Roll 500))) } default { @((Roll $b.Width), (Roll $b.Height)) } }
}
function Act {
  $k = Roll 100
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
Start-Loom ('[look]' + (Rule-Text))
$script:names = @(Loomc list | ForEach-Object { ($_ -split ' ')[0] })
[Cert]::Start()
$until = [DateTime]::Now.AddMinutes($Minutes)
$began = [DateTime]::Now
"seed $Seed, $Minutes minutes"
while ([DateTime]::Now -lt $until) {
  $what = Act
  $script:done++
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
$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
foreach ($x in $procs) { $h = [Cert]::FindWindowW([NullString]::Value, $x.Name); if ($h -ne $Z -and -not [Cert]::IsIconic($h)) { $w = [int[]]::new(4); [void][Cert]::GetWindowRect($h, $w); if (-not ($w[0] -lt $b.Right -and $w[2] -gt 0 -and $w[1] -lt $b.Bottom -and $w[3] -gt 0)) { "FAIL: after quitting $($x.Name) is out of sight at $($w -join ',')" } } }
Get-Content "$env:LOCALAPPDATA\loomwm\log*.txt", "$Out\err-*.txt" -ErrorAction SilentlyContinue | Where-Object { $_ -match 'SLOW|trap|panic|dropped|could not|cannot|exit code' } | Select-Object -Last 60
foreach ($x in $procs) { Stop-Process $x.P -ErrorAction SilentlyContinue }
