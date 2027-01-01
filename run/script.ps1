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
Rounds 'search' 4 100 { Loom search; Start-Sleep -Milliseconds 90; Loom search; Start-Sleep -Milliseconds 60 }
Rounds 'settings' 4 60 { Loom settings; Start-Sleep -Milliseconds 120; Loom settings; Start-Sleep -Milliseconds 100 }
function Page { foreach ($i in 1..6) { Down 0x11; Down 0x09; Up 0x09; Up 0x11; Start-Sleep -Milliseconds 120 } }
Loom settings; Start-Sleep -Milliseconds 900
Rounds 'pages of the settings' 4 10 { Page }
Loom settings; Start-Sleep -Milliseconds 900
Rounds 'move the window' 4 60 { param($i) Loom $(if ($i % 2) { 'move-right' } else { 'move-left' }); Start-Sleep -Milliseconds 140 }
Rounds 'width' 4 60 { Loom width-next; Start-Sleep -Milliseconds 140 }
Rounds 'mosaic' 4 40 { Loom mosaic; Start-Sleep -Milliseconds 140 }
Rounds 'many windows in the islands' 3 20 { Start-Process notepad; Start-Sleep -Milliseconds 350; Loom move-to-workspace-3; Start-Sleep -Milliseconds 200; Loom workspace-1; Start-Sleep -Milliseconds 200; Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Milliseconds 150 }
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"
