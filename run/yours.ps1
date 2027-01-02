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
"--- installed"
(New-Object -ComObject Shell.Application).NameSpace('shell:AppsFolder').Items() | ForEach-Object { "  $($_.Name) = $($_.Path)" }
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

"--- go to it or open it"
Go 0x4E 4000
Check 'Notepad opens' (@(Of 'Notepad').Count -eq 1 -and (Front) -match 'Notepad') "$(Front) / $(@(Of 'Notepad').Count)"
$a = Fg
Go 0x4E
Check 'pressed again in the only one: nothing new' (@(Of 'Notepad').Count -eq 1 -and (Fg) -eq $a) "$(@(Of 'Notepad').Count)"
Set-Content "$env:TEMP\second.txt" 'second'; Start-Process notepad "$env:TEMP\second.txt"; Start-Sleep -Seconds 3
$b = Fg
Go 0x4E; $x = Fg; Go 0x4E; $y = Fg
Check 'with two, round and round' ($x -eq $a -and $y -eq $b) "a=$a b=$b x=$x y=$y"
[void][Cert]::ShowWindow($b, 6); [void][Cert]::ShowWindow($a, 6); Start-Sleep -Seconds 1
Go 0x4E 3000
Check 'minimised, it comes back' (((Fg) -eq $a -or (Fg) -eq $b) -and -not [Cert]::IsIconic((Fg))) "$(Front)"
[void][Cert]::ShowWindow($a, 9); [void][Cert]::ShowWindow($b, 9); Start-Sleep -Seconds 2
Go 0x57 5000
Check 'Paint opens' (@(Of 'Paint').Count -eq 1) "$(Front)"
$hasPaint = @(Of 'Paint').Count -eq 1
Loom move-to-workspace-3 1500; Loom workspace-1 1500
Go 0x57 3000
$f = Focused
Check 'goes to it on another workspace' ($f.Title -match 'Paint' -and $f.Space -eq 3 -and $f.Shown) "$($f.Title) w$($f.Space)"
Loom workspace-1 1200
$before = @(Of 'Notepad|second').Count
Go 0x4B 3000
Check 'a .lnk goes to the window of what it leads to' (@(Of 'Notepad|second').Count -eq $before -and (Front) -match 'Notepad') "$(Front) $(@(Of 'Notepad|second').Count) of $before"
Go 0x58 4000
Check 'a folder opens' (@(Of 'Web').Count -ge 1) "$(Front)"
Go 0x47 9000
$edges = @(Of 'Edge').Count
Check 'a Start menu entry opens' ($edges -ge 1) "$(Front)"
Loom workspace-1 1200; Go 0x4E 1500; Go 0x47 3000
Check 'a Start menu entry goes to its window' (@(Of 'Edge').Count -eq $edges -and (Front) -match 'Edge') "$(Front) $(@(Of 'Edge').Count)"
Shot '01-desk'

"--- the shortcuts page"
Loom settings 1500; [void](Press-Like 'Show \{ 0: Page\.Shortcuts' 1500); Shot '02-yours'
$cross = (State).press | Where-Object { $_.Tap -match 'Forget \{ 0: 2 ' } | Select-Object -First 1
if ($cross) { Move-To $cross.X $cross.Y; Start-Sleep -Milliseconds 500; Shot '03-cross-lit' }
[void](Press-Like 'Yours\.Add' 2000); Shot '04-adding'
Type-It 'pain'; Shot '05-adding-pain'
Tap 0x0D; Start-Sleep -Milliseconds 900; Shot '06-press-the-keys'
Chord @(0x12, 0x10) 0x55; Start-Sleep -Milliseconds 900
Check 'added from the installed ones, with its keys' ((File-Now) -match '(?s)\[\[open\]\]\s*what = .{0,80}mspaint.{0,120}name = .Paint.\s*keys = .mod\+shift\+u') (File-Now)
[void](Press-Like 'Yours\.Add' 1200); Type-It 'github.com'; Shot '07-typed-address'
Tap 0x0D; Start-Sleep -Milliseconds 900; Chord @(0x12, 0x10) 0x4E; Start-Sleep -Milliseconds 900; Shot '08-keys-taken'
$t = File-Now
Check 'an address typed, with keys taken from another' ($t -match '(?s)what = .https://github.com.\s*name = .github.com.\s*keys = .mod\+shift\+n' -and $t -notmatch '(?s)keys = .mod\+shift\+n.\s*what = .notepad') $t
[void](Press-Like 'Yours\.Add' 1200); Tap 0x1B; Start-Sleep -Milliseconds 700
Check 'Esc goes back one step' ((Open-Now) -match 'Page.Shortcuts') (Open-Now)
[void](Press-Like 'Record \{ 0: Command\.Open \{ 0: 1 ' 600); Chord @(0x12, 0x10) 0x49; Start-Sleep -Milliseconds 900
Check 'other keys for one of mine' ((File-Now) -match 'keys = .mod\+shift\+i') (File-Now)
$had = ([regex]::Matches((File-Now), '(?m)^\[\[open\]\]')).Count
[void](Press-Like 'Forget \{ 0: 2 ' 1000)
Check 'the cross takes it away' (([regex]::Matches((File-Now), '(?m)^\[\[open\]\]')).Count -eq $had - 1 -and (File-Now) -notmatch 'name = "Paint"\s*\r?\n\s*\r?\n\[\[open\]\]\s*keys = "mod\+shift\+g"') (File-Now)
Shot '09-yours-after'
Tap 0x1B; Start-Sleep -Milliseconds 900
Loom search 900; Type-It 'Notepad'; Shot '10-search'
Tap 0x1B; Start-Sleep -Milliseconds 700

"--- workspaces, by mouse"
Loom settings 1200; [void](Press-Like 'Show \{ 0: Page\.Spaces' 1500); Shot '11-spaces'
[void](Press-Like 'Choose \{ 0: 2 ')
[void](Press-Like 'Yours\.Name'); Type-It 'Web'; Shot '12-named'
Check 'the name is written as it is typed' ((File-Now) -match '(?s)number = 2\s*name = .Web.') (File-Now)
Tap 0x0D
[void](Press-Like 'Picture \{ 0: "?globe' 1000)
Check 'a picture' ((File-Now) -match 'icon = .globe.') (File-Now)
[void](Press-Like 'Yours\.Plus'); Shot '13-plus'
[void](Press-Like 'Yours\.Put \{ 0: 0 ' 1200); Shot '14-opens-here'
Check 'a program of the desk opens there' ((File-Now) -match '(?s)\[\[rule\]\]\s*app = .{3,60}space = 2\s*open = ') (File-Now)
[void](Press-Like 'Yours\.Take' 1200)
Check 'and no more' ((File-Now) -notmatch 'space = 2') (File-Now)
"--- by keyboard only"
[void](Keys-To 'Choose \{ 0: 3 ')
[void](Keys-To 'Yours\.Name'); Type-It 'Mail box'; Tap 0x08; Tap 0x08; Tap 0x08; Start-Sleep -Milliseconds 500; Tap 0x0D; Start-Sleep -Milliseconds 700
Check 'named with the keyboard' ((File-Now) -match '(?s)number = 3\s*name = .Mail .') (File-Now)
[void](Keys-To 'Picture \{ 0: "?mail' 0x20)
Check 'pictured with the keyboard' ((File-Now) -match 'icon = .mail.') (File-Now)
Shot '15-by-keys'
Tap 0x1B; Start-Sleep -Milliseconds 900
Loom workspace-2 1500; Shot '16-island-picture'
Loom overview 1500; Shot '17-overview'; Tap 0x1B; Start-Sleep -Milliseconds 900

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
Loom settings 1200; [void](Press-Like 'Show \{ 0: Page\.Spaces' 1200); [void](Press-Like 'Choose \{ 0: 4 '); Shot '20-all-open'
Check 'with all open there is nothing to press' (-not ((State).press | Where-Object Tap -match 'OpenThem')) ''
Tap 0x1B; Start-Sleep -Milliseconds 700
Get-Process mspaint -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Seconds 2; Loom workspace-1 1200
Loom search 900; Type-It 'open what'; Shot '21-search-bring'; Tap 0x0D; Start-Sleep -Seconds 6
Check 'and from the search' (@(Seats | Where-Object { $_.Space -eq 4 -and $_.Title -match 'Paint' }).Count -eq 1 -and (Focused).Space -eq 4) "$((Focused).Title) w$((Focused).Space)"

"--- memory: 150 times the search that adds and the page of workspaces"
Loom settings 1200; [void](Press-Like 'Show \{ 0: Page\.Shortcuts' 1200)
function Held { (Get-Process -Id (Running)[0].ProcessId).PrivateMemorySize64 / 1MB }
$add = (State).press | Where-Object Tap -match 'Yours\.Add' | Select-Object -First 1
foreach ($i in 1..20) { Click $add.X $add.Y; Tap 0x1B }
$m0 = Held
foreach ($i in 1..150) { Click $add.X $add.Y; Tap 0x1B }
$m1 = Held
foreach ($i in 1..150) { Tap 0x25; Tap 0x25; Tap 0x25; Tap 0x27; Tap 0x27; Tap 0x27 }
$m2 = Held
"  private MB: $([int]$m0) -> $([int]$m1) -> $([int]$m2)"
Check 'memory stays' ($m1 - $m0 -lt 25 -and $m2 - $m1 -lt 25) "$m0 $m1 $m2"
Tap 0x1B; Start-Sleep -Seconds 1

"--- small screen"
try { Set-DisplayResolution -Width 1024 -Height 768 -Force | Out-Null } catch { "resolution: $_" }
Start-Sleep -Seconds 5
Loom settings 1500; [void](Press-Like 'Show \{ 0: Page\.Spaces' 1200); [void](Press-Like 'Choose \{ 0: 4 '); Shot '22-small-spaces'
[void](Press-Like 'Show \{ 0: Page\.Shortcuts' 1200); Shot '23-small-yours'
[void](Press-Like 'Yours\.Add' 1200); Shot '24-small-adding'; Tap 0x1B; Tap 0x1B; Start-Sleep -Milliseconds 900

"--- a second monitor"
function Add-Monitors([string[]]$Sizes, [int]$Count = 0) {
  if (-not $Count) { $Count = $Sizes.Count }
  $ProgressPreference = 'SilentlyContinue'
  $t = Join-Path $env:TEMP 'vdd'; New-Item -ItemType Directory -Force $t, C:\VirtualDisplayDriver | Out-Null
  Invoke-WebRequest 'https://github.com/VirtualDrivers/Virtual-Display-Driver/releases/download/26.12.3/VirtualDisplayDriver-x64.Driver.Only.zip' -OutFile "$t\v.zip"
  Invoke-WebRequest 'https://github.com/nefarius/nefcon/releases/download/v1.21.1/nefcon_v1.21.1.zip' -OutFile "$t\n.zip"
  Expand-Archive "$t\v.zip" "$t\v" -Force; Expand-Archive "$t\n.zip" "$t\n" -Force
  $res = ($Sizes | ForEach-Object { $w, $h = $_ -split 'x'; "<resolution><width>$w</width><height>$h</height><refresh_rate>60</refresh_rate></resolution>" }) -join ''
  $xml = "<?xml version='1.0' encoding='utf-8'?><vdd_settings><monitors><count>$Count</count></monitors><gpu><friendlyname>default</friendlyname></gpu><global><g_refresh_rate>60</g_refresh_rate></global><resolutions>$res</resolutions></vdd_settings>"
  Set-Content C:\VirtualDisplayDriver\vdd_settings.xml $xml
  $inf = Get-ChildItem "$t\v" -Recurse -Filter *.inf | Select-Object -First 1
  $cat = Get-ChildItem "$t\v" -Recurse -Filter *.cat | Select-Object -First 1
  $sig = Get-AuthenticodeSignature $cat.FullName
  if ($sig.SignerCertificate) { $c = "$t\v.cer"; [IO.File]::WriteAllBytes($c, $sig.SignerCertificate.RawData); certutil -addstore -f TrustedPublisher $c | Out-Null; certutil -addstore -f Root $c | Out-Null }
  $nef = Get-ChildItem "$t\n" -Recurse -Filter nefconw.exe | Where-Object FullName -match 'x64' | Select-Object -First 1
  if (-not $nef) { $nef = Get-ChildItem "$t\n" -Recurse -Filter nefconc.exe | Where-Object FullName -match 'x64' | Select-Object -First 1 }
  & $nef.FullName --create-device-node --class-name Display --class-guid '4D36E968-E325-11CE-BFC1-08002BE10318' --hardware-id 'Root\MttVDD' 2>&1 | Out-Host
  & $nef.FullName --install-driver --inf-path $inf.FullName 2>&1 | Out-Host
  Start-Sleep -Seconds 4
  DisplaySwitch.exe /extend; Start-Sleep -Seconds 3
}
Add-Monitors '1920x1080','1920x1080'
Start-Sleep -Seconds 5
[System.Windows.Forms.Screen]::AllScreens | ForEach-Object { "screen $($_.DeviceName) $($_.Bounds)" }
Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Seconds 2
Start-Process notepad; Start-Sleep -Seconds 3
Loom move-to-monitor-next 1500; Loom monitor-next 1500
$away = (State).seats | Where-Object Title -match 'Notepad' | Select-Object -First 1
Go 0x49 2500
Check 'goes to it on the other monitor' ((Front) -match 'Notepad' -and @(Of 'Notepad').Count -eq 1) "$(Front)"
Loom settings 1500; [void](Press-Like 'Show \{ 0: Page\.Spaces' 1200); [void](Press-Like 'Choose \{ 0: 4 ')
[void](Press-Like 'Here \{ 0: true' 1200); Shot '25-two-monitors'
Check 'always on this monitor' ((File-Now) -match '(?s)number = 4.{0,80}monitor = ') (File-Now)
Tap 0x1B; Start-Sleep -Milliseconds 900
"--- porcelain"
(Get-Content $Toml -Raw) -replace 'appearance = "dark"', 'appearance = "light"' | Set-Content $Toml
Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Seconds 3
Loom settings 1500; [void](Press-Like 'Show \{ 0: Page\.Spaces' 1200); [void](Press-Like 'Choose \{ 0: 4 '); Shot '26-light-spaces'
[void](Press-Like 'Show \{ 0: Page\.Shortcuts' 1200); Shot '27-light-yours'
[void](Press-Like 'Yours\.Add' 1500); Shot '28-light-adding'; Tap 0x1B; Start-Sleep -Milliseconds 700; Tap 0x1B; Start-Sleep -Milliseconds 900
Loom quit 2000
Get-Content $Out\err-*.txt -ErrorAction SilentlyContinue | Where-Object { $_ -match 'trap|panic|fail' } | Select-Object -First 10
"good $script:good bad $script:bad"
exit $script:bad
