# One page of the settings, as it is seen.
param([string]$Page = 'Programs', [int]$W = 1920, [int]$H = 1080)
. ./certify-lib.ps1
Set-DisplayResolution -Width $W -Height $H -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2'; $c = Start-Process charmap -PassThru; $n = Start-Process notepad -PassThru
Start-Loom "[look]`nappearance = `"dark`"`n`n[[rule]]`napp = `"stackshot`"`nignore = true`n"
Loom settings 1200; $p = @((State).press | Where-Object Tap -match "Show \{ 0: Page\.$Page")[0]; Click $p.X $p.Y; Start-Sleep 1; Move-To 20 900; Start-Sleep 1; Shot "page-$Page-$W"
Tap 0x1B; Loom quit 2000; Stop-Process $forms, $c, $n
