# Tabs: windows that share one place. By key, by the island, by Alt Tab; closing, dropping in, quitting and coming back.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$fail = 0; $good = 0
function Check([string]$what, [bool]$ok) { if ($ok) { $script:good++; "ok   $what" } else { $script:fail++; "FAIL $what"; Shot ("fail-" + ($what -replace '\W+', '-')); (State).lines | Where-Object { $_ -match ' w\d ' } | ForEach-Object { "       $_" } } }
function Win-Of($t) { [Cert]::FindWindowW([NullString]::Value, $t) }
function On-Screen($t) { $r = [int[]]::new(4); [void][Cert]::GetWindowRect((Win-Of $t), $r); $r[0] -gt -100 -and $r[0] -lt 1900 -and $r[1] -gt -100 -and $r[1] -lt 1000 -and [Cert]::IsWindowVisible((Win-Of $t)) }
function Seen { (@('T1', 'T2', 'T3', 'T4', 'T5') | Where-Object { (Win-Of $_) -ne $Z -and (On-Screen $_) }) -join ' ' }
function Rect-Of($t) { @((State).seats | Where-Object Title -eq $t | ForEach-Object { "$($_.X),$($_.Y) $($_.W)x$($_.H)" })[0] }
function Icon([string]$title) { $id = [int64](Win-Of $title); @((State).press | Where-Object { $_.Tap -match "Window \{ 0: $id \}" })[0] }
function Away { Move-To 960 980; Start-Sleep -Milliseconds 500 }
function Frames([string]$name, $x, $y, $w, $h, $n) {
  $all = @(); $c = [Diagnostics.Stopwatch]::StartNew(); $at = @()
  foreach ($i in 1..$n) { $b = New-Object System.Drawing.Bitmap $w, $h; $g = [System.Drawing.Graphics]::FromImage($b); $g.CopyFromScreen($x, $y, 0, 0, $b.Size); $g.Dispose(); $all += $b; $at += $c.ElapsedMilliseconds; Start-Sleep -Milliseconds 12 }
  $k = 4; $s = New-Object System.Drawing.Bitmap ([int]($w * $k / 4)), ([int]($h / 4 * [math]::Ceiling($n / $k))); $g = [System.Drawing.Graphics]::FromImage($s)
  for ($i = 0; $i -lt $n; $i++) { $g.DrawImage($all[$i], [int](($i % $k) * $w / 4), [int]([math]::Floor($i / $k) * $h / 4), [int]($w / 4), [int]($h / 4)); $all[$i].Dispose() }
  $g.Dispose(); $s.Save("$Out\$name.png"); $s.Dispose(); "$name at $($at -join ' ')"
}
# Each with a colour of its own, so that one is told from another in a picture.
Set-Content "$env:TEMP\hued.ps1" @'
param($Title, $Color) Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$f = New-Object System.Windows.Forms.Form; $f.Text = $Title; $f.Size = New-Object System.Drawing.Size 700, 500; $f.BackColor = [System.Drawing.ColorTranslator]::FromHtml($Color)
$l = New-Object System.Windows.Forms.Label; $l.Text = $Title; $l.Font = New-Object System.Drawing.Font 'Segoe UI', 60; $l.AutoSize = $true; $l.Location = New-Object System.Drawing.Point 60, 60; $f.Controls.Add($l); [System.Windows.Forms.Application]::Run($f)
'@
function Hued($t, $c) { Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', "$env:TEMP\hued.ps1", $t, "`"$c`""; foreach ($i in 1..60) { if ((Win-Of $t) -ne $Z) { break }; Start-Sleep -Milliseconds 200 }; Start-Sleep -Milliseconds 900 }
Start-Loom "[look]`nappearance = `"dark`""
Hued T1 '#8BB2FF'; Hued T2 '#FFC873'; Hued T3 '#84E2AE'; Hued T4 '#FF8FA8'
Loom focus-first 700; Loom focus-right 700; Away; "start: seen [$(Seen)] front '$(Front)'"
# 1. Into tabs.
$h = Rect-Of T1
Loom tabs 1100; Shot tabs; "tabs: seen [$(Seen)] front '$(Front)' T1 $(Rect-Of T1) T2 $(Rect-Of T2)"
Check 'two share one place and one is seen' ((Rect-Of T1) -eq (Rect-Of T2) -and (Front) -eq 'T2' -and -not (On-Screen 'T1') -and (On-Screen 'T2'))
# 2. From one to the other: by key, by the island and as Alt Tab does.
Start-Job { Start-Sleep -Milliseconds 120 } | Out-Null
$p = Start-Process "$Bin\loomc.exe" focus-up -WindowStyle Hidden -PassThru; Frames turn 0 0 1920 1080 24
Start-Sleep -Milliseconds 600; Check 'up goes to the other tab' ((Front) -eq 'T1' -and (On-Screen 'T1') -and -not (On-Screen 'T2'))
$i = Icon T2; Click $i.X $i.Y; Start-Sleep -Milliseconds 900; Check 'its icon brings a tab to the front' ((Front) -eq 'T2' -and -not (On-Screen 'T1')); Away
[void][Cert]::SetForegroundWindow((Win-Of 'T1')); Start-Sleep -Milliseconds 1100; Check 'so does Windows when it gives it the keyboard' ((On-Screen 'T1') -and -not (On-Screen 'T2'))
Move-To ($i.X) $i.Y; Start-Sleep 1; Shot peek; Away
# 3. A third one, by key and by hand.
Loom focus-right 600; "then front '$(Front)'"; Loom stack 1000; "stack: seen [$(Seen)] front '$(Front)'"; Check 'a third joins them' ((Rect-Of T3) -eq (Rect-Of T1) -and (On-Screen 'T3') -and -not (On-Screen 'T1') -and -not (On-Screen 'T2')); Shot three
foreach ($n in 1..2) { Loom focus-up 250 }; Start-Sleep -Milliseconds 700; Check 'up, up: the first' ((Front) -eq 'T1')
Loom focus-down 200; Loom focus-down 900; Check 'down, down: the last' ((Front) -eq 'T3')
# 4. Over everything and back; wider; another workspace and back.
Loom fullscreen 900; Check 'a tab takes the whole screen' ((Rect-Of T3) -match '^0,0 1920x1080'); Loom fullscreen 900; Check 'and is a tab again' ((Rect-Of T3) -eq (Rect-Of T1))
Loom workspace-4 900; Check 'on another workspace none is seen' ((Seen) -eq ''); Loom workspace-1 1000; Check 'back, the same one' ((Front) -eq 'T3' -and -not (On-Screen 'T1'))
Loom overview 1300; Shot overview
# From afar: the keys turn them, and what shows of one behind can be pressed.
Tap 0x26 20; Start-Sleep -Milliseconds 700; Shot overview-up; Tap 0x28 20; Start-Sleep -Milliseconds 600
$spot = @((State).lines | Where-Object { $_ -match "^spot $([int64](Win-Of 'T1')) (-?\d+) (-?\d+) (\d+) (\d+)" } | ForEach-Object { [pscustomobject]@{ X = [int]$Matches[1]; Y = [int]$Matches[2]; W = [int]$Matches[3] } })[0]
"T1 from afar at $($spot.X),$($spot.Y)"; Click ($spot.X + [int]($spot.W / 2)) ($spot.Y + 3); Start-Sleep -Milliseconds 1300; Shot overview-in
Check 'pressing what shows of a tab behind goes to it' ((Front) -eq 'T1' -and (On-Screen 'T1') -and -not (On-Screen 'T3')); Loom focus-down 300; Loom focus-down 900
Loom mosaic 1000; Check 'in a mosaic all are seen' ((Seen) -eq 'T1 T2 T3 T4'); Shot mosaic; Loom mosaic 1000; Check 'and then tabs again' (-not (On-Screen 'T1') -and (On-Screen 'T3'))
# 5. One closes; one is taken out.
[void][Cert]::PostMessageW((Win-Of 'T3'), 0x10, $Z, $Z); Start-Sleep 1; "closed: seen [$(Seen)] front '$(Front)'"; Check 'closing one shows another' ((On-Screen 'T2') -or (On-Screen 'T1'))
Loom unstack 1000; Check 'taken out, both are seen' ((On-Screen 'T1') -and (On-Screen 'T2')); Loom undo 1000; Check 'undone, tabs' (-not ((On-Screen 'T1') -and (On-Screen 'T2')))
# 6. Started again, still tabs; leaving, every window is where it can be seen.
$before = Seen; Loom quit 2500; "left: seen [$(Seen)]"; Check 'leaving brings all of them back' ((Seen) -eq 'T1 T2 T4')
Start-Loom $null; Start-Sleep 1; "again: seen [$(Seen)]"; Check 'started again, tabs as they were' ((Rect-Of T1) -eq (Rect-Of T2) -and (Seen) -eq $before)
# 7. Fast, many times.
function Mem { $p = Get-Process -Id (Running)[0].ProcessId; "{0:0.0} MB private, {1} handles" -f ($p.PrivateMemorySize64/1MB), $p.HandleCount }
Loom focus-first 400; "before: $(Mem)"; [Cert]::Start(); [Cert]::Doing = 'turning tabs'
foreach ($i in 1..150) { Loom $(if ($i % 2) { 'focus-up' } else { 'focus-down' }) (Get-Random -Minimum 10 -Maximum 260); if ($i % 30 -eq 0) { Loom workspace-1 300 } }
[Cert]::Stop(); [Cert]::Report('the loop while it goes on'); Start-Sleep 1; "after: $(Mem)"; Loom workspace-1 500
Check 'after all that one of the two is seen' ([bool](On-Screen 'T1') -ne [bool](On-Screen 'T2')); Shot end
"$good good, $fail bad"; Loom quit 1500
