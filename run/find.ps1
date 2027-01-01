# Does the search always get what is typed, and always end where it was told?
. ./lib.ps1
. ./mouse.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
Add-Monitors '1600x900'
Set-Content forms.ps1 @'
Add-Type -AssemblyName System.Windows.Forms
$names = 'Alpha', 'Bravo', 'Charlie', 'Delta', 'Echo'; $i = 0
$all = foreach ($n in $names) { $i++; $f = New-Object System.Windows.Forms.Form; $f.Text = $n; $f.StartPosition = 'Manual'; $f.Size = New-Object System.Drawing.Size 700, 500; $f.Location = New-Object System.Drawing.Point $(if ($i -gt 3) { 2000 + 40 * $i } else { 60 * $i }), (60 * $i); $f.Show(); $f }
[System.Windows.Forms.Application]::Run()
'@
$forms = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', 'forms.ps1' -PassThru; Start-Sleep -Seconds 4
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null; Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
$bad = 0; $n = 0
foreach ($wait in 600, 250, 120, 60) {
  foreach ($t in 'delta', 'alpha', 'echo', 'charlie', 'bravo', 'delta') {
    $n++; Loom search; Start-Sleep -Milliseconds $wait; $typing = Front
    [System.Windows.Forms.SendKeys]::SendWait($t); Start-Sleep -Milliseconds $wait
    if ($wait -ge 250) { Save-Shot "n$n.png" }
    [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep -Milliseconds 900
    $now = Front; $ok = $now -match $t
    if (-not $ok) { $bad++ } elseif ($wait -ge 250) { Remove-Item "../out/n$n.png" }
    "$n wait $wait  typed in <$typing>  $t -> $now $(if (-not $ok) { '   FAIL' })"
  }
}
"failures: $bad of $n"
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
