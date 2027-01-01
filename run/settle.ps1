# How long programs take to be where they belong since they are seen.
. ./lib.ps1
. ./mouse.ps1
Add-Type -TypeDefinition @"
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class Wt { public delegate bool P(IntPtr h, IntPtr l); [DllImport("user32.dll")] static extern bool EnumWindows(P p, IntPtr l); [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h); [DllImport("user32.dll")] static extern int GetWindowTextLengthW(IntPtr h); [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint c);
[DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, int[] v, int n); [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassNameW(IntPtr h, StringBuilder s, int n); [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr h, uint m, IntPtr w, IntPtr l); [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
public static List<IntPtr> All() { var o = new List<IntPtr>(); EnumWindows((h,l) => { var c = new int[1]; DwmGetWindowAttribute(h, 14, c, 4); var s = new StringBuilder(99); GetClassNameW(h, s, 99); if (IsWindowVisible(h) && c[0] == 0 && GetWindowTextLengthW(h) > 0 && GetWindow(h, 4) == IntPtr.Zero && s.ToString() != "loomwm" && s.ToString() != "Progman") o.Add(h); return true; }, IntPtr.Zero); return o; }
public static string At(IntPtr h) { var r = new int[4]; DwmGetWindowAttribute(h, 9, r, 16); return r[0] + "," + r[1] + " " + (r[2]-r[0]) + "x" + (r[3]-r[1]) + (IsZoomed(h) ? " MAX" : ""); } }
"@
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll(); New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null; Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""; Remove-Item dialog.txt -ErrorAction SilentlyContinue
Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', (Resolve-Path forms.ps1).Path, '-N', '2' -WorkingDirectory $PWD; Start-Sleep -Seconds 4
Set-Content max.ps1 'Add-Type -AssemblyName System.Windows.Forms; $f=New-Object System.Windows.Forms.Form; $f.Text="Max"; $f.Size=New-Object System.Drawing.Size 1500,900; $f.WindowState="Maximized"; [System.Windows.Forms.Application]::Run($f)'
Set-Content late.ps1 'Add-Type -AssemblyName System.Windows.Forms; $f=New-Object System.Windows.Forms.Form; $f.Text="Late"; $f.Size=New-Object System.Drawing.Size 500,400; $t=New-Object System.Windows.Forms.Timer; $t.Interval=180; $t.Add_Tick({ $t.Stop(); $f.SetBounds(200,150,1300,700) }); $f.Add_Shown({ $t.Start() }); [System.Windows.Forms.Application]::Run($f)'
function Settle($label, [scriptblock]$open) {
  $had = [Wt]::All(); & $open; $h = [IntPtr]::Zero; $sw = [Diagnostics.Stopwatch]::StartNew(); while ($h -eq [IntPtr]::Zero -and $sw.ElapsedMilliseconds -lt 15000) { foreach ($x in [Wt]::All()) { if (-not $had.Contains($x)) { $h = $x; break } }; Start-Sleep -Milliseconds 4 }
  if ($h -eq [IntPtr]::Zero) { "$label never appeared"; return }
  $sw.Restart(); $seen = New-Object System.Collections.ArrayList; $last = ''; while ($sw.ElapsedMilliseconds -lt 3500) { $r = [Wt]::At($h); if ($r -ne $last) { [void]$seen.Add("$($sw.ElapsedMilliseconds):$r"); $last = $r }; Start-Sleep -Milliseconds 5 }
  "{0,-20} settled after {1,5} ms | {2}" -f $label, ($seen[-1] -split ':')[0], ($seen -join '  ')
  [void][Wt]::PostMessageW($h, 0x10, [IntPtr]::Zero, [IntPtr]::Zero); Start-Sleep -Milliseconds 1500
}
foreach ($exe in 'old','new') {
"======== $exe"
Copy-Item "$exe.exe" loomwm.exe -Force
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4; Loom focus-first; Start-Sleep -Milliseconds 700
foreach ($round in 1..2) {
  Settle 'Settings of Windows' { Start-Process 'ms-settings:' }
  Settle 'notepad' { Start-Process notepad }
  Settle 'a maximised one' { Start-Process pwsh -ArgumentList '-NoProfile', '-File', 'max.ps1' -NoNewWindow }
  Settle 'one that moves late' { Start-Process pwsh -ArgumentList '-NoProfile', '-File', 'late.ps1' -NoNewWindow }
  Settle 'explorer' { Start-Process explorer C:\Windows }
  Settle 'calculator' { Start-Process calc }
  Settle 'task manager' { Start-Process taskmgr }
}
& ./loomc.exe state | ForEach-Object { "  $_" }
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"; Get-Content ../out/err.txt | Where-Object { $_ -notmatch '^command' } | Select-Object -First 10
Start-Sleep -Seconds 1
}
