. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll(); Remove-Item dialog.txt -ErrorAction SilentlyContinue
Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', (Resolve-Path forms.ps1).Path, '-N', '4' -WorkingDirectory $PWD; Start-Sleep -Seconds 4
$inst = "$env:LOCALAPPDATA\Programs\loomwm"
foreach ($sh in 'powershell', 'pwsh') {
  "== $sh"
  $o = & $sh -NoProfile -ExecutionPolicy Bypass -Command 'irm https://github.com/rubenitx/loomwm/releases/latest/download/install.ps1 | iex' 2>&1 | ForEach-Object { "$_" }; "exit $LASTEXITCODE | $($o -join ' / ')"
  Start-Sleep -Seconds 5; "processes $(@(Get-Process loomwm -ErrorAction SilentlyContinue).Count), $(& "$inst\loomc.exe" --version), shortcut $(Test-Path "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\loomwm.lnk")"; Save-Shot "w-$sh.png"
  Add-Type -AssemblyName System.Windows.Forms; [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Seconds 2
  & "$inst\loomc.exe" state | Select-Object -First 6; Save-Shot "i-$sh.png"
  $r = & $sh -NoProfile -ExecutionPolicy Bypass -Command "& ([scriptblock]::Create((irm https://github.com/rubenitx/loomwm/releases/latest/download/install.ps1))) -Remove" 2>&1 | ForEach-Object { "$_" }; "remove | $($r -join ' / ') | processes $(@(Get-Process loomwm -ErrorAction SilentlyContinue).Count) folder $(Test-Path $inst) settings $(Test-Path "$env:APPDATA\loomwm")"
}
