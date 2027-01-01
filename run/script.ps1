. ./stagehands.ps1
. ./scale.ps1
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
$send = { param($k, $ms = 350) [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
Settings "[look]`nappearance = `"dark`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
Open-Desk
Loom focus-last; Start-Sleep -Milliseconds 800; Loom move-to-workspace-3; Start-Sleep -Milliseconds 1000; Loom workspace-1; Start-Sleep -Milliseconds 900; Loom focus-last; Start-Sleep -Milliseconds 800; Loom move-to-workspace-2; Start-Sleep -Milliseconds 1000; Loom workspace-1; Start-Sleep -Milliseconds 800; Loom focus-first; Start-Sleep -Milliseconds 900
Move-To 300 700
foreach ($s in 100, 150, 125, 100, 200) {
  [Dpi]::Scale('\\.\DISPLAY1', $s); Start-Sleep -Milliseconds 900; Save-Shot "k$s-during.png"; Start-Sleep -Milliseconds 4200
  Save-Shot "k$s-rest.png"; & ./loomc.exe state | Where-Object { $_ -notmatch '^monitor' } | ForEach-Object { "  $s $_" }
  Loom overview; Start-Sleep -Milliseconds 1700; Save-Shot "k$s.png"; & $send '{ESC}' 900
}
Show-Usage $p 'rest'; Start-Sleep -Seconds 5; Show-Usage $p '5 s later'
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"; Get-Content ../out/err.txt | Where-Object { $_ -notmatch '^command' } | Select-Object -First 5
