# loomwm without administrator rights beside programs that have them; and a minimum size of a program unaware of the scale.
. ./head.ps1
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class Tk { [DllImport("advapi32.dll")] static extern bool OpenProcessToken(IntPtr p, uint a, out IntPtr t); [DllImport("advapi32.dll")] static extern bool GetTokenInformation(IntPtr t, int c, out int v, int n, out int r);
public static bool Elevated(IntPtr p) { IntPtr t; int v = 1, r; if (!OpenProcessToken(p, 8, out t)) return true; GetTokenInformation(t, 20, out v, 4, out r); return v != 0; } }
"@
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
Add-Type -Namespace Lab -Name Il -MemberDefinition '[DllImport("user32.dll")] public static extern bool ChangeWindowMessageFilter(uint m, uint f);'
& C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe /nologo /target:winexe /out:pb.exe /r:System.Windows.Forms.dll /r:System.Drawing.dll pb.cs
function Tell($c) { Set-Content pb.cmd $c; Start-Sleep -Milliseconds 300 }
function Low($exe, $arg) { $line = '"' + $exe + '" ' + $arg; $r = [Low]::Run($line, $PWD.Path); "    low $exe -> $r"; Start-Sleep -Seconds 3 }
# The navigation keys of the keyboard are extended ones.
function Down($vk) { [Lab.M]::keybd_event($vk, 0, [int]($vk -ge 0x21 -and $vk -le 0x28), [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
function Up($vk) { [Lab.M]::keybd_event($vk, 0, 2 + [int]($vk -ge 0x21 -and $vk -le 0x28), [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
foreach ($pct in 100, 125) {
  Set-Scale $pct
  (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
  New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null; Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`""
  Remove-Item "$env:LOCALAPPDATA\loomwm\desk.txt" -ErrorAction SilentlyContinue
  Low "$env:SystemRoot\System32\charmap.exe" ''
  Start-Process ./pb.exe -ArgumentList 'pb.cmd', 'plain'; Start-Sleep -Seconds 4
  $pb = @(Wins pb | Where-Object Title -match 'Frame')[0]; $at = $pb.At
  Low (Resolve-Path ./loomwm.exe).Path '--log'; Start-Sleep -Seconds 3
  $script:Wm = @(Get-Process loomwm | Sort-Object StartTime)[0]
  Check P5 P5 'loomwm runs without administrator rights' (-not [Tk]::Elevated($script:Wm.Handle)) 'not elevated' "elevated=$([Tk]::Elevated($script:Wm.Handle))"
  Check P5 P5 'pb runs with them' ([Tk]::Elevated((Get-Process pb).Handle)) 'elevated' ''
  & ./loomc.exe state
  $cm = @(Wins charmap)[0]; "    charmap elevated=$([Tk]::Elevated((Get-Process charmap).Handle)) $($cm.At)"
  Check P5 P5 'the elevated window is left alone' ((-not (Seat $pb.H)) -and [Px]::Get([IntPtr]$pb.H).At -eq $at) "no seat, at $at" "seat=$((Seat $pb.H).Want) at $([Px]::Get([IntPtr]$pb.H).At)"
  Calm P5 P5 'no insisting on the elevated one' $pb.H
  $b = Arrive 'pb' { Start-Process ./pb.exe -ArgumentList 'pb2.cmd', 'max' } 'Frame'; Start-Sleep 2
  Check P5 P5 'one that opens maximised is left alone' ($b -and -not (Seat $b.H) -and [Px]::IsZoomed([IntPtr]$b.H)) 'maximised, no seat' "$($b.W.At) $([Px]::Get([IntPtr]$b.H).At)"
  Low "$env:SystemRoot\System32\notepad.exe" 'C:\Windows\win.ini'
  "    normal ones: $(Layout)"
  # The keys, as a hand gives them, with the elevated program in front.
  foreach ($k in @{ n = 'focus left'; vk = 0x25; mods = @(0x12) }, @{ n = 'focus right'; vk = 0x27; mods = @(0x12) }, @{ n = 'focus first'; vk = 0x24; mods = @(0x12) }) {
    Focus-Win $b.H; $f0 = Front
    foreach ($m in $k.mods) { Down $m }; Down $k.vk; Up $k.vk; foreach ($m in $k.mods) { Up $m }; Start-Sleep -Milliseconds 1200
    Check P5 P5 "$($k.n) with an elevated window in front" ((Front) -ne $f0) "away from $f0" "$(Front)"
  }
  Focus-Win $b.H; Down 0x12; Down 0x22; Up 0x22; Up 0x12; Start-Sleep -Milliseconds 1200; "    after workspace-next: $(Front); $(Layout)"; Down 0x12; Down 0x21; Up 0x21; Up 0x12; Start-Sleep -Milliseconds 1200; "    after workspace-previous: $(Front)"
  Focus-Win $b.H; Down 0x12; Down 0x20; Up 0x20; Up 0x12; Start-Sleep -Milliseconds 1200; Save-Shot "p5-$pct-search.png"; Check P5 P5 'search opens over an elevated window and has the keyboard' ((Front) -match 'loomwm') 'loomwm search' (Front); Keys '{ESC}'
  Save-Shot "p5-$pct.png"
  $c1 = LoomCpu; Start-Sleep 5; Check P5 P5 'quiet afterwards' (((LoomCpu) - $c1) -le 32) '~0 ms in 5 s' "$([int]((LoomCpu) - $c1)) ms"
  Loom quit; Start-Sleep 3
  "--- log"; Get-Content "$env:LOCALAPPDATA\loomwm\log.txt" -ErrorAction SilentlyContinue | Where-Object { $_ -notmatch '^command' } | Select-Object -First 10
  Get-Process pb, notepad, charmap, loomwm -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1
  # A minimum size of a program that knows nothing of the scale, in its own units.
  Start-Process notepad; Start-Sleep 2; Start-Wm
  $a = Arrive 'pb' { Start-Process ./pb.exe -ArgumentList 'pb.cmd', 'min' } 'Frame'
  Start-Sleep 2; "    min: path $($a.Path)"; P1 PBmin $a; Show-Win ([Px]::Get([IntPtr]$a.H)); "    $(Layout)"; Calm PBmin P4 'with a minimum size' $a.H; Save-Shot "p5-$pct-min.png"
  Get-Process pb, notepad -ErrorAction SilentlyContinue | Stop-Process -Force
  Stop-Wm
}
Summary
