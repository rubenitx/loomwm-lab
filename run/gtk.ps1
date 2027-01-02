. ./head.ps1
Install '7zip', 'keepassxc', 'vlc', 'gimp', 'libreoffice-fresh', 'dbeaver'
$seven = "$env:ProgramFiles\7-Zip\7zFM.exe"
$kee = "$env:ProgramFiles\KeePassXC\KeePassXC.exe"
$vlc = "$env:ProgramFiles\VideoLAN\VLC\vlc.exe"
$gimp = (Get-ChildItem "$env:ProgramFiles\GIMP*\bin\gimp*.exe", "$env:LOCALAPPDATA\Programs\GIMP*\bin\gimp*.exe" -ErrorAction SilentlyContinue | Where-Object Name -match '^gimp(-[\d.]+)?\.exe$' | Select-Object -First 1).FullName
$office = "$env:ProgramFiles\LibreOffice\program\soffice.exe"
$beaver = (Get-ChildItem "$env:ProgramFiles\DBeaver\dbeaver.exe", "$env:LOCALAPPDATA\DBeaver\dbeaver.exe" -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
$py = (Get-Command pythonw.exe -ErrorAction SilentlyContinue).Source
New-Item -ItemType Directory -Force "$env:APPDATA\vlc" | Out-Null; Set-Content "$env:APPDATA\vlc\vlcrc" "[qt]`nqt-privacy-ask=0`nqt-updates-notif=0"
foreach ($e in $seven, $kee, $vlc, $gimp, $office, $beaver, $py) { if ($e -and (Test-Path $e)) { "$e $((Get-Item $e).VersionInfo.ProductVersion)" } else { "missing: $e" } }
Bench {
  App '7zip' '7zFM' { Start-Process $seven } '.' -extra { param($h) Dialog 7zip 7zFM 'options dialog' $h '%to' }
  if (Test-Path $kee) { App 'KeePassXC' 'KeePassXC' { Start-Process $kee } 'KeePassXC' -extra { param($h) Start-Sleep 2; Dialog KeePassXC KeePassXC 'open dialog' $h '^o' } }
  if (Test-Path $vlc) { App 'VLC' 'vlc' { Start-Process $vlc } 'VLC' -extra { param($h) Dialog VLC vlc 'open dialog' $h '^o'; Dialog VLC vlc 'preferences' $h '^p'; Full VLC $h 0 '{F11}' } }
  if ($gimp) { $gp = (Get-Item $gimp).BaseName; App 'GIMP' $gp { Start-Process $gimp } 'GNU Image|GIMP' -patience 180000 -extra { param($h) Start-Sleep 8; Dialog GIMP $gp 'new image dialog' $h '^n'; Dialog GIMP $gp 'open dialog' $h '^o' } }
  if (Test-Path $office) {
    App 'LibreOffice' 'soffice,soffice.bin' { Start-Process $office -ArgumentList '--nologo' } 'LibreOffice' -patience 180000 -noabuse -extra { param($h) Start-Sleep 4 }
    App 'Writer' 'soffice,soffice.bin' { Start-Process $office -ArgumentList '--writer', '--norestore' } 'Writer' -patience 180000 -extra { param($h) Start-Sleep 5; Dialog Writer 'soffice,soffice.bin' 'find dialog' $h '^h'; Dialog Writer 'soffice,soffice.bin' 'open dialog' $h '^o'; Belongs Writer 'soffice,soffice.bin' 'menu' $h { Keys '%f' 500 } { Keys '{ESC}{ESC}' } -nokeys; Full Writer $h 0 '^+j' }
  }
  if ($beaver) { App 'DBeaver' 'dbeaver,javaw,java' { Start-Process $beaver -ArgumentList '-nl', 'en' } 'DBeaver' -patience 180000 -extra { param($h) Start-Sleep 10; Wins 'dbeaver,javaw,java' | ForEach-Object { Show-Win $_ }; Keys '{ESC}' 1000; Dialog DBeaver 'dbeaver,javaw,java' 'preferences' $h '%wp' } }
  if ($py) { App 'IDLE' 'pythonw' { Start-Process $py -ArgumentList '-m', 'idlelib' } 'IDLE' -extra { param($h) Start-Sleep 2; Dialog IDLE pythonw 'open dialog' $h '^o'; Dialog IDLE pythonw 'settings dialog' $h '%on' } }
}
