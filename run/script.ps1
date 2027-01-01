. ./stagehands.ps1
Settings "[look]`nappearance = `"dark`"`nmotion = 2.0`n[taskbar]`nstyle = `"hidden`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
Open-Desk
Loom focus-first; Start-Sleep -Seconds 3; Move-To 1500 1078; Save-Shot d0.png
$rec = Start-Process $ffmpeg -ArgumentList '-nostdin', '-y', '-f', 'gdigrab', '-framerate', '30', '-draw_mouse', '1', '-i', 'desktop', '-t', '44', '-c:v', 'libx264', '-preset', 'ultrafast', '-qp', '8', '-pix_fmt', 'yuv444p', '../out/demo.mp4' -PassThru -RedirectStandardError ../out/ff.txt -WindowStyle Hidden
Start-Sleep -Milliseconds 2500
$t0 = Get-Date; function Mark($w) { "{0,6:n2} {1}" -f ((Get-Date) - $t0).TotalSeconds, $w }
Mark 'walk'; foreach ($i in 1..3) { Loom focus-right; Start-Sleep -Milliseconds 1700 }
Mark 'overview'; Loom overview; Start-Sleep -Milliseconds 2300
Mark 'carry'; Glide 1500 1078 1130 330 30; Start-Sleep -Milliseconds 500; Press; Glide 1130 330 960 760 50; Start-Sleep -Milliseconds 700; Release; Start-Sleep -Milliseconds 2300
Mark 'in'; Loom overview; Start-Sleep -Milliseconds 2600
Mark 'search'; Loom search; Start-Sleep -Milliseconds 1700; foreach ($c in 'l', 'o', 'o', 'm', 's') { [System.Windows.Forms.SendKeys]::SendWait($c); Start-Sleep -Milliseconds 260 }; Start-Sleep -Milliseconds 1300; [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep -Milliseconds 2600
Mark 'settings'; Loom settings; Start-Sleep -Milliseconds 2600; foreach ($i in 1..2) { [System.Windows.Forms.SendKeys]::SendWait('{RIGHT}'); Start-Sleep -Milliseconds 1700 }; Loom settings; Start-Sleep -Milliseconds 2400
Mark 'end'
$rec.WaitForExit(30000) | Out-Null
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
