# What the review found in the program (next.md, Q4 A): programs being opened and the keyboard, adding
# something and changing page, a slider let go unheard, an icon in hand when the screen changes and a timer
# that ends behind the settings. Needs the probe build and lib.ps1 beside it as certify-lib.ps1.
param()
. ./certify-lib.ps1
$script:bad = 0; $script:good = 0
function Check([string]$What, [bool]$Ok, $Seen = '') { if ($Ok) { $script:good++; "ok    $What" } else { $script:bad++; "FAIL  $What   [$Seen]" } }
function File-Now { "$(Get-Content $Toml -Raw)" }
function Press-Like([string]$re, [int]$wait = 900) {
  $p = (State).press | Where-Object { $_.Tap -match $re } | Select-Object -First 1
  if (-not $p) { "  (nothing to press like $re)" | Out-Host; return $false }
  Click $p.X $p.Y; Start-Sleep -Milliseconds $wait; $true
}
function Type-It([string]$t) { [System.Windows.Forms.SendKeys]::SendWait($t); Start-Sleep -Milliseconds 900 }
try { Set-DisplayResolution -Width 1920 -Height 1080 -Force | Out-Null } catch { "resolution: $_" }
Start-Sleep -Seconds 2
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
Remove-Item "$env:LOCALAPPDATA\loomwm\timer.txt" -ErrorAction SilentlyContinue
$forms = Forms 'C1'
$sys = "$env:SystemRoot\System32".Replace('\', '\\')
Start-Loom @"
[look]
appearance = "dark"

[[workspace]]
number = 4
name = "Tools"

[[rule]]
app = "notepad.exe"
space = 4
open = "$sys\\notepad.exe"

[[rule]]
app = "ghost.exe"
space = 4
open = "$sys\\rundll32.exe"
"@
Start-Sleep -Seconds 2

"--- A1: programs being opened"
$mine = [Cert]::FindWindowW([NullString]::Value, 'C1'); [void][Cert]::SetForegroundWindow($mine); Start-Sleep -Seconds 1
Loom search 900; Type-It 'open what'; Tap 0x0D; Start-Sleep -Seconds 4
Check 'what comes by itself does not take the keyboard' ((Front) -eq 'C1') (Front)
Chord @(0x12) 0x09; Start-Sleep -Milliseconds 1800; Shot 'a1-alt-tab'
Check 'Alt Tab to it is you, and it keeps the keyboard' ((Front) -match 'Notepad') (Front)
Start-Sleep -Seconds 10; Loom workspace-1 1200

"--- A2: another page ends what was being added"
Loom settings 1500; [void](Press-Like 'Show \{ 0: Page\.Shortcuts'); [void](Press-Like 'Yours\.Add' 1500); Shot 'a2-adding'
[void](Press-Like 'Show \{ 0: Page\.General'); $before = File-Now; Tap 0x0D; Start-Sleep -Milliseconds 900; Shot 'a2-general'
Check 'Enter on another page writes nothing' ((File-Now) -eq $before -and (File-Now) -notmatch '\[\[open\]\]') (File-Now)

"--- A3: a slider whose button came up unheard"
[void](Press-Like 'Show \{ 0: Page\.Strip')
$s = (State).press | Where-Object Tap -match 'Slide \{.*Gap' | Select-Object -First 1
Move-To $s.X $s.Y; Start-Sleep -Milliseconds 200; Button 2; Start-Sleep -Milliseconds 400
Tap 0x1B; Start-Sleep -Milliseconds 900
Move-To 300 900; [void][Cert]::SetForegroundWindow($mine); Start-Sleep -Milliseconds 300; Button 4; Start-Sleep -Milliseconds 600
$gap = [regex]::Match((File-Now), '(?m)^\s*gap = \d+').Value
Loom settings 1500; [void](Press-Like 'Show \{ 0: Page\.Strip')
$s = (State).press | Where-Object Tap -match 'Slide \{.*Gap' | Select-Object -First 1
Move-To ($s.X - 60) $s.Y; Move-To ($s.X + 60) $s.Y; Start-Sleep -Milliseconds 900; Shot 'a3-slider'
Check 'with no button down the slider stays' ([regex]::Match((File-Now), '(?m)^\s*gap = \d+').Value -eq $gap) "$gap / $([regex]::Match((File-Now), '(?m)^\s*gap = \d+').Value)"
Tap 0x1B; Start-Sleep -Milliseconds 900

"--- A5: the screen changes with an icon in hand"
$icon = (State).press | Where-Object Tap -match 'Window \{ 0: ' | Select-Object -First 1
Move-To $icon.X $icon.Y; Start-Sleep -Milliseconds 200; Button 2
foreach ($i in 1..8) { Move-To ($icon.X + 10 * $i) ($icon.Y + 3 * $i); Start-Sleep -Milliseconds 40 }
Start-Sleep -Milliseconds 500; Shot 'a5-in-hand'
Set-DisplayResolution -Width 1600 -Height 900 -Force | Out-Null; Start-Sleep -Seconds 5
Button 4; Move-To 800 700; Start-Sleep -Seconds 2; Shot 'a5-after'
Set-DisplayResolution -Width 1024 -Height 768 -Force | Out-Null; Start-Sleep -Seconds 5

"--- A6: a timer that ends with the settings open and no room"
Loom search 900; Type-It 'timer 1 pasta'; Tap 0x0D; Start-Sleep -Milliseconds 900
Loom settings 1500; Start-Sleep -Seconds 100; Shot 'a6-open'
Tap 0x1B; Start-Sleep -Milliseconds 1500; Shot 'a6-folded'
Check 'the notice is there when the panel folds, long after it ended' ([bool]((State).press | Where-Object Tap -match 'Silence')) ''
Start-Sleep -Seconds 35
Check 'and goes 30 s after it was seen' (-not ((State).press | Where-Object Tap -match 'Silence')) ''

"--- A7 and A10: the words of the pages"
Loom settings 1500; [void](Press-Like 'Show \{ 0: Page\.Spaces'); [void](Press-Like 'Choose \{ 0: 4 '); Shot 'a7-spaces'
foreach ($p in 'Strip', 'Shortcuts', 'About') { [void](Press-Like "Show \{ 0: Page\.$p "); Shot "a10-$p" }
Tap 0x1B; Start-Sleep -Milliseconds 900
Loom quit 2000
Stop-Process $forms -ErrorAction SilentlyContinue
Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force
Get-Content $Out\err-*.txt -ErrorAction SilentlyContinue | Where-Object { $_ -match 'trap|panic|fail' } | Select-Object -First 10
"good $script:good bad $script:bad"
exit $script:bad
