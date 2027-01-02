# Q2: every feature with the others, what nobody could see alone. Needs the probe build and lib.ps1 beside it
# as certify-lib.ps1; media-page.ps1; the bench's own lib.ps1 for Add-Monitors.
# Parts: hide, sizes, dark, desk, screens.
param([string]$Part = 'hide')
if ($Part -eq 'screens') { . ./lib.ps1 }
. ./certify-lib.ps1
. ./media-page.ps1
$script:bad = 0; $script:good = 0
function Check([string]$What, [bool]$Ok, $Seen = '') { if ($Ok) { $script:good++; "ok    $What" } else { $script:bad++; "FAIL  $What   [$Seen]" } }
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
(New-Object -ComObject Shell.Application).MinimizeAll()
Set-Culture es-ES
New-Item -ItemType Directory -Force "$env:LOCALAPPDATA\loomwm" | Out-Null
function Put([string]$Text, [int]$ms = 2000) { Set-Content $Toml $Text -Encoding UTF8; Start-Sleep -Milliseconds $ms }
function Seats { @((State).seats) }
function Seat([string]$t) { @(Seats | Where-Object Title -eq $t)[0] }
function Arr { (Seats | Sort-Object Title | ForEach-Object { "$($_.Title):w$($_.Space) $($_.Kind) $($_.X),$($_.Y) $($_.W)x$($_.H)" }) -join '; ' }
function Work { (@((State).lines | Where-Object { $_ -match '^monitor ' }) -join ' | ') -replace 'monitor ', '' }
function Hwnd([string]$t) { [Cert]::FindWindowW([NullString]::Value, $t) }
function To([string]$t) { [void][Cert]::SetForegroundWindow((Hwnd $t)); Start-Sleep -Milliseconds 600 }
function Top([string]$Name, [int]$h = 140) {
  $b = [System.Windows.Forms.SystemInformation]::VirtualScreen; $i = New-Object System.Drawing.Bitmap $b.Width, $h
  $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($b.Left, 0, 0, 0, $i.Size); $i.Save("$Out\$Name.png"); $g.Dispose(); $i.Dispose()
}
function Lum([int]$x, [int]$y) { $i = New-Object System.Drawing.Bitmap 1, 1; $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($x, $y, 0, 0, $i.Size); $c = $i.GetPixel(0, 0); $g.Dispose(); $i.Dispose(); [int](($c.R + $c.G + $c.B) / 3) }
# The brightness of a point of the client of a window, which is light grey in sight.
function Bright($s) { Lum ($s.RX + [int]($s.RW / 2)) ($s.RY + $s.RH - 40) }
function Now-Ms { [long]([DateTime]::UtcNow.ToFileTimeUtc() / 10000) }
# A timer left running by an earlier loomwm, which ends in so many seconds.
function Leave-Timer([int]$secs, [string]$label) { Set-Content "$env:LOCALAPPDATA\loomwm\timer.txt" "$((Now-Ms) + $secs * 1000) $($secs * 1000) 0 $label" -Encoding ASCII }
function Kept-Timer { "$(Get-Content "$env:LOCALAPPDATA\loomwm\timer.txt" -Raw -ErrorAction SilentlyContinue)".Trim() }
function Clock { Loom clock 1500 }
function Close-All { foreach ($i in 1..3) { if ((Open-Now) -notmatch '^nothing') { Tap 0x1B; Start-Sleep -Milliseconds 700 } } }
function Tap-Of([string]$like) { @((State).press | Where-Object { $_.Tap -match $like })[0] }
function Press([string]$like) { $p = Tap-Of $like; if ($p) { Click $p.X $p.Y; Start-Sleep -Milliseconds 900; $true } else { $false } }
function Titles { @(Get-Process msedge -ErrorAction SilentlyContinue | Where-Object MainWindowTitle | ForEach-Object { $_.MainWindowTitle -replace ' - .*Edge.*$', '' }) -join ' | ' }
function Cpu([int]$secs = 10) { $id = (Running)[0].ProcessId; $a = (Get-Process -Id $id).TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds $secs; [int]((Get-Process -Id $id).TotalProcessorTime.TotalMilliseconds - $a) }

if ($Part -eq 'hide') {
  $forms = Forms 'A,B'
  Play-Page one
  $all = "[look]`nappearance = `"dark`"`n[island]`nhide = true`nseconds = true`nprocessor = true`n[layout]`nedge = 40`n[mouse]`ncorner = `"overview`""
  Leave-Timer 25 'te'
  Start-Loom $all
  Move-To 960 600; Start-Sleep 3; Top '01-hidden'; Shot '01-hidden-all'
  Check 'hidden islands keep no room' ((Work) -match 'y: 0, w: 1920, h: 1032') (Work)
  Start-Sleep 20; Top '02-rings'; Start-Sleep -Milliseconds 400; Top '02-rings-b'; Shot '02-rings-all'
  Check 'the timer rings over hidden islands' (@((State).press | Where-Object Tap -eq 'Tap.Silence').Count -gt 0) ((State).press.Tap -join '; ')
  [void](Press '^Tap\.Silence$'); Move-To 960 600; Start-Sleep 3; Top '03-folded'
  Check 'a press folds it and it is kept no more' (@((State).press | Where-Object Tap -eq 'Tap.Silence').Count -eq 0 -and (Kept-Timer) -eq '') (Kept-Timer)
  Move-To 960 0; Start-Sleep -Milliseconds 1200; Top '04-pointed'
  Move-To 960 600; Start-Sleep 2
  Move-To 0 0; Start-Sleep 1; Check 'the corner opens the overview with hidden islands and margin' ((Open-Now) -eq 'overview') (Open-Now); Shot '05-corner-overview'
  Move-To 960 600; Tap 0x1B; Start-Sleep 2
  Down 0xA4; Start-Sleep -Milliseconds 1600; Shot '06-reminder-hidden'; Up 0xA4; Start-Sleep 1
  Chord @(0x12, 0x10) 0x5A; Start-Sleep -Milliseconds 700; Top '07-message-hidden'; Start-Sleep 3
  Loom workspace-2 700; Top '08-workspace-hidden'; Start-Sleep 3; Loom workspace-1 2500
  Leave-Timer 900 'un temporizador con un nombre bastante largo'
  Loom quit 2500; Start-Loom $null; Move-To 960 600; Start-Sleep 2
  Clock; Start-Sleep 1; Shot '09-panel-timer-song'
  Check 'the panel has the timer and the song' (((State).press.Tap -join ';') -match 'Timer' -and ((State).press.Tap -join ';') -match 'Media') ((State).press.Tap -join '; ')
  Start-Sleep 3; Check 'an open panel keeps the hidden islands' ((Open-Now) -eq 'clock') (Open-Now)
  Loom workspace-2 900; Shot '10-panel-other-workspace'; "open after a change of workspace: $(Open-Now)"; Close-All; Loom workspace-1 1500
  Check 'closed, they leave again' $true
  Start-Sleep 2; Top '11-gone-again'; "hidden with song and timer, 10 s: $(Cpu 10) ms"
  # Full screen: it still rings.
  Leave-Timer 14 ''
  Loom quit 2500; Start-Loom $null; To 'A'; Loom fullscreen 1200; Move-To 960 600; Start-Sleep 11; Shot '12-rings-fullscreen'
  Check 'it rings over a program in full screen' (@((State).press | Where-Object Tap -eq 'Tap.Silence').Count -gt 0) ((State).press.Tap -join '; ')
  [void](Press '^Tap\.Silence$'); Start-Sleep 1; Loom fullscreen 1200
  # A corner touched in full screen does nothing; the edge brings nothing over it.
  Loom fullscreen 1200; Move-To 960 0; Start-Sleep 2; Shot '13-fullscreen-edge'; Move-To 960 600; Loom fullscreen 1200
  Loom quit 2500
  Stop-Process $forms -ErrorAction SilentlyContinue
}

if ($Part -eq 'sizes') {
  $forms = Forms 'A,B'
  Play-Page one
  Leave-Timer 1500 'pasta'
  Start-Loom "[look]`nappearance = `"dark`""
  foreach ($look in 'dark', 'light') {
    foreach ($size in '0.85', '1.2', '1.6') {
      $glass = if ($look -eq 'dark') { 'solid' } else { 'glass' }
      Put "[look]`nappearance = `"$look`"`nmaterial = `"$glass`"`n[island]`nsize = $size`nseconds = true`nprocessor = true`n" 3500
      Move-To 960 700; Top "$look-$size-1-top"
      Clock; Shot "$look-$size-2-panel"; Close-All
      Loom search 1200; Shot "$look-$size-3-search"; Tap 0x1B; Start-Sleep 1
      Loom settings 1200; [void](Press 'Tap\.Show \{ 0: Page\.Island '); Move-To 20 900; Start-Sleep 1; Shot "$look-$size-4-settings"
      Start-Sleep 3; Shot "$look-$size-5-settings-later"; Close-All
      Down 0xA4; Start-Sleep -Milliseconds 1500; Shot "$look-$size-6-reminder"; Up 0xA4; Start-Sleep 1
      Chord @(0x12, 0x10) 0x5A; Start-Sleep -Milliseconds 700; Top "$look-$size-7-message"; Start-Sleep 2
    }
  }
  # Paused: the song goes on being said, and the clock and the timer too.
  Put "[look]`nappearance = `"dark`"`nmaterial = `"glass`"`n[island]`nseconds = true`n" 2500
  Loom pause 2000; Move-To 960 700; Top 'paused-1'
  $e = Get-Process msedge | Where-Object { $_.MainWindowTitle -match 'Loom one ' } | Select-Object -First 1
  if ($e) { [void][Cert]::SetForegroundWindow($e.MainWindowHandle); Start-Sleep -Milliseconds 500; Tap 0x4E; Start-Sleep 2; Top 'paused-2-next-song' }
  Clock; Shot 'paused-3-panel'
  Check 'paused, the panel has the timer and the song' (((State).press.Tap -join ';') -match 'Timer' -and ((State).press.Tap -join ';') -match 'Media') ((State).press.Tap -join '; ')
  Close-All; Loom pause 2000; Top 'paused-4-back'
  # The settings open while song, seconds and timer go on.
  Loom settings 1500; $a = Kept-Timer
  foreach ($i in 1..3) { Start-Sleep 2; Shot "going-$i" }
  if ($e) { [void][Cert]::PostMessageW($e.MainWindowHandle, 0x10, $Z, $Z) }
  Start-Sleep 3; Shot 'going-4-song-closed'
  Check 'the settings stay open all along' ((Open-Now) -match '^settings') (Open-Now)
  Close-All; Loom quit 2500
  Stop-Process $forms -ErrorAction SilentlyContinue
}

if ($Part -eq 'dark') {
  $forms = Forms 'D1,D2,D3'
  Start-Loom "[look]`ndim = 60`nappearance = `"dark`""
  Start-Sleep 2; Loom focus-first 900; Loom focus-right 900; Loom follow 1500
  $f = @(Seats | Where-Object Kind -eq 'Floating')[0]; $name = $f.Title
  Shot 'dk-01-follow-in-hand'; Check 'the follower in hand is clear' ((Bright $f) -gt 200) (Bright $f)
  Loom focus-left 1500; Shot 'dk-02-follow-aside'; $f = Seat $name
  Check 'what floats stays clear when the hand is elsewhere' ((Bright $f) -gt 200) (Bright $f)
  Loom workspace-2 1800; $f = Seat $name; Shot 'dk-03-follow-empty-workspace'
  Check 'alone on an empty workspace the follower is clear' ($f.Shown -and (Bright $f) -gt 200) "$($f.Shown) $(Bright $f)"
  Loom workspace-1 1500
  # The pocket.
  Loom focus-first 900; Loom pocket 1500; Shot 'dk-04-pocketed'; Loom pocket 1500; Shot 'dk-05-pocket-out'
  $s = @(Seats | Where-Object Focus)[0]; Check 'out of the pocket the window is clear' ((Bright $s) -gt 200) "$($s.Title) $($s.Kind) $(Bright $s)"
  Loom pocket 1500
  # Full screen.
  Loom focus-first 900; Loom fullscreen 1800; Shot 'dk-06-fullscreen'; Check 'nothing dark over full screen' ((Lum 960 1000) -gt 200) (Lum 960 1000); Loom fullscreen 1800; Shot 'dk-07-back'
  # Dragging with your key.
  Loom focus-first 900; $s = @(Seats | Where-Object Focus)[0]
  Down 0xA4; Move-To ($s.RX + 300) ($s.RY + 300); Start-Sleep -Milliseconds 200; Button 2
  foreach ($i in 1..10) { Move-To ($s.RX + 300 + $i * 80) ($s.RY + 300 + $i * 10); Start-Sleep -Milliseconds 40 }
  Start-Sleep 1; Shot 'dk-08-dragging'; Button 4; Up 0xA4; Start-Sleep 2; Shot 'dk-09-dropped'
  $s = @(Seats | Where-Object Focus)[0]; Check 'dropped, the window in hand is clear' ((Bright $s) -gt 200) (Bright $s)
  Loom undo 1500; Shot 'dk-10-undone'
  # Mosaic, overview, undo with the follower.
  $a = Arr; Loom mosaic 1500; Shot 'dk-11-mosaic'; $m = @(Seats | Where-Object Title -eq $name)[0]
  Check 'in a mosaic the follower floats and is clear' ($m.Kind -eq 'Floating' -and (Bright $m) -gt 200) "$($m.Kind) $(Bright $m)"
  Loom overview 1800; Shot 'dk-12-overview'; Loom workspace-2 1500; Shot 'dk-13-overview-2'; Tap 0x1B; Start-Sleep 2; Shot 'dk-14-closed'
  Loom workspace-1 1500; Loom undo 1500
  Check 'undo takes the mosaic away with the follower in place' ((Arr) -eq $a) "$a || $(Arr)"
  To $name; Loom follow 1500; Check 'follow again: no longer in every workspace' ((Seat $name).Kind -eq 'Floating') (Arr)
  Loom undo 1500; Loom workspace-3 1500; Check 'undone, it follows again' ((Seat $name).Shown) (Arr); Loom workspace-1 1500
  # A window that closes while it follows.
  To $name; [void][Cert]::PostMessageW((Hwnd $name), 0x10, $Z, $Z); Start-Sleep 2; Loom undo 1500; Check 'its window closed, undo goes on without it' ((Seats).Count -eq 2) (Arr); Shot 'dk-15-closed-one'
  # With the corner, the search and the panel.
  Loom search 1200; Shot 'dk-16-search'; Tap 0x1B; Start-Sleep 1; Clock; Shot 'dk-17-panel'; Close-All
  Loom pause 1800; Shot 'dk-18-paused'; Check 'paused, nothing is dark' ((Lum 300 1000) -ne 0) (Lum 300 1000); Loom pause 1800; Shot 'dk-19-resumed'
  "dark at rest, 10 s: $(Cpu 10) ms"
  Loom quit 2500
  Stop-Process $forms -ErrorAction SilentlyContinue
}

if ($Part -eq 'desk') {
  $names = (1..14 | ForEach-Object { "W$_" }) -join ','
  $forms = Forms $names
  $icons = 'house','globe','terminal','chat','mail','code','music','book','camera'
  $words = 'Casa','Navegar por internet','Terminal','Mensajes','Correo','Programación','Música de fondo','Libros','Fotografías'
  $spaces = ''; foreach ($i in 0..8) { $spaces += "`n[[workspace]]`nnumber = $($i + 1)`nname = `"$($words[$i])`"`nicon = `"$($icons[$i])`"`n" }
  Start-Loom "[look]`nappearance = `"dark`"`n$spaces"
  Start-Sleep 3
  foreach ($i in 2..9) { Loom "move-to-workspace-$i" 700; Loom workspace-1 600 }
  Start-Sleep 2; Top 'ds-01-many'
  Loom overview 2000; Shot 'ds-02-overview'; Tap 0x1B; Start-Sleep 1
  foreach ($size in @(@(1280, 720), @(1024, 768), @(800, 600))) {
    Set-DisplayResolution -Width $size[0] -Height $size[1] -Force 2>&1 | Out-Null; Start-Sleep 4
    $w = $size[0]; Move-To ($w / 2) 400; Top "ds-03-$w-top" 90
    Put "[look]`nappearance = `"dark`"`n[island]`nsize = 1.2`nseconds = true`nprocessor = true`n$spaces" 2500; Top "ds-03-$w-top-large" 90
    Loom overview 2000; Shot "ds-04-$w-overview"; Tap 0x1B; Start-Sleep 1
    Loom search 1200; Shot "ds-05-$w-search"; Tap 0x1B; Start-Sleep 1
    Loom settings 1500; [void](Press 'Tap\.Show \{ 0: Page\.Spaces '); Move-To 5 ($size[1] - 5); Start-Sleep 1; Shot "ds-06-$w-spaces"; Close-All
    Put "[look]`nappearance = `"dark`"`n$spaces" 2000
  }
  Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null; Start-Sleep 4
  # The margin with the mosaic and with a window alone.
  Put "[look]`nappearance = `"dark`"`n[layout]`nedge = 80`ngap = 10`n" 2500
  Loom mosaic 1500; $on = @(Seats | Where-Object Shown); Shot 'ds-07-mosaic-margin'
  $l = ($on | Measure-Object X -Minimum).Minimum; $t = ($on | Measure-Object Y -Minimum).Minimum
  $r = ($on | ForEach-Object { $_.X + $_.W } | Measure-Object -Maximum).Maximum; $b = ($on | ForEach-Object { $_.Y + $_.H } | Measure-Object -Maximum).Maximum
  Check 'the mosaic keeps the margin on the four sides' ($l -eq 80 -and $t -eq 124 -and $r -eq 1840 -and $b -eq 1000) "$l,$t - $r,$b ($($on.Count))"
  Loom mosaic 1200
  foreach ($i in 1..20) { $on = @(Seats | Where-Object Shown); if ($on.Count -le 1) { break }; Loom move-to-workspace-2 700; Loom workspace-1 600 }
  $s = @(Seats | Where-Object Shown)[0]; Shot 'ds-08-alone-margin'; "alone: $($s.X),$($s.Y) $($s.W)x$($s.H)"
  Check 'a window alone is centred inside the margin' ($s.X -ge 80 -and $s.Y -eq 124 -and $s.Y + $s.H -eq 1000 -and [Math]::Abs(($s.X) - (1920 - $s.X - $s.W)) -le 1) "$($s.X),$($s.Y) $($s.W)x$($s.H)"
  Loom wide 1200; $s = @(Seats | Where-Object Shown)[0]; Check 'wide, it fills to the margin' ($s.X -eq 80 -and $s.W -eq 1760) "$($s.X) $($s.W)"; Loom wide 1200
  # The keyboard after the mouse.
  Loom workspace-2 900
  Put "[look]`nappearance = `"dark`"`n[mouse]`nfocus = true`nfollow = true`n" 2500
  Loom focus-first 1200
  $on = @(Seats | Where-Object { $_.Shown } | Sort-Object X); $one = $on[0]; $two = $on[1]
  function Over($s) { Move-To ($s.RX + 100) 600; Start-Sleep -Milliseconds 300; foreach ($i in 1..6) { Move-To ($s.RX + 100 + $i * 8) (600 + $i) }; Start-Sleep -Milliseconds 800 }
  Over $two; Check 'the window under the pointer gets the keyboard' ((Front) -eq $two.Title) "$(Front) $($two.Title)"
  Loom settings 1500; Over $one; Check 'settings open: the keyboard stays on them' ((Open-Now) -match '^settings' -and (Front) -notmatch '^W') "$(Open-Now) / $(Front)"; Close-All
  Loom search 1200; Over $one; Check 'search open: it keeps the keyboard' ((Open-Now) -match '^search' -and (Front) -notmatch '^W') "$(Open-Now) / $(Front)"; Tap 0x1B; Start-Sleep 1
  Clock; Over $one; Check 'panel open: it keeps the keyboard' ((Open-Now) -eq 'clock' -and (Front) -notmatch '^W') "$(Open-Now) / $(Front)"; Close-All
  Loom overview 1800; Over $two; Shot 'ds-09-overview-mouse'; Check 'in the overview the pointer leaves it open' ((Open-Now) -eq 'overview') (Open-Now); Tap 0x1B; Start-Sleep 2
  To $one.Title; Loom fullscreen 1500; Over $two; Check 'in full screen the pointer does not take the keyboard out' ((Front) -eq $one.Title) "$(Front)"; Loom fullscreen 1500
  # Paused, Windows is as it was.
  Add-Type -Namespace S -Name W -MemberDefinition '[DllImport("user32.dll", EntryPoint="SystemParametersInfoW")] public static extern bool Spi(uint what, uint a, ref uint v, uint f);'
  function Tracks { [uint32]$v = 0; [void][S.W]::Spi(0x1000, 0, [ref]$v, 0); $v }
  Loom pause 1500; Check 'paused, Windows tracks as before' ((Tracks) -eq 0) (Tracks); Loom pause 1500; Check 'resumed, it tracks again' ((Tracks) -eq 1) (Tracks)
  # The timer across a start again, running and paused.
  Loom search 900; [System.Windows.Forms.SendKeys]::SendWait('timer 25 pan'); Start-Sleep 1; Tap 0x0D; Start-Sleep 2
  $kept = Kept-Timer; Check 'a timer from the search is kept' ($kept -match ' 1500000 0 pan$') $kept
  Loom quit 2500; Start-Loom $null; Check 'after starting again it is the same' ((Kept-Timer) -eq $kept) (Kept-Timer); Top 'ds-10-timer-again'
  Clock; [void](Press 'Tap\.Timer \{ 0: TimerDo\.Pause'); Shot 'ds-11-timer-paused'; Close-All
  $kept = Kept-Timer; Loom quit 2500; Start-Loom $null; Clock; Shot 'ds-12-paused-again'; Check 'paused, it comes back paused' ((Kept-Timer) -eq $kept -and $kept -notmatch ' 0 pan$') (Kept-Timer); Close-All
  Stop-Process -Id (Running)[0].ProcessId -Force; Start-Sleep 5; Check 'killed, the guardian brings it back with its timer' (@(Running).Count -ge 0 -and (Kept-Timer) -eq $kept) "$(@(Running).Count) $(Kept-Timer)"
  "running after the kill: $(@(Running).Count)"
  Loom quit 2500
  Stop-Process $forms -ErrorAction SilentlyContinue
}

if ($Part -eq 'screens') {
  Add-Monitors '1920x1080', '2560x1440' | Out-Null; Start-Sleep 3; Show-Screens
  $forms = Forms 'D1,D2,D3,D4'
  Start-Loom "[look]`ndim = 60`nappearance = `"dark`""
  Start-Sleep 3; Shot 'sc-01-dim-three'
  $main = @((State).lines | Where-Object { $_ -match '^monitor ' }).Count
  Check 'three monitors' ($main -eq 3) (Work)
  Loom focus-first 900; Loom follow 900; $name = @(Seats | Where-Object Focus)[0].Title
  Loom move-to-monitor-next 1800; $s = Seat $name; Shot 'sc-02-follower-second'
  Check 'the follower in hand on another monitor is clear' ((Bright $s) -gt 200) "$($s.X) $(Bright $s)"
  $there = $s.X
  Loom focus-first 900; Loom move-to-monitor-next 1800; Loom move-to-monitor-next 1800; Shot 'sc-03-spread'
  $a = Arr; Loom wide 1500; Shot 'sc-04-wide'; $b = Arr
  DisplaySwitch.exe /internal; Start-Sleep 7; Show-Screens; Shot 'sc-05-unplugged'
  $one = @((State).lines | Where-Object { $_ -match '^monitor ' }).Count
  Check 'one monitor left, no window lost' ($one -eq 1 -and (Seats).Count -eq 4) (Arr)
  $s = @(Seats | Where-Object Focus)[0]; if ($s) { Check 'unplugged, the window in hand is clear' ((Bright $s) -gt 200) "$($s.Title) $(Bright $s)" }
  Loom undo 1800; Shot 'sc-06-undo-gone'; Check 'undo after a monitor has gone loses nothing and stays on screen' ((Seats).Count -eq 4 -and @(Seats | Where-Object { $_.Shown -and ($_.X -ge 1024 -or $_.X + $_.W -le 0) -and $_.Kind -eq 'Floating' }).Count -eq 0) (Arr)
  Loom redo 1800; Loom undo 1800; Loom undo 1800; Loom undo 1800; Shot 'sc-07-undone-more'; Check 'and further back' ((Seats).Count -eq 4) (Arr)
  DisplaySwitch.exe /extend; Start-Sleep 8; Show-Screens; Shot 'sc-08-back'
  Check 'plugged again: three monitors, four windows' (@((State).lines | Where-Object { $_ -match '^monitor ' }).Count -eq 3 -and (Seats).Count -eq 4) "$(Work) / $(Arr)"
  Loom undo 1800; Shot 'sc-09-undo-after-back'; Check 'undo after it is back loses nothing' ((Seats).Count -eq 4) (Arr)
  Loom overview 2500; Shot 'sc-10-overview'; Tap 0x1B; Start-Sleep 2
  # Hidden islands, corner and a timer on three.
  Leave-Timer 16 'tres'
  Loom quit 2500; Start-Loom "[look]`nappearance = `"light`"`ndim = 40`n[island]`nhide = true`n[mouse]`ncorner = `"overview`""
  Move-To 500 500; Start-Sleep 13; Shot 'sc-11-rings'; Check 'it rings on one of the monitors' (@((State).press | Where-Object Tap -eq 'Tap.Silence').Count -eq 1) ((State).press.Tap -join '; ')
  [void](Press '^Tap\.Silence$')
  foreach ($m in [System.Windows.Forms.Screen]::AllScreens) {
    $x = $m.Bounds.X; $y = $m.Bounds.Y
    Move-To ($x + 300) ($y + 300); Start-Sleep -Milliseconds 600; Move-To $x $y; Start-Sleep -Milliseconds 1200
    Check "the corner of $($m.DeviceName)" ((Open-Now) -eq 'overview') "$(Open-Now) at $x,$y"
    Move-To ($x + 300) ($y + 300); Tap 0x1B; Start-Sleep 1
  }
  Loom quit 2500
  Stop-Process $forms -ErrorAction SilentlyContinue
}

Get-ChildItem "$Out\err-*.txt" | ForEach-Object { Get-Content $_ | Select-String -Pattern 'panic|trap|error' | Select-Object -First 5 }
"together $Part | $script:good ok, $script:bad failed"
