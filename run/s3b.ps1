. ./common.ps1
foreach ($b in 'base', 'new') {
  Begin-Case $b; $f = Forms 'W' 2; Start-Loom; C focus-first; C overview; Start-Sleep 1
  Move-To 610 250; Start-Sleep -Milliseconds 300; [Lab.M]::mouse_event(0x20, 0, 0, 0, [IntPtr]::Zero); [Lab.M]::mouse_event(0x40, 0, 0, 0, [IntPtr]::Zero); Start-Sleep 2; Save-Shot "a12-$b.png"; "  $b $(Strip)"
  Down 0x1B; Up 0x1B; Start-Sleep 1; End-Case $f
}
