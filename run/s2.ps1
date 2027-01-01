. ./common.ps1
function WinD { Down 0x5B; Down 0x44; Up 0x44; Up 0x5B }
function Iconic { @(1..5 | Where-Object { [Lab.K]::IsIconic((W "W$_")) }).Count }
function Where5 { (1..5 | ForEach-Object { "W$_ $(At "W$_")" }) -join '; ' }
foreach ($b in 'base', 'new') {
  Begin-Case $b; $f = Forms; Start-Loom
  "--- $b A13 Win+D twice"
  foreach ($k in 2, 3) {
    C focus-first; for ($i = 1; $i -lt $k; $i++) { C focus-right }; Start-Sleep 1
    $before = Strip; WinD; Start-Sleep 2; $hid = Iconic; WinD; Start-Sleep 3
    Check "Win+D and Win+D bring everything back, keyboard on W$k" ($hid -eq 5 -and (Iconic) -eq 0 -and (Strip) -eq $before) "hid $hid, still minimised $(Iconic): $before -> $(Strip)"
    foreach ($i in 1..5) { if ([Lab.K]::IsIconic((W "W$i"))) { [void][Lab.K]::ShowWindow((W "W$i"), 9); Start-Sleep -Milliseconds 500 } }; Start-Sleep 1
  }
  $shell = New-Object -ComObject Shell.Application; C focus-first; C focus-right; $before = Strip
  $shell.MinimizeAll(); Start-Sleep 2; $shell.UndoMinimizeALL(); Start-Sleep 3
  Check 'minimise all and undo keep the order' ((Strip) -eq $before) "$before -> $(Strip)"
  C focus-first; [void][Lab.K]::ShowWindow((W 'W1'), 6); Start-Sleep -Milliseconds 400
  Check 'minimising one gives the keyboard to the one beside it' ((Front) -eq 'front: W2') (Front)
  Start-Sleep 1; [void][Lab.K]::ShowWindow((W 'W1'), 9); Start-Sleep 2
  C focus-first; [void][Lab.U]::PostMessageW((W 'W1'), 0x10, [IntPtr]::Zero, [IntPtr]::Zero); Start-Sleep -Milliseconds 600
  Check 'closing one gives the keyboard to the one beside it and the rest move over' ((Front) -eq 'front: W2' -and (Rc (W 'W2')).X -lt 50) "$(Front) W2 $(At 'W2')"
  "--- $b A7 a parked window brought back on screen"
  C focus-first; Start-Sleep 1; [void][Lab.K]::SetWindowPos((W 'W5'), [IntPtr]::Zero, 200, 200, 0, 0, 0x15)
  C focus-right; C focus-left; Start-Sleep 2; Check 'it is put away again' (-not (Seen (W 'W5'))) (At 'W5')
  End-Case $f
  "--- $b C3/A8 pause"
  Begin-Case $b; $f = Forms; Start-Loom; C focus-first
  C pause; $free = [Lab.K]::RegisterHotKey([IntPtr]::Zero, 7, 1, 0x25); [void][Lab.K]::UnregisterHotKey([IntPtr]::Zero, 7)
  Check 'paused, Alt+Left is free for the others' $free
  $mine = -not [Lab.K]::RegisterHotKey([IntPtr]::Zero, 9, 5, 0x50); [void][Lab.K]::UnregisterHotKey([IntPtr]::Zero, 9); Check 'and the pause shortcut is still ours' $mine
  [void][Lab.K]::ShowWindow((W 'W2'), 6); [void][Lab.U]::PostMessageW((W 'W3'), 0x10, [IntPtr]::Zero, [IntPtr]::Zero); $g = Forms 'N' 1
  [void][Lab.K]::SetWindowPos((W 'W1'), [IntPtr]::Zero, 300, 200, 400, 300, 0x14); Start-Sleep 1
  # the sign on the islands is the way back
  $clicked = 0; $touch = [IntPtr]::Zero
  foreach ($i in 1..3) { $touch = [Lab.K]::FindWindowExW([IntPtr]::Zero, $touch, 'loomwm', 'loomwm touch'); if ($touch -eq [IntPtr]::Zero) { break }; if ([Lab.K]::IsWindowVisible($touch)) { $r = Rc $touch; if ($r.X -lt 300) { Move-To ($r.X + 18) ($r.Y + $r.Height / 2 + 3); Start-Sleep -Milliseconds 400; Press; Release; Start-Sleep 2; $clicked++ } } }
  Save-Shot "p-$b.png"; "  clicked $clicked; strip: $(Strip)"
  $free = [Lab.K]::RegisterHotKey([IntPtr]::Zero, 8, 1, 0x25); [void][Lab.K]::UnregisterHotKey([IntPtr]::Zero, 8); Check 'clicking the sign on the islands resumes' (-not $free)
  $s = Strip
  Check 'resumed: closed and minimised gone, the new one in' ($s -notmatch 'W3' -and $s -notmatch 'W2' -and $s -match 'N1') $s
  Check 'and the one moved meanwhile back in its column' ((Rc (W 'W1')).Height -gt 500) (At 'W1')
  End-Case $f $g
  "--- $b A13 on another virtual desktop"
  Begin-Case $b; $f = Forms; Start-Loom; C focus-first
  Down 0x11; Down 0x5B; Down 0x44; Up 0x44; Up 0x5B; Up 0x11; Start-Sleep 3; "  there: '$(Strip)' $(Where5)"
  Down 0x11; Down 0x5B; Down 0x25; Up 0x25; Up 0x5B; Up 0x11; Start-Sleep 3; Check 'and back: all five in order' (((Strip) -replace '\*', '') -eq 'W1 W2 W3 W4 W5') (Strip)
  C quit; Start-Sleep 1; Down 0x11; Down 0x5B; Down 0x27; Up 0x27; Up 0x5B; Up 0x11; Start-Sleep 1; Down 0x11; Down 0x5B; Down 0x73; Up 0x73; Up 0x5B; Up 0x11; Start-Sleep 1
  End-Case $f
}
