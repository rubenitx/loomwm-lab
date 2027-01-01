. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Set-WinUserLanguageList es-ES -Force -ErrorAction SilentlyContinue; Set-Culture es-ES
Start-Process notepad; Start-Sleep -Milliseconds 400; Start-Process explorer C:\Windows; Start-Process mspaint; Start-Process taskmgr
Start-Sleep -Seconds 4
Add-Type -Namespace Lab -Name M -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y); [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint x, uint y, int d, System.IntPtr e);'
function Move-To($x, $y) { [void][Lab.M]::SetCursorPos($x, $y); [Lab.M]::mouse_event(1, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
function Press { [Lab.M]::mouse_event(2, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
function Release { [Lab.M]::mouse_event(4, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
function Wheel($d) { [Lab.M]::mouse_event(0x800, 0, 0, $d, [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Milliseconds 3500
Save-Shot s0.png
Move-To 1850 26; Press; Release; Record-Region 1480 0 440 560 700 o
Start-Sleep -Milliseconds 900; Save-Shot s1.png
[System.Windows.Forms.SendKeys]::SendWait('{RIGHT}'); Record-Region 1480 0 440 560 300 n; Start-Sleep -Milliseconds 400; Save-Shot s2.png
$a = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 4; $p.Refresh(); "panel open 4 s: {0:n0} ms" -f ($p.TotalProcessorTime.TotalMilliseconds - $a)
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 800; Save-Shot s3.png; Front
Move-To 960 26; Wheel -120; Start-Sleep -Milliseconds 700; Front; Wheel -120; Start-Sleep -Milliseconds 700; Front; Wheel 120; Start-Sleep -Milliseconds 700; Front
Loom settings; Start-Sleep -Milliseconds 1200; Save-Shot p1.png
Loom pause; Start-Sleep -Milliseconds 700; [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 700; Save-Shot p2.png
Loom pause
Show-Usage $p 'after'
$a = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 4; $p.Refresh(); "idle 4 s: {0:n0} ms" -f ($p.TotalProcessorTime.TotalMilliseconds - $a)
Loom dump; Start-Sleep -Milliseconds 300
Loom quit
$p.WaitForExit(5000) | Out-Null
"exit: $($p.ExitCode)"
Get-Content ../out/err.txt
