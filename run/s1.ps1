. ./common.ps1
foreach ($b in 'base', 'new') {
  Begin-Case $b; $f = Forms; Start-Loom
  "--- $b A1 dialog of a parked window"
  C focus-first; Set-Content box.txt 1; Start-Sleep 2
  $box = W 'Box of W5'; Check 'the box is there, in sight' (($box -ne [IntPtr]::Zero) -and (Seen $box)) "$(At 'Box of W5')"
  C focus-last; Start-Sleep 1; Check 'still in sight when its owner comes' (Seen $box) (At 'Box of W5')
  $r = Rc $box; Move-To ($r.X + 60) ($r.Y + 10); Press; Release; Start-Sleep 1; Check 'and after a click on it' (Seen $box) (At 'Box of W5')
  C focus-first; Start-Sleep 1; C focus-last; Start-Sleep 1; Check 'and after going away and back together' (Seen $box) (At 'Box of W5')
  [void][Lab.U]::PostMessageW($box, 0x10, [IntPtr]::Zero, [IntPtr]::Zero); Start-Sleep 1
  "--- $b A1 a dialog that shows up in sight while its window is parked"
  C focus-first; Set-Content dlg.txt 1; Start-Sleep 2; $d = W 'Dialog of W5'
  "  box at $(At 'Dialog of W5'), W5 at $(At 'W5')"; Check 'still in sight once its window has come' (Seen $d) (At 'Dialog of W5')
  C focus-last; Start-Sleep 1; Check 'and with the keyboard sent to its window' (Seen $d) (At 'Dialog of W5')
  [void][Lab.U]::PostMessageW($d, 0x10, [IntPtr]::Zero, [IntPtr]::Zero); Start-Sleep 1
  "--- $b A1 palette and a drag by the title"
  C focus-first; Set-Content palette.txt 1; Start-Sleep 2; $was = At 'Palette'
  $r = Rc (W 'W1'); Move-To ($r.X + 150) ($r.Y + 12); Press; Glide ($r.X + 150) ($r.Y + 12) ($r.X + 400) ($r.Y + 200); Release; Start-Sleep 2
  Check 'a palette stays where it is when its window goes back to its column' ((At 'Palette') -eq $was -and (Seen (W 'Palette'))) "$was -> $(At 'Palette') W1 $(At 'W1')"
  End-Case $f
  "--- $b A2 minimised while parked, loomwm killed"
  Begin-Case $b; $f = Forms 'W' 3; Start-Loom; C focus-last; $g = Raw 'R1'; Start-Sleep 1; C focus-first; $h = W 'R1'
  "  parked at $(At 'R1')"; [void][Lab.K]::ShowWindow($h, 6); Start-Sleep 2; Get-Process loomwm | Stop-Process -Force; Start-Sleep 2
  [void][Lab.K]::ShowWindow($h, 9); Start-Sleep 1; Check 'it opens where it can be seen' (Seen $h) (At 'R1'); End-Case $f $g
  "--- $b A2 hidden while parked, then quit"
  Begin-Case $b; $f = Forms; Start-Loom; C focus-first; $h = W 'W5'
  [void][Lab.K]::ShowWindow($h, 0); Start-Sleep 2; C quit; Start-Sleep 1; [void][Lab.K]::ShowWindow($h, 5); Start-Sleep 1
  Check 'shown again, it can be seen' (Seen $h) "$(Rc $h)"; End-Case $f
  "--- $b B9 minimised while parked, then quit"
  Begin-Case $b; $f = Forms 'W' 3; Start-Loom; C focus-last; $g = Raw 'R1'; Start-Sleep 1; C focus-first; $h = W 'R1'
  [void][Lab.K]::ShowWindow($h, 6); Start-Sleep 2; C quit; Start-Sleep 1; $bottom = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea.Bottom; [void][Lab.K]::ShowWindow($h, 9); Start-Sleep 1
  $r = Rc $h; "  restored at $(At 'R1'), work bottom $bottom"; Check 'it opens inside the work area, not under the taskbar' ((Seen $h) -and $r.Bottom -le ($bottom + 2)) "$r work bottom $bottom"; End-Case $f $g
  "--- $b A4 a minimised program that does not answer"
  Begin-Case $b; $f = Forms 'W' 3; Start-Loom; C focus-last; $g = Raw 'R1'; Start-Sleep 1; C focus-first; $h = W 'R1'
  [void][Lab.K]::ShowWindow($h, 6); Start-Sleep -Milliseconds 150; "  suspend: $([Lab.K]::NtSuspendProcess($g.Handle))"; Start-Sleep 7
  & "$script:dir/loomc.exe" quit | Out-Null; $sw = [Diagnostics.Stopwatch]::StartNew(); $gone = $script:loom.WaitForExit(6000); "  exit after $($sw.ElapsedMilliseconds) ms"
  $lost = @(1..3 | Where-Object { -not (Seen (W "W$_")) }); Check 'it quits all the same' $gone; Check 'and gives the others back' ($lost.Count -eq 0) "lost W$($lost -join ' W')"
  End-Case $f $g
}
