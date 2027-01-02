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
Loom search 900; Type-It 'Microsoft Edge'; Tap 0x0D; Start-Sleep -Seconds 6
foreach ($round in 1..4) {
  Get-Process notepad, mspaint, msedge -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Seconds 3; Loom workspace-1 1200
  "--- round $round, left: $((Get-Process msedge -ErrorAction SilentlyContinue).Count) msedge"
  Loom search 900; Type-It 'open what'; Tap 0x0D
  Start-Sleep -Seconds 16
  "  w4: $(((State).seats | Where-Object Space -eq 4 | ForEach-Object Title) -join ' | ')"
  "  msedge processes: $((Get-Process msedge -ErrorAction SilentlyContinue).Count), windows: $(@(Get-Process msedge -ErrorAction SilentlyContinue | Where-Object MainWindowHandle -ne 0).Count)"
  Shot "round$round"
}
Loom quit 2000
