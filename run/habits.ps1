. ./lib.ps1
. ./mouse.ps1
Add-Type -Namespace Lab -Name H -MemberDefinition @"
[DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int cmd);
[DllImport("user32.dll")] public static extern bool SetWindowPos(System.IntPtr h, System.IntPtr a, int x, int y, int w, int he, uint f);
[DllImport("user32.dll")] public static extern bool GetWindowRect(System.IntPtr h, int[] r);
[DllImport("user32.dll")] public static extern bool IsZoomed(System.IntPtr h);
[DllImport("user32.dll")] public static extern bool IsIconic(System.IntPtr h);
"@
function W($t) { [Lab.U]::FindWindowW([NullString]::Value, $t) }
function At($t) { $r = [int[]]::new(4); [void][Lab.H]::GetWindowRect((W $t), $r); $s = ''; if ([Lab.H]::IsZoomed((W $t))) { $s = ' MAXIMISED' }; if ([Lab.H]::IsIconic((W $t))) { $s = ' minimised' }; "$t $($r[0]),$($r[1]) $($r[2]-$r[0])x$($r[3]-$r[1])$s" }
function State($what) { "=== $what"; & ./loomc.exe state | Where-Object { $_ -match '^[* ] w' } | ForEach-Object { '  ' + ($_ -replace 'Kind\.', '' -replace 'shown=', 's=' -replace ' Windows PowerShell 5.1', '') } }
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null
Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""
Remove-Item dialog.txt -ErrorAction SilentlyContinue
Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', (Resolve-Path forms.ps1).Path, '-N', '5' -WorkingDirectory $PWD
Start-Sleep -Seconds 5
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Seconds 3
State 'start'
Loom focus-first; Start-Sleep -Milliseconds 900
$sh = New-Object -ComObject Shell.Application
$sh.MinimizeAll(); Start-Sleep -Seconds 2; State 'everything minimised (Win+D)'; Save-Shot h1.png
$sh.UndoMinimizeALL(); Start-Sleep -Seconds 3; State 'and back'; Front
[void][Lab.H]::ShowWindow((W 'W2'), 6); Start-Sleep -Milliseconds 1200; State 'W2 minimised'
[void][Lab.H]::ShowWindow((W 'W2'), 9); Start-Sleep -Milliseconds 1500; State 'W2 back'
[void][Lab.H]::ShowWindow((W 'W3'), 3); Start-Sleep -Milliseconds 2000; State 'W3 maximised with its button'; At 'W3'; Save-Shot h2.png
[void][Lab.H]::ShowWindow((W 'W3'), 3); Start-Sleep -Milliseconds 2000; State 'W3 maximised again'; At 'W3'
[void][Lab.H]::SetWindowPos((W 'W3'), [IntPtr]::Zero, 300, 300, 500, 400, 0x14); Start-Sleep -Milliseconds 100; At 'W3'; Start-Sleep -Milliseconds 1200; State 'W3 moved itself'; At 'W3'
Start-Sleep -Seconds 4
Loom focus-last; Start-Sleep -Milliseconds 900; Front; Down 0x5B; Down 0x25; Up 0x25; Up 0x5B; Start-Sleep -Milliseconds 150; 'right after Win+Left:'; At 'W5'; Start-Sleep -Milliseconds 1500; State 'after Win+Left'
Down 0x5B; Down 0x26; Up 0x26; Up 0x5B; Start-Sleep -Milliseconds 2200; State 'after Win+Up (maximise)'
Down 0x5B; Down 0x26; Up 0x26; Up 0x5B; Start-Sleep -Milliseconds 2200; State 'after Win+Up again'
Loom focus-first; Start-Sleep -Milliseconds 900; Set-Content dialog.txt 1; Start-Sleep -Milliseconds 1200; '=== a dialog of W1'; At 'W1'; At 'Dialog of W1'; Front; Save-Shot h3.png
Loom focus-last; Start-Sleep -Milliseconds 1300; 'at the other end:'; At 'W1'; At 'Dialog of W1'; Front; Save-Shot h4.png
Loom focus-first; Start-Sleep -Milliseconds 1300; 'and back:'; At 'W1'; At 'Dialog of W1'; Front
Loom float; Start-Sleep -Milliseconds 900; 'floating:'; At 'W1'; At 'Dialog of W1'
[void][Lab.H]::SetWindowPos((W 'W1'), [IntPtr]::Zero, 500, 400, 0, 0, 0x15); Start-Sleep -Milliseconds 900; 'moved by its program:'; State 'floating W1'
Loom float; Start-Sleep -Milliseconds 900
"=== mouse"
function Cost($what, $x, $y) { Move-To $x $y; Start-Sleep -Milliseconds 300; $p.Refresh(); $c = $p.TotalProcessorTime.TotalMilliseconds; $sw = [Diagnostics.Stopwatch]::StartNew(); foreach ($i in 1..6000) { [Lab.M]::mouse_event(1, $(if ($i % 2) { 3 } else { [uint32]::MaxValue - 2 }), 0, 0, [IntPtr]::Zero) }; $t = $sw.ElapsedMilliseconds; Start-Sleep -Milliseconds 400; $p.Refresh(); "$what : 6000 moves in $t ms, loomwm cpu $($p.TotalProcessorTime.TotalMilliseconds - $c) ms" }
Cost 'over a managed window' 500 600
Cost 'over the wallpaper' 700 50
Cost 'over the taskbar' 960 1060
Cost 'over an island' 960 26
"=== the shell starts again"
"work area before: $([System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea)"
Stop-Process -Name explorer -Force; Start-Sleep -Seconds 6; if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer; Start-Sleep -Seconds 6 }
"work area after: $([System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea)"; Save-Shot h5.png; State 'after the shell started again'
Show-Usage $p 'end'
$a = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 4; $p.Refresh(); "idle 4 s: {0:n0} ms" -f ($p.TotalProcessorTime.TotalMilliseconds - $a)
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"; Get-Content ../out/err.txt | Select-Object -First 40
