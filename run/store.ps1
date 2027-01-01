. ./lib.ps1
. ./mouse.ps1
. ./tools.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Get-Wez; "wezterm: $wez"
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null; Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 3
function State($w) { "--- $w"; & ./loomc.exe state | Where-Object { $_ -notmatch '^monitor' } }
Start-Process 'ms-settings:display'; Start-Sleep -Seconds 5; Start-Process wt.exe; Start-Sleep -Seconds 4
Start-Process 'explorer.exe' 'shell:AppsFolder\Microsoft.WindowsCalculator_8wekyb3d8bbwe!App'; Start-Sleep -Seconds 4
State 'store programs'; Save-Shot s1.png
$w = Start-Process $wez -PassThru -RedirectStandardError ../out/wez.txt; Start-Sleep -Seconds 8
"wezterm alive: $(-not $w.HasExited) code $($w.ExitCode) title <$((Get-Process -Id $w.Id -ErrorAction SilentlyContinue).MainWindowTitle)>"; State 'wezterm'; Save-Shot s2.png
Set-Content spin.ps1 '$n = 0; while ($true) { $Host.UI.RawUI.WindowTitle = "$([char](0x2801 + ($n % 7))) building"; $n++; Start-Sleep -Milliseconds 80 }'
$w2 = Start-Process $wez -ArgumentList 'start', '--', 'powershell.exe', '-NoLogo', '-NoProfile', '-File', (Resolve-Path spin.ps1).Path -PassThru; Start-Sleep -Seconds 6; State 'two terminals, one with a title that turns'; Save-Shot s3.png
Show-Usage $p 'with it'; Start-Sleep -Seconds 10; Show-Usage $p '10 s later'
Loom width-next; Start-Sleep -Milliseconds 1500; Loom stack; Start-Sleep -Milliseconds 1500; State 'wider and stacked'; Save-Shot s4.png
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
