. ./lib.ps1
"os: " + (Get-CimInstance Win32_OperatingSystem).Caption + " " + [Environment]::OSVersion.Version
"session: " + [System.Diagnostics.Process]::GetCurrentProcess().SessionId + " interactive=" + [Environment]::UserInteractive
[System.Windows.Forms.Screen]::AllScreens | ForEach-Object { "screen $($_.DeviceName) $($_.Bounds) work=$($_.WorkingArea)" }
(Get-CimInstance Win32_VideoController | ForEach-Object { "gpu: $($_.Name)" })
Get-Process dwm,explorer -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) pid=$($_.Id) session=$($_.SessionId)" }
$p = Start-Process ./spike1.exe -PassThru -RedirectStandardError ../out/spike1.txt
Start-Sleep -Milliseconds 900
Save-Shot pill.png
Start-Sleep -Milliseconds 380
Save-Shot morph.png
Start-Sleep -Milliseconds 600
Save-Shot open.png
Show-Usage $p 'spike1'
$p.WaitForExit(15000) | Out-Null
"exit: $($p.ExitCode)"
Get-Content ../out/spike1.txt
