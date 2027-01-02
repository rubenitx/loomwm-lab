# Presses every control of every surface, with the mouse and with Tab and Enter, and opens every surface
# from every other one, on a real desktop nobody is working on. Needs the probe build (build.sh) and lib.ps1
# beside it as certify-lib.ps1. Runs the parts named: matrix settings shortcuts keyboard welcome clock search islands.
param([string[]]$Part = @('matrix', 'settings', 'shortcuts', 'keyboard', 'welcome', 'clock', 'search', 'islands'), [int]$From = 0, [int]$To = 999)
. ./certify-lib.ps1
$script:bad = 0; $script:good = 0
function Check([string]$What, [bool]$Ok, $Seen = '') { [Cert]::Doing = "after $What"; if ($Ok) { $script:good++ } else { $script:bad++; "FAIL  $What   [$Seen]" } }
function File-Now { "$(Get-Content $Toml -Raw)" }
function Has([string]$Path, [string]$Raw) { $k = $Path.Split('.')[-1]; (File-Now) -match ('(?m)^\s*"?' + $k + '"?\s*=\s*' + [regex]::Escape($Raw) + '\s*(#.*)?$') }
# The file is written by another thread: a slow disk makes it late, which is said, and is not the same as lost.
function Becomes([scriptblock]$Test, [string]$What) {
  $w = [System.Diagnostics.Stopwatch]::StartNew(); $ok = [bool](& $Test)
  while (-not $ok -and $w.ElapsedMilliseconds -lt 5000) { Start-Sleep -Milliseconds 25; $ok = [bool](& $Test) }
  if ($ok -and $w.ElapsedMilliseconds -gt 60) { $script:late += "$What $($w.ElapsedMilliseconds) ms" }
  $ok
}
$script:late = @()
function Nothing-Open { foreach ($i in 1..4) { if ((Open-Now) -match '^nothing') { return $true }; Tap 0x1B; Start-Sleep -Milliseconds 700 }; (Open-Now) -match '^nothing' }
function Ensure-Nothing { if (-not (Nothing-Open)) { "STUCK open: $(Open-Now) front=$(Front)"; Shot "stuck-$([DateTime]::Now.Ticks)"; Loom quit 1500; Start-Loom $null } }
function Find-Press([string]$Tap) { (State).press | Where-Object { $_.Tap -eq $Tap } | Select-Object -First 1 }
# Clicks what answers `Tap`, scrolling the list to it if it has to.
function By-Mouse([string]$Tap) {
  $p = Find-Press $Tap
  if (-not $p) {
    Move-To 960 400; foreach ($i in 1..40) { Wheel 120 }; Start-Sleep -Milliseconds 500
    foreach ($i in 1..60) { $p = Find-Press $Tap; if ($p) { break }; Move-To 960 400; Wheel -120; Wheel -120; Start-Sleep -Milliseconds 150 }
    if ($p) { Start-Sleep -Milliseconds 500; $p = Find-Press $Tap }
  }
  if (-not $p) { return $false }
  Click $p.X $p.Y; Start-Sleep -Milliseconds 700; $true
}
# Walks with Tab to what answers `Tap` and presses it with Enter (or Space).
function By-Keys([string]$Tap, [int]$Press = 0x0D) {
  $s = State
  $t = $s.tab | Where-Object { $_.Tap -eq $Tap } | Select-Object -First 1
  if (-not $t) { return $false }
  $n = @($s.tab).Count
  $at = if ($s.hand -match '^hand Option\.Some \{ \w+: (\d+) \}') { [int]$Matches[1] } else { -1 }
  if ($at -lt 0) { Tap 0x09 12; $at = 0 }
  $ahead = ($t.I - $at + $n) % $n
  if ($ahead -le $n / 2) { foreach ($i in 1..$ahead) { if ($ahead) { Tap 0x09 12 } } } else { Down 0x10; foreach ($i in 1..($n - $ahead)) { Tap 0x09 12 }; Up 0x10 }
  Start-Sleep -Milliseconds 300
  $now = (State).hand
  if ($now -notmatch "^hand Option\.Some \{ \w+: $($t.I) \}") { "  (Tab did not get to $($t.I): $now)" | Out-Host; return $false }
  Tap $Press; Start-Sleep -Milliseconds 700; $true
}
function Act([string]$How, [string]$Tap) { if ($How -eq 'mouse') { By-Mouse $Tap } else { By-Keys $Tap } }
function Page-Now([string]$Page) {
  if ((Open-Now) -ne "settings Page.$Page") {
    if ((Open-Now) -notmatch '^settings') { Loom settings 900 }
    [void](By-Mouse "Tap.Show { 0: Page.$Page }")
  }
}
function Command-Name([string]$show) {
  if ($show -match '^Command\.(Focus|Carry) \{ 0: Way\.(\w+) \}') { return ($(if ($Matches[1] -eq 'Focus') { 'focus-' } else { 'move-' }) + $Matches[2].ToLower()) }
  if ($show -match '^Command\.(Space|SendTo) \{ 0: (\d) \}') { return ($(if ($Matches[1] -eq 'Space') { 'workspace-' } else { 'move-to-workspace-' }) + $Matches[2]) }
  $n = $show -replace '^Command\.', ''
  $special = @{ SpaceNext = 'workspace-next'; SpacePrevious = 'workspace-previous'; SpaceBack = 'workspace-back'; CarryMonitorNext = 'move-to-monitor-next' }
  if ($special[$n]) { return $special[$n] }
  ($n -creplace '(?<!^)([A-Z])', '-$1').ToLower()
}
function Focused { ((State).seats | Where-Object Focus | Select-Object -First 1).Title }
function Alt-Left-Free { $f = [Cert]::RegisterHotKey($Z, 7, 1, 0x25); if ($f) { [void][Cert]::UnregisterHotKey($Z, 7) }; $f }
function Autostart-On { $null -ne (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue).loomwm }

Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2,C3'
Start-Loom
[Cert]::Start()

if ($Part -contains 'matrix') {
  '=== every surface from every other one'
  $surfaces = @{ search = '^search'; settings = '^settings'; clock = '^clock'; welcome = '^welcome'; overview = '^overview' }
  $keys = @{ search = @(@(0x12), 0x20); settings = @(@(0x12), 0xBF); clock = @(@(0x12, 0x10), 0xBF); overview = @(@(0x12, 0x10), 0x4F) }
  function Reach([string]$B, [string]$How, [string]$A) {
    if ($How -eq 'loomc') { Loom $B 900; return $true }
    if ($How -eq 'key') { if (-not $keys[$B]) { return $false }; Chord $keys[$B][0] $keys[$B][1]; Start-Sleep -Milliseconds 900; return $true }
    $tap = switch ($B) { 'settings' { @('Tap.Menu', 'Tap.Do { 0: Command.Settings }') } 'clock' { @('Tap.Status') } 'welcome' { @('Tap.Do { 0: Command.Welcome }') } default { @() } }
    foreach ($t in $tap) { $p = Find-Press $t; if ($p) { Click $p.X $p.Y; Start-Sleep -Milliseconds 900; return $true } }
    $false
  }
  foreach ($A in 'search', 'settings', 'clock', 'welcome', 'overview') {
    foreach ($B in 'search', 'settings', 'clock', 'welcome', 'overview') {
      foreach ($how in 'loomc', 'key', 'mouse') {
        Ensure-Nothing
        $was = Front; $focus = Focused
        Loom $A 900
        if ($A -eq 'settings' -and $B -eq 'welcome' -and $how -eq 'mouse') { [void](By-Mouse 'Tap.Show { 0: Page.General }') }
        $open = Open-Now
        Check "$A opens" ($open -match $surfaces[$A]) $open
        if (-not (Reach $B $how $A)) { continue }
        $now = Open-Now; $front = Front
        # What is the same toggles; in the welcome, search and overview are practised on the drawing.
        $want = if ($A -eq $B -and $B -eq 'welcome') { '^welcome' } elseif ($A -eq $B) { '^nothing' } elseif ($A -eq 'welcome' -and $B -in 'search', 'overview') { '^welcome' } else { $surfaces[$B] }
        # The button of the settings page that starts the welcome is the only way to it by mouse.
        Check "$A then $B by $how" ($now -match $want) "$now front=$front"
        if ($now -match '^overview') { Check "$A then $B by $how has the keyboard" ($front -eq 'loomwm overview') $front }
        elseif ($now -notmatch '^nothing') { Check "$A then $B by $how has the keyboard" ($front -eq 'loomwm search') $front }
        $left = Nothing-Open
        Check "$A then $B by $how, Esc leaves it" $left (Open-Now)
        Start-Sleep -Milliseconds 300
        if ($left) { Check "$A then $B by $how, the keyboard is back" ((Front) -eq $was) "$(Front), was $was ($focus)" }
      }
    }
  }
  "matrix: $($script:good) ok, $($script:bad) failed"
}

if ($Part -contains 'settings') {
  '=== every page and option of the settings'
  Ensure-Nothing
  $defaults = @{ 'layout.default_width' = '0.5'; 'layout.centering' = '"never"'; 'look.appearance' = '"auto"'; 'look.light' = '"app"'; 'look.focus' = '"thread"'; 'look.motion' = '1.0'; 'taskbar.style' = '"default"'; 'keys.mod' = '"alt"' }
  Loom settings 900
  foreach ($how in 'mouse', 'keys') {
    foreach ($page in 'Island', 'Light', 'Shortcuts', 'Keyboard', 'Programs', 'General', 'Strip') {
      Check "tab $page by $how" ((Act $how "Tap.Show { 0: Page.$page }") -and (Open-Now) -eq "settings Page.$page") (Open-Now)
    }
    foreach ($page in 'Strip', 'Island', 'Light', 'General', 'Keyboard', 'Shortcuts') {
      Page-Now $page
      $puts = @((State).tab | Where-Object Tap -match '^Tap\.Put ')
      $paths = @($puts | ForEach-Object { if ($_.Tap -match 'path: ([\w.]+),') { $Matches[1] } } | Select-Object -Unique)
      foreach ($path in $paths) {
        $mine = @($puts | Where-Object Tap -match "path: $([regex]::Escape($path)),")
        $raws = @($mine | ForEach-Object { if ($_.Tap -match 'raw: (.*) \}$') { $Matches[1] } })
        if ($raws.Count -eq 1) { $raws = @($raws[0], $(if ($raws[0] -eq 'true') { 'false' } else { 'true' })) } elseif ($defaults[$path]) { $raws += $defaults[$path] }
        foreach ($raw in $raws) {
          $tap = "Tap.Put { path: $path, raw: $raw }"
          $did = Act $how $tap
          Check "$page $path = $raw by $how" ($did -and (Has $path $raw)) "pressed=$did open=$(Open-Now)"
          if ($path -eq 'keys.mod') { Check "$path = $raw changes the shortcuts at once" ((Alt-Left-Free) -eq ($raw -ne '"alt"')) (Alt-Left-Free) }
          if ($path -eq 'taskbar.style') { $full = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea.Bottom -eq 1080; Check "taskbar $raw at once" ($full -eq ($raw -eq '"hidden"')) ([System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea) }
        }
      }
      if ($page -eq 'Strip') {
        $gap = @((State).tab | Where-Object Tap -match 'Slider\.Gap')[0].Tap
        $p = Find-Press $gap
        Move-To ($p.X) $p.Y; Start-Sleep -Milliseconds 100; Button 2; Move-To ($p.X + 200) $p.Y; Button 4; Start-Sleep -Milliseconds 900
        Check 'gap slider dragged to its end' (Has 'layout.gap' '40') (File-Now)
        $s = State; Check 'and the windows move apart at once' (@($s.seats | Where-Object { $_.Shown -and $_.X -eq 40 }).Count -ge 1) ($s.seats | ForEach-Object X)
        [void](By-Keys $gap); Tap 0x25; Tap 0x25; Start-Sleep -Milliseconds 700
        Check 'gap slider by arrows' (Has 'layout.gap' '38') (File-Now)
        Click ($p.X - 95 + 61) $p.Y; Start-Sleep -Milliseconds 700
        Check 'gap slider clicked' (Has 'layout.gap' '12') (File-Now)
      }
    }
    Page-Now 'General'
    $was = Autostart-On
    foreach ($i in 1, 2) {
      $t = @((State).tab | Where-Object Tap -match '^Tap\.Autostart')[0].Tap
      $did = Act $how $t; Check "autostart press $i by $how" ($did -and (Autostart-On) -eq ($(if ($i -eq 1) { -not $was } else { $was }))) (Autostart-On)
    }
    Page-Now 'Keyboard'
    foreach ($i in 1, 2) { $t = @((State).tab | Where-Object Tap -match '^Tap\.DoubleTap')[0].Tap; $did = Act $how $t; Check "double tap press $i by $how" ($did -and ((File-Now) -match 'double_tap\s*=\s*\{[^}]*ctrl|ctrl\s*=\s*"search"') -eq ($i -eq 1)) (File-Now)
      if ($i -eq 1) { Page-Now 'Keyboard' } }
    Page-Now 'Programs'
    $treats = @((State).tab | Where-Object Tap -match '^Tap\.Treat \{ app: powershell\.exe' | ForEach-Object Tap)
    if (-not $treats) { Check 'the program of the test windows is listed' $false ((State).tab | ForEach-Object Tap) }
    foreach ($t in @($treats[1], $treats[2], $treats[0])) {
      if (-not $t) { continue }
      $did = Act $how $t; Start-Sleep -Milliseconds 700
      $kind = if ($t -match 'Manner\.Floating') { 'Floating' } elseif ($t -match 'Manner\.Tiled') { 'Tiled' } else { 'none' }
      $seats = (State).seats
      $ok = if ($kind -eq 'none') { @($seats).Count -eq 0 } else { @($seats | Where-Object Kind -eq $kind).Count -eq 3 }
      Check "program $kind by $how" ($did -and $ok) ($seats | ForEach-Object Kind)
    }
    Check "close by $how" ((Act $how 'Tap.Close') -and (Open-Now) -eq 'nothing') (Open-Now)
    Loom settings 900
  }
  Page-Now 'General'
  Check 'the welcome button' ((By-Mouse 'Tap.Do { 0: Command.Welcome }') -and (Open-Now) -match '^welcome') (Open-Now)
  Ensure-Nothing
  foreach ($how in 'mouse', 'keys') {
    Loom settings 900; Page-Now 'General'
    $did = Act $how 'Tap.OpenFile'; Start-Sleep -Seconds 3
    "  after the file button: " + ((Get-Process | Where-Object MainWindowTitle | ForEach-Object { "$($_.ProcessName):$($_.MainWindowTitle)" }) -join ' | ') + " front=" + [Cert]::Class([Cert]::GetForegroundWindow()); Shot "file-$how"
    Check "the file button by $how opens the file" ($did -and (Open-Now) -eq 'nothing' -and ((Front) -match 'settings' -or [Cert]::Class([Cert]::GetForegroundWindow()) -eq 'Open With')) "$(Open-Now) front=$(Front)"
    Get-Process notepad, OpenWith -ErrorAction SilentlyContinue | Stop-Process; Start-Sleep 1
  }
  foreach ($how in 'mouse', 'keys') {
    Loom settings 900; Page-Now 'General'
    $did = Act $how 'Tap.Do { 0: Command.Quit }'; Start-Sleep -Seconds 2
    Check "the quit button by $how" ($did -and @(Running).Count -eq 0) @(Running).Count
    Start-Loom
  }
  "settings: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'shortcuts') {
  '=== every line of the shortcuts'
  Ensure-Nothing; Set-Content $Toml '[look]'; Start-Sleep 1
  Loom settings 900; Page-Now 'Shortcuts'
  $records = @((State).tab | Where-Object Tap -match '^Tap\.Record' | ForEach-Object Tap)
  Check 'all the commands are listed' ($records.Count -eq 57) $records.Count
  $some = @($records | Select-Object -Skip $From -First ($To - $From))
  foreach ($t in $some) {
    $null = $t -match '^Tap\.Record \{ 0: (.*) \}$'; $name = Command-Name $Matches[1]
    $did = By-Mouse $t
    Check "record $name by click" ($did -and (State).hand -match 'recording Option\.Some') (State).hand
    Down 0x11; Down 0x12; Tap 0x78; Up 0x12; Up 0x11; Start-Sleep -Milliseconds 700
    Check "record $name takes the keys" ((Becomes { (File-Now) -match "(ctrl\+alt|mod\+ctrl)\+f9`"?\s*=\s*`"$name`"" } "recorded $name") -and (State).hand -match 'recording Option\.None') "$((State).hand) $((File-Now) -replace "`r?`n", ' | ')"
    [void](By-Mouse $t); Tap 0x08; Start-Sleep -Milliseconds 700
    Check "record $name cleared by Backspace" ((Becomes { (File-Now) -notmatch "(ctrl\+alt|mod\+ctrl)\+f9`"?\s*=\s*`"$name`"" } "cleared $name") -and (State).hand -match 'recording Option\.None') ((File-Now) -replace "`r?`n", ' | ')
    Set-Content $Toml '[look]'; Start-Sleep -Milliseconds 500
  }
  foreach ($t in $some) {
    $did = By-Keys $t
    $rec = (State).hand -match 'recording Option\.Some'
    Tap 0x1B; Start-Sleep -Milliseconds 300
    Check "record $t by keys, Esc leaves it" ($did -and $rec -and (State).hand -match 'recording Option\.None' -and (Open-Now) -match '^settings') "$did $rec $(Open-Now)"
  }
  if ($From -eq 0) {
  $find = 'Tap.Record { 0: Command.Search }'
  [void](By-Mouse $find); Chord @(0x11, 0x12) 0x78; Start-Sleep -Milliseconds 700; Tap 0x1B; Start-Sleep -Milliseconds 700
  Chord @(0x11, 0x12) 0x78; Start-Sleep -Milliseconds 900
  Check 'a recorded shortcut works at once' ((Open-Now) -eq 'search') (Open-Now)
  Ensure-Nothing; Loom settings 900; Page-Now 'Shortcuts'
  [void](By-Mouse 'Tap.Record { 0: Command.Float }'); Chord @(0x12) 0x25; Start-Sleep -Milliseconds 900; Shot 'lost'
  Check 'a combination taken from another command' ((File-Now) -match '"(alt|mod)\+left"\s*=\s*"float"') (File-Now)
  Ensure-Nothing; [void][Cert]::RegisterHotKey($Z, 9, 3, 0x79)
  Set-Content $Toml "[shortcuts]`n`"ctrl+alt+f10`" = `"center`""; Start-Sleep 1
  Loom settings 900; Page-Now 'Shortcuts'
  Check 'one another program has is marked' (@((State).lines | Where-Object { $_ -eq 'taken 1' }).Count -eq 1) ((State).lines | Where-Object { $_ -match '^taken' })
  Shot 'taken'; [void][Cert]::UnregisterHotKey($Z, 9)
  # Recording, and changing your key meanwhile: the keys pressed after go to the shortcut, not run it.
  Ensure-Nothing; Set-Content $Toml '[look]'; Start-Sleep 1; Loom settings 900; Page-Now 'Shortcuts'
  [void](By-Mouse 'Tap.Record { 0: Command.Focus { 0: Way.Left } }'); $did = By-Mouse 'Tap.Put { path: keys.mod, raw: "ctrl+alt" }'
  Check 'your key changes while recording' ($did -and (File-Now) -match 'mod\s*=\s*"ctrl\+alt"' -and (State).hand -match 'recording Option\.Some') "$did $((State).hand) $((File-Now) -replace "`r?`n", ' | ')"
  Chord @(0x11, 0x12) 0x20; Start-Sleep -Milliseconds 900
  Check 'and the keys pressed then are the new shortcut' ((Open-Now) -match '^settings' -and (File-Now) -match '"(mod|ctrl\+alt)\+space"\s*=\s*"focus-left"') "$(Open-Now) $((File-Now) -replace "`r?`n", ' | ')"
  }
  Ensure-Nothing; Set-Content $Toml '[look]'; Start-Sleep 1
  "shortcuts: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'keyboard') {
  '=== every key of the drawn keyboard'
  Ensure-Nothing; Set-Content $Toml '[look]'; Start-Sleep 1
  Loom settings 900; Page-Now 'Keyboard'
  $picks = @((State).tab | Where-Object Tap -match '^Tap\.PickKey' | ForEach-Object Tap)
  "$($picks.Count) keys"
  $i = 0
  foreach ($t in $picks) {
    $null = $t -match '0: (\d+)'; $vk = [int]$Matches[1]
    $did = By-Mouse $t
    Check "key $vk picked by click" ($did -and (State).hand -match "picking $vk$") (State).hand
    Tap 0x74; Start-Sleep -Milliseconds 600
    Check "key $vk acts as F5" ((Becomes { (File-Now) -match 'remap' } "key $vk as F5") -and (State).hand -match 'picking 0$') ((File-Now) -replace "`r?`n", ' | ')
    $did = By-Mouse "Tap.Remap { from: $vk, to: 0 }"
    Check "key $vk gets its own back" ($did -and (Becomes { (File-Now) -notmatch 'f5' } "key $vk back")) "$did $((File-Now) -replace "`r?`n", ' | ')"
    if ($i++ % 7 -eq 0) {
      $did = By-Keys $t; $on = (State).hand -match "picking $vk$"; Tap 0x1B; Start-Sleep -Milliseconds 300
      Check "key $vk picked by keys, Esc leaves it" ($did -and $on -and (State).hand -match 'picking 0$' -and (Open-Now) -match '^settings') "$did $on $(Open-Now)"
    }
  }
  # A modifier as the new meaning, Win included: nothing of Windows comes up over the panel.
  foreach ($k in 0x5B, 0x12, 0x10, 0x11) {
    [void](By-Mouse 'Tap.PickKey { 0: 81 }'); Tap $k 40; Start-Sleep -Milliseconds 900
    Check "Q acts as $k and the panel stays" ((Open-Now) -match '^settings' -and (Front) -eq 'loomwm search') "$(Open-Now) front=$(Front)"
    if ((Open-Now) -notmatch '^settings') { Tap 0x1B; Loom settings 900; Page-Now 'Keyboard' }
    [void](By-Mouse 'Tap.Remap { from: 81, to: 0 }')
  }
  foreach ($caps in @((State).tab | Where-Object Tap -match '^Tap\.Remap \{ from: 20' | ForEach-Object Tap)) {
    [void](By-Mouse $caps); Start-Sleep -Milliseconds 400; Down 0x14; Start-Sleep -Milliseconds 300; $as = @(0xA2, 0x1B | Where-Object { [Cert]::GetAsyncKeyState($_) -band 0x8000 }); Up 0x14
    Check "$caps acts at once" ($as.Count -eq 1) "$as $((State).hand) $((File-Now) -replace "`r?`n", ' | ')"
    Start-Sleep -Milliseconds 300
    $off = @((State).tab | Where-Object Tap -match '^Tap\.Remap \{ from: 20, to: 0' | ForEach-Object Tap)[0]
    if ($off) { [void](By-Mouse $off) }
  }
  Ensure-Nothing; Set-Content $Toml '[look]'; Start-Sleep 1
  "keyboard: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'welcome') {
  '=== every step of the welcome'
  Ensure-Nothing
  $steps = 'Hello', 'Open', 'Walk', 'Carry', 'Width', 'Down', 'Find', 'Light', 'Done'
  $usual = @{ 'layout.default_width' = '0.5'; 'layout.solo' = 'true'; 'look.appearance' = '"auto"'; 'look.light' = '"app"'; 'look.focus' = '"thread"'; 'look.motion' = '1.0'; 'taskbar.style' = '"default"'; 'keys.mod' = '"alt"' }
  function Choices([string]$how, [string]$step) {
    foreach ($t in @((State).tab | Where-Object Tap -match '^Tap\.(Put|Autostart|DoubleTap)' | ForEach-Object Tap)) {
      $before = "$(File-Now)$(Autostart-On)"
      $did = if ($how -eq 'mouse') { By-Mouse $t } else { By-Keys $t }
      Start-Sleep -Milliseconds 300
      $now = "$(File-Now)$(Autostart-On)"
      $fits = if ($t -match '^Tap\.Put \{ path: ([\w.]+), raw: (.*) \}$') { (Has $Matches[1] $Matches[2]) -or $usual[$Matches[1]] -eq $Matches[2] } else { $now -ne $before }
      Check "$step choice $t by $how" ($did -and $fits -and (Open-Now) -eq "welcome Step.$step") "$did $(Open-Now) $($now -replace "`r?`n", ' | ')"
      if ($t -match 'Autostart') { $u = @((State).tab | Where-Object Tap -match '^Tap\.Autostart')[0].Tap; [void](By-Mouse $u) }
    }
    Set-Content $Toml '[look]'; Start-Sleep 1
  }
  foreach ($how in 'mouse', 'keys', 'enter', 'arrows') {
    Loom welcome 900
    if ($how -in 'mouse', 'keys') { Choices $how 'Hello' }
    foreach ($i in 0..7) {
      $step = $steps[$i + 1]
      switch ($how) { 'mouse' { [void](By-Mouse 'Tap.Next { 0: 1 }') } 'keys' { [void](By-Keys 'Tap.Next { 0: 1 }') } 'enter' { Tap 0x0D; Start-Sleep -Milliseconds 700 } 'arrows' { Tap 0x27; Start-Sleep -Milliseconds 700 } }
      Check "welcome on to $step by $how" ((Open-Now) -eq "welcome Step.$step") (Open-Now)
      if ($step -in 'Walk', 'Carry') { Chord @(0x12) 0x25; Start-Sleep -Milliseconds 400; Chord @(0x12, 0x10) 0x27; Start-Sleep -Milliseconds 400; Check "practising stays in $step by $how" ((Open-Now) -eq "welcome Step.$step") (Open-Now) }
      if ($step -eq 'Find') { Chord @(0x12) 0x20; Start-Sleep -Milliseconds 700; Check "the search of the welcome is on the drawing by $how" ((Open-Now) -eq 'welcome Step.Find') (Open-Now); Chord @(0x12) 0x20; Start-Sleep -Milliseconds 500 }
      if ($how -in 'mouse', 'keys') {
        foreach ($t in @((State).press | Where-Object Tap -match '^Tap\.(Try|Another)' | ForEach-Object Tap | Select-Object -Unique)) { [void](By-Mouse $t); Check "$step pressed $t" ((Open-Now) -eq "welcome Step.$step") (Open-Now) }
        Choices $how $step
      }
    }
    if ($how -in 'mouse', 'keys') {
      foreach ($i in 7..0) {
        if ($how -eq 'mouse') { [void](By-Mouse 'Tap.Next { 0: -1 }') } else { [void](By-Keys 'Tap.Next { 0: -1 }') }
        Check "welcome back to $($steps[$i]) by $how" ((Open-Now) -eq "welcome Step.$($steps[$i])") (Open-Now)
      }
      $did = if ($how -eq 'mouse') { By-Mouse 'Tap.Close' } else { By-Keys 'Tap.Close' }
      Check "welcome skipped by $how" ($did -and (Open-Now) -eq 'nothing' -and (Front) -ne 'loomwm search') "$(Open-Now) $(Front)"
    } else {
      if ($how -eq 'arrows') { Tap 0x25; Start-Sleep -Milliseconds 600; Check 'left goes back' ((Open-Now) -eq 'welcome Step.Light') (Open-Now); Tap 0x27; Start-Sleep -Milliseconds 600 }
      Tap 0x0D; Start-Sleep -Milliseconds 900
      Check "welcome finished by $how" ((Open-Now) -eq 'nothing') (Open-Now)
    }
  }
  # Skipped from each step with Esc, and from a file that is not there.
  Loom welcome 900; Tap 0x0D; Tap 0x0D; Start-Sleep -Milliseconds 700; Tap 0x1B; Start-Sleep -Milliseconds 700
  Check 'Esc leaves the welcome half way' ((Open-Now) -eq 'nothing') (Open-Now)
  Loom quit 2000; Remove-Item $Toml; Start-Loom $null; Start-Sleep 3
  Check 'the first start gives the welcome' ((Open-Now) -match '^welcome') (Open-Now)
  [void](By-Mouse 'Tap.Close')
  Check 'skipped, it leaves the file and takes the windows' ((Test-Path $Toml) -and @((State).seats).Count -ge 3) "$(Test-Path $Toml) $(@((State).seats).Count)"
  "welcome: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'clock') {
  '=== every button of the panel under the clock'
  Ensure-Nothing; Set-Content $Toml '[look]'; Start-Sleep 1
  foreach ($how in 'mouse', 'keys') {
    Loom clock 900
    foreach ($by in 1, 1, -1, -1, -1) {
      $was = if ((State).hand -match 'turn (-?\d+)') { [int]$Matches[1] }
      $did = Act $how "Tap.Month { 0: $by }"
      Check "month $by by $how" ($did -and (State).hand -match "turn $($was + $by)$") (State).hand
    }
    $t = @((State).tab | Where-Object Tap -match 'Tap\.Mute|Slider\.Volume')
    if ($t) { $did = Act $how 'Tap.Mute'; Check "mute by $how" $did ''; $did = Act $how 'Tap.Mute' } else { "no speakers here: volume and mute not tried ($how)" }
    $did = Act $how 'Tap.Do { 0: Command.Pause }'
    Check "pause by $how" ($did -and (Open-Now) -eq 'clock paused') (Open-Now)
    Shot "paused-$how"
    $did = Act $how 'Tap.Do { 0: Command.Pause }'
    Check "and resume by $how" ($did -and (Open-Now) -eq 'clock') (Open-Now)
    $did = Act $how 'Tap.Do { 0: Command.Pause }'; $did = Act $how 'Tap.Do { 0: Command.Settings }'
    Check "the settings button while paused by $how" ($did -and (Open-Now) -eq 'settings Page.Strip paused') (Open-Now)
    Ensure-Nothing; if ((Open-Now) -match 'paused') { Loom pause 900 }
    Loom clock 900
    $did = Act $how 'Tap.Do { 0: Command.Settings }'
    Check "the settings button by $how" ($did -and (Open-Now) -eq 'settings Page.Strip' -and (Front) -eq 'loomwm search') "$(Open-Now) $(Front)"
    Ensure-Nothing
  }
  Loom clock 900; Tap 0x27; Start-Sleep -Milliseconds 400; Check 'right arrow is the next month' ((State).hand -match 'turn 1$') (State).hand; Tap 0x25; Tap 0x26; Tap 0x28; Start-Sleep -Milliseconds 400; Check 'arrows leave it open' ((Open-Now) -eq 'clock') (Open-Now)
  Move-To 1750 300; Wheel 120; Wheel -120; Check 'the wheel over it' ((Open-Now) -eq 'clock') (Open-Now)
  Click 500 600; Start-Sleep -Milliseconds 900; Check 'clicking elsewhere closes it' ((Open-Now) -eq 'nothing') (Open-Now)
  "clock: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'search') {
  '=== every kind of result of the search'
  Ensure-Nothing; Set-Content $Toml '[look]'; Start-Sleep 1
  Add-Type -AssemblyName System.Windows.Forms
  function Type-It([string]$t) { [System.Windows.Forms.SendKeys]::SendWait(($t -replace '([+^%~(){}\[\]])', '{$1}')); Start-Sleep -Milliseconds 600 }
  foreach ($w in 'C1', 'C3', 'C2') {
    Loom search 900; Type-It $w; $before = (State).lines; Tap 0x0D
    $trail = foreach ($t in 1..30) { Front; Start-Sleep -Milliseconds 30 }
    $ok = (Front) -eq $w -and (Open-Now) -eq 'nothing'
    Check "window $w by Enter" $ok "$(Front) $(Open-Now)"
    if (-not $ok) { '  before:'; $before | Where-Object { $_ -match '^(found|typed|open|hand|[* ] w)' } | ForEach-Object { "    $_" }; "  front every 30 ms: $($trail -join ' ')"; '  after:'; (State).lines | Where-Object { $_ -match '^(open|hand|[* ] w)' } | ForEach-Object { "    $_" } }
  }
  Loom search 900; Tap 0x0D; Start-Sleep -Milliseconds 900; Check 'Enter alone goes back to the one before' ((Front) -eq 'C3') (Front)
  Loom search 900; $p = @((State).press | Where-Object Tap -match '^Tap\.Found \{ 0: 1 \}')[0]; $t = (State).found[1].Detail; Click $p.X $p.Y; Start-Sleep -Milliseconds 900
  Check 'window by click' ((Front) -eq $t -and (Open-Now) -eq 'nothing') "$(Front) wanted $t"
  Loom search 900; $was = (State).lines | Where-Object { $_ -match '^typed' }; Tap 0x09; Tap 0x09; Down 0x10; Tap 0x09; Up 0x10; Start-Sleep -Milliseconds 400
  Check 'Tab goes on and Shift+Tab back' (@((State).lines | Where-Object { $_ -match '^typed  ?pick 1$' }).Count -eq 1) ((State).lines | Where-Object { $_ -match '^typed' })
  Tap 0x26; Tap 0x26; Start-Sleep -Milliseconds 300; Check 'the arrows go round' (@((State).lines | Where-Object { $_ -match 'pick 2$' }).Count -eq 1) ((State).lines | Where-Object { $_ -match '^typed' })
  Type-It 'zzqqx'; Tap 0x0D; Start-Sleep -Milliseconds 500; Check 'Enter on nothing stays' ((Open-Now) -eq 'search') (Open-Now); Ensure-Nothing
  foreach ($how in 'enter', 'click') {
    Loom search 900; Type-It 'notepad'
    $f = (State).found[0]
    if ($how -eq 'enter') { Tap 0x0D } else { $p = @((State).press | Where-Object Tap -match '^Tap\.Found \{ 0: 0 \}')[0]; Click $p.X $p.Y }
    Start-Sleep -Seconds 4
    Check "program by $how" ($f.Hit -match 'Program' -and @(Get-Process notepad -ErrorAction SilentlyContinue).Count -ge 1 -and (Open-Now) -eq 'nothing') "$($f.Hit) $($f.Title) $(Open-Now)"
    Get-Process notepad, OpenWith -ErrorAction SilentlyContinue | Stop-Process; Start-Sleep 1
  }
  foreach ($line in @(Loomc list)) {
    $name, $title = $line -split '\s+', 2
    if ($name -in 'search') { continue }
    if ($name -eq 'close') { $extra = Forms 'Doomed'; [void](Loom workspace-1) }
    Loom search 500; Type-It $title
    $found = (State).found
    $at = -1; $i = 0; foreach ($f in $found) { if ($f.Title -ceq $title) { $at = $i; break }; $i++ }
    Check "action $name found" ($at -eq 0) "$title -> $(($found | ForEach-Object Title) -join ', ')"
    if ($at -lt 0) { Ensure-Nothing; continue }
    foreach ($j in 1..$at) { if ($at) { Tap 0x28 } }
    if ($name -eq 'quit') { Ensure-Nothing; continue }
    Tap 0x0D; Start-Sleep -Milliseconds 700
    $open = Open-Now
    $want = switch -regex ($name) { '^settings$' { '^settings' } '^clock$' { '^clock' } '^welcome$' { '^welcome' } '^overview$' { '^overview' } '^pause$' { '^nothing paused' } default { '^nothing$' } }
    if ($name -eq 'close') { Check 'action close: nothing open' ($open -eq 'nothing') $open } else { Check "action $name does it" ($open -match $want) $open }
    if ($name -eq 'pause') { Loom pause 900 }
    if ($name -eq 'close') { Stop-Process $extra -ErrorAction SilentlyContinue; Start-Sleep 1 }
    if ($open -notmatch '^nothing') { Ensure-Nothing }
  }
  "search: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'islands') {
  '=== the islands'
  Ensure-Nothing; Set-Content $Toml '[look]'; Start-Sleep 1
  foreach ($w in 'C1', 'C2', 'C3') { Loom focus-first 300 }
  function Icons { @((State).press | Where-Object Tap -match '^Tap\.Window') }
  function Id($p) { if ($p.Tap -match '0: (\d+)') { [long]$Matches[1] } }
  foreach ($tap in @(Icons | ForEach-Object Tap)) {
    # Where it is now: the island changes its width.
    $p = Icons | Where-Object Tap -eq $tap | Select-Object -First 1
    Click $p.X $p.Y; Start-Sleep -Milliseconds 800
    Check "icon click gives it the keyboard" ([Cert]::GetForegroundWindow() -eq [IntPtr](Id $p)) "$(Front), wanted '$([Cert]::Title([IntPtr](Id $p)))' $([Cert]::Class([IntPtr](Id $p))) visible $([Cert]::IsWindowVisible([IntPtr](Id $p))) iconic $([Cert]::IsIconic([IntPtr](Id $p)))"
    Move-To $p.X $p.Y; Start-Sleep -Milliseconds 300
  }
  Loom move-to-workspace-2 900; Loom workspace-1 900
  foreach ($n in 2, 1) {
    $p = @((State).press | Where-Object Tap -eq "Tap.Space { 0: $n }")[0]
    if ($p) { Click ($p.X - [int]($p.W / 2) + 6) $p.Y; Start-Sleep -Milliseconds 900 }
    Check "workspace $n by its number" (((State).seats | Where-Object Focus).Space -eq $n) (State).seats.Space
  }
  Loom workspace-2 500; Loom move-to-workspace-1 900
  $a = Front; Move-To 960 26; Wheel 120; Start-Sleep -Milliseconds 700; $b = Front; Wheel -120; Start-Sleep -Milliseconds 700
  Check 'the wheel over the middle walks the strip' ($a -ne $b -and (Front) -eq $a) "$a / $b / $(Front)"
  Move-To 1842 26; Wheel 120; Start-Sleep -Milliseconds 600; Check 'the wheel over the clock' ((Open-Now) -eq 'nothing') (Open-Now); Shot 'loud'
  $extra = Forms 'Doomed'; Start-Sleep 2
  $doomed = [Cert]::FindWindowW([NullString]::Value, 'Doomed')
  $p = Icons | Where-Object { [IntPtr](Id $_) -eq $doomed } | Select-Object -First 1
  if ($p) { Middle $p.X $p.Y; Start-Sleep -Seconds 1 }
  Check 'the middle button closes it' ($p -and -not [Cert]::IsWindowVisible($doomed)) "$([Cert]::IsWindowVisible($doomed))"
  Stop-Process $extra -ErrorAction SilentlyContinue; Start-Sleep 1
  foreach ($surface in 'search', 'clock', 'overview') {
    $a = Front
    Loom $surface 900
    $p = @(Icons | Where-Object { [IntPtr](Id $_) -ne [Cert]::GetForegroundWindow() })[0]
    if (-not $p) { continue }
    Click $p.X $p.Y; Start-Sleep -Milliseconds 1000
    Check "icon click with $surface open goes to the window" ((Open-Now) -eq 'nothing' -and [Cert]::GetForegroundWindow() -eq [IntPtr](Id $p)) "$(Open-Now) $(Front)"
    Ensure-Nothing
    Loom $surface 900
    $p = @((State).press | Where-Object Tap -eq 'Tap.Space { 0: 1 }')[0]
    if ($p) { Click ($p.X - [int]($p.W / 2) + 6) $p.Y; Start-Sleep -Milliseconds 1000 }
    Check "workspace number with $surface open" ((Open-Now) -eq $(if ($surface -eq 'overview') { 'overview' } else { 'nothing' })) (Open-Now)
    Ensure-Nothing
  }
  Loom pause 900
  $before = (State).seats | ForEach-Object { "$($_.Title) $($_.RX)" }
  $p = @(Icons)[0]; Click $p.X $p.Y; Start-Sleep -Milliseconds 900
  Check 'paused, an icon moves no window' ((((State).seats | ForEach-Object { "$($_.Title) $($_.RX)" }) -join ';') -eq ($before -join ';')) "$before -> $((State).seats | ForEach-Object { "$($_.Title) $($_.RX)" })"
  $p = @((State).press | Where-Object Tap -eq 'Tap.Menu')[0]; Click $p.X $p.Y; Start-Sleep -Milliseconds 900
  Check 'the sign of pause resumes' ((Open-Now) -eq 'nothing') (Open-Now)
  $p = @((State).press | Where-Object Tap -eq 'Tap.Menu')[0]; Click $p.X $p.Y; Start-Sleep -Milliseconds 900
  Check 'the mark opens the settings' ((Open-Now) -eq 'settings Page.Strip') (Open-Now); Ensure-Nothing
  Loom overview 900; $s = @((State).lines | Where-Object { $_ -match '^spot' })[0] -split ' '
  Click ([int]$s[2] + 30) ([int]$s[3] + 30); Start-Sleep -Milliseconds 900
  Check 'a window of the overview by click' ((Open-Now) -eq 'nothing' -and [Cert]::GetForegroundWindow() -eq [IntPtr][long]$s[1]) "$(Open-Now) $(Front)"
  Loom overview 900; $c = @((State).lines | Where-Object { $_ -match '^card 2' })[0] -split ' '
  if ($c) { Click ([int]$c[2] + 20) ([int]$c[3] + 20); Start-Sleep -Milliseconds 900; Check 'an empty workspace of the overview by click' ((Open-Now) -eq 'nothing' -and @((State).seats | Where-Object Focus).Count -eq 0) "$(Open-Now)"; Loom workspace-1 }
  "islands: $($script:good) ok, $($script:bad) failed so far"
}

"TOTAL: $($script:good) ok, $($script:bad) failed"
if ($script:late) { "late in the file: $($script:late -join " | ")" }
[Cert]::Report('answers while pressing everything')
[Cert]::Worst(25)
[Cert]::Stop()
Loom quit 2000
Stop-Process $forms -ErrorAction SilentlyContinue
