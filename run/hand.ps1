# How far behind the pointer the knob of a slider goes: it is dragged at a steady speed and, frame by frame, where the
# middle of the knob is seen is compared with where the pointer was. Also how long the main loop takes to answer meanwhile.
# Windows PowerShell, whose Add-Type finds the drawing classes by itself.
param([int]$Times = 3, [int]$Speed = 320)
if ($PSVersionTable.PSVersion.Major -gt 5) { powershell.exe -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Times $Times -Speed $Speed; return }
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Collections.Generic; using System.Diagnostics; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices; using System.Threading;
public static class Hand {
  [DllImport("user32.dll")] static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] static extern void mouse_event(uint f, int x, int y, int d, IntPtr e);
  [DllImport("dwmapi.dll")] static extern int DwmFlush();
  [DllImport("winmm.dll")] static extern int timeBeginPeriod(int ms);
  // The middle of the whitest run of the row that crosses the knob, or -1.
  static double Middle(Bitmap b) {
    var d = b.LockBits(new Rectangle(0, 0, b.Width, b.Height), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb); var row = new int[b.Width]; Marshal.Copy(d.Scan0, row, 0, b.Width); b.UnlockBits(d);
    int best = 0, from = -1, at = -1; for (int i = 0; i <= row.Length; i++) { bool on = i < row.Length && ((row[i] >> 16) & 255) > 225 && ((row[i] >> 8) & 255) > 225 && (row[i] & 255) > 220; if (on && from < 0) from = i; if (!on && from >= 0) { if (i - from > best) { best = i - from; at = from; } from = -1; } }
    return best < 8 ? -1 : at + best / 2.0;
  }
  // Goes from x0 to x1 at y in the time given, and back, looking at the row `look` of the screen from `left`, `wide` across.
  public static List<double[]> Drag(int x0, int x1, int y, int look, int left, int wide, double ms) {
    timeBeginPeriod(1); var seen = new List<double[]>(); var w = Stopwatch.StartNew(); bool on = true; double x = x0; var path = new List<double[]>();
    var eye = new Thread(() => { using (var b = new Bitmap(wide, 1, PixelFormat.Format32bppArgb)) using (var g = Graphics.FromImage(b)) while (on) { DwmFlush(); double t = w.Elapsed.TotalMilliseconds; g.CopyFromScreen(left, look, 0, 0, new Size(wide, 1)); double m = Middle(b); lock (seen) seen.Add(new double[] { t, m < 0 ? -1 : left + m }); } });
    eye.Start();
    while (true) { double t = w.Elapsed.TotalMilliseconds; if (t > ms * 2) break; double p = t < ms ? t / ms : 2 - t / ms; x = x0 + (x1 - x0) * p; SetCursorPos((int)Math.Round(x), y); mouse_event(1, 0, 0, 0, IntPtr.Zero); path.Add(new double[] { t, Math.Round(x) }); Thread.Sleep(2); }
    on = false; eye.Join();
    var o = new List<double[]>(); int j = 0;
    foreach (var s in seen) { while (j + 1 < path.Count && path[j + 1][0] <= s[0]) j++; if (s[1] >= 0) o.Add(new double[] { s[0], path[j][1], s[1] }); }
    return o;
  }
}
"@
function P([string]$t) { (State).press | Where-Object Tap -match $t | Select-Object -First 1 }
$forms = Forms 'C1,C2,C3'
Start-Loom "[look]`nappearance = `"dark`""; Loom settings 1500
foreach ($who in 'Slider\.Gap', 'Slider\.Edge') {
  foreach ($i in 1..$Times) {
    $p = P $who; $left = $p.X - [int]($p.W / 2); $half = 11
    # The button goes down on the knob's left end, and the drag covers all of it.
    $x0 = $left + $half + 2; $x1 = $left + $p.W - $half - 2
    Move-To $x0 $p.Y; Start-Sleep -Milliseconds 300; Button 2; Start-Sleep -Milliseconds 500
    [Cert]::Forget(); [Cert]::Doing = $who; [Cert]::Start()
    $r = [Hand]::Drag($x0, $x1, $p.Y, $p.Y, $left - 12, $p.W + 24, 1000 * ($x1 - $x0) / $Speed)
    [Cert]::Stop(); Button 4; Start-Sleep -Milliseconds 700
    # The ends, where it turns round, say nothing of the distance.
    $d = @($r | Where-Object { $_[1] -gt $x0 + 25 -and $_[1] -lt $x1 - 25 } | ForEach-Object { [Math]::Abs($_[2] - $_[1]) } | Sort-Object)
    $steps = @(); for ($n = 1; $n -lt $r.Count; $n++) { $steps += [Math]::Abs($r[$n][2] - $r[$n - 1][2]) }
    $ask = [Cert]::Report('the loop'); if ($d.Count) { "{0} {1}: behind the pointer {2:0.0} px at the middle, {3:0.0} at most ({4:0} ms), {5} frames, still in {6}, step at most {7:0.0} px" -f ($who -replace 'Slider\\\.', ''), $i, $d[[int]($d.Count / 2)], $d[-1], (1000 * $d[[int]($d.Count / 2)] / $Speed), $r.Count, @($steps | Where-Object { $_ -lt 0.5 }).Count, ($steps | Measure-Object -Maximum).Maximum } else { "nothing seen for $who" }
    "   $ask"
  }
}
# With a slow hand, which stops now and then: your windows are arranged meanwhile.
Start-Process notepad; Start-Process charmap; Start-Process msedge -ArgumentList '--no-first-run', 'about:blank'; Start-Sleep 5; Loom settings 1500
foreach ($who in 'Slider\.Gap', 'Slider\.Dim', 'Slider\.Hue') {
  if ($who -ne 'Slider\.Gap') { $g = (State).press | Where-Object Tap -match 'Show \{ 0: Page\.Light' | Select-Object -First 1; Click $g.X $g.Y; Start-Sleep 1 }
  if ($who -match 'Hue' -and -not (P $who)) { $g = P 'Tap\.Hues'; Click $g.X $g.Y; Start-Sleep 1 }
  $p = P $who; if (-not $p) { "there is no $who"; continue }
  $left = $p.X - [int]($p.W / 2) + 13; Move-To $left $p.Y; Start-Sleep -Milliseconds 300; Button 2; Start-Sleep -Milliseconds 300
  [Cert]::Forget(); [Cert]::Doing = "$who slowly"; [Cert]::Start()
  foreach ($n in 1..12) { foreach ($m in 1..6) { Move-To ($left + ($n - 1) * 12 + $m * 2) $p.Y }; Start-Sleep -Milliseconds 260 }
  [Cert]::Stop(); Button 4; Start-Sleep -Milliseconds 700; [Cert]::Report("$who, slowly, with stops"); [Cert]::Worst(3)
  [Cert]::Forget(); [Cert]::Doing = "$who quickly"; [Cert]::Start(); Move-To ($left + 140) $p.Y; Button 2
  foreach ($n in 1..160) { [void][Cert]::SetCursorPos($left + 140 - [Math]::Abs(70 - ($n * 3) % 140) * 2, $p.Y); [Cert]::mouse_event(1, 0, 0, 0, $Z); Start-Sleep -Milliseconds 4 }
  [Cert]::Stop(); Button 4; Start-Sleep -Milliseconds 700; [Cert]::Report("$who, quickly"); [Cert]::Worst(2)
}
Shot 'hand'; Tap 0x1B; Loom quit 1500; Stop-Process $forms
