# What keeps the main loop when the desktop is shown and left (Win+D, then Tab, Alt Tab and commands), with
# windows that are slow and hung, and when a monitor goes and comes (-Part monitors). Timed build.
param([string]$Part = 'desktop', [int]$Rounds = 12)
if ($Part -eq 'monitors') { . ./lib.ps1 }
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
if ($Part -eq 'monitors') { Add-Monitors '1920x1080' | Out-Null }
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = @((Forms 'A1,A2,A3'), (Forms 'B1' 150), (Forms 'H1'), (Forms 'H2'))
Start-Loom '[look]'; Start-Sleep 5
function Say([string]$what) { [Cert]::Stop(); [Cert]::Report($what); [Cert]::Worst(3); [Cert]::Forget() }
function Step([string]$what, [scriptblock]$do) { Add-Content "$Out\acts.txt" $what; [Cert]::Doing = $what; & $do; Start-Sleep -Milliseconds 700 }
[Cert]::Start()
if ($Part -eq 'desktop') {
  foreach ($i in 1..$Rounds) {
    $hang = $i -gt $Rounds / 3
    if ($hang) { foreach ($p in $forms[2], $forms[3]) { [void][Cert]::NtSuspendProcess($p.Handle) } }
    Step "$i win d" { Chord @(0x5B) 0x44 }
    Step "$i tab" { Tap 0x09 }
    Step "$i alt tab" { Down 0x12; Tap 0x09 60; Up 0x12 }
    Step "$i focus-right" { Loomc focus-right }
    Step "$i win d again" { Chord @(0x5B) 0x44; Start-Sleep -Milliseconds 60; Tap 0x09 }
    Step "$i workspace" { Loomc workspace-2; Loomc workspace-1 }
    Step "$i win d, command" { Chord @(0x5B) 0x44; Loomc move-right }
    Step "$i alt tab tab" { Down 0x12; Tap 0x09 30; Tap 0x09 30; Up 0x12 }
    if ($hang) { foreach ($p in $forms[2], $forms[3]) { [void][Cert]::NtResumeProcess($p.Handle) } }
    Step "$i rest" { Start-Sleep 1 }
  }
  Say 'show the desktop'
} else {
  foreach ($i in 1..$Rounds) {
    Step "$i unplug" { DisplaySwitch.exe /internal; Start-Sleep 5 }; Say 'unplug'; [Cert]::Start()
    Step "$i plug" { DisplaySwitch.exe /extend; Start-Sleep 5 }; Say 'plug'; [Cert]::Start()
  }
  [Cert]::Stop()
}
Loom quit 2000
$forms | Stop-Process -Force
Get-Content "$Out\err-*.txt" | Where-Object { $_ -match 'SLOW|PART|trap|panic' } | Group-Object { $_ -replace '\d+ ms', '' -replace ' \|.*$', '' } | Sort-Object Count -Descending | Select-Object -First 30 | ForEach-Object { "$($_.Count) x $($_.Name) :: $(($_.Group | ForEach-Object { if ($_ -match '(\d+) ms') { [int]$Matches[1] } } | Sort-Object) -join ' ')" }
