# What Windows says when a window is maximised with its button, with a double click on its title or by its program.
# The older PowerShell, which finds the assemblies by itself.
if ($PSVersionTable.PSVersion.Major -ge 7) { powershell -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath; exit }
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Add-Type -ReferencedAssemblies System.Windows.Forms -TypeDefinition @"
using System; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Threading; using System.Text;
public static class Ev {
  delegate void Proc(IntPtr hook, uint ev, IntPtr hwnd, int obj, int child, uint thread, uint time);
  [DllImport("user32.dll")] static extern IntPtr SetWinEventHook(uint lo, uint hi, IntPtr mod, Proc p, uint pid, uint tid, uint flags);
  [DllImport("user32.dll")] static extern bool RegisterShellHookWindow(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern uint RegisterWindowMessageW(string s);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
  static Proc keep; static List<string> seen = new List<string>();
  class Win : System.Windows.Forms.NativeWindow { public uint Shell; protected override void WndProc(ref System.Windows.Forms.Message m) { if (m.Msg == (int)Shell) lock (seen) seen.Add("SHELL " + m.WParam); base.WndProc(ref m); } }
  static string Cls(IntPtr h) { var s = new StringBuilder(60); GetClassNameW(h, s, 60); return s.ToString(); }
  public static void Start() {
    var t = new Thread(() => {
      keep = (a, ev, h, o, c, th, ti) => { if (o == -9) return; lock (seen) seen.Add(string.Format("{0:X4} obj {1} {2}", ev, o, Cls(h))); };
      SetWinEventHook(0x0001, 0x00FF, IntPtr.Zero, keep, 0, 0, 2);
      SetWinEventHook(0x8000, 0x80FF, IntPtr.Zero, keep, 0, 0, 2);
      var w = new Win(); w.CreateHandle(new System.Windows.Forms.CreateParams()); w.Shell = RegisterWindowMessageW("SHELLHOOK"); RegisterShellHookWindow(w.Handle);
      System.Windows.Forms.Application.Run();
    });
    t.SetApartmentState(ApartmentState.STA); t.IsBackground = true; t.Start();
  }
  public static string Take() { lock (seen) { var d = new Dictionary<string, int>(); var order = new List<string>(); foreach (var s in seen) { if (!d.ContainsKey(s)) { d[s] = 0; order.Add(s); } d[s]++; } seen.Clear(); var b = new StringBuilder(); foreach (var s in order) b.Append("    " + d[s] + " x " + s + "\n"); return b.ToString(); } }
}
"@
Add-Type -Namespace Z -Name U -MemberDefinition '[DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int c); [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(System.IntPtr h, int a, int[] r, int n); [DllImport("user32.dll")] public static extern bool IsZoomed(System.IntPtr h);'
function Seen($h) { $r = [int[]]::new(4); [void][Z.U]::DwmGetWindowAttribute($h, 9, $r, 16); $r }
[Ev]::Start(); Start-Sleep 1
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
$forms = Forms 'Z1'
$list = @(
  @{ n = 'form'; h = { [Cert]::FindWindowW([NullString]::Value, 'Z1') } },
  @{ n = 'notepad'; go = { Start-Process notepad }; h = { [Cert]::FindWindowW('Notepad', [NullString]::Value) } },
  @{ n = 'explorer'; go = { Start-Process explorer C:\Windows }; h = { [Cert]::FindWindowW('CabinetWClass', [NullString]::Value) } },
  @{ n = 'edge'; go = { Start-Process $edge '--no-first-run', '--new-window', 'about:blank' }; h = { [Cert]::FindWindowW('Chrome_WidgetWin_1', [NullString]::Value) } })
foreach ($x in $list) {
  if ($x.go) { & $x.go; Start-Sleep 7 }
  $h = & $x.h; [void][Z.U]::ShowWindow($h, 9); [void][Cert]::SetForegroundWindow($h); Start-Sleep 2
  foreach ($i in 1, 2) { $r = Seen $h; Move-To ($r[2] - 69) ($r[1] + 15); Start-Sleep -Milliseconds 600; [void][Ev]::Take(); Click ($r[2] - 69) ($r[1] + 15); Start-Sleep 1; "== $($x.n) button #$i zoomed=$([Z.U]::IsZoomed($h))"; [Ev]::Take() }
  foreach ($i in 1, 2) { $r = Seen $h; Move-To ($r[0] + 300) ($r[1] + 9); Start-Sleep -Milliseconds 600; [void][Ev]::Take(); Click ($r[0] + 300) ($r[1] + 9); Button 2; Button 4; Start-Sleep 1; "== $($x.n) double click #$i zoomed=$([Z.U]::IsZoomed($h))"; [Ev]::Take() }
  [void][Ev]::Take(); [void][Z.U]::ShowWindow($h, 3); Start-Sleep 1; "== $($x.n) by its program zoomed=$([Z.U]::IsZoomed($h))"; [Ev]::Take(); [void][Z.U]::ShowWindow($h, 9); Start-Sleep 1
}
Click 400 400; Start-Sleep -Milliseconds 500; [void][Ev]::Take(); Click 600 500; Start-Sleep -Milliseconds 500; "== a click inside edge"; [Ev]::Take()
Stop-Process $forms
