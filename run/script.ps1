. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Start-Process notepad; Start-Sleep -Milliseconds 400; Start-Process explorer C:\Windows; Start-Process explorer C:\Users; Start-Process mspaint -ErrorAction SilentlyContinue
Start-Sleep -Seconds 4
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Milliseconds 2500
Show-Usage $p 'started'; Start-Sleep -Seconds 4; Show-Usage $p '+4s idle'
Loom focus-right; Record-Region 0 0 1920 400 600 r
Loom width-next; Record-Region 0 0 1920 400 600 w
Loom workspace-2; Record-Region 0 0 1920 400 600 s
Loom workspace-1; Record-Region 0 0 1920 400 600 t
Loom dump; Start-Sleep -Milliseconds 300; Show-Usage $p 'after'
Loom quit
$p.WaitForExit(5000) | Out-Null
"exit: $($p.ExitCode)"
Get-Content ../out/err.txt
