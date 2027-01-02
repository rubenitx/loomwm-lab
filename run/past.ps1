# N7: undo and redo of every change, the window that follows, the margin and the widths, the mouse, the corner
# and two taps, and their pages. It changes the monitors of the machine at the end: run it on the bench only.
. ./lib.ps1
. ./certify-lib.ps1
Add-Type -Namespace S -Name W -MemberDefinition '[DllImport("user32.dll", EntryPoint="SystemParametersInfoW")] public static extern bool Spi(uint what, uint a, ref uint v, uint f); [DllImport("user32.dll")] public static extern bool GetCursorPos(int[] p);'
$good = 0; $bad = 0
function Say([string]$what, [bool]$ok, $seen = '') { if ($ok) { $script:good++ } else { $script:bad++ }; "{0} | {1,-70} | {2}" -f $(if ($ok) { 'ok  ' } else { 'FAIL' }), $what, $seen }
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'A,B,C'; Start-Sleep 1
Start-Loom "[look]`nappearance = `"dark`""

function Seats { @((State).seats) }
function Seat([string]$t) { @(Seats | Where-Object Title -eq $t)[0] }
# Where everything is: by the model, and by where Windows has the windows that are in sight.
function Arr { (Seats | Sort-Object Title | ForEach-Object { "$($_.Title):w$($_.Space) $($_.Kind) $($_.X),$($_.Y) $($_.W)x$($_.H)" }) -join '; ' }
function Real { (Seats | Where-Object Shown | Sort-Object Title | ForEach-Object { "$($_.Title) $($_.RX),$($_.RY) $($_.RW)x$($_.RH)" }) -join '; ' }
function Hwnd([string]$t) { [Cert]::FindWindowW([NullString]::Value, $t) }
function To([string]$t) { [void][Cert]::SetForegroundWindow((Hwnd $t)); Start-Sleep -Milliseconds 500 }
function Cursor { $p = [int[]]::new(2); [void][S.W]::GetCursorPos($p); $p }
function Spi([uint32]$what) { [uint32]$v = 0; [void][S.W]::Spi($what, 0, [ref]$v, 0); $v }
function Tracking { "$(Spi 0x1000) $(Spi 0x100C) $(Spi 0x2002)" }

# ---------------------------------------------------------------- 1. the way back
foreach ($c in 'move-right', 'stack', 'wider', 'width-next', 'wide', 'fullscreen', 'even-out', 'mosaic', 'float', 'pocket', 'move-to-workspace-3') {
  Loom focus-first 700
  if ($c -eq 'even-out') { Loom wider 700 }
  $a = Arr; $r = Real
  Loom $c 900; $b = Arr
  Loom undo 1200; $a2 = Arr; $r2 = Real
  Loom redo 1200; $b2 = Arr
  Loom undo 1200
  Say "$c is undone, done again and undone" ($a -ne $b -and $a2 -eq $a -and $r2 -eq $r -and $b2 -eq $b) $(if ($a2 -ne $a) { "$a || $a2" } elseif ($r2 -ne $r) { "$r || $r2" })
}
# By hand: drop on the other side, and stretch a border.
Loom focus-first 900; $a = Arr; $s = Seat (Seats | Where-Object Focus).Title
Move-To ($s.RX + 200) ($s.RY + 12); Start-Sleep -Milliseconds 200; Button 2
foreach ($i in 1..12) { Move-To ($s.RX + 200 + $i * 120) ($s.RY + 12 + $i * 20) }; Start-Sleep -Milliseconds 300; Button 4; Start-Sleep 2
$b = Arr; Loom undo 1500
Say 'a drop with the mouse is undone' ($a -ne $b -and (Arr) -eq $a) "dropped: $($a -ne $b)"
Loom focus-first 900; $a = Arr; $s = Seat (Seats | Where-Object Focus).Title
Move-To ($s.RX + $s.RW - 1) ($s.RY + [int]($s.RH / 2)); Start-Sleep -Milliseconds 200; Button 2
foreach ($i in 1..10) { Move-To ($s.RX + $s.RW - 1 - $i * 25) ($s.RY + [int]($s.RH / 2)) }; Start-Sleep -Milliseconds 300; Button 4; Start-Sleep 2
$b = Arr; Loom undo 1500
Say 'a border stretched by hand is undone' ($a -ne $b -and (Arr) -eq $a) "stretched: $($a -ne $b)"
Loom focus-first 900; Loom move-right 900; $a = Arr; Chord @(0x12, 0x10) 0x5A; Start-Sleep 1; $b = Arr; Chord @(0x12, 0x10) 0x59; Start-Sleep 1
Say 'Alt Shift Z undoes and Alt Shift Y does again' ($a -ne $b -and (Arr) -eq $a)
# Twenty at random, then all the way back and all the way forth.
while ($true) { $before = Arr; Loom undo 300; if ((Arr) -eq $before) { break } }
Loom workspace-1 900; $start = Arr
$all = 'move-left','move-right','move-up','move-down','stack','unstack','wider','narrower','taller','shorter','wide','width-next','mosaic','float','pocket','follow','move-to-workspace-2','move-to-workspace-3','workspace-1','workspace-2','focus-left','focus-right','fullscreen','center','even-out'
$random = New-Object System.Random 7; $did = @()
foreach ($i in 1..20) { $c = $all[$random.Next($all.Count)]; $did += $c; Loom $c 500 }
Start-Sleep 1; $end = Arr; Shot 'random-end'
foreach ($i in 1..22) { Loom undo 350 }; Start-Sleep 1; $back = Arr
Say 'twenty at random and everything undone gives the start' (($back -replace ':w\d+ ', ': ') -eq ($start -replace ':w\d+ ', ': ') -or $back -eq $start) "$($did -join ' ') || $start || $back"
Shot 'random-undone'
Chord @(0x12, 0x10) 0x5A; Start-Sleep -Milliseconds 700; Shot 'nothing-to-undo'
foreach ($i in 1..22) { Loom redo 350 }; Start-Sleep 1
Say 'and everything done again gives the end' ((Arr) -eq $end) "$end || $(Arr)"
foreach ($i in 1..22) { Loom undo 300 }; Loom workspace-1 900
Say 'no window was lost' ((Seats).Count -eq 3) (Arr)

# ---------------------------------------------------------------- 3. the one that follows
Loom focus-last 700; $t = (Seats | Where-Object Focus).Title
Chord @(0x12, 0x10) 0x41; Start-Sleep 1; $s = Seat $t
Say 'Alt Shift A floats it, a third of the screen at the top right' ($s.Kind -eq 'Floating' -and $s.X + $s.W -gt 1880 -and $s.W -eq 640) "$($s.Kind) $($s.X),$($s.Y) $($s.W)x$($s.H)"
$at = "$($s.RX),$($s.RY) $($s.RW)x$($s.RH)"; Shot 'follow-1'
foreach ($n in 2, 3, 1, 2) {
  Loom "workspace-$n" 1300; $s = Seat $t
  Say "it is on workspace $n, where it was" ($s.Shown -and $s.Space -eq $n -and "$($s.RX),$($s.RY) $($s.RW)x$($s.RH)" -eq $at -and [Cert]::IsWindowVisible((Hwnd $t))) "w$($s.Space) $($s.RX),$($s.RY) $($s.RW)x$($s.RH)"
}
Shot 'follow-2'
# Frame by frame across a change of workspace: it does not move.
Loom workspace-1 1200; Loomc workspace-2 | Out-Null; Record-Region 1200 0 720 520 500 'follow-walk'
Loom quit 2500; Start-Loom $null; $s = Seat $t
Loom workspace-3 1300; $s = Seat $t
Say 'after starting again it still follows' ($s.Shown -and $s.Space -eq 3 -and $s.Kind -eq 'Floating') "w$($s.Space) $($s.Kind) shown=$($s.Shown)"
Shot 'follow-restarted'
To $t; Loom follow 900; Loom workspace-1 1300; $s = Seat $t
Say 'follow again leaves it where you are' (-not $s.Shown -and $s.Space -eq 3) "w$($s.Space) shown=$($s.Shown)"
Loom undo 1300; Loom workspace-2 1300; $s = Seat $t
Say 'and that is undone too' ($s.Shown -and $s.Space -eq 2) "w$($s.Space)"
To $t; Loom follow 900

# ---------------------------------------------------------------- 5 and 6. the mouse
Loom workspace-1 900
foreach ($n in 2, 3) { Loom "workspace-$n" 900; foreach ($s in (Seats | Where-Object { $_.Shown })) { To $s.Title; Loom move-to-workspace-1 900 }; Loom workspace-1 900 }
$was = Tracking
Set-Content $Toml "[look]`nappearance = `"dark`"`n`n[mouse]`nfocus = true`nfollow = true"; Start-Sleep 2
Say 'mouse.focus asks Windows to track, without raising, after 150 ms' ((Tracking) -eq '1 0 150') "before '$was' now '$(Tracking)'"
Loom focus-first 1200
$on = @(Seats | Where-Object { $_.Shown -and $_.Kind -eq 'Tiled' } | Sort-Object X)
$other = @($on | Where-Object { $_.X -gt $on[0].X -and $_.X -lt 1800 })[0]
$places = ($on | ForEach-Object { "$($_.Title) $($_.RX)" }) -join '; '
Move-To ($on[0].RX + 100) 600; Start-Sleep -Milliseconds 500
foreach ($i in 0..8) { Move-To ($other.RX + 20 + $i * 6) (600 + $i) }; Start-Sleep -Milliseconds 900
$now = ((Seats | Where-Object { $_.Shown -and $_.Kind -eq 'Tiled' } | Sort-Object X) | ForEach-Object { "$($_.Title) $($_.RX)" }) -join '; '
Say 'the window under the pointer gets the keyboard and the strip stays' ((Front) -eq $other.Title -and (Seats | Where-Object Focus).Title -eq $other.Title -and $now -eq $places) "front $(Front) | $places | $now"
Loom search 800; Say 'while an island is open nothing is tracked' ((Spi 0x1000) -eq 0) (Tracking); Tap 0x1B; Start-Sleep 1
Say 'and again when it closes' ((Spi 0x1000) -eq 1) (Tracking)
Loom focus-first 900; Move-To 5 900; Start-Sleep -Milliseconds 500
Chord @(0x12) 0x27; Start-Sleep 1; $s = @(Seats | Where-Object Focus)[0]; $p = Cursor
Say 'a shortcut takes the pointer to the middle of the window' ([Math]::Abs($p[0] - ($s.X + $s.W / 2)) -lt 3 -and [Math]::Abs($p[1] - ($s.Y + $s.H / 2)) -lt 3) "pointer $($p -join ',') window $($s.Title) $($s.X),$($s.Y) $($s.W)x$($s.H)"
Move-To ($s.X + 40) ($s.Y + 60); Start-Sleep -Milliseconds 400; Loom focus-first 900; Move-To 5 900
$s = @(Seats | Where-Object Focus)[0]; Move-To ($s.X + 40) ($s.Y + 60); Start-Sleep -Milliseconds 400; Loom focus-right 900; Chord @(0x12) 0x25; Start-Sleep 1; $p = Cursor
"pointer after going back with the keys: $($p -join ',')"
Stop-Process -Id (Running).ProcessId -Force; Start-Sleep 3
Say 'killed, the guardian gives the tracking back' ((Tracking) -eq $was) "before '$was' now '$(Tracking)'"
Start-Loom $null; Say 'starting again tracks again' ((Spi 0x1000) -eq 1) (Tracking)
Loom quit 2500; Say 'leaving gives it back' ((Tracking) -eq $was) "now '$(Tracking)'"

# ---------------------------------------------------------------- 7. the corner
Start-Loom "[look]`nappearance = `"dark`"`n`n[mouse]`ncorner = `"overview`""
Move-To 600 600; Move-To 0 0; Start-Sleep 1; Say 'touching the corner opens the overview' ((Open-Now) -eq 'overview') (Open-Now); Shot 'corner-overview'
Move-To 1 1; Move-To 0 0; Start-Sleep 1; Say 'staying there does nothing more' ((Open-Now) -eq 'overview') (Open-Now)
Move-To 500 500; Start-Sleep -Milliseconds 500; Move-To 0 0; Start-Sleep 1; Say 'touching it again closes it' ((Open-Now) -eq 'nothing') (Open-Now)
Move-To 500 500; Start-Sleep -Milliseconds 500; Move-To 0 0; Start-Sleep 1; Say 'and a third time opens it' ((Open-Now) -eq 'overview') (Open-Now)
Move-To 500 500; Tap 0x1B; Start-Sleep 1
To A; Loom fullscreen 1200; Move-To 0 0; Start-Sleep 1; Say 'not over a program in full screen' ((Open-Now) -eq 'nothing') (Open-Now); Move-To 500 500; Loom fullscreen 1200
Set-Content $Toml "[look]`nappearance = `"dark`"`n`n[mouse]`ncorner = `"search`""; Start-Sleep 2; Move-To 0 0; Start-Sleep 1; Say 'the corner does what the file says now' ((Open-Now) -eq 'search') (Open-Now); Tap 0x1B; Move-To 500 500; Start-Sleep 1

# ---------------------------------------------------------------- two taps
Set-Content $Toml "[look]`nappearance = `"dark`"`n`n[input.double_tap]`nctrl = `"search`"`nshift = `"overview`"`nalt = `"workspace-back`""; Start-Sleep 2
Tap 0xA2 40; Start-Sleep -Milliseconds 60; Tap 0xA2 40; Start-Sleep 1; Say 'Ctrl twice searches' ((Open-Now) -eq 'search') (Open-Now); Tap 0x1B; Start-Sleep 1
Tap 0xA0 40; Start-Sleep -Milliseconds 60; Tap 0xA0 40; Start-Sleep 1; Say 'Shift twice is the overview' ((Open-Now) -eq 'overview') (Open-Now); Tap 0x1B; Start-Sleep 1
Loom workspace-1 600; Loom workspace-2 900; Tap 0xA4 40; Start-Sleep -Milliseconds 60; Tap 0xA4 40; Start-Sleep 1
Say 'Alt twice is the last workspace' (@(Seats | Where-Object { $_.Shown -and $_.Space -eq 1 }).Count -gt 0) (Arr)
Loom workspace-1 900

# ---------------------------------------------------------------- 4 and 8. margin, widths and pages
Set-Content $Toml "[look]`nappearance = `"dark`"`n`n[layout]`ngap = 10`nedge = 60"; Start-Sleep 2; Loom focus-first 1500
$on = @(Seats | Where-Object { $_.Shown -and $_.Kind -eq 'Tiled' } | Sort-Object X)
Say 'the margin at the edges is its own' ($on[0].X -eq 60 -and $on[0].Y -eq 44 + 60 -and $on[1].X -eq $on[0].X + $on[0].W + 10) (Arr)
Shot 'margin-60'
Set-Content $Toml "[look]`nappearance = `"dark`""; Start-Sleep 2
function Press([string]$match) { $p = @((State).press | Where-Object Tap -match $match)[0]; if (-not $p) { "nothing to press: $match"; return }; Click $p.X $p.Y; Start-Sleep -Milliseconds 900 }
function Page([string]$page) { Press "Show \{ 0: Page\.$page "; Move-To 20 900; Start-Sleep -Milliseconds 900 }
Loom settings 1500; Page 'Strip'; Shot 'page-strip'
Press 'layout\.widths.*\[0\.25'; Start-Sleep 1
Say 'a chip puts a width in' ((Get-Content $Toml -Raw) -match 'widths = \[0\.25,') (Get-Content $Toml -Raw)
$e = @((State).press | Where-Object Tap -match 'what: Slider\.Edge')[0]
if ($e) { Click ($e.X + 20) $e.Y; Start-Sleep 1 }
Say 'the margin has its slider' ((Get-Content $Toml -Raw) -match 'edge = \d') ((Get-Content $Toml -Raw) -replace "\s+", ' ')
Shot 'page-strip-changed'
Page 'Keyboard'; Shot 'page-keyboard'
Move-To 960 500; foreach ($i in 1..14) { Wheel -120 }; Start-Sleep 1; Shot 'page-keyboard-end'
Press 'TapTwice \{ mods: 4, does: Option\.Some \{ value: Command\.SpaceBack'; Start-Sleep 1
Say 'Shift twice written from its page' ((Get-Content $Toml -Raw) -match 'shift.{0,3}= "workspace-back"') ((Get-Content $Toml -Raw) -replace "\s+", ' ')
Shot 'page-keyboard-taps'
Move-To 960 500; foreach ($i in 1..3) { Wheel 120 }; Start-Sleep 1; Shot 'page-keyboard-mouse'
Tap 0x1B; Start-Sleep 1
Loom quit 2000
foreach ($x in @(@('es-ES', 'light', 1280, 720), @('es-ES', 'dark', 1024, 768))) {
  Set-Culture $x[0]; Set-DisplayResolution -Width $x[2] -Height $x[3] -Force 2>&1 | Out-Null; Start-Sleep 2
  Start-Loom "[look]`nappearance = `"$($x[1])`""; Loom settings 1500
  Page 'Strip'; Shot "small-$($x[2])-strip"; Page 'Keyboard'; Shot "small-$($x[2])-keyboard"
  Move-To ([int]($x[2] / 2)) 400; foreach ($i in 1..20) { Wheel -120 }; Start-Sleep 1; Shot "small-$($x[2])-keyboard-end"
  Tap 0x1B; Loom quit 2000
}

# ---------------------------------------------------------------- 3. across monitors
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Add-Monitors '1920x1080' -Count 1 | Out-Null; Start-Sleep 3; Show-Screens
Start-Loom "[look]`nappearance = `"dark`""
Loom workspace-1 900; $t = (Seats | Where-Object Focus).Title; Loom follow 900; Loom move-to-monitor-next 1500
$s = Seat $t; $there = $s.X
Say 'carried to the other monitor it is there' ($s.Shown -and ($s.X -ge 1920 -or $s.X -lt 0) -and $s.Kind -eq 'Floating') "$($s.X),$($s.Y) w$($s.Space)"
Loom workspace-5 1300; $s = Seat $t
Say 'and follows the workspaces of that one' ($s.Shown -and $s.Space -eq 5 -and $s.X -eq $there) "$($s.X) w$($s.Space)"
Shot 'two-monitors'
DisplaySwitch.exe /internal; Start-Sleep 6; Show-Screens; $s = Seat $t
Say 'its monitor gone, it is on the one left' ($s.Shown -and $s.X -ge 0 -and $s.X -lt 1920) "$($s.X) w$($s.Space)"
Loom workspace-3 1300; $s = Seat $t; Say 'and follows there' ($s.Shown -and $s.Space -eq 3) "w$($s.Space)"
DisplaySwitch.exe /extend; Start-Sleep 6; Show-Screens; $s = Seat $t
Say 'plugged again, it goes back' ($s.Shown -and ($s.X -ge 1920 -or $s.X -lt 0)) "$($s.X) w$($s.Space)"
Shot 'two-monitors-back'
Loom quit 2000
Stop-Process $forms -ErrorAction SilentlyContinue
"past | $good ok, $bad failed"
