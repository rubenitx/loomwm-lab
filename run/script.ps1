. ./lib.ps1
. ./mouse.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Set-WinUserLanguageList es-ES -Force -ErrorAction SilentlyContinue; Set-Culture es-ES
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null
Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""
Start-Process notepad; Start-Sleep -Milliseconds 400; Start-Process explorer C:\Windows; Start-Process mspaint; Start-Process taskmgr
Start-Sleep -Seconds 5
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Milliseconds 3500
Loom overview; Start-Sleep -Milliseconds 1100; Save-Shot o1.png
"--- before"; Loom dump; Start-Sleep -Milliseconds 200
Move-To 700 500; Press; Glide 700 500 900 1040; Start-Sleep -Milliseconds 300; Save-Shot o2.png
Release; Start-Sleep -Milliseconds 900; Save-Shot o3.png; "--- into a new workspace"; Loom dump; Start-Sleep -Milliseconds 200
# back up, beside the first column of the other workspace
Move-To 900 540; Press; Glide 900 540 600 40; Start-Sleep -Milliseconds 300; Save-Shot o4.png
Release; Start-Sleep -Milliseconds 900; Save-Shot o5.png; "--- back beside"; Loom dump; Start-Sleep -Milliseconds 200
Loom overview; Start-Sleep -Milliseconds 900; Save-Shot o6.png; Front
# many windows
foreach ($i in 1..16) { Start-Process notepad; Start-Sleep -Milliseconds 120 }
Start-Sleep -Seconds 3; Save-Shot o7.png
Show-Usage $p 'after'
$a = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 4; $p.Refresh(); "idle 4 s: {0:n0} ms" -f ($p.TotalProcessorTime.TotalMilliseconds - $a)
Loom quit
$p.WaitForExit(5000) | Out-Null
"exit: $($p.ExitCode)"
Get-Content ../out/err.txt
