. ./lib.ps1
. ./mouse.ps1
Add-Type -Namespace Lab -Name Q -MemberDefinition '[DllImport("user32.dll")] public static extern uint GetGuiResources(System.IntPtr p, uint f);'
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null
Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""
Remove-Item dialog.txt -ErrorAction SilentlyContinue
Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', (Resolve-Path forms.ps1).Path, '-N', '5' -WorkingDirectory $PWD
Start-Sleep -Seconds 5
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Seconds 4
function Usage($what) { $p.Refresh(); "{0,-26} private={1:n2} MB handles={2} threads={3} gdi={4} user={5} cpu={6:n0} ms" -f $what, ($p.PrivateMemorySize64 / 1MB), $p.HandleCount, $p.Threads.Count, [Lab.Q]::GetGuiResources($p.Handle, 0), [Lab.Q]::GetGuiResources($p.Handle, 1), $p.TotalProcessorTime.TotalMilliseconds }
Usage 'start'
function Rounds([string]$name, [int]$rounds, [int]$times, [scriptblock]$what) { foreach ($r in 1..$rounds) { foreach ($i in 1..$times) { & $what $i }; Start-Sleep -Seconds 2; Usage "$name x $($r * $times)" } }
Rounds 'search' 6 100 { Loom search; Start-Sleep -Milliseconds 90; Loom search; Start-Sleep -Milliseconds 60 }
Rounds 'search and type' 4 50 { param($i) Loom search; Start-Sleep -Milliseconds 120; foreach ($c in 0x57, 0x49, 0x4E) { Down $c; Up $c }; Start-Sleep -Milliseconds 60; Down 0x1B; Up 0x1B; Start-Sleep -Milliseconds 120 }
Rounds 'settings' 6 60 { Loom settings; Start-Sleep -Milliseconds 120; Loom settings; Start-Sleep -Milliseconds 100 }
Rounds 'overview' 4 60 { Loom overview; Start-Sleep -Milliseconds 120; Loom overview; Start-Sleep -Milliseconds 100 }
Rounds 'focus' 4 100 { param($i) Loom $(if ($i % 2) { 'focus-first' } else { 'focus-last' }); Start-Sleep -Milliseconds 90 }
Rounds 'workspace' 4 60 { param($i) Loom $(if ($i % 2) { 'workspace-2' } else { 'workspace-1' }); Start-Sleep -Milliseconds 120 }
Rounds 'a window comes and goes' 4 25 { Start-Process notepad; Start-Sleep -Milliseconds 400; Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Milliseconds 200 }
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"
