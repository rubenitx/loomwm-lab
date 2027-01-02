# How many times Enter, a click, the overview and the icons of the islands end in the window asked for, when
# it is out of view. Windows may refuse the keyboard to a program that is no longer in front.
param([int]$Rounds = 15)
. ./certify-lib.ps1
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2,C3,C4,C5'
function Type-It([string]$t) { [System.Windows.Forms.SendKeys]::SendWait($t); Start-Sleep -Milliseconds 400 }
function Found([string]$w) { @((State).press | Where-Object Tap -match '^Tap\.Found \{ 0: 0 \}')[0] }
foreach ($exe in 'old', 'new') {
  Copy-Item "$exe.exe" loomwm.exe -Force; Start-Loom "[look]`nappearance = `"dark`""
  $miss = @{ enter = 0; click = 0; icon = 0; esc = 0; action = 0 }; $trail = @()
  foreach ($i in 1..$Rounds) {
    foreach ($w in 'C1', 'C5') {
      Loom search 500; Type-It $w; Tap 0x0D; Start-Sleep -Milliseconds 700
      if ((Front) -ne $w) { $miss.enter++; $trail += "enter $w -> $(Front)" }
    }
    foreach ($w in 'C1', 'C5') {
      Loom search 500; Type-It $w; $p = Found $w; Click $p.X $p.Y; Start-Sleep -Milliseconds 700
      if ((Front) -ne $w) { $miss.click++; $trail += "click $w -> $(Front)" }
    }
    foreach ($w in 'C1', 'C5') {
      Loom clock 700
      $p = @((State).press | Where-Object Tap -match '^Tap\.Window'); if (-not $p) { $miss.icon++; $trail += 'no icons'; continue }; $p = if ($w -eq 'C1') { $p[0] } else { $p[-1] }
      $want = if ($p.Tap -match '0: (\d+)') { [Cert]::Title([IntPtr][long]$Matches[1]) }
      Click $p.X $p.Y; Start-Sleep -Milliseconds 700
      if ((Front) -ne $want) { $miss.icon++; $trail += "icon $want -> $(Front)" }
    }
    $was = Front; Loom search 500; Tap 0x1B; Start-Sleep -Milliseconds 400; if ((Front) -ne $was) { $miss.esc++; $trail += "esc $was -> $(Front)" }
    $was = Front; Loom overview 900; Tap 0x1B; Start-Sleep -Milliseconds 700; if ((Front) -ne $was) { $miss.esc++; $trail += "overview esc $was -> $(Front)" }
    $was = Front; Loom search 500; Type-It 'loomwm settings'; Tap 0x0D; Start-Sleep -Milliseconds 700
    if ((Open-Now) -notmatch '^settings' -or (Front) -ne 'loomwm search') { $miss.action++; $trail += "settings from the search -> $(Open-Now) $(Front)" }
    Tap 0x1B; Start-Sleep -Milliseconds 500; if ((Front) -ne $was) { $miss.esc++; $trail += "settings esc $was -> $(Front)" }
  }
  "$exe | $Rounds rounds | not where asked: " + (($miss.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Name) $($_.Value)" }) -join ', ')
  $trail | Select-Object -First 12 | ForEach-Object { "    $_" }
  Loom quit 2000
}
Stop-Process $forms
