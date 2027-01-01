. ./lib.ps1
. ./mouse.ps1
. ./tools.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Get-Code; Get-Wez
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
New-Item -ItemType Directory -Force C:\loom\core | Out-Null; Copy-Item strip.blood.txt C:\loom\core\strip.blood
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null; Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 3
function State($w) { "--- $w"; & ./loomc.exe state | Where-Object { $_ -notmatch '^monitor' } }
function Go($t) { Loom search; Start-Sleep -Milliseconds 700; [System.Windows.Forms.SendKeys]::SendWait($t); Start-Sleep -Milliseconds 700; [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep -Milliseconds 1200; Front }
# They open one after another while loomwm runs, as in a working day.
Start-Process C:\code\Code.exe -ArgumentList 'C:\loom', 'C:\loom\core\strip.blood'; Start-Sleep -Seconds 14; State 'vs code'; Save-Shot a1.png
Start-Process $wez; Start-Sleep -Seconds 6; State 'and wezterm'; Save-Shot a2.png
Start-Process explorer C:\Windows; Start-Sleep -Seconds 3; Start-Process notepad; Start-Sleep -Seconds 3
Start-Process 'ms-settings:display'; Start-Sleep -Seconds 5; State 'explorer, notepad and the settings of Windows'; Save-Shot a3.png
Loom focus-first; Start-Sleep -Milliseconds 900; Loom width-next; Start-Sleep -Milliseconds 1200; State 'wider'; Loom width-previous; Start-Sleep -Milliseconds 1200
Loom move-right; Start-Sleep -Milliseconds 1200; State 'taken to the right'; Loom mosaic; Start-Sleep -Milliseconds 2200; State 'mosaic'; Save-Shot a4.png; Loom mosaic; Start-Sleep -Milliseconds 1500
Go 'strip.blood'; [System.Windows.Forms.SendKeys]::SendWait('{F11}'); Start-Sleep -Milliseconds 3000; State 'vs code in full screen'; Save-Shot a5.png
Loom workspace-next; Start-Sleep -Milliseconds 1500; State 'away'; Loom workspace-previous; Start-Sleep -Milliseconds 2000; State 'back'; [System.Windows.Forms.SendKeys]::SendWait('{F11}'); Start-Sleep -Milliseconds 3000; State 'out of full screen'; Save-Shot a6.png
# Closing one with its own button, and a dialog of a program.
Go 'notepad'; [System.Windows.Forms.SendKeys]::SendWait('hola'); Start-Sleep -Milliseconds 400; [System.Windows.Forms.SendKeys]::SendWait('^o'); Start-Sleep -Milliseconds 2500; State 'open dialog'; Save-Shot a7.png; [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 800; [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 800
Show-Usage $p 'after all that'; Start-Sleep -Seconds 10; Show-Usage $p '10 s later'
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
