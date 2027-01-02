# What the probe says of each page, to write the checks of controls.ps1 against it.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2,C3'
Start-Loom
foreach ($p in 'programs', 'keyboard') {
  "=== $p"
  Loom settings 900
  $t = (State).tab | Where-Object Tap -match "Tap\.Show \{ 0: Page\.$p" | Select-Object -First 1
  $q = (State).press | Where-Object Tap -eq $t.Tap | Select-Object -First 1
  Click $q.X $q.Y; Start-Sleep -Seconds 1
  (State).lines | Where-Object { $_ -match '^(tab|press|hand)' }
}
Loom quit 2000
Stop-Process $forms -ErrorAction SilentlyContinue
