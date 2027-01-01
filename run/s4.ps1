. ./common.ps1
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class Mon {
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern bool EnumDisplaySettingsW(string d, int m, byte[] dm);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int ChangeDisplaySettingsExW(string d, byte[] dm, IntPtr h, uint f, IntPtr p);
  [DllImport("user32.dll", EntryPoint="ChangeDisplaySettingsExW")] static extern int Apply(IntPtr d, IntPtr dm, IntPtr h, uint f, IntPtr p);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern bool SendNotifyMessageW(IntPtr h, uint m, IntPtr w, IntPtr l);
  public static string Primary(string[] names, string first) {
    var a = new byte[220]; BitConverter.GetBytes((ushort)220).CopyTo(a, 68); EnumDisplaySettingsW(first, -1, a); int x = BitConverter.ToInt32(a, 76), y = BitConverter.ToInt32(a, 80); string r = "";
    foreach (var n in new string[] { first }) r += Move(n, x, y, 0x10 | 1 | 0x10000000) + " ";
    foreach (var n in names) if (n != first) r += Move(n, x, y, 1 | 0x10000000) + " ";
    return r + Apply(IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, 0, IntPtr.Zero); }
  static int Move(string n, int x, int y, uint f) { var d = new byte[220]; BitConverter.GetBytes((ushort)220).CopyTo(d, 68); EnumDisplaySettingsW(n, -1, d);
    BitConverter.GetBytes(BitConverter.ToInt32(d, 76) - x).CopyTo(d, 76); BitConverter.GetBytes(BitConverter.ToInt32(d, 80) - y).CopyTo(d, 80); BitConverter.GetBytes(0x20).CopyTo(d, 72); return ChangeDisplaySettingsExW(n, d, IntPtr.Zero, f, IntPtr.Zero); }
}
"@
function Staged { $h = [IntPtr]::Zero; while ($true) { $h = [Lab.K]::FindWindowExW([IntPtr]::Zero, $h, 'loomwm', 'loomwm stage'); if ($h -eq [IntPtr]::Zero) { return $false }; if ([Lab.K]::IsWindowVisible($h)) { return $true } } }
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Add-Monitors '1920x1080'
$names = @([System.Windows.Forms.Screen]::AllScreens | ForEach-Object DeviceName); $other = [System.Windows.Forms.Screen]::AllScreens | Where-Object { -not $_.Primary } | Select-Object -First 1
"primary moved: $([Mon]::Primary([string[]]$names, $other.DeviceName))"; Start-Sleep 5; Show-Screens
foreach ($b in 'base', 'new') {
  Begin-Case $b "[look]`nmotion = 2"; $f = Forms; Start-Loom
  "--- $b A5 a setting changes in the middle of a journey"
  C focus-first; Start-Sleep 1
  & "$script:dir/loomc.exe" focus-last | Out-Null; Start-Sleep -Milliseconds 80; $before = Staged
  [void][Mon]::SendNotifyMessageW([IntPtr]0xFFFF, 0x1A, [IntPtr]::Zero, [IntPtr]::Zero); Start-Sleep -Milliseconds 60; $after = Staged
  Check 'the journey goes on' ($before -and $after) "stage before $before, after $after"
  Start-Sleep 2; $bad = @(State | Where-Object { $_ -match 'shown=true want (-?\d+),(-?\d+) (\d+)x(\d+) real (-?\d+),(-?\d+) (\d+)x(\d+)' -and ([Math]::Abs([int]$Matches[3] - [int]$Matches[7]) -gt 40) })
  Check 'and every window ends with its size' ($bad.Count -eq 0) "$bad"
  End-Case $f
}
