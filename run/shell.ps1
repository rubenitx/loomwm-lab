# Explorer starts again with a window in full screen: the taskbar must stay under it, and come back over the
# desk when it leaves full screen. Also with a window that hangs, and with one that was maximised before.
. ./certify-lib.ps1
Add-Type -Namespace S -Name W -MemberDefinition '[DllImport("user32.dll")] public static extern System.IntPtr WindowFromPoint(long p); [DllImport("user32.dll")] public static extern System.IntPtr GetAncestor(System.IntPtr h, uint f); [DllImport("user32.dll")] public static extern bool IsZoomed(System.IntPtr h); [DllImport("user32.dll")] public static extern bool ShowWindowAsync(System.IntPtr h, int c);'
function At-Bottom { $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $h = [S.W]::GetAncestor([S.W]::WindowFromPoint((([long]($b.Height - 6)) -shl 32) -bor [long]($b.Width / 2)), 2); "$([Cert]::Class($h)) '$([Cert]::Title($h))'" }
function Restart-Explorer { Stop-Process -Name explorer -Force; Start-Sleep 3; if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer }; Start-Sleep 4 }
function Say([string]$what, [string]$title) { $h = [Cert]::FindWindowW([NullString]::Value, $title); $w = [int[]]::new(4); [void][Cert]::GetWindowRect($h, $w); $s = @((State).seats | Where-Object Title -eq $title)[0]; "{0,-46} bottom: {1,-34} {2} want {3},{4} {5}x{6} real {7},{8} {9}x{10} zoomed {11}" -f "$exe | $what", (At-Bottom), $title, $s.X, $s.Y, $s.W, $s.H, $s.RX, $s.RY, $s.RW, $s.RH, [S.W]::IsZoomed($h) }
(New-Object -ComObject Shell.Application).MinimizeAll()
foreach ($exe in 'old', 'new') {
  Copy-Item "$exe.exe" loomwm.exe -Force; "======== $exe"
  $two = Forms 'C1,C2'; $one = Forms 'H1'; Start-Loom
  $h = [Cert]::FindWindowW([NullString]::Value, 'H1'); [void][Cert]::SetForegroundWindow($h); Start-Sleep 1
  Say 'tiled' 'H1'
  Loom fullscreen 1200; Say 'full screen' 'H1'
  Restart-Explorer; Say 'explorer started again' 'H1'; Shot "$exe-restarted"
  Loom fullscreen 1200; Say 'out of full screen' 'H1'
  Loom fullscreen 1200; Loom focus-last 1200; Loom focus-left 1200; "$exe | another window: bottom $(At-Bottom), front $(Front)"
  [void][Cert]::SetForegroundWindow($h); Start-Sleep 1; Loom fullscreen 1200
  # Maximised while it does not answer.
  foreach ($case in 'maximised while it hangs', 'maximised in full screen', 'maximised while it hangs, explorer again') {
    if ($case -match 'in full') { Loom fullscreen 1000; [void][S.W]::ShowWindowAsync($h, 3); Start-Sleep 3 } else {
      [void][Cert]::NtSuspendProcess($one.Handle); Start-Sleep -Milliseconds 200; [void][S.W]::ShowWindowAsync($h, 3); Loom wide 300; Loom overview 300; Loom overview 300
      if ($case -match 'explorer') { Restart-Explorer } else { Start-Sleep 6 }
      [void][Cert]::NtResumeProcess($one.Handle); Start-Sleep 3
    }
    Say $case 'H1'; if ($case -match 'in full') { Loom fullscreen 1200; Say '  and out' 'H1' }
  }
  # With the mouse, on its own button; and a browser that goes to a full screen of its own inside ours.
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  [void][Cert]::SetForegroundWindow($h); Start-Sleep 1; Say 'before' 'H1'; Loom fullscreen 1500; Click ($b.Width - 70) 14; Start-Sleep 3; Say 'its button in full screen' 'H1'
  Start-Process msedge -ArgumentList '--no-first-run', '--new-window', 'about:blank'; Start-Sleep 7; $title = Front
  Loom fullscreen 1500; Say 'browser in full screen' $title
  Tap 0x7A; $seen = foreach ($t in 1..12) { Start-Sleep -Milliseconds 250; $w = [int[]]::new(4); [void][Cert]::GetWindowRect([Cert]::GetForegroundWindow(), $w); $w -join ',' }
  Say 'and F11' $title; "      its rectangle meanwhile: $(($seen | Select-Object -Unique) -join ' | ')"
  Tap 0x7A; Start-Sleep 3; Say 'F11 again' $title; Loom fullscreen 1500; Say 'and out' $title
  Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1
  Loom quit 2000; Stop-Process $two, $one; Start-Sleep 1
}
