# N23: the logo of each look, the whirl, and About while it waits.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Start-Sleep -Seconds 2
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1

# Frames of a region every $Every ms (0: as fast as it goes), named by the ms since the start.
function Record([int]$X, [int]$Y, [int]$W, [int]$H, [int]$Ms, [string]$Name, [int]$Every = 0) {
  $frames = New-Object System.Collections.ArrayList; $sw = [System.Diagnostics.Stopwatch]::StartNew(); $next = 0
  while ($sw.ElapsedMilliseconds -lt $Ms) {
    if ($sw.ElapsedMilliseconds -lt $next) { Start-Sleep -Milliseconds 2; continue }
    $next += $Every
    $bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
    $t = $sw.ElapsedMilliseconds
    $g.CopyFromScreen($X, $Y, 0, 0, $bmp.Size); $g.Dispose()
    [void]$frames.Add(@($t, $bmp))
  }
  $i = 0
  foreach ($f in $frames) { $f[1].Save(("$Out\{0}-{1:d3}-{2:d5}.png" -f $Name, $i, $f[0])); $f[1].Dispose(); $i++ }
  "recorded $Name $i frames"
}
function Logo([int]$Ms, [string]$Name, [int]$Every = 0) { Record 760 0 400 360 $Ms $Name $Every }
function Press-Like([string]$re) {
  $p = (State).press | Where-Object { $_.Tap -match $re } | Select-Object -First 1
  if (-not $p) { "nothing to press like $re"; return }
  Click $p.X $p.Y; Move-To 5 600
}
function Close-All { foreach ($i in 1..3) { if ((Open-Now) -notmatch '^nothing') { Tap 0x1B; Start-Sleep -Milliseconds 700 } } }
function Mem($what) { $p = Get-Process -Id (Running)[0].ProcessId; "{0}: private={1:n1} MB ws={2:n1} MB" -f $what, ($p.PrivateMemorySize64/1MB), ($p.WorkingSet64/1MB) }
function Cpu($what, [int]$s) { $p = Get-Process -Id (Running)[0].ProcessId; $a = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds $s; $p.Refresh(); "{0}: {1:n0} ms of processor in {2} s" -f $what, ($p.TotalProcessorTime.TotalMilliseconds - $a), $s }

# A GitHub that takes the question and never answers.
Set-Content "$env:TEMP\silent.ps1" @'
$l = New-Object System.Net.HttpListener; $l.Prefixes.Add('http://localhost:8765/'); $l.Start()
$held = @()
while ($true) { $held += $l.GetContext() }
'@
$server = Start-Process powershell -ArgumentList '-NoProfile', '-File', "$env:TEMP\silent.ps1" -PassThru -WindowStyle Hidden
$env:LOOMWM_RELEASES = 'http://localhost:8765/latest'

foreach ($theme in 'dark', 'light') {
  Remove-Item "$env:LOCALAPPDATA\loomwm\update.txt" -ErrorAction SilentlyContinue
  Start-Loom "[look]`nappearance = `"$theme`""
  Start-Process "$Bin\loomc.exe" -ArgumentList 'welcome' -WindowStyle Hidden
  Record 560 0 800 560 2600 "welcome-$theme-in"
  Start-Sleep -Milliseconds 1500; Shot "welcome-$theme"
  if ($theme -eq 'dark') {
    for ($i = 0; $i -lt 14 -and (Open-Now) -notmatch 'Done'; $i++) { [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep -Milliseconds 1200 }
    "open: $(Open-Now)"; Start-Sleep -Seconds 1; Shot 'welcome-done'
  }
  Close-All
  Loom settings 2000; Shot "settings-$theme"
  Start-Process "$Bin\loomc.exe" -ArgumentList 'about' -WindowStyle Hidden
  Logo 1800 "about-$theme-in"
  Start-Sleep -Seconds 2; Shot "about-$theme"
  Cpu "about at rest $theme" 5
  Press-Like 'LookNow'
  Logo 1200 "wait-$theme-start"
  Logo 5000 "wait-$theme-round" 250
  Shot "wait-$theme"
  Cpu "about waiting $theme" 3
  # GitHub is given up on after a while: the pieces come straight.
  Logo 20000 "wait-$theme-end" 80
  Shot "after-$theme"
  Close-All; Loom quit 1500
}
# The look changed with About open, at rest and while it waits.
Start-Loom "[look]`nappearance = `"dark`""
Loom about 2500; Shot 'change-dark'
Set-Content $Toml "[look]`nappearance = `"light`""; Logo 2500 'change-to-light'; Shot 'change-light'
Set-Content $Toml "[look]`nappearance = `"dark`""; Logo 2500 'change-to-dark'; Shot 'change-dark-again'
Press-Like 'LookNow'; Start-Sleep -Seconds 2
Set-Content $Toml "[look]`nappearance = `"light`""; Logo 3000 'change-waiting'; Shot 'change-waiting-light'
Close-All; Loom quit 1500
# With the motion off nothing turns.
Start-Loom "[look]`nappearance = `"dark`"`nmotion = 0"
Loom about 2000; Press-Like 'LookNow'; Start-Sleep -Seconds 1; Shot 'still-a'; Start-Sleep -Milliseconds 1700; Shot 'still-b'
Close-All; Loom quit 1500

foreach ($exe in 'old', 'loomwm', 'old', 'loomwm') {
  if ($exe -eq 'old') { Copy-Item loomwm.exe new.exe -Force; Copy-Item old.exe loomwm.exe -Force }
  foreach ($theme in 'dark', 'light') {
    Start-Loom "[look]`nappearance = `"$theme`""
    Mem "$exe $theme before the welcome"
    Loom welcome 5000
    Mem "$exe $theme welcome open"
    Cpu "$exe $theme welcome at rest" 4
    Close-All; Start-Sleep -Seconds 6
    Mem "$exe $theme 6 s after closing it"
    Loom quit 1500
  }
  if ($exe -eq 'old') { Copy-Item new.exe loomwm.exe -Force }
}
Get-ChildItem "$Out\err-*.txt" | ForEach-Object { Get-Content $_ } | Select-String 'panic|trap|failed' | Select-Object -First 10
Stop-Process $server -ErrorAction SilentlyContinue
"done"
