# The settings file is open in another program, as an antivirus has it for an instant, when a setting changes:
# the change must be in the file a moment later, and live. Open for good, it must be said and not lost here.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2'
function Look { "$((Get-Content $Toml -Raw) -replace "`r?`n", ' | ')" }
foreach ($exe in 'old', 'new') {
  Copy-Item "$exe.exe" loomwm.exe -Force; Start-Loom
  Loom settings 900
  foreach ($share in 'Read', 'None') { foreach ($ms in 0, 120, 300, 450, 1500) {
    Set-Content $Toml '[look]'; Start-Sleep -Milliseconds 700
    $p = @((State).press | Where-Object Tap -match 'Tap\.Show.*Light'); if ($p) { Click $p[0].X $p[0].Y; Start-Sleep -Milliseconds 700 }
    $p = @((State).press | Where-Object Tap -match '^Tap\.Put \{ path: look\.light, raw: "#')[0]
    if (-not $p) { "$exe | no such button: $(@((State).press | ForEach-Object Tap) -join ', ')"; break }
    $f = if ($ms) { [IO.File]::Open($Toml, 'Open', 'Read', $share) }
    Click $p.X $p.Y; Start-Sleep -Milliseconds $ms; if ($f) { $f.Close() }
    Start-Sleep -Milliseconds 900
    "{0} | open for {1,4} ms after the click, lets others {4} | in the file: {2} | {3}" -f $exe, $ms, ((Look) -match 'light = "#'), (Look), $(if ($share -eq 'Read') { 'read' } else { 'do nothing' })
  } }
  Tap 0x1B; Loom quit 2000
}
Stop-Process $forms
