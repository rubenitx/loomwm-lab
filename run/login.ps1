# Signing in: the workspaces that want it get their programs, each in its place, and you go on with yours.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
$fail = 0; $good = 0
function Check([string]$what, [bool]$ok) { if ($ok) { $script:good++; "ok   $what" } else { $script:fail++; "FAIL $what"; Shot ("fail-" + ($what -replace '\W+', '-')) } }
function Where-Is($t) { @((State).seats | Where-Object { $_.Title -match $t } | ForEach-Object Space) -join ',' }
$text = @"
[look]
[[workspace]]
number = 2
name = "Notes"
open_at_login = true
[[workspace]]
number = 3
name = "Draw"
open_at_login = true
[[workspace]]
number = 4
name = "Map"
[[rule]]
app = "notepad.exe"
space = 2
open = 'C:\Windows\System32\notepad.exe'
[[rule]]
app = "mspaint.exe"
space = 3
[[rule]]
app = "charmap.exe"
space = 4
open = 'C:\Windows\System32\charmap.exe'
"@
# As after signing in: the shell has just started.
Stop-Process -Name explorer -Force; Start-Sleep 3; if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer; Start-Sleep 3 }
Start-Loom $text
$forms = Forms 'MINE'; Start-Sleep 1; [void][Cert]::SetForegroundWindow([Cert]::FindWindowW([NullString]::Value, 'MINE')); Start-Sleep 1
Check 'nothing at once: what starts by itself has its time' (-not (Get-Process notepad, mspaint -ErrorAction SilentlyContinue))
Start-Sleep 22; "notepad in [$(Where-Is 'Notepad')], paint in [$(Where-Is 'Paint')], in front '$(Front)'"
Check 'each in its workspace' ((Where-Is 'Notepad') -eq '2' -and ((Where-Is 'Paint') -eq '3' -or -not (Get-Command mspaint -ErrorAction SilentlyContinue)))
Check 'the one that does not want it stays closed' (-not (Get-Process charmap -ErrorAction SilentlyContinue))
Check 'you stay where you were, with the keyboard' ((Front) -eq 'MINE' -and (Where-Is 'MINE') -eq '1'); Shot after
Loom quit 2500
# Started again with everything open, nothing is opened twice.
$n = @(Get-Process notepad).Count; Start-Loom $text; Start-Sleep 18; Check 'nothing is opened twice' (@(Get-Process notepad).Count -eq $n); Loom quit 2500
# Long after signing in it is only a start.
Stop-Process -Name notepad, mspaint -Force -ErrorAction SilentlyContinue
"$good good, $fail bad"
