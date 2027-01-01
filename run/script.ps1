. ./lib.ps1
. ./mouse.ps1
. ./scale.ps1
function State($what) { "=== $what"; & ./loomc.exe state | ForEach-Object { '  ' + ($_ -replace 'Kind\.', '' -replace 'shown=', 's=' -replace ' Windows PowerShell 5.1', '' -replace 'Rect ', '') } }
function Lost { & ./loomc.exe state | Where-Object { $_ -match '^[* ] w' } | ForEach-Object { if ($_ -match 'shown=true want (-?\d+),(-?\d+) (\d+)x(\d+) real (-?\d+),(-?\d+) (\d+)x(\d+)') { $m = $Matches; $c = New-Object System.Drawing.Rectangle ([int]$m[1]), ([int]$m[2]), ([int]$m[3]), ([int]$m[4]); $r = New-Object System.Drawing.Rectangle ([int]$m[5]), ([int]$m[6]), ([int]$m[7]), ([int]$m[8]); $in = [System.Windows.Forms.Screen]::AllScreens | Where-Object { $_.Bounds.IntersectsWith($c) }; if ($in -and ([Math]::Abs($r.X - $c.X) -gt 3 -or [Math]::Abs($r.Y - $c.Y) -gt 3 -or [Math]::Abs($r.Width - $c.Width) -gt 3)) { "  NOT WHERE IT SHOULD: $_" } } } }
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Add-Monitors '2560x1440','1920x1080'
Show-Screens
[Dpi]::Scale('\\.\DISPLAY2', 150)
[Dpi]::Scale('\\.\DISPLAY3', 150); [Dpi]::Scale('\\.\DISPLAY9', 150)
foreach ($s in [System.Windows.Forms.Screen]::AllScreens) { if (-not $s.Primary) { [Dpi]::Scale($s.DeviceName, $(if ($s.Bounds.Width -gt 2000 -or $s.Bounds.Width -eq 1706) { 150 } else { 125 })) } }
Start-Sleep -Seconds 2
(New-Object -ComObject Shell.Application).MinimizeAll()
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null
Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""
Remove-Item dialog.txt -ErrorAction SilentlyContinue
Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', (Resolve-Path forms.ps1).Path, '-N', '6' -WorkingDirectory $PWD
Start-Process notepad; Start-Process explorer C:\Windows
Start-Sleep -Seconds 5
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Seconds 3
State 'start'
Loom move-to-monitor-next; Start-Sleep -Milliseconds 900; Loom monitor-next; Start-Sleep -Milliseconds 400; Loom monitor-next; Start-Sleep -Milliseconds 700
Loom move-to-monitor-next; Start-Sleep -Milliseconds 900; Loom move-to-monitor-next; Start-Sleep -Milliseconds 900; Loom monitor-next; Start-Sleep -Milliseconds 700
Loom move-to-monitor-next; Start-Sleep -Milliseconds 1200
State 'spread over the monitors'; Lost; Save-Shot m1.png
"=== the arrows cross monitors"; Loom focus-first; Start-Sleep -Milliseconds 500; foreach ($i in 1..8) { Loom focus-right; Start-Sleep -Milliseconds 450; Front }; Lost
Loom overview; Start-Sleep -Milliseconds 1300; Save-Shot m2.png; Loom overview; Start-Sleep -Milliseconds 1000
Loom settings; Start-Sleep -Milliseconds 1300; Save-Shot m3.png; Loom settings; Start-Sleep -Milliseconds 800
Loom search; Start-Sleep -Milliseconds 900; Save-Shot m4.png; Loom search; Start-Sleep -Milliseconds 700
State 'before unplugging'
"=== unplug"; DisplaySwitch.exe /internal; Start-Sleep -Seconds 5; Show-Screens; State 'one monitor left'; Lost; Save-Shot m5.png
"=== plug again"; DisplaySwitch.exe /extend; Start-Sleep -Seconds 6; Show-Screens; State 'all monitors again'; Lost; Save-Shot m6.png
"=== another scale"; [Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 4; State 'the first at 125 %'; Lost; Save-Shot m7.png
Show-Usage $p 'end'
$a = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 4; $p.Refresh(); "idle 4 s: {0:n0} ms" -f ($p.TotalProcessorTime.TotalMilliseconds - $a)
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"; Get-Content ../out/err.txt | Select-Object -First 60
