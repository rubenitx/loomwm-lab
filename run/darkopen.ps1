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
# The settings with the screen on, asked for with the screen off, and once it is back, with loomc and with the keys.
function Opens([string]$What, [scriptblock]$Do) { & $Do; $s = @(); foreach ($at in 80, 250, 700) { $ear.Wait(0, 9); Start-Sleep -Milliseconds $at; $s += Open-Now }; "$($What): $($s -join ' > ')" }
Start-Loom; Start-Process notepad; Start-Sleep 4
Opens 'on, loomc' { Loomc settings | Out-Null }; Tap 0x1B; Start-Sleep 1
Opens 'on, Alt and its key' { Chord @(0x12) 0xBF }; Tap 0x1B; Start-Sleep 1; "closed: $(Open-Now)"
[void][Cert]::PostMessageW([IntPtr]0xffff, 0x112, [IntPtr]0xF170, [IntPtr]2); $ear.Wait(8, 0); "screen $($ear.State)"; $ear.Wait(2, 9)
Opens 'off, loomc' { Loomc settings | Out-Null }; "front '$(Front)'"
Move-To 400 400; [void][Cert]::PostMessageW([IntPtr]0xffff, 0x112, [IntPtr]0xF170, [IntPtr](-1)); $ear.Wait(8, 1); "screen $($ear.State)"; $ear.Wait(2, 9); "awake: $(Open-Now), front '$(Front)'"
if ((Open-Now) -ne "nothing") { Tap 0x1B; Start-Sleep 1 }
Opens 'on again, loomc' { Loomc settings | Out-Null }; Shot 'again'; Tap 0x1B; Start-Sleep 1
Opens 'on again, Alt and its key' { Chord @(0x12) 0xBF }; Shot 'again-keys'; Tap 0x1B; Start-Sleep 1; "closed: $(Open-Now)"
Loomc quit | Out-Null
