. ./lib.ps1
. ./mouse.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null
Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`"`nfocus = `"aura`"`n[input]`nremap = { capslock = `"ctrl`" }`nnatural_scroll = true"
Remove-Item dialog.txt -ErrorAction SilentlyContinue
Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', (Resolve-Path forms.ps1).Path, '-N', '8' -WorkingDirectory $PWD
Start-Process explorer C:\Windows; Start-Process mspaint
Start-Sleep -Seconds 5
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Seconds 3
$rnd = New-Object System.Random 7
$all = $Commands | Where-Object { $_ -notin 'quit', 'pause', 'reload', 'close', 'welcome' }
function Usage($what) { $p.Refresh(); "{0,-22} private={1:n1} MB handles={2} threads={3} cpu={4:n0} ms" -f $what, ($p.PrivateMemorySize64 / 1MB), $p.HandleCount, $p.Threads.Count, $p.TotalProcessorTime.TotalMilliseconds }
Usage 'start'
$done = 0
foreach ($round in 1..6) {
  foreach ($i in 1..220) {
    if ($p.HasExited) { "DIED after $done commands, exit $($p.ExitCode)"; break }
    $c = $all[$rnd.Next($all.Count)]; Loom $c; $done++
    Start-Sleep -Milliseconds $rnd.Next(4, 90)
    if ($i % 37 -eq 0) { Start-Process notepad }
    if ($i % 53 -eq 0) { Get-Process notepad -ErrorAction SilentlyContinue | Select-Object -First 1 | ForEach-Object { $_.CloseMainWindow() | Out-Null } }
    if ($i % 71 -eq 0) { Move-To $rnd.Next(20, 1900) $rnd.Next(20, 1060); Press; Release }
  }
  Usage "after $done commands"
}
# back to something simple
Down 0x1B; Up 0x1B; Down 0x1B; Up 0x1B; Start-Sleep -Milliseconds 800
Loom workspace-1; Start-Sleep -Seconds 3; Save-Shot s1.png
$a = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 5; $p.Refresh(); "idle 5 s: {0:n0} ms" -f ($p.TotalProcessorTime.TotalMilliseconds - $a)
"=== state"; & ./loomc.exe state | ForEach-Object { "  $_" }
& ./loomc.exe state | Where-Object { $_ -match 'shown=true want (-?\d+),(-?\d+) (\d+)x(\d+) real (-?\d+),(-?\d+) (\d+)x(\d+)' } | ForEach-Object { $null = $_ -match 'want (-?\d+),(-?\d+) (\d+)x(\d+) real (-?\d+),(-?\d+) (\d+)x(\d+)'; $m = $Matches; if ([int]$m[1] -lt 1920 -and ([int]$m[1] + [int]$m[3]) -gt 0 -and ([Math]::Abs([int]$m[1] - [int]$m[5]) -gt 3 -or [Math]::Abs([int]$m[3] - [int]$m[7]) -gt 40)) { "  NOT WHERE IT SHOULD: $_" } }
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"; Start-Sleep -Seconds 1; Save-Shot s2.png
"--- err"; Get-Content ../out/err.txt | Where-Object { $_ -notmatch '^command' } | Select-Object -First 40
"left running: $((Get-Process loomwm -ErrorAction SilentlyContinue | Measure-Object).Count)"
