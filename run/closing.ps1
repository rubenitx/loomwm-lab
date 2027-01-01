# Closing a window: who gets the keyboard, and in what order Windows tells it.
. ./lib.ps1
. ./mouse.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
Copy-Item notes.html C:\notes.html
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
foreach ($i in 1..4) { Start-Process $edge '--no-first-run', '--no-default-browser-check', '--disable-features=msEdgeOnRampFRE', '--new-window', "file:///C:/notes.html#$i"; Start-Sleep -Seconds 4 }
Set-Content C:\t1.txt 1; Set-Content C:\t2.txt 2; Start-Process notepad C:\t1.txt; Start-Sleep -Seconds 1; Start-Process notepad C:\t2.txt; Start-Sleep -Seconds 1; Start-Process explorer C:\Windows; Start-Sleep -Seconds 2; Start-Process explorer C:\Users; Start-Sleep -Seconds 2
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null; Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
function State($w) { "--- $w"; & ./loomc.exe state | Where-Object { $_ -notmatch '^monitor|^stage|actor' } | ForEach-Object { $_ -replace 'shown=.*\| ', '' } }
# One browser on the second workspace, used last before coming back to the first.
Loom focus-first; Start-Sleep -Milliseconds 700; Loom focus-last; Start-Sleep -Milliseconds 700
State 'start'
foreach ($i in 1..4) { Loom focus-left; Start-Sleep -Milliseconds 500 }; State 'on a browser'; Loom move-to-workspace-2; Start-Sleep -Milliseconds 1200; Loom workspace-1; Start-Sleep -Milliseconds 1200
Loom focus-first; Start-Sleep -Milliseconds 800; Loom focus-right; Start-Sleep -Milliseconds 800; State 'second browser of workspace 1, another one waits on workspace 2'
Loom close; Start-Sleep -Milliseconds 1500; State 'closed: its neighbour has to have it'
Loom focus-last; Start-Sleep -Milliseconds 900; State 'last'; Loom close; Start-Sleep -Milliseconds 1500; State 'closed explorer'; Loom close; Start-Sleep -Milliseconds 1500; State 'closed the other explorer'; Loom close; Start-Sleep -Milliseconds 1500; State 'closed notepad'
[System.Windows.Forms.SendKeys]::SendWait('%{F4}'); Start-Sleep -Milliseconds 1500; State 'closed the last notepad with Alt+F4'
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
