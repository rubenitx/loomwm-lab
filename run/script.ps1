. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Start-Process notepad; Start-Sleep -Milliseconds 400; Start-Process explorer C:\Windows; Start-Process explorer C:\Users; Start-Process mspaint -ErrorAction SilentlyContinue
Start-Sleep -Seconds 4
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Milliseconds 2500
Loom move-to-workspace-2; Start-Sleep -Milliseconds 600
Loom overview; Record-Region 0 0 1920 1080 700 o
Save-Shot over.png
Loom focus-up; Start-Sleep -Milliseconds 700; Save-Shot over2.png
Loom overview; Record-Region 0 0 1920 1080 700 c
Save-Shot back.png; Front
Loom dump; Start-Sleep -Milliseconds 300; Show-Usage $p 'after'
Loom quit
$p.WaitForExit(5000) | Out-Null
"exit: $($p.ExitCode)"
Get-Content ../out/err.txt
