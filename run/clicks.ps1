# A click with a single move of the pointer after what was under it before has gone, and what the file
# button of the settings leaves on screen.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2,C3'
Start-Loom
function P([string]$t) { (State).press | Where-Object Tap -eq $t | Select-Object -First 1 }
$menu = P 'Tap.Menu'; $status = P 'Tap.Status'
$lost = 0
foreach ($i in 1..8) {
  Click $menu.X $menu.Y; Start-Sleep -Milliseconds 900; $a = Open-Now; Tap 0x1B; Start-Sleep -Milliseconds 900
  Click $status.X $status.Y; Start-Sleep -Milliseconds 900; $b = Open-Now; if ($b -ne 'clock') { $lost++ }; Tap 0x1B; Start-Sleep -Milliseconds 900
  "mark $a, then the clock $b"
}
"clicks on the clock after the mark lost: $lost of 8"
$lost = 0
Loom pause 900
foreach ($i in 1..8) {
  Click $menu.X $menu.Y; Start-Sleep -Milliseconds 900; $a = Open-Now
  Button 2; Button 4; Start-Sleep -Milliseconds 900; $b = Open-Now; if ($b -ne 'settings Page.Strip') { $lost++ }
  "resumed [$a], and again without moving [$b]"
  Tap 0x1B; Start-Sleep -Milliseconds 700; if ((Open-Now) -notmatch 'paused') { Loom pause 900 }
}
"second click without moving lost: $lost of 8"
Loom pause 900
Click $menu.X $menu.Y; Start-Sleep -Milliseconds 900
$p = P 'Tap.Show { 0: Page.General }'; Click $p.X $p.Y; Start-Sleep -Milliseconds 900
$p = P 'Tap.OpenFile'; Click $p.X $p.Y; Start-Sleep -Seconds 5
"open=$(Open-Now) front class=$([Cert]::Class([Cert]::GetForegroundWindow())) title=$(Front)"
Get-Process | Where-Object { $_.MainWindowTitle -or $_.ProcessName -match 'notepad|OpenWith' } | ForEach-Object { "process $($_.ProcessName) '$($_.MainWindowTitle)'" }
(State).seats | ForEach-Object { "seat $($_.Title)" }
Shot 'file'
Loom quit 1500; Stop-Process $forms
