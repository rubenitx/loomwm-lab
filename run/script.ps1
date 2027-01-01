. ./stagehands.ps1
. ./scale.ps1
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
$send = { param($k, $ms = 350) [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
Settings "[look]`nappearance = `"dark`"`n[taskbar]`nstyle = `"hidden`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
Open-Desk
Save-Shot a0.png
foreach ($i in 1..4) { Loom focus-left; Start-Sleep -Milliseconds 700 }
Save-Shot a1.png
Loom focus-right; Record-Region 0 0 640 66 900 walk; Save-Shot a2.png
Loom search; Record-Region 0 0 640 66 700 open; Start-Sleep -Milliseconds 400; Save-Shot b1.png
& $send '{ESC}' 20; Record-Region 0 0 640 66 900 close; Save-Shot b2.png
Loom focus-left; Record-Region 0 0 640 66 900 back; Save-Shot a3.png
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
