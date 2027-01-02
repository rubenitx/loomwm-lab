# What people will do: 0.3.0 put in by the line of its page, windows arranged and a setting of their own; the installer
# of the new one over it; back to 0.3.0; the new one again; and taken away. No window lost, nothing left behind.
. ./certify-lib.ps1
Add-Type -AssemblyName System.Windows.Forms
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep 1
$script:good = 0; $script:bad = 0
function Check([string]$What, [bool]$Ok, $Seen = '') { if ($Ok) { $script:good++; "ok   $What" } else { $script:bad++; "FAIL $What   seen: $Seen" } }
function Work { $a = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea; "$($a.X),$($a.Y) $($a.Width)x$($a.Height)" }
$dir = "$env:LOCALAPPDATA\Programs\loomwm"; $lc = "$dir\loomc.exe"; $before = Work
$forms = Forms 'P1,P2,P3,P4'
function Version { "$(& $lc --version 2>&1 | Select-Object -First 1)" }
function Order { (& $lc state | Where-Object { $_ -match 'Kind\.Tiled' } | ForEach-Object { if ($_ -match 'w(\d+) Kind.* want (-?\d+),-?\d+ (\d+)x.*\| (.*)$') { [pscustomobject]@{ S = [int]$Matches[1]; X = [int]$Matches[2]; W = $Matches[3]; T = $Matches[4] } } } | Sort-Object S, X | ForEach-Object { "$($_.S):$($_.T):$($_.W)" }) -join ' ' }
function Titles { ((Order) -split ' ' | ForEach-Object { ($_ -split ':')[1] } | Sort-Object) -join ' ' }
function Alive { $p = @(Get-CimInstance Win32_Process -Filter "Name='loomwm.exe'"); "$($p.Count) $(@($p | Where-Object { $_.CommandLine -match '--guardian' }).Count)" }

$old = 'https://github.com/rubenitx/loomwm/releases/download/v0.3.0'
New-Item -ItemType Directory -Force old, new | Out-Null
Invoke-WebRequest "$old/loomwm-windows-x64.zip" -OutFile old.zip -UseBasicParsing; Expand-Archive old.zip old -Force
Invoke-WebRequest "$old/install.ps1" -OutFile old/install.ps1 -UseBasicParsing
Copy-Item loomwm.exe, loomc.exe new/; Copy-Item new-install.ps1 new/install.ps1
function Install([string]$Which) { powershell -NoProfile -ExecutionPolicy Bypass -File "$Which/install.ps1" -From (Resolve-Path $Which).Path; Start-Sleep 5 }

Install old; Tap 0x1B; Start-Sleep 1
Check '0.3.0 is in' ((Version) -match '0\.3\.0') (Version)
Add-Content $Toml "`n[layout]`ngap = 20`n"; Start-Sleep 2
& $lc focus-first; Start-Sleep 1; & $lc move-right; Start-Sleep 1; & $lc width-next; Start-Sleep 1; & $lc move-to-workspace-3; Start-Sleep 1; & $lc workspace-1; Start-Sleep 1
$was = Order; $file = Get-Content $Toml -Raw; "before: $was"
Install new; Shot 'after'
Check 'the new one is in and running, with its guardian' ((Version) -match '0\.4\.0' -and (Alive) -eq '2 1') "$(Version) $(Alive)"
Check 'every window where it was, as wide as it was' ((Order) -eq $was) (Order)
Check 'the settings untouched' ((Get-Content $Toml -Raw) -eq $file) (Get-Content $Toml -Raw)
Check 'the welcome does not come again' (("$(& $lc state)") -match 'open nothing') ((& $lc state | Select-String '^open') -join ' ')
Check 'loomc works in a new terminal' ((powershell -NoProfile -Command '$env:Path = [Environment]::GetEnvironmentVariable("Path", "User") + ";" + $env:Path; loomc --version') -match '0\.4\.0')
Check 'nothing left of the old one' (-not (Get-ChildItem $dir -Filter *.old)) ((Get-ChildItem $dir).Name -join ' ')
& $lc tabs; Start-Sleep 1; & $lc undo; Start-Sleep 1
Install old
Check 'back to 0.3.0 no window is lost' ((Titles) -eq 'P1 P2 P3 P4') (Order)
Install new
Check 'and forward again neither' ((Titles) -eq 'P1 P2 P3 P4') (Order)
powershell -NoProfile -ExecutionPolicy Bypass -File new/install.ps1 -Remove; Start-Sleep 3
Check 'taken away: nobody runs' (-not (Get-Process loomwm -ErrorAction SilentlyContinue)) (Alive)
Check 'nor is anything left' (-not ((Test-Path $dir) -or (Test-Path "$env:APPDATA\loomwm") -or (Test-Path "$env:LOCALAPPDATA\loomwm"))) "$(Test-Path $dir) $(Test-Path "$env:APPDATA\loomwm") $(Test-Path "$env:LOCALAPPDATA\loomwm")"
Check 'nor in the path, nor in what starts with Windows' (-not ([Environment]::GetEnvironmentVariable('Path', 'User') -match 'loomwm') -and -not (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run').loomwm)
$seen = @('P1', 'P2', 'P3', 'P4' | ForEach-Object { $r = New-Object int[] 4; [void][Cert]::GetWindowRect([Cert]::FindWindowW([NullString]::Value, $_), $r); "$($r[0]),$($r[1])" })
Check 'the windows are on the screen' (@($seen | Where-Object { $x, $y = $_ -split ','; [int]$x -ge -20 -and [int]$x -lt 1920 -and [int]$y -ge -20 -and [int]$y -lt 1080 }).Count -eq 4) ($seen -join ' | ')
Check 'and the whole screen is theirs again' ((Work) -eq $before) "$before -> $(Work)"
Shot 'gone'; Stop-Process $forms
"$good good, $bad bad"
