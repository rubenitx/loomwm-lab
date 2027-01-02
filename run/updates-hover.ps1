# N1: the three cards under the pointer, in porcelain and in obsidian, and again after closing with the pointer on one.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
function Card($m) { (State).press | Where-Object { $_.Tap -match $m -and $_.W -gt 150 } | Select-Object -First 1 }
function Over($m, $name) { $at = Card $m; if ($at) { Move-To $at.X $at.Y; Move-To ($at.X + 3) $at.Y; Start-Sleep -Milliseconds 900; Shot $name; "$name at $($at.X),$($at.Y) open=$(Open-Now)" } else { "no card for $name" } }
Start-Loom "[look]`nappearance = `"dark`""
Loom about 1500; Over 'sponsors' 'dark-heart'; Over 'Report' 'dark-flag'; Over 'loomwm[^/]*$' 'dark-star'
# Closed with the pointer on the star, opened again under it.
Tap 0x1B; Start-Sleep 1; Loom about 1500; Shot 'dark-reopened'; Over 'loomwm[^/]*$' 'dark-star-again'
Set-Content $Toml "[look]`nappearance = `"light`""; Start-Sleep 2; Over 'sponsors' 'light-heart-after-change'
Tap 0x1B; Loom quit 2000
