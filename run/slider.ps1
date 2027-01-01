# The gap slider dragged in one move and in several, and an icon of the island clicked for each window.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2,C3'
function P([string]$t) { (State).press | Where-Object Tap -match $t | Select-Object -First 1 }
foreach ($how in 'one move', 'one move', 'one move', 'ten moves', 'ten moves', 'ten moves') {
  Start-Loom; Loom settings 900; $p = P 'Slider\.Gap'
  Move-To $p.X $p.Y; Start-Sleep -Milliseconds 100; Button 2
  if ($how -eq 'one move') { Move-To ($p.X + 200) $p.Y } else { foreach ($i in 1..10) { Move-To ($p.X + 20 * $i) $p.Y } }
  Button 4; Start-Sleep -Milliseconds 900
  "$how : $((Get-Content $Toml) -match 'gap')"
  Loom quit 1500
}
Start-Loom
foreach ($n in 1..4) {
  foreach ($p in @((State).press | Where-Object Tap -match '^Tap\.Window')) {
    $id = [IntPtr][long]($p.Tap -replace '.*0: (\d+).*', '$1'); $q = (State).press | Where-Object Tap -eq $p.Tap
    Click $q.X $q.Y; Start-Sleep -Milliseconds 800
    "icon $([Cert]::Title($id)): front '$(Front)' $(if ([Cert]::GetForegroundWindow() -eq $id) { 'ok' } else { 'FAIL' })"
  }
}
Loom quit 1500; Stop-Process $forms
