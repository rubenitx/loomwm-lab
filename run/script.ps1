. ./stagehands.ps1
. ./scale.ps1
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
$send = { param($k, $ms = 350) [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
Add-Type -Namespace K -Name B -MemberDefinition '[DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, System.IntPtr extra);'
$names = "`n[taskbar]`nstyle = `"hidden`"`n[[workspace]]`nnumber = 1`nname = `"Web`"`n[[workspace]]`nnumber = 2`nname = `"Mail`"`n[[workspace]]`nnumber = 3`nname = `"Files`""
Settings "[look]`nappearance = `"dark`"$names"
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
Open-Desk
Loom focus-first; Start-Sleep -Seconds 2; Move-To 1500 1078; Save-Shot desk.png
foreach ($i in 1..2) { Loom focus-right; Start-Sleep -Milliseconds 900 }; Loom overview; Start-Sleep -Milliseconds 1800; Save-Shot pos-overview.png; Loom overview; Start-Sleep -Milliseconds 1100; Loom focus-first; Start-Sleep -Milliseconds 900
[K.B]::keybd_event(0x12, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 1700; Save-Shot reminder.png; [K.B]::keybd_event(0x12, 0, 2, [IntPtr]::Zero); Start-Sleep -Milliseconds 1000
Loom focus-last; Start-Sleep -Milliseconds 900; Loom move-to-workspace-3; Start-Sleep -Milliseconds 1200; Loom workspace-1; Start-Sleep -Milliseconds 1000; Loom focus-last; Start-Sleep -Milliseconds 900; Loom move-to-workspace-2; Start-Sleep -Milliseconds 1200; Loom workspace-1; Start-Sleep -Milliseconds 1000; Loom focus-first; Start-Sleep -Milliseconds 900; Loom focus-right; Start-Sleep -Milliseconds 900
Loom overview; Start-Sleep -Milliseconds 1800; Save-Shot overview.png; Loom overview; Start-Sleep -Milliseconds 1200
Loom search; Start-Sleep -Milliseconds 900; & $send 'wi' 1500; Save-Shot search.png; & $send '{ESC}' 900
Loom clock; Start-Sleep -Milliseconds 1700; Save-Shot clock.png; & $send '{ESC}' 900
Loom settings; Start-Sleep -Milliseconds 1900; Save-Shot strip.png; foreach ($n in 'islands', 'light', 'shortcuts', 'keyboard', 'programs', 'general') { & $send '{RIGHT}' 1100; Save-Shot "$n.png" }; Loom settings; Start-Sleep -Milliseconds 1200
Loom welcome; Start-Sleep -Milliseconds 2200; Save-Shot welcome0.png; & $send '{ENTER}' 3600; Save-Shot welcome1.png; & $send '{ENTER}' 3300; Save-Shot welcome2.png; & $send '{ENTER}' 1600; & $send '{ENTER}' 2100; Save-Shot welcome4.png; & $send '{ESC}' 1000
Settings "[look]`nappearance = `"light`"$names"; Start-Sleep -Seconds 2; Loom settings; Start-Sleep -Milliseconds 1900; Save-Shot strip-light.png; & $send '{RIGHT}' 1000; & $send '{RIGHT}' 1100; Save-Shot light-light.png; Loom settings; Start-Sleep -Milliseconds 1200
Loom clock; Start-Sleep -Milliseconds 1700; Save-Shot clock-light.png; & $send '{ESC}' 900
Loom welcome; Start-Sleep -Milliseconds 2200; & $send '{ENTER}' 1000; & $send '{ENTER}' 3300; Save-Shot welcome2-light.png; & $send '{ESC}' 1000
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
