. ./lib.ps1
. ./mouse.ps1
$Mode = 1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
Add-Monitors '1600x900'; Show-Screens
$second = [System.Windows.Forms.Screen]::AllScreens | Where-Object { -not $_.Primary } | Select-Object -First 1
# W1..W3 plain; Pip: always on top, like picture in picture; Spin: a title that turns.
Set-Content forms.ps1 @'
Add-Type -AssemblyName System.Windows.Forms
$all = foreach ($i in 1..3) { $f = New-Object System.Windows.Forms.Form; $f.Text = "W$i"; $f.StartPosition = 'Manual'; $f.Size = New-Object System.Drawing.Size 700, 500; $f.Location = New-Object System.Drawing.Point (60 * $i), (60 * $i); $f.Show(); $f }
$p = New-Object System.Windows.Forms.Form; $p.Text = 'Pip'; $p.TopMost = $true; $p.StartPosition = 'Manual'; $p.Size = New-Object System.Drawing.Size 360, 220; $p.Location = New-Object System.Drawing.Point 1400, 700; $p.BackColor = 'DarkRed'; $p.Show()
$m = New-Object System.Windows.Forms.Form; $m.Text = 'Film'; $m.StartPosition = 'Manual'; $m.Size = New-Object System.Drawing.Size 700, 500; $m.Location = New-Object System.Drawing.Point 2100, 100; $m.BackColor = 'DarkGreen'; $m.Show(); $script:was = $null
$s = [char]0x280B, [char]0x2819, [char]0x2839, [char]0x2838, [char]0x283C, [char]0x2834, [char]0x2826, [char]0x2827; $n = 0
$t = New-Object System.Windows.Forms.Timer; $t.Interval = 80
$t.Add_Tick({ if ((Test-Path film.txt) -and -not $script:was) { $script:was = $m.Bounds; $m.FormBorderStyle = 'None'; $m.Bounds = [System.Windows.Forms.Screen]::FromControl($m).Bounds }
  if (-not (Test-Path film.txt) -and $script:was) { $m.FormBorderStyle = 'Sizable'; $m.Bounds = $script:was; $script:was = $null }
  if (Test-Path spin.txt) { $script:n++; $all[0].Text = "$($s[$script:n % 8]) W1" }; if (Test-Path count.txt) { $script:n++; $all[0].Text = "W1 $($script:n)" } })
$t.Start()
[System.Windows.Forms.Application]::Run()
'@
Remove-Item film.txt, spin.txt, count.txt -ErrorAction SilentlyContinue
$forms = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', 'forms.ps1' -PassThru; Start-Sleep -Seconds 4
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
Start-Process $edge '--no-first-run', '--no-default-browser-check', '--disable-features=msEdgeOnRampFRE', "--window-position=$($second.Bounds.X + 100),100", '--window-size=900,600', '--new-window', ('file:///' + (Resolve-Path notes.html).Path.Replace('\', '/')); Start-Sleep -Seconds 7
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null; Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
function State($w) { "--- $w"; & ./loomc.exe state }
Add-Type -Namespace Lab -Name F -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetForegroundWindow(System.IntPtr h);'
function Title-Like($t) { (Get-Process msedge | Where-Object MainWindowTitle -match $t | Select-Object -First 1).MainWindowHandle }
function Go($t) { Loom search; Start-Sleep -Milliseconds 700; [System.Windows.Forms.SendKeys]::SendWait($t); Start-Sleep -Milliseconds 700; [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep -Milliseconds 1200; Front }
function To-Monitor-Of($t) { foreach ($i in 1..3) { if ((Front) -match $t) { break }; Loom monitor-next; Start-Sleep -Milliseconds 1200 }; Front }
State 'start'
Go 'film'; Set-Content film.txt 1; Start-Sleep -Milliseconds 2500; State 'the film takes the second monitor'; Save-Shot g1.png
Go 'w2'; Loom focus-left; Start-Sleep -Milliseconds 700; Loom focus-right; Start-Sleep -Milliseconds 2000; State 'working on the first monitor: the film stays'; Save-Shot g2.png
Go 'film'; Loom search; Start-Sleep -Milliseconds 900; Save-Shot g2b.png; [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 1200; Save-Shot g2c.png
Loom workspace-next; Start-Sleep -Milliseconds 1800; State 'another workspace: the film waits out of sight'; Save-Shot g2d.png; Loom workspace-previous; Start-Sleep -Milliseconds 1800; State 'and is there when you come back'; Save-Shot g2e.png
Remove-Item film.txt; Start-Sleep -Milliseconds 2500; State 'the film ends: back in its column'; Save-Shot g3.png
Go 'looms'
[System.Windows.Forms.SendKeys]::SendWait('{F11}'); Start-Sleep -Milliseconds 2500; State 'edge in full screen on the second monitor'; Save-Shot f1.png
Loom workspace-next; Start-Sleep -Milliseconds 1800; State 'edge in full screen, another workspace'; Save-Shot f1b.png; Loom workspace-previous; Start-Sleep -Milliseconds 1800; State 'and back'; Save-Shot f1c.png
Go 'w2'
Loom focus-left; Start-Sleep -Milliseconds 700; Loom focus-right; Start-Sleep -Milliseconds 2000
State 'working on the first monitor: the film has to stay'; Save-Shot f2.png
Go 'looms'
[System.Windows.Forms.SendKeys]::SendWait('{F11}'); Start-Sleep -Milliseconds 2500; State 'edge leaves full screen: back in its column'; Save-Shot f3.png
# What a title that turns costs.
Go 'w2'; Loom focus-first; Start-Sleep -Seconds 2; Front
Show-Usage $p 'quiet'; Start-Sleep -Seconds 10; Show-Usage $p 'quiet 10 s later'
Set-Content spin.txt 1; Start-Sleep -Seconds 10; Show-Usage $p 'spinner 10 s'; Save-Shot f4.png; Remove-Item spin.txt
Set-Content count.txt 1; Start-Sleep -Seconds 10; Show-Usage $p 'counter 10 s'; Save-Shot f5.png; Remove-Item count.txt
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
