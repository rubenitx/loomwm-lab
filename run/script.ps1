# Bench for keyboard and mouse (I1-I7). Needs input-probe.ps1 beside it, and a loomwm built with
# remap capslock=ctrl, natural_scroll, double_tap ctrl=search (--plain: no settings; --other:
# mod=win, remap ctrl=shift). Settings are not read from a file yet: pass them in app/main.blood.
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
  $a = @('--log'); if ($how) { $a += $how }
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
Cost 'both hooks, A'; Cost 'both hooks, B'
Stop-Loom
Start-Loom --plain
Down 0xA4; Start-Sleep -Milliseconds 200; Cost 'mouse hook only, A'; Cost 'mouse hook only, B'; Up 0xA4
Cost 'no hooks'
Stop-Loom
