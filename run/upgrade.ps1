# The installer of the owner's computer, over the version that is there, with windows open and one program that the
# settings leave alone: the same order, its rule gone, the new version running and that program in its place.
. ./certify-lib.ps1
Add-Type -AssemblyName System.Windows.Forms
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2,C3'; $map = Start-Process charmap -PassThru; Start-Sleep 1
$dir = "$env:LOCALAPPDATA\Programs\loomwm"
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null
Set-Content $Toml "[layout]`ngap = 20`n`n[[rule]]`napp = `"notepad.exe`"`nspace = 2`n`n[[rule]]`napp = `"stackshot`"`nignore = true`n`n[[rule]]`napp = `"TaskManagerWindow`"`nfloating = true`n`n[[rule]]`napp = `"charmap`"`nignore = true`n`n[[rule]]`nclass = `"TaskManagerWindow`"`nignore = true`n"
New-Item -ItemType Directory -Force before | Out-Null; Copy-Item before-loomwm.exe before/loomwm.exe; Copy-Item before-loomc.exe before/loomc.exe
powershell -NoProfile -ExecutionPolicy Bypass -File ./install.ps1 -From (Resolve-Path before).Path; Start-Sleep 5
$lc = "$dir\loomc.exe"
function Order { (& $lc state | Where-Object { $_ -match 'Kind\.Tiled' } | ForEach-Object { if ($_ -match 'want (-?\d+),.*\| (.*)$') { [pscustomobject]@{ X = [int]$Matches[1]; T = $Matches[2] } } } | Sort-Object X | ForEach-Object T) -join ' ' }
& $lc focus-first; Start-Sleep 1; & $lc move-right; Start-Sleep 1; & $lc width-next; Start-Sleep 1
"before: $(& $lc --version 2>&1 | Select-Object -First 1) | $(Order)"
(Get-Content ajustes.ps1 -Raw) -replace "'stackshot',", "'stackshot', 'charmap'," | Set-Content ajustes.ps1
$c = Start-Process cmd -ArgumentList '/c', "`"$((Resolve-Path instalar-loomwm.cmd).Path)`"" -PassThru; Start-Sleep 4; Shot 'installing'; [void]$c.WaitForExit(60000); "the installer left $($c.ExitCode)"; Start-Sleep 3
"after: $(& $lc --version 2>&1 | Select-Object -First 1) | $(Order)"
& $lc state
'--- settings'; Get-Content $Toml; '--- copy'; Get-Content "$Toml.antes" | Select-Object -First 30
"running: $(@(Get-CimInstance Win32_Process -Filter "Name='loomwm.exe'" | ForEach-Object { $_.CommandLine }) -join ' | ')"
Shot 'after'
& $lc settings; Start-Sleep 2; Shot 'settings'; & $lc quit; Start-Sleep 2; Stop-Process $forms, $map
