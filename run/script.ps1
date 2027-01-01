. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Start-Sleep -Milliseconds 500
$p = Start-Process ./loomwm.exe -PassThru -RedirectStandardError ../out/err.txt
Record-Region 0 0 1920 120 3600 a
Show-Usage $p 'loomwm'
$p.WaitForExit(15000) | Out-Null
"exit: $($p.ExitCode)"
Get-Content ../out/err.txt
$p = Start-Process ./loomwm.exe -ArgumentList '--light' -PassThru -RedirectStandardError ../out/err2.txt
Start-Sleep -Milliseconds 1300
Save-Shot light.png
Stop-Process $p
