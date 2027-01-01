. ./common.ps1
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class P { [StructLayout(LayoutKind.Sequential)] public struct PL { public int len, flags, show, ax, ay, bx, by, l, t, r, b; }
  [DllImport("user32.dll")] static extern bool GetWindowPlacement(IntPtr h, ref PL p); [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out int v, int n);
  public static string Of(IntPtr h) { var p = new PL(); p.len = 44; GetWindowPlacement(h, ref p); int c; DwmGetWindowAttribute(h, 14, out c, 4); return "show=" + p.show + " flags=" + p.flags + " normal=" + p.l + "," + p.t + "," + p.r + "," + p.b + " cloaked=" + c; } }
"@
function All($what) { "  ${what}: " + ((1..5 | ForEach-Object { $h = W "W$_"; $r = Rc $h; "W$_ at $($r.X),$($r.Y) $([P]::Of($h));" }) -join ' ') }
foreach ($b in 'new', 'base') {
  Begin-Case $b; $f = Forms; Start-Loom; C focus-first; "--- $b minimise parked"; All 'before'
  [void][Lab.K]::ShowWindow((W 'W5'), 6); Start-Sleep -Milliseconds 300; "  300ms: W5 $([P]::Of((W 'W5')))"; Start-Sleep 2; "  2.3s: W5 $([P]::Of((W 'W5')))"; "  strip: $(Strip)"; if ($b -eq 'new') { Get-Process loomwm | Stop-Process -Force; Start-Sleep 2; "  killed: W5 $([P]::Of((W 'W5')))"; [void][Lab.K]::ShowWindow((W 'W5'), 9); Start-Sleep 1; "  restored: W5 $(At 'W5') $([P]::Of((W 'W5')))" }; End-Case $f
  Begin-Case $b; $f = Forms; Start-Loom; C focus-first; "--- $b desktop"; All 'before'
  Down 0x11; Down 0x5B; Down 0x44; Up 0x44; Up 0x5B; Up 0x11; Start-Sleep -Milliseconds 300; All '300ms'; "  strip: $(Strip)"; Start-Sleep 3; All '3s'; "  strip: $(Strip)"
  Down 0x11; Down 0x5B; Down 0x73; Up 0x73; Up 0x5B; Up 0x11; Start-Sleep 2; End-Case $f
}
