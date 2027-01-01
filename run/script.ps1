. ./head.ps1
Open-Desk
Loom focus-first; Start-Sleep -Milliseconds 1500; Away; Save-Shot d01-rest.png
Point 38 33 m1-mark.png; Away; Point 38 33 m2-mark.png; Move-To 40 34; Start-Sleep -Milliseconds 900; Save-Shot m3-mark.png; Away
Point 1838 33 m4-clock.png; Away
Loom clock; Start-Sleep -Milliseconds 1300; Point 1808 265 m5-arrow.png; & $send '{ESC}' 800
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"; Get-Content ../out/err.txt | Where-Object { $_ -notmatch '^command' } | Select-Object -First 5
