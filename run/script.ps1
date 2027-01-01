. ./head.ps1
Install 'libreoffice-fresh', 'dbeaver', 'notepadplusplus'
$office = "$env:ProgramFiles\LibreOffice\program\soffice.exe"; $npp = "$env:ProgramFiles\Notepad++\notepad++.exe"
$beaver = "$env:ProgramFiles\DBeaver\dbeaver.exe"
New-Item -ItemType Directory -Force C:\loom | Out-Null; Set-Content C:\loom\a.txt 'hola'
Bench {
  App 'Writer' 'soffice,soffice.bin' { Start-Process $office -ArgumentList '--writer', '--norestore' } 'Writer' -patience 180000 -noabuse -extra { param($h) Start-Sleep 5; Full Writer $h 0 '^+j' }
  App 'Notepad++' 'notepad++' { Start-Process $npp -ArgumentList '-multiInst', '-nosession', 'C:\loom\a.txt' } 'Notepad\+\+' -noabuse -extra { param($h) Full 'Notepad++' $h 0 '{F11}' }
  "-------- DBeaver"
  Start-Process $beaver -ArgumentList '-nl', 'en'; Start-Sleep 45; Wins 'dbeaver,javaw,java' | ForEach-Object { Show-Win $_ }; & ./loomc.exe state; Save-Shot "dbeaver-$($script:Scale).png"
  $m = @(Wins 'dbeaver,javaw,java' | Where-Object { $_.Owner -eq 0 -and $_.Title -match 'DBeaver' -and ($_.Style -band 0x00C40000) })[0]
  if ($m) { P1 DBeaver ([pscustomobject]@{ H = $m.H; Settled = 0; Path = 'measured late' }); Abuse DBeaver $m.H; Shut DBeaver $m.H }
  Get-Process dbeaver, javaw, java -ErrorAction SilentlyContinue | Stop-Process -Force
  "-------- calc"; Start-Process calc; Start-Sleep 8; Get-Process *calc* -ErrorAction SilentlyContinue | ForEach-Object { "    $($_.Name) $($_.MainWindowTitle)" }; Wins 'ApplicationFrameHost,CalculatorApp,win32calc' | ForEach-Object { Show-Win $_ }
  $c = @(Wins 'ApplicationFrameHost,CalculatorApp,win32calc' | Where-Object Title -match 'Calc')[0]; if ($c) { P1 Calculator ([pscustomobject]@{ H = $c.H; Settled = 0; Path = 'measured late' }); Shut Calculator $c.H }
  Get-Process *calc* -ErrorAction SilentlyContinue | Stop-Process -Force
  App 'Explorer' 'explorer' { Start-Process explorer C:\Windows } 'Windows' -noabuse -extra { param($h) Start-Sleep 2; Focus-Win $h; Keys '{DOWN}' 500; Dialog Explorer explorer 'properties' $h '%{ENTER}' }
}
