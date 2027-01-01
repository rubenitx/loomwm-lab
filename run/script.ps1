. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Set-WinUserLanguageList es-ES -Force -ErrorAction SilentlyContinue; Set-Culture es-ES
Start-Process notepad; Start-Sleep -Milliseconds 400; Start-Process explorer C:\Windows; Start-Process mspaint; Start-Process taskmgr
Start-Sleep -Seconds 4
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Milliseconds 3500
Show-Usage $p 'before'
Loom settings; Record-Region 400 0 1120 760 800 o
Start-Sleep -Milliseconds 600; Save-Shot p1.png
foreach ($i in 2..7) { [System.Windows.Forms.SendKeys]::SendWait('{RIGHT}'); if ($i -eq 4) { Record-Region 400 0 1120 760 500 t }; Start-Sleep -Milliseconds 900; Save-Shot "p$i.png" }
Show-Usage $p 'open'
[System.Windows.Forms.SendKeys]::SendWait('{RIGHT}'); Start-Sleep -Milliseconds 700
# the slider of the gap, dragged with the real mouse
Add-Type -Namespace Lab -Name M -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y); [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint x, uint y, uint d, System.IntPtr e);'
function Move-To($x, $y) { [void][Lab.M]::SetCursorPos($x, $y); [Lab.M]::mouse_event(1, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
function Press { [Lab.M]::mouse_event(2, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
function Release { [Lab.M]::mouse_event(4, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
Move-To 780 451; Press; foreach ($x in 790,800,820,840,860,880) { Move-To $x 451 }; Release
Start-Sleep -Milliseconds 900; Save-Shot g1.png
Get-Content "$env:APPDATA\loomwm\settings.toml" | Select-String 'gap' | Out-String
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Record-Region 400 0 1120 760 600 c
Start-Sleep -Milliseconds 700; Save-Shot end.png; Front
Add-Content "$env:APPDATA\loomwm\settings.toml" "`n[island]`nclock = 7"
Start-Sleep -Milliseconds 700; Save-Shot bad.png
Show-Usage $p 'after'
$a = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 4; $p.Refresh(); "idle 4 s: {0:n0} ms" -f ($p.TotalProcessorTime.TotalMilliseconds - $a)
Loom quit
$p.WaitForExit(5000) | Out-Null
"exit: $($p.ExitCode)"
Get-Content ../out/err.txt
