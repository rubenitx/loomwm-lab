# Programs like PowerBuilder's: unaware of the scale, MDI, response windows.
. ./lib.ps1
. ./mouse.ps1
. ./scale.ps1
. ./prog.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
& C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe /nologo /target:winexe /out:pb.exe /r:System.Windows.Forms.dll /r:System.Drawing.dll pb.cs
function Tell($c) { Set-Content pb.cmd $c; Start-Sleep -Milliseconds 300 }
foreach ($pct in 100, 125) {
  Set-Scale $pct
  Start-Process notepad; Start-Sleep -Seconds 2
  Start-Wm
  $a = Arrive 'pb' { Start-Process ./pb.exe -ArgumentList 'pb.cmd', 'max' } 'Frame'
  P1 PB $a; Save-Shot "pb-$pct-a.png"
  if ($a) {
    $h = $a.H
    Check PB P2 'splash left no trace' (@(Seats | Where-Object Title -eq 'Splash').Count -eq 0) 'no seat' (Layout)
    Belongs PB pb 'menu' $h { Tell 'menu' } { Tell 'menuoff' } -nokeys
    Belongs PB pb 'tooltip' $h { Tell 'tip' } $null -nokeys
    Belongs PB pb 'response window' $h { Tell 'dialog' } $null
    $d = @(Wins pb | Where-Object Title -eq 'Respuesta')[0]
    if ($d) {
      Save-Shot "pb-$pct-b.png"
      $o = [Px]::Get([IntPtr]$h); Check PB P2 'response window centred on the frame' ([math]::Abs(($d.X + $d.W / 2) - ($o.X + $o.W / 2)) -lt 30) "centre $($o.X + $o.W / 2)" "centre $($d.X + $d.W / 2)"
      Belongs PB pb 'drop-down list' $d.H { Tell 'combo' } { Tell 'combooff' } -nokeys
      Belongs PB pb 'calendar' $d.H { Tell 'calendar' } { [System.Windows.Forms.SendKeys]::SendWait('{ESC}') } -nokeys
      Belongs PB pb 'message box over the modal' $d.H { Tell 'msgbox' } $null
      Save-Shot "pb-$pct-c.png"
      # The keyboard after leaving and coming back with a modal open.
      Loom focus-left; Start-Sleep -Milliseconds 900; "    away: front=$(Front)"; Loom focus-right; Start-Sleep -Milliseconds 900
      $f = [Px]::Get([Px]::GetForegroundWindow()); Check PB P2 'keyboard back to the message box' ($f.Title -eq 'Aviso') 'Aviso' $f.Title
      Loom workspace-next; Start-Sleep -Milliseconds 1200; Save-Shot "pb-$pct-d.png"; Loom workspace-previous; Start-Sleep -Milliseconds 1500
      $n = @(Wins pb | Where-Object Title -match 'Aviso|Respuesta'); Check PB P2 'dialogs back with their frame' ($n.Count -eq 2 -and $n[0].X -gt 0 -and $n[0].Y -lt 1080) 'both on screen' (($n | ForEach-Object { "$($_.Title) $($_.At)" }) -join '; ')
      [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 300; [System.Windows.Forms.SendKeys]::SendWait('%n'); Start-Sleep -Milliseconds 500; Tell 'close'; Start-Sleep -Milliseconds 800
      "    left: $((Wins pb | ForEach-Object Title) -join ', ')"
    }
    Belongs PB pb 'popup of the frame' $h { Tell 'popup' } $null
    $pp = @(Wins pb | Where-Object Title -eq 'Popup')[0]
    if ($pp) {
      $o0 = [Px]::Get([IntPtr]$h); Loom move-left; Start-Sleep -Milliseconds 1500; $o1 = [Px]::Get([IntPtr]$h); $p1 = [Px]::Get([IntPtr]$pp.H)
      Check PB P2 'popup goes along with its frame' ([math]::Abs(($p1.X - $o1.X) - ($pp.X - $o0.X)) -le 2) "offset $($pp.X - $o0.X)" "offset $($p1.X - $o1.X), popup $($p1.At)"
      Loom move-right; Start-Sleep -Milliseconds 1500; Tell 'popupclose'; Start-Sleep -Milliseconds 800
    }
    Tell 'max'; Home PB 'maximises itself' $h
    Tell 'normal'; Home PB 'restores itself' $h
    Tell 'center'; Home PB 'centres itself later' $h
    Tell 'move'; Home PB 'moves and resizes itself later' $h
    Tell 'full'; Start-Sleep -Seconds 2; $w = [Px]::Get([IntPtr]$h); $s = Seat $h; Check PB P4 'full screen takes the monitor' ($w.W -ge 1920 -and $w.Ht -ge 1079) '1920x1080' "$($w.At) $($s.Kind)"
    Tell 'unfull'; Home PB 'back from full screen' $h
    Abuse PB $h
    Tell 'recreate'; Start-Sleep -Seconds 2
    $new = @(Wins pb | Where-Object { $_.Title -eq 'Gestion - Frame' })[0]
    if ($new) { "    recreated $($h) -> $($new.H)"; $h = $new.H; Home PB 'recreates its window' $h; Check PB P3 'one seat after recreating' (@(Seats | Where-Object Title -eq 'Gestion - Frame').Count -eq 1) 1 (Layout) }
    else { Check PB P4 'recreated window' $false 'visible' 'gone' }
    Focus-Win $h; $c0 = LoomCpu; $w = [Px]::Get([IntPtr]$h); foreach ($i in 1..250) { Move-To ($w.X + 100 + $i * 2) ($w.Y + 300) }; "    mouse over the window in hand: $([int]((LoomCpu) - $c0)) ms of loomwm in 250 moves"
    Tell 'nag'; Start-Sleep -Seconds 4; Home PB 'a program that insists on its place' $h
    $w = [Px]::Get([IntPtr]$h); $s = Seat $h; Check PB P4 'one that insists floats where it wants' ($s.Kind -eq 'Floating' -and $w.X -lt 100) 'Floating at 60,60' "$($s.Kind) $($w.At)"
    Tell 'nagoff'; Start-Sleep -Milliseconds 500; Loom float; Start-Sleep -Milliseconds 1200; Home PB 'back into the strip' $h
    Focus-Win $h; Tell 'hide'; Start-Sleep -Seconds 2
    $other = @(Wins pb | Where-Object Title -eq 'Gestion - Otra')[0]
    Check PB P3 'hidden frame leaves no hole' (@(Seats | Where-Object Title -eq 'Gestion - Frame').Count -eq 0) 'no seat for the hidden one' (Layout)
    if ($other) { Home PB 'the other window while the frame hides' $other.H }
    Tell 'back'; Start-Sleep -Seconds 1; Home PB 'frame comes back' $h
    $b = Arrive 'pb' { Tell 'second' } 'Segunda'
    P1 PB2 $b; Save-Shot "pb-$pct-e.png"
    if ($b) { Shut PB2 $b.H }
    Shut PB $h
    Get-Process pb -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Seconds 1
  }
  $a = Arrive 'pb' { Start-Process ./pb.exe -ArgumentList 'pb.cmd', 'center' } 'Frame'
  P1 PBcentre $a
  if ($a) { Home PBcentre 'centred after shown' $a.H; Shut PBcentre $a.H }
  Get-Process pb, notepad -ErrorAction SilentlyContinue | Stop-Process -Force
  Stop-Wm; Get-Content "../out/err-$pct.txt" | Where-Object { $_ -notmatch '^command' } | Select-Object -First 10
}
Summary
