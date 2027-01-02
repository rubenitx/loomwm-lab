# N5: glass, the size of the islands, hiding them, the clock and the processor, and their page.
# Parts: main (one monitor: sizes, clock, hiding, glass, memory), page (their page by hand, then 125, 150,
# 200 % and 720p), screens (two monitors more, each at its own scale; needs lib.ps1 of the lab as lib-lab.ps1).
param([string]$Part = 'main')
if ($Part -eq 'screens') { . ./lib-lab.ps1; Add-Monitors '1920x1080', '2560x1440' | Out-Null }
. ./certify-lib.ps1
function Work { "$((State).lines | Where-Object { $_ -match '^monitor ' } | ForEach-Object { $_ -replace '^monitor ', '' })" }
function Put([string]$Text, [int]$ms = 1800) { Set-Content $Toml $Text; Start-Sleep -Milliseconds $ms }
function Top([string]$Name) {
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $i = New-Object System.Drawing.Bitmap $b.Width, 110
  $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen(0, 0, 0, 0, $i.Size); $i.Save("$Out\$Name.png"); $g.Dispose(); $i.Dispose()
}
function Bars([string]$Name) {
  foreach ($m in [System.Windows.Forms.Screen]::AllScreens) {
    $b = $m.Bounds; $i = New-Object System.Drawing.Bitmap $b.Width, $b.Height; $g = [System.Drawing.Graphics]::FromImage($i)
    $g.CopyFromScreen($b.X, $b.Y, 0, 0, $i.Size); $i.Save("$Out\$Name-$($m.DeviceName -replace '\W','').png"); $g.Dispose(); $i.Dispose()
  }
}
function Mem { $p = Get-Process -Id (Running)[0].ProcessId; "{0:0.0} MB working, {1:0.0} MB private, {2} handles" -f ($p.WorkingSet64/1MB), ($p.PrivateMemorySize64/1MB), $p.HandleCount }
function Cpu([int]$secs = 10) { $id = (Running)[0].ProcessId; $a = (Get-Process -Id $id).TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds $secs; "{0:0} ms of processor in {1} s" -f ((Get-Process -Id $id).TotalProcessorTime.TotalMilliseconds - $a), $secs }
function Find-Press([string]$Tap) { (State).press | Where-Object { $_.Tap -eq $Tap } | Select-Object -First 1 }
# Clicks what answers `Tap`, scrolling the list to it if it has to.
function By-Mouse([string]$Tap) {
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $cx = [int]($b.Width / 2); $cy = [int]($b.Height * 0.58)
  $p = Find-Press $Tap
  if (-not $p) {
    Move-To $cx $cy; foreach ($i in 1..20) { Wheel 120 }; Start-Sleep -Milliseconds 500
    foreach ($i in 1..30) { $p = Find-Press $Tap; if ($p) { break }; Move-To $cx $cy; Wheel -120; Start-Sleep -Milliseconds 200 }
    if ($p) { Start-Sleep -Milliseconds 500; $p = Find-Press $Tap }
  }
  if (-not $p) { return $false }
  Click $p.X $p.Y; Start-Sleep -Milliseconds 900; $true
}
# Walks with Tab to what answers `Tap` and presses it with Enter.
function By-Keys([string]$Tap) {
  $s = State
  $t = $s.tab | Where-Object { $_.Tap -eq $Tap } | Select-Object -First 1
  if (-not $t) { return $false }
  foreach ($i in 0..$t.I) { Tap 0x09 20 }
  Start-Sleep -Milliseconds 400; Shot tabbed; Tap 0x0D; Start-Sleep -Milliseconds 900; (State).hand
}
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()

if ($Part -eq 'main') {
$forms = Forms 'C1,C2'
Start-Loom '[look]'
"--- as it comes"; Work; Top a-usual
"--- sizes"
Put "[island]`nsize = 1.2`n"; Work; Top b-large
Put "[island]`nsize = 1.6`n"; Work; Top b-huge
Put "[island]`nsize = 0.85`n"; Work; Top b-small
"--- clock and processor"
Put "[island]`nseconds = true`nprocessor = true`nhours = `"24`"`n" 4500; Top c-24; Start-Sleep -Seconds 3; Top c-24-later
Put "[island]`nseconds = false`nprocessor = true`nhours = `"12`"`n" 2500; Top c-12
Put "[island]`nseconds = true`nprocessor = true`n" 2500; Top c-auto
$busy = 1..4 | ForEach-Object { Start-Job { $e = (Get-Date).AddSeconds(8); while ((Get-Date) -lt $e) {} } }
Start-Sleep -Seconds 6; Top c-busy; $busy | Wait-Job | Remove-Job
"seconds and processor, at rest: $(Cpu 10)"
Put "[island]`n" 2500
"usual, at rest: $(Cpu 10)"
"--- hidden"
Put "[island]`nhide = true`n" 400; Top d-going; Start-Sleep -Seconds 4; Work; Top d-gone; Shot d-gone-all
Move-To 700 0; Start-Sleep -Milliseconds 900; Top d-pointed
Move-To 700 20; Start-Sleep -Milliseconds 700; Top d-still
Move-To 700 500; Start-Sleep -Milliseconds 1500; Top d-left
Down 0x12; Start-Sleep -Milliseconds 1500; Top d-held; Up 0x12; Start-Sleep -Milliseconds 1500; Top d-letgo
Loom workspace-2 500; Top d-workspace; Start-Sleep -Seconds 3; Top d-workspace-after
Loom workspace-1 3000
Loom search 900; Shot d-search-all; Tap 0x1B; Start-Sleep -Seconds 2; Top d-search-after
"hidden, at rest: $(Cpu 10)"
Put "[island]`nhide = true`nseconds = true`nprocessor = true`n" 4000
"hidden with seconds and processor, at rest: $(Cpu 10)"
Put "[island]`n" 2500; Work; Top d-back
"--- glass, which this machine cannot show"
Put "[look]`nmaterial = `"glass`"`n" 2000; Top e-glass
Put "[look]`nmaterial = `"glass`"`nappearance = `"light`"`n" 2000; Top e-glass-light
"--- memory: 200 changes of each"
Put "[look]`n" 2500; "before: $(Mem)"
foreach ($i in 1..200) {
  $a = $i % 2
  Set-Content $Toml "[look]`nmaterial = `"$(@('solid','glass')[$a])`"`n[island]`nsize = $(@('1.0','1.2')[$a])`nhide = $(@('false','true')[$a])`nseconds = $(@('false','true')[$a])`nprocessor = $(@('false','true')[$a])`nhours = `"$(@('auto','12')[$a])`"`n"
  Start-Sleep -Milliseconds 220
}
Put "[look]`n" 6000; "after: $(Mem)"; Work; Top g-after
foreach ($i in 1..200) { Set-Content $Toml "[island]`nsize = $(@('1.0','0.85')[$i % 2])`n"; Start-Sleep -Milliseconds 120 }
Put "[look]`n" 6000; "after 200 more: $(Mem)"; Work
}

function Round([string]$Name) {
  foreach ($size in '0.85', '1.0', '1.2') {
    Put "[island]`nsize = $size`nseconds = true`nprocessor = true`n" 2500; "$Name $size : $(Work)"; Bars "$Name-$size"
  }
  Loom settings 1200; "$Name islands page: $(By-Mouse 'Tap.Show { 0: Page.Island }')"; Start-Sleep -Seconds 1; Bars "$Name-page"; Tap 0x1B; Start-Sleep -Seconds 1
  Loom search 1200; Bars "$Name-search"; Tap 0x1B; Start-Sleep -Seconds 1
  Put "[island]`nsize = 1.2`nhide = true`n" 4500; "$Name hidden : $(Work)"; Bars "$Name-hidden"
  $p = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; Move-To ($p.X + 500) $p.Y; Start-Sleep -Milliseconds 900; Bars "$Name-called"; Move-To ($p.X + 500) ($p.Y + 500); Start-Sleep -Seconds 1
  Put "[island]`n" 2000
}

if ($Part -eq 'page' -or $Part -eq 'hand') {
$forms = Forms 'C1,C2'
Start-Loom '[look]'
Loom settings 900; "to the page: $(By-Mouse 'Tap.Show { 0: Page.Island }')"; Start-Sleep -Seconds 1; Shot f-page
Move-To 960 700; foreach ($i in 1..8) { Wheel -120 }; Start-Sleep -Milliseconds 700; Shot f-page-foot
foreach ($i in 1..12) { Wheel 120 }; Start-Sleep -Milliseconds 700
"large by mouse: $(By-Mouse 'Tap.Put { path: island.size, raw: 1.2 }')"; Shot f-page-large
"hide by mouse: $(By-Mouse 'Tap.Put { path: island.hide, raw: true }')"; Start-Sleep -Seconds 1; Shot f-page-hide
"glass by keys: $(By-Keys 'Tap.Put { path: look.material, raw: "glass" }')"; Shot f-page-glass
"porcelain: $(By-Mouse 'Tap.Put { path: look.appearance, raw: "light" }')"; Start-Sleep -Seconds 1; Shot f-page-light
"seconds: $(By-Mouse 'Tap.Put { path: island.seconds, raw: true }')"
"processor: $(By-Mouse 'Tap.Put { path: island.processor, raw: true }')"; Start-Sleep -Seconds 2; Shot f-page-clock
$busy = 1..3 | ForEach-Object { Start-Job { $e = (Get-Date).AddSeconds(15); while ((Get-Date) -lt $e) {} } }; Start-Sleep -Seconds 9; Top g-busy; $busy | Wait-Job | Remove-Job
Get-Content $Toml
Tap 0x1B; Start-Sleep -Seconds 2; Work; Shot f-closed
if ($Part -eq 'page') {
"--- scales"
. ./scale.ps1
foreach ($pc in 125, 150, 200) { [Dpi]::Scale('\\.\DISPLAY1', $pc); Start-Sleep -Seconds 3; Round "s$pc" }
Set-DisplayResolution -Width 1280 -Height 720 -Force 2>&1 | Out-Null; [Dpi]::Scale('\\.\DISPLAY1', 150); Start-Sleep -Seconds 3; Round 's720p150'
Put "[island]`nsize = 1.6`n" 2500; "720p150 1.6: $(Work)"; Loom settings 1200; [void](By-Mouse 'Tap.Show { 0: Page.Island }'); Start-Sleep -Seconds 1; Bars 's720p150-huge-page'; Tap 0x1B
}
}

if ($Part -eq 'ring') {
  Start-Loom "[island]`nprocessor = true`nseconds = true"
  Top r-idle
  $busy = 1..2 | ForEach-Object { Start-Job { $e = (Get-Date).AddSeconds(20); while ((Get-Date) -lt $e) {} } }
  Start-Sleep -Seconds 10; Top r-half; Start-Sleep -Seconds 3; Top r-half-later; $busy | Wait-Job | Remove-Job
}

if ($Part -eq 'screens') {
  . ./scale.ps1
  $n = 0; foreach ($m in [System.Windows.Forms.Screen]::AllScreens) { "$($m.DeviceName) $($m.Bounds)"; [Dpi]::Scale($m.DeviceName, @(100, 150, 125)[$n++]) }
  Start-Sleep -Seconds 3
  $forms = Forms 'C1,C2'
  Start-Loom '[look]'
  Round 'm3'
  foreach ($i in 1..60) { Set-Content $Toml "[island]`nsize = $(@('1.0','1.2')[$i % 2])`nhide = $(@('false','true')[$i % 2])`n"; Start-Sleep -Milliseconds 300 }
  Put "[island]`n" 4000; "after 60 changes on three: $(Work)"; Bars 'm3-after'; Mem
}

Get-ChildItem "$Out\err-*.txt" | ForEach-Object { Get-Content $_ | Select-String -Pattern 'panic|trap|error' | Select-Object -First 5 }
