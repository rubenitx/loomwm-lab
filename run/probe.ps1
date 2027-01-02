# N24: our icon beside the clock. Needs lib.ps1 as certify-lib.ps1 and scale.ps1 as clock-scale.ps1.
. ./certify-lib.ps1
. ([scriptblock]::Create((Get-Content -Raw ./clock-scale.ps1)))
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices; using System.Text;
public static class Tr {
  [StructLayout(LayoutKind.Sequential)] struct ID { public int size; public IntPtr hwnd; public uint id; public Guid guid; }
  [DllImport("shell32.dll")] static extern int Shell_NotifyIconGetRect(ref ID id, int[] r);
  public static int[] Rect(IntPtr h) { var i = new ID(); i.size = Marshal.SizeOf(i); i.hwnd = h; i.id = 1; var r = new int[4]; return Shell_NotifyIconGetRect(ref i, r) == 0 ? r : null; }
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr SendMessageTimeoutW(IntPtr h, uint m, IntPtr w, string l, uint f, uint ms, out IntPtr r);
  public static void Themed() { IntPtr r; SendMessageTimeoutW((IntPtr)0xFFFF, 0x1A, IntPtr.Zero, "ImmersiveColorSet", 2, 2000, out r); }
  [DllImport("user32.dll")] static extern IntPtr SendMessageW(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] static extern int GetMenuItemCount(IntPtr m);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetMenuStringW(IntPtr m, uint i, StringBuilder s, int n, uint f);
  [DllImport("user32.dll")] public static extern bool GetMenuItemRect(IntPtr h, IntPtr m, uint i, int[] r);
  public static IntPtr MenuOf(IntPtr window) { return SendMessageW(window, 0x01E1, IntPtr.Zero, IntPtr.Zero); }
  public static string[] Lines(IntPtr m) { var n = GetMenuItemCount(m); var a = new string[Math.Max(n, 0)]; for (int i = 0; i < n; i++) { var s = new StringBuilder(100); GetMenuStringW(m, (uint)i, s, 100, 0x400); a[i] = s.ToString(); } return a; }
}
"@
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Start-Sleep -Seconds 2
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
$Personalize = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
function Check($what, [bool]$ok, $got = '') { "{0} {1} {2}" -f $(if ($ok) { 'ok ' } else { 'BAD' }), $what, $got }
function Theme([int]$light) { Set-ItemProperty $Personalize SystemUsesLightTheme $light; Set-ItemProperty $Personalize AppsUseLightTheme $light; [Tr]::Themed(); Start-Sleep -Seconds 3 }
function Control { [Cert]::FindWindowW('loomwm', 'loomwm control') }
function Icon-Rect { [Tr]::Rect((Control)) }
function Promote {
  $n = 0
  Get-ChildItem 'HKCU:\Control Panel\NotifyIconSettings' -ErrorAction SilentlyContinue | Where-Object { (Get-ItemProperty $_.PSPath).ExecutablePath -like '*loomwm.exe' } | ForEach-Object { Set-ItemProperty $_.PSPath IsPromoted 1 -Type DWord; $n++ }
  "promoted $n"; Start-Sleep -Seconds 3
}
function Crop([string]$name, [int]$x, [int]$y, [int]$w, [int]$h, [int]$zoom = 1) {
  $i = New-Object System.Drawing.Bitmap $w, $h; $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($x, $y, 0, 0, $i.Size); $g.Dispose()
  $o = New-Object System.Drawing.Bitmap ($w * $zoom), ($h * $zoom); $g = [System.Drawing.Graphics]::FromImage($o)
  $g.InterpolationMode = 'NearestNeighbor'; $g.PixelOffsetMode = 'Half'; $g.DrawImage($i, 0, 0, $o.Width, $o.Height); $g.Dispose(); $o.Save("$Out\$name.png"); $i.Dispose(); $o.Dispose()
}
function Tray-Shot($name) { $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; Crop $name ($b.Width - 640) ($b.Height - 100) 640 100 2 }
function Centre { $r = Icon-Rect; if ($r) { @([int](($r[0] + $r[2]) / 2), [int](($r[1] + $r[3]) / 2)) } }
function Press-Icon { $c = Centre; if (-not $c) { 'BAD no icon to press'; return }; Click $c[0] $c[1]; Start-Sleep -Milliseconds 1200 }
function Menu-Window { $m = [Cert]::FindWindowW('#32768', [NullString]::Value); if ($m -ne $Z -and [Cert]::IsWindowVisible($m)) { $m } }
function Open-Menu { $c = Centre; Move-To $c[0] $c[1]; Start-Sleep -Milliseconds 100; Button 8; Button 0x10; Start-Sleep -Milliseconds 900 }
function Menu-Lines { $m = Menu-Window; if ($m) { ([Tr]::Lines([Tr]::MenuOf($m))) -join '|' } else { 'no menu' } }
function Menu-Click([int]$i) {
  $m = Menu-Window; if (-not $m) { 'BAD no menu to press'; return }
  $r = New-Object int[] 4; [void][Tr]::GetMenuItemRect([IntPtr]::Zero, [Tr]::MenuOf($m), $i, $r)
  Click ([int](($r[0] + $r[2]) / 2)) ([int](($r[1] + $r[3]) / 2)); Start-Sleep -Milliseconds 1200
}
function Tip-Shot($name) { Move-To 700 400; Start-Sleep -Milliseconds 600; $c = Centre; Move-To $c[0] $c[1]; Start-Sleep -Milliseconds 300; foreach ($d in 2, -2, 1, -1) { [Cert]::mouse_event(1, $d, 0, 0, $Z); Start-Sleep -Milliseconds 100 }; Start-Sleep -Seconds 2; $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; Crop $name ($b.Width - 500) ($b.Height - 140) 500 140 2; Move-To 700 400 }
function Tray-Names {
  $bar = [System.Windows.Automation.AutomationElement]::FromHandle([Cert]::FindWindowW('Shell_TrayWnd', [NullString]::Value))
  $all = $bar.FindAll('Descendants', (New-Object System.Windows.Automation.PropertyCondition ([System.Windows.Automation.AutomationElement]::ControlTypeProperty), ([System.Windows.Automation.ControlType]::Button)))
  ($all | ForEach-Object { $_.Current.Name }) -join ' / '
}
function Focused-Name { try { [System.Windows.Automation.AutomationElement]::FocusedElement.Current.Name } catch { '' } }
function To-Icon {
  Chord @(0x5B) 0x42; Start-Sleep -Milliseconds 900
  foreach ($i in 1..14) { if ((Focused-Name) -like 'loomwm*') { return "focus on icon after $($i - 1) arrows" }; Tap 0x27; Start-Sleep -Milliseconds 250 }
  "BAD the keyboard did not reach the icon; focus: $(Focused-Name)"
}

Theme 0
Start-Loom '[look]'
Promote
Press-Icon; "open: $(Open-Now)"
$c = Centre; Move-To $c[0] $c[1]; Start-Sleep -Milliseconds 300
Loomc pause | Out-Null; Loomc pause | Out-Null; Start-Sleep -Milliseconds 300
"down $([DateTime]::Now.ToString('ss.fff'))"; Button 2; Start-Sleep -Seconds 4; Button 4; Start-Sleep -Seconds 1
"open: $(Open-Now)"
Click $c[0] $c[1]; Start-Sleep 1; "open: $(Open-Now)"
Move-To $c[0] $c[1]; Button 8; Start-Sleep -Seconds 3; Button 0x10; Start-Sleep 1
Tap 0x1B; Start-Sleep 1
Loom quit 2000
Get-ChildItem $Out\err-*.txt | ForEach-Object { Get-Content $_ }
