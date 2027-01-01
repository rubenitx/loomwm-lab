. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Add-Monitors '1920x1080'
Get-PnpDevice -Class Display | Format-Table -AutoSize | Out-String
Show-Screens
Start-Process notepad; Start-Sleep -Milliseconds 400; Start-Process explorer C:\Windows; Start-Process mspaint
Start-Sleep -Seconds 3
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Milliseconds 2500
Save-Shot m1.png
Loom monitor-next; Start-Sleep -Milliseconds 300; Loom move-to-monitor-next; Start-Sleep -Milliseconds 900; Save-Shot m2.png
Loom dump; Start-Sleep -Milliseconds 300; Show-Usage $p 'after'
Loom quit
$p.WaitForExit(5000) | Out-Null
"exit: $($p.ExitCode)"
Get-Content ../out/err.txt
