. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Set-WinUserLanguageList es-ES -Force -ErrorAction SilentlyContinue; Set-Culture es-ES
Start-Process notepad; Start-Sleep -Milliseconds 400; Start-Process explorer C:\Windows; Start-Process mspaint
Start-Sleep -Seconds 4
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Milliseconds 3500
Loom search; Record-Region 560 0 800 460 620 m
Save-Shot s1.png
[System.Windows.Forms.SendKeys]::SendWait('ch'); Start-Sleep -Milliseconds 150; [System.Windows.Forms.SendKeys]::SendWait('ro'); Start-Sleep -Milliseconds 900; Save-Shot s2.png
[System.Windows.Forms.SendKeys]::SendWait('{BACKSPACE}{BACKSPACE}{BACKSPACE}{BACKSPACE}mosa'); Start-Sleep -Milliseconds 800; Save-Shot s3.png
[System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Record-Region 560 0 800 460 500 c
Start-Sleep -Milliseconds 900; Save-Shot s4.png; Front
Show-Usage $p 'after'
Loom quit
$p.WaitForExit(5000) | Out-Null
"exit: $($p.ExitCode)"
Get-Content ../out/err.txt
