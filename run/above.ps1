# What floats stays over the strip: after clicking a window under it, with the keys, from another workspace, after
# a start. And it stays under the dialogs of the others and under full screen. Counts the pictures without it too.
param([string[]]$Exes = @('old', 'new'))
. ./certify-lib.ps1
Add-Type -Namespace S -Name W -MemberDefinition '[DllImport("user32.dll")] public static extern System.IntPtr WindowFromPoint(long p); [DllImport("user32.dll")] public static extern System.IntPtr GetAncestor(System.IntPtr h, uint f); [DllImport("user32.dll")] public static extern bool SetWindowPos(System.IntPtr h, System.IntPtr after, int x, int y, int w, int c, uint f); [DllImport("user32.dll")] public static extern int GetWindowLongW(System.IntPtr h, int i);'
& C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe /nologo /target:winexe /out:births.exe births.cs
function At($x, $y) { [S.W]::GetAncestor([S.W]::WindowFromPoint(([long]$y -shl 32) -bor [long][uint32]$x), 2) }
# As PowerToys does with Win + Ctrl + T, or a player with its own button. 0x13: no size, no place, no keyboard.
function Pin($h, [int]$on) { [void][S.W]::SetWindowPos($h, [IntPtr]$(if ($on) { -1 } else { -2 }), 0, 0, 0, 0, 0x13) }
function On-Top($h) { ([S.W]::GetWindowLongW($h, -20) -band 8) -ne 0 }
function Say([string]$what, [bool]$ok, $seen) { if ($ok) { $script:good++ } else { $script:bad++ }; "{0} | {1} | {2,-66} | {3}" -f $exe, $(if ($ok) { 'ok  ' } else { 'FAIL' }), $what, $seen }
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Set-Content "$env:TEMP\cert-dlg2.ps1" @'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$f = New-Object System.Windows.Forms.Form; $f.Text = 'Owner'; $f.Size = New-Object System.Drawing.Size 600, 450
$d = New-Object System.Windows.Forms.Form; $d.Text = 'Its dialog'; $d.StartPosition = 'Manual'; $d.Location = New-Object System.Drawing.Point 500, 300; $d.Size = New-Object System.Drawing.Size 360, 240
$t = New-Object System.Windows.Forms.Timer; $t.Interval = 100; $t.Add_Tick({ if (Test-Path "$env:TEMP\dlg.flag") { Remove-Item "$env:TEMP\dlg.flag"; $d.Show($f) } }); $t.Start()
[System.Windows.Forms.Application]::Run($f)
'@
foreach ($exe in $Exes) {
  Copy-Item "$exe.exe" loomwm.exe -Force; $good = 0; $bad = 0
  $forms = Forms 'C1,C2,C3'; $own = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', "$env:TEMP\cert-dlg2.ps1" -PassThru; Start-Sleep 3
  Start-Loom; $p = Start-Process ./births.exe -ArgumentList 'fixed-size', '"Floats"' -PassThru; Start-Sleep 2
  $h = [Cert]::FindWindowW('Born', 'Floats'); $r = [int[]]::new(4); [void][Cert]::GetWindowRect($h, $r); $x = [int](($r[0] + $r[2]) / 2); $y = [int](($r[1] + $r[3]) / 2)
  function Up { (At $x $y) -eq $h }
  Say 'just opened it is over the strip' (Up) "floats at $($r -join ',')"
  $tiles = @((State).seats | Where-Object { $_.Kind -eq 'Tiled' -and $_.X -ge 0 -and $_.X -lt 1900 }); $n = 0; $miss = 0
  foreach ($i in 1..6) { foreach ($t in $tiles) {
    Click ($t.X + $t.W - 60) ($t.Y + $t.H - 60); $w = [Diagnostics.Stopwatch]::StartNew(); $away = 0
    while ($w.ElapsedMilliseconds -lt 400) { if (-not (Up)) { $away = $w.ElapsedMilliseconds } }
    $n++; if (-not (Up)) { $miss++ }; $worst = [Math]::Max([int]$worst, [int]$away)
  } }
  Say 'clicking the windows under it, one and the other' ($miss -eq 0) "$miss of $n clicks left it behind; the longest it was covered after a click: $worst ms"; $worst = 0
  $miss = 0; foreach ($c in 'focus-first', 'focus-last', 'focus-left', 'focus-right', 'focus-first') { Loom $c 700; if ((Front) -ne 'Floats' -and -not (Up)) { $miss++ } }; Say 'going along the strip with the keys' ($miss -eq 0) "$miss of 5 left it behind"
  Loom focus-first 500; Loom workspace-2 800; Loom workspace-1 1000; Say 'back from another workspace' (Up) "keyboard on $(Front)"
  Shot "$exe-over"
  Loom focus-first 600; Loom fullscreen 1200; Say 'full screen covers it' (-not (Up)) "keyboard on $(Front)"; Loom fullscreen 1200; Say 'and out of full screen it is back' (Up) ''
  Loom search 500; [System.Windows.Forms.SendKeys]::SendWait('Owner'); Start-Sleep -Milliseconds 500; Tap 0x0D; Start-Sleep 1; $f = Front
  Set-Content "$env:TEMP\dlg.flag" 1; Start-Sleep 2; $d = [Cert]::FindWindowW([NullString]::Value, 'Its dialog'); $q = [int[]]::new(4); [void][Cert]::GetWindowRect($d, $q)
  $o = @((State).seats | Where-Object Title -eq 'Owner')[0]; Say 'a dialog of the strip is over it' ((At ([int](($q[0] + $q[2]) / 2)) ([int](($q[1] + $q[3]) / 2))) -eq $d) "dialog at $($q -join ','), its window had the keyboard: $f, now $(Front)"
  [void][Cert]::PostMessageW($d, 0x10, $Z, $Z); Start-Sleep 1
  $c2 = [Cert]::FindWindowW([NullString]::Value, 'C2'); Pin $c2 1; foreach ($c in 'focus-first', 'focus-last', 'focus-first') { Loom $c 900 }
  Say 'a window of the strip that its user pins on top keeps its pin' (On-Top $c2) "keyboard on $(Front)"; Pin $c2 0
  Pin $h 1; Loom focus-first 600; Loom fullscreen 1500; Say 'and what floats keeps its own, over full screen' ((On-Top $h) -and (Up)) "on top: $(On-Top $h), seen: $(Up)"
  Shot "$exe-pinned"; Loom fullscreen 1200; Pin $h 0; Loom focus-first 900; Say 'without its pin it is still over the strip' (Up) ''
  Loom focus-first 500; Loom quit 2500; Start-Loom $null; Loom focus-first 900; Say 'after starting again' (Up) "keyboard on $(Front)"
  "$exe | $good ok, $bad failed"; Loom quit 2000; Stop-Process $forms, $p, $own; Start-Sleep 1
}
