# The least that showed the wait: start loomwm, open the settings, and how long the main loop took to answer
# meanwhile. Then, with the probe build, pictures of the pages with widths and with the keyboard.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Start-Loom '[look]'
[Cert]::Start()
Loom settings 5000
[Cert]::Report('first opening of the settings')
[Cert]::Worst(3)
Shot 'strip'
foreach ($page in 'Keyboard', 'Programs') {
  $p = (State).press | Where-Object Tap -match "Show.*$page" | Select-Object -First 1
  if ($p) { Click $p.X $p.Y; Start-Sleep 3; Shot $page.ToLower() } else { "no tab $page" }
}
[Cert]::Report('with the other pages')
[Cert]::Stop()
(State).press | Select-Object -First 30 | ForEach-Object { "$($_.X),$($_.Y) $($_.Tap)" }
Loom quit 1500
