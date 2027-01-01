. ./lib.ps1
. ./mouse.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
Copy-Item notes.html C:\notes.html
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
foreach ($i in 1..3) { Start-Process $edge '--no-first-run', '--no-default-browser-check', '--disable-features=msEdgeOnRampFRE', '--new-window', 'file:///C:/notes.html'; Start-Sleep -Seconds 4 }
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null; Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`"`n[taskbar]`nstyle = `"hidden`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
function State($w) { "--- $w"; & ./loomc.exe state | Where-Object { $_ -notmatch '^monitor' } }
Loom focus-first; Start-Sleep -Milliseconds 900; Loom focus-right; Start-Sleep -Milliseconds 900
Loom overview; Start-Sleep -Milliseconds 1200; State 'overview'; Save-Shot o1.png
Glide 1500 1078 1130 330 20; Start-Sleep -Milliseconds 300; Press; Glide 1130 330 960 760 30; Start-Sleep -Milliseconds 300; Release; Start-Sleep -Milliseconds 300; State 'dropped'; Start-Sleep -Milliseconds 1200; State 'a second later'; Save-Shot o2.png
Loom overview; Start-Sleep -Milliseconds 100; State 'coming in'; Save-Shot o3.png; Start-Sleep -Milliseconds 1200; State 'in'; Save-Shot o4.png
# The same on the strip: closing the neighbour of a window lets it grow, and opening one makes it give way.
$motion = 2.0; Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`"`nmotion = 2.0`n[taskbar]`nstyle = `"hidden`""; Start-Sleep -Seconds 1
Loom workspace-1; Start-Sleep -Milliseconds 1500; Loom width-next; Record-Region 0 0 1920 1080 1000 g; Loom width-previous; Record-Region 0 0 1920 1080 1000 h; Loom close; Record-Region 0 0 1920 1080 1400 k
Get-Process | Where-Object MainWindowTitle | ForEach-Object { "$($_.Name) | $($_.MainWindowTitle)" }
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
