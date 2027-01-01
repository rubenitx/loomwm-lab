. ./desk.ps1
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', 'patch.ps1'; Start-Sleep -Seconds 4
Save-Shot p0.png
Set-Culture en-US
Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`"`n[taskbar]`nstyle = `"hidden`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
Loom focus-first; Start-Sleep -Milliseconds 1200; Save-Shot p1.png
Loom overview; Start-Sleep -Milliseconds 1500; Save-Shot p2.png; Loom overview; Start-Sleep -Milliseconds 900
Loom workspace-next; Start-Sleep -Milliseconds 1500; Save-Shot p3.png
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
Get-Process | Where-Object MainWindowTitle | ForEach-Object { "$($_.Name) | $($_.MainWindowTitle)" }
