. ./head.ps1
Get-Code; Get-Wez
Install 'microsoft-windows-terminal', 'notepadplusplus'
New-Item -ItemType Directory -Force C:\loom | Out-Null; Set-Content C:\loom\a.txt 'hola'
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -property productPath
$wt = (Get-Command wt.exe -ErrorAction SilentlyContinue).Source; if (-not $wt) { $wt = (Get-ChildItem 'C:\ProgramData\chocolatey\lib\microsoft-windows-terminal' -Recurse -Filter wt.exe -ErrorAction SilentlyContinue | Select-Object -First 1).FullName }
$npp = "$env:ProgramFiles\Notepad++\notepad++.exe"
"vs=$vs wt=$wt code=$((Get-Item C:\code\Code.exe).VersionInfo.ProductVersion) npp=$((Get-Item $npp).VersionInfo.ProductVersion) wez=$wez"
Bench {
  App 'VSCode' 'Code' { Start-Process C:\code\Code.exe -ArgumentList 'C:\loom', 'C:\loom\a.txt' } 'Visual Studio Code' -extra { param($h) Start-Sleep 5; Dialog VSCode Code 'open dialog' $h '^o'; Belongs VSCode Code 'context menu' $h { Keys '+{F10}' 300 } { Keys '{ESC}' } -nokeys; Full VSCode $h }
  App 'WezTerm' 'wezterm-gui' { Start-Process $wez } '.' -cell 20 -extra { param($h) Full WezTerm $h 20 '%{ENTER}' }
  if ($wt) { App 'Terminal' 'WindowsTerminal' { Start-Process $wt } '.' -cell 20 -extra { param($h) Dialog Terminal WindowsTerminal 'about to close two tabs' $h '^+t' '^+w'; Full Terminal $h 20 } }
}
