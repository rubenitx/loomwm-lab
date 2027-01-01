# Closing browsers of one process that has windows on two workspaces: the keyboard never leaves the workspace.
. ./lib.ps1
. ./mouse.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
foreach ($i in 1..4) { Set-Content "C:\p$i.html" "<title>P$i</title><h1 style='font:90px Georgia'>P$i</h1>"; Start-Process $edge '--no-first-run', '--no-default-browser-check', '--disable-features=msEdgeOnRampFRE', '--new-window', "file:///C:/p$i.html"; Start-Sleep -Seconds 3 }
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null; Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
function State { & ./loomc.exe state | Where-Object { $_ -notmatch '^monitor' } | ForEach-Object { $_ -replace 'Kind.*\| ', '' -replace ' - Profile.*', '' } }
Loom focus-last; Start-Sleep -Milliseconds 800; Loom move-to-workspace-2; Start-Sleep -Milliseconds 900; Loom workspace-1; Start-Sleep -Milliseconds 900; Loom focus-last; Start-Sleep -Milliseconds 800; Loom move-to-workspace-2; Start-Sleep -Milliseconds 900
# Minimising with its button: the neighbour has the keyboard, not the other workspace.
Loom workspace-1; Start-Sleep -Milliseconds 900; Loom focus-first; Start-Sleep -Milliseconds 800; $was = Front; Add-Type -Namespace Lab -Name S -MemberDefinition '[DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int c);'; [void][Lab.S]::ShowWindow([Lab.U]::GetForegroundWindow(), 6); Start-Sleep -Milliseconds 1200; "$was minimised -> $(Front)"; State; [void][Lab.S]::ShowWindow([Lab.U]::GetForegroundWindow(), 6); Start-Sleep -Milliseconds 1200; "and the last one -> $(Front)"; State
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
