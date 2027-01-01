. ./head.ps1
Install 'microsoft-windows-terminal', 'notepadplusplus'
New-Item -ItemType Directory -Force C:\loom | Out-Null; Set-Content C:\loom\a.txt 'hola'
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -property productPath
$wt = (Get-Command wt.exe -ErrorAction SilentlyContinue).Source; if (-not $wt) { $wt = (Get-ChildItem 'C:\ProgramData\chocolatey\lib\microsoft-windows-terminal' -Recurse -Filter wt.exe -ErrorAction SilentlyContinue | Select-Object -First 1).FullName }
$npp = "$env:ProgramFiles\Notepad++\notepad++.exe"
"vs=$vs wt=$wt code=$((Get-Item C:\code\Code.exe).VersionInfo.ProductVersion) npp=$((Get-Item $npp).VersionInfo.ProductVersion) wez=$wez"
Bench {
  App 'Notepad++' 'notepad++' { Start-Process $npp -ArgumentList '-multiInst', '-nosession', 'C:\loom\a.txt' } 'Notepad\+\+' -extra { param($h) Dialog 'Notepad++' 'notepad++' 'find dialog' $h '^f'; Dialog 'Notepad++' 'notepad++' 'open dialog' $h '^o'; Full 'Notepad++' $h 0 '{F11}' }
  if ($vs) { App 'VisualStudio' 'devenv' { Start-Process $vs } 'Visual Studio' -patience 180000 -noabuse -noclose -extra { param($h) Start-Sleep 8; Wins devenv | ForEach-Object { Show-Win $_ }; Save-Shot "vs-start-$($script:Scale).png" }
    App 'VisualStudio-ide' 'devenv' { Start-Process $vs -ArgumentList '/nosplash', 'C:\loom\a.txt' } 'Microsoft Visual Studio' -patience 180000 -extra { param($h) Start-Sleep 15; Dialog VisualStudio-ide devenv 'open dialog' $h '^o' } }
}
