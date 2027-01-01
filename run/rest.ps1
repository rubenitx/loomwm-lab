# Counts how often loomwm wakes up, thread by thread, to show four faults with old.exe and their absence with
# new.exe: mouse hook left behind, dragged window whose program dies, paused after a change of scale, and the
# processor figure under the clock. Takes scale.ps1 from beside it, and old.exe and new.exe.
. ./certify-lib.ps1
. ./scale.ps1
Add-Type -Namespace R -Name U -MemberDefinition '[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern System.IntPtr FindWindowExW(System.IntPtr p, System.IntPtr a, string c, string t);'
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$Screen = [System.Windows.Forms.Screen]::PrimaryScreen.DeviceName
$Edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"

function Thread-Of($h) { $p = [uint32]0; if ($h -eq $Z) { 0 } else { [Cert]::GetWindowThreadProcessId($h, [ref]$p) } }
function Sample { $s = @{}; foreach ($t in Get-CimInstance Win32_PerfRawData_PerfProc_Thread -Filter "IDProcess=$script:LoomPid") { $s[[int]$t.IDThread] = [long]$t.ContextSwitchesPersec }; $s }
function Measure-Wakes([scriptblock]$Doing = { Start-Sleep 3 }) {
  $a = Sample; $w = [Diagnostics.Stopwatch]::StartNew(); & $Doing; $b = Sample; $s = $w.Elapsed.TotalSeconds
  $main = 0; $inp = 0; $rest = @()
  foreach ($id in $b.Keys) {
    $d = $b[$id] - [long]$a[$id]; if ($d -eq 0) { continue }
    if ($id -eq $script:MainTid) { $main = $d } elseif ($id -eq $script:InputTid) { $inp = $d } else { $rest += "$id +$d" }
  }
  "main +$main, input +$inp, others $(if ($rest) { $rest -join ' ' } else { '0' }) (over $('{0:0.0}' -f $s) s)"
}
function Seats { (State).seats }
function Layout { (Seats | Sort-Object Space, X | ForEach-Object { "$($_.Space):$($_.Title -replace '^about:blank.*', 'Edge')@$($_.X),$($_.Y)" }) -join ' ' }
function Astray { @(Seats | Where-Object { $_.Shown -and $_.X + $_.W -gt 0 -and ([Math]::Abs($_.X - $_.RX) -gt 2 -or [Math]::Abs($_.Y - $_.RY) -gt 2 -or [Math]::Abs($_.W - $_.RW) -gt 2) } | ForEach-Object { "$($_.Title) want $($_.X),$($_.Y) $($_.W) real $($_.RX),$($_.RY) $($_.RW)" }) }
function Hand-Moves { foreach ($i in 0..99) { Move-To (300 + ($i % 20) * 8) (500 + ($i % 5) * 6); [Cert]::mouse_event(1, 1, 0, 0, $Z) } }
function Grab {
  $b = [System.Windows.Forms.SystemInformation]::VirtualScreen; $i = New-Object System.Drawing.Bitmap $b.Width, $b.Height
  $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($b.Left, $b.Top, 0, 0, $i.Size); $g.Dispose(); $i
}

foreach ($v in 'old', 'new') {
  "===== $v"
  Copy-Item "$Bin\$v.exe" "$Bin\loomwm.exe" -Force
  $seen = @(Get-ChildItem "$Out\err-*.txt" -ErrorAction SilentlyContinue | ForEach-Object Name)
  Start-Loom "[input]`nremap = { capslock = `"ctrl`" }"
  $forms = Forms 'C1,C2,C3'
  $script:LoomPid = (Running | Select-Object -First 1).ProcessId
  $script:MainTid = Thread-Of ([Cert]::FindWindowW('loomwm', 'loomwm control'))
  $script:InputTid = Thread-Of ([R.U]::FindWindowExW([IntPtr](-3), $Z, 'STATIC', 'loomwm input'))
  "$v | pid $script:LoomPid main thread $script:MainTid input thread $script:InputTid"
  Tap 0xA2; Move-To 400 500; Start-Sleep 5
  "$v | 0 plain rest | $(Measure-Wakes)"

  "$v | 1 moves, control | $(Measure-Wakes { Hand-Moves })"
  Start-Sleep 1
  Down 0xA4; Start-Sleep -Milliseconds 60; Tap 0x20; Start-Sleep -Milliseconds 900; $open = Open-Now
  Up 0xA4; Start-Sleep -Milliseconds 600; Tap 0x1B; Start-Sleep 1
  "$v | 1 opened with Alt held: '$open', after Esc: '$(Open-Now)'"
  Start-Sleep 2
  "$v | 1 moves after search | $(Measure-Wakes { Hand-Moves })"
  Tap 0xA2; Start-Sleep 1

  $gone = Forms 'Gone'; Start-Sleep 2
  $s = Seats | Where-Object Title -eq 'Gone'
  $h = [Cert]::FindWindowW([NullString]::Value, 'Gone')
  $x = $s.RX + 150; $y = $s.RY + 14
  Move-To $x $y; Start-Sleep -Milliseconds 700; Button 2
  $r = [int[]]::new(4); [void][Cert]::GetWindowRect($h, $r); $left = $r[0]; $top = $r[1]
  foreach ($i in 1..16) { [Cert]::mouse_event(1, 5, 3, 0, $Z); Start-Sleep -Milliseconds 30 }
  Start-Sleep -Milliseconds 400; [void][Cert]::GetWindowRect($h, $r)
  "$v | 2 in the hand: Gone left $left -> $($r[0]), top $top -> $($r[1])"
  Stop-Process -Id $gone.Id -Force; Start-Sleep -Milliseconds 500; Button 4; Start-Sleep 2
  "$v | 2 dragged and gone | $(Measure-Wakes)"
  "$v | 2 windows left: $(Layout)"
  $a = Seats | Where-Object { $_.Shown -and $_.X -ge 0 -and $_.Title -like 'C*' } | Sort-Object X
  $from = $a | Select-Object -Last 1; $to = $a | Select-Object -First 1
  Move-To ($from.RX + 150) ($from.RY + 14); Start-Sleep -Milliseconds 700; Button 2
  foreach ($i in 1..20) { Move-To ([int]($from.RX + 150 + ($to.RX + 100 - $from.RX - 150) * $i / 20)) ([int]($from.RY + 14 + 200 * $i / 20)) }
  Button 4; Start-Sleep 2
  "$v | 2 after dragging $($from.Title) onto $($to.Title): $(Layout) astray=[$((Astray) -join '; ')]"

  Start-Process $Edge '--no-first-run', '--new-window', 'about:blank'; Start-Sleep 9
  $front = [Cert]::GetForegroundWindow()
  "$v | 3 in hand before moving: '$(Front)' class $([Cert]::Class($front))"
  Loom move-to-workspace-2 1000; Loom workspace-1 2000
  "$v | 3 layout: $(Layout)"
  $n = 0
  foreach ($try in @(@{ p = 125; hand = $false }, @{ p = 150; hand = $true }, @{ p = 175; hand = $true })) {
    $n++
    $c = Seats | Where-Object { $_.Shown -and $_.Focus } | Select-Object -First 1
    $cx = $c.RX + 200; $cy = $c.RY + 200
    Move-To $cx $cy; Start-Sleep 3
    $said = [Dpi]::Scale($Screen, $try.p)
    $w = [Diagnostics.Stopwatch]::StartNew()
    if ($try.hand) { Start-Sleep -Milliseconds 300; foreach ($i in 1..10) { Move-To ($cx + 6 * $i) ($cy + 3 * $i) } }
    while ($w.ElapsedMilliseconds -lt 1000) { Start-Sleep -Milliseconds 20 }
    Loom pause 0; Start-Sleep 5
    $m = Measure-Wakes { Start-Sleep 4 }
    "$v | 3 paused, try $n ($said, pointer moved=$($try.hand)) | $m"
    Loom pause 5000
    "$v | 3 resumed: $(Layout) astray=[$((Astray) -join '; ')]"
    [void][Dpi]::Scale($Screen, 100); Start-Sleep 5
  }
  Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 3

  $busy = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-Command', 'while($true){}' -PassThru
  Start-Sleep 4
  foreach ($round in 1, 2) {
    $w = [Diagnostics.Stopwatch]::StartNew()
    Loomc clock | Out-Null
    $shots = foreach ($at in 250, 500, 800, 1700) {
      while ($w.ElapsedMilliseconds -lt $at) { Start-Sleep -Milliseconds 5 }
      $ms = $w.ElapsedMilliseconds; @{ at = $at; ms = $ms; img = Grab }
    }
    foreach ($s in $shots) { $s.img.Save("$Out\clock-$v-$round-$($s.at).png"); $s.img.Dispose() }
    "$v | 4 round $round shots taken at $(($shots | ForEach-Object { $_.ms }) -join ', ') ms"
    Loom clock 1500
  }
  Stop-Process -Id $busy.Id -Force

  Loom quit 2000
  Stop-Process -Id $forms.Id -Force
  "$v | loomwm processes left: $(@(Get-Process loomwm -ErrorAction SilentlyContinue).Count)"
  $odd = @(Get-ChildItem "$Out\err-*.txt" | Where-Object { $seen -notcontains $_.Name } | Get-Content | Where-Object { $_ -notmatch '^command ' })
  "$v | odd err lines: $($odd.Count)"
  $odd | Select-Object -First 25
  Start-Sleep 2
}
