. ./stagehands.ps1
. ./scale.ps1
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
$send = { param($k, $ms = 350) [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
# Frames at about ten a second, at half size.
function Strip-Shots([int]$X, [int]$Y, [int]$W, [int]$H, [int]$Ms, [string]$Name) {
  $sw = [System.Diagnostics.Stopwatch]::StartNew(); $frames = New-Object System.Collections.ArrayList
  while ($sw.ElapsedMilliseconds -lt $Ms) {
    $t = $sw.ElapsedMilliseconds
    $bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($X, $Y, 0, 0, $bmp.Size); $g.Dispose()
    [void]$frames.Add(@($t, $bmp))
    $left = 110 - ($sw.ElapsedMilliseconds - $t); if ($left -gt 0) { Start-Sleep -Milliseconds $left }
  }
  $i = 0
  foreach ($f in $frames) {
    $small = New-Object System.Drawing.Bitmap $f[1], ([int]($W / 2)), ([int]($H / 2))
    $small.Save((Join-Path (Resolve-Path ../out) ("{0}-{1:d3}-{2:d5}.jpg" -f $Name, $i, $f[0])), [System.Drawing.Imaging.ImageFormat]::Jpeg); $small.Dispose(); $f[1].Dispose(); $i++
  }
  "recorded $i frames of $Name"
}
Set-Culture es-ES
Remove-Item "$env:APPDATA\loomwm\settings.toml" -ErrorAction SilentlyContinue
Open-Desk
Save-Shot f00-before.png
Move-To 1900 1060
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Seconds 4
Save-Shot es-dark-0.png; Front
# First run, page by page; strips of the stories.
& $send '{ENTER}' 100; Strip-Shots 310 10 1300 900 6200 s1-open
Save-Shot es-dark-1.png
& $send '{ENTER}' 100; Strip-Shots 310 10 1300 900 6200 s2-walk
Save-Shot es-dark-2.png
& $send '{ENTER}' 60; Record-Region 310 10 1300 900 900 t-2to3
Strip-Shots 310 10 1300 900 5000 s3-carry
Save-Shot es-dark-3.png
& $send '{ENTER}' 500; Record-Region 660 30 600 330 900 t-width
Strip-Shots 310 10 1300 900 6800 s4-width
Save-Shot es-dark-4.png
& $send '{ENTER}' 100; Strip-Shots 310 10 1300 900 6000 s5-down
Save-Shot es-dark-5.png
& $send '{ENTER}' 2200; Save-Shot es-dark-6a.png; Start-Sleep -Milliseconds 1100; Save-Shot es-dark-6b.png
& $send '{ENTER}' 2500; Save-Shot es-dark-7.png
& $send '{ENTER}' 1500; Save-Shot es-dark-8.png
# Yours: back to walking, and the real keys.
foreach ($i in 1..6) { & $send '{LEFT}' 250 }; Start-Sleep -Milliseconds 900
& $send '%{RIGHT}' 500; Save-Shot es-dark-2done.png
& $send '{LEFT}' 900; Record-Region 310 10 1300 900 1500 t-1beat
foreach ($i in 1..7) { & $send '{ENTER}' 300 }; Start-Sleep -Milliseconds 600
& $send '{ENTER}' 2500; Save-Shot f01-after.png; Loom dump; Start-Sleep -Milliseconds 500
$names = "`n[[workspace]]`nnumber = 1`nname = `"Web`""
function Walk-Welcome($prefix) {
  Loom welcome; Start-Sleep -Milliseconds 2200; Save-Shot "$prefix-0.png"
  & $send '{ENTER}' 4800; Save-Shot "$prefix-1.png"
  foreach ($i in 2..5) { & $send '{ENTER}' 2600; Save-Shot "$prefix-$i.png" }
  & $send '{ENTER}' 2300; Save-Shot "$prefix-6.png"
  foreach ($i in 7..8) { & $send '{ENTER}' 1900; Save-Shot "$prefix-$i.png" }
  & $send '{ESC}' 900
}
Settings "[look]`nappearance = `"light`"$names"; Start-Sleep -Seconds 2; Walk-Welcome es-light
Settings "[look]`nappearance = `"dark`"$names"; Start-Sleep -Seconds 2
[Dpi]::Scale('\\.\DISPLAY1', 200); Start-Sleep -Seconds 4; Walk-Welcome es-200
Set-DisplayResolution -Width 1280 -Height 720 -Force 2>&1 | Out-Null; Start-Sleep -Seconds 2
[Dpi]::Scale('\\.\DISPLAY1', 150); Start-Sleep -Seconds 4; Walk-Welcome es-compact
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null; Start-Sleep -Seconds 2
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 4
# With motion set to none the story is still told.
Settings "[look]`nappearance = `"dark`"`nmotion = 0.0$names"; Start-Sleep -Seconds 2
Loom welcome; Start-Sleep -Milliseconds 1500; & $send '{ENTER}' 100; & $send '{ENTER}' 100; Strip-Shots 310 10 1300 900 3400 s6-still; & $send '{ESC}' 900
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null; Start-Sleep -Seconds 2
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 3
Set-Culture en-US
$p2 = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err2.txt; Start-Sleep -Seconds 4
Walk-Welcome en-dark
Loom quit; $p2.WaitForExit(6000) | Out-Null; "exit: $($p2.ExitCode)"
Get-Content ../out/err.txt, ../out/err2.txt | Where-Object { $_ -match 'panic|trap|crash' } | Select-Object -First 5
