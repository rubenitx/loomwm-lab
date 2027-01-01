. ./stagehands.ps1
Settings "[look]`nappearance = `"dark`"`n[taskbar]`nstyle = `"hidden`"`n[[workspace]]`nnumber = 2`nname = `"Mail`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
Open-Desk
Loom focus-first; Start-Sleep -Seconds 2; Move-To 1500 1078; Save-Shot desk.png
Loom focus-last; Start-Sleep -Milliseconds 900; Loom move-to-workspace-2; Start-Sleep -Milliseconds 1200; Loom workspace-1; Start-Sleep -Milliseconds 1000; Loom focus-first; Start-Sleep -Milliseconds 900; Loom focus-right; Start-Sleep -Milliseconds 900
Loom overview; Start-Sleep -Milliseconds 1800; Save-Shot overview.png; Loom overview; Start-Sleep -Milliseconds 1200
Loom search; Start-Sleep -Milliseconds 900; [System.Windows.Forms.SendKeys]::SendWait('wi'); Start-Sleep -Milliseconds 1500; Save-Shot search.png; [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 900
Loom settings; Start-Sleep -Milliseconds 1800; Save-Shot strip.png; foreach ($n in 'islands', 'light', 'shortcuts', 'keyboard', 'programs', 'general') { [System.Windows.Forms.SendKeys]::SendWait('{RIGHT}'); Start-Sleep -Milliseconds 1100; Save-Shot "$n.png" }; Loom settings; Start-Sleep -Milliseconds 1200
Loom mosaic; Start-Sleep -Milliseconds 2200; Save-Shot mosaic.png; Loom mosaic; Start-Sleep -Milliseconds 1500
Loom welcome; Start-Sleep -Milliseconds 3000; Save-Shot welcome.png; [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep -Milliseconds 1200; Save-Shot welcome2.png; [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 1000
Move-To 1840 26; Press; Release; Start-Sleep -Milliseconds 2400; Save-Shot clock.png; [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 800; Move-To 1500 1078
Settings "[look]`nappearance = `"light`"`n[taskbar]`nstyle = `"hidden`""; Start-Sleep -Seconds 2; Loom settings; Start-Sleep -Milliseconds 1800; Save-Shot strip-light.png; Loom settings; Start-Sleep -Milliseconds 1200
Loom search; Start-Sleep -Milliseconds 1500; Save-Shot search-light.png; [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 800
Loom quit; $p.WaitForExit(5000) | Out-Null; "exit: $($p.ExitCode)"
