. ./stagehands.ps1
. ./scale.ps1
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
$send = { param($k, $ms = 350) [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
$names = "`n[taskbar]`nstyle = `"hidden`"`n[[workspace]]`nnumber = 1`nname = `"Web`"`n[[workspace]]`nnumber = 2`nname = `"Term`"`n[[workspace]]`nnumber = 3`nname = `"Comms`"`n[[workspace]]`nnumber = 5`nname = `"Cursor`""
Set-Culture es-ES
Settings "[look]`nappearance = `"dark`"$names"
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
Open-Desk
Loom focus-first; Start-Sleep -Milliseconds 1500; Move-To 1500 1078; Save-Shot d01-rest.png
Move-To 985 33; Start-Sleep -Milliseconds 900; Save-Shot d02-point.png; Move-To 1838 33; Start-Sleep -Milliseconds 700; Save-Shot d03-point-clock.png; Move-To 38 33; Start-Sleep -Milliseconds 700; Save-Shot d04-point-mark.png; Move-To 1500 1078
Loom focus-last; Start-Sleep -Milliseconds 800; Loom move-to-workspace-3; Start-Sleep -Milliseconds 1000; Loom workspace-1; Start-Sleep -Milliseconds 900; Loom focus-last; Start-Sleep -Milliseconds 800; Loom move-to-workspace-2; Start-Sleep -Milliseconds 1000; Loom workspace-1; Start-Sleep -Milliseconds 800; Loom focus-first; Start-Sleep -Milliseconds 900; Save-Shot d05-three.png
Loom overview; Start-Sleep -Milliseconds 1700; Save-Shot d06-overview.png; Move-To 760 470; Start-Sleep -Milliseconds 800; Save-Shot d07-overview-point.png; Loom overview; Start-Sleep -Milliseconds 1000; Move-To 1500 1078
Loom search; Start-Sleep -Milliseconds 1000; Save-Shot d08-search.png; & $send 'co' 1100; Save-Shot d09-search-co.png; & $send 'nfig' 1100; Save-Shot d10-search-config.png; & $send 'zzq' 800; Save-Shot d11-search-none.png; & $send '{ESC}' 800
Loom clock; Start-Sleep -Milliseconds 1300; Save-Shot d12-clock.png; Move-To 1790 59; Start-Sleep -Milliseconds 600; Save-Shot d13-clock-point.png; & $send '{ESC}' 800; Move-To 1500 1078
Loom settings; Start-Sleep -Milliseconds 1700; foreach ($i in 1..7) { Save-Shot "d2$i-settings.png"; & $send '{RIGHT}' 1100 }; & $send '{ESC}' 900
Loom welcome; Start-Sleep -Milliseconds 2600; foreach ($i in 1..7) { Save-Shot "d3$i-welcome.png"; & $send '{ENTER}' 1100 }; & $send '{ESC}' 900
Loom focus-first; Start-Sleep -Milliseconds 500; Loom mosaic; Start-Sleep -Milliseconds 1300; Save-Shot d40-mosaic.png; Loom mosaic; Start-Sleep -Milliseconds 900; Loom float; Start-Sleep -Milliseconds 1100; Save-Shot d41-float.png; Loom float; Start-Sleep -Milliseconds 900
Loom pause; Start-Sleep -Milliseconds 800; Save-Shot d42-paused.png; Loom pause; Start-Sleep -Milliseconds 700
Settings "[look]`nappearance = `"light`"`nfocus = `"aura`"$names"; Start-Sleep -Seconds 2; Save-Shot l01-rest.png
Loom overview; Start-Sleep -Milliseconds 1700; Save-Shot l06-overview.png; Loom overview; Start-Sleep -Milliseconds 1000
Loom search; Start-Sleep -Milliseconds 800; & $send 'vi' 1100; Save-Shot l09-search.png; & $send '{ESC}' 800; Loom clock; Start-Sleep -Milliseconds 1300; Save-Shot l12-clock.png; & $send '{ESC}' 800
Loom settings; Start-Sleep -Milliseconds 1700; foreach ($i in 1..3) { Save-Shot "l2$i-settings.png"; & $send '{RIGHT}' 1100 }; & $send '{ESC}' 900
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"; Get-Content ../out/err.txt | Where-Object { $_ -notmatch '^command' } | Select-Object -First 5
