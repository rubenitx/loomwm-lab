. ./lib.ps1
. ./mouse.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null
Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""
Remove-Item dialog.txt -ErrorAction SilentlyContinue
Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', (Resolve-Path forms.ps1).Path, '-N', '5' -WorkingDirectory $PWD
Start-Sleep -Seconds 5
Start-Process ./loomwm.exe; Start-Sleep -Seconds 4
function Who { (Get-CimInstance Win32_Process -Filter "Name='loomwm.exe'" | ForEach-Object { "$($_.ProcessId)$(if ($_.CommandLine -match '--guardian') { 'g' })" }) -join ' ' }
function State($what) { "=== $what   processes $(Who)   dwm $((Get-Process dwm).Id -join ' ')"; & ./loomc.exe state | Where-Object { $_ -match '^[* ] w' } | ForEach-Object { '  ' + ($_ -replace 'Kind\.', '' -replace 'shown=', 's=' -replace ' Windows PowerShell 5.1', '') } }
Loom focus-first; Start-Sleep -Milliseconds 700; Loom width-next; Start-Sleep -Milliseconds 700
State 'start'; Save-Shot d1.png
"--- the compositor of Windows dies"
Stop-Process -Name dwm -Force; Start-Sleep -Seconds 8
State 'eight seconds later'; Save-Shot d2.png
Loom focus-right; Start-Sleep -Milliseconds 900; Loom focus-right; Start-Sleep -Milliseconds 900; State 'after two commands'; Save-Shot d3.png
Loom search; Start-Sleep -Milliseconds 900; Save-Shot d4.png; Loom search; Start-Sleep -Milliseconds 600
Loom overview; Start-Sleep -Milliseconds 1200; Save-Shot d5.png; Loom overview; Start-Sleep -Milliseconds 900
$p = Get-Process loomwm -ErrorAction SilentlyContinue | Sort-Object WorkingSet64 -Descending | Select-Object -First 1
if ($p) { Show-Usage $p 'now'; $a = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 5; $p.Refresh(); "idle 5 s: {0:n0} ms" -f ($p.TotalProcessorTime.TotalMilliseconds - $a) }
"--- log"; Get-Content "$env:LOCALAPPDATA\loomwm\log*.txt" -ErrorAction SilentlyContinue | Select-Object -Last 20
Loom quit; Start-Sleep -Seconds 2; "left: $(Who)"
