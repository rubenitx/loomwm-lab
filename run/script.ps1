. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Set-WinUserLanguageList es-ES -Force -ErrorAction SilentlyContinue; Set-Culture es-ES
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null
Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nfocus = `"aura`"`n[taskbar]`nstyle = `"hidden`""
Start-Process notepad; Start-Sleep -Milliseconds 400; Start-Process explorer C:\Windows; Start-Process mspaint; Start-Process taskmgr
# a window that cannot be narrower than 1300 or lower than 700
$src = @'
Add-Type -AssemblyName System.Windows.Forms
$f = New-Object System.Windows.Forms.Form; $f.Text = 'Stubborn'; $f.MinimumSize = New-Object System.Drawing.Size 1300, 700; $f.Size = New-Object System.Drawing.Size 1300, 700
[System.Windows.Forms.Application]::Run($f)
'@
Set-Content stub.ps1 $src
Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', (Resolve-Path stub.ps1).Path
Start-Sleep -Seconds 6
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Milliseconds 3500
Save-Shot a1.png; Loom dump; Start-Sleep -Milliseconds 200
Loom focus-last; Start-Sleep -Milliseconds 1200; Loom focus-left; Start-Sleep -Milliseconds 1500; Save-Shot a2.png; Front
Loom focus-first; Start-Sleep -Milliseconds 1200; Save-Shot a3.png; Front
# the focused window dies: the one beside it must get the keyboard
$n = Get-Process notepad | Select-Object -First 1; "closing $($n.MainWindowTitle)"; $n.CloseMainWindow() | Out-Null; Start-Sleep -Milliseconds 1200; Front
Loom fullscreen; Start-Sleep -Milliseconds 1500; Save-Shot a4.png; Loom fullscreen; Start-Sleep -Milliseconds 1200; Save-Shot a5.png
Loom dump; Start-Sleep -Milliseconds 300
# a launcher has the keyboard (an unmanaged, topmost tool window) and a program opens meanwhile
$l = @'
Add-Type -AssemblyName System.Windows.Forms
$f = New-Object System.Windows.Forms.Form; $f.Text = 'Launcher'; $f.FormBorderStyle = 'None'; $f.TopMost = $true; $f.ShowInTaskbar = $false; $f.Size = New-Object System.Drawing.Size 600, 60; $f.StartPosition = 'CenterScreen'
[System.Windows.Forms.Application]::Run($f)
'@
Set-Content launcher.ps1 $l
Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', (Resolve-Path launcher.ps1).Path
Start-Sleep -Seconds 4; "launcher open"; Front
Loom dump; Start-Sleep -Milliseconds 200
Get-Process mspaint | Select-Object -First 1 | ForEach-Object { $_.CloseMainWindow() | Out-Null }; Start-Sleep -Milliseconds 1500; "a managed window closed meanwhile"; Front
Save-Shot a7.png
Loom focus-right; Start-Sleep -Milliseconds 900; "the user moves along the strip"; Front
Show-Usage $p 'after'
$a = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 4; $p.Refresh(); "idle 4 s: {0:n0} ms" -f ($p.TotalProcessorTime.TotalMilliseconds - $a)
Loom quit
$p.WaitForExit(5000) | Out-Null
"exit: $($p.ExitCode)"; Start-Sleep -Milliseconds 500; Save-Shot a6.png
Get-Content ../out/err.txt
