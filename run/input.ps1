# Bench for keyboard and mouse (I1-I7). Needs input-probe.ps1 beside it. Start-Loom writes the
# settings of each part: remap capslock=ctrl, natural_scroll and double_tap ctrl=search, none
# (--plain), or mod=win and remap ctrl=shift (--other).
. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Add-Type -Namespace Lab -Name In -UsingNamespace System.Diagnostics -MemberDefinition @"
[DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, System.IntPtr extra);
[DllImport("user32.dll")] public static extern void mouse_event(uint flags, int dx, int dy, int data, System.IntPtr extra);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vk);
[DllImport("user32.dll")] public static extern bool GetWindowRect(System.IntPtr h, int[] r);
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(System.IntPtr h, out uint pid);
[DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int cmd);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(System.IntPtr h);
[DllImport("user32.dll")] public static extern bool GetGUIThreadInfo(uint tid, int[] info);
[DllImport("ntdll.dll")] public static extern int NtSuspendProcess(System.IntPtr h);
[DllImport("ntdll.dll")] public static extern int NtResumeProcess(System.IntPtr h);
public static double Moves(int n) { var w = Stopwatch.StartNew(); for (int i = 0; i < n; i++) mouse_event(1, (i & 1) == 0 ? 1 : -1, 0, 0, System.IntPtr.Zero); return w.Elapsed.TotalMilliseconds * 1000 / n; }
public static double Keys(int n) { var w = Stopwatch.StartNew(); for (int i = 0; i < n; i++) { keybd_event(0x87, 0, 0, System.IntPtr.Zero); keybd_event(0x87, 0, 2, System.IntPtr.Zero); } return w.Elapsed.TotalMilliseconds * 1000 / (2 * n); }
"@
$N = [Lab.In]; $z = [IntPtr]::Zero
function Down($vk) { $ext = if ($vk -in 0xA3,0xA5,0x25,0x26,0x27,0x28,0x5B) {1} else {0}; $N::keybd_event($vk, 0, $ext, $z); Start-Sleep -Milliseconds 30 }
function Up($vk) { $ext = if ($vk -in 0xA3,0xA5,0x25,0x26,0x27,0x28,0x5B) {1} else {0}; $N::keybd_event($vk, 0, 2 -bor $ext, $z); Start-Sleep -Milliseconds 30 }
function Tap($vk) { Down $vk; Up $vk }
function Held { $h = @(); foreach ($k in 0xA0,0xA1,0xA2,0xA3,0xA4,0xA5,0x5B,0x5C,0x14) { if ($N::GetAsyncKeyState($k) -band 0x8000) { $h += '0x{0:X2}' -f $k } }; if ($h) { $h -join ',' } else { 'none' } }
function Button($flag) { $N::mouse_event($flag, 0, 0, 0, $z); Start-Sleep -Milliseconds 60 }
function Wheel($d) { $N::mouse_event(0x0800, 0, 0, $d, $z); Start-Sleep -Milliseconds 60 }
function At($x, $y) { [void]$N::SetCursorPos($x, $y); Start-Sleep -Milliseconds 60 }
function Glide($x1, $y1, $x2, $y2) { foreach ($i in 1..10) { At ($x1 + ($x2 - $x1) * $i / 10) ($y1 + ($y2 - $y1) * $i / 10) } }
function Win($title) { if ($title -is [IntPtr]) { $title } else { [Lab.U]::FindWindowW([NullString]::Value, $title) } }
function Rect($title) { $r = [int[]]::new(4); [void]$N::GetWindowRect((Win $title), $r); $r }
function Show($title) { $r = Rect $title; "$title at $($r[0]),$($r[1]) $($r[2]-$r[0])x$($r[3]-$r[1])" }
function Mid($title) { $r = Rect $title; @([int](($r[0]+$r[2])/2), [int](($r[1]+$r[3])/2)) }
function Focus($title) { Tap 0xE8; [void]$N::SetForegroundWindow((Win $title)); Start-Sleep -Milliseconds 400 }
function Title { $s = New-Object System.Text.StringBuilder 200; [void][Lab.U]::GetWindowTextW([Lab.U]::GetForegroundWindow(), $s, 200); "$s" }
function Said($log) { if (Test-Path $log) { Get-Content $log } }
function Clear-Said { Remove-Item A.log, B.log -ErrorAction SilentlyContinue }
function InMenu($title) { $id = 0; $t = $N::GetWindowThreadProcessId((Win $title), [ref]$id); $g = [int[]]::new(18); $g[0] = 72; [void]$N::GetGUIThreadInfo($t, $g); ($g[1] -band 4) -ne 0 }
function Start-Loom($how) {
  $a = @('--log')
  New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null
  Set-Content "$env:APPDATA\loomwm\settings.toml" $(switch ($how) { '--plain' { "[look]" } '--other' { "[keys]`nmod = 'win'`n[input]`nremap = { ctrl = 'shift' }" } default { "[input]`nnatural_scroll = true`nremap = { capslock = 'ctrl' }`ndouble_tap = { ctrl = 'search' }" } })
  $script:p = Start-Process ./loomwm.exe -ArgumentList $a -PassThru -NoNewWindow -RedirectStandardError ../out/err.txt
  Start-Sleep -Milliseconds 3500
}
function Stop-Loom { Loom quit; if (-not $script:p.WaitForExit(5000)) { "DID NOT QUIT"; $script:p.Kill() }; "exit: $($script:p.ExitCode)"; Get-Content ../out/err.txt }

Set-Content note.txt ''
Start-Process notepad (Resolve-Path note.txt); Start-Sleep 1
foreach ($w in @(@('ProbeA', 'A.log', 100), @('ProbeB', 'B.log', 900))) { Start-Process powershell -ArgumentList '-NoProfile', '-File', './input-probe.ps1', $w[0], (Join-Path $PWD $w[1]), $w[2], 200 -WindowStyle Hidden }
Start-Sleep 6
# By handle: its title changes as soon as it is typed in.
$note = (Get-Process notepad | ? MainWindowHandle -ne 0 | Select-Object -First 1).MainWindowHandle

function Cost($label) {
  At 960 600
  $m = @(); $k = @(); 1..5 | % { $m += $N::Moves(3000); $k += $N::Keys(2000) }
  $m = $m | Sort-Object; $k = $k | Sort-Object
  $cpu = ''
  if ($script:p -and -not $script:p.HasExited) {
    $script:p.Refresh(); $c = $script:p.TotalProcessorTime.TotalMilliseconds; [void]$N::Moves(20000); Start-Sleep -Milliseconds 500; $script:p.Refresh()
    $cpu = ", loomwm cpu for 20000 moves $($script:p.TotalProcessorTime.TotalMilliseconds - $c) ms"
  }
  "{0}: moves {1:n0} us, keys {2:n0} us (median of 5 runs, per injected event){3}" -f $label, $m[2], $k[2], $cpu
}
"--- baseline cost without loomwm"
Cost 'no loomwm'

Start-Loom
"--- (1) Caps Lock as Ctrl"
Focus 'ProbeA'; Clear-Said; Tap 0x7C; Start-Sleep -Milliseconds 200; "before: $(Said A.log)"
Focus $note; "front: $(Title)"
Set-Clipboard 'nothing'; [System.Windows.Forms.SendKeys]::SendWait('hello caps'); Start-Sleep -Milliseconds 300
Down 0x14; "holding Caps, down: $(Held)"; Tap 0x41; Tap 0x43; Up 0x14; Start-Sleep -Milliseconds 300
"clipboard after Caps+A Caps+C: '$(Get-Clipboard)'  down: $(Held)"
Tap 0x23; Down 0x14; Tap 0x56; Tap 0x56; Down 0x56; Down 0x56; Up 0x56; Up 0x14; Start-Sleep -Milliseconds 300
Down 0xA2; Tap 0x41; Tap 0x43; Up 0xA2; Start-Sleep -Milliseconds 300
"clipboard after Caps+V V V(repeat): '$(Get-Clipboard)'  down: $(Held)"
Focus 'ProbeA'; Clear-Said; Tap 0x7C; Start-Sleep -Milliseconds 200; "after: $(Said A.log)"

"--- (2) double tap"
Start-Sleep -Milliseconds 500
Down 0xA2; Tap 0x43; Up 0xA2; Down 0xA2; Tap 0x43; Up 0xA2; Start-Sleep -Milliseconds 700; "after Ctrl+C twice, front: $(Title)"
Start-Sleep -Milliseconds 500; Tap 0xA2; Tap 0xA2; Start-Sleep -Milliseconds 900; "after Ctrl Ctrl, front: $(Title)"; Tap 0x1B; Start-Sleep -Milliseconds 700
"after Escape, front: $(Title)"
Tap 0x14; Tap 0x14; Start-Sleep -Milliseconds 900; "after Caps Caps, front: $(Title)"; Tap 0x1B; Start-Sleep -Milliseconds 700
Tap 0xA2; At 500 450; Button 2; Button 4; Tap 0xA2; Start-Sleep -Milliseconds 700; "after Ctrl click Ctrl, front: $(Title)"

"--- (3) wheel, natural_scroll on"
Focus 'ProbeA'; Start-Sleep -Milliseconds 600; $m = Mid 'ProbeA'; At $m[0] $m[1]; Clear-Said
1..5 | % { Wheel 120 }; 1..2 | % { Wheel -40 }; $N::mouse_event(0x1000, 0, 0, 120, $z); Start-Sleep -Milliseconds 400
"probe got: $((Said A.log | ? { $_ -like 'wheel*' }) -join ' ')"

"--- (4) mod drag"
Start-Sleep 1; Show 'ProbeA'; Show 'ProbeB'
[void]$N::ShowWindow($note, 6); Start-Sleep 1; Focus 'ProbeA'; Start-Sleep 1; "now: $(Show 'ProbeA') | $(Show 'ProbeB')"
Clear-Said; $m = Mid 'ProbeA'; $b = Mid 'ProbeB'; At $m[0] $m[1]
Down 0xA4; Start-Sleep -Milliseconds 150; Button 2; Loom dump; Start-Sleep -Milliseconds 300; Glide $m[0] $m[1] ($b[0]+150) $b[1]; Start-Sleep -Milliseconds 100; "tiled, mid-drag: $(Show 'ProbeA')"; Button 4; Up 0xA4; Start-Sleep 1
Loom dump; Start-Sleep -Milliseconds 300; "tiled, dropped to the right of B: $(Show 'ProbeA') | $(Show 'ProbeB')"
Focus 'ProbeA'; Loom float; Start-Sleep 1; "floated: $(Show 'ProbeA')"
$m = Mid 'ProbeA'; At $m[0] $m[1]; Down 0xA4; Start-Sleep -Milliseconds 150; Button 2; Glide $m[0] $m[1] ($m[0]+200) ($m[1]+100); Button 4; Up 0xA4; Start-Sleep 1
"floating, moved by +200,+100: $(Show 'ProbeA')"
$r = Rect 'ProbeA'; $x = $r[2]-60; $y = $r[3]-60; At $x $y; Down 0xA4; Start-Sleep -Milliseconds 150; Button 8; Glide $x $y ($x-150) ($y-80); Button 16; Up 0xA4; Start-Sleep 1
"floating, right drag from bottom right by -150,-80: $(Show 'ProbeA')"
$m = Mid 'ProbeA'; At $m[0] $m[1]; Down 0xA4; Start-Sleep -Milliseconds 150; Button 2; Glide $m[0] $m[1] ($m[0]-300) ($m[1]-150); Start-Sleep -Milliseconds 100; "before Esc: $(Show 'ProbeA')"; Tap 0x1B; Start-Sleep -Milliseconds 800; "after Esc, button still down: $(Show 'ProbeA') front: $(Title)"; Button 4; Up 0xA4; Start-Sleep -Milliseconds 500
Loom float; Start-Sleep 1
$r = Rect 'ProbeB'; $x = $r[2]-60; $y = [int](($r[1]+$r[3])/2); "tiled before resize: $(Show 'ProbeA') | $(Show 'ProbeB')"
At $x $y; Down 0xA4; Start-Sleep -Milliseconds 150; Button 8; Glide $x $y ($x-200) $y; Button 16; Up 0xA4; Start-Sleep 1
"tiled after resize of B by -200: $(Show 'ProbeA') | $(Show 'ProbeB')"
"probes saw: $((Said A.log) + (Said B.log) | ? { $_ -match '^(down|up|menu|key 27)' })  (expected nothing)"
"--- mod wheel"
Focus 'ProbeA'; $m = Mid 'ProbeA'; At $m[0] $m[1]; Clear-Said
Down 0xA4; Start-Sleep -Milliseconds 150; "front: $(Title)"; Wheel -120; Start-Sleep -Milliseconds 700; "wheel down: $(Title)"; Wheel 120; Start-Sleep -Milliseconds 700; "wheel up: $(Title)"
Down 0xA0; Wheel -120; Start-Sleep -Milliseconds 900; "shift wheel down: front '$(Title)'"; Loom dump; Start-Sleep -Milliseconds 300; Wheel 120; Start-Sleep -Milliseconds 900; Up 0xA0; Up 0xA4; "shift wheel up: $(Title)"
"probes saw wheel: $((Said A.log) + (Said B.log) | ? { $_ -like 'wheel*' })  (expected nothing)"
At 500 600; Clear-Said; Button 2; Button 4; Start-Sleep -Milliseconds 300; "plain click without mod reaches the program: $((Said A.log) + (Said B.log))"

"--- (5) menu bar"
Loom workspace-1; Start-Sleep 1
Focus 'ProbeB'; Clear-Said; Tap 0xA4; Start-Sleep -Milliseconds 500; "control, Alt alone: menu=$(InMenu 'ProbeB') log: $(Said B.log)"; Tap 0x1B; Tap 0x1B; Start-Sleep -Milliseconds 300
Focus 'ProbeB'; Clear-Said; Down 0xA4; Tap 0x24; Up 0xA4; Start-Sleep -Milliseconds 800; "after Alt+Home (a shortcut of ours): front '$(Title)' menu=$(InMenu (Title)) log: $((Said A.log) + (Said B.log))"
Focus 'ProbeB'; Clear-Said; $m = Mid 'ProbeB'; At $m[0] $m[1]; Down 0xA4; Start-Sleep -Milliseconds 150; Button 2; Glide $m[0] $m[1] ($m[0]+30) $m[1]; Button 4; Up 0xA4; Start-Sleep -Milliseconds 800; "after Alt+drag: menu=$(InMenu 'ProbeB') log: $((Said A.log) + (Said B.log))  down: $(Held)"
Focus 'ProbeB'; Clear-Said; $m = Mid 'ProbeB'; At $m[0] $m[1]; Down 0xA4; Start-Sleep -Milliseconds 150; Wheel -120; Start-Sleep -Milliseconds 500; Wheel 120; Start-Sleep -Milliseconds 500; Up 0xA4; Start-Sleep -Milliseconds 500; "after Alt+wheel: menu=$(InMenu 'ProbeB') log: $((Said A.log) + (Said B.log))"

"--- (6) cost with hooks"
Cost 'remap + natural_scroll (both hooks)'
Start-Sleep 2; $p.Refresh(); $c = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep 10; $p.Refresh(); "cpu at rest over 10 s: $($p.TotalProcessorTime.TotalMilliseconds - $c) ms"
Show-Usage $p 'with everything'
Loom dump; Start-Sleep -Milliseconds 300

"--- (7) pause, dropped hooks, quit with Caps held"
Loom pause; Start-Sleep -Milliseconds 700; Focus 'ProbeA'; Clear-Said
Tap 0x14; Tap 0x7C; Start-Sleep -Milliseconds 300; "paused, Caps is Caps: $(Said A.log)"; Tap 0x14; $p.Refresh(); "threads paused: $($p.Threads.Count)"
Loom pause; Start-Sleep -Milliseconds 700; Clear-Said; Down 0x14; "resumed, holding Caps, down: $(Held)"
Loom pause; Start-Sleep -Milliseconds 700; "paused while Caps held, down: $(Held)"; Up 0x14
Loom pause; Start-Sleep -Milliseconds 700
[void]$N::NtSuspendProcess($p.Handle); $w = [Diagnostics.Stopwatch]::StartNew(); 1..15 | % { Tap 0x87 }; At 900 600; At 905 600; "keys while loomwm was frozen took $($w.ElapsedMilliseconds) ms"; [void]$N::NtResumeProcess($p.Handle); Start-Sleep 1
Tap 0x87; Start-Sleep -Milliseconds 300; Down 0x14; "after the freeze, holding Caps, down: $(Held)"; Up 0x14; "released, down: $(Held)"
Down 0x14; "holding Caps before quit, down: $(Held)"
Stop-Loom
"after quit with Caps still held, down: $(Held)"; Up 0x14; "released: $(Held)"

"--- (3b) wheel, no settings"
Start-Loom --plain
Focus 'ProbeA'; Start-Sleep -Milliseconds 600; $m = Mid 'ProbeA'; At $m[0] $m[1]; Clear-Said
1..5 | % { Wheel 120 }; 1..2 | % { Wheel -40 }; Start-Sleep -Milliseconds 400
"probe got: $((Said A.log | ? { $_ -like 'wheel*' }) -join ' ')"
Cost 'loomwm, no hooks'
Down 0xA4; Start-Sleep -Milliseconds 200; Cost 'loomwm, mod held (mouse hook only)'; Up 0xA4
Stop-Loom
"--- AltGr on a Spanish layout; mod=win; ctrl remapped to shift"
[void]$N::ShowWindow($note, 9); Start-Sleep 1
Add-Type -Namespace Lab -Name K -MemberDefinition @"
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern System.IntPtr LoadKeyboardLayoutW(string id, uint flags);
"@
$es = [Lab.K]::LoadKeyboardLayoutW('0000040a', 1)
Start-Loom --other
Focus $note; Start-Sleep 1; [void][Lab.U]::PostMessageW((Win $note), 0x50, [IntPtr]::Zero, $es); Start-Sleep 1
Down 0xA2; "left Ctrl held, down: $(Held)"; Up 0xA2; "released: $(Held)"
Tap 0x23; [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Down 0xA5; "AltGr held, down: $(Held)"; Tap 0x32; Up 0xA5; Start-Sleep -Milliseconds 300; "released: $(Held)"
Start-Sleep -Milliseconds 300; Set-Clipboard 'nothing'; Loom pause; Start-Sleep -Milliseconds 700; [void]$N::SetForegroundWindow((Win $note)); [System.Windows.Forms.SendKeys]::SendWait('^a'); Start-Sleep -Milliseconds 200; [System.Windows.Forms.SendKeys]::SendWait('^c'); Start-Sleep -Milliseconds 300
"last line after AltGr+2: '$((Get-Clipboard) | Select-Object -Last 1)'"; Loom pause; Start-Sleep -Milliseconds 700
Focus $note; $m = Mid $note; Show $note; At $m[0] $m[1]; Down 0x5B; Start-Sleep -Milliseconds 150; Button 2; Glide $m[0] $m[1] ($m[0]+60) ($m[1]+40); Button 4; Up 0x5B; Start-Sleep 1; "after Win+drag: $(Show $note) front '$(Title)' down: $(Held)"
Stop-Loom
