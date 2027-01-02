# N6, the glyphs of the settings: each tab chosen and hovered, its frames kept. Needs lib.ps1 as certify-lib.ps1.
param([string]$Look = 'motion = 2')
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
function Record([int]$X, [int]$Y, [int]$W, [int]$H, [int]$Ms, [string]$Name) {
  $frames = New-Object System.Collections.ArrayList; $sw = [Diagnostics.Stopwatch]::StartNew()
  while ($sw.ElapsedMilliseconds -lt $Ms) { $b = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($b); $g.CopyFromScreen($X, $Y, 0, 0, $b.Size); $g.Dispose(); [void]$frames.Add($b) }
  $i = 0; foreach ($f in $frames) { $f.Save("$Out\$Name-$($i.ToString('000')).png"); $f.Dispose(); $i++ }
  "$Name $i frames"
}
$pages = 'Strip','Spaces','Island','Light','Shortcuts','Keyboard','Programs','General','About'
foreach ($theme in 'dark','light') {
  Start-Loom "[look]`nappearance = `"$theme`"`n$Look"
  Loom settings 2000
  Shot "$theme-panel"
  foreach ($p in $pages[1..8] + $pages[0]) {
    $at = (State).press | Where-Object { $_.Tap -eq "Show($p)" -or $_.Tap -eq "Show(Page.$p)" -or $_.Tap -match "Show\(.*$p\)" } | Select-Object -First 1
    if (-not $at) { "no tab $p"; (State).press | Select-Object -First 12 | Out-String; continue }
    # The pointer comes from below, so the first frames are the hint.
    Move-To $at.X ($at.Y + 120); Start-Sleep -Milliseconds 500
    Move-To $at.X $at.Y
    Record ($at.X - 48) ($at.Y - 20) 130 40 500 "$theme-$p-hint"
    Button 2; Button 4
    Start-Sleep -Milliseconds 30
    $now = (State).press | Where-Object { $_.Tap -match "Show\(.*$p\)" } | Select-Object -First 1
    Record ($now.X - 65) ($now.Y - 20) 130 40 1700 "$theme-$p"
    Move-To $now.X ($now.Y + 200); Start-Sleep -Milliseconds 400
    Shot "$theme-$p-rest"
  }
  Chord @() 0x1B; Start-Sleep 1
  Loom search 120; Record 640 40 120 70 900 "$theme-search"; Chord @() 0x1B; Start-Sleep 1
  Loom clock 120; Record 1500 300 420 500 1500 "$theme-clock"; Chord @() 0x1B; Start-Sleep 1
  Loom quit 1500
}
Get-ChildItem "$Out\err-*" | ForEach-Object { Get-Content $_ | Select-Object -Last 8 }
