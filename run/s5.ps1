. ./common.ps1
function Rects { (1..5 | ForEach-Object { At "W$_" }) -join ' | ' }
function Esc { Down 0x1B; Up 0x1B }
$link = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Zzqtest.lnk"
foreach ($b in 'base', 'new') {
  "--- $b C1 the first start"
  Begin-Case $b $null; Remove-Item "$env:APPDATA\loomwm\settings.toml" -ErrorAction SilentlyContinue; $f = Forms
  (New-Object -ComObject Shell.Application).UndoMinimizeALL(); Start-Sleep 1; $was = Rects; Start-Loom; Start-Sleep 3; Save-Shot "c1-$b.png"
  Check 'nothing of yours moves while the welcome is open' ((Rects) -eq $was) "$was -> $(Rects)"
  Esc; Start-Sleep 3; Check 'and then it is arranged' ((Rects) -ne $was -and @(State).Count -ge 5) "$(Strip)"; End-Case $f
  "--- $b A10 the rules change"
  Begin-Case $b; $f = Forms; Start-Loom; C focus-first; C float; C focus-first; C focus-right; C pocket; Start-Sleep 1
  $floating = @(State | Where-Object { $_ -match 'Floating' } | ForEach-Object { $_ -replace '.*\| ' }) -join ' '; $pocketed = @(State | Where-Object { $_ -match 'shown=false' } | ForEach-Object { $_ -replace '.*\| ' }) -join ' '
  "  floating: $floating; in the pocket: $pocketed"
  Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`n[[rule]]`napp = `"mspaint.exe`"`nfloating = true"; Start-Sleep 3
  $after = @(State | Where-Object { $_ -match 'Floating' } | ForEach-Object { $_ -replace '.*\| ' }) -join ' '; $still = @(State | Where-Object { $_ -match 'shown=false' } | ForEach-Object { $_ -replace '.*\| ' }) -join ' '
  Check 'what was floated by hand still floats, and the pocket keeps its window' ($floating -ne '' -and $after -eq $floating -and $still -eq $pocketed) "floating '$after', pocket '$still'"; End-Case $f
  "--- $b C17 an emoji in the search, B7 a program installed since the search was last opened"
  Remove-Item $link -ErrorAction SilentlyContinue
  Begin-Case $b; $f = Forms; Start-Loom; Start-Sleep 2
  C search; Start-Sleep 1; [System.Windows.Forms.SendKeys]::SendWait([char]::ConvertFromUtf32(0x1F600)); Start-Sleep 1; Save-Shot "c17-$b.png"; Esc; Start-Sleep 1
  Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force
  $s = (New-Object -ComObject WScript.Shell).CreateShortcut($link); $s.TargetPath = "$env:WINDIR\System32\notepad.exe"; $s.Save(); Start-Sleep 62
  C search; Start-Sleep 3; [System.Windows.Forms.SendKeys]::SendWait('Zzqtest'); Start-Sleep 1; Save-Shot "b7-$b.png"; [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep 3
  Check 'it is found by the search the first time it is opened' (@(Get-Process notepad -ErrorAction SilentlyContinue).Count -gt 0)
  Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force; Remove-Item $link; End-Case $f
}
