# From a key to the first change on the screen, for each surface and movement: seven times each. The screen
# is read in a loop, so the figure is good to one reading (also given). Needs lib.ps1 as certify-lib.ps1.
# With -Load, that many processes keep the processors busy meanwhile.
param([int]$Load = 0)
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2,C3,C4'
Start-Loom
Start-Sleep 5
$busy = @(); if ($Load) { (Get-Process -Id $PID).PriorityClass = 'High'; $busy = foreach ($i in 1..$Load) { Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-Command', 'while ($true) { $x = 1; foreach ($i in 1..100000) { $x = ($x * 7 + $i) % 1000003 } }' -PassThru }; Start-Sleep 5 }
"processors $([Environment]::ProcessorCount), busy processes $Load"
function Look([int]$x, [int]$y, [int]$w, [int]$h) {
  $bmp = New-Object System.Drawing.Bitmap $w, $h; $g = [System.Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($x, $y, 0, 0, $bmp.Size); $g.Dispose()
  $d = $bmp.LockBits((New-Object System.Drawing.Rectangle 0, 0, $w, $h), 'ReadOnly', 'Format32bppArgb')
  $b = [byte[]]::new($d.Stride * $h); [Runtime.InteropServices.Marshal]::Copy($d.Scan0, $b, 0, $b.Length); $bmp.UnlockBits($d); $bmp.Dispose()
  [Convert]::ToBase64String($b)
}
function Time-It([string]$name, [int[]]$mods, [int]$vk, [int[]]$area, [scriptblock]$after) {
  $all = @(); $read = @()
  foreach ($i in 1..7) {
    Start-Sleep -Milliseconds 900
    $w = [Diagnostics.Stopwatch]::StartNew(); $before = Look @area; $read += $w.Elapsed.TotalMilliseconds
    foreach ($m in $mods) { Down $m }
    $w.Restart(); Down $vk
    $took = -1
    while ($w.ElapsedMilliseconds -lt 2000) { if ((Look @area) -ne $before) { $took = $w.Elapsed.TotalMilliseconds; break } }
    Up $vk; foreach ($m in $mods) { Up $m }
    $all += $took
    Start-Sleep -Milliseconds 600; & $after
  }
  $s = $all | Sort-Object; $r = $read | Sort-Object
  "{0,-22} median {1,5:0} ms  worst {2,5:0} ms  (one reading {3:0} ms){4}" -f $name, $s[3], $s[6], $r[3], $(if ($s[0] -lt 0) { "  $(@($s | Where-Object { $_ -lt 0 }).Count) of 7 showed nothing" })
}
$esc = { Tap 0x1B; Start-Sleep -Milliseconds 500 }
Time-It 'search opens' @(0x12) 0x20 @(700, 70, 520, 40) $esc
Time-It 'settings open' @(0x12) 0xBF @(500, 200, 400, 40) $esc
Time-It 'clock opens' @(0x12, 0x10) 0xBF @(1620, 100, 280, 40) $esc
Time-It 'overview opens' @(0x12, 0x10) 0x4F @(0, 500, 1920, 4) $esc
Loom focus-first
Time-It 'focus to the side' @(0x12) 0x23 @(0, 500, 1920, 4) { Chord @(0x12) 0x24; Start-Sleep -Milliseconds 600 }
Time-It 'window moved' @(0x12, 0x10) 0x27 @(0, 500, 1920, 4) { Chord @(0x12, 0x10) 0x25; Start-Sleep -Milliseconds 600 }
Time-It 'workspace changes' @(0x12) 0x32 @(0, 500, 1920, 4) { Chord @(0x12) 0x31; Start-Sleep -Milliseconds 600 }
Time-It 'next width' @(0x12) 0xBE @(0, 500, 1920, 4) { Chord @(0x12) 0xBC; Start-Sleep -Milliseconds 600 }
Time-It 'mosaic' @(0x12, 0x10) 0x4D @(0, 500, 1920, 4) { Chord @(0x12, 0x10) 0x4D; Start-Sleep -Milliseconds 600 }
$busy | Stop-Process; Loom quit 1500; Stop-Process $forms
