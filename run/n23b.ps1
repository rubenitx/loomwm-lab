# N23 again: the going round at an even pace, its end, and the memory after several welcomes.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Start-Sleep -Seconds 2
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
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
function Close-All { foreach ($i in 1..3) { if ((Open-Now) -notmatch '^nothing') { Tap 0x1B; Start-Sleep -Milliseconds 700 } } }
function Mem($what) { $p = Get-Process -Id (Running)[0].ProcessId; "{0}: private={1:n1} MB ws={2:n1} MB" -f $what, ($p.PrivateMemorySize64/1MB), ($p.WorkingSet64/1MB) }

Set-Content "$env:TEMP\silent.ps1" @'
$l = New-Object System.Net.HttpListener; $l.Prefixes.Add('http://localhost:8765/'); $l.Start()
$held = @()
while ($true) { $held += $l.GetContext() }
'@
$server = Start-Process powershell -ArgumentList '-NoProfile', '-File', "$env:TEMP\silent.ps1" -PassThru -WindowStyle Hidden
$env:LOOMWM_RELEASES = 'http://localhost:8765/latest'
Remove-Item "$env:LOCALAPPDATA\loomwm\update.txt" -ErrorAction SilentlyContinue

Start-Loom "[look]`nappearance = `"dark`""
Loom about 2500
$p = (State).press | Where-Object { $_.Tap -match 'LookNow' } | Select-Object -First 1
Click $p.X $p.Y; Move-To 5 600; Start-Sleep -Milliseconds 500
Record 760 0 400 360 6000 'wait-dark-round' 250
Record 760 0 400 360 15000 'wait-dark-end' 40
Shot 'after-dark'
Close-All
# Looked for again while About opens: the pieces come in and go round at once.
Loom about 1500
$p = (State).press | Where-Object { $_.Tap -match 'LookNow' } | Select-Object -First 1
Click $p.X $p.Y; Move-To 5 600; Start-Sleep -Milliseconds 600; Close-All
Start-Process "$Bin\loomc.exe" -ArgumentList 'about' -WindowStyle Hidden
Record 760 0 400 360 2000 'reopen'
Close-All; Loom quit 1500

Start-Loom "[look]`nappearance = `"dark`""
Mem 'started'
foreach ($n in 1..6) {
  Loom welcome 4000; Mem "welcome $n open"
  Close-All; Start-Sleep -Seconds 3; Mem "welcome $n closed"
}
Start-Sleep -Seconds 20; Mem '20 s later'
Loom welcome 4000; Shot 'welcome-again'; Close-All
Loom quit 1500
Get-ChildItem "$Out\err-*.txt" | ForEach-Object { Get-Content $_ } | Select-String 'panic|trap|failed' | Select-Object -First 10
Stop-Process $server -ErrorAction SilentlyContinue
"done"
