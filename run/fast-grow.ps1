# What grows: memory, handles and GDI and USER objects after each thing done very many times. Probe build
# (its settings say where the tabs are). -Part commands also runs old.exe (0.3.0), in old\, the same way.
param([string]$Part = 'commands', [int]$N = 0)
if ($Part -eq 'monitors') { . ./lib.ps1 }
. ./certify-lib.ps1
Add-Type -Namespace F -Name U -MemberDefinition '[DllImport("user32.dll")] public static extern int GetGuiResources(System.IntPtr p, int what);'
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
if ($Part -eq 'monitors') { Add-Monitors '1920x1080' | Out-Null; Show-Screens }
(New-Object -ComObject Shell.Application).MinimizeAll()
function Ctl { [Cert]::FindWindowW('loomwm', 'loomwm control') }
function Sync { $r = $Z; [void][Cert]::SendMessageTimeoutW((Ctl), 0, $Z, $Z, 0, 5000, [ref]$r) }
function Post([string]$c) { [void][Cert]::PostMessageW((Ctl), 0x8002, [IntPtr]$script:index[$c], $Z); Start-Sleep -Milliseconds 3; Sync }
function Learn($dir) { $script:index = @{}; $n = 0; foreach ($l in & "$dir\loomc.exe" list) { $script:index[($l -split ' ')[0]] = $n; $n++ } }
function Res([string]$label) {
  Start-Sleep 5
  $p = Get-Process -Id (Running)[0].ProcessId
  "RES {0,-26} {1,6:0.0} MB private, {2,6:0.0} MB working, {3} handles, {4} GDI, {5} USER, {6} threads" -f $label, ($p.PrivateMemorySize64 / 1MB), ($p.WorkingSet64 / 1MB), $p.HandleCount, [F.U]::GetGuiResources($p.Handle, 0), [F.U]::GetGuiResources($p.Handle, 1), $p.Threads.Count
}
function Esc { Tap 0x1B 5; Sync }
function Dot($x, $y) { [void][Cert]::SetCursorPos($x, $y); [Cert]::mouse_event(1, 0, 0, 0, $Z); Start-Sleep -Milliseconds 5; [Cert]::mouse_event(2, 0, 0, 0, $Z); [Cert]::mouse_event(4, 0, 0, 0, $Z); Start-Sleep -Milliseconds 5; Sync }
function Type-Keys([string]$t) { [System.Windows.Forms.SendKeys]::SendWait($t); Start-Sleep -Milliseconds 20; Sync }
$forms = Forms ((1..12 | ForEach-Object { "W$_" }) -join ',')
New-Item -ItemType Directory -Force (Split-Path $Toml) | Out-Null
Set-Content $Toml '[look]'

if ($Part -eq 'commands') {
  if (-not $N) { $N = 6400 }
  $list = 'focus-left', 'focus-right', 'focus-up', 'focus-down', 'focus-first', 'focus-last', 'move-left', 'move-right', 'move-up', 'move-down', 'wider', 'narrower', 'fullscreen', 'overview', 'workspace-1', 'workspace-2', 'workspace-3', 'move-to-workspace-1', 'move-to-workspace-2', 'move-to-workspace-3', 'search', 'clock', 'settings'
  foreach ($exe in 'old', 'new') {
    $dir = if ($exe -eq 'old') { "$Bin\old" } else { $Bin }
    Learn $dir
    $missing = @($list | Where-Object { -not $script:index.ContainsKey($_) })
    $use = @($list | Where-Object { $script:index.ContainsKey($_) })
    if ($missing) { "not in $exe : $($missing -join ' ')" }
    Start-Process "$dir\loomwm.exe" -WorkingDirectory $dir; Start-Sleep 6
    Res "$exe start"
    $r = New-Object System.Random 11
    foreach ($i in 1..$N) {
      $c = $use[$r.Next($use.Count)]; Post $c
      if ($c -in 'search', 'clock', 'settings') { Start-Sleep -Milliseconds 15; Esc }
      if ($i % ($N / 4) -eq 0) { Res "$exe after $i commands" }
    }
    & "$dir\loomc.exe" quit | Out-Null; Start-Sleep 3
  }
} else {
  Learn $Bin
  Start-Loom $null; Start-Sleep 2
  Res 'start'
  if ($Part -eq 'pages') {
    if (-not $N) { $N = 2000 }
    Post settings; Start-Sleep 2
    $tabs = @((State).press | Where-Object { $_.Tap -like 'Tap.Show *' } | Sort-Object X)
    "tabs: $($tabs.Count)"
    Res 'settings open'
    foreach ($i in 1..$N) {
      foreach ($t in $tabs) { Dot $t.X $t.Y }
      if ($i % ($N / 5) -eq 0) { Res "after $i rounds of pages"; "open: $(Open-Now)" }
    }
    Shot 'grow-pages'; Esc; Res 'closed'
    foreach ($i in 1..$N) { Post settings; Start-Sleep -Milliseconds 10; Esc; Start-Sleep -Milliseconds 5; if ($i % ($N / 4) -eq 0) { Res "after $i openings" } }
    foreach ($i in 1..$N) { Post clock; Start-Sleep -Milliseconds 10; Esc; Start-Sleep -Milliseconds 5; if ($i % ($N / 4) -eq 0) { Res "after $i panels" } }
  }
  if ($Part -eq 'search') {
    if (-not $N) { $N = 1000 }
    $r = New-Object System.Random 5
    $words = 'a', 'e', 'o', 'no', 'pa', 'calc', 'ex', 'power', 'set', 'w', 'co', 'm', 're', 'in', 's', '2+2', '5 km', 't', 'github.com', 'zzz'
    foreach ($i in 1..$N) {
      Post search; Start-Sleep -Milliseconds 10; Type-Keys $words[$r.Next($words.Count)]; Start-Sleep -Milliseconds 60; Esc; Start-Sleep -Milliseconds 10
      if ($i % ($N / 5) -eq 0) { Res "after $i searches" }
    }
    Post search; Start-Sleep 1; Type-Keys 'a'; Start-Sleep 2; Shot 'grow-search'; Esc
  }
  if ($Part -eq 'songs') {
    . ./media-page.ps1
    Play-Page one; Start-Sleep 5; Res 'a song'
    $e = Get-Process msedge | Where-Object { $_.MainWindowTitle -match 'Loom one ' } | Select-Object -First 1
    foreach ($i in 1..3) {
      [void][Cert]::SetForegroundWindow($e.MainWindowHandle); Start-Sleep -Milliseconds 500
      $w = [int[]]::new(4); [void][Cert]::GetWindowRect($e.MainWindowHandle, $w); Click ($w[0] + 200) ($w[3] - 120); Start-Sleep -Milliseconds 300
      Tap 0x4B; Start-Sleep 40
      $e.Refresh(); Res "after $($i * 200) songs"; "page: $($e.MainWindowTitle)"
    }
    Shot 'grow-songs'
  }
  if ($Part -eq 'timers') {
    if (-not $N) { $N = 500 }
    foreach ($i in 1..$N) {
      Post search; Start-Sleep -Milliseconds 20; Type-Keys "$(5 + $i % 50) min"; Start-Sleep -Milliseconds 40; Tap 0x0D 5; Sync; Start-Sleep -Milliseconds 20
      if ($i % ($N / 5) -eq 0) { Res "after $i timers" }
    }
    Shot 'grow-timers'
  }
  if ($Part -eq 'looks') {
    if (-not $N) { $N = 300 }
    $sizes = '0.85', '1.0', '1.2', '1.6', '0.8'
    foreach ($i in 1..$N) {
      Set-Content $Toml "[look]`nmaterial = `"$(if ($i % 2) { 'glass' } else { 'solid' })`"`n[island]`nsize = $($sizes[$i % 5])"; Start-Sleep -Milliseconds 350; Sync
      if ($i % ($N / 5) -eq 0) { Res "after $i changes" }
    }
    Set-Content $Toml '[look]'; Start-Sleep 2; Res 'back to usual'; Shot 'grow-looks'
  }
  if ($Part -eq 'monitors') {
    if (-not $N) { $N = 50 }
    "screens: $([System.Windows.Forms.Screen]::AllScreens.Count)"
    foreach ($i in 1..$N) {
      DisplaySwitch.exe /internal; Start-Sleep 3
      if ($i -eq 1) { "unplugged: $(@((State).lines | Where-Object { $_ -match '^monitor ' }).Count) monitors for loomwm" }
      DisplaySwitch.exe /extend; Start-Sleep 3
      if ($i -eq 1) { "plugged: $(@((State).lines | Where-Object { $_ -match '^monitor ' }).Count) monitors for loomwm" }
      if ($i % ($N / 5) -eq 0) { Res "after $i plugs" }
    }
  }
  Loom quit 2000
}
Get-Content "$Out\err-*.txt" -ErrorAction SilentlyContinue | Where-Object { $_ -match 'SLOW|trap|panic|exit code' } | Select-Object -Last 20
Stop-Process $forms; Stop-Process -Name msedge -Force -ErrorAction SilentlyContinue
