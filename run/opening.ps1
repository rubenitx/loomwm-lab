# A program that opens in an empty workspace, or in one with windows, has the keyboard: how many times not, and
# who has it then. Programs quick and slow to open, and closed by killing them.
param([int]$Rounds = 30)
. ./certify-lib.ps1
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2'
foreach ($exe in 'old', 'new') {
  Copy-Item "$exe.exe" loomwm.exe -Force; Start-Loom; $bad = @(); $n = 0
  foreach ($i in 1..$Rounds) {
    foreach ($space in 6, 1) {
      foreach ($what in 'charmap', 'form') {
        Loom "workspace-$space" 350
        if ($what -eq 'form') { $p = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', "$env:TEMP\cert-forms.ps1", '-Titles', "New$i" -PassThru; $title = "New$i" } else { $p = Start-Process charmap -PassThru; $title = 'Character Map' }
        foreach ($t in 1..200) { if ([Cert]::FindWindowW([NullString]::Value, $title) -ne $Z) { break }; Start-Sleep -Milliseconds 20 }
        Tap 0x1B; Start-Sleep -Milliseconds 1300; $n++
        $h = [Cert]::GetForegroundWindow()
        if ($h -eq $Z -or [Cert]::Title($h) -ne $title) { $bad += "$what in $space`: $(if ($h -eq $Z) { 'nobody' } else { "$([Cert]::Class($h)) '$([Cert]::Title($h))'" })" }
        Stop-Process $p -Force; Start-Sleep -Milliseconds 350
      }
    }
  }
  "$exe | $n openings | without the keyboard: $($bad.Count)  $(($bad | Group-Object | ForEach-Object { "$($_.Name) x$($_.Count)" }) -join ' ; ')"
  Loom quit 2000
}
Stop-Process $forms
