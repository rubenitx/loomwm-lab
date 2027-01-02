# The reminder folds when something comes to the front while your key is down, also a program run as
# administrator, which keeps from us that the key is let go. loomwm runs as an ordinary user would.
. ./certify-lib.ps1
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class Low {
  [StructLayout(LayoutKind.Sequential)] struct SA { public IntPtr Sid; public int Attr; }
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)] struct SI { public int cb; public string r, desktop, title; public int x, y, w, h, cx, cy, fill, flags; public short show, n2; public IntPtr r2, i, o, e; }
  [StructLayout(LayoutKind.Sequential)] struct PI { public IntPtr p, t; public int pid, tid; }
  [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
  [DllImport("advapi32.dll", SetLastError=true)] static extern bool OpenProcessToken(IntPtr p, uint a, out IntPtr t);
  [DllImport("advapi32.dll", SetLastError=true)] static extern bool CreateRestrictedToken(IntPtr t, uint flags, uint a, IntPtr b, uint c, IntPtr d, uint e, IntPtr f, out IntPtr n);
  [DllImport("advapi32.dll", CharSet=CharSet.Unicode)] static extern bool ConvertStringSidToSidW(string s, out IntPtr sid);
  [DllImport("advapi32.dll", SetLastError=true)] static extern bool SetTokenInformation(IntPtr t, int c, ref SA v, int n);
  [DllImport("advapi32.dll", SetLastError=true, CharSet=CharSet.Unicode)] static extern bool CreateProcessAsUserW(IntPtr t, string app, System.Text.StringBuilder cmd, IntPtr pa, IntPtr ta, bool inherit, uint flags, IntPtr env, string dir, ref SI si, out PI pi);
  // Starts a program as an ordinary user would: no administrator group, medium integrity.
  public static string Run(string cmd, string dir) {
    IntPtr t, n, sid; if (!OpenProcessToken(GetCurrentProcess(), 0x2000000, out t)) return "open " + Marshal.GetLastWin32Error();
    if (!CreateRestrictedToken(t, 4, 0, IntPtr.Zero, 0, IntPtr.Zero, 0, IntPtr.Zero, out n)) return "restrict " + Marshal.GetLastWin32Error();
    ConvertStringSidToSidW("S-1-16-8192", out sid); var l = new SA { Sid = sid, Attr = 0x20 };
    if (!SetTokenInformation(n, 25, ref l, Marshal.SizeOf(l) + 28)) return "level " + Marshal.GetLastWin32Error();
    var si = new SI(); si.cb = Marshal.SizeOf(si); PI pi;
    if (!CreateProcessAsUserW(n, null, new System.Text.StringBuilder(cmd), IntPtr.Zero, IntPtr.Zero, false, 0, IntPtr.Zero, dir, ref si, out pi)) return "create " + Marshal.GetLastWin32Error();
    return "pid " + pi.pid;
  }
}
"@
(New-Object -ComObject Shell.Application).MinimizeAll()
foreach ($i in 1..2) { [Low]::Run("`"$env:SystemRoot\System32\notepad.exe`" C:\Windows\win.ini", $Bin); Start-Sleep 3 }
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null; Set-Content $Toml "[look]`nappearance = `"dark`""
foreach ($exe in 'old', 'new') {
  Copy-Item "$exe.exe" loomwm.exe -Force; "======== $exe"
  [Low]::Run("`"$Bin\loomwm.exe`" --log", $Bin); Start-Sleep 5
  Loom focus-first; "hand: $(Front)"; State | ForEach-Object { $_.lines }
  Down 0xA4; Start-Sleep -Milliseconds 1100; Shot "$exe-1-held"
  $late = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', "$env:TEMP\cert-forms.ps1", '-Titles', 'Admin' -PassThru
  foreach ($t in 1..60) { if ([Cert]::FindWindowW([NullString]::Value, 'Admin') -ne $Z) { break }; Start-Sleep -Milliseconds 100 }
  [void][Cert]::SetForegroundWindow([Cert]::FindWindowW([NullString]::Value, 'Admin')); Start-Sleep -Milliseconds 900
  "in front: $(Front)"; Shot "$exe-2-admin-in-front"
  Up 0xA4; Start-Sleep -Milliseconds 900; Shot "$exe-3-let-go"
  Stop-Process $late; Start-Sleep 1; Shot "$exe-4-gone"
  Down 0xA4; Start-Sleep -Milliseconds 1100; Shot "$exe-5-again"; Up 0xA4; Start-Sleep -Milliseconds 700; Shot "$exe-6-let-go"
  Loom quit 2500; "left: $(@(Get-Process loomwm -ErrorAction SilentlyContinue).Count)"
}
Stop-Process -Name notepad -ErrorAction SilentlyContinue
