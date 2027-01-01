. ./head.ps1
Open-Desk
Loom focus-last; Start-Sleep -Milliseconds 800; Loom move-to-workspace-3; Start-Sleep -Milliseconds 1000; Loom workspace-1; Start-Sleep -Milliseconds 900; Loom focus-last; Start-Sleep -Milliseconds 800; Loom move-to-workspace-2; Start-Sleep -Milliseconds 1000; Loom workspace-1; Start-Sleep -Milliseconds 800; Loom focus-first; Start-Sleep -Milliseconds 900
function S { $script:scale }
function Bar-Shots($s, $t) {
  $script:y = [int](26 * $s)
  Away; Save-Shot "$t-rest.png"
  Point ([int](960 - 26 * $s)) $y "$t-point-code.png"; Point ([int](960 + 2 * $s)) $y "$t-point-dim.png"
  Point ([int](30 * $s)) $y "$t-point-mark.png"
  Point ([int](1920 - 72 * $s)) $y "$t-point-clock.png"; Point ([int](30 * $s)) $y "$t-clock-then-mark.png"; Away
}
function Surfaces($s, $t) {
  Loom overview; Start-Sleep -Milliseconds 1600; Save-Shot "$t-overview.png"; Move-To 1060 ([int](1080 * 0.2)); Start-Sleep -Milliseconds 700; Save-Shot "$t-overview-point.png"; Loom overview; Start-Sleep -Milliseconds 900; Away
  Loom search; Start-Sleep -Milliseconds 900; Save-Shot "$t-search-empty.png"; & $send 'co' 900; Save-Shot "$t-search-co.png"; & $send '{ESC}' 600
  Loom search; Start-Sleep -Milliseconds 700; & $send 'configura' 900; Save-Shot "$t-search-config.png"; & $send '{ESC}' 600
  Loom clock; Start-Sleep -Milliseconds 1300; Save-Shot "$t-clock.png"; & $send '{ESC}' 700
}
Bar-Shots 1.25 d125
Away; Move-To ([int](960 - 26 * 1.25)) 33; Record-Region 800 0 320 66 600 grow; Start-Sleep -Milliseconds 300; Move-To 960 700; Record-Region 800 0 320 66 600 shrink; Save-Shot d125-after.png
Surfaces 1.25 d125
Loom search; Start-Sleep -Milliseconds 700; & $send 'programa' 900; Save-Shot d125-search-programa.png; & $send '{ESC}' 600
Loom search; Start-Sleep -Milliseconds 700; & $send 'recargar' 900; Save-Shot d125-search-action.png; & $send '{ESC}' 600
Loom clock; Start-Sleep -Milliseconds 1200; & $send '{LEFT}' 900; Save-Shot d125-clock-dec.png; Move-To 1794 607; Start-Sleep -Milliseconds 700; Save-Shot d125-clock-button.png; & $send '{ESC}' 700; Away
Loom settings; Start-Sleep -Milliseconds 1600; foreach ($i in 1..3) { & $send '{RIGHT}' 900 }; Save-Shot d125-set4.png; & $send '{RIGHT}' 900; Save-Shot d125-set5.png; & $send '{ESC}' 900
Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' loomwm 'x'; Loom pause; Start-Sleep -Milliseconds 700
Loom clock; Start-Sleep -Milliseconds 1200; Save-Shot d125-clock-battery-paused.png; & $send '{ESC}' 700; Loom pause; Start-Sleep -Milliseconds 700
Settings "[look]`nappearance = `"light`"$names"; Start-Sleep -Seconds 2
Bar-Shots 1.25 l125; Surfaces 1.25 l125
Remove-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' loomwm
Loom quit; $p.WaitForExit(6000) | Out-Null
Set-Culture en-US
Settings "[look]`nappearance = `"dark`"$names"
function Restart { $script:p = Start-Process ./loomwm.exe -PassThru; Start-Sleep -Seconds 5; Loom focus-first; Start-Sleep -Milliseconds 900 }
[Dpi]::Scale('\\.\DISPLAY1', 100); Start-Sleep -Seconds 2; Restart; Bar-Shots 1.0 e100; Surfaces 1.0 e100
[Dpi]::Scale('\\.\DISPLAY1', 150); Start-Sleep -Seconds 3; Bar-Shots 1.5 e150; Surfaces 1.5 e150
[Dpi]::Scale('\\.\DISPLAY1', 200); Start-Sleep -Seconds 3; Bar-Shots 2.0 e200; Surfaces 2.0 e200
Settings "[look]`nappearance = `"light`"$names"; Start-Sleep -Seconds 2; Bar-Shots 2.0 p200; Surfaces 2.0 p200
Settings "[look]`nappearance = `"dark`"$names"
Set-DisplayResolution -Width 1280 -Height 720 -Force | Out-Null; Start-Sleep -Seconds 3; [Dpi]::Scale('\\.\DISPLAY1', 150); Start-Sleep -Seconds 3
Loom clock; Start-Sleep -Milliseconds 1500; Save-Shot s720-clock.png; & $send '{ESC}' 700
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"; Get-Content ../out/err.txt | Where-Object { $_ -notmatch '^command' } | Select-Object -First 5
