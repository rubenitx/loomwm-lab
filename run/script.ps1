. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Start-Sleep -Milliseconds 700
[System.Windows.Forms.Screen]::AllScreens | ForEach-Object { "screen $($_.DeviceName) $($_.Bounds) work=$($_.WorkingArea)" }
Get-Process WindowsTerminal -ErrorAction SilentlyContinue | ForEach-Object { "terminal $($_.MainWindowTitle)" }
$p = Start-Process ./loomwm.exe -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Milliseconds 1500
Save-Shot a.png
Show-Usage $p 'loomwm'
Start-Sleep -Seconds 5
Show-Usage $p 'loomwm +5s'
$p.WaitForExit(15000) | Out-Null
"exit: $($p.ExitCode)"
Get-Content ../out/err.txt
