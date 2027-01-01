. ./common.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null; Start-Sleep 2
function Vis($title) { $h = [Lab.K]::FindWindowExW([IntPtr]::Zero, [IntPtr]::Zero, 'loomwm', $title); $h -ne [IntPtr]::Zero -and [Lab.K]::IsWindowVisible($h) }
function Esc { Down 0x1B; Up 0x1B }
function FrontTitle { (Front) -replace 'front: ', '' }
foreach ($b in 'base', 'new') {
  Begin-Case $b; $f = Forms; Start-Loom
  "--- $b A3 monitors change with something open"
  foreach ($what in 'overview', 'settings', 'search') {
    C focus-first; C $what; Start-Sleep 1
    Set-DisplayResolution -Width 1280 -Height 720 -Force 2>&1 | Out-Null; Start-Sleep 4
    Check "$what folds: nothing of it stays, and a window has the keyboard" (-not (Vis 'loomwm stage') -and -not (Vis 'loomwm search') -and (FrontTitle) -match '^W\d$') "stage $(Vis 'loomwm stage') typing $(Vis 'loomwm search') front $(FrontTitle)"
    C $what; Start-Sleep -Milliseconds 500; Esc; Start-Sleep 1
    Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null; Start-Sleep 4
    Esc; Start-Sleep 1
  }
  "--- $b A9 the Start menu over the overview"
  C focus-first; C overview; Start-Sleep 1; Down 0x5B; Up 0x5B; Start-Sleep 2
  Check 'the overview gets out of the way and the keyboard stays with the menu' (-not (Vis 'loomwm stage') -and (FrontTitle) -notmatch '^W\d$|loomwm') "stage $(Vis 'loomwm stage') front '$(FrontTitle)'"
  Esc; Start-Sleep 1
  "--- $b C13 Esc while carrying"
  C focus-first; $order = Strip; C overview; Start-Sleep 1; Save-Shot "c13-$b-open.png"
  Move-To 760 300; Press; Glide 760 300 900 500; Esc; Start-Sleep 1
  Check 'Esc puts it back and stays in the overview' (Vis 'loomwm stage')
  Release; Start-Sleep 1; Check 'and letting go is no click' (Vis 'loomwm stage')
  if (Vis 'loomwm stage') { Esc; Start-Sleep 1 }
  C overview; Start-Sleep 1; Glide 760 300 900 600; Save-Shot "c13-$b-again.png"; Press; Release; Start-Sleep 1; if (Vis 'loomwm stage') { Esc }; Start-Sleep 1
  Check 'nothing was carried along the next time' (((Strip) -replace '\*') -eq ($order -replace '\*')) "$order -> $(Strip)"
  "--- $b A12 closed from the overview"
  C focus-first; C overview; Start-Sleep 1; Move-To 1130 300; Start-Sleep -Milliseconds 300
  [Lab.M]::mouse_event(0x20, 0, 0, 0, [IntPtr]::Zero); [Lab.M]::mouse_event(0x40, 0, 0, 0, [IntPtr]::Zero); Start-Sleep 2; Save-Shot "a12-$b.png"; "  $(Strip)"
  Esc; Start-Sleep 1
  "--- $b B1/B2 cost of the overview"
  foreach ($i in 1..10) { C overview; C overview }; Start-Sleep 2; $script:loom.Refresh(); $m0 = $script:loom.PrivateMemorySize64
  foreach ($i in 1..60) { C overview; C overview }; Start-Sleep 2; $script:loom.Refresh(); "  [$b] 60 more: private $([int](($script:loom.PrivateMemorySize64 - $m0) / 1KB)) KB more, handles $($script:loom.HandleCount)"
  "--- $b nothing hidden on top"
  $h = [IntPtr]::Zero; $bad = @()
  while ($true) { $h = [Lab.K]::FindWindowExW([IntPtr]::Zero, $h, 'loomwm', [NullString]::Value); if ($h -eq [IntPtr]::Zero) { break }; if (-not [Lab.K]::IsWindowVisible($h) -and ([Lab.K]::GetWindowLongPtrW($h, -20).ToInt64() -band 8)) { $s = New-Object System.Text.StringBuilder 100; [void][Lab.U]::GetWindowTextW($h, $s, 100); $bad += "$s" } }
  Check 'no hidden window of ours is on top' ($bad.Count -eq 0) "$bad"
  End-Case $f
}
