. ./head.ps1
Open-Desk
Loom focus-first; Start-Sleep -Milliseconds 1500
function Mark($x) { [Console]::Error.WriteLine($x) }
Away; Point 985 33 a1-cell.png; Point 38 33 a2-cell-then-mark.png; Move-To 39 33; Start-Sleep -Milliseconds 900; Save-Shot a3-nudged.png
Away; Point 1838 33 b1-clock.png; Point 38 33 b2-clock-then-mark.png; Move-To 39 33; Start-Sleep -Milliseconds 900; Save-Shot b3-nudged.png
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"; Get-Content ../out/err.txt | Where-Object { $_ -match '^trace' } | Select-Object -First 60
