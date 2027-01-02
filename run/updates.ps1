# N1 updates: loomwm 0.4.0 (probe build) installed in a folder of its own, against a small server of releases on
# localhost that serves a good one (0.4.1), one with a wrong sum, one that is not newer, one that does not start and
# silence; About by mouse; and at the end a build that calls itself 0.2.9 against the real GitHub.
# Needs new-loomwm.exe, new-loomc.exe (0.4.1), dies-loomwm.exe (0.4.1, and ends four seconds after starting) and
# old-loomwm.exe, old-loomc.exe (0.2.9) beside it.
. ./certify-lib.ps1
$script:bad = 0; $script:good = 0
function Check([string]$What, [bool]$Ok, $Seen = '') { if ($Ok) { $script:good++; "ok    $What" } else { $script:bad++; "FAIL  $What   [$Seen]" } }
$source = (Get-Location).Path
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()

# ---------------------------------------------------------------- the releases
$rel = "$env:TEMP\rel"; New-Item -ItemType Directory -Force $rel | Out-Null
function Make-Release($name, $wm, $loomc, $badSum) {
  $d = "$rel\$name"; New-Item -ItemType Directory -Force "$d\in" | Out-Null
  Copy-Item $wm "$d\in\loomwm.exe"; Copy-Item $loomc "$d\in\loomc.exe"; Set-Content "$d\in\LICENSE-MIT" 'x'
  Compress-Archive "$d\in\*" "$d\loomwm-windows-x64.zip" -Force
  $sum = (Get-FileHash "$d\loomwm-windows-x64.zip" -Algorithm SHA256).Hash.ToLower()
  if ($badSum) { $sum = '0' * 64 }
  Set-Content "$d\SHA256SUMS.txt" "$sum  loomwm-windows-x64.zip"
}
Make-Release 'good' "$source\new-loomwm.exe" "$source\new-loomc.exe" $false
Make-Release 'wrong' "$source\new-loomwm.exe" "$source\new-loomc.exe" $true
# Its loomc says the version expected; its loomwm ends at once with an error.
Make-Release 'broken' "$source\new-loomc.exe" "$source\new-loomc.exe" $false
Make-Release 'dies' "$source\dies-loomwm.exe" "$source\new-loomc.exe" $false
Set-Content "$rel\mode.txt" 'silent'
Set-Content "$rel\server.ps1" @'
param($rel)
$l = New-Object System.Net.HttpListener; $l.Prefixes.Add('http://localhost:8765/'); $l.Start()
$held = @()
while ($true) {
  $c = $l.GetContext(); $mode = (Get-Content "$rel\mode.txt").Trim(); $path = $c.Request.Url.AbsolutePath
  Add-Content "$rel\server.log" "$mode $path agent=$($c.Request.UserAgent) if=$($c.Request.Headers['If-None-Match'])"
  if ($mode -eq 'silent') { $held += $c; continue }
  $r = $c.Response; $bytes = $null
  if ($path -eq '/latest') {
    $v = if ($mode -eq 'same') { 'v0.4.0' } else { 'v0.4.1' }
    $tag = "`"mode-$mode`""
    $r.Headers.Add('ETag', $tag)
    if ($c.Request.Headers['If-None-Match'] -eq $tag) { $r.StatusCode = 304 }
    else {
      $base = "http://localhost:8765/$mode"
      $body = "Calmer.`n`n**New**`n- The search answers **sums**, units and timers.`n- Undo and redo whatever you do to your windows.`n- Islands of glass."
      $assets = @(@{ name = 'loomwm-windows-x64.zip'; browser_download_url = "$base/loomwm-windows-x64.zip" }, @{ name = 'SHA256SUMS.txt'; browser_download_url = "$base/SHA256SUMS.txt" }); if ($mode -eq 'bare') { $assets = @($assets[0]) }
      $json = @{ tag_name = $v; body = $body; assets = $assets } | ConvertTo-Json -Depth 5
      $bytes = [Text.Encoding]::UTF8.GetBytes($json)
    }
  } else {
    $f = "$rel\" + $path.TrimStart('/').Replace('/', '\')
    if (Test-Path $f) { $bytes = [IO.File]::ReadAllBytes($f) } else { $r.StatusCode = 404 }
  }
  if ($bytes) { $r.ContentLength64 = $bytes.Length; $r.OutputStream.Write($bytes, 0, $bytes.Length) }
  $r.Close()
}
'@
$server = Start-Process powershell -ArgumentList '-NoProfile', '-File', "$rel\server.ps1", '-rel', $rel -PassThru -WindowStyle Hidden
function Serve($mode) { Set-Content "$rel\mode.txt" $mode }

# ---------------------------------------------------------------- the installed one
$dir = "$env:LOCALAPPDATA\Programs\loomwm"; $data = "$env:LOCALAPPDATA\loomwm"
New-Item -ItemType Directory -Force $dir | Out-Null; Copy-Item "$source\loomwm.exe", "$source\loomc.exe" $dir
$first = (Get-FileHash "$dir\loomwm.exe").Hash
$Bin = $dir
$env:LOOMWM_RELEASES = 'http://localhost:8765/latest'
# A timer left running, which has to outlive the update.
New-Item -ItemType Directory -Force $data | Out-Null
Set-Content "$data\timer.txt" "$([long]([DateTime]::UtcNow.ToFileTimeUtc() / 10000) + 3000000) 3600000 0 update" -Encoding ASCII
$timer = "$(Get-Content "$data\timer.txt" -Raw)".Trim()
$forms = Forms 'W1,W2,W3'
Start-Loom '[look]'
Loom focus-first; Loom move-right; Loom width-next 1500
function Places { ((State).seats | Sort-Object X | ForEach-Object { "$($_.Title)@$($_.X),$($_.W)" }) -join ' ' }
$places = Places; "windows: $places"
function Press-Tap($tap, [int]$ms = 900) { $p = (State).press | Where-Object { $_.Tap -eq $tap } | Select-Object -First 1; if (-not $p) { "  (nothing answers $tap)" | Out-Host; return $false }; Click $p.X $p.Y; Start-Sleep -Milliseconds $ms; $true }
function About { if ((Open-Now) -notmatch '^settings Page.About') { Loom about 1500 } }
function Close-All { foreach ($i in 1..3) { if ((Open-Now) -notmatch '^nothing') { Tap 0x1B; Start-Sleep -Milliseconds 700 } } }
function Kept { if (Test-Path "$data\update.txt") { Get-Content "$data\update.txt" -Raw } else { '' } }
function Same-Exe { (Get-FileHash "$dir\loomwm.exe").Hash -eq $first }

About; Shot 'about-never'
foreach ($p in @(@('Browse.*rubenitx/loomwm[^/]*$', 'star'), @('Browse.*sponsors', 'heart'), @('^Tap\.Report$', 'flag'))) {
  $at = (State).press | Where-Object { $_.Tap -match $p[0] -and $_.W -gt 150 } | Select-Object -First 1
  if ($at) { Move-To $at.X $at.Y; Start-Sleep -Milliseconds 100; Shot "hover-$($p[1])-moving"; Start-Sleep -Milliseconds 900; Shot "hover-$($p[1])" } else { "FAIL  no card $($p[1]): $((State).press.Tap -join '; ')" }
}
Move-To 5 900
# Silence.
Check 'Look now is there' (Press-Tap 'Tap.LookNow' 1200)
Shot 'about-looking'; Start-Sleep 17; Shot 'about-silent'
Check 'after silence nothing is kept and the exe is the same' ((Kept) -notmatch 'version' -and (Same-Exe)) (Kept)
Check 'loomwm answers during and after silence' ((Open-Now) -match 'About') (Open-Now)
# Not newer.
Serve 'same'; [void](Press-Tap 'Tap.LookNow' 2500); Shot 'about-uptodate'
Check 'not newer: up to date, no update button' ((Kept) -match 'version 0\.4\.0' -and -not ((State).press | Where-Object Tap -eq 'Tap.Upgrade')) (Kept)
[void](Press-Tap 'Tap.LookNow' 2000)
Check 'the second question carries the ETag' ([bool]((Get-Content "$rel\server.log") -match 'same /latest .*if="mode-same"')) ((Get-Content "$rel\server.log") -join ' | ')
Check 'with our own User-Agent' ([bool]((Get-Content "$rel\server.log") -match 'agent=loomwm/0\.4\.0')) ''
# Newer, but its files are not all there yet.
Serve 'bare'; [void](Press-Tap 'Tap.LookNow' 2500)
Check 'without all its files it is not offered' (-not ((State).press | Where-Object Tap -eq 'Tap.Upgrade')) (Kept)
# A wrong sum.
Serve 'wrong'; [void](Press-Tap 'Tap.LookNow' 2500); Shot 'about-newer'
Check 'newer is kept' ((Kept) -match 'version 0\.4\.1') (Kept)
Move-To 5 900; Close-All; Start-Sleep 1; Shot 'island-light'
Loom settings 1500; Shot 'tab-light'; Close-All
About; [void](Press-Tap 'Tap.Upgrade' 4000); Shot 'about-badsum'
Check 'wrong sum: the exe is the same, no .old, still running' ((Same-Exe) -and -not (Test-Path "$dir\loomwm.exe.old") -and @(Running).Count -eq 1) "$(Get-ChildItem $dir)"
Check 'wrong sum: windows where they were' ((Places) -eq $places) (Places)
# One that does not start.
Serve 'broken'; [void](Press-Tap 'Tap.LookNow' 2500); $was = (Running).ProcessId
[void](Press-Tap 'Tap.Upgrade' 100); Shot 'about-progress'; Start-Sleep 22
$now = @(Running)
Check 'one that does not start: the old one is back and running' ($now.Count -eq 1 -and $now[0].ProcessId -ne $was -and (Same-Exe) -and (Loomc --version) -match '0\.4\.0') "$($now.CommandLine) $(Loomc --version)"
Check 'one that does not start: windows where they were' ((Places) -eq $places) (Places)
About; Shot 'about-didnotstart'; Close-All
Check 'the folder and the .bad go' (-not (Test-Path "$dir\loomwm.exe.bad") -and -not (Test-Path "$data\update\loomwm.exe")) "$(Get-ChildItem $dir)"
# W2: one that runs 4 s and then dies: the old one comes back and says so.
Serve 'dies'; About; [void](Press-Tap 'Tap.LookNow' 2500); $was = (Running).ProcessId
[void](Press-Tap 'Tap.Upgrade' 100)
$seenNew = $false; foreach ($i in 1..40) { Start-Sleep -Milliseconds 250; if (@(Running).CommandLine -match '--updated') { $seenNew = $true; break } }
Check 'dies after 4 s: the new one did run' $seenNew "$(@(Running).CommandLine)"
Start-Sleep 7; Shot 'dies-island'; $now = @(Running)
Check 'dies after 4 s: the old one is back' ($now.Count -eq 1 -and $now[0].ProcessId -ne $was -and (Same-Exe)) "$($now.CommandLine) $(Loomc --version)"
Check 'dies after 4 s: what it read is answered for' ((Kept) -notmatch 'installed') (Kept)
About; Shot 'about-dies'; Close-All
# It is still said after looking again, and the good one goes in though somebody has ended the guardian.
Serve 'good'; Get-CimInstance Win32_Process -Filter "Name='loomwm.exe'" | Where-Object { $_.CommandLine -match '--guardian' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }; Start-Sleep 1
Serve 'good'; About; [void](Press-Tap 'Tap.LookNow' 2500); $was = (Running).ProcessId
[void](Press-Tap 'Tap.Upgrade' 100)
foreach ($i in 1..12) { Start-Sleep -Milliseconds 500; Shot "updating-$i" }
$now = @(Running)
Check 'updated: 0.4.1 runs from its place' ($now.Count -eq 1 -and (Loomc --version) -match '0\.4\.1' -and $now[0].CommandLine -match '--updated') "$($now.CommandLine) $(Loomc --version)"
Check 'updated: windows where they were' ((Places) -eq $places) (Places)
Check 'updated: the timer goes on' ("$(Get-Content "$data\timer.txt" -Raw)".Trim() -eq $timer) "$(Get-Content "$data\timer.txt" -Raw)"
Check 'updated: the old ones are kept until the next start' ((Test-Path "$dir\loomwm.exe.old") -and (Test-Path "$dir\loomc.exe.old")) "$(Get-ChildItem $dir)"
Start-Sleep 9
Check 'still there after ten seconds, and said once' (@(Running).Count -eq 1 -and (Kept) -notmatch 'installed') (Kept)
Shot 'island-later'
About; Shot 'about-updated'; Close-All
Loom quit 2500; Start-Loom $null
Check 'at the next start the .old ones and the folder are gone' (-not (Test-Path "$dir\loomwm.exe.old") -and -not (Test-Path "$dir\loomc.exe.old") -and -not (Test-Path "$data\update")) "$(Get-ChildItem $dir) $(Get-ChildItem $data)"
Loom quit 2500

# ---------------------------------------------------------------- open and close 200 times, and rest
Remove-Item "$data\update.txt" -ErrorAction SilentlyContinue
Copy-Item "$source\loomwm.exe", "$source\loomc.exe" $dir -Force
Start-Loom $null
function Private { (Get-Process -Id (Running).ProcessId).PrivateMemorySize64 / 1MB }
foreach ($i in 1..20) { Loom about 250; Tap 0x1B; Start-Sleep -Milliseconds 150 }; Start-Sleep 2; $m0 = Private
foreach ($i in 1..200) { Loom about 250; Tap 0x1B; Start-Sleep -Milliseconds 150 }; Start-Sleep 3; $m1 = Private
Check '200 openings of About keep the memory' (($m1 - $m0) -lt 8) ("{0:0.0} -> {1:0.0} MB" -f $m0, $m1)
About; Start-Sleep 3; $c0 = (Get-Process -Id (Running).ProcessId).TotalProcessorTime.TotalMilliseconds; Start-Sleep 10; $c1 = (Get-Process -Id (Running).ProcessId).TotalProcessorTime.TotalMilliseconds
"About open and breathing: $($c1 - $c0) ms of processor in 10 s"
Close-All
# ---------------------------------------------------------------- the other pages and small screens
Loom settings 900; [void](Press-Tap 'Tap.Show { 0: Page.General }' 1200); Shot 'general'; Close-All
Set-DisplayResolution -Width 1280 -Height 720 -Force 2>&1 | Out-Null; Start-Sleep 3; About; Shot 'about-720'; Close-All
Set-DisplayResolution -Width 800 -Height 600 -Force 2>&1 | Out-Null; Start-Sleep 3; About; Shot 'about-600'; Loom settings 900; [void](Press-Tap 'Tap.Show { 0: Page.General }' 1200); Shot 'general-600'; Close-All
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null; Start-Sleep 3
Set-Content $Toml "[look]`nappearance = `"light`""; Start-Sleep 2; About; [void](Press-Tap 'Tap.LookNow' 2500); Shot 'about-porcelain'; Close-All
Set-Content $Toml "[look]`nappearance = `"dark`""; Start-Sleep 2; About; [void](Press-Tap 'Tap.LookNow' 2500); Shot 'about-obsidian'
$at = (State).press | Where-Object { $_.Tap -match 'sponsors' } | Select-Object -First 1; if ($at) { Move-To $at.X $at.Y; Start-Sleep -Milliseconds 800; Shot 'about-obsidian-hover' }; Move-To 5 900; Close-All
Loom quit 2500

# ---------------------------------------------------------------- the real GitHub, from 0.2.9
$env:LOOMWM_RELEASES = $null
Remove-Item "$data\update.txt" -ErrorAction SilentlyContinue
Copy-Item "$source\old-loomwm.exe" "$dir\loomwm.exe" -Force; Copy-Item "$source\old-loomc.exe" "$dir\loomc.exe" -Force
Start-Loom '[look]'
Check 'the 0.2.9 says so' ((Loomc --version) -match '0\.2\.9') (Loomc --version)
$places = Places
About; [void](Press-Tap 'Tap.LookNow' 6000); Shot 'real-newer'
Check 'GitHub says 0.3.0' ((Kept) -match 'version 0\.3\.0') (Kept)
[void](Press-Tap 'Tap.Upgrade' 100); Start-Sleep 30
$now = @(Running)
Check 'it ends as the published 0.3.0' ($now.Count -eq 1 -and (Loomc --version) -match '0\.3\.0' -and (Test-Path "$dir\loomwm.exe.old")) "$($now.CommandLine) $(Loomc --version)"
Check 'with the windows where they were' ((Places) -eq $places) "$places / $(Places)"
Shot 'real-after'
Loom quit 2500
Get-Content "$data\log.txt" -ErrorAction SilentlyContinue | Select-Object -Last 20
Get-ChildItem "$Out\err-*.txt" | ForEach-Object { Get-Content $_ } | Select-String 'panic|trap|failed' | Select-Object -First 10
Stop-Process $forms, $server -ErrorAction SilentlyContinue
"passed $script:good, failed $script:bad"
exit $script:bad
