. ./stagehands.ps1
. ./scale.ps1
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
Add-Type -Namespace K -Name B -MemberDefinition '[DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, System.IntPtr extra);'
Settings "[look]`nappearance = `"dark`"`nmotion = 1.6`n[taskbar]`nstyle = `"hidden`"`n[[workspace]]`nnumber = 1`nname = `"Web`"`n[[workspace]]`nnumber = 2`nname = `"Code`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
Open-Desk
Loom focus-first; Start-Sleep -Seconds 3; Move-To 1500 1078; Save-Shot d0.png
$rec = Start-Process $ffmpeg -ArgumentList '-nostdin', '-y', '-f', 'gdigrab', '-framerate', '30', '-draw_mouse', '1', '-i', 'desktop', '-t', '46', '-c:v', 'libx264', '-preset', 'ultrafast', '-qp', '8', '-pix_fmt', 'yuv444p', '../out/demo.mp4' -PassThru -RedirectStandardError ../out/ff.txt -WindowStyle Hidden
Start-Sleep -Milliseconds 2500
$t0 = Get-Date; function Mark($w) { "{0,6:n2} {1}" -f ((Get-Date) - $t0).TotalSeconds, $w }
Mark 'walk'; foreach ($i in 1..2) { Loom focus-right; Start-Sleep -Milliseconds 1600 }
Mark 'wide'; Loom wide; Start-Sleep -Milliseconds 1500; Loom wide; Start-Sleep -Milliseconds 1500
Mark 'hold'; [K.B]::keybd_event(0x12, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 2700; [K.B]::keybd_event(0x12, 0, 2, [IntPtr]::Zero); Start-Sleep -Milliseconds 1100
Mark 'overview'; Loom overview; Start-Sleep -Milliseconds 1900
Mark 'hover'; Glide 1500 1078 760 480 34; Start-Sleep -Milliseconds 900
Mark 'carry'; Press; Glide 760 480 960 842 46; Start-Sleep -Milliseconds 700; Release; Start-Sleep -Milliseconds 2300
Mark 'in'; Loom overview; Start-Sleep -Milliseconds 2400; Move-To 1500 1078
Mark 'search'; Loom search; Start-Sleep -Milliseconds 1400; foreach ($c in 'l', 'o', 'o', 'm', 's') { [System.Windows.Forms.SendKeys]::SendWait($c); Start-Sleep -Milliseconds 230 }; Start-Sleep -Milliseconds 1100; [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep -Milliseconds 2300
Mark 'settings'; Loom settings; Start-Sleep -Milliseconds 2200; foreach ($i in 1..2) { [System.Windows.Forms.SendKeys]::SendWait('{RIGHT}'); Start-Sleep -Milliseconds 1600 }; Loom settings; Start-Sleep -Milliseconds 2200
Mark 'end'
$rec.WaitForExit(30000) | Out-Null
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
