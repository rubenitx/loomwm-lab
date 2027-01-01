. ./stagehands.ps1
. ./scale.ps1
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
$send = { param($k, $ms = 350) [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
Set-Culture es-ES
Settings "[look]`nappearance = `"dark`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 5
function Mark($t) { Add-Content ../out/steps.txt "$([DateTime]::Now.ToString('HH:mm:ss.fff')) $t" }
Open-Desk
Loom focus-first; Start-Sleep -Milliseconds 1500
foreach ($round in 1..2) {
Loom search; Start-Sleep -Milliseconds 700; & $send 'co' 500; & $send 'nfig' 500; & $send '{BACKSPACE}' 300; & $send '{ESC}' 700
Loom clock; Start-Sleep -Milliseconds 900; & $send '{ESC}' 700
Loom settings; Start-Sleep -Milliseconds 1500; foreach ($i in 1..7) { & $send '{RIGHT}' 700 }; & $send '{ESC}' 700
Loom overview; Start-Sleep -Milliseconds 1200; & $send '{RIGHT}' 500; & $send '{RIGHT}' 500; & $send '{ESC}' 800
Loom welcome; Start-Sleep -Milliseconds 2200; foreach ($i in 1..7) { & $send '{ENTER}' 800 }; & $send '{ESC}' 700
foreach ($c in 'focus-right','focus-right','focus-left','move-right','workspace-next','workspace-previous','move-to-workspace-2','workspace-2','workspace-1','mosaic','mosaic','float','float','width-next','width-previous','fullscreen','fullscreen') { Loom $c; Start-Sleep -Milliseconds 650 }
Start-Process notepad; Start-Sleep -Milliseconds 2500; Start-Process explorer C:\Windows; Start-Sleep -Milliseconds 2500; Loom close; Start-Sleep -Milliseconds 1200; Loom close; Start-Sleep -Milliseconds 1200
}
Start-Sleep -Seconds 62; Loom search; Start-Sleep -Milliseconds 300; & $send 'notepad' 900; & $send '{ESC}' 700
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"; Get-Content ../out/err.txt | Select-Object -First 200
