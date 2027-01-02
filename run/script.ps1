# The pictures of the README, all from one desk. Needs only loomwm.exe and loomc.exe beside it: pictures.sh
# sends it and encode.py makes the pictures of what comes back.
. ./stagehands.ps1
. ./scale.ps1
. ./media-page.ps1
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
$send = { param($k, $ms = 350) [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
Add-Type -Namespace K -Name B -MemberDefinition '[DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, System.IntPtr extra);'
$names = "`n[updates]`ncheck = false`n[taskbar]`nstyle = `"hidden`"`n[[workspace]]`nnumber = 1`nname = `"Web`"`n[[workspace]]`nnumber = 2`nname = `"Docs`"`n[[workspace]]`nnumber = 3`nname = `"Files`""
$dark = "[look]`nappearance = `"dark`"$names"
Settings $dark
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
Open-Desk
Loom focus-first; Start-Sleep -Seconds 2; Move-To 1500 1078; Save-Shot desk.png
foreach ($i in 1..2) { Loom focus-right; Start-Sleep -Milliseconds 900 }; Loom overview; Start-Sleep -Milliseconds 1800; Loom overview; Start-Sleep -Milliseconds 1100; Loom focus-first; Start-Sleep -Milliseconds 900
[K.B]::keybd_event(0x12, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 1700; Save-Shot reminder.png; [K.B]::keybd_event(0x12, 0, 2, [IntPtr]::Zero); Start-Sleep -Milliseconds 1000
Loom focus-last; Start-Sleep -Milliseconds 900; Loom move-to-workspace-3; Start-Sleep -Milliseconds 1200; Loom workspace-1; Start-Sleep -Milliseconds 1000; Loom focus-last; Start-Sleep -Milliseconds 900; Loom move-to-workspace-2; Start-Sleep -Milliseconds 1200; Loom workspace-1; Start-Sleep -Milliseconds 1000; Loom focus-first; Start-Sleep -Milliseconds 900; Loom focus-right; Start-Sleep -Milliseconds 900
Loom overview; Start-Sleep -Milliseconds 1800; Save-Shot overview.png; Loom overview; Start-Sleep -Milliseconds 1200
Loom search; Start-Sleep -Milliseconds 900; & $send 'wi' 1500; Save-Shot search.png; & $send '{ESC}' 900
Loom welcome; Start-Sleep -Milliseconds 2200; & $send '{ENTER}' 3600; & $send '{ENTER}' 3300; Save-Shot welcome.png; & $send '{ESC}' 1000
Settings "[look]`nappearance = `"light`"$names"; Start-Sleep -Seconds 2; Loom settings; Start-Sleep -Milliseconds 1900; Save-Shot settings.png; Loom settings; Start-Sleep -Milliseconds 1200

# More than windows. Those that are cut close have no name of a window at the left, and the bare ones an
# empty workspace behind, so that nothing is left half said at an edge.
$bare = $dark.Replace("[taskbar]", "[island]`ntitle = false`n[taskbar]")
Settings $bare; Start-Sleep -Seconds 2; Loom workspace-5; Start-Sleep -Milliseconds 1500
Loom search; Start-Sleep -Milliseconds 900; & $send '20{%} of 350' 1500; Save-Shot answers.png; & $send '{ESC}' 900
# The window chosen in the search, seen beside it.
Settings $bare.Replace("title = false", "title = false`nclock = false"); Start-Sleep -Seconds 2
Loom search; Start-Sleep -Milliseconds 900; & $send '{DOWN}' 1800; Save-Shot preview.png; & $send '{ESC}' 900
# Another workspace, seen from here with the pointer on its place in the island.
Settings $bare.Replace("name = `"Web`"", "name = `"Web`"`nicon = `"globe`"").Replace("name = `"Docs`"", "name = `"Docs`"`nicon = `"book`"").Replace("name = `"Files`"", "name = `"Files`"`nicon = `"briefcase`""); Start-Sleep -Seconds 2
Glide 1500 1078 958 32 20; Start-Sleep -Milliseconds 2000; Save-Shot glimpse.png; Move-To 1500 1078; Start-Sleep -Milliseconds 900
# A timer of one minute, to see the island when the time is up; it folds by itself after half a minute.
Loom search; Start-Sleep -Milliseconds 900; & $send 'timer 1 tea' 900; & $send '{ENTER}' 62000; Save-Shot timer.png; Start-Sleep -Seconds 31
Loom workspace-1; Start-Sleep -Milliseconds 1200
# Workspaces with a picture and the programs that open in them.
$full = $dark.Replace("name = `"Web`"", "name = `"Web`"`nicon = `"globe`"").Replace("name = `"Docs`"", "name = `"Docs`"`nicon = `"book`"").Replace("name = `"Files`"", "name = `"Files`"`nicon = `"briefcase`"")
$rules = "`n[[rule]]`napp = `"msedge.exe`"`nspace = 1`n[[rule]]`napp = `"code.exe`"`nspace = 1`n[[rule]]`napp = `"windowsterminal.exe`"`nspace = 1"
Settings "$full$rules"; Start-Sleep -Seconds 2; Loom settings; Start-Sleep -Milliseconds 1900; & $send '{RIGHT}' 1500; Save-Shot spaces.png; Loom settings; Start-Sleep -Milliseconds 1200
# Yours with a shortcut.
$yours = "`n[[open]]`nkeys = `"mod+shift+t`"`nwhat = `"wt.exe`"`nname = `"Terminal`"`n[[open]]`nkeys = `"mod+shift+v`"`nwhat = `"C:\\code\\Code.exe`"`nname = `"Visual Studio Code`"`n[[open]]`nkeys = `"mod+shift+g`"`nwhat = `"C:\\loom`"`nname = `"The project folder`"`n[[open]]`nkeys = `"mod+shift+w`"`nwhat = `"https://blood-lang.org`"`nname = `"blood-lang.org`""
Settings "$dark$yours"; Start-Sleep -Seconds 2; Loom settings; Start-Sleep -Milliseconds 1900; foreach ($i in 1..4) { & $send '{RIGHT}' 900 }; Start-Sleep -Seconds 1; Save-Shot yours.png; Loom settings; Start-Sleep -Milliseconds 1200
Settings $full; Start-Sleep -Seconds 2
# The rest in the dark: the code in hand, the pale page beside it goes out.
Loom workspace-1; Start-Sleep -Milliseconds 900; Loom focus-first; Start-Sleep -Milliseconds 900; Loom focus-right; Start-Sleep -Milliseconds 900
Settings $full.Replace("appearance = `"dark`"", "appearance = `"dark`"`ndim = 60"); Start-Sleep -Seconds 2; Save-Shot dim.png; Settings $full; Start-Sleep -Seconds 2
# Tabs: the code and the page share one place, and the page, behind, is seen from its icon.
Loom focus-first; Start-Sleep -Milliseconds 900; Loom focus-right; Start-Sleep -Milliseconds 900
Settings $full.Replace("[taskbar]", "[island]`ntitle = false`n[taskbar]"); Loom tabs; Start-Sleep -Seconds 3
# Where the icon of the page is, in the case (see tabs.png if it ever misses).
Glide 1500 1078 890 32 20; Start-Sleep -Milliseconds 2000; Save-Shot tabs.png; Move-To 1500 1078; Start-Sleep -Milliseconds 900; Loom tabs; Start-Sleep -Seconds 1; Settings $full; Start-Sleep -Seconds 1
# A window that goes with you: a note that stays while the workspace changes.
Set-Content C:\loom\today.txt "Today`r`n`r`n- the bread`r`n- call the garage at five`r`n- water the plants`r`n- Marta's book"
Start-Process notepad C:\loom\today.txt; Start-Sleep -Seconds 4; Loom follow; Start-Sleep -Seconds 2; Loom workspace-2; Start-Sleep -Seconds 2; Save-Shot follow.png
Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Seconds 1; Loom workspace-1; Start-Sleep -Milliseconds 1200; Loom focus-first; Start-Sleep -Milliseconds 900
# What is playing: a song of our own, with a woven cover, in a page that is then put away.
$page = (Get-Content C:\media\play.html -Raw -Encoding UTF8)
$woven = "function cover(i) { const x = c.getContext('2d'); c.width = c.height = 256; x.fillStyle = '#22306b'; x.fillRect(0, 0, 256, 256); for (let r = 0; r < 8; r++) for (let k = 0; k < 8; k++) { x.fillStyle = (r + k) % 2 ? '#ffb45c' : '#f2706a'; x.fillRect(k * 32 + ((r % 2) ? 2 : 7), r * 32 + 9, 23, 14) } return c.toDataURL('image/png') }`nfunction tell()"
$page = [regex]::Replace($page, '(?s)function cover\(i\).*?function tell\(\)', $woven).Replace('Weaver of the long and quiet night shift', 'Warp and weft').Replace("'The Looms of ' + who", "'The Night Shift'").Replace("sizes: '320x180'", "sizes: '256x256'")
Set-Content C:\media\play.html $page -Encoding UTF8
Play-Page one; Start-Sleep -Seconds 3
$e = Get-Process msedge | Where-Object { $_.MainWindowTitle -match '^Loom one' } | Select-Object -First 1
[void][Lab.H]::ShowWindow($e.MainWindowHandle, 6); Start-Sleep -Seconds 2; Settings $full.Replace("[taskbar]", "[island]`ntitle = false`n[taskbar]"); Loom workspace-5; Start-Sleep -Seconds 2; Move-To 1500 1078; Start-Sleep -Seconds 1
Save-Shot media-still.png
# The round island is the last one towards the clock: found by its grey along the top, the sky being blue.
$bmp = [System.Drawing.Bitmap]::FromFile((Resolve-Path ../out/media-still.png).Path)
function Island($x) { $c = $bmp.GetPixel($x, 18); $c.R -lt 45 -and [Math]::Abs($c.B - $c.R) -lt 10 }
$x = 1600; while ($x -gt 960 -and -not ((Island $x) -and (Island ($x - 4)))) { $x-- }; $bmp.Dispose()
"media island up to x=$x"
Move-To ($x - 20) 32; Start-Sleep -Milliseconds 1800; Save-Shot media.png
Move-To 1500 1078; Start-Sleep -Seconds 1; Loom clock; Start-Sleep -Milliseconds 1700; Save-Shot media-panel.png; & $send '{ESC}' 900
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
