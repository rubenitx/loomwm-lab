. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$f = Forms 'C1,C2,C3'
Start-Loom
$s = State; $s.lines
foreach ($c in 'search','settings','clock','welcome','overview') { Loom $c 900; "--- $c  front=$(Front)"; (State).lines; Shot "x-$c"; Tap 0x1B; Start-Sleep -Milliseconds 900; if ((Open-Now) -ne 'nothing') { Tap 0x1B; Start-Sleep 1 } }
Loom settings 900
foreach ($p in 'Shortcuts','Keyboard','Programs','General') { $s = State; $t = $s.press | ? Tap -match "Show.*$p" | Select -First 1; Click $t.X $t.Y; Start-Sleep -Milliseconds 900; "--- $p"; (State).lines; Shot "x-$p" }
Loom quit 2000
