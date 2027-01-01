# The search over a program in full screen, step by step.
. ./lib.ps1
. ./mouse.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
Add-Monitors '1600x900'
Set-Content forms.ps1 @'
Add-Type -AssemblyName System.Windows.Forms
$all = foreach ($i in 1..3) { $f = New-Object System.Windows.Forms.Form; $f.Text = "W$i"; $f.StartPosition = 'Manual'; $f.Size = New-Object System.Drawing.Size 700, 500; $f.Location = New-Object System.Drawing.Point (60 * $i), (60 * $i); $f.Show(); $f }
$m = New-Object System.Windows.Forms.Form; $m.Text = 'Film'; $m.StartPosition = 'Manual'; $m.Size = New-Object System.Drawing.Size 700, 500; $m.Location = New-Object System.Drawing.Point 2100, 100; $m.BackColor = 'DarkGreen'; $m.Show(); $script:was = $null
$t = New-Object System.Windows.Forms.Timer; $t.Interval = 80
$t.Add_Tick({ if ((Test-Path film.txt) -and -not $script:was) { $script:was = $m.Bounds; $m.FormBorderStyle = 'None'; $m.Bounds = [System.Windows.Forms.Screen]::FromControl($m).Bounds }
  if (-not (Test-Path film.txt) -and $script:was) { $m.FormBorderStyle = 'Sizable'; $m.Bounds = $script:was; $script:was = $null } })
$t.Start()
[System.Windows.Forms.Application]::Run()
'@
Remove-Item film.txt -ErrorAction SilentlyContinue
$forms = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', 'forms.ps1' -PassThru; Start-Sleep -Seconds 4
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
Start-Process $edge '--no-first-run', '--no-default-browser-check', '--disable-features=msEdgeOnRampFRE', "--window-position=2000,100", '--window-size=900,600', '--new-window', ('file:///' + (Resolve-Path notes.html).Path.Replace('\', '/')); Start-Sleep -Seconds 7
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null; Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
function Go($t, $tag) { Loom search; Start-Sleep -Milliseconds 700; "  search open: $(Front)"; [System.Windows.Forms.SendKeys]::SendWait($t); Start-Sleep -Milliseconds 700; if ($tag) { Save-Shot "$tag.png" }; "  typed $t : $(Front)"; [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); foreach ($i in 1..4) { Start-Sleep -Milliseconds 350; "  after enter $($i * 350): $(Front)" } }
function State($w) { "--- $w"; & ./loomc.exe state | Where-Object { $_ -notmatch '^monitor' } }
'to the film'; Go 'film'; Set-Content film.txt 1; Start-Sleep -Milliseconds 2500; State 'film full'
'to w2 from the film in full screen'; Go 'w2' 'a1'; State 'on w2'
'back to the film'; Go 'film'; State 'on the film'
'and to w1'; Go 'w1' 'a2'; State 'on w1'; Remove-Item film.txt; Start-Sleep -Milliseconds 1500
'to edge'; Go 'looms'; [System.Windows.Forms.SendKeys]::SendWait('{F11}'); Start-Sleep -Milliseconds 2500; State 'edge full'
'to w2 from edge in full screen'; Go 'w2' 'a3'; State 'on w2'
'back to edge'; Go 'looms'; Loom workspace-next; Start-Sleep -Milliseconds 1800; State 'edge in full screen, another workspace'; Save-Shot a4.png
Record-Region 1920 0 1600 900 1 nul; Loom workspace-previous; Record-Region 1920 0 800 450 1100 r; State 'and back'; Save-Shot a5.png
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
