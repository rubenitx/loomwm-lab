# Every surface, in both materials and both languages.
param([string]$Look, [string]$Culture, [string]$Tag, [switch]$Short)
$send = { param($k, $ms = 350) [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
Set-Culture $Culture
Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"$Look`"`n[[workspace]]`nnumber = 2`nname = `"mail`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError "../out/err-$Tag.txt"
Start-Sleep -Seconds 4
Loom focus-first; Start-Sleep -Milliseconds 800
Save-Shot "$Tag-01-rest.png"
Move-To 941 26; Start-Sleep -Milliseconds 700; Save-Shot "$Tag-02-peek.png"; Move-To 1000 700
Loom overview; Start-Sleep -Milliseconds 1500; Save-Shot "$Tag-03-overview.png"; Loom overview; Start-Sleep -Milliseconds 900
Loom search; Start-Sleep -Milliseconds 900; Save-Shot "$Tag-04-search.png"
& $send 'pa'; Start-Sleep -Milliseconds 900; Save-Shot "$Tag-05-search-pa.png"
& $send '{BACKSPACE}'; & $send '{BACKSPACE}'; & $send 'mos'; Start-Sleep -Milliseconds 700; Save-Shot "$Tag-06-search-mos.png"
& $send 'zzz'; Start-Sleep -Milliseconds 700; Save-Shot "$Tag-07-search-none.png"; & $send '{ESC}' 700
Loom settings; Start-Sleep -Milliseconds 1500
foreach ($i in 1..7) { Save-Shot "$Tag-1$i-settings.png"; if ($i -eq 4) { Move-To 600 640; Start-Sleep -Milliseconds 1100; Save-Shot "$Tag-18-try.png"; Move-To 1700 900 }; & $send '{RIGHT}' 900 }
& $send '{ESC}' 900
Move-To 1840 26; Press; Release; Start-Sleep -Milliseconds 2400; Save-Shot "$Tag-20-status.png"; & $send '{ESC}' 700
Loom welcome; Start-Sleep -Milliseconds 2200
foreach ($i in 1..7) { Save-Shot "$Tag-3$i-welcome.png"; & $send '{ENTER}' 1000 }
& $send '{ESC}' 700
Loom pause; Start-Sleep -Milliseconds 600; Save-Shot "$Tag-40-paused.png"; Loom pause; Start-Sleep -Milliseconds 400
Loom quit; $p.WaitForExit(5000) | Out-Null; "$Tag exit: $($p.ExitCode)"
