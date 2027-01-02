# N6 again: floating windows in the dark, the whole top of the settings frame by frame, the magnifier and the
# gear, and the page of the light at 150 %. Needs lib.ps1 as certify-lib.ps1 and the bench's scale.ps1.
. ./certify-lib.ps1
. ./scale.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
function Record([int]$X, [int]$Y, [int]$W, [int]$H, [int]$Ms, [string]$Name) {
  $frames = New-Object System.Collections.ArrayList; $sw = [Diagnostics.Stopwatch]::StartNew()
  while ($sw.ElapsedMilliseconds -lt $Ms) { $b = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($b); $g.CopyFromScreen($X, $Y, 0, 0, $b.Size); $g.Dispose(); [void]$frames.Add($b) }
  $i = 0; foreach ($f in $frames) { $f.Save("$Out\$Name-$($i.ToString('000')).png"); $f.Dispose(); $i++ }
  "$Name $i frames"
}
function Press([string]$like) { (State).press | Where-Object { $_.Tap -match $like } | Select-Object -First 1 }
function Seats { (State).seats | ForEach-Object { "$($_.Focus) $($_.Kind) $($_.X),$($_.Y) $($_.W)x$($_.H) $($_.Title)" } }
$forms = Forms 'D1,D2,D3'
foreach ($mark in 'thread','aura') {
  Start-Loom "[look]`ndim = 45`nfocus = `"$mark`""
  Start-Sleep 4; Loom focus-first 900; Loom focus-right; Loom float 1500; Seats; Shot "$mark-1-floating"
  Loom focus-left 1500; Seats; Shot "$mark-2-aside"
  Loom focus-right 1500; Seats; Shot "$mark-3-beyond"
  Loom focus-left 1500; Shot "$mark-4-back"
  Click 960 500; Start-Sleep 1; Shot "$mark-5-floating-clicked"
  Loom float 1500; Loom quit 1500
}
Start-Loom "[look]`nmotion = 2"
Loom settings 2000
foreach ($p in 'Spaces','About','General') {
  $at = Press "Page\.$p\b"; Click $at.X $at.Y; Record 450 14 750 56 900 "top-$p"; Start-Sleep 1
}
Chord @() 0x1B; Start-Sleep 1
Loomc search | Out-Null; Record 620 10 200 70 1100 'magnifier'; Chord @() 0x1B; Start-Sleep 1
Loomc clock | Out-Null; Start-Sleep -Milliseconds 150; Record 1620 300 290 500 1600 'gear'; Chord @() 0x1B; Start-Sleep 1
Loom quit 1500
[Dpi]::Scale('\\.\DISPLAY1', 150); Start-Sleep 3
foreach ($look in 'dark','light') {
  Start-Loom "[look]`nappearance = `"$look`"`ndim = 40`nlight = `"#85ff85`""
  Loom settings 2000
  $at = Press 'Page\.Light\b'; Click $at.X $at.Y; Start-Sleep 2; Shot "150-$look-light"
  $at = Press 'Tap\.Hues'; if ($at) { Click $at.X $at.Y; Start-Sleep 1; Shot "150-$look-hues" } else { 'no wheel' }
  $at = Press 'Page\.Strip\b'; Click $at.X $at.Y; Record 100 10 1720 90 900 "150-$look-top"; Start-Sleep 1; Shot "150-$look-strip"
  Chord @() 0x1B; Start-Sleep 1; Loom quit 1500
}
[Dpi]::Scale('\\.\DISPLAY1', 100)
Stop-Process $forms
Get-ChildItem "$Out\err-*" | ForEach-Object { Get-Content $_ | Select-Object -Last 4 }
