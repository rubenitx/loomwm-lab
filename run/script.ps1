. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Set-WinUserLanguageList es-ES -Force -ErrorAction SilentlyContinue; Set-Culture es-ES
Start-Process notepad; Start-Sleep -Milliseconds 400; Start-Process explorer C:\Windows; Start-Process mspaint; Start-Process taskmgr
Start-Sleep -Seconds 4
Add-Type -Namespace Lab -Name K -MemberDefinition '[DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint f, System.IntPtr e);'
function Down($vk) { [Lab.K]::keybd_event($vk, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
function Up($vk) { [Lab.K]::keybd_event($vk, 0, 2, [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Milliseconds 900; Record-Region 400 0 1120 760 1500 w
Start-Sleep -Milliseconds 700; Save-Shot w0.png
Down 0x0D; Up 0x0D; Record-Region 400 0 1120 760 500 x; Start-Sleep -Milliseconds 700; Save-Shot w1.png
Down 0x12; Start-Sleep -Milliseconds 250; Down 0x27; Up 0x27; Start-Sleep -Milliseconds 60; Save-Shot w1b.png; Down 0x27; Up 0x27; Up 0x12; Start-Sleep -Milliseconds 600; Save-Shot w1c.png
Down 0x0D; Up 0x0D; Start-Sleep -Milliseconds 700
Down 0x0D; Up 0x0D; Start-Sleep -Milliseconds 700
Down 0x12; Down 0x28; Record-Region 400 0 1120 760 450 y; Up 0x28; Up 0x12; Start-Sleep -Milliseconds 300; Save-Shot w3.png
Down 0x0D; Up 0x0D; Start-Sleep -Milliseconds 700; Down 0x12; Down 0x20; Up 0x20; Up 0x12; Start-Sleep -Milliseconds 700; Save-Shot w4.png
Down 0x0D; Up 0x0D; Start-Sleep -Milliseconds 900; Save-Shot w5.png
Down 0x0D; Up 0x0D; Start-Sleep -Milliseconds 1200; Save-Shot w6.png
Down 0x0D; Up 0x0D; Start-Sleep -Milliseconds 900; Save-Shot w7.png; Front
Show-Usage $p 'after'
Loom quit
$p.WaitForExit(5000) | Out-Null
"exit: $($p.ExitCode)"
Get-Content ../out/err.txt
