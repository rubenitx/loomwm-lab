. ./stagehands.ps1
. ./scale.ps1
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
$send = { param($k, $ms = 350) [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
Set-Culture es-ES
Remove-Item "$env:APPDATA\loomwm\settings.toml" -ErrorAction SilentlyContinue
Open-Desk
Move-To 1900 1060
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Seconds 4; Save-Shot w0.png
& $send '{ENTER}' 2100; Save-Shot w1-pressed.png
& $send '{ENTER}' 1000; Save-Shot w2-a.png; Start-Sleep -Milliseconds 1060; Save-Shot w2-b.png
& $send '{ENTER}' 2000; & $send '{ENTER}' 2000; Save-Shot w4.png
& $send '{ENTER}' 800; Save-Shot w5-a.png; Start-Sleep -Milliseconds 1300; Save-Shot w5-b.png; Start-Sleep -Milliseconds 1100; Save-Shot w5-c.png
& $send '{ENTER}' 900; & $send '{ENTER}' 900; & $send '{ENTER}' 1500; Save-Shot w8-first.png
& $send '{ENTER}' 2500; Save-Shot x-after.png; & ./loomc.exe state
# Again, from the settings: General, See it again, with the keyboard.
Loom welcome; Start-Sleep -Milliseconds 1800; foreach ($i in 1..8) { & $send '{ENTER}' 500 }; Start-Sleep -Milliseconds 900; Save-Shot w8-again.png; & $send '{ENTER}' 1200; Save-Shot x-closed.png
Get-Content "$env:APPDATA\loomwm\settings.toml" | Select-Object -First 6
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"
