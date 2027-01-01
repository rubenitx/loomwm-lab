# How long the main loop takes to answer while it opens what is asked for: programs from the search and
# the settings file. Needs lib.ps1 beside it as certify-lib.ps1.
. ./certify-lib.ps1
Add-Type -AssemblyName System.Windows.Forms
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2'
Start-Loom
Start-Sleep 5
[Cert]::Start()
function Type-It([string]$t) { [System.Windows.Forms.SendKeys]::SendWait($t); Start-Sleep -Milliseconds 700 }
foreach ($name in 'notepad', 'paint', 'calculator', 'wordpad', 'character map', 'registry', 'notepad', 'paint', 'task manager', 'services') {
  Loom search 900; Type-It $name
  $f = (State).found | Select-Object -First 1
  [Cert]::Forget(); [Cert]::Doing = "open $name"; Tap 0x0D; Start-Sleep -Seconds 4
  "$name -> $($f.Title): front='$(Front)' open=$(Open-Now)"
  [Cert]::Report("opening $name")
  Get-Process notepad, mspaint, CalculatorApp, charmap, regedit, Taskmgr, mmc -ErrorAction SilentlyContinue | Stop-Process -ErrorAction SilentlyContinue
  Start-Sleep 1
}
foreach ($i in 1, 2, 3) {
  Loom settings 900; $p = (State).press | Where-Object Tap -match 'Show.*General' | Select-Object -First 1; Click $p.X $p.Y; Start-Sleep 1
  $p = (State).press | Where-Object Tap -eq 'Tap.OpenFile' | Select-Object -First 1
  [Cert]::Forget(); [Cert]::Doing = 'open the file'; Click $p.X $p.Y; Start-Sleep -Seconds 4
  "settings file: front class=$([Cert]::Class([Cert]::GetForegroundWindow())) '$(Front)' open=$(Open-Now)"
  [Cert]::Report("opening the settings file $i")
  Get-Process notepad, OpenWith -ErrorAction SilentlyContinue | Stop-Process; Start-Sleep 1
}
[Cert]::Stop()
Loom quit 1500; Stop-Process $forms
