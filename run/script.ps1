. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Start-Process notepad; Start-Sleep -Milliseconds 400; Start-Process explorer C:\Windows; Start-Process explorer C:\Users; Start-Process mspaint -ErrorAction SilentlyContinue
Start-Sleep -Seconds 4
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Milliseconds 2500
Save-Shot s1.png; Front; Loom dump
Loom focus-left; Record-Region 0 0 1920 1080 700 b
Loom dump; Front
Loom workspace-2; Start-Sleep -Milliseconds 800; Save-Shot s2.png
Loom workspace-1; Start-Sleep -Milliseconds 800; Save-Shot s3.png
Loom dump; Show-Usage $p 'loomwm'
Start-Sleep -Seconds 5; Show-Usage $p 'loomwm +5s idle'
Loom quit
$p.WaitForExit(5000) | Out-Null
"exit: $($p.ExitCode)"
Save-Shot s4.png
Get-Content ../out/err.txt
