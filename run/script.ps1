. ./head.ps1
Open-Desk
function Clock($t) { Loom clock; Start-Sleep -Milliseconds 1400; Save-Shot "$t.png"; & $send '{ESC}' 700 }
[Dpi]::Scale('\\.\DISPLAY1', 100); Start-Sleep -Seconds 3; Loom focus-first; Start-Sleep -Milliseconds 900
Away; Save-Shot es100-rest.png; Clock es100-battery
Loom pause; Start-Sleep -Milliseconds 800; Clock es100-paused; Loom pause; Start-Sleep -Milliseconds 800
Settings "[look]`nappearance = `"light`"$names"; Start-Sleep -Seconds 2; Clock es100-light
[Dpi]::Scale('\\.\DISPLAY1', 200); Start-Sleep -Seconds 3; Clock es200-light
Settings "[look]`nappearance = `"dark`"$names"; Start-Sleep -Seconds 2; Clock es200-dark
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 3; Clock es125-brief
Loom quit; $p.WaitForExit(6000) | Out-Null
Set-Culture en-US; $p = Start-Process ./loomwm.exe -PassThru; Start-Sleep -Seconds 5
Clock en125-brief
[Dpi]::Scale('\\.\DISPLAY1', 150); Start-Sleep -Seconds 3; Clock en150-brief
Loom pause; Start-Sleep -Milliseconds 800; Clock en150-brief-paused
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"
