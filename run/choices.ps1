. ./stagehands.ps1
. ./scale.ps1
. ./mouse.ps1
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
$send = { param($k, $ms = 350) [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
function Tap-At($x, $y, $ms = 600) { Move-To $x $y; Start-Sleep -Milliseconds 150; Button 2; Start-Sleep -Milliseconds 60; Button 4; Start-Sleep -Milliseconds $ms }
Set-Culture es-ES
Open-Desk
Move-To 1900 1060
# Another program has the shortcut of the search.
Set-Content taker.ps1 @'
Add-Type -Namespace Lab -Name T -MemberDefinition '[DllImport("user32.dll")] public static extern bool RegisterHotKey(System.IntPtr h, int id, uint m, uint vk);'
[Lab.T]::RegisterHotKey([IntPtr]::Zero, 1, 1, 0x20); Start-Sleep 600
'@
$t = Start-Process pwsh -ArgumentList '-NoProfile', '-File', 'taker.ps1' -PassThru -WindowStyle Hidden; Start-Sleep -Seconds 3
Settings "[look]`nappearance = `"dark`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
Loom welcome; Start-Sleep -Milliseconds 2200
& $send '{ENTER}' 2600; Save-Shot c1-half.png
Tap-At 1168 780 3400; Save-Shot c1-third.png
Tap-At 972 632 900; Save-Shot c1-another.png
& $send '{ENTER}' 2600; Tap-At 1034 567 700; Save-Shot c2-clicked-key.png; Move-To 1900 1060
Start-Sleep -Seconds 5; Save-Shot c2-after.png
& $send '{ENTER}' 1500; & $send '{ENTER}' 2000; Save-Shot c4-solo-on.png
Tap-At 1338 780 1300; Save-Shot c4-solo-off.png
Tap-At 1338 780 1300; Save-Shot c4-solo-again.png
& $send '{ENTER}' 2000; Save-Shot c5-stays.png
Tap-At 1306 780 300; Record-Region 310 10 1300 560 700 bar; Save-Shot c5-hides.png
& $send '{ENTER}' 2300; Save-Shot c6-taken.png
& $send '{ENTER}' 2000; Save-Shot c7-light.png
Tap-At 1900 1060 100; Save-Shot c7b.png
& $send '{ESC}' 900
Get-Content "$env:APPDATA\loomwm\settings.toml" | Where-Object { $_ -notmatch '^\s*#' -and $_ -match '\S' }
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"; Stop-Process $t
Get-Content ../out/err.txt | Where-Object { $_ -match 'panic|trap|crash' } | Select-Object -First 5
