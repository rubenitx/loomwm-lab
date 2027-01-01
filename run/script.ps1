. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Start-Process notepad; Start-Process explorer C:\Windows; Start-Process msedge 'about:blank' -ErrorAction SilentlyContinue
Start-Sleep -Seconds 4
$p = Start-Process ./loomwm.exe -ArgumentList '--woven' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Milliseconds 1500
Save-Shot a.png
Show-Usage $p 'loomwm'
$p.WaitForExit(15000) | Out-Null
"exit: $($p.ExitCode)"
Get-Content ../out/err.txt
