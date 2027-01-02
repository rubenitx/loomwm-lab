# The film of the README. Needs only loomwm.exe and loomc.exe beside it: film.sh sends it and film.py makes
# the moving picture of what comes back.
. ./stagehands.ps1
. ./scale.ps1
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
Add-Type -Namespace K -Name B -MemberDefinition '[DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, System.IntPtr extra);'
function Send($k, $ms) { [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
function Type-Slowly([string[]]$keys, $ms) { foreach ($k in $keys) { Send $k $ms } }
Settings "[look]`nappearance = `"dark`"`nmotion = 1.6`n[updates]`ncheck = false`n[taskbar]`nstyle = `"hidden`"`n[[workspace]]`nnumber = 1`nname = `"Web`"`n[[workspace]]`nnumber = 2`nname = `"Code`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
Open-Desk
Loom focus-first; Start-Sleep -Seconds 3; Move-To 1500 1078; Save-Shot d0.png
$rec = Start-Process $ffmpeg -ArgumentList '-nostdin', '-y', '-f', 'gdigrab', '-framerate', '30', '-draw_mouse', '1', '-i', 'desktop', '-t', '56', '-c:v', 'libx264', '-preset', 'ultrafast', '-qp', '8', '-pix_fmt', 'yuv444p', '../out/demo.mp4' -PassThru -RedirectStandardError ../out/ff.txt -WindowStyle Hidden
Start-Sleep -Milliseconds 2500
$t0 = Get-Date; function Mark($w) { "{0,6:n2} {1}" -f ((Get-Date) - $t0).TotalSeconds, $w }
# Where Stop is on the card of the timer, at this size and scale (see card.png if it ever misses).
$stopX = 1815; $stopY = 213
Mark 'walk'; foreach ($i in 1..2) { Loom focus-right; Start-Sleep -Milliseconds 1300 }
Mark 'wide'; Loom wide; Start-Sleep -Milliseconds 1200; Loom wide; Start-Sleep -Milliseconds 1200
Mark 'hold'; [K.B]::keybd_event(0x12, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 2200; [K.B]::keybd_event(0x12, 0, 2, [IntPtr]::Zero); Start-Sleep -Milliseconds 700
Mark 'overview'; Loom overview; Start-Sleep -Milliseconds 1500
Mark 'hover'; Glide 1500 1078 760 480 26; Start-Sleep -Milliseconds 500
Mark 'carry'; Press; Glide 760 480 960 842 34; Start-Sleep -Milliseconds 500; Release; Start-Sleep -Milliseconds 1700
Mark 'in'; Loom overview; Start-Sleep -Milliseconds 1700; Move-To 1500 1078
# Back among the others, the code in hand beside the pale page: what follows is seen against them.
Mark 'back'; Loom workspace-1; Start-Sleep -Milliseconds 1100; Loom focus-first; Start-Sleep -Milliseconds 500; Loom focus-right; Start-Sleep -Milliseconds 900
Mark 'sum'; Loom search; Start-Sleep -Milliseconds 900; Type-Slowly '2', '0', '{%}', ' ', 'o', 'f', ' ', '3', '5', '0' 110; Start-Sleep -Milliseconds 1500
Mark 'timer'; Send '{BS 10}' 300; Type-Slowly 't', 'i', 'm', 'e', 'r', ' ', '5', ' ', 't', 'e', 'a' 100; Start-Sleep -Milliseconds 900; Send '{ENTER}' 2000
Mark 'card'; Loom clock; Start-Sleep -Milliseconds 1700; Save-Shot card.png; Glide 1500 1078 $stopX $stopY 20; Start-Sleep -Milliseconds 300; Press; Release; Start-Sleep -Milliseconds 800; Send '{ESC}' 500; Move-To 1500 1078; Start-Sleep -Milliseconds 300
Mark 'dim'; Loom dim; Start-Sleep -Milliseconds 2000; Loom dim; Start-Sleep -Milliseconds 900
Mark 'move'; Loom move-left; Start-Sleep -Milliseconds 1500; Mark 'undo'; Loom undo; Start-Sleep -Milliseconds 1700
Mark 'settings'; Loom settings; Start-Sleep -Milliseconds 1900; foreach ($i in 1..2) { Send '{RIGHT}' 1300 }; Loom settings; Start-Sleep -Milliseconds 1500
# Back to where it began, so that the end joins the beginning: the window carried away comes back.
Mark 'home'; Loom undo; Start-Sleep -Milliseconds 1300; Loom focus-first; Start-Sleep -Milliseconds 1500
Mark 'end'; Save-Shot d1.png
$rec.WaitForExit(30000) | Out-Null
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
