. ./head.ps1
Start-Process notepad; Start-Sleep -Seconds 3
Away; Save-Shot f-rest.png
Loom pause; Start-Sleep -Milliseconds 900; Move-To 1830 33; Start-Sleep -Milliseconds 500; Press; Release; Start-Sleep -Milliseconds 1500; Save-Shot f-paused.png; & $send '{ESC}' 700; Loom pause; Start-Sleep -Milliseconds 700
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"; Get-Content ../out/err.txt | Where-Object { $_ -notmatch '^command' } | Select-Object -First 5
