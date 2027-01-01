. ./stagehands.ps1
. ./scale.ps1
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
$send = { param($k, $ms = 350) [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
$names = "`n[taskbar]`nstyle = `"hidden`"`n[[workspace]]`nnumber = 1`nname = `"Web`"`n[[workspace]]`nnumber = 2`nname = `"Term`"`n[[workspace]]`nnumber = 3`nname = `"Comms`""
Set-Culture es-ES
Settings "[look]`nappearance = `"dark`"$names"
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
Open-Desk
Loom focus-last; Start-Sleep -Milliseconds 800; Loom move-to-workspace-3; Start-Sleep -Milliseconds 1000; Loom workspace-1; Start-Sleep -Milliseconds 900; Loom focus-last; Start-Sleep -Milliseconds 800; Loom move-to-workspace-2; Start-Sleep -Milliseconds 1000; Loom workspace-1; Start-Sleep -Milliseconds 800; Loom focus-first; Start-Sleep -Milliseconds 900
Move-To 300 700; Loom overview; Start-Sleep -Milliseconds 1700; Save-Shot o1.png; Move-To 1060 220; Start-Sleep -Milliseconds 900; Save-Shot o2.png
Start-Job { Set-Location $using:PWD; . ./lib.ps1; . ./mouse.ps1; Start-Sleep -Milliseconds 400; Move-To 1280 220 } | Out-Null; Record-Region 760 310 640 60 1800 hop
Move-To 950 800; Start-Sleep -Milliseconds 900; Save-Shot o3.png; & $send '{ESC}' 900
Loom workspace-3; Start-Sleep -Milliseconds 900; Loom overview; Start-Sleep -Milliseconds 1500; Save-Shot o4.png; & $send '{ESC}' 900
[Dpi]::Scale('\\.\DISPLAY1', 100); Start-Sleep -Seconds 3; Loom workspace-1; Start-Sleep -Milliseconds 900; Loom overview; Start-Sleep -Milliseconds 1700; Save-Shot o5.png; & $send '{ESC}' 900
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"; Get-Content ../out/err.txt | Where-Object { $_ -notmatch '^command' } | Select-Object -First 5
