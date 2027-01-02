# What is playing, as a person would use it: the island, the pointer on it, its buttons and wheel, the card in
# the panel under the clock, two players, a song without artist or cover, 200 songs, rest, the switch, scales.
. ./certify-lib.ps1
. ./media-page.ps1
. ./scale.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
(New-Object -ComObject Shell.Application).MinimizeAll()
$Screen = [System.Windows.Forms.Screen]::PrimaryScreen.DeviceName

function Titles { @(Get-Process msedge -ErrorAction SilentlyContinue | Where-Object MainWindowTitle | ForEach-Object { $_.MainWindowTitle -replace ' - .*Edge.*$', '' }) -join ' | ' }
function Top([string]$Name, [int]$h = 110) {
  $b = [System.Windows.Forms.SystemInformation]::VirtualScreen; $i = New-Object System.Drawing.Bitmap $b.Width, $h
  $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen(0, 0, 0, 0, $i.Size); $i.Save("$Out\$Name.png"); $g.Dispose(); $i.Dispose()
}
function Presses($like) { @((State).press | Where-Object { $_.Tap -like $like }) }
# The round cover of the island: the one thing to press that opens the panel and is a square of its height.
function Cover { Presses '*Status*' | Where-Object { $_.W -le 30 * $script:K -and $_.W -ge 24 } | Sort-Object W | Select-Object -First 1 }
function Away { Move-To 960 600; Start-Sleep -Milliseconds 900 }
function Hover { $c = Cover; if ($c) { Move-To $c.X $c.Y; Start-Sleep -Milliseconds 1200 }; $c }
function Press-Media($which) { $p = Presses "*Media*$which*" | Select-Object -First 1; if ($p) { Click $p.X $p.Y; Start-Sleep -Milliseconds 1500; "pressed $which -> $(Titles)" } else { "NO BUTTON $which" } }
function Loom-Mem { $p = Get-Process -Id (Running | Select-Object -First 1).ProcessId; "private {0:0.0} MB, handles {1}, threads {2}, cpu {3:0.00} s" -f ($p.PrivateMemorySize64 / 1MB), $p.HandleCount, $p.Threads.Count, $p.TotalProcessorTime.TotalSeconds }
function Rest($label) { $p = Get-Process -Id (Running | Select-Object -First 1).ProcessId; $a = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep 10; $p.Refresh(); "$label : $($p.TotalProcessorTime.TotalMilliseconds - $a) ms of processor in 10 s" }
function Into-Page($who) {
  $e = Get-Process msedge | Where-Object { $_.MainWindowTitle -match "Loom $who " } | Select-Object -First 1
  if ($e) { [void][Cert]::SetForegroundWindow($e.MainWindowHandle); $r = [int[]]::new(4); [void][Cert]::GetWindowRect($e.MainWindowHandle, $r); Click ($r[0] + 200) ($r[3] - 120); Start-Sleep -Milliseconds 500 } else { "no page $who" }
}
$script:K = 1

Start-Loom "[look]`nappearance = `"dark`""
Start-Sleep 2
"0 idle: $(Loom-Mem)"; Top 'm00-idle'; "0 media presses: $((Presses '*Media*').Count), cover: $([bool](Cover))"

Play-Page one
Start-Sleep 3; Away
"1 playing: $(Titles) | cover: $(Cover | ConvertTo-Json -Compress)"
Shot 'm01-playing'; Top 'm02-bars-a'; Start-Sleep -Milliseconds 700; Top 'm03-bars-b'
"1 $(Loom-Mem)"
Rest '1 rest while playing'

Hover | Out-Null; Top 'm04-hover'
"2 $(Press-Media 'Next')"; Top 'm05-after-next'
"2 $(Press-Media 'Previous')"
"2 $(Press-Media 'Toggle')"; Start-Sleep 1; Top 'm06-hover-paused'
"2 $(Press-Media 'Toggle')"
Away; Top 'm07-away'
$c = Cover; Move-To $c.X $c.Y; Start-Sleep -Milliseconds 800
Wheel -120; Start-Sleep 2; "3 wheel down -> $(Titles)"
Wheel 120; Start-Sleep 2; "3 wheel up -> $(Titles)"
Wheel -240; Start-Sleep 2; "3 two notches down -> $(Titles)"
Away

$c = Cover; Click $c.X $c.Y; Start-Sleep 2; Away
"4 open: $(Open-Now) media buttons: $((Presses '*Media*').Count)"; Shot 'm08-panel'
Start-Sleep 12; Shot 'm09-panel-later'
"4 $(Press-Media 'Toggle')"; Shot 'm10-panel-paused'
"4 rest with the panel open and the song paused"; Rest '4 panel open, paused'
"4 $(Press-Media 'Toggle')"
"4 $(Press-Media 'Next')"; Shot 'm11-panel-next'
foreach ($i in 1..12) { Tap 9 60 }; Shot 'm12-panel-keyboard'; "4 hand: $((State).hand)"
Tap 0x1B; Start-Sleep 1; "4 after Esc: '$(Open-Now)'"

Into-Page one; Tap 0x45; Start-Sleep 2; Away; "5 bare: $(Titles)"
Hover | Out-Null; Top 'm13-bare-hover'; $c = Cover; Click $c.X $c.Y; Start-Sleep 2; Away; Shot 'm14-bare-panel'; Tap 0x1B; Start-Sleep 1
Into-Page one; Tap 0x45; Start-Sleep 1

Into-Page one; $before = Loom-Mem; Tap 0x4B; Start-Sleep 40; Away
"6 before 200 songs: $before"; "6 after 200 songs: $(Loom-Mem) | $(Titles)"; Top 'm15-after-200'
Into-Page one; Tap 0x4B; Start-Sleep 40; "6 after 400 songs: $(Loom-Mem)"

Play-Page two; Start-Sleep 3; Away
"7 two: $(Titles)"; Shot 'm16-two'
Hover | Out-Null; Top 'm17-two-hover'; "7 $(Press-Media 'Toggle')"; Start-Sleep 1; Top 'm18-two-after'; Away
$e = Get-Process msedge | Where-Object { $_.MainWindowTitle -match 'Loom two ' } | Select-Object -First 1
if ($e) { [void][Cert]::PostMessageW($e.MainWindowHandle, 0x10, $Z, $Z) }
Start-Sleep 5; Away; "7 second closed: $(Titles)"; Hover | Out-Null; Top 'm19-one-left'; Away

# Paused: bars at rest, nothing spent, and after 30 s the island goes.
Hover | Out-Null
if ((Titles) -match 'playing') { "8 $(Press-Media 'Toggle')" }
Away; Top 'm20-paused'
Rest '8 paused, island there'
Start-Sleep 25; Top 'm21-after-30s'; "8 cover after 30 s: $([bool](Cover))"
Rest '8 paused, island gone'
Into-Page one; Tap 0x20; Start-Sleep 1; if ((Titles) -match 'paused') { Tap 0xB3; Start-Sleep 1 }
Start-Sleep 2; Away; "8 playing again: $(Titles) cover: $([bool](Cover))"

Set-Content $Toml "[look]`nappearance = `"dark`"`n[island]`nmedia = false"; Start-Sleep 3
"9 media = false: cover $([bool](Cover))"; Top 'm22-off'
$t = Presses '*Status*' | Sort-Object X | Select-Object -Last 1; Click $t.X $t.Y; Start-Sleep 2; "9 panel media buttons: $((Presses '*Media*').Count)"; Shot 'm23-off-panel'; Tap 0x1B; Start-Sleep 1
Set-Content $Toml "[look]`nappearance = `"light`""; Start-Sleep 3; Away; "9 on again: cover $([bool](Cover))"
Top 'm24-porcelain'; Hover | Out-Null; Top 'm25-porcelain-hover'; $c = Cover; Click $c.X $c.Y; Start-Sleep 2; Away; Shot 'm26-porcelain-panel'; Tap 0x1B; Start-Sleep 1

Into-Page one; Tap 0x7A; Start-Sleep 2; Top 'm27-fullscreen'; Tap 0x7A; Start-Sleep 2

Set-Content $Toml "[look]`nappearance = `"dark`""
foreach ($s in @(@(1920, 1080, 150), @(2560, 1440, 200), @(1920, 1080, 125), @(1280, 720, 100))) {
  Set-DisplayResolution -Width $s[0] -Height $s[1] -Force 2>&1 | Out-Null; Start-Sleep 2
  [Dpi]::Scale($Screen, $s[2]); Start-Sleep 5
  $script:K = $s[2] / 100; $tag = "$($s[0])-$($s[2])"
  Move-To ($s[0] / 2) ($s[1] / 2); Start-Sleep 1
  "10 $tag presses: $((State).press | Where-Object { $_.Tap -like '*Status*' } | ForEach-Object { "$($_.X),$($_.Y),$($_.W)" })"
  "10 $tag cover: $(Cover | ConvertTo-Json -Compress) playing: $(Titles)"
  Top "m28-$tag" (100 * $script:K)
  Hover | Out-Null; Top "m29-$tag-hover" (100 * $script:K)
  $c = Cover; if ($c) { Click $c.X $c.Y; Start-Sleep 2; Move-To ($s[0] / 2) ($s[1] / 2); Start-Sleep 1; Shot "m30-$tag-panel"; Tap 0x1B; Start-Sleep 1 }
}
# The Media Player of this Windows, with a file made on the spot.
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null; [Dpi]::Scale($Screen, 100); $script:K = 1
Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 5; Away
"11 Edge gone: cover $([bool](Cover))"
$wav = 'C:\media\Made on the spot.wav'; $rate = 8000; $n = $rate * 120
$ms = New-Object IO.MemoryStream; $w = New-Object IO.BinaryWriter $ms
$w.Write([Text.Encoding]::ASCII.GetBytes('RIFF')); $w.Write([int](36 + $n * 2)); $w.Write([Text.Encoding]::ASCII.GetBytes('WAVEfmt ')); $w.Write([int]16); $w.Write([int16]1); $w.Write([int16]1); $w.Write([int]$rate); $w.Write([int]($rate * 2)); $w.Write([int16]2); $w.Write([int16]16); $w.Write([Text.Encoding]::ASCII.GetBytes('data')); $w.Write([int]($n * 2))
foreach ($i in 0..($n - 1)) { $w.Write([int16](3000 * [Math]::Sin($i / 3))) }
[IO.File]::WriteAllBytes($wav, $ms.ToArray())
$players = @(Get-AppxPackage *ZuneMusic* | ForEach-Object Name) + @(Get-Item "$env:ProgramFiles\Windows Media Player\wmplayer.exe", "${env:ProgramFiles(x86)}\Windows Media Player\wmplayer.exe" -ErrorAction SilentlyContinue | ForEach-Object FullName)
"11 players on this machine: $($players -join ', ')"
$wmp = $players | Where-Object { $_ -like '*wmplayer.exe' } | Select-Object -First 1
if ($wmp) {
  # Without its first run questions.
  New-Item -Force HKCU:\Software\Microsoft\MediaPlayer\Preferences | Out-Null
  Set-ItemProperty HKCU:\Software\Microsoft\MediaPlayer\Preferences AcceptedPrivacyStatement 1 -Type DWord
  New-Item -Force HKLM:\SOFTWARE\Policies\Microsoft\WindowsMediaPlayer | Out-Null
  Set-ItemProperty HKLM:\SOFTWARE\Policies\Microsoft\WindowsMediaPlayer GroupPrivacyAcceptance 1 -Type DWord
  Start-Process $wmp -ArgumentList "`"$wav`""; Start-Sleep 12; Away
  "11 media player: cover $([bool](Cover))"; Shot 'm31-player'
  Hover | Out-Null; Top 'm32-player-hover'; "11 $(Press-Media 'Toggle')"; Top 'm33-player-paused'; Away
  Stop-Process -Name wmplayer -Force -ErrorAction SilentlyContinue; Start-Sleep 5; "11 player closed: cover $([bool](Cover))"
}
"end $(Loom-Mem)"
Loomc quit | Out-Null; Start-Sleep 2
"left running: $((Running).Count)"
Get-ChildItem "$Out\err-*.txt" | ForEach-Object { Get-Content $_ | Select-String -Pattern 'trap|panic|error' | Select-Object -First 5 }
