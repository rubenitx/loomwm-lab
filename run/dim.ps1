# N6, the rest in the dark and any colour. Brightness of fixed points is read frame by frame at each change of
# focus. Needs lib.ps1 as certify-lib.ps1, and the bench's own lib.ps1 for Add-Monitors.
. ./lib.ps1
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'D1,D2,D3'
Start-Loom "[look]`ndim = 45"
Start-Sleep 5
function Lum($b, $x, $y) { $c = $b.GetPixel($x, $y); [int](($c.R + $c.G + $c.B) / 3) }
# Frames of a band of the screen at y: the brightness at each x, one line per frame that differs from the last.
function Watch([string]$name, [int[]]$xs, [int]$y, [int]$ms, [scriptblock]$do) {
  $frames = New-Object System.Collections.ArrayList; $sw = [Diagnostics.Stopwatch]::StartNew(); $done = $false
  while ($sw.ElapsedMilliseconds -lt $ms) {
    $b = New-Object System.Drawing.Bitmap 1920, 2; $g = [System.Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(0, $y, 0, 0, $b.Size); $g.Dispose()
    [void]$frames.Add(@([int]$sw.ElapsedMilliseconds, (($xs | ForEach-Object { Lum $b $_ 0 }) -join ' '))); $b.Dispose()
    if (-not $done -and $sw.ElapsedMilliseconds -ge 120) { & $do | Out-Null; $done = $true }
  }
  "== $name  (x $($xs -join ' '))"; $last = ''; foreach ($f in $frames) { if ($f[1] -ne $last) { "{0,5}  {1}" -f $f[0], $f[1]; $last = $f[1] } }
  "   frames $($frames.Count)"
}
function Seats { (State).seats | ForEach-Object { "$($_.Focus) $($_.Kind) $($_.X),$($_.Y) $($_.W)x$($_.H) $($_.Title)" } }
function Z { $h = [Cert]::FindWindowW('loomwm', 'loomwm dark'); "dark window $h" }
Seats; Z; Shot 'dim-1-start'
# Points: left window, right window, the gap at the left edge.
$xs = 300, 1300, 4
Watch 'focus right, nothing travels' $xs 600 900 { Loomc focus-right }; Shot 'dim-2-right'
Watch 'focus left' $xs 600 900 { Loomc focus-left }
Watch 'click on the right window' $xs 600 900 { Click 1300 600 }
Watch 'to the last: the strip travels' $xs 600 1200 { Loomc focus-last }; Shot 'dim-3-travelled'
Watch 'back to the first' $xs 600 1200 { Loomc focus-first }
Watch 'off with the keys' $xs 600 900 { Chord @(0x12, 0x10) 0x44 }; Start-Sleep 1; Get-Content $Toml
Watch 'on with the keys' $xs 600 900 { Chord @(0x12, 0x10) 0x44 }; Start-Sleep 1; Get-Content $Toml
Loom focus-right; Loom float 1500; Seats; Shot 'dim-4-floating-in-hand'
Loom focus-left 1500; Seats; Shot 'dim-5-floating-aside'
Watch 'focus with something floating' $xs 150 900 { Loomc focus-right }; Shot 'dim-6-again'
Loom float 1500
Loom overview 1500; Shot 'dim-7-overview'; Loom overview 1500
Loom pause 1200; Shot 'dim-8-paused'; Loom pause 1500
# A drag by the title bar of the window in hand.
$s = (State).seats | Where-Object Focus | Select-Object -First 1
Move-To ($s.X + 200) ($s.Y + 14); Button 2; Start-Sleep -Milliseconds 200; Move-To ($s.X + 260) ($s.Y + 90); Start-Sleep -Milliseconds 200; Move-To ($s.X + 300) ($s.Y + 150); Start-Sleep -Milliseconds 700
Shot 'dim-9-dragging'; Button 4; Start-Sleep 2; Shot 'dim-10-dropped'
# At rest.
$p = Running | Select-Object -First 1; $a = (Get-Process -Id $p.ProcessId).TotalProcessorTime.TotalMilliseconds; Start-Sleep 10
"cpu in 10 s at rest with the darkness on: $((Get-Process -Id $p.ProcessId).TotalProcessorTime.TotalMilliseconds - $a) ms"
# Memory: on and off 100 times.
$before = (Get-Process -Id $p.ProcessId).PrivateMemorySize64
foreach ($i in 1..200) { Loomc dim | Out-Null; Start-Sleep -Milliseconds 220 }
Start-Sleep 3
"private memory after 200 toggles: $([int](((Get-Process -Id $p.ProcessId).PrivateMemorySize64 - $before) / 1KB)) KB more"
# The page of the light: the slider, the wheel, a hue dragged.
Loom settings 2000
function Press([string]$like) { $at = (State).press | Where-Object { $_.Tap -match $like } | Select-Object -First 1; if ($at) { Click $at.X $at.Y; Start-Sleep -Milliseconds 900; $at } else { "nothing like $like" } }
[void](Press 'Page\.Light\b'); Start-Sleep 1; Shot 'dim-11-light'
[void](Press 'Tap\.Hues'); Shot 'dim-12-wheel'
$line = (State).press | Where-Object { $_.Tap -match 'Slider\.Hue' } | Select-Object -First 1
if ($line) { Move-To ($line.X - 80) $line.Y; Button 2; foreach ($i in 0..12) { Move-To ($line.X - 80 + $i * 14) $line.Y; Start-Sleep -Milliseconds 60 }; Button 4; Start-Sleep 2; Shot 'dim-13-hue' } else { 'no line of hues' }
Get-Content $Toml
$d = (State).press | Where-Object { $_.Tap -match 'Slider\.Dim' } | Select-Object -First 1
if ($d) { Move-To $d.X $d.Y; Button 2; Move-To ($d.X + 70) $d.Y; Button 4; Start-Sleep 2; Shot 'dim-14-slider' }
Chord @() 0x1B; Start-Sleep 1; Shot 'dim-15-after'
# A second monitor.
Add-Monitors '1920x1080'; Start-Sleep 6; Show-Screens; Shot 'dim-16-two'
Loom focus-right 1500; Shot 'dim-17-two-right'
Loom quit 1500; Shot 'dim-18-gone'; Stop-Process $forms
Get-ChildItem "$Out\err-*" | ForEach-Object { Get-Content $_ | Select-Object -Last 12 }
