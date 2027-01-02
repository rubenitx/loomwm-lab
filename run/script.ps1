# The film of the README. Needs only loomwm.exe and loomc.exe beside it: film.sh sends it and film.py makes
# the moving picture of what comes back.
. ./stagehands.ps1
. ./scale.ps1
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
Add-Type -Namespace K -Name B -MemberDefinition '[DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, System.IntPtr extra);'
function Send($k, $ms) { [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
function Type-Slowly([string[]]$keys, $ms) { foreach ($k in $keys) { Send $k $ms } }
Settings "[look]`nappearance = `"dark`"`nmotion = 1.2`n[updates]`ncheck = false`n[taskbar]`nstyle = `"hidden`"`n[[workspace]]`nnumber = 1`nname = `"Web`"`n[[workspace]]`nnumber = 2`nname = `"Files`"`n[[workspace]]`nnumber = 3`nname = `"Code`""
# Pages that move by themselves would make every picture of the film a new one.
$flags += '--force-prefers-reduced-motion'
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
Open-Desk
# The folder waits on a second workspace, so that there are two places to look at from the third.
Loom focus-last; Start-Sleep -Seconds 1; Loom move-to-workspace-2; Start-Sleep -Seconds 2; Loom workspace-1; Start-Sleep -Seconds 2
Loom overview; Start-Sleep -Seconds 2; Save-Shot pre.png; Loom overview; Start-Sleep -Seconds 2
Loom focus-first; Start-Sleep -Seconds 3; Move-To 1500 1078; Save-Shot d0.png
$rec = Start-Process $ffmpeg -ArgumentList '-nostdin', '-y', '-f', 'gdigrab', '-framerate', '30', '-draw_mouse', '1', '-i', 'desktop', '-t', '60', '-c:v', 'libx264', '-preset', 'ultrafast', '-qp', '8', '-pix_fmt', 'yuv444p', '../out/demo.mp4' -PassThru -RedirectStandardError ../out/ff.txt -WindowStyle Hidden
Start-Sleep -Milliseconds 2500
$t0 = Get-Date; function Mark($w) { "{0,6:n2} {1}" -f ((Get-Date) - $t0).TotalSeconds, $w }
# Where Stop is on the card of the timer, at this size and scale (see card.png if it ever misses).
$stopX = 1815; $stopY = 213
# Where the numbers of the island are when the third workspace is the one in view, the icon of the terminal
# there and the place it is carried to, and New workspace and the terminal in the overview (see pre.png and
# island.png if they ever miss).
$one = 850; $two = 965; $term = 1083; $back = 893
$from = 1110, 365; $to = 960, 1010
Mark 'walk'; foreach ($i in 1..2) { Loom focus-right; Start-Sleep -Milliseconds 1000 }
Mark 'hold'; [K.B]::keybd_event(0x12, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 1600; [K.B]::keybd_event(0x12, 0, 2, [IntPtr]::Zero); Start-Sleep -Milliseconds 600
Mark 'overview'; Loom overview; Start-Sleep -Milliseconds 1400
Mark 'carry'; Glide 1500 1078 $from[0] $from[1] 24; Start-Sleep -Milliseconds 300; Press; Glide $from[0] $from[1] $to[0] $to[1] 30; Start-Sleep -Milliseconds 400; Release; Start-Sleep -Milliseconds 1400
Mark 'in'; Loom overview; Start-Sleep -Milliseconds 1400
Mark 'glimpse'; Glide 1500 1078 $one 32 22; Start-Sleep -Milliseconds 1100; Save-Shot island.png; Glide $one 32 $two 32 10; Start-Sleep -Milliseconds 900
# The terminal goes home by its icon; held over the first workspace, that desk is seen.
Mark 'icon'; Glide $two 32 $term 32 10; Start-Sleep -Milliseconds 300; Press; Glide $term 32 $back 32 26; Start-Sleep -Milliseconds 1100; Release; Start-Sleep -Milliseconds 600; Move-To 1500 1078; Start-Sleep -Milliseconds 400
# Back among the others, the code in hand beside the pale page: what follows is seen against them.
Mark 'back'; Loom workspace-1; Start-Sleep -Milliseconds 900; Loom focus-first; Start-Sleep -Milliseconds 150; Loom focus-right; Start-Sleep -Milliseconds 800
Mark 'search'; Loom search; Start-Sleep -Milliseconds 800; Send '{DOWN}' 600; Send '{DOWN}' 800
Mark 'sum'; Type-Slowly '2', '0', '{%}', ' ', 'o', 'f', ' ', '3', '5', '0' 100; Start-Sleep -Milliseconds 1100
Mark 'timer'; Send '{BS 10}' 200; Type-Slowly 't', 'i', 'm', 'e', 'r', ' ', '5', ' ', 't', 'e', 'a' 80; Start-Sleep -Milliseconds 700; Send '{ENTER}' 1400
Mark 'card'; Loom clock; Start-Sleep -Milliseconds 1200; Save-Shot card.png; Glide 1500 1078 $stopX $stopY 16; Start-Sleep -Milliseconds 200; Press; Release; Start-Sleep -Milliseconds 500; Send '{ESC}' 300; Move-To 1500 1078; Start-Sleep -Milliseconds 300
Mark 'dim'; Loom dim; Start-Sleep -Milliseconds 1600; Loom dim; Start-Sleep -Milliseconds 700
Mark 'tabs'; Loom tabs; Start-Sleep -Milliseconds 1300; Mark 'turn'; Loom focus-up; Start-Sleep -Milliseconds 1200; Loom focus-down; Start-Sleep -Milliseconds 1200; Loom undo; Start-Sleep -Milliseconds 900
Mark 'move'; Loom move-left; Start-Sleep -Milliseconds 1100; Mark 'undo'; Loom undo; Start-Sleep -Milliseconds 1200
Mark 'settings'; Loom settings; Start-Sleep -Milliseconds 1300; Send '{RIGHT}' 1300; Loom settings; Start-Sleep -Milliseconds 900
# Everything is where it began: only the hand goes back to the first, so that the end joins the beginning.
Mark 'home'; Loom focus-first; Start-Sleep -Milliseconds 1100
Mark 'end'; Save-Shot d1.png
$rec.WaitForExit(30000) | Out-Null
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
