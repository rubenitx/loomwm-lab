# From the old loomwm, running and starting with Windows, to the new one with the .cmd a person would double-click.
. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
$ProgressPreference = 'SilentlyContinue'
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
Set-Content forms.ps1 @'
Add-Type -AssemblyName System.Windows.Forms
$all = foreach ($i in 1..4) { $f = New-Object System.Windows.Forms.Form; $f.Text = "W$i"; $f.StartPosition = 'Manual'; $f.Size = New-Object System.Drawing.Size 700, 500; $f.Location = New-Object System.Drawing.Point (60 * $i), (60 * $i); $f.Show(); $f }
[System.Windows.Forms.Application]::Run()
'@
$forms = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', 'forms.ps1' -PassThru; Start-Sleep -Seconds 4
foreach ($f in 'loomwm', 'loomc') { Invoke-WebRequest "https://github.com/rubenitx/loomwm-lab/releases/download/old/old-$f.exe" -OutFile "$env:TEMP\$f.exe" }
$inst = "$env:LOCALAPPDATA\Programs\loomwm"
Start-Process "$env:TEMP\loomwm.exe" -ArgumentList 'install' -Wait -NoNewWindow; Start-Sleep -Seconds 1
if (-not (Get-Process loomwm -ErrorAction SilentlyContinue)) { Start-Process "$inst\loomwm.exe" }; Start-Sleep -Seconds 6
'--- before'; Get-Process loomwm | ForEach-Object { "$($_.Id) $($_.Path) $([math]::Round($_.WorkingSet64/1MB)) MB" }
"run key: $((Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue).loomwm)"
"start menu: $(Test-Path "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\loomwm.lnk")"; Get-ChildItem "$env:APPDATA\loomwm" -ErrorAction SilentlyContinue | ForEach-Object Name
Save-Shot u1.png
$c = Start-Process cmd -ArgumentList '/c', "`"$((Resolve-Path instalar-loomwm.cmd).Path)`"" -PassThru; Start-Sleep -Seconds 9; Save-Shot u2.png; $c.WaitForExit(40000) | Out-Null; "installer exit: $($c.ExitCode)"; Start-Sleep -Seconds 1
'--- after'; Get-Process loomwm | ForEach-Object { "$($_.Id) $($_.Path) $([math]::Round($_.WorkingSet64/1MB)) MB" }
"version: $(& "$inst\loomc.exe" --version)"; Get-ChildItem $inst | ForEach-Object { "$($_.Name) $($_.Length)" }
"run key: $((Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue).loomwm)"
Get-ChildItem "$env:APPDATA\loomwm" | ForEach-Object Name; & "$inst\loomc.exe" state; Save-Shot u3.png
Get-ChildItem "$env:LOCALAPPDATA\loomwm" | ForEach-Object Name; Get-Content "$env:LOCALAPPDATA\loomwm\log.txt" -ErrorAction SilentlyContinue | Select-Object -Last 5
'--- removing it'; $c = Start-Process cmd -ArgumentList '/c', "`"$((Resolve-Path desinstalar-loomwm.cmd).Path)`" < nul" -PassThru; $c.WaitForExit(30000) | Out-Null; Start-Sleep -Seconds 1
"left: $(@(Get-Process loomwm -ErrorAction SilentlyContinue).Count) processes, folder $(Test-Path $inst), shortcut $(Test-Path "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\loomwm.lnk"), run key <$((Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue).loomwm)>, work area $([System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea)"; Save-Shot u4.png
