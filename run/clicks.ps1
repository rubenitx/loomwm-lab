# Clicks each part of the islands from nothing and from each surface, moving the pointer and not.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2,C3'
Start-Loom
function Nothing { foreach ($i in 1..4) { if ((Open-Now) -match '^nothing$') { return }; if ((Open-Now) -match 'paused') { Loom pause 700 }; Tap 0x1B; Start-Sleep -Milliseconds 700 } }
function P([string]$t) { (State).press | Where-Object Tap -eq $t | Select-Object -First 1 }
foreach ($from in 'nothing', 'search', 'settings', 'clock', 'overview') {
  foreach ($t in 'Tap.Status', 'Tap.Menu') {
    Nothing; Move-To 600 600; if ($from -ne 'nothing') { Loom $from 900 }
    $p = P $t; if (-not $p) { "$from $t : not there"; continue }
    Click $p.X $p.Y; Start-Sleep -Milliseconds 900
    "$from, click $t at $($p.X),$($p.Y) w=$($p.W): $(Open-Now) front=$(Front)"
    Shot "click-$from-$t"
    $q = P $t; if ($q) { Click $q.X $q.Y; Start-Sleep -Milliseconds 900; "  again without moving: $(Open-Now)" }
  }
}
Nothing
$a = P 'Tap.Menu'; Click $a.X $a.Y; Start-Sleep -Milliseconds 900; "mark: $(Open-Now)"; Tap 0x1B; Start-Sleep -Milliseconds 900; "esc: $(Open-Now)"; Button 2; Button 4; Start-Sleep -Milliseconds 900; "mark again, pointer still: $(Open-Now)"
Nothing; Loom pause 900; $a = P 'Tap.Menu'; Click $a.X $a.Y; Start-Sleep -Milliseconds 900; "paused mark: $(Open-Now)"
Loom quit 1500; Stop-Process $forms
