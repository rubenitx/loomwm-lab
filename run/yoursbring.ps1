# Yours with a shortcut and the page of workspaces (next.md, N2), as a person would use them. Needs the probe
# build and lib.ps1 beside it as certify-lib.ps1.
param()
. ./certify-lib.ps1
$script:bad = 0; $script:good = 0
function Check([string]$What, [bool]$Ok, $Seen = '') { if ($Ok) { $script:good++; "ok    $What" } else { $script:bad++; "FAIL  $What   [$Seen]" } }
try { Set-DisplayResolution -Width 1920 -Height 1080 -Force | Out-Null } catch { "resolution: $_" }
Start-Sleep -Seconds 2
New-Item -Force 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' | Out-Null; Set-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' HideFirstRunExperience 1
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
$lnk = "$env:TEMP\nota.lnk"
$w = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk); $w.TargetPath = "$env:SystemRoot\System32\notepad.exe"; $w.Save()
$q = $lnk.Replace('\', '\\')
Start-Loom @"
[look]
appearance = "dark"

[[open]]
keys = "mod+shift+n"
what = "notepad.exe"
name = "Notepad"

[[open]]
keys = "mod+shift+w"
what = "mspaint.exe"
name = "Paint"

[[open]]
keys = "mod+shift+g"
what = "shell:AppsFolder\\MSEdge"
name = "Edge"

[[open]]
keys = "mod+shift+x"
what = "C:\\Windows\\Web"
name = "Web folder"

[[open]]
keys = "mod+shift+k"
what = "$q"
name = "Note by its link"
"@
Start-Sleep -Seconds 3
function File-Now { "$(Get-Content $Toml -Raw)" }
function Go([int]$vk, [int]$wait = 2500) { Chord @(0x12, 0x10) $vk; Start-Sleep -Milliseconds $wait }
function Seats { @((State).seats) }
function Of([string]$re) { @(Seats | Where-Object Title -match $re) }
function Focused { Seats | Where-Object Focus | Select-Object -First 1 }
function Fg { [Cert]::GetForegroundWindow() }
function Press-Like([string]$re, [int]$wait = 800) {
  $p = (State).press | Where-Object { $_.Tap -match $re } | Select-Object -First 1
  if (-not $p) { "  (nothing to press like $re)" | Out-Host; return $false }
  Click $p.X $p.Y; Start-Sleep -Milliseconds $wait; $true
}
function Keys-To([string]$re, [int]$press = 0x0D) {
  $t = (State).tab | Where-Object { $_.Tap -match $re } | Select-Object -First 1
  if (-not $t) { "  (no tab stop like $re)" | Out-Host; return $false }
  $n = @((State).tab).Count
  foreach ($i in 1..($n + 2)) {
    $h = (State).hand
    if ($h -match "^hand Option\.Some \{ \w+: $($t.I) \}") { Tap $press; Start-Sleep -Milliseconds 700; return $true }
    Tap 0x09 12; Start-Sleep -Milliseconds 60
  }
  $false
}
function Type-It([string]$t) { [System.Windows.Forms.SendKeys]::SendWait($t); Start-Sleep -Milliseconds 900 }

"--- open them"
Get-Process notepad, mspaint, msedge, explorer -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'explorer' } | Stop-Process -Force
Start-Sleep -Seconds 3; Loom workspace-1 1200
Add-Content $Toml @"

[[workspace]]
number = 4
name = "Tools"
icon = "pencil"

[[rule]]
app = "notepad.exe"
space = 4
open = "$($env:SystemRoot.Replace('\','\\'))\\System32\\notepad.exe"

[[rule]]
app = "mspaint.exe"
space = 4

[[rule]]
app = "msedge.exe"
space = 4
open = "shell:AppsFolder\\MSEdge"
"@
Start-Sleep -Seconds 2
Loom settings 1200; [void](Press-Like 'Show \{ 0: Page\.Spaces' 1200); [void](Press-Like 'Choose \{ 0: 4 '); Shot '18-closed'
[void](Press-Like 'OpenThem \{ 0: 4 ' 200)
$seen = @()
foreach ($i in 1..60) { $s = State; $f = $s.seats | Where-Object Focus | Select-Object -First 1; if ($f) { $seen += "w$($f.Space)" }; if (@($s.seats | Where-Object Space -eq 4).Count -ge 3 -and $f.Space -eq 4) { break }; Start-Sleep -Milliseconds 300 }
Start-Sleep -Seconds 2; Shot '19-brought'
Get-Process notepad -ErrorAction SilentlyContinue | ForEach-Object { $h = $_.MainWindowHandle; $r = [int[]]::new(4); [void][Cert]::GetWindowRect($h, $r); "  notepad $($_.Id) h=$h '$([Cert]::Title($h))' visible=$([Cert]::IsWindowVisible($h)) iconic=$([Cert]::IsIconic($h)) rect=$($r -join ',')" }
(State).lines | Where-Object { $_ -match 'notepad|Notepad|^known|^monitor' } | ForEach-Object { "  $_" }
$there = @(Seats | Where-Object Space -eq 4)
Check 'all of workspace 4 opens there' ($there.Count -ge 3) "$((Seats | ForEach-Object { "w$($_.Space):$($_.Title)" }) -join ' | ')"
Check 'and you end there' ((Focused).Space -eq 4 -and (Focused).Shown) "$((Focused).Title) w$((Focused).Space)"
"  focus seen meanwhile: $((($seen | Get-Unique) -join ' '))"
Loom quit 2000
Get-Content $Out\err-*.txt | Where-Object { $_ -match "DBG|command" } | Select-Object -Last 80
