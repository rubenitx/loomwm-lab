. ./head.ps1
Install 'libreoffice-fresh', 'notepadplusplus'
$office = "$env:ProgramFiles\LibreOffice\program\soffice.exe"; $npp = "$env:ProgramFiles\Notepad++\notepad++.exe"
New-Item -ItemType Directory -Force C:\loom | Out-Null; Set-Content C:\loom\a.txt 'hola'
Bench {
  App 'Writer' 'soffice,soffice.bin' { Start-Process $office -ArgumentList '--writer', '--norestore' } 'Writer' -patience 180000 -extra { param($h) Start-Sleep 8; foreach ($i in 1..3) { Full Writer $h 0 '^+j' } }
  App 'Notepad++' 'notepad++' { Start-Process $npp -ArgumentList '-multiInst', '-nosession', 'C:\loom\a.txt' } 'Notepad\+\+' -extra { param($h) foreach ($i in 1..2) { Full 'Notepad++' $h 0 '{F11}' } }
}
