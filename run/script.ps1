. ./lib.ps1
. ./mouse.ps1
Add-Type -Namespace Lab -Name Q -MemberDefinition '[DllImport("user32.dll")] public static extern uint GetGuiResources(System.IntPtr p, uint f);'
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null
Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`"`nfocus = `"aura`"`n[input]`nremap = { capslock = `"ctrl`" }`nnatural_scroll = true"
Remove-Item dialog.txt -ErrorAction SilentlyContinue
Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', (Resolve-Path forms.ps1).Path, '-N', '8' -WorkingDirectory $PWD
Start-Process explorer C:\Windows
Start-Sleep -Seconds 5
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Seconds 4
$rnd = New-Object System.Random 2027
$all = $Commands | Where-Object { $_ -notin 'quit', 'pause', 'reload', 'close', 'welcome' }
function Calm {
  foreach ($i in 1..4) { Down 0x1B; Up 0x1B; Start-Sleep -Milliseconds 120 }
  Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force
  Start-Sleep -Milliseconds 600
  Loom workspace-1; Start-Sleep -Seconds 3
}
function Usage($what) { $p.Refresh(); "{0,-22} private={1:n1} MB ws={6:n1} handles={2} threads={3} gdi={4} user={5} cpu={7:n0} ms" -f $what, ($p.PrivateMemorySize64 / 1MB), $p.HandleCount, $p.Threads.Count, [Lab.Q]::GetGuiResources($p.Handle, 0), [Lab.Q]::GetGuiResources($p.Handle, 1), ($p.WorkingSet64 / 1MB), $p.TotalProcessorTime.TotalMilliseconds }
Usage 'start'
$done = 0
foreach ($round in 1..16) {
  foreach ($i in 1..400) {
    if ($p.HasExited) { "DIED after $done commands, exit $($p.ExitCode)"; break }
    Loom $all[$rnd.Next($all.Count)]; $done++
    Start-Sleep -Milliseconds $rnd.Next(3, 45)
    if ($i % 90 -eq 0) { Start-Process notepad }
    if ($i % 71 -eq 0) { Move-To $rnd.Next(20, 1900) $rnd.Next(20, 1060); Press; Release }
  }
  Calm
  Usage "after $done commands"
}
Save-Shot s1.png
$a = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 20; $p.Refresh(); "idle 20 s: {0:n0} ms" -f ($p.TotalProcessorTime.TotalMilliseconds - $a)
"=== one thing at a time, 150 times each"
foreach ($pair in @(@('focus-right', 'focus-left'), @('workspace-2', 'workspace-1'), @('overview', 'overview'), @('search', 'search'), @('settings', 'settings'), @('mosaic', 'mosaic'), @('fullscreen', 'fullscreen'), @('reload', 'reload'))) {
  foreach ($i in 1..75) { Loom $pair[0]; Start-Sleep -Milliseconds 70; Loom $pair[1]; Start-Sleep -Milliseconds 70 }
  Calm; Usage ("150 x " + $pair[0])
}
"=== windows coming and going, 120"
foreach ($i in 1..120) { $n = Start-Process notepad -PassThru; Start-Sleep -Milliseconds 220; if ($i % 4 -eq 0) { Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force } }
Calm; Usage '120 windows'
"=== state"; & ./loomc.exe state | ForEach-Object { "  $_" }
& ./loomc.exe state | Where-Object { $_ -match 'shown=true want (-?\d+),(-?\d+) (\d+)x(\d+) real (-?\d+),(-?\d+) (\d+)x(\d+)' } | ForEach-Object { $null = $_ -match 'want (-?\d+),(-?\d+) (\d+)x(\d+) real (-?\d+),(-?\d+) (\d+)x(\d+)'; $m = $Matches; if ([int]$m[1] -lt 1920 -and ([int]$m[1] + [int]$m[3]) -gt 0 -and ([Math]::Abs([int]$m[1] - [int]$m[5]) -gt 3 -or [Math]::Abs([int]$m[3] - [int]$m[7]) -gt 40)) { "  NOT WHERE IT SHOULD: $_" } }
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"; Start-Sleep -Seconds 1; Save-Shot s2.png
"--- err"; Get-Content ../out/err.txt | Where-Object { $_ -notmatch '^command' } | Select-Object -First 40
"left running: $((Get-Process loomwm -ErrorAction SilentlyContinue | Measure-Object).Count)"
