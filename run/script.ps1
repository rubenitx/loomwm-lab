. ./stagehands.ps1
. ./scale.ps1
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
$send = { param($k, $ms = 350) [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
Set-Culture es-ES
Settings "[look]`nappearance = `"dark`"`n[taskbar]`nstyle = `"hidden`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
Open-Desk
Loom settings; Start-Sleep -Milliseconds 1900; Save-Shot s1.png
# The slider and the widths with the mouse: what the picture does.
Move-To 815 845; Press; Glide 815 845 950 845 12; Release; Start-Sleep -Milliseconds 900; Save-Shot s2-gap.png
& $send '{RIGHT}' 1100; Save-Shot s3.png; & $send '{RIGHT}' 1100; Save-Shot s4.png; & $send '{RIGHT}' 90; Record-Region 310 10 1300 900 800 turn; Save-Shot s5.png; & $send '{LEFT}' 1100; & $send '{ESC}' 900
Settings "[look]`nappearance = `"light`"`n[taskbar]`nstyle = `"hidden`""; Start-Sleep -Seconds 2; Loom settings; Start-Sleep -Milliseconds 1900; Save-Shot l1.png; & $send '{ESC}' 900
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
