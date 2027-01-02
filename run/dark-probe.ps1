# The screen off: loomwm draws nothing, asks for the keyboard for nobody, and is right when it comes back.
# The small class below is of Windows PowerShell.
if ($PSVersionTable.PSVersion.Major -gt 5) { powershell.exe -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath; return }
. ./certify-lib.ps1
Add-Type -ReferencedAssemblies System.Windows.Forms -TypeDefinition @"
using System; using System.Diagnostics; using System.Runtime.InteropServices; using System.Windows.Forms;
public class Ear : NativeWindow {
  [DllImport("user32.dll")] static extern IntPtr RegisterPowerSettingNotification(IntPtr h, ref Guid g, int f);
  [DllImport("kernel32.dll")] static extern bool QueryProcessCycleTime(IntPtr p, out ulong c);
  public int State = -1;
  public Ear() { CreateHandle(new CreateParams()); var g = new Guid("6fe69556-704a-47a0-8f24-c28d936fda47"); RegisterPowerSettingNotification(Handle, ref g, 0); }
  protected override void WndProc(ref Message m) { if (m.Msg == 0x218 && (int)m.WParam == 0x8013) State = Marshal.ReadInt32(m.LParam, 20); base.WndProc(ref m); }
  public void Wait(int s, int until) { var w = Stopwatch.StartNew(); while (w.ElapsedMilliseconds < s * 1000 && State != until) { Application.DoEvents(); System.Threading.Thread.Sleep(50); } }
  public static double Cycles() { double n = 0; foreach (var p in Process.GetProcessesByName("loomwm")) { ulong c; if (QueryProcessCycleTime(p.Handle, out c)) n += c; } return n; }
}
"@
$ear = New-Object Ear; $ear.Wait(1, 9); "screen at the start: $($ear.State)"
function Use($s) { $a = [Ear]::Cycles(); $ear.Wait($s, 9); [math]::Round(([Ear]::Cycles() - $a) / 1e6 / $s, 2) }
Start-Loom "[island]`nseconds = true`nprocessor = true"
function Draws { @(Get-Content "$Out\err-*.txt" | Where-Object { $_ -like "draw*" }).Count }
Start-Process notepad; Start-Process notepad; Start-Sleep 4
"on: $(Use 10) million cycles a second, with seconds and the processor; front '$(Front)'"
[void][Cert]::PostMessageW([IntPtr]0xffff, 0x112, [IntPtr]0xF170, [IntPtr]2); $ear.Wait(8, 0)
"screen $($ear.State)"; $ear.Wait(3, 9)
$n = Draws; "off: $(Use 10) million cycles a second, $((Draws) - $n) draws"; Get-Content "$Out\err-*.txt" | Select-Object -Last 6
Loomc pause | Out-Null; $ear.Wait(2, 9); "off and paused: $(Use 10)"; Loomc pause | Out-Null
Get-Content "$Out\err-*.txt" | Select-Object -Last 4
# Something changes while nobody looks.
Loomc focus-left | Out-Null; $ear.Wait(2, 9)
Move-To 400 400; [void][Cert]::PostMessageW([IntPtr]0xffff, 0x112, [IntPtr]0xF170, [IntPtr](-1)); $ear.Wait(8, 1)
"screen $($ear.State)"; $ear.Wait(2, 9); "front '$(Front)'; " + (@((State).seats | Where-Object Focus).Title)
"on again: $(Use 10) million cycles a second"; Shot 'back'
Loomc quit | Out-Null
