# N6: 300 gestures and the memory after them, rest after them, and motion off: only the light.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'D1,D2'
$pages = 'Spaces','Island','Light','Shortcuts','Keyboard','Programs','General','About','Strip'
function Tabs { $s = State; foreach ($p in $pages) { $s.press | Where-Object { $_.Tap -match "Page\.$p\b" } | Select-Object -First 1 } }
Start-Loom "[look]`ndim = 40"
$p = Running | Select-Object -First 1
function Mem { (Get-Process -Id $p.ProcessId).PrivateMemorySize64 / 1MB }
Loom settings 2000
$marks = @()
foreach ($round in 1..4) {
  foreach ($n in 1..9) { foreach ($name in $pages) {
    if ($n -gt 4) { break }
    $at = (State).press | Where-Object { $_.Tap -match "Page\.$name\b" } | Select-Object -First 1; Click $at.X $at.Y; Start-Sleep -Milliseconds 120 } }
  Start-Sleep 3; $marks += "{0:n1}" -f (Mem)
}
"private MB after each 36 tab changes: $($marks -join ' ')"
$a = (Get-Process -Id $p.ProcessId).TotalProcessorTime.TotalMilliseconds; Start-Sleep 10
"cpu in 10 s with the settings open on About, at rest: $((Get-Process -Id $p.ProcessId).TotalProcessorTime.TotalMilliseconds - $a) ms"
Chord @() 0x1B; Start-Sleep 1
foreach ($i in 1..200) { Loomc search | Out-Null; Start-Sleep -Milliseconds 150; Loomc search | Out-Null; Start-Sleep -Milliseconds 100 }
Start-Sleep 3; "private MB after 200 searches: {0:n1}" -f (Mem)
Loom quit 1500
Start-Loom "[look]`nmotion = 0"
Loom settings 2000
$at = (State).press | Where-Object { $_.Tap -match 'Page\.General\b' } | Select-Object -First 1; Click $at.X $at.Y
$frames = New-Object System.Collections.ArrayList; $sw = [Diagnostics.Stopwatch]::StartNew()
while ($sw.ElapsedMilliseconds -lt 900) { $b = New-Object System.Drawing.Bitmap 750, 56; $g = [System.Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(450, 14, 0, 0, $b.Size); $g.Dispose(); [void]$frames.Add($b) }
$i = 0; foreach ($f in $frames) { $f.Save("$Out\still-$($i.ToString('000')).png"); $i++ }
Shot 'still-rest'
Loom quit 1500; Stop-Process $forms
Get-ChildItem "$Out\err-*" | ForEach-Object { Get-Content $_ | Select-Object -Last 3 }
