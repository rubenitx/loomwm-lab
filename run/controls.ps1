# Presses every control of every surface, with the mouse and with Tab and Enter, and opens every surface
# from every other one, on a real desktop nobody is working on. Needs the probe build (build.sh) and lib.ps1
# beside it as certify-lib.ps1. Runs the parts named: matrix settings shortcuts keyboard welcome clock search
# islands spaces yours strip programs light mouse looks about timer media answers glimpse.
param([string[]]$Part = @('matrix', 'settings', 'shortcuts', 'keyboard', 'welcome', 'clock', 'search', 'islands', 'spaces', 'yours', 'strip', 'programs', 'light', 'mouse', 'looks', 'about', 'timer', 'media', 'answers', 'glimpse'), [int]$From = 0, [int]$To = 999)
. ./certify-lib.ps1
$Part = @($Part | ForEach-Object { $_ -split ',' })
$script:bad = 0; $script:good = 0
function Check([string]$What, [bool]$Ok, $Seen = '') { [Cert]::Doing = "after $What"; if ($Ok) { $script:good++ } else {
    $script:bad++; "FAIL  $What   [$("$Seen" -replace '(?s)^(.{400}).+', '$1...')]"
    # What was there when it failed, to tell a fault of ours from one of the script.
    if ($script:note) { "      $($script:note)"; $script:note = '' }
    if ($script:bad -le 25) { Shot "fail-$($script:bad)"; "      open=$(Open-Now) $((State).hand) | file: $((File-Now) -replace "`r?`n", ' ')" }
  }
}
function File-Now { "$(Get-Content $Toml -Raw)" }
# A key under its own table: `focus` is one thing of the light and another of the mouse.
function Table([string]$Name) { if ((File-Now) -match ('(?ms)^\[' + [regex]::Escape($Name) + '\][ \t]*\r?$(.*?)(?=^\[|\z)')) { $Matches[1] } else { '' } }
function Has([string]$Path, [string]$Raw) { $t, $k = $Path.Split('.'); (Table $t) -match ('(?m)^\s*"?' + $k + '"?\s*=\s*' + [regex]::Escape($Raw) + '\s*(#.*)?\r?$') }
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
  # Past the end, as after what it was on went away, Tab starts again from the first.
  if ($at -ge $n) { Tap 0x09 12; $at = 0; Start-Sleep -Milliseconds 100 }
  $ahead = ($t.I - $at + $n) % $n
  if ($ahead -le $n / 2) { foreach ($i in 1..$ahead) { if ($ahead) { Tap 0x09 12 } } } else { Down 0x10; foreach ($i in 1..($n - $ahead)) { Tap 0x09 12 }; Up 0x10 }
  Start-Sleep -Milliseconds 300
  $now = (State).hand
  if ($now -notmatch "^hand Option\.Some \{ \w+: $($t.I) \}") { $script:note = "Tab did not get to $($t.I) from $at of $n`: $now"; return $false }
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
  $defaults = @{ 'layout.default_width' = '0.5'; 'layout.centering' = '"never"'; 'look.appearance' = '"auto"'; 'look.light' = '"app"'; 'look.focus' = '"thread"'; 'look.motion' = '1.0'; 'taskbar.style' = '"default"'; 'keys.mod' = '"alt"'; 'look.material' = '"solid"'; 'island.size' = '1.0'; 'island.hours' = '"auto"'; 'mouse.corner' = '"none"' }
  Loom settings 900
  foreach ($how in 'mouse', 'keys') {
    foreach ($page in 'Spaces', 'Island', 'Light', 'Shortcuts', 'Keyboard', 'Programs', 'General', 'About', 'Strip') {
      Check "tab $page by $how" ((Act $how "Tap.Show { 0: Page.$page }") -and (Open-Now) -eq "settings Page.$page") (Open-Now)
    }
    # A list scrolled to its end has rows out of sight behind the tabs: a click on a tab is for the tab.
    if ($how -eq 'mouse') {
      foreach ($page in 'Keyboard', 'Shortcuts', 'Island', 'Spaces') {
        foreach ($tab in 'Strip', 'Spaces', 'Island', 'Light', 'Shortcuts', 'Keyboard', 'Programs', 'General', 'About') {
          if ($tab -eq $page) { continue }
          Page-Now $page; Move-To 960 500; foreach ($i in 1..25) { Wheel -120 }; Start-Sleep -Milliseconds 600
          $did = By-Mouse "Tap.Show { 0: Page.$tab }"; $h = (State).hand
          Check "from the end of $page the tab $tab is the tab" ($did -and (Open-Now) -eq "settings Page.$tab" -and $h -notmatch 'recording Option\.Some|picking [1-9]') "$(Open-Now) $h"
        }
      }
    }
    foreach ($page in 'Strip', 'Island', 'Light', 'General', 'Keyboard', 'Shortcuts') {
      Page-Now $page
      Check "on $page by $how before its options" ((Open-Now) -eq "settings Page.$page") (Open-Now)
      $puts = @((State).tab | Where-Object Tap -match '^Tap\.Put ')
      $paths = @($puts | ForEach-Object { if ($_.Tap -match 'path: ([\w.]+),') { $Matches[1] } } | Select-Object -Unique | Where-Object { $_ -ne 'layout.widths' })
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
        $p = Find-Press $gap; Click ($p.X - [int]($p.W / 2) + [int]($p.W * 61 / 190)) $p.Y; Start-Sleep -Milliseconds 700
        Check 'gap slider clicked' (Has 'layout.gap' '12') (File-Now)
      }
    }
    Page-Now 'General'
    $was = Autostart-On
    foreach ($i in 1, 2) {
      $t = @((State).tab | Where-Object Tap -match '^Tap\.Autostart')[0].Tap
      $did = Act $how $t; Check "autostart press $i by $how" ($did -and (Autostart-On) -eq ($(if ($i -eq 1) { -not $was } else { $was }))) (Autostart-On)
    }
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
  Check 'all the commands are listed' ($records.Count -eq 63) $records.Count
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
  $steps = 'Hello', 'Open', 'Walk', 'Carry', 'Width', 'Down', 'Undo', 'Find', 'Light', 'Done'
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
    foreach ($i in 0..8) {
      $step = $steps[$i + 1]
      switch ($how) { 'mouse' { [void](By-Mouse 'Tap.Next { 0: 1 }') } 'keys' { [void](By-Keys 'Tap.Next { 0: 1 }') } 'enter' { Tap 0x0D; Start-Sleep -Milliseconds 700 } 'arrows' { Tap 0x27; Start-Sleep -Milliseconds 700 } }
      Check "welcome on to $step by $how" ((Open-Now) -eq "welcome Step.$step") (Open-Now)
      if ($step -in 'Walk', 'Carry') { Chord @(0x12) 0x25; Start-Sleep -Milliseconds 400; Chord @(0x12, 0x10) 0x27; Start-Sleep -Milliseconds 400; Check "practising stays in $step by $how" ((Open-Now) -eq "welcome Step.$step") (Open-Now) }
      if ($step -eq 'Undo') { Chord @(0x12, 0x10) 0x5A; Start-Sleep -Milliseconds 500; Chord @(0x12, 0x10) 0x59; Start-Sleep -Milliseconds 500; Check "undoing is practised on the drawing by $how" ((Open-Now) -eq 'welcome Step.Undo') (Open-Now) }
      if ($step -eq 'Find') { Chord @(0x12) 0x20; Start-Sleep -Milliseconds 700; Check "the search of the welcome is on the drawing by $how" ((Open-Now) -eq 'welcome Step.Find') (Open-Now); Chord @(0x12) 0x20; Start-Sleep -Milliseconds 500 }
      if ($how -in 'mouse', 'keys') {
        foreach ($t in @((State).press | Where-Object Tap -match '^Tap\.(Try|Another)' | ForEach-Object Tap | Select-Object -Unique)) { [void](By-Mouse $t); Check "$step pressed $t" ((Open-Now) -eq "welcome Step.$step") (Open-Now) }
        Choices $how $step
      }
    }
    if ($how -in 'mouse', 'keys') {
      foreach ($i in 8..0) {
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
  Type-It 'zzqqx'; $f = @((State).found); Check 'what nothing is called leaves only the web' ($f.Count -eq 1 -and $f[0].Hit -eq 'Hit.Web' -and $f[0].Title -match 'zzqqx') (($f | ForEach-Object { "$($_.Hit) $($_.Title)" }) -join ', '); Ensure-Nothing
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
    $want = switch -regex ($name) { '^settings$' { '^settings' } '^clock$' { '^clock' } '^welcome$' { '^welcome' } '^overview$' { '^overview' } '^about$' { '^settings Page.About' } '^pause$' { '^nothing paused' } default { '^nothing$' } }
    if ($name -eq 'close') { Check 'action close: nothing open' ($open -eq 'nothing') $open } else { Check "action $name does it" ($open -match $want) $open }
    if ($name -eq 'pause') { Loom pause 900 }
    # What these leave behind would be in the way of the next.
    if ($name -eq 'follow') { Loom follow 500; Loom float 500 }
    if ($name -eq 'dim') { Loom dim 500 }
    if ($name -eq 'tabs') { Loom tabs 500 }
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

# ---------------------------------------------------------------- what 0.4 added

# The tap of the probe that fits `re`, as it is written, on screen or further down the list.
function Tap-Like([string]$re) {
  $s = State
  $t = @($s.tab | Where-Object Tap -match $re)
  if ($t) { return $t[0].Tap }
  $p = @($s.press | Where-Object Tap -match $re)
  if ($p) { $p[0].Tap }
}
# Presses what fits `re`, by `How`: mouse or keys.
function Like([string]$How, [string]$re) {
  $t = Tap-Like $re
  if (-not $t) { $script:note = "nothing like $re"; return $false }
  Act $How $t
}
function Type-In([string]$t) { [System.Windows.Forms.SendKeys]::SendWait(($t -replace '([+^%~(){}\[\]])', '{$1}')); Start-Sleep -Milliseconds 900 }
function Fresh($settings = '[look]') { Ensure-Nothing; Set-Content $Toml $settings; Start-Sleep -Milliseconds 1500 }
function Restart-Loom($settings = '[look]') { Loomc quit | Out-Null; Start-Sleep 2; Start-Loom $settings }
function Seats { @((State).seats) }
function Focus-Seat { Seats | Where-Object Focus | Select-Object -First 1 }
function Places { (Seats | Sort-Object Title | ForEach-Object { "$($_.Title):w$($_.Space) $($_.X),$($_.Y) $($_.W)x$($_.H)" }) -join '; ' }
function Go-Page([string]$Page) { if ((Open-Now) -notmatch '^settings') { Loom settings 900 }; Page-Now $Page }
# A piece of the screen as one number, to tell whether it is drawn otherwise.
function Print-Of([int]$x, [int]$y, [int]$w, [int]$h) {
  $i = New-Object System.Drawing.Bitmap $w, $h; $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($x, $y, 0, 0, $i.Size)
  $m = New-Object IO.MemoryStream; $i.Save($m, [System.Drawing.Imaging.ImageFormat]::Bmp); $g.Dispose(); $i.Dispose()
  [Convert]::ToBase64String([Security.Cryptography.MD5]::Create().ComputeHash($m.ToArray()))
}
function Bright([int]$x, [int]$y) {
  $i = New-Object System.Drawing.Bitmap 1, 1; $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($x, $y, 0, 0, $i.Size)
  $c = $i.GetPixel(0, 0); $g.Dispose(); $i.Dispose(); [int](($c.R + $c.G + $c.B) / 3)
}

if ($Part -contains 'spaces') {
  '=== the page of workspaces'
  Fresh
  $pictures = @()
  foreach ($how in 'mouse', 'keys') {
    Go-Page 'Spaces'
    $n = if ($how -eq 'mouse') { 2 } else { 3 }
    foreach ($k in 1..9) {
      $did = Like $how "Yours\.Choose \{ 0: $k \}"
      Check "workspace $k chosen by $how" ($did -and (Open-Now) -eq 'settings Page.Spaces') (Open-Now)
      if ($k -eq 1 -and $how -eq 'keys') { break }
    }
    [void](Like $how "Yours\.Choose \{ 0: $n \}")
    $did = Like $how 'Yours\.Name\b'; Type-In "Box $how"; Tap 0x0D; Start-Sleep -Milliseconds 700
    Check "named by $how" ($did -and (Becomes { (File-Now) -match "(?s)number = $n\s*name = .Box $how." } 'name')) ((File-Now) -replace "`r?`n", ' | ')
    [void](Like $how 'Yours\.Name\b'); Tap 0x08; Tap 0x1B; Start-Sleep -Milliseconds 700
    Check "a letter rubbed out, Esc leaves the name by $how" ((Open-Now) -eq 'settings Page.Spaces' -and (File-Now) -match "name = .Box $($how.Substring(0, $how.Length - 1)).") "$(Open-Now) $((File-Now) -replace "`r?`n", ' | ')"
    if (-not $pictures) { $pictures = @((State).tab | Where-Object Tap -match 'Yours\.Picture' | ForEach-Object Tap) }
    Check "22 pictures and none" ($pictures.Count -eq 23) $pictures.Count
    $some = if ($how -eq 'mouse') { @($pictures | Select-Object -Skip 1) + $pictures[0] } else { @($pictures[1], $pictures[12], $pictures[0]) }
    foreach ($t in $some) {
      $null = $t -match 'Picture \{ 0: "?(\w*)"? \}'; $pic = $Matches[1]
      $did = Act $how $t
      $ok = if ($pic) { Becomes { (File-Now) -match "(?s)number = $n\b[^\[]*icon = .$pic." } 'icon' } else { Becomes { (File-Now) -notmatch "icon = .\w" } 'no icon' }
      Check "picture '$pic' by $how" ($did -and $ok) ((File-Now) -replace "`r?`n", ' | ')
    }
    # A program of the desk opens there, and no more.
    $did = Like $how 'Yours\.Plus'
    $put = Tap-Like 'Yours\.Put \{ 0: 0 '
    Check "plus shows the programs of the desk by $how" ($did -and $put) ((State).tab | ForEach-Object Tap)
    if ($put) { $did = Act $how $put; Check "a program opens there by $how" ($did -and (Becomes { (File-Now) -match "space = $n" } 'rule')) ((File-Now) -replace "`r?`n", ' | ') }
    $did = Like $how 'Yours\.Take'
    Check "and no more by $how" ($did -and (Becomes { (File-Now) -notmatch "space = $n" } 'taken')) ((File-Now) -replace "`r?`n", ' | ')
    $a = Like $how 'Yours\.Plus'; $h = (State).hand; $did = Like $how 'Yours\.Plus'
    if (-not $a -or (Tap-Like 'Yours\.Put ')) { $script:note = "first=$a $h then=$did $($script:note)" }
    Check "plus again closes the choice by $how" ($did -and -not (Tap-Like 'Yours\.Put ')) ''
    Shot "spaces-$how"
    # Open them: a program that is not open, and wants this workspace.
    Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force
    Add-Content $Toml "`n[[rule]]`napp = `"notepad.exe`"`nspace = 5`nopen = `"notepad.exe`""
    Start-Sleep -Seconds 2; Go-Page 'Spaces'; [void](Like $how 'Yours\.Choose \{ 0: 5 \}')
    $did = Like $how 'Yours\.OpenThem'; Start-Sleep -Seconds 5
    $np = @(Seats | Where-Object Title -match 'Notepad')
    Check "open them by $how" ($did -and $np.Count -ge 1 -and $np[0].Space -eq 5) "$(Places)"
    Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force
    Ensure-Nothing; Loom workspace-1 700
  }
  Loom workspace-2 900; Shot 'spaces-island'; Loom workspace-1 700
  # Opening them when the computer starts is only asked where something opens.
  Fresh; Go-Page 'Spaces'; [void](By-Mouse (Tap-Like 'Yours\.Choose \{ 0: 6 \}'))
  Check 'where nothing opens there is no switch for signing in' (-not (Tap-Like 'Yours\.AtLogin')) ''
  Set-Content $Toml "[[rule]]`napp = `"notepad.exe`"`nspace = 6`nopen = `"notepad.exe`""; Start-Sleep 2
  foreach ($how in 'mouse', 'keys') {
    Go-Page 'Spaces'; [void](Like $how 'Yours\.Choose \{ 0: 6 \}')
    $did = Like $how 'Yours\.AtLogin \{ 0: true'
    Check "opened at signing in, on by $how" ($did -and (Becomes { (File-Now) -match '(?s)number = 6\b[^\[]*open_at_login = true' } 'login')) ((File-Now) -replace "`r?`n", ' | ')
    Shot "spaces-login-$how"
    $did = Like $how 'Yours\.AtLogin \{ 0: false'
    Check "and off by $how" ($did -and (Becomes { (File-Now) -notmatch 'open_at_login' } 'no login')) ((File-Now) -replace "`r?`n", ' | ')
  }
  Fresh; Go-Page 'Spaces'
  function Card([int]$n) { $p = Find-Press (Tap-Like "Yours\.Choose \{ 0: $n \}"); Print-Of ($p.X - [int]($p.W / 2) + 10) ($p.Y - 40) ($p.W - 20) 60 }
  $empty = Card 7; $eight = Card 8
  Ensure-Nothing; Loom focus-first 500; Loom move-to-workspace-7 900; Loom workspace-1 900; Go-Page 'Spaces'; Start-Sleep 1
  Check 'the card of a workspace shows its desk' ((Card 7) -ne $empty -and (Card 8) -eq $eight) ''
  Shot 'spaces-live'
  Ensure-Nothing; Loom workspace-7 700; Loom move-to-workspace-1 900
  # Which monitor a workspace is on is only asked when there is more than one.
  Ensure-Nothing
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
  Add-Monitors '1920x1080','1920x1080'; Start-Sleep -Seconds 5
  Fresh
  foreach ($how in 'mouse', 'keys') {
    Go-Page 'Spaces'; [void](Like $how 'Yours\.Choose \{ 0: 4 \}')
    $did = Like $how 'Yours\.Here \{ 0: true'
    Check "always on this monitor by $how" ($did -and (Becomes { (File-Now) -match '(?s)number = 4.{0,80}monitor = .+\S' } 'monitor')) ((File-Now) -replace "`r?`n", ' | ')
    $did = Like $how 'Yours\.Here \{ 0: false'
    Check "on any again by $how" ($did -and (Becomes { (File-Now) -notmatch 'monitor = .\\' } 'any')) ((File-Now) -replace "`r?`n", ' | ')
    Shot "spaces-monitor-$how"; Ensure-Nothing
  }
  "spaces: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'yours') {
  '=== yours'
  Fresh
  $keys = @{ mouse = 0x55; keys = 0x4A }
  foreach ($how in 'mouse', 'keys') {
    foreach ($what in @(@('search', 'paint', 'mspaint', 'Paint'), @('address', 'github.com', 'https://github.com', ''), @('path', 'C:\Windows\Web', 'C:\\\\?Windows\\\\?Web', 'Web'))) {
      Get-Process mspaint, msedge -ErrorAction SilentlyContinue | Stop-Process -Force
      Set-Content $Toml '[look]'; Start-Sleep 1
      Go-Page 'Shortcuts'
      $did = Like $how 'Yours\.Add'
      Start-Sleep -Milliseconds 800; Type-In $what[1]; Start-Sleep 1
      if ($how -eq 'mouse') { $p = Find-Press (Tap-Like 'Yours\.Pick \{ 0: 0 \}'); if ($p) { Click $p.X $p.Y; Start-Sleep -Milliseconds 900 } } else { Tap 0x0D; Start-Sleep -Milliseconds 900 }
      Check "$($what[0]) chosen by $how waits for its keys" ($did -and (State).hand -match 'recording Option\.Some') (State).hand
      Chord @(0x12, 0x10) $keys[$how]; Start-Sleep -Milliseconds 900
      Check "$($what[0]) added by $how" ((Becomes { (File-Now) -match "(?s)\[\[open\]\].*$($what[2])" } 'open') -and (File-Now) -match 'keys = .mod\+shift\+') ((File-Now) -replace "`r?`n", ' | ')
      Shot "yours-$($what[0])-$how"
      if ($what[3]) {
        Ensure-Nothing; Chord @(0x12, 0x10) $keys[$how]; Start-Sleep -Seconds 5
        Check "$($what[0]): its keys open it ($how)" (@(Seats | Where-Object Title -match $what[3]).Count -ge 1) "$(Front) / $(Places)"
        Get-Process mspaint -ErrorAction SilentlyContinue | Stop-Process -Force
        Start-Sleep 1; Go-Page 'Shortcuts'
      }
      $did = Like $how 'Record \{ 0: Command\.Open \{ 0: 1 \}'; Chord @(0x12, 0x10) 0x49; Start-Sleep -Milliseconds 900
      Check "$($what[0]) takes other keys by $how" ($did -and (Becomes { (File-Now) -match 'keys = .mod\+shift\+i' } 'rekey')) ((File-Now) -replace "`r?`n", ' | ')
      $did = Like $how 'Yours\.Forget \{ 0: 1 \}'
      Check "$($what[0]) taken away by $how" ($did -and (Becomes { (File-Now) -notmatch '\[\[open\]\]' } 'forget')) ((File-Now) -replace "`r?`n", ' | ')
    }
    $did = Like $how 'Yours\.Add'; Start-Sleep 1; Tap 0x1B; Start-Sleep -Milliseconds 700
    Check "Esc goes back one step ($how)" ($did -and (Open-Now) -eq 'settings Page.Shortcuts' -and (Tap-Like 'Yours\.Add')) (Open-Now)
    Ensure-Nothing
  }
  "yours: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'strip') {
  '=== margin and widths'
  Fresh
  Go-Page 'Strip'
  $edge = Tap-Like 'Slider\.Edge'
  $p = Find-Press $edge
  Move-To $p.X $p.Y; Start-Sleep -Milliseconds 100; Button 2; Move-To ($p.X + 250) $p.Y; Button 4; Start-Sleep -Milliseconds 900
  Check 'margin dragged to its end' (Has 'layout.edge' '80') (Table 'layout')
  Check 'and the windows leave that much' (@(Seats | Where-Object { $_.Shown -and $_.X -eq 80 }).Count -ge 1) (Places)
  [void](By-Keys $edge); Tap 0x25; Tap 0x25; Start-Sleep -Milliseconds 700
  Check 'margin by arrows' (Has 'layout.edge' '78') (Table 'layout')
  $p = Find-Press $edge; Click ($p.X - [int]($p.W / 2) + 2) $p.Y; Start-Sleep -Milliseconds 700
  Check 'margin clicked at its start' ((Has 'layout.edge' '0') -and @(Seats | Where-Object { $_.Shown -and $_.X -eq 0 }).Count -ge 1) "$(Table 'layout') $(Places)"
  function Chips { @((State).tab | Where-Object Tap -match 'path: layout\.widths,' | ForEach-Object Tap) }
  function Listed { if ((Table 'layout') -match 'widths = \[([^\]]*)\]') { @($Matches[1] -split ',' | ForEach-Object { [double]$_.Trim() }) } }
  foreach ($how in 'mouse', 'keys') {
    Set-Content $Toml '[look]'; Start-Sleep 1; Go-Page 'Strip'
    Check "six widths ($how)" (@(Chips).Count -eq 6) (Chips)
    # Each on or off, one after another: the chip says the whole list.
    foreach ($i in 0..5) {
      $t = (Chips)[$i]; $null = $t -match 'raw: \[(.*)\] \}'; $want = "$($Matches[1])"
      $did = Act $how $t
      Check "width chip $i by $how writes [$want]" ($did -and (Becomes { (Table 'layout').Contains("widths = [$want]") } 'widths')) (Table 'layout')
    }
    # Down to one, which stays.
    foreach ($k in 1..6) { $on = @(Listed); if ($on.Count -le 1) { break }; $t = @(Chips | Where-Object { $_ -match 'raw: \[(.*)\] \}' -and @($Matches[1] -split ',').Count -eq $on.Count - 1 })[0]; [void](Act $how $t) }
    $last = @(Listed)
    Check "down to the last width ($how), which has nothing to press" ($last.Count -eq 1 -and @(Chips).Count -eq 5) "$last / $(Chips)"
  }
  Set-Content $Toml "[layout]`nwidths = [0.25, 0.75]`nsolo = false"; Start-Sleep 2; Ensure-Nothing
  Loom focus-first 700
  $seen = foreach ($i in 1..4) { Loom width-next 900; [Math]::Round((Focus-Seat).W / 1920.0, 2) }
  Check 'next width goes through the ones chosen only' (@($seen | Where-Object { [Math]::Abs($_ - 0.25) -lt 0.03 -or [Math]::Abs($_ - 0.75) -lt 0.03 }).Count -eq 4 -and @($seen | Select-Object -Unique).Count -eq 2) "$seen"
  Fresh
  "strip: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'programs') {
  '=== how wide each program opens'
  Fresh "[layout]`nsolo = false"
  Go-Page 'Programs'
  foreach ($how in 'mouse', 'keys') {
    foreach ($pick in @(@('Option\.Some \{ value: 0\.3333 \}', 0.3333), @('Option\.Some \{ value: 0\.5 \}', 0.5), @('Option\.Some \{ value: 0\.6667 \}', 0.6667), @('Option\.Some \{ value: 1(\.0)? \}', 1.0), @('Option\.None', 0.5))) {
      $did = Like $how "Tap\.Widen \{ app: powershell\.exe, share: $($pick[0])"
      Start-Sleep -Milliseconds 700
      $w = @(Seats | Where-Object Title -match '^C' | ForEach-Object { [Math]::Round($_.W / 1920.0, 2) })
      Check "programs of $($pick[1]) by $how" ($did -and @($w | Where-Object { [Math]::Abs($_ - $pick[1]) -lt 0.03 }).Count -eq 3) "$w / $((File-Now) -replace "`r?`n", ' | ')"
    }
  }
  Shot 'programs'
  Fresh
  "programs: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'light') {
  '=== the focus, the wheel and the hues'
  Fresh "[layout]`nsolo = false"
  Loom focus-first 700
  $other = Seats | Where-Object { $_.Shown -and -not $_.Focus } | Select-Object -First 1
  $px = $other.RX + [int]($other.RW / 2); $py = $other.RY + $other.RH - 60
  $lit = Bright $px $py
  Go-Page 'Light'
  $dim = Tap-Like 'Slider\.Dim'
  $p = Find-Press $dim
  Move-To $p.X $p.Y; Start-Sleep -Milliseconds 100; Button 2; Move-To ($p.X + 200) $p.Y; Button 4; Start-Sleep -Milliseconds 900
  Check 'focus dragged to its end' (Has 'look.dim' '70') (Table 'look')
  Ensure-Nothing; Loom focus-first 900
  $dark = Bright $px $py; Shot 'dim-70'
  Check 'and the rest is dark' ($dark -lt $lit * 0.55) "$lit -> $dark"
  Go-Page 'Light'; [void](By-Keys $dim); Tap 0x25; Tap 0x25; Start-Sleep -Milliseconds 700
  Check 'focus by arrows, five at a time' (Has 'look.dim' '60') (Table 'look')
  $p = Find-Press $dim; Click ($p.X - [int]($p.W / 2) + 2) $p.Y; Start-Sleep -Milliseconds 900
  Ensure-Nothing; Loom focus-first 900
  Check 'focus clicked back to nothing, and all is lit' ((Has 'look.dim' '0') -and [Math]::Abs((Bright $px $py) - $lit) -le 4) "$(Table 'look') $(Bright $px $py) of $lit"
  Loom dim 900; Check 'the command dim darkens' ((Bright $px $py) -lt $lit * 0.8) "$(Bright $px $py) of $lit"
  Loom dim 900; Check 'and undoes it' ([Math]::Abs((Bright $px $py) - $lit) -le 4) "$(Bright $px $py) of $lit"
  foreach ($how in 'mouse', 'keys') {
    Set-Content $Toml '[look]'; Start-Sleep 1; Go-Page 'Light'
    $did = Like $how 'Tap\.Hues'
    $line = Tap-Like 'Slider\.Hue'
    Check "the wheel opens the line of hues by $how" ($did -and $line) ''
    if ($line) {
      if ($how -eq 'mouse') {
        $p = Find-Press $line; Click ($p.X) $p.Y; Start-Sleep -Milliseconds 900; $a = Table 'look'
        Check 'a hue clicked is written' ($a -match 'light = "#[0-9a-f]{6}"') $a
        Move-To $p.X $p.Y; Button 2; Move-To ($p.X - 60) $p.Y; Button 4; Start-Sleep -Milliseconds 900
        Check 'dragged along, another' ((Table 'look') -match 'light = "#' -and (Table 'look') -ne $a) "$a / $(Table 'look')"
      } else {
        [void](By-Keys $line); $a = Table 'look'; Tap 0x27; Tap 0x27; Tap 0x27; Start-Sleep -Milliseconds 900
        Check 'the arrows go along the hues' ((Table 'look') -match 'light = "#' -and (Table 'look') -ne $a) "$a / $(Table 'look')"
      }
      Shot "hues-$how"
    }
    $did = Like $how 'Tap\.Hues'
    Check "the wheel closes it by $how" ($did -and -not (Tap-Like 'Slider\.Hue')) ''
  }
  # A picture of one strong colour: what is drawn in the light turns to it.
  Add-Type -Namespace L -Name W -MemberDefinition '[DllImport("user32.dll", CharSet=CharSet.Unicode, EntryPoint="SystemParametersInfoW")] public static extern bool Spi(uint what, uint a, string v, uint f);'
  $old = (Get-ItemProperty 'HKCU:\Control Panel\Desktop').Wallpaper
  $pic = "$env:TEMP\green.bmp"; $i = New-Object System.Drawing.Bitmap 64, 64; $g = [System.Drawing.Graphics]::FromImage($i); $g.Clear([System.Drawing.Color]::FromArgb(0, 200, 60)); $i.Save($pic, [System.Drawing.Imaging.ImageFormat]::Bmp); $g.Dispose(); $i.Dispose()
  [void][L.W]::Spi(20, 0, $pic, 3)
  function Greens {
    $i = New-Object System.Drawing.Bitmap 1920, 1080; $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen(0, 0, 0, 0, $i.Size)
    $n = 0; foreach ($y in 0..1079) { if ($y -gt 70 -and $y % 2) { continue }; for ($x = 0; $x -lt 1920; $x += 2) { $c = $i.GetPixel($x, $y); if ($c.G -gt 110 -and $c.G - $c.R -gt 50 -and $c.G - $c.B -gt 20) { $n++ } } }
    $g.Dispose(); $i.Dispose(); $n
  }
  foreach ($how in 'mouse', 'keys') {
    Restart-Loom "[look]`nappearance = `"dark`""; Loom focus-first 900; Start-Sleep 2; $plain = Greens; Shot "wall-before-$how"
    Go-Page 'Light'
    $did = Like $how 'Put \{ path: look\.light, raw: "wallpaper"'
    Check "the colour of the desktop picture chosen by $how" ($did -and (Becomes { Has 'look.light' '"wallpaper"' } 'wallpaper')) (Table 'look')
    Shot "wall-page-$how"; Ensure-Nothing; Loom focus-first 900; Start-Sleep 2; $green = Greens; Shot "wall-after-$how"
    Check "and the light takes it ($how)" ($green -gt $plain + 40) "$plain -> $green"
    Go-Page 'Light'; [void](Like $how 'Put \{ path: look\.light, raw: "app"')
    Ensure-Nothing; Loom focus-first 900; Start-Sleep 2
    Check "automatic gives each program its own again ($how)" ((Greens) -lt $plain + 40) "$plain -> $(Greens)"
  }
  [void][L.W]::Spi(20, 0, "$old", 3)
  Fresh
  "light: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'mouse') {
  '=== the mouse and the two taps'
  Add-Type -Namespace S -Name W -MemberDefinition '[DllImport("user32.dll", EntryPoint="SystemParametersInfoW")] public static extern bool Spi(uint what, uint a, ref uint v, uint f); [DllImport("user32.dll")] public static extern bool GetCursorPos(int[] p);'
  function Tracking { [uint32]$v = 0; [void][S.W]::Spi(0x1000, 0, [ref]$v, 0); $v }
  function Pointer { $p = [int[]]::new(2); [void][S.W]::GetCursorPos($p); $p }
  Fresh "[layout]`nsolo = false"
  $answers = @(@('Option.None', '"none"', '^nothing'), @('Option.Some { value: Command.Search }', '"search"', '^search'), @('Option.Some { value: Command.Overview }', '"overview"', '^overview'), @('Option.Some { value: Command.Settings }', '"settings"', '^settings'), @('Option.Some { value: Command.SpaceBack }', '', ''))
  foreach ($how in 'mouse', 'keys') {
    Fresh "[layout]`nsolo = false"
    foreach ($path in 'mouse.focus', 'mouse.follow', 'input.natural_scroll') {
      Go-Page 'Keyboard'
      $did = Like $how "Put \{ path: $([regex]::Escape($path)), raw: true"
      Check "$path on by $how" ($did -and (Becomes { Has $path 'true' } $path)) ((File-Now) -replace "`r?`n", ' | ')
      Ensure-Nothing; Start-Sleep 1
      if ($path -eq 'mouse.focus') {
        Loom focus-first 700; $t = Seats | Where-Object { $_.Shown -and -not $_.Focus } | Select-Object -First 1
        # From the window that has it: Windows hands it over when the pointer comes onto another.
        $f = Focus-Seat; Move-To ($f.RX + 100) ($f.RY + 200); Start-Sleep -Milliseconds 900; Move-To ($t.RX + 100) ($t.RY + 200); Start-Sleep -Milliseconds 100; Move-To ($t.RX + 160) ($t.RY + 240); Start-Sleep -Milliseconds 900
        Check "the keyboard follows the mouse ($how)" ((Front) -eq $t.Title -and (Tracking) -eq 1) "$(Front), pointer on $($t.Title), tracking $(Tracking)"
      }
      if ($path -eq 'mouse.follow') {
        Loom focus-first 700; Move-To 960 1060; Chord @(0x12) 0x27; Start-Sleep -Milliseconds 900; $f = Focus-Seat; $c = Pointer
        Check "the mouse follows the keyboard ($how)" ($c[0] -ge $f.RX -and $c[0] -lt $f.RX + $f.RW -and $c[1] -ge $f.RY -and $c[1] -lt $f.RY + $f.RH) "pointer $c, window $($f.RX),$($f.RY) $($f.RW)x$($f.RH)"
      }
      Go-Page 'Keyboard'
      $did = Like $how "Put \{ path: $([regex]::Escape($path)), raw: false"
      Check "$path off by $how" ($did -and (Becomes { Has $path 'false' } $path)) ((File-Now) -replace "`r?`n", ' | ')
      if ($path -eq 'mouse.focus') { Start-Sleep 1; Check "and Windows is as it was ($how)" ((Tracking) -eq 0) (Tracking) }
    }
    # A window on workspace 2, so that going back to it is seen.
    Ensure-Nothing; Loom focus-first 700; Loom move-to-workspace-2 900; Loom workspace-1 900
    # The corner and the two taps of each modifier: each answer chosen, and what it does.
    foreach ($who in @(@('corner', 0), @('Ctrl', 0xA2), @('Alt', 0xA4), @('Shift', 0xA0))) {
      foreach ($k in 1, 2, 3, 4, 0) {
        $a = $answers[$k]
        if ($who[0] -eq 'corner' -and $k -eq 4) { continue }
        Ensure-Nothing; Go-Page 'Keyboard'
        $re = if ($who[0] -eq 'corner') { "Put \{ path: mouse\.corner, raw: $($a[1])" } else {
          $mods = @{ Ctrl = 'MOD_CTRL'; Alt = 'MOD_ALT'; Shift = 'MOD_SHIFT' }
          "TapTwice \{ mods: $(@{ Alt = 1; Ctrl = 2; Shift = 4 }[$who[0]]), does: $([regex]::Escape($a[0])) \}"
        }
        $did = Like $how $re
        Check "$($who[0]) does '$($a[0])' chosen by $how" $did (@((State).tab | Where-Object Tap -match 'TapTwice|mouse\.corner' | ForEach-Object Tap) -join ' ; ')
        Ensure-Nothing; Loom workspace-2 700; Loom workspace-1 900
        Move-To 700 500; Start-Sleep -Milliseconds 500
        if ($who[0] -eq 'corner') { Move-To 400 300; Move-To 0 0 } else { Tap $who[1]; Tap $who[1] }
        Start-Sleep -Milliseconds 900
        $open = Open-Now
        if ($k -eq 4) { Check "$($who[0]) twice goes to the last workspace ($how)" ((Focus-Seat).Space -eq 2) "$(Places)"; Loom workspace-1 700 }
        else { Check "$($who[0]) does '$($a[0])' ($how)" ($open -match $a[2]) "$open" }
        Move-To 700 500
      }
    }
    Ensure-Nothing; Loom workspace-2 700; Loom move-to-workspace-1 900
  }
  Go-Page 'Keyboard'; Shot 'mouse-page'
  Fresh
  "mouse: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'looks') {
  '=== what the options of the islands do'
  Fresh "[layout]`nsolo = false"
  function Top-Of { @(Seats | Where-Object Shown)[0].Y }
  function Island-Put([string]$how, [string]$path, [string]$raw) {
    Go-Page 'Island'
    $did = Like $how "Put \{ path: $([regex]::Escape($path)), raw: $([regex]::Escape($raw)) \}"
    Check "$path = $raw by $how" ($did -and (Becomes { Has $path $raw } $path)) ((File-Now) -replace "`r?`n", ' | ')
    Ensure-Nothing; Move-To 960 600; Start-Sleep -Seconds 3
  }
  foreach ($how in 'mouse', 'keys') {
    Set-Content $Toml "[layout]`nsolo = false"; Start-Sleep 2; Loom focus-first 700
    $normal = Top-Of
    Island-Put $how 'island.size' '1.2'; $large = Top-Of; Shot "size-large-$how"
    Island-Put $how 'island.size' '0.85'; $small = Top-Of; Shot "size-small-$how"
    Island-Put $how 'island.size' '1.0'
    Check "the windows make room for their size ($how)" ($large -gt $normal -and $small -lt $normal -and (Top-Of) -eq $normal) "$small $normal $large"
    Island-Put $how 'island.hide' 'true'; $gone = Top-Of
    $away = Print-Of 1500 0 420 52
    Move-To 960 0; Start-Sleep -Milliseconds 1200; $back = Print-Of 1500 0 420 52; Shot "hidden-back-$how"; Move-To 960 600
    Check "hidden, the windows take their room and the edge brings them back ($how)" ($gone -lt $normal -and $away -ne $back) "top $normal -> $gone"
    Island-Put $how 'island.hide' 'false'
    Check "shown again ($how)" ((Top-Of) -eq $normal) (Top-Of)
    foreach ($o in @(@('island.title', 'false', 'true', 0, 0, 700), @('island.clock', 'false', 'true', 1500, 0, 420), @('island.processor', 'true', 'false', 1500, 0, 420), @('island.seconds', 'true', 'false', 1500, 0, 420), @('island.hours', '"12"', '"auto"', 1500, 0, 420), @('look.appearance', '"light"', '"dark"', 1500, 0, 420))) {
      Loom focus-first 500
      if ($o[0] -eq 'island.hours') { Island-Put $how 'island.hours' '"24"' }
      if ($o[0] -eq 'look.appearance') { Island-Put $how $o[0] '"dark"' }
      $was = Print-Of $o[3] $o[4] $o[5] 52
      Island-Put $how $o[0] $o[1]
      $now = Print-Of $o[3] $o[4] $o[5] 52; Shot "island-$($o[0] -replace '\.', '-')-$how"
      Check "$($o[0]) changes the islands ($how)" ($was -ne $now) ''
      Island-Put $how $o[0] $o[2]
    }
    # 12 hours and 24 hours differ at any time of day only by their letters.
    Island-Put $how 'look.material' '"glass"'; Shot "glass-$how"; Island-Put $how 'look.material' '"solid"'
  }
  # A window that follows wears a pin, is on every workspace, and its icon takes you to it.
  Fresh "[layout]`nsolo = false"; Loom focus-first 700; $who = (Focus-Seat).Title
  Loom follow 900; Loom workspace-3 900; Shot 'follow'
  $s = @(Seats | Where-Object Title -eq $who)[0]
  Check 'the window that follows is on the next workspace' ($s.Shown -and $s.Space -eq 3) (Places)
  $id = [long][Cert]::FindWindowW([NullString]::Value, $who)
  $p = @((State).press | Where-Object Tap -eq "Tap.Window { 0: $id }")[0]
  if ($p) { Click $p.X $p.Y; Start-Sleep -Milliseconds 900 }
  Check 'its icon gives it the keyboard' ((Front) -eq $who) "$(Front), wanted $who"
  Loom follow 700; Loom float 700; Loom move-to-workspace-1 900
  Fresh
  "looks: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'about') {
  '=== about'
  Ensure-Nothing
  $rel = "$env:TEMP\rel"; New-Item -ItemType Directory -Force $rel | Out-Null
  Set-Content "$rel\mode.txt" 'same'; Remove-Item "$rel\server.log" -ErrorAction SilentlyContinue
  Set-Content "$rel\server.ps1" @'
param($rel)
$l = New-Object System.Net.HttpListener; $l.Prefixes.Add('http://localhost:8765/'); $l.Start()
while ($true) {
  $c = $l.GetContext(); $mode = (Get-Content "$rel\mode.txt").Trim()
  Add-Content "$rel\server.log" "$mode $($c.Request.Url.AbsolutePath)"
  $v = if ($mode -eq 'same') { 'v0.3.0' } else { 'v9.9.9' }
  $json = @{ tag_name = $v; body = "- The search answers sums.`n- Undo and redo."; assets = @(@{ name = 'loomwm-windows-x64.zip'; browser_download_url = 'http://localhost:8765/x.zip' }, @{ name = 'SHA256SUMS.txt'; browser_download_url = 'http://localhost:8765/SHA256SUMS.txt' }) } | ConvertTo-Json -Depth 5
  $bytes = [Text.Encoding]::UTF8.GetBytes($json)
  $c.Response.ContentLength64 = $bytes.Length; $c.Response.OutputStream.Write($bytes, 0, $bytes.Length); $c.Response.Close()
}
'@
  $server = Start-Process powershell -ArgumentList '-NoProfile', '-File', "$rel\server.ps1", '-rel', $rel -PassThru -WindowStyle Hidden
  $env:LOOMWM_RELEASES = 'http://localhost:8765/latest'
  Remove-Item "$env:LOCALAPPDATA\loomwm\update.txt" -ErrorAction SilentlyContinue
  Restart-Loom
  function Kept { "$(Get-Content "$env:LOCALAPPDATA\loomwm\update.txt" -Raw -ErrorAction SilentlyContinue)" }
  function Asked { @(Get-Content "$rel\server.log" -ErrorAction SilentlyContinue).Count }
  Loom about 1500
  Check 'the command about shows the page' ((Open-Now) -eq 'settings Page.About') (Open-Now)
  Shot 'about'
  foreach ($re in 'Browse \{ 0: "?https://github\.com/rubenitx/loomwm"? ', 'Browse.*sponsors', '^Tap\.Report$', 'Browse.*releases"? ') {
    $s = State
    Check "$re is there for the mouse and for Tab" (@($s.press | Where-Object Tap -match $re).Count -ge 1 -and @($s.tab | Where-Object Tap -match $re).Count -ge 1) (($s.tab | ForEach-Object Tap) -join ' ; ')
  }
  foreach ($how in 'mouse', 'keys') {
    # Once a newer one is known the button is the one that takes it: it starts again from knowing nothing.
    if ($how -eq 'keys') { Remove-Item "$env:LOCALAPPDATA\loomwm\update.txt"; Restart-Loom; Loom about 1500 }
    Set-Content "$rel\mode.txt" 'same'; $n = Asked
    $did = Like $how 'Tap\.LookNow'; Start-Sleep 2
    Check "look now by $how asks and is told it is the latest" ($did -and (Asked) -gt $n -and (Kept) -match 'version 0\.3\.0' -and -not (Tap-Like 'Tap\.Upgrade')) "$(Asked) $(Kept)"
    Set-Content "$rel\mode.txt" 'newer'
    $did = Like $how 'Tap\.LookNow'; Start-Sleep 2; Shot "about-newer-$how"
    Check "look now by $how finds the newer one and offers it" ($did -and (Kept) -match 'version 9\.9\.9' -and (Tap-Like 'Tap\.Upgrade')) (Kept)
    foreach ($v in 'false', 'true') {
      $did = Like $how "Put \{ path: updates\.check, raw: $v"
      Check "look by itself = $v by $how" ($did -and (Becomes { Has 'updates.check' $v } 'check')) ((File-Now) -replace "`r?`n", ' | ')
    }
  }
  Stop-Process $server -ErrorAction SilentlyContinue
  Remove-Item Env:LOOMWM_RELEASES
  Remove-Item "$env:LOCALAPPDATA\loomwm\update.txt" -ErrorAction SilentlyContinue
  Restart-Loom
  "about: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'timer') {
  '=== the card of the timer'
  Fresh
  function Kept { "$(Get-Content "$env:LOCALAPPDATA\loomwm\timer.txt" -Raw -ErrorAction SilentlyContinue)".Trim() }
  function Part-Of([int]$i) { $p = (Kept) -split ' '; if ($p.Count -ge 3) { [long]$p[$i] } else { -1 } }
  foreach ($how in 'mouse', 'keys') {
    Loom search 900; Type-In '10 min'
    if ($how -eq 'keys') { Tap 0x0D } else { $p = Find-Press (Tap-Like 'Tap\.Found \{ 0: 0 \}'); Click $p.X $p.Y }
    Start-Sleep -Milliseconds 1200
    Check "a timer of 10 min from the search by $how" ((Open-Now) -eq 'nothing' -and (Part-Of 1) -eq 600000) "$(Open-Now) $(Kept)"
    Shot "timer-island-$how"
    $p = Find-Press 'Tap.Status'; Click $p.X $p.Y; Start-Sleep -Milliseconds 1200
    Check "the island of the clock opens the card ($how)" ((Open-Now) -eq 'clock' -and (Tap-Like 'TimerDo\.Stop')) (Open-Now)
    $did = Like $how 'TimerDo\.More'
    Check "+1 min by $how" ($did -and (Part-Of 1) -eq 660000) (Kept)
    $did = Like $how 'TimerDo\.Pause'; $a = Kept; Start-Sleep 2; Shot "timer-paused-$how"
    Check "pause by $how" ($did -and (Part-Of 2) -gt 0 -and (Kept) -eq $a) "$a / $(Kept)"
    $did = Like $how 'TimerDo\.Pause'
    Check "resume by $how" ($did -and (Part-Of 2) -eq 0) (Kept)
    $did = Like $how 'TimerDo\.Stop'
    Check "stop by $how" ($did -and (Kept) -notmatch '^\d+ \d+' -and -not (Tap-Like 'TimerDo\.')) (Kept)
    Ensure-Nothing
  }
  Loom search 900; Type-In 'timer 5 s tea'; Shot 'timer-row'; Tap 0x0D; Start-Sleep -Seconds 7
  Shot 'timer-rings'
  $p = Find-Press 'Tap.Silence'
  Check 'time is up and the island says it' ([bool]$p) ((State).press.Tap -join ' ; ')
  if ($p) { Click $p.X $p.Y; Start-Sleep -Milliseconds 900 }
  Check 'a press folds it' (-not (Find-Press 'Tap.Silence') -and (Open-Now) -eq 'nothing') (Open-Now)
  "timer: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'media') {
  '=== the buttons of what plays'
  . ./media-page.ps1
  Fresh
  New-Item -Force 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' | Out-Null; Set-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' HideFirstRunExperience 1
  function Titles { @(Get-Process msedge -ErrorAction SilentlyContinue | Where-Object MainWindowTitle | ForEach-Object { $_.MainWindowTitle -replace ' - .*Edge.*$', '' }) -join ' | ' }
  function Song { if ((Titles) -match 'song (\d+) (\w+)') { "$($Matches[1]) $($Matches[2])" } }
  function Cover { @((State).press | Where-Object { $_.Tap -eq 'Tap.Status' -and $_.W -le 30 -and $_.W -ge 24 })[0] }
  Play-Page one; Start-Sleep 5; Move-To 960 600
  Check 'something plays and its island is there' ((Song) -match 'playing' -and (Cover)) "$(Titles)"
  # In the island: the pointer on it shows the buttons.
  foreach ($b in @(@('Next', '1 playing'), @('Previous', '0 playing'), @('Toggle', '0 paused'), @('Toggle', '0 playing'))) {
    $c = Cover; Move-To $c.X $c.Y; Start-Sleep -Milliseconds 1200
    $p = @((State).press | Where-Object Tap -match "Media.*$($b[0])")[0]
    if ($p) { Click $p.X $p.Y; Start-Sleep -Milliseconds 1500 }
    Check "$($b[0]) in the island -> $($b[1])" ($p -and (Song) -eq $b[1]) "$(Titles)"
    Move-To 960 600; Start-Sleep -Milliseconds 900
  }
  $c = Cover; Move-To $c.X $c.Y; Start-Sleep -Milliseconds 800; Wheel -120; Start-Sleep 2; Check 'the wheel goes to the next song' ((Song) -eq '1 playing') (Titles); Wheel 120; Start-Sleep 2; Check 'and back' ((Song) -eq '0 playing') (Titles)
  Move-To 960 600; Start-Sleep 1
  foreach ($how in 'mouse', 'keys') {
    Loom clock 1500
    foreach ($b in @(@('Next', '1 playing'), @('Previous', '0 playing'), @('Toggle', '0 paused'), @('Toggle', '0 playing'))) {
      $did = Like $how "Media.*$($b[0])"; Start-Sleep 1
      Check "$($b[0]) in the card by $how -> $($b[1])" ($did -and (Song) -eq $b[1] -and (Open-Now) -eq 'clock') "$(Titles) $(Open-Now)"
    }
    Shot "media-card-$how"; Ensure-Nothing
  }
  Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2
  "media: $($script:good) ok, $($script:bad) failed so far"
}

if ($Part -contains 'answers') {
  '=== the answers of the search'
  Fresh
  function First { @((State).found)[0] }
  function Rows { ((State).found | ForEach-Object { "$($_.Hit) $($_.Title)" }) -join ', ' }
  foreach ($how in 'enter', 'click') {
    foreach ($q in @(@('2+3*4', '14'), @('20% de 350', '70'), @('5 km en millas', '3.1|3,1'), @('72 f', '22'))) {
      Set-Clipboard 'before'
      Loom search 900; Type-In $q[0]; $f = First; Shot "answer-$how"
      if ($how -eq 'enter') { Tap 0x0D } else { $p = Find-Press (Tap-Like 'Tap\.Found \{ 0: 0 \}'); if ($p) { Click $p.X $p.Y } }
      Start-Sleep -Milliseconds 900
      $clip = "$(Get-Clipboard)"
      Check "$($q[0]) answered and copied by $how" ($f.Hit -eq 'Hit.Reply' -and $clip -match $q[1] -and (Open-Now) -eq 'nothing') "$($f.Hit) $($f.Title) clip=$clip open=$(Open-Now)"
    }
  }
  foreach ($q in @(@('github.com', 'Hit.Go'), @('C:\Windows', 'Hit.Go'), @('10 min', 'Hit.Timer'), @('zzqqx', 'Hit.Web'))) {
    Loom search 900; Type-In $q[0]
    Check "$($q[0]) offers $($q[1]), and the web last" (@((State).found | Where-Object Hit -eq $q[1]).Count -eq 1 -and @((State).found)[-1].Hit -eq 'Hit.Web') (Rows)
    Ensure-Nothing
  }
  # Every action of the computer is found; those that lose something ask first, and Esc undoes it.
  foreach ($d in 'Lock', 'Sleep', 'Shut down', 'Restart', 'Sign out', 'Empty the bin', 'Snip', 'Wi-Fi', 'Bluetooth', 'sound', 'screen', 'mouse', 'apps', 'dark', 'light') {
    Loom search 900; Type-In $d
    Check "the action $d is found" (@((State).found | Where-Object Hit -match 'Deed').Count -ge 1) (Rows)
    if ($d -in 'Shut down', 'Restart', 'Sign out', 'Empty the bin') {
      $first = First
      if ($first.Hit -match 'Deed') {
        Tap 0x0D; Start-Sleep -Milliseconds 700; Shot "deed-$($d -replace ' ', '-')"
        Check "$d asks once more" ((Open-Now) -eq 'search') (Open-Now)
      }
    }
    Ensure-Nothing
  }
  $theme = { (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize').AppsUseLightTheme }
  foreach ($d in @(@('dark', 0), @('light', 1))) {
    Loom search 900; Type-In "windows $($d[0])"; $f = First
    if ($f.Hit -match 'Deed') { Tap 0x0D; Start-Sleep 2 }
    Check "Windows $($d[0])" ($f.Hit -match 'Deed' -and (& $theme) -eq $d[1]) "$($f.Hit) $($f.Title) $(& $theme)"
    Ensure-Nothing
  }
  "answers: $($script:good) ok, $($script:bad) failed so far"
}


if ($Part -contains 'glimpse') {
  '=== the glimpse from the island and beside the search'
  Ensure-Nothing; Set-Content $Toml '[look]'; Start-Sleep 1
  $more = Forms 'G4,G5,G6'; Start-Sleep 1
  foreach ($w in 'G5', 'G6') { [void][Cert]::SetForegroundWindow([Cert]::FindWindowW([NullString]::Value, $w)); Start-Sleep -Milliseconds 500; Loom "move-to-workspace-$(if ($w -eq 'G5') { 2 } else { 3 })" 900 }
  function Under { Print-Of 200 70 1500 260 }
  function Away { Move-To 960 980; Start-Sleep -Milliseconds 900 }
  function Number([int]$n) { @((State).press | Where-Object Tap -match "Space \{ 0: $n \}")[0] }
  function Icon-Of([long]$id) { @((State).press | Where-Object Tap -eq "Tap.Window { 0: $id }")[0] }
  function Id-Of([string]$t) { [long][Cert]::FindWindowW([NullString]::Value, $t) }
  # Seen or not: the pointer on it, long enough; what is under the islands changes.
  function Looks([object]$p) { Away; $a = Under; Move-To $p.X $p.Y; Start-Sleep -Milliseconds 900; $b = Under; Away; $a -ne $b }
  foreach ($how in 'mouse', 'keys') {
    Set-Content $Toml '[look]'; Start-Sleep 1; Loom workspace-1 700; Loom focus-first 900
    Check "the number of another workspace shows it ($how)" (Looks (Number 2)) ''
    Check "the number of the one on screen shows nothing ($how)" (-not (Looks (Number 1))) ''
    $far = Seats | Where-Object { $_.Space -eq 1 -and -not $_.Shown } | Select-Object -Last 1
    if (-not $far) { $far = Seats | Where-Object { $_.Space -eq 1 -and $_.X -ge 1920 } | Select-Object -Last 1 }
    Check "the icon of a window out of sight shows it ($how)" ($far -and (Looks (Icon-Of (Id-Of $far.Title)))) "$(Places)"
    $near = Focus-Seat
    Check "the icon of a window in sight shows nothing ($how)" (-not (Looks (Icon-Of (Id-Of $near.Title)))) $near.Title
    Loom focus-first 500; Loom focus-right 700; Loom tabs 900; $front = (Focus-Seat).Title
    $behind = Seats | Where-Object { $_.Space -eq 1 -and $_.Title -ne $front -and $_.X -eq (Focus-Seat).X -and $_.W -eq (Focus-Seat).W } | Select-Object -First 1
    Check "the icon of a window behind a tab shows it ($how)" ($behind -and (Looks (Icon-Of (Id-Of $behind.Title)))) "$front / $(Places)"
    Loom tabs 900
    foreach ($v in 'false', 'true') {
      Go-Page 'Island'
      $did = Like $how "Put \{ path: island\.peek, raw: $v"
      Check "the switch of the glimpse = $v by $how" ($did -and (Becomes { Has 'island.peek' $v } 'peek')) ((File-Now) -replace "`r?`n", ' | ')
      Ensure-Nothing; Loom workspace-1 700; Loom focus-first 900
      Check "and the number shows $(if ($v -eq 'true') { 'it' } else { 'nothing' }) ($how)" ((Looks (Number 2)) -eq ($v -eq 'true')) ''
      Loom search 900
      $beside = @((State).press | Where-Object { $_.Tap -match '^Tap\.Found' -and $_.X -gt 1290 })
      Check "beside the search $(if ($v -eq 'true') { 'the window chosen' } else { 'nothing' }) ($how)" ($beside.Count -eq $(if ($v -eq 'true') { 1 } else { 0 })) $beside.Count
      Ensure-Nothing
    }
    Loom search 900; Tap 0x28; Start-Sleep -Milliseconds 700
    $found = (State).found; $pick = [int][regex]::Match("$(@((State).lines) -match '^typed ')", 'pick (\d+)').Groups[1].Value
    $title = $found[$pick].Detail; Shot "glimpse-search-$how"
    if ($how -eq 'mouse') { $p = @((State).press | Where-Object { $_.Tap -match '^Tap\.Found' -and $_.X -gt 1290 })[0]; if ($p) { Click $p.X $p.Y } } else { Tap 0x0D }
    Start-Sleep -Milliseconds 1200
    Check "the window seen beside the search is gone to by $how" ((Open-Now) -eq 'nothing' -and $title -and ((Front) -eq $title -or "$((Focus-Seat).Title)" -like "*$title*")) "$(Front), wanted $title"
  }
  Stop-Process $more -ErrorAction SilentlyContinue; Start-Sleep 1
  Fresh; Loom workspace-1 700
  "glimpse: $($script:good) ok, $($script:bad) failed so far"
}

"TOTAL: $($script:good) ok, $($script:bad) failed"
if ($script:late) { "late in the file: $($script:late -join " | ")" }
[Cert]::Report('answers while pressing everything')
[Cert]::Worst(25)
[Cert]::Stop()
Loom quit 2000
Stop-Process $forms -ErrorAction SilentlyContinue
